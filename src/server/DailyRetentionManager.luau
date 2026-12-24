--!strict
-- Quản lý Sổ Tay Dị Thường 0/40, Chuỗi Điểm Danh 7 Ngày và 3 Nhiệm Vụ Ngày (100% Server-Authoritative).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local DataManager = require(script.Parent:WaitForChild("DataManager"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))

local DailyRetentionManager = {}

local lastLoginClaimClock: { [Player]: number } = {}
local lastQuestClaimClock: { [Player]: number } = {}
local cachedPlayerVotes: { [Player]: string } = {}
local currentDifficultyVotes: { Normal: number, Nightmare: number, SelectedMode: string } = {
	Normal = 0,
	Nightmare = 0,
	SelectedMode = "Normal",
}

local function computeNextLoginDay(prof: DataManager.StaffProfile, today: number): (boolean, number)
	if prof.LastLoginClaimDay == today then
		local displayDay = math.clamp(prof.LoginStreak, 1, 7)
		return false, displayDay
	end
	if prof.LastLoginClaimDay == (today - 1) then
		local nextDay = (prof.LoginStreak % 7) + 1
		return true, nextDay
	end
	return true, 1
end

function DailyRetentionManager.SetDifficultyVoteSummary(normalCount: number, nightmareCount: number, selectedMode: string)
	currentDifficultyVotes.Normal = normalCount
	currentDifficultyVotes.Nightmare = nightmareCount
	currentDifficultyVotes.SelectedMode = selectedMode
end

function DailyRetentionManager.ClearDifficultyVotes()
	table.clear(cachedPlayerVotes)
end

function DailyRetentionManager.SyncProgressionToClient(player: Player, playerVote: string?)
	local prof = DataManager.EnsureDailyQuestDay(player)
	if not prof then
		return
	end
	if playerVote ~= nil then
		cachedPlayerVotes[player] = playerVote
	end
	local effectiveVote = cachedPlayerVotes[player]

	local today = DataManager.GetCurrentUtcDay()
	local canClaimLogin, nextLoginDay = computeNextLoginDay(prof, today)

	local discoveredList: { string } = {}
	for aId, found in pairs(prof.DiscoveredAnomalies) do
		if found then
			table.insert(discoveredList, aId)
		end
	end

	local milestonesDone: { [string]: boolean } = {}
	for mId, claimed in pairs(prof.ClaimedIndexMilestones) do
		if claimed then
			milestonesDone[mId] = true
		end
	end

	local questsPayload: { { Id: string, Title: string, TitleEN: string, Progress: number, Target: number, Claimed: boolean, RewardText: string, RewardTextEN: string } } = {}
	for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
		local prog = math.min(qSpec.Target, prof.DailyQuestProgress[qSpec.Id] or 0)
		local claimed = prof.DailyQuestClaimed[qSpec.Id] == true
		table.insert(questsPayload, {
			Id = qSpec.Id,
			Title = qSpec.Title,
			TitleEN = qSpec.TitleEN,
			Progress = prog,
			Target = qSpec.Target,
			Claimed = claimed,
			RewardText = qSpec.RewardText,
			RewardTextEN = qSpec.RewardTextEN,
		})
	end

	RemotesInit.GetEvent("ProgressionSync"):FireClient(player, {
		DiscoveredIds = discoveredList,
		DiscoveredCount = #discoveredList,
		TotalAnomalies = #GameConfig.ANOMALIES,
		ClaimedMilestones = milestonesDone,
		LoginStreak = prof.LoginStreak,
		CanClaimLogin = canClaimLogin,
		NextLoginDay = nextLoginDay,
		DailyQuests = questsPayload,
		Stats = {
			ShiftsSurvived = prof.ShiftsSurvived,
			FlawlessShifts = prof.FlawlessShifts,
			AnomaliesCleared = prof.AnomaliesCleared,
			TasksCompleted = prof.TasksCompletedTotal,
			TeammatesRevived = prof.TeammatesRevivedCount,
			MvpCount = prof.MvpAwardsCount,
			CurrentStreak = prof.CurrentWinStreak,
			BestStreak = prof.BestWinStreak,
		},
		DifficultyVotes = {
			Normal = currentDifficultyVotes.Normal,
			Nightmare = currentDifficultyVotes.Nightmare,
			SelectedMode = currentDifficultyVotes.SelectedMode,
			MyVote = effectiveVote,
		},
	})
end

function DailyRetentionManager.IncrementQuest(player: Player, questId: string, delta: number)
	if delta <= 0 then
		return
	end
	local prof = DataManager.EnsureDailyQuestDay(player)
	if not prof then
		return
	end

	local matchedSpec: GameConfig.DailyQuestSpec? = nil
	for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
		if qSpec.Id == questId then
			matchedSpec = qSpec
			break
		end
	end
	if not matchedSpec then
		return
	end

	local prevVal = prof.DailyQuestProgress[questId] or 0
	if prevVal >= matchedSpec.Target then
		return
	end

	local nextVal = math.min(matchedSpec.Target, prevVal + math.floor(delta))
	prof.DailyQuestProgress[questId] = nextVal
	if nextVal >= matchedSpec.Target and prof.DailyQuestClaimed[questId] ~= true then
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "DailyQuestReady", Args = { "@quest:" .. matchedSpec.Id } },
			Color3.fromRGB(115, 248, 185)
		)
	end
	DailyRetentionManager.SyncProgressionToClient(player, nil)
end

function DailyRetentionManager.Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastLoginClaimClock[player] = nil
		lastQuestClaimClock[player] = nil
		cachedPlayerVotes[player] = nil
	end)

	RemotesInit.GetEvent("ClaimDailyLoginRequest").OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if lastLoginClaimClock[player] and (now - lastLoginClaimClock[player]) < 1.0 then
			return
		end
		lastLoginClaimClock[player] = now

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end

		local prof = DataManager.EnsureDailyQuestDay(player)
		if not prof or not DataManager.IsReady(player) then
			return
		end

		local today = DataManager.GetCurrentUtcDay()
		local canClaim, nextDay = computeNextLoginDay(prof, today)
		if not canClaim then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "DailyLoginAlready", Args = {} },
				Color3.fromRGB(255, 200, 95)
			)
			return
		end

		local rewardSpec = GameConfig.DAILY_LOGIN_REWARDS[nextDay]
		if not rewardSpec then
			return
		end

		-- Đánh dấu nhận trước khi trao thưởng để chống double-claim
		prof.LastLoginClaimDay = today
		prof.LoginStreak = nextDay
		if rewardSpec.RewardPay > 0 then
			DataManager.AddFlatPay(player, rewardSpec.RewardPay, "DailyLogin_Day" .. tostring(nextDay), "Onboarding")
		end
		if rewardSpec.RewardSabotageCharges > 0 then
			prof.MonsterSabotageCharges += rewardSpec.RewardSabotageCharges
		end

		MonetizationService.SyncPerksToClient(player)
		DailyRetentionManager.SyncProgressionToClient(player, nil)
		task.spawn(DataManager.SavePlayer, player, false)

		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "DailyLoginClaimed", Args = { nextDay, "@login:" .. tostring(nextDay) } },
			Color3.fromRGB(95, 245, 160)
		)
	end)

	RemotesInit.GetEvent("ClaimDailyQuestRequest").OnServerEvent:Connect(function(player: Player, rawQuestId: unknown)
		local now = os.clock()
		if lastQuestClaimClock[player] and (now - lastQuestClaimClock[player]) < 1.0 then
			return
		end
		lastQuestClaimClock[player] = now

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end
		if typeof(rawQuestId) ~= "string" then
			return
		end

		local prof = DataManager.EnsureDailyQuestDay(player)
		if not prof or not DataManager.IsReady(player) then
			return
		end

		local matchedSpec: GameConfig.DailyQuestSpec? = nil
		for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
			if qSpec.Id == rawQuestId then
				matchedSpec = qSpec
				break
			end
		end
		if not matchedSpec then
			return
		end

		if prof.DailyQuestClaimed[matchedSpec.Id] == true then
			return
		end
		local progress = prof.DailyQuestProgress[matchedSpec.Id] or 0
		if progress < matchedSpec.Target then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "DailyQuestNotEnough", Args = { progress, matchedSpec.Target } },
				Color3.fromRGB(255, 190, 85)
			)
			return
		end

		prof.DailyQuestClaimed[matchedSpec.Id] = true
		if matchedSpec.RewardPay > 0 then
			DataManager.AddFlatPay(player, matchedSpec.RewardPay, "DailyQuest_" .. matchedSpec.Id, "Gameplay")
		end
		if matchedSpec.RewardSabotageCharges > 0 then
			prof.MonsterSabotageCharges += matchedSpec.RewardSabotageCharges
		end

		MonetizationService.SyncPerksToClient(player)
		DailyRetentionManager.SyncProgressionToClient(player, nil)
		task.spawn(DataManager.SavePlayer, player, false)

		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "DailyQuestClaimedBanner", Args = { "@questrew:" .. matchedSpec.Id } },
			Color3.fromRGB(95, 245, 160)
		)
	end)
end

return DailyRetentionManager
