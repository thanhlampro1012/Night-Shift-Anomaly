--!strict
-- Quản lý DataStoreService cho Game 6 (v2.1 Hardened):
-- 1. Bảo vệ dữ liệu cũ không bị ghi đè nếu DataStore Roblox lỗi mạng tạm thời (LoadedFromStore guard).
-- 2. Chống rò rỉ bộ nhớ nếu người chơi thoát ngay khi đang tải GetAsync.
-- 3. Lưu song song (Parallel BindToClose) an toàn trước khi đóng phòng.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local ServerFolder = script.Parent :: Instance
local AnalyticsTracker = require(ServerFolder:WaitForChild("AnalyticsTracker"))

local DataManager = {}

local DATASTORE_NAME = "NightShiftAnomaly_Data_v2"
local MAX_SAVED_RECEIPTS = 50

local store: GlobalDataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(DATASTORE_NAME)
end)

export type StaffProfile = {
	NightPay: number,
	ShiftsSurvived: number,
	AnomaliesCleared: number,
	HasEMFDetector: boolean,
	HasSeniorVIP: boolean,
	HasSprintShoes: boolean,
	HasHighBeam: boolean,
	HasCoffeeBoost: boolean,
	HasInventoryChiefBadge: boolean,
	MonsterSabotageCharges: number,
	ProcessedReceipts: { string },
	RedeemedCodes: { [string]: boolean },
	DiscoveredAnomalies: { [string]: boolean },
	ClaimedIndexMilestones: { [string]: boolean },
	LoginStreak: number,
	LastLoginClaimDay: number,
	DailyQuestDay: number,
	DailyQuestProgress: { [string]: number },
	DailyQuestClaimed: { [string]: boolean },
	SettingSfxVolume: number,
	SettingCameraShake: boolean,
	SettingLowSpecMode: boolean,
	SettingLanguage: string,
	OwnedFlashlightSkins: { [string]: boolean },
	EquippedFlashlightSkin: string,
	CurrentWinStreak: number,
	BestWinStreak: number,
	MvpAwardsCount: number,
	TeammatesRevivedCount: number,
	TasksCompletedTotal: number,
	FlawlessShifts: number,
	LoadedFromStore: boolean,
}

export type ShiftContributionEntry = {
	UserId: number,
	DisplayName: string,
	TasksDone: number,
	AnomaliesCleared: number,
	RevivesDone: number,
	Score: number,
	IsMVP: boolean,
}

local profiles: { [Player]: StaffProfile } = {}
local shiftContributions: { [number]: ShiftContributionEntry } = {}
local savingLocks: { [Player]: boolean } = {}
local pendingSaveFlags: { [Player]: boolean } = {}
local lastSaveSuccess: { [Player]: boolean } = {}

local function defaultProfile(loadedOk: boolean): StaffProfile
	return {
		NightPay = 40,
		ShiftsSurvived = 0,
		AnomaliesCleared = 0,
		HasEMFDetector = false,
		HasSeniorVIP = false,
		HasSprintShoes = false,
		HasHighBeam = false,
		HasCoffeeBoost = false,
		HasInventoryChiefBadge = false,
		MonsterSabotageCharges = 0,
		ProcessedReceipts = {},
		RedeemedCodes = {},
		DiscoveredAnomalies = {},
		ClaimedIndexMilestones = {},
		LoginStreak = 0,
		LastLoginClaimDay = 0,
		DailyQuestDay = 0,
		DailyQuestProgress = {},
		DailyQuestClaimed = {},
		SettingSfxVolume = 1.0,
		SettingCameraShake = true,
		SettingLowSpecMode = false,
		SettingLanguage = "",
		OwnedFlashlightSkins = { ClassicWarm = true },
		EquippedFlashlightSkin = "ClassicWarm",
		CurrentWinStreak = 0,
		BestWinStreak = 0,
		MvpAwardsCount = 0,
		TeammatesRevivedCount = 0,
		TasksCompletedTotal = 0,
		FlawlessShifts = 0,
		LoadedFromStore = loadedOk,
	}
end

local function refreshLeaderstats(player: Player, profile: StaffProfile)
	local ls = player:FindFirstChild("leaderstats") :: Folder?
	if not ls then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		f.Parent = player
		ls = f
	end

	if ls then
		local shiftsVal = ls:FindFirstChild("Ca Song Sot") :: IntValue?
		if not shiftsVal then
			local created = Instance.new("IntValue")
			created.Name = "Ca Song Sot"
			created.Parent = ls
			shiftsVal = created
		end
		if shiftsVal then
			shiftsVal.Value = profile.ShiftsSurvived
		end

		local payVal = ls:FindFirstChild("Luong Dem") :: IntValue?
		if not payVal then
			local created = Instance.new("IntValue")
			created.Name = "Luong Dem"
			created.Parent = ls
			payVal = created
		end
		if payVal then
			payVal.Value = profile.NightPay
		end
	end
end

function DataManager.LoadPlayer(player: Player): StaffProfile?
	local prof = defaultProfile(store == nil)
	local key = "Staff_" .. tostring(player.UserId)

	if store then
		local storeRef = store
		for _ = 1, 3 do
			local ok, saved = pcall(function()
				return storeRef:GetAsync(key)
			end)
			if ok then
				prof.LoadedFromStore = true
				if type(saved) == "table" then
					prof.NightPay = tonumber(saved.NightPay) or prof.NightPay
					prof.ShiftsSurvived = tonumber(saved.ShiftsSurvived) or 0
					prof.AnomaliesCleared = tonumber(saved.AnomaliesCleared) or 0
					prof.MonsterSabotageCharges = tonumber(saved.MonsterSabotageCharges) or 0
					if saved.HasEMFDetector == true then
						prof.HasEMFDetector = true
					end
					if saved.HasSeniorVIP == true then
						prof.HasSeniorVIP = true
					end
					if saved.HasSprintShoes == true then
						prof.HasSprintShoes = true
					end
					if saved.HasHighBeam == true then
						prof.HasHighBeam = true
					end
					if saved.HasCoffeeBoost == true then
						prof.HasCoffeeBoost = true
					end
					if saved.HasInventoryChiefBadge == true then
						prof.HasInventoryChiefBadge = true
					end
					if type(saved.ProcessedReceipts) == "table" then
						for _, rId in ipairs(saved.ProcessedReceipts) do
							if type(rId) == "string" then
								table.insert(prof.ProcessedReceipts, rId)
							end
						end
					end
					if type(saved.RedeemedCodes) == "table" then
						for codeKey, isRedeemed in pairs(saved.RedeemedCodes) do
							if type(codeKey) == "string" and isRedeemed == true then
								prof.RedeemedCodes[codeKey] = true
							end
						end
					end
					if type(saved.DiscoveredAnomalies) == "table" then
						for aId, found in pairs(saved.DiscoveredAnomalies) do
							if type(aId) == "string" and found == true then
								prof.DiscoveredAnomalies[aId] = true
							end
						end
					end
					if type(saved.ClaimedIndexMilestones) == "table" then
						for mId, claimed in pairs(saved.ClaimedIndexMilestones) do
							if type(mId) == "string" and claimed == true then
								prof.ClaimedIndexMilestones[mId] = true
							end
						end
					end
					prof.LoginStreak = tonumber(saved.LoginStreak) or 0
					prof.LastLoginClaimDay = tonumber(saved.LastLoginClaimDay) or 0
					prof.DailyQuestDay = tonumber(saved.DailyQuestDay) or 0
					if type(saved.DailyQuestProgress) == "table" then
						for qId, val in pairs(saved.DailyQuestProgress) do
							if type(qId) == "string" and type(val) == "number" then
								prof.DailyQuestProgress[qId] = math.max(0, math.floor(val))
							end
						end
					end
					if type(saved.DailyQuestClaimed) == "table" then
						for qId, claimed in pairs(saved.DailyQuestClaimed) do
							if type(qId) == "string" and claimed == true then
								prof.DailyQuestClaimed[qId] = true
							end
						end
					end
					if type(saved.SettingSfxVolume) == "number" then
						prof.SettingSfxVolume = math.clamp(saved.SettingSfxVolume, 0, 1)
					end
					if type(saved.SettingCameraShake) == "boolean" then
						prof.SettingCameraShake = saved.SettingCameraShake
					end
					if type(saved.SettingLowSpecMode) == "boolean" then
						prof.SettingLowSpecMode = saved.SettingLowSpecMode
					end
					if type(saved.SettingLanguage) == "string" then
						if saved.SettingLanguage == "vi" or saved.SettingLanguage == "en" then
							prof.SettingLanguage = saved.SettingLanguage
						end
					end
					if type(saved.OwnedFlashlightSkins) == "table" then
						for skinId, owned in pairs(saved.OwnedFlashlightSkins) do
							if type(skinId) == "string" and owned == true and GameConfig.FLASHLIGHT_SKINS[skinId] then
								prof.OwnedFlashlightSkins[skinId] = true
							end
						end
					end
					prof.OwnedFlashlightSkins["ClassicWarm"] = true
					if type(saved.EquippedFlashlightSkin) == "string" and prof.OwnedFlashlightSkins[saved.EquippedFlashlightSkin] then
						prof.EquippedFlashlightSkin = saved.EquippedFlashlightSkin
					end
					prof.CurrentWinStreak = math.max(0, math.floor(tonumber(saved.CurrentWinStreak) or 0))
					prof.BestWinStreak = math.max(prof.CurrentWinStreak, math.floor(tonumber(saved.BestWinStreak) or 0))
					prof.MvpAwardsCount = math.max(0, math.floor(tonumber(saved.MvpAwardsCount) or 0))
					prof.TeammatesRevivedCount = math.max(0, math.floor(tonumber(saved.TeammatesRevivedCount) or 0))
					prof.TasksCompletedTotal = math.max(0, math.floor(tonumber(saved.TasksCompletedTotal) or 0))
					prof.FlawlessShifts = math.max(0, math.floor(tonumber(saved.FlawlessShifts) or 0))
				end
				break
			end
			task.wait(0.4)
		end
	end

	if player.Parent ~= Players then
		return nil
	end

	profiles[player] = prof
	refreshLeaderstats(player, prof)
	return prof
end

function DataManager.SavePlayer(player: Player): boolean
	local prof = profiles[player]
	if not prof or not store then
		return true
	end
	if not prof.LoadedFromStore then
		warn("[DataManager] Bo qua SetAsync cho " .. player.Name .. " vi GetAsync ban dau chua thanh cong.")
		return false
	end

	-- Tuần tự hóa lệnh ghi DataStore theo từng người chơi: luồng sau chỉ chờ flush mới nhất (không ghi đúp 3 lần!)
	if savingLocks[player] then
		pendingSaveFlags[player] = true
		local waitUntil = os.clock() + 5.0
		while savingLocks[player] and os.clock() < waitUntil do
			task.wait(0.05)
		end
		return lastSaveSuccess[player] == true
	end

	savingLocks[player] = true
	pendingSaveFlags[player] = nil
	lastSaveSuccess[player] = false

	local storeRef = store
	local key = "Staff_" .. tostring(player.UserId)
	local finalOk = false

	repeat
		pendingSaveFlags[player] = nil
		local curProf = profiles[player]
		if not curProf then
			break
		end
		local data = {
			NightPay = curProf.NightPay,
			ShiftsSurvived = curProf.ShiftsSurvived,
			AnomaliesCleared = curProf.AnomaliesCleared,
			MonsterSabotageCharges = curProf.MonsterSabotageCharges,
			HasEMFDetector = curProf.HasEMFDetector,
			HasSeniorVIP = curProf.HasSeniorVIP,
			HasSprintShoes = curProf.HasSprintShoes,
			HasHighBeam = curProf.HasHighBeam,
			HasCoffeeBoost = curProf.HasCoffeeBoost,
			HasInventoryChiefBadge = curProf.HasInventoryChiefBadge,
			ProcessedReceipts = curProf.ProcessedReceipts,
			RedeemedCodes = curProf.RedeemedCodes,
			DiscoveredAnomalies = curProf.DiscoveredAnomalies,
			ClaimedIndexMilestones = curProf.ClaimedIndexMilestones,
			LoginStreak = curProf.LoginStreak,
			LastLoginClaimDay = curProf.LastLoginClaimDay,
			DailyQuestDay = curProf.DailyQuestDay,
			DailyQuestProgress = curProf.DailyQuestProgress,
			DailyQuestClaimed = curProf.DailyQuestClaimed,
			SettingSfxVolume = curProf.SettingSfxVolume,
			SettingCameraShake = curProf.SettingCameraShake,
			SettingLowSpecMode = curProf.SettingLowSpecMode,
			SettingLanguage = curProf.SettingLanguage,
			OwnedFlashlightSkins = curProf.OwnedFlashlightSkins,
			EquippedFlashlightSkin = curProf.EquippedFlashlightSkin,
			CurrentWinStreak = curProf.CurrentWinStreak,
			BestWinStreak = curProf.BestWinStreak,
			MvpAwardsCount = curProf.MvpAwardsCount,
			TeammatesRevivedCount = curProf.TeammatesRevivedCount,
			TasksCompletedTotal = curProf.TasksCompletedTotal,
			FlawlessShifts = curProf.FlawlessShifts,
		}
		finalOk = false
		for _ = 1, 3 do
			local ok = pcall(function()
				storeRef:SetAsync(key, data)
			end)
			if ok then
				finalOk = true
				break
			end
			task.wait(0.4)
		end
	until not pendingSaveFlags[player]

	lastSaveSuccess[player] = finalOk
	savingLocks[player] = nil
	pendingSaveFlags[player] = nil
	return finalOk
end

function DataManager.HasProcessedReceipt(player: Player, purchaseId: string): boolean
	local prof = profiles[player]
	if not prof then
		return false
	end
	return table.find(prof.ProcessedReceipts, purchaseId) ~= nil
end

function DataManager.MarkReceiptProcessed(player: Player, purchaseId: string)
	local prof = profiles[player]
	if not prof then
		return
	end
	if not table.find(prof.ProcessedReceipts, purchaseId) then
		table.insert(prof.ProcessedReceipts, purchaseId)
		while #prof.ProcessedReceipts > MAX_SAVED_RECEIPTS do
			table.remove(prof.ProcessedReceipts, 1)
		end
	end
end

function DataManager.UnmarkReceiptProcessed(player: Player, purchaseId: string)
	local prof = profiles[player]
	if not prof then
		return
	end
	local idx = table.find(prof.ProcessedReceipts, purchaseId)
	if idx then
		table.remove(prof.ProcessedReceipts, idx)
	end
end

function DataManager.HasRedeemedCode(player: Player, normalizedCode: string): boolean
	local prof = profiles[player]
	if not prof then
		return false
	end
	return prof.RedeemedCodes[normalizedCode] == true
end

function DataManager.MarkCodeRedeemed(player: Player, normalizedCode: string)
	local prof = profiles[player]
	if not prof then
		return
	end
	prof.RedeemedCodes[normalizedCode] = true
end

function DataManager.GetCurrentUtcDay(): number
	return math.floor(os.time() / 86400)
end

function DataManager.EnsureDailyQuestDay(player: Player): StaffProfile?
	local prof = profiles[player]
	if not prof then
		return nil
	end
	local today = DataManager.GetCurrentUtcDay()
	if prof.DailyQuestDay ~= today then
		prof.DailyQuestDay = today
		table.clear(prof.DailyQuestProgress)
		table.clear(prof.DailyQuestClaimed)
	end
	return prof
end

function DataManager.GetDiscoveredCount(player: Player): number
	local prof = profiles[player]
	if not prof then
		return 0
	end
	local count = 0
	for _, found in pairs(prof.DiscoveredAnomalies) do
		if found then
			count += 1
		end
	end
	return count
end

function DataManager.HasLegend40Badge(player: Player): boolean
	local prof = profiles[player]
	if not prof then
		return false
	end
	return prof.ClaimedIndexMilestones["40"] == true or DataManager.GetDiscoveredCount(player) >= #GameConfig.ANOMALIES
end

function DataManager.RecordAnomalyDiscovery(
	player: Player,
	anomalyId: string
): (boolean, number, GameConfig.IndexMilestoneSpec?)
	local prof = profiles[player]
	if not prof then
		return false, 0, nil
	end
	local isNew = prof.DiscoveredAnomalies[anomalyId] ~= true
	if isNew then
		prof.DiscoveredAnomalies[anomalyId] = true
	end
	local totalDiscovered = DataManager.GetDiscoveredCount(player)
	local unlockedMilestone: GameConfig.IndexMilestoneSpec? = nil
	for _, spec in ipairs(GameConfig.ANOMALY_INDEX_MILESTONES) do
		if totalDiscovered >= spec.RequiredCount and prof.ClaimedIndexMilestones[spec.Id] ~= true then
			prof.ClaimedIndexMilestones[spec.Id] = true
			if spec.RewardPay > 0 then
				DataManager.AddFlatPay(player, spec.RewardPay, "IndexMilestone_" .. spec.Id, "Gameplay")
			end
			unlockedMilestone = spec
		end
	end
	return isNew, totalDiscovered, unlockedMilestone
end

function DataManager.GetProfile(player: Player): StaffProfile?
	return profiles[player]
end

function DataManager.AddPay(player: Player, baseAmount: number, sourceSku: string?)
	local prof = profiles[player]
	if not prof or baseAmount <= 0 then
		return
	end
	local mult = if prof.HasSeniorVIP then 1.5 else 1.0
	local storeObj = Workspace:FindFirstChild("ConvenienceStore")
	if storeObj then
		if storeObj:GetAttribute("IsNightmareShift") == true then
			mult *= GameConfig.DIFFICULTY_MODES.Nightmare.PayMultiplier
		end
		local mutMult = storeObj:GetAttribute("MutatorPayMult")
		if typeof(mutMult) == "number" and mutMult > 1 then
			mult *= mutMult
		end
	end
	local friendPct = player:GetAttribute("FriendBonusPct")
	if typeof(friendPct) == "number" and friendPct > 0 then
		mult *= (1 + math.min(30, friendPct) / 100)
	end
	local actualAdded = math.floor(baseAmount * mult)
	if actualAdded <= 0 then
		return
	end
	prof.NightPay += actualAdded
	refreshLeaderstats(player, prof)
	AnalyticsTracker.LogNightPaySource(player, actualAdded, prof.NightPay, "Gameplay", sourceSku)
end

function DataManager.AddFlatPay(player: Player, exactAmount: number, sourceSku: string?, transactionType: string?)
	local prof = profiles[player]
	if not prof or exactAmount <= 0 then
		return
	end
	local actualAdded = math.floor(exactAmount)
	if actualAdded <= 0 then
		return
	end
	prof.NightPay += actualAdded
	refreshLeaderstats(player, prof)
	AnalyticsTracker.LogNightPaySource(
		player,
		actualAdded,
		prof.NightPay,
		transactionType or "Gameplay",
		sourceSku
	)
end

function DataManager.ResetShiftContributions()
	table.clear(shiftContributions)
	for _, plr in ipairs(Players:GetPlayers()) do
		shiftContributions[plr.UserId] = {
			UserId = plr.UserId,
			DisplayName = plr.DisplayName,
			TasksDone = 0,
			AnomaliesCleared = 0,
			RevivesDone = 0,
			Score = 0,
			IsMVP = false,
		}
	end
end

function DataManager.RecordShiftContribution(player: Player, kind: "Task" | "Anomaly" | "Revive")
	local entry = shiftContributions[player.UserId]
	if not entry then
		entry = {
			UserId = player.UserId,
			DisplayName = player.DisplayName,
			TasksDone = 0,
			AnomaliesCleared = 0,
			RevivesDone = 0,
			Score = 0,
			IsMVP = false,
		}
		shiftContributions[player.UserId] = entry
	end
	entry.DisplayName = player.DisplayName
	if kind == "Task" then
		entry.TasksDone += 1
	elseif kind == "Anomaly" then
		entry.AnomaliesCleared += 1
	elseif kind == "Revive" then
		entry.RevivesDone += 1
	end
	entry.Score = entry.TasksDone * GameConfig.CONTRIBUTION_WEIGHTS.Task
		+ entry.AnomaliesCleared * GameConfig.CONTRIBUTION_WEIGHTS.Anomaly
		+ entry.RevivesDone * GameConfig.CONTRIBUTION_WEIGHTS.Revive
end

function DataManager.BuildShiftSummaryEntries(): ({ ShiftContributionEntry }, Player?, ShiftContributionEntry?)
	for _, plr in ipairs(Players:GetPlayers()) do
		if not shiftContributions[plr.UserId] then
			shiftContributions[plr.UserId] = {
				UserId = plr.UserId,
				DisplayName = plr.DisplayName,
				TasksDone = 0,
				AnomaliesCleared = 0,
				RevivesDone = 0,
				Score = 0,
				IsMVP = false,
			}
		else
			shiftContributions[plr.UserId].DisplayName = plr.DisplayName
		end
	end

	local list: { ShiftContributionEntry } = {}
	for _, item in pairs(shiftContributions) do
		table.insert(list, {
			UserId = item.UserId,
			DisplayName = item.DisplayName,
			TasksDone = item.TasksDone,
			AnomaliesCleared = item.AnomaliesCleared,
			RevivesDone = item.RevivesDone,
			Score = item.Score,
			IsMVP = false,
		})
	end

	table.sort(list, function(a: ShiftContributionEntry, b: ShiftContributionEntry): boolean
		if a.Score ~= b.Score then
			return a.Score > b.Score
		end
		if a.AnomaliesCleared ~= b.AnomaliesCleared then
			return a.AnomaliesCleared > b.AnomaliesCleared
		end
		if a.RevivesDone ~= b.RevivesDone then
			return a.RevivesDone > b.RevivesDone
		end
		if a.TasksDone ~= b.TasksDone then
			return a.TasksDone > b.TasksDone
		end
		return a.DisplayName < b.DisplayName
	end)

	local mvpPlayer: Player? = nil
	local mvpEntry: ShiftContributionEntry? = nil
	for _, entry in ipairs(list) do
		if entry.Score > 0 then
			local plr = Players:GetPlayerByUserId(entry.UserId)
			if plr then
				entry.IsMVP = true
				mvpPlayer = plr
				mvpEntry = entry
				break
			end
		end
	end

	return list, mvpPlayer, mvpEntry
end

function DataManager.SpendPay(player: Player, cost: number, itemSku: string?): boolean
	local prof = profiles[player]
	if not prof or cost <= 0 or prof.NightPay < cost then
		return false
	end
	local spent = math.floor(cost)
	prof.NightPay -= spent
	refreshLeaderstats(player, prof)
	AnalyticsTracker.LogNightPaySink(player, spent, prof.NightPay, itemSku)
	return true
end

function DataManager.RecordShiftWin(player: Player, bonusPay: number)
	local prof = profiles[player]
	if not prof then
		return
	end
	prof.ShiftsSurvived += 1
	prof.CurrentWinStreak += 1
	if prof.CurrentWinStreak > prof.BestWinStreak then
		prof.BestWinStreak = prof.CurrentWinStreak
	end
	DataManager.AddPay(player, bonusPay, "ShiftSurvived")
	refreshLeaderstats(player, prof)
end

function DataManager.RecordShiftLoss(player: Player)
	local prof = profiles[player]
	if not prof then
		return
	end
	prof.CurrentWinStreak = 0
end

function DataManager.RecordMvpAward(player: Player)
	local prof = profiles[player]
	if prof then
		prof.MvpAwardsCount += 1
	end
end

function DataManager.RecordTeammateRevive(player: Player)
	local prof = profiles[player]
	if prof then
		prof.TeammatesRevivedCount += 1
	end
end

function DataManager.RecordTaskCompleted(player: Player)
	local prof = profiles[player]
	if prof then
		prof.TasksCompletedTotal += 1
	end
end

function DataManager.RecordFlawlessShift(player: Player)
	local prof = profiles[player]
	if prof then
		prof.FlawlessShifts += 1
	end
end

function DataManager.CleanupPlayer(player: Player)
	DataManager.SavePlayer(player)
	profiles[player] = nil
	savingLocks[player] = nil
	pendingSaveFlags[player] = nil
	lastSaveSuccess[player] = nil
end

function DataManager.Init()
	task.spawn(function()
		while true do
			task.wait(120)
			for _, plr in ipairs(Players:GetPlayers()) do
				task.spawn(DataManager.SavePlayer, plr)
			end
		end
	end)

	game:BindToClose(function()
		local list = Players:GetPlayers()
		local remaining = #list
		for _, plr in ipairs(list) do
			task.spawn(function()
				DataManager.SavePlayer(plr)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + (if RunService:IsStudio() then 1.5 else 8.0)
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataManager
