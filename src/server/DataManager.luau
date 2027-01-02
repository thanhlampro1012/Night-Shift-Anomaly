--!strict
-- Quản lý DataStoreService cho Game 6 (v2.1 Hardened):
-- 1. Bảo vệ dữ liệu cũ không bị ghi đè nếu DataStore Roblox lỗi mạng tạm thời (LoadedFromStore guard).
-- 2. Chống rò rỉ bộ nhớ nếu người chơi thoát ngay khi đang tải GetAsync.
-- 3. Lưu song song (Parallel BindToClose) an toàn trước khi đóng phòng.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShutdownPolicy = require(Shared:WaitForChild("ShutdownPolicy"))

local AnalyticsTracker = require(script.Parent:WaitForChild("AnalyticsTracker"))

local DataManager = {}

local IS_STUDIO = RunService:IsStudio()
local DATASTORE_NAME = "NightShiftAnomaly_Data_v2"
local EFFECTIVE_DATASTORE_NAME = if IS_STUDIO then DATASTORE_NAME .. "_STUDIO" else DATASTORE_NAME
local DATA_SCHEMA_VERSION = 2
local SESSION_LOCK_TTL_SEC = 300
local MAX_SAVED_RECEIPTS = 50
local CURRENT_JOB_ID = if #game.JobId > 0 then game.JobId else HttpService:GenerateGUID(false)

local store: GlobalDataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(EFFECTIVE_DATASTORE_NAME)
end)

export type SessionLock = {
	jobId: string,
	lockedAt: number,
}

export type StaffProfile = {
	SessionLock: SessionLock?,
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
	GraphicsQuality: number,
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
local pendingReleaseFlags: { [Player]: boolean } = {}
local lastSaveSuccess: { [Player]: boolean } = {}
local closingPlayers: { [Player]: boolean } = {}
local loadingPlayers: { [Player]: boolean } = {}
local lockOwned: { [Player]: boolean } = {}
local releasedCleanly: { [number]: boolean } = {}
local shutdownInFlight = false
local lastShutdownReport: ShutdownPolicy.ShutdownSaveReport? = nil
local activeSaves = 0

local function defaultProfile(loadedOk: boolean): StaffProfile
	return {
		SessionLock = nil,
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
		GraphicsQuality = 2,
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
	loadingPlayers[player] = true
	lockOwned[player] = false
	releasedCleanly[player.UserId] = nil

	if store then
		local storeRef: GlobalDataStore = store
		for attempt = 1, 5 do
			local rawLoaded: unknown = nil
			local lockBusy = false
			local ok = pcall(function()
				storeRef:UpdateAsync(key, function(oldRaw: unknown): unknown
					rawLoaded = nil
					lockBusy = false
					local nowSec = os.time()
					local nextData: { [string]: unknown } = {}
					if type(oldRaw) == "table" then
						local oldTbl = oldRaw :: { [string]: unknown }
						local oldLock = oldTbl.SessionLock
						if type(oldLock) == "table" then
							local lockTbl = oldLock :: { jobId: unknown, lockedAt: unknown }
							local lockJob = if type(lockTbl.jobId) == "string" then lockTbl.jobId else ""
							local lockedAt = if type(lockTbl.lockedAt) == "number" then lockTbl.lockedAt else 0
							if lockJob ~= "" and lockJob ~= CURRENT_JOB_ID and (nowSec - lockedAt) < SESSION_LOCK_TTL_SEC then
								lockBusy = true
								return nil
							end
						end
						for k, v in pairs(oldTbl) do
							nextData[k] = v
						end
						rawLoaded = oldRaw
					end
					nextData.SchemaVersion = DATA_SCHEMA_VERSION
					nextData.SessionLock = { jobId = CURRENT_JOB_ID, lockedAt = nowSec }
					return nextData
				end)
			end)
			if ok and not lockBusy then
				prof.LoadedFromStore = true
				lockOwned[player] = true
				prof.SessionLock = { jobId = CURRENT_JOB_ID, lockedAt = os.time() }
				if type(rawLoaded) == "table" then
					local saved = rawLoaded :: { [string]: unknown }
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
						for _, rId in ipairs(saved.ProcessedReceipts :: { unknown }) do
							if type(rId) == "string" then
								table.insert(prof.ProcessedReceipts, rId)
							end
						end
					end
					if type(saved.RedeemedCodes) == "table" then
						for codeKey, isRedeemed in pairs(saved.RedeemedCodes :: { [unknown]: unknown }) do
							if type(codeKey) == "string" and isRedeemed == true then
								prof.RedeemedCodes[codeKey] = true
							end
						end
					end
					if type(saved.DiscoveredAnomalies) == "table" then
						for aId, found in pairs(saved.DiscoveredAnomalies :: { [unknown]: unknown }) do
							if type(aId) == "string" and found == true then
								prof.DiscoveredAnomalies[aId] = true
							end
						end
					end
					if type(saved.ClaimedIndexMilestones) == "table" then
						for mId, claimed in pairs(saved.ClaimedIndexMilestones :: { [unknown]: unknown }) do
							if type(mId) == "string" and claimed == true then
								prof.ClaimedIndexMilestones[mId] = true
							end
						end
					end
					prof.LoginStreak = tonumber(saved.LoginStreak) or 0
					prof.LastLoginClaimDay = tonumber(saved.LastLoginClaimDay) or 0
					prof.DailyQuestDay = tonumber(saved.DailyQuestDay) or 0
					if type(saved.DailyQuestProgress) == "table" then
						for qId, val in pairs(saved.DailyQuestProgress :: { [unknown]: unknown }) do
							if type(qId) == "string" and type(val) == "number" then
								prof.DailyQuestProgress[qId] = math.max(0, math.floor(val))
							end
						end
					end
					if type(saved.DailyQuestClaimed) == "table" then
						for qId, claimed in pairs(saved.DailyQuestClaimed :: { [unknown]: unknown }) do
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
					if
						type(saved.GraphicsQuality) == "number"
						and saved.GraphicsQuality == saved.GraphicsQuality
						and math.abs(saved.GraphicsQuality) < math.huge
					then
						prof.GraphicsQuality = math.clamp(math.floor(saved.GraphicsQuality + 0.5), 1, 3)
						prof.SettingLowSpecMode = prof.GraphicsQuality == 1
					elseif prof.SettingLowSpecMode then
						prof.GraphicsQuality = 1
					end
					if type(saved.SettingLanguage) == "string" then
						if saved.SettingLanguage == "vi" or saved.SettingLanguage == "en" then
							prof.SettingLanguage = saved.SettingLanguage
						end
					end
					if type(saved.OwnedFlashlightSkins) == "table" then
						for skinId, owned in pairs(saved.OwnedFlashlightSkins :: { [unknown]: unknown }) do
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
			if player.Parent ~= Players then
				break
			end
			task.wait(ShutdownPolicy.loadRetryDelay(attempt))
		end
	end

	loadingPlayers[player] = nil

	if player.Parent ~= Players then
		if lockOwned[player] and store then
			local storeRef: GlobalDataStore = store
			activeSaves += 1
			task.spawn(function()
				pcall(function()
					storeRef:UpdateAsync(key, function(oldRaw: unknown): unknown
						if type(oldRaw) ~= "table" then
							return nil
						end
						local oldTbl = oldRaw :: { [string]: unknown }
						local oldLock = oldTbl.SessionLock
						if type(oldLock) == "table" then
							local lockTbl = oldLock :: { jobId: unknown, lockedAt: unknown }
							if lockTbl.jobId == CURRENT_JOB_ID then
								local nextTbl = table.clone(oldTbl)
								nextTbl.SessionLock = nil
								return nextTbl
							end
						end
						return nil
					end)
				end)
				activeSaves = math.max(0, activeSaves - 1)
			end)
		end
		lockOwned[player] = nil
		return nil
	end

	profiles[player] = prof
	refreshLeaderstats(player, prof)
	return prof
end

function DataManager.IsLoading(player: Player): boolean
	return loadingPlayers[player] == true
end

function DataManager.IsReady(player: Player): boolean
	return profiles[player] ~= nil and (lockOwned[player] == true or IS_STUDIO)
end

function DataManager.SavePlayer(player: Player, releaseLock: boolean?): boolean
	local prof = profiles[player]
	if releaseLock == true and releasedCleanly[player.UserId] == true then
		return true
	end
	if not prof or not store then
		return true
	end
	if not prof.LoadedFromStore or not lockOwned[player] then
		warn("[DataManager] Bo qua SavePlayer cho " .. player.Name .. " vi chua giu SessionLock (bao ve du lieu cu).")
		return false
	end

	-- Tuần tự hóa lệnh ghi DataStore theo từng người chơi: luồng sau chỉ chờ flush mới nhất (không ghi đúp 3 lần!)
	if savingLocks[player] then
		pendingSaveFlags[player] = true
		if releaseLock == true then
			pendingReleaseFlags[player] = true
		end
		local waitUntil = os.clock() + (if releaseLock == true then 18.0 else 5.0)
		while savingLocks[player] and os.clock() < waitUntil do
			task.wait(0.05)
		end
		return lastSaveSuccess[player] == true
	end

	savingLocks[player] = true
	pendingSaveFlags[player] = nil
	pendingReleaseFlags[player] = nil
	lastSaveSuccess[player] = false
	activeSaves += 1

	local storeRef = store :: GlobalDataStore
	local key = "Staff_" .. tostring(player.UserId)
	local finalOk = false

	repeat
		local shouldRelease = (releaseLock == true) or (pendingReleaseFlags[player] == true)
		pendingSaveFlags[player] = nil
		pendingReleaseFlags[player] = nil
		local curProf = profiles[player]
		if not curProf then
			break
		end
		local data: { [string]: unknown } = {
			SchemaVersion = DATA_SCHEMA_VERSION,
			SessionLock = if shouldRelease then nil else { jobId = CURRENT_JOB_ID, lockedAt = os.time() },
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
			GraphicsQuality = curProf.GraphicsQuality,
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
		local lockStolen = false
		for _ = 1, 3 do
			local ok = pcall(function()
				storeRef:UpdateAsync(key, function(oldRaw: unknown): unknown
					lockStolen = false
					local nowSec = os.time()
					if type(oldRaw) == "table" then
						local oldData = oldRaw :: { [string]: unknown }
						local oldLock = oldData.SessionLock
						if type(oldLock) == "table" then
							local lockTbl = oldLock :: { jobId: unknown, lockedAt: unknown }
							local lockJob = if type(lockTbl.jobId) == "string" then lockTbl.jobId else ""
							local lockedAt = if type(lockTbl.lockedAt) == "number" then lockTbl.lockedAt else 0
							if lockJob ~= "" and lockJob ~= CURRENT_JOB_ID and (nowSec - lockedAt) < SESSION_LOCK_TTL_SEC then
								lockStolen = true
								return nil
							end
						end

						data.HasEMFDetector = (curProf.HasEMFDetector == true) or (oldData.HasEMFDetector == true)
						data.HasSeniorVIP = (curProf.HasSeniorVIP == true) or (oldData.HasSeniorVIP == true)
						data.HasSprintShoes = (curProf.HasSprintShoes == true) or (oldData.HasSprintShoes == true)
						data.HasHighBeam = (curProf.HasHighBeam == true) or (oldData.HasHighBeam == true)
						data.HasCoffeeBoost = (curProf.HasCoffeeBoost == true) or (oldData.HasCoffeeBoost == true)
						data.HasInventoryChiefBadge = (curProf.HasInventoryChiefBadge == true) or (oldData.HasInventoryChiefBadge == true)

						local mergedReceipts: { string } = {}
						local seenReceipts: { [string]: boolean } = {}
						if type(oldData.ProcessedReceipts) == "table" then
							for _, rId in ipairs(oldData.ProcessedReceipts :: { unknown }) do
								if type(rId) == "string" and not seenReceipts[rId] then
									seenReceipts[rId] = true
									table.insert(mergedReceipts, rId)
								end
							end
						end
						for _, rId in ipairs(curProf.ProcessedReceipts) do
							if not seenReceipts[rId] then
								seenReceipts[rId] = true
								table.insert(mergedReceipts, rId)
							end
						end
						while #mergedReceipts > MAX_SAVED_RECEIPTS do
							table.remove(mergedReceipts, 1)
						end
						data.ProcessedReceipts = mergedReceipts

						local mergedCodes: { [string]: boolean } = {}
						if type(oldData.RedeemedCodes) == "table" then
							for k, v in pairs(oldData.RedeemedCodes :: { [unknown]: unknown }) do
								if type(k) == "string" and v == true then
									mergedCodes[k] = true
								end
							end
						end
						for k, v in pairs(curProf.RedeemedCodes) do
							if v == true then
								mergedCodes[k] = true
							end
						end
						data.RedeemedCodes = mergedCodes

						local mergedAnoms: { [string]: boolean } = {}
						if type(oldData.DiscoveredAnomalies) == "table" then
							for k, v in pairs(oldData.DiscoveredAnomalies :: { [unknown]: unknown }) do
								if type(k) == "string" and v == true then
									mergedAnoms[k] = true
								end
							end
						end
						for k, v in pairs(curProf.DiscoveredAnomalies) do
							if v == true then
								mergedAnoms[k] = true
							end
						end
						data.DiscoveredAnomalies = mergedAnoms

						local mergedMilestones: { [string]: boolean } = {}
						if type(oldData.ClaimedIndexMilestones) == "table" then
							for k, v in pairs(oldData.ClaimedIndexMilestones :: { [unknown]: unknown }) do
								if type(k) == "string" and v == true then
									mergedMilestones[k] = true
								end
							end
						end
						for k, v in pairs(curProf.ClaimedIndexMilestones) do
							if v == true then
								mergedMilestones[k] = true
							end
						end
						data.ClaimedIndexMilestones = mergedMilestones

						local mergedSkins: { [string]: boolean } = { ClassicWarm = true }
						if type(oldData.OwnedFlashlightSkins) == "table" then
							for k, v in pairs(oldData.OwnedFlashlightSkins :: { [unknown]: unknown }) do
								if type(k) == "string" and v == true and GameConfig.FLASHLIGHT_SKINS[k] then
									mergedSkins[k] = true
								end
							end
						end
						for k, v in pairs(curProf.OwnedFlashlightSkins) do
							if v == true then
								mergedSkins[k] = true
							end
						end
						data.OwnedFlashlightSkins = mergedSkins
					end
					data.SchemaVersion = DATA_SCHEMA_VERSION
					data.SessionLock = if shouldRelease then nil else { jobId = CURRENT_JOB_ID, lockedAt = nowSec }
					return data
				end)
			end)
			if lockStolen then
				lockOwned[player] = false
				finalOk = false
				break
			end
			if ok then
				finalOk = true
				if shouldRelease then
					lockOwned[player] = false
					releasedCleanly[player.UserId] = true
					curProf.SessionLock = nil
				end
				break
			end
			task.wait(0.4)
		end
		lastSaveSuccess[player] = finalOk
		if shouldRelease or lockStolen then
			break
		end
	until not pendingSaveFlags[player] and not pendingReleaseFlags[player]

	activeSaves = math.max(0, activeSaves - 1)
	savingLocks[player] = nil
	pendingSaveFlags[player] = nil
	pendingReleaseFlags[player] = nil
	if closingPlayers[player] then
		profiles[player] = nil
		lastSaveSuccess[player] = nil
		loadingPlayers[player] = nil
		lockOwned[player] = nil
		closingPlayers[player] = nil
	end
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
	closingPlayers[player] = true
	DataManager.SavePlayer(player, true)
	if not savingLocks[player] then
		profiles[player] = nil
		savingLocks[player] = nil
		pendingSaveFlags[player] = nil
		pendingReleaseFlags[player] = nil
		lastSaveSuccess[player] = nil
		loadingPlayers[player] = nil
		lockOwned[player] = nil
		closingPlayers[player] = nil
	end
end

function DataManager.SaveAllForShutdown(budgetSec: number?): ShutdownPolicy.ShutdownSaveReport
	local budget = if budgetSec and budgetSec > 0
		then budgetSec
		else (if RunService:IsStudio() then 1.5 else ShutdownPolicy.PRIMARY_SAVE_BUDGET_SEC)

	-- Single-flight: cả DataManager BindToClose và SoftShutdownManager BindToClose chia sẻ đúng 1 lượt lưu shutdown.
	if shutdownInFlight then
		local waitUntil = os.clock() + budget
		while shutdownInFlight and os.clock() < waitUntil do
			task.wait(0.05)
		end
		if lastShutdownReport then
			return lastShutdownReport
		end
	elseif lastShutdownReport then
		local existing = lastShutdownReport
		for _, plr in ipairs(Players:GetPlayers()) do
			if releasedCleanly[plr.UserId] == true then
				existing.saved[plr.UserId] = true
				existing.failed[plr.UserId] = nil
				existing.pending[plr.UserId] = nil
			end
		end
		return existing
	end

	shutdownInFlight = true
	local targets: { Player } = {}
	local seenIds: { [number]: boolean } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		seenIds[plr.UserId] = true
		table.insert(targets, plr)
	end
	for plr in pairs(profiles) do
		if not seenIds[plr.UserId] then
			seenIds[plr.UserId] = true
			table.insert(targets, plr)
		end
	end
	local saved: { [number]: boolean } = {}
	local failed: { [number]: boolean } = {}
	local pending: { [number]: boolean } = {}
	local finished: { [number]: boolean } = {}
	local remaining = #targets
	for _, plr in ipairs(targets) do
		local uid = plr.UserId
		if releasedCleanly[uid] == true then
			finished[uid] = true
			saved[uid] = true
			remaining -= 1
		else
			task.spawn(function()
				local ok = DataManager.SavePlayer(plr, true)
				finished[uid] = true
				if ok or releasedCleanly[uid] == true then
					saved[uid] = true
				else
					failed[uid] = true
				end
				remaining -= 1
			end)
		end
	end
	local deadline = os.clock() + budget
	while (remaining > 0 or activeSaves > 0) and os.clock() < deadline do
		task.wait(0.1)
	end
	local pendingCount = 0
	for _, plr in ipairs(targets) do
		local uid = plr.UserId
		if releasedCleanly[uid] == true then
			saved[uid] = true
			failed[uid] = nil
			pending[uid] = nil
		elseif not finished[uid] then
			pending[uid] = true
			pendingCount += 1
		elseif failed[uid] then
			pendingCount += 1
		end
	end
	if pendingCount > 0 then
		warn("[DataManager] SaveAllForShutdown het han/chua xac nhan " .. tostring(pendingCount) .. " ho so.")
	end
	local report: ShutdownPolicy.ShutdownSaveReport = {
		saved = saved,
		failed = failed,
		pending = pending,
		pendingCount = pendingCount,
	}
	lastShutdownReport = report
	shutdownInFlight = false
	return report
end

-- Thử lưu bổ sung song song có trần thời gian cứng để BindToClose không bao giờ vượt 30s của Roblox.
function DataManager.RetryShutdownPlayers(players: { Player }, budgetSec: number?): { [number]: boolean }
	local recovered: { [number]: boolean } = {}
	if #players == 0 then
		return recovered
	end
	local budget = if budgetSec and budgetSec > 0 then budgetSec else ShutdownPolicy.RETRY_SAVE_BUDGET_SEC
	local remaining = #players
	for _, plr in ipairs(players) do
		local uid = plr.UserId
		if releasedCleanly[uid] == true then
			recovered[uid] = true
			remaining -= 1
		else
			task.spawn(function()
				local ok = DataManager.SavePlayer(plr, true)
				if ok or releasedCleanly[uid] == true then
					recovered[uid] = true
				end
				remaining -= 1
			end)
		end
	end
	local deadline = os.clock() + budget
	while remaining > 0 and os.clock() < deadline do
		task.wait(0.05)
	end
	return recovered
end

function DataManager.Init()
	task.spawn(function()
		while true do
			task.wait(120)
			for _, plr in ipairs(Players:GetPlayers()) do
				task.spawn(DataManager.SavePlayer, plr, false)
			end
		end
	end)

	game:BindToClose(function()
		DataManager.SaveAllForShutdown()
	end)
end

return DataManager
