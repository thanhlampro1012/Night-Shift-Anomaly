--!strict
-- Vòng lặp điều hành Ca Trực 12:00 AM -> 06:00 AM trên Server cho Game 6: Ca Trực Đêm Bất Thường (v2.0)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local ServerFolder = script.Parent
local StoreBuilder = require(ServerFolder:WaitForChild("StoreBuilder"))
local AnalyticsTracker = require(ServerFolder:WaitForChild("AnalyticsTracker"))
local BadgeManager = require(ServerFolder:WaitForChild("BadgeManager"))
local DataManager = require(ServerFolder:WaitForChild("DataManager"))
local DailyRetentionManager = require(ServerFolder:WaitForChild("DailyRetentionManager"))
local GlobalLeaderboardManager = require(ServerFolder:WaitForChild("GlobalLeaderboardManager"))
local StaffHealthManager = require(ServerFolder:WaitForChild("StaffHealthManager"))
local MonetizationService = require(ServerFolder:WaitForChild("MonetizationService"))
local TaskManager = require(ServerFolder:WaitForChild("TaskManager"))
local AnomalyManager = require(ServerFolder:WaitForChild("AnomalyManager"))
local BlackoutHuntDirector = require(ServerFolder:WaitForChild("BlackoutHuntDirector"))
local ShiftQueueManager = require(ServerFolder:WaitForChild("ShiftQueueManager"))
local SoftShutdownManager = require(ServerFolder:WaitForChild("SoftShutdownManager"))
local StudioQAService = require(ServerFolder:WaitForChild("StudioQAService"))

-- 1. Dựng Siêu Thị 24h & Khởi tạo toàn bộ dịch vụ
RemotesInit.GetFolder()
local storeModel = StoreBuilder.BuildAll()
DataManager.Init()
MonetizationService.Init()
DailyRetentionManager.Init()
GlobalLeaderboardManager.Init(storeModel)
SoftShutdownManager.Init()
TaskManager.Init(storeModel)
AnomalyManager.Init(storeModel)
BlackoutHuntDirector.Init(storeModel)

local teamWipeElapsed = 0
local currentDifficultyMode = "Normal"
local activeMutator: GameConfig.ShiftMutatorSpec? = nil
local nextGridFlickerCountdown = 20
local midShiftScareTriggered = false
local finalStretchTriggered = false
local difficultyVotes: { [Player]: string } = {}
local lastVoteClock: { [Player]: number } = {}
local lastPingClock: { [Player]: number } = {}
local friendPairCache: { [string]: boolean } = {}

local function getFriendPairKey(uidA: number, uidB: number): string
	if uidA < uidB then
		return tostring(uidA) .. "_" .. tostring(uidB)
	end
	return tostring(uidB) .. "_" .. tostring(uidA)
end

local function arePlayersFriends(plrA: Player, plrB: Player): boolean
	if plrA == plrB then
		return false
	end
	local key = getFriendPairKey(plrA.UserId, plrB.UserId)
	local cached = friendPairCache[key]
	if cached ~= nil then
		return cached
	end
	local ok, isFr = pcall(function()
		return plrA:IsFriendsWithAsync(plrB.UserId)
	end)
	local result = ok and isFr == true
	friendPairCache[key] = result
	return result
end

local function recomputeFriendBonuses()
	local online = Players:GetPlayers()
	for _, plr in ipairs(online) do
		if plr.Parent == Players then
			local friendCount = 0
			for _, other in ipairs(online) do
				if other ~= plr and other.Parent == Players and arePlayersFriends(plr, other) then
					friendCount += 1
				end
			end
			plr:SetAttribute("FriendBonusPct", math.min(30, friendCount * 10))
		end
	end
end

-- Quick-Ping Đồng Đội 1 chạm (Co-op Mobile-First, cooldown 3s, hiện Billboard 3D 4.5s)
RemotesInit.GetEvent("TeamPingRequest").OnServerEvent:Connect(function(player: Player, rawPingId: unknown)
	local now = os.clock()
	if lastPingClock[player] and (now - lastPingClock[player]) < 3.0 then
		return
	end
	lastPingClock[player] = now

	if typeof(rawPingId) ~= "string" then
		return
	end
	local pingSpec = GameConfig.TEAM_PINGS[rawPingId]
	if not pingSpec then
		return
	end

	local char = player.Character
	local head = if char then char:FindFirstChild("Head") else nil
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local zoneIdToken = "@zone:"
	if root and root:IsA("BasePart") then
		local zId = AnomalyManager.DetectZoneAtPosition(root.Position)
		if zId and GameConfig.ZONES[zId] then
			zoneIdToken = "@zone:" .. zId
		end
	end

	if head and head:IsA("BasePart") then
		local oldPing = head:FindFirstChild("TeamPingBillboard")
		if oldPing then
			oldPing:Destroy()
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "TeamPingBillboard"
		bb.Size = UDim2.fromOffset(180, 36)
		bb.StudsOffset = Vector3.new(0, 4.3, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 120
		bb.Parent = head

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
		lbl.BackgroundTransparency = 0.12
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.TextColor3 = pingSpec.Color
		lbl.Text = pingSpec.OverheadText
		lbl.Parent = bb

		task.delay(4.5, function()
			if bb.Parent then
				bb:Destroy()
			end
		end)
	end

	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "TeamPing", Args = { player.DisplayName, "@ping:" .. rawPingId, zoneIdToken } },
		pingSpec.Color
	)
end)

local function recomputeDifficultyVotes(): (number, number, string)
	local normalVotes = 0
	local nightmareVotes = 0
	for plr, vote in pairs(difficultyVotes) do
		if plr.Parent == Players then
			if vote == "Nightmare" then
				nightmareVotes += 1
			else
				normalVotes += 1
			end
		else
			difficultyVotes[plr] = nil
		end
	end
	local winningMode = if nightmareVotes > normalVotes and nightmareVotes > 0 then "Nightmare" else "Normal"
	DailyRetentionManager.SetDifficultyVoteSummary(normalVotes, nightmareVotes, winningMode)
	return normalVotes, nightmareVotes, winningMode
end

local function broadcastDifficultyVotes()
	recomputeDifficultyVotes()
	for _, plr in ipairs(Players:GetPlayers()) do
		DailyRetentionManager.SyncProgressionToClient(plr, difficultyVotes[plr])
	end
end

local lastVoteBannerClock: { [Player]: number } = {}
local charAddedConns: { [Player]: RBXScriptConnection } = {}
RemotesInit.GetEvent("VoteDifficultyRequest").OnServerEvent:Connect(function(player: Player, rawMode: unknown)
	local now = os.clock()
	if lastVoteClock[player] and (now - lastVoteClock[player]) < 0.8 then
		return
	end
	lastVoteClock[player] = now
	if typeof(rawMode) ~= "string" then
		return
	end
	if rawMode ~= "Normal" and rawMode ~= "Nightmare" then
		return
	end
	if difficultyVotes[player] == rawMode then
		return
	end
	difficultyVotes[player] = rawMode
	broadcastDifficultyVotes()
	if not lastVoteBannerClock[player] or (now - lastVoteBannerClock[player]) >= 6.0 then
		lastVoteBannerClock[player] = now
		RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
			{ Key = "VoteCast", Args = { player.DisplayName, "@mode:" .. rawMode } },
			if rawMode == "Nightmare" then Color3.fromRGB(255, 130, 115) else Color3.fromRGB(130, 230, 255)
		)
	end
end)

-- 2. Đăng ký phần thưởng Developer Products
MonetizationService.RegisterProductHandler("RestorePowerNow", function(buyer: Player)
	BlackoutHuntDirector.RestorePower(buyer.DisplayName .. " (Cứu Viện Khẩn Cấp)")
end)

MonetizationService.RegisterProductHandler("ReviveStaff", function(_buyer: Player)
	teamWipeElapsed = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		BlackoutHuntDirector.ForceExitLocker(plr)
	end
	StaffHealthManager.ReviveEveryoneFull()
	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "AllRevived", Args = {} },
		Color3.fromRGB(95, 240, 145)
	)
end)

-- 3. Quản lý người chơi vào / thoát game
local function onPlayerAdded(player: Player)
	player:SetAttribute("InSafeLocker", false)
	player:SetAttribute("IsKnockedOut", false)

	-- Gắn CharacterAdded ngay lập tức để khóa trạng thái Dead = false ngay cả khi DataStore đang tải
	local function onChar(char: Model)
		BlackoutHuntDirector.ForceExitLocker(player)
		StaffHealthManager.BindCharacter(player, char)
		task.wait(0.2)
		if player.Parent == Players then
			MonetizationService.SyncPerksToClient(player)
			DailyRetentionManager.SyncProgressionToClient(player, difficultyVotes[player])
		end
	end

	if charAddedConns[player] then
		charAddedConns[player]:Disconnect()
	end
	charAddedConns[player] = player.CharacterAdded:Connect(onChar)
	if player.Character then
		task.spawn(onChar, player.Character)
	end

	local loadedProf = DataManager.LoadPlayer(player)
	if not loadedProf then
		return
	end
	AnalyticsTracker.LogEnteredStore(player)
	MonetizationService.CheckOwnedPasses(player)
	MonetizationService.SyncPerksToClient(player)
	StaffHealthManager.RefreshNameBadge(player)
	DailyRetentionManager.SyncProgressionToClient(player, difficultyVotes[player])
	task.spawn(recomputeFriendBonuses)
	if RunService:IsStudio() then
		task.spawn(GlobalLeaderboardManager.RefreshBoards)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, existing in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, existing)
end
Players.PlayerRemoving:Connect(function(player)
	if charAddedConns[player] then
		charAddedConns[player]:Disconnect()
		charAddedConns[player] = nil
	end
	difficultyVotes[player] = nil
	lastVoteClock[player] = nil
	lastVoteBannerClock[player] = nil
	lastPingClock[player] = nil
	local uidStr = tostring(player.UserId)
	for pairKey in pairs(friendPairCache) do
		local parts = string.split(pairKey, "_")
		if parts[1] == uidStr or parts[2] == uidStr then
			friendPairCache[pairKey] = nil
		end
	end
	BlackoutHuntDirector.ForceExitLocker(player)
	DataManager.CleanupPlayer(player)
	task.defer(broadcastDifficultyVotes)
	task.defer(recomputeFriendBonuses)
end)

-- 4. Quản lý vòng lặp Ca Trực (12:00 AM -> 06:00 AM)
local shiftActive = false
local shiftPendingRestart = false
local shiftRestartSeq = 0
local shiftElapsedSeconds = 0
local nextAnomalyCountdown = 14
local hudBroadcastAcc = 0

local function setShiftActive(active: boolean)
	shiftActive = active
	storeModel:SetAttribute("ShiftActive", active)
end
setShiftActive(false)

local function resetIdleStoreIfEmpty()
	if #Players:GetPlayers() > 0 then
		return
	end
	setShiftActive(false)
	shiftPendingRestart = false
	shiftRestartSeq += 1
	shiftElapsedSeconds = 0
	teamWipeElapsed = 0
	midShiftScareTriggered = false
	finalStretchTriggered = false
	Lighting.ClockTime = 1.0
	Lighting.OutdoorAmbient = Color3.fromRGB(14, 18, 28)
	TaskManager.DisableAllTasks()
	BlackoutHuntDirector.RestorePower("@role:System")
	BlackoutHuntDirector.ResetShiftMetrics()
	AnomalyManager.ResetAll()
end

local function getCurrentShiftScaling(): GameConfig.ShiftScalingSpec
	return GameConfig.GetShiftScaling(math.max(1, #Players:GetPlayers()))
end

local function syncShiftScalingForStaffCount()
	if not shiftActive then
		return
	end
	local scaling = getCurrentShiftScaling()
	local extraKpi = if activeMutator then activeMutator.ExtraTasks else 0
	TaskManager.SetRequiredCount(scaling.TasksRequired + extraKpi)
	if nextAnomalyCountdown > scaling.AnomalySpawnMax then
		nextAnomalyCountdown = scaling.AnomalySpawnMax
	end
end

local function applyShiftMutatorEnvironment(mutator: GameConfig.ShiftMutatorSpec?)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		if mutator then
			atmosphere.Density = mutator.FogDensity
			atmosphere.Color = mutator.FogColor
		else
			atmosphere.Density = 0.24
			atmosphere.Color = Color3.fromRGB(38, 44, 56)
		end
	end
	if mutator then
		storeModel:SetAttribute("ShiftMutatorId", mutator.Id)
		storeModel:SetAttribute("MutatorPayMult", mutator.PayMultiplier)
	else
		storeModel:SetAttribute("ShiftMutatorId", "")
		storeModel:SetAttribute("MutatorPayMult", 1.0)
	end
end

local function rollShiftMutator(): GameConfig.ShiftMutatorSpec?
	if math.random() > GameConfig.SHIFT_MUTATOR_CHANCE then
		return nil
	end
	local keys: { string } = {}
	for k in pairs(GameConfig.SHIFT_MUTATORS) do
		table.insert(keys, k)
	end
	if #keys == 0 then
		return nil
	end
	local chosenKey = keys[math.random(1, #keys)]
	return GameConfig.SHIFT_MUTATORS[chosenKey]
end

local function pulseUnstableGridLamp()
	if BlackoutHuntDirector.IsBlackout() then
		return
	end
	local ceilingLights = storeModel:FindFirstChild("CeilingLights")
	if not ceilingLights then
		return
	end
	local lamps: { BasePart } = {}
	for _, child in ipairs(ceilingLights:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(lamps, child)
		end
	end
	if #lamps == 0 then
		return
	end
	local picked = lamps[math.random(1, #lamps)]
	local pl = picked:FindFirstChild("MainLight") :: PointLight?
	picked.Color = Color3.fromRGB(65, 70, 82)
	if pl then
		pl.Brightness = 0.2
	end
	task.delay(0.22, function()
		if not BlackoutHuntDirector.IsBlackout() then
			picked.Color = Color3.fromRGB(245, 250, 255)
			if pl then
				local normBright = picked:GetAttribute("NormalBrightness")
				pl.Brightness = if typeof(normBright) == "number" then normBright else 1.45
			end
			AnomalyManager.ReapplyActiveVisuals()
		end
	end)
end

Players.PlayerAdded:Connect(function()
	task.defer(syncShiftScalingForStaffCount)
end)
Players.PlayerRemoving:Connect(function()
	task.defer(syncShiftScalingForStaffCount)
end)

local function formatClockText(elapsed: number): string
	local totalShiftSec = GameConfig.TOTAL_HOURS * GameConfig.REAL_SECONDS_PER_GAME_HOUR
	local progressHours = math.clamp((elapsed / totalShiftSec) * GameConfig.TOTAL_HOURS, 0, 6)
	local hour = math.floor(progressHours)
	local minute = math.floor((progressHours - hour) * 60)
	local displayHour = if hour == 0 then 12 else hour
	return string.format("%02d:%02d AM", displayHour, minute)
end

local function broadcastShiftSummary(isVictory: boolean, teamBonusPay: number, isFlawlessGrid: boolean?, flawlessBonusPay: number?)
	local entries, mvpPlayer, mvpEntry = DataManager.BuildShiftSummaryEntries()
	local mvpName = ""
	local mvpScore = 0
	if mvpPlayer and mvpEntry then
		mvpName = mvpEntry.DisplayName
		mvpScore = mvpEntry.Score
		DataManager.AddPay(mvpPlayer, GameConfig.REWARDS.MvpBonusPay, "ShiftMVPBonus")
		if isVictory then
			DataManager.RecordMvpAward(mvpPlayer)
			BadgeManager.Award(mvpPlayer, "ShiftMVP")
		end
		DataManager.SavePlayer(mvpPlayer)
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		AnalyticsTracker.LogFinishedFirstShift(plr)
	end

	RemotesInit.GetEvent("ShiftSummaryUpdate"):FireAllClients({
		Visible = true,
		IsVictory = isVictory,
		IsFlawlessGrid = isFlawlessGrid == true,
		FlawlessBonusPay = flawlessBonusPay or 0,
		DisplaySeconds = GameConfig.SHIFT_SUMMARY_DISPLAY_SECONDS,
		TasksDone = TaskManager.GetCompletedCount(),
		TasksRequired = TaskManager.GetRequiredCount(),
		TeamBonusPay = teamBonusPay,
		MvpBonusPay = GameConfig.REWARDS.MvpBonusPay,
		MvpName = mvpName,
		MvpScore = mvpScore,
		Entries = entries,
	})
end

local function startNewShift()
	shiftPendingRestart = false
	shiftRestartSeq += 1
	for _, plr in ipairs(Players:GetPlayers()) do
		BlackoutHuntDirector.ForceExitLocker(plr)
	end
	StaffHealthManager.ReviveEveryoneFull()
	BlackoutHuntDirector.RestorePower("@role:NewShift")
	BlackoutHuntDirector.ResetShiftMetrics()
	local scaling = getCurrentShiftScaling()
	activeMutator = rollShiftMutator()
	applyShiftMutatorEnvironment(activeMutator)
	nextGridFlickerCountdown = math.random(18, 25)
	local totalKpiTarget = scaling.TasksRequired + (if activeMutator then activeMutator.ExtraTasks else 0)
	AnomalyManager.ResetAll()
	TaskManager.ResetForNewShift(totalKpiTarget)
	DataManager.ResetShiftContributions()
	RemotesInit.GetEvent("ShiftSummaryUpdate"):FireAllClients({ Visible = false })

	shiftElapsedSeconds = 0
	teamWipeElapsed = 0
	midShiftScareTriggered = false
	finalStretchTriggered = false
	Lighting.ClockTime = 1.0
	Lighting.OutdoorAmbient = Color3.fromRGB(14, 18, 28)

	local _, _, chosenMode = recomputeDifficultyVotes()
	currentDifficultyMode = chosenMode
	local isNightmare = currentDifficultyMode == "Nightmare"
	storeModel:SetAttribute("IsNightmareShift", isNightmare)
	table.clear(difficultyVotes)
	DailyRetentionManager.ClearDifficultyVotes()
	broadcastDifficultyVotes()

	local modeSpec = if isNightmare then GameConfig.DIFFICULTY_MODES.Nightmare else GameConfig.DIFFICULTY_MODES.Normal
	local openingMin = math.max(9, scaling.AnomalySpawnMin - 4 + modeSpec.AnomalyIntervalDelta)
	local openingMax = math.max(openingMin, scaling.AnomalySpawnMax - 7 + modeSpec.AnomalyIntervalDelta)
	nextAnomalyCountdown = math.random(openingMin, openingMax)
	setShiftActive(true)

	local mutatorToken = if activeMutator then ("@mut:" .. activeMutator.Id) else ""
	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{
			Key = "ShiftStart",
			Args = {
				GameConfig.CURRENT_UPDATE_NAME,
				"@mode:" .. currentDifficultyMode,
				mutatorToken,
				"@scale:" .. scaling.Key,
				totalKpiTarget,
				#GameConfig.ANOMALIES,
			},
		},
		if isNightmare then Color3.fromRGB(255, 120, 105) else Color3.fromRGB(255, 225, 110)
	)
end

local function scheduleNextShiftIfNeeded(delaySec: number)
	if ShiftQueueManager.IsEnabled() or shiftActive or shiftPendingRestart then
		return
	end
	shiftPendingRestart = true
	shiftRestartSeq += 1
	local expectedSeq = shiftRestartSeq
	task.delay(delaySec, function()
		if shiftRestartSeq ~= expectedSeq then
			return
		end
		shiftPendingRestart = false
		if not shiftActive and not ShiftQueueManager.IsEnabled() and #Players:GetPlayers() > 0 then
			startNewShift()
		end
	end)
end

Players.PlayerAdded:Connect(function()
	if not shiftActive and not ShiftQueueManager.IsEnabled() then
		scheduleNextShiftIfNeeded(3)
	end
end)
Players.PlayerRemoving:Connect(function()
	task.defer(resetIdleStoreIfEmpty)
end)

StudioQAService.Init({
	FastForwardNearDawn = function()
		if shiftActive then
			local totalShiftSec = GameConfig.TOTAL_HOURS * GameConfig.REAL_SECONDS_PER_GAME_HOUR
			shiftElapsedSeconds = math.max(shiftElapsedSeconds, totalShiftSec - 2.5)
		end
	end,
})

ShiftQueueManager.Init(storeModel, function(_queuedPlayers: { Player })
	if not shiftActive then
		startNewShift()
	end
end)

if not ShiftQueueManager.IsEnabled() and #Players:GetPlayers() > 0 then
	scheduleNextShiftIfNeeded(3)
end

RunService.Heartbeat:Connect(function(dt: number)
	if ShiftQueueManager.IsEnabled() then
		ShiftQueueManager.Step(dt)
	end

	if shiftActive and #Players:GetPlayers() > 0 then
		shiftElapsedSeconds += dt
		BlackoutHuntDirector.Step(dt)

		local totalShiftSec = GameConfig.TOTAL_HOURS * GameConfig.REAL_SECONDS_PER_GAME_HOUR
		local progressFrac = math.clamp(shiftElapsedSeconds / totalShiftSec, 0, 1)

		if not BlackoutHuntDirector.IsBlackout() then
			nextAnomalyCountdown -= dt
			if nextAnomalyCountdown <= 0 then
				local scaling = getCurrentShiftScaling()
				local modeSpec = if currentDifficultyMode == "Nightmare"
					then GameConfig.DIFFICULTY_MODES.Nightmare
					else GameConfig.DIFFICULTY_MODES.Normal
				-- Nhịp độ 3 hồi: 12-01:30 AM giãn +2s làm quen, 01:30-04:00 AM chuẩn, 04:00-06:00 AM dồn dập -2.5s
				local pacingDelta = if progressFrac < 0.25
					then 2
					elseif progressFrac >= (4 / 6) then -2.5
					else 0
				local minGap = math.max(9, math.floor(scaling.AnomalySpawnMin + modeSpec.AnomalyIntervalDelta + pacingDelta))
				local maxGap = math.max(minGap + 2, math.floor(scaling.AnomalySpawnMax + modeSpec.AnomalyIntervalDelta + pacingDelta))
				nextAnomalyCountdown = math.random(minGap, maxGap)
				AnomalyManager.SpawnRandomAnomaly(nil)
			end
			if activeMutator and activeMutator.GridFlicker then
				nextGridFlickerCountdown -= dt
				if nextGridFlickerCountdown <= 0 then
					nextGridFlickerCountdown = math.random(18, 25)
					pulseUnstableGridLamp()
				end
			end
		end

		-- Sự kiện tâm lý giữa ca đúng 03:00 AM (3 kịch bản ngẫu nhiên: Khách gõ kính / Radio nhiễu / Đập cửa Kho Lạnh)
		local halfShiftSec = totalShiftSec * 0.5
		if not midShiftScareTriggered and shiftElapsedSeconds >= halfShiftSec and not BlackoutHuntDirector.IsBlackout() then
			midShiftScareTriggered = true
			local modeSpec = if currentDifficultyMode == "Nightmare"
				then GameConfig.DIFFICULTY_MODES.Nightmare
				else GameConfig.DIFFICULTY_MODES.Normal
			if math.random() <= modeSpec.MidShiftScareChance then
				BlackoutHuntDirector.TriggerMidShiftScare()
			end
		end

		-- Cao trào hồi 3 đúng 04:00 AM (Giờ Ám Quẻ: Dị thường dồn dập hơn + chớp 1 đèn báo hiệu)
		if not finalStretchTriggered and progressFrac >= (4 / 6) then
			finalStretchTriggered = true
			if not BlackoutHuntDirector.IsBlackout() then
				pulseUnstableGridLamp()
			end
			RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
				{ Key = "FinalStretch4AM", Args = {} },
				Color3.fromRGB(255, 145, 95)
			)
		end

		-- Điều kiện Thất Bại Ca Trực nếu toàn bộ nhân viên đều bị Thực Thể đánh ngất
		if StaffHealthManager.AreAllStaffKnockedOut() then
			teamWipeElapsed += dt
			if teamWipeElapsed >= GameConfig.TEAM_WIPE_GRACE_SECONDS then
				setShiftActive(false)
				teamWipeElapsed = 0
				TaskManager.DisableAllTasks()
				BlackoutHuntDirector.RestorePower("@role:AutoShutoff")
				AnomalyManager.ResetAll()
				for _, plr in ipairs(Players:GetPlayers()) do
					BlackoutHuntDirector.ForceExitLocker(plr)
					DataManager.RecordShiftLoss(plr)
					DailyRetentionManager.SyncProgressionToClient(plr, difficultyVotes[plr])
				end
				StaffHealthManager.ReviveEveryoneFull()
				if RunService:IsStudio() then
					task.spawn(GlobalLeaderboardManager.RefreshBoards)
				end
				broadcastShiftSummary(false, 0)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{ Key = "ShiftFail", Args = { GameConfig.INTERMISSION_SECONDS } },
					Color3.fromRGB(255, 70, 70)
				)
				scheduleNextShiftIfNeeded(GameConfig.INTERMISSION_SECONDS)
			end
		else
			teamWipeElapsed = 0
		end

		-- Điều kiện Chiến Thắng khi sống sót tới 06:00 AM
		if shiftActive and shiftElapsedSeconds >= totalShiftSec then
			setShiftActive(false)
			TaskManager.DisableAllTasks()
			BlackoutHuntDirector.RestorePower("@role:Dawn")
			AnomalyManager.ResetAll()
			for _, p in ipairs(Players:GetPlayers()) do
				BlackoutHuntDirector.ForceExitLocker(p)
			end
			StaffHealthManager.ReviveEveryoneFull()

			local kpiDone = TaskManager.GetCompletedCount() >= TaskManager.GetRequiredCount()
			local isFlawlessGrid = BlackoutHuntDirector.GetShiftBlackoutCount() == 0
			local flawlessBonus = if isFlawlessGrid then GameConfig.REWARDS.FlawlessGridBonusPay else 0
			local bonus = GameConfig.REWARDS.ShiftSurvivedPay
				+ (if kpiDone then GameConfig.REWARDS.KpiBonusPay else 0)
				+ flawlessBonus

			for _, plr in ipairs(Players:GetPlayers()) do
				DataManager.RecordShiftWin(plr, bonus)
				if isFlawlessGrid then
					DataManager.RecordFlawlessShift(plr)
				end
				DailyRetentionManager.IncrementQuest(plr, "DailySurvive", 1)
				BadgeManager.Award(plr, "FirstShiftSurvived")
				if currentDifficultyMode == "Nightmare" then
					BadgeManager.Award(plr, "NightmareSurvivor")
				end
				StaffHealthManager.RefreshNameBadge(plr)
				DataManager.SavePlayer(plr)
				GlobalLeaderboardManager.RecordPlayerStats(plr)
			end
			task.spawn(GlobalLeaderboardManager.RefreshBoards)
			broadcastShiftSummary(true, bonus, isFlawlessGrid, flawlessBonus)
			for _, plr in ipairs(Players:GetPlayers()) do
				DailyRetentionManager.SyncProgressionToClient(plr, difficultyVotes[plr])
			end

			if isFlawlessGrid then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{ Key = "ShiftWinFlawless", Args = { bonus, GameConfig.INTERMISSION_SECONDS } },
					Color3.fromRGB(90, 245, 145)
				)
			else
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{ Key = "ShiftWin", Args = { bonus, GameConfig.INTERMISSION_SECONDS } },
					Color3.fromRGB(90, 245, 145)
				)
			end

			scheduleNextShiftIfNeeded(GameConfig.INTERMISSION_SECONDS)
		end
	end

	hudBroadcastAcc += dt
	if hudBroadcastAcc >= 0.25 then
		hudBroadcastAcc = 0
		-- Ánh bình minh rạng đông ngoài bãi đậu xe khi bước vào 25 giây cuối (05:25 -> 06:00 AM)
		if shiftActive then
			local totalSec = GameConfig.TOTAL_HOURS * GameConfig.REAL_SECONDS_PER_GAME_HOUR
			local frac = math.clamp(shiftElapsedSeconds / totalSec, 0, 1)
			if frac >= 0.90 then
				local dawnT = math.clamp((frac - 0.90) / 0.10, 0, 1)
				Lighting.ClockTime = 1.0 + dawnT * 4.45
				Lighting.OutdoorAmbient = Color3.fromRGB(14, 18, 28):Lerp(Color3.fromRGB(54, 68, 98), dawnT)
			end
		end
		local idleClockText = if ShiftQueueManager.IsEnabled() then "SẢNH NHẬN CA" else "NGHỈ GIỮA CA"
		local clockStr = if shiftActive then formatClockText(shiftElapsedSeconds) else idleClockText
		local activeAnoms = AnomalyManager.GetActiveCount()
		local tasksDone = TaskManager.GetCompletedCount()
		local tasksRequired = TaskManager.GetRequiredCount()
		local isBlackout = BlackoutHuntDirector.IsBlackout()
		local blackoutElapsed = BlackoutHuntDirector.GetBlackoutElapsed()
		local anyStaffKnockedOut = StaffHealthManager.NeedsAnyReviveOrHeal()
		local isNightmare = currentDifficultyMode == "Nightmare"
		local stalkerPos = BlackoutHuntDirector.GetStalkerPosition()

		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			local zoneName = "Sảnh Ngoài"
			local currentZoneId = ""
			local emfDist: number? = nil
			local stalkerDist: number? = nil

			if root then
				local zId = AnomalyManager.DetectZoneAtPosition(root.Position)
				if zId and GameConfig.ZONES[zId] then
					currentZoneId = zId
					zoneName = GameConfig.ZONES[zId].DisplayName
				end
				local prof = DataManager.GetProfile(plr)
				if prof and prof.HasEMFDetector then
					emfDist = AnomalyManager.GetNearestAnomalyDistance(root.Position)
				end
				if stalkerPos then
					stalkerDist = (root.Position - stalkerPos).Magnitude
				end
			end

			RemotesInit.GetEvent("ShiftStateUpdate"):FireClient(plr, {
				ClockText = clockStr,
				ShiftActive = shiftActive,
				TasksDone = tasksDone,
				TasksRequired = tasksRequired,
				ActiveAnomalies = activeAnoms,
				MaxAnomalies = GameConfig.MAX_ACTIVE_ANOMALIES_BEFORE_BLACKOUT,
				CurrentZoneId = currentZoneId,
				CurrentZoneName = zoneName,
				IsBlackout = isBlackout,
				BlackoutElapsed = blackoutElapsed,
				AnyStaffKnockedOut = anyStaffKnockedOut,
				TeamWipeElapsed = teamWipeElapsed,
				IsNightmare = isNightmare,
				MutatorId = if activeMutator then activeMutator.Id else "",
				MutatorTitle = if activeMutator then activeMutator.Title else "",
				EMFDistance = emfDist,
				StalkerDistance = stalkerDist,
			})
		end
	end
end)

print(
	string.format(
		"[NightShiftAnomaly - Server %s] Khoi tao thanh cong! Sieu thi 24h san sang voi %d Di thuong 3D.",
		GameConfig.CURRENT_UPDATE_NAME,
		#GameConfig.ANOMALIES
	)
)
