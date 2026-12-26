--!strict
-- Bảo vệ CCU khi phát hành bản cập nhật mới trên Roblox LIVE (Soft-Shutdown):
-- Tự chuyển người chơi sang phòng chờ tạm rồi đưa về máy chủ mới nhất, bỏ qua êm ái trong Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))
local ShutdownPolicy = require(Shared:WaitForChild("ShutdownPolicy"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local SoftShutdownManager = {}

local initialized = false
local isHoldingServer = false

local function returnPlayerToFreshServer(player: Player, lockPending: boolean)
	if player.Parent ~= Players then
		return
	end
	RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
		player,
		{ Key = if lockPending then "SoftShutdownPendingLock" else "SoftShutdownReturning", Args = {} },
		Color3.fromRGB(115, 235, 255)
	)
	task.wait(ShutdownPolicy.holdDelaySeconds(lockPending))
	if player.Parent ~= Players then
		return
	end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player })
	end)
	if not ok then
		warn("[SoftShutdownManager] Khong the chuyen nguoi choi ve server moi: " .. tostring(err))
	end
end

local function inspectHoldingArrival(player: Player)
	-- Chỉ phòng ReservedServer (PrivateServerId ~= "" và PrivateServerOwnerId == 0) mới hợp lệ làm phòng chờ Soft-Shutdown, chống client spoof TeleportData trên server công cộng!
	if game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then
		return
	end
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" then
		return
	end
	local td = joinData.TeleportData
	if type(td) == "table" then
		local tdMap = (td :: unknown) :: { [string]: unknown }
		if tdMap.IsSoftShutdownHolding == true then
			isHoldingServer = true
			local lockPending = tdMap.LockPending == true
			task.spawn(returnPlayerToFreshServer, player, lockPending)
		end
	end
end

function SoftShutdownManager.Init()
	if initialized or RunService:IsStudio() then
		return
	end
	initialized = true

	Players.PlayerAdded:Connect(inspectHoldingArrival)
	for _, existing in ipairs(Players:GetPlayers()) do
		task.spawn(inspectHoldingArrival, existing)
	end

	game:BindToClose(function()
		-- Không tự chuyển vòng lặp nếu đang là phòng chờ tạm hoặc Private Server
		if isHoldingServer or game.PrivateServerId ~= "" then
			return
		end
		local list = Players:GetPlayers()
		if #list == 0 then
			return
		end

		RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
			{ Key = "SoftShutdownIncoming", Args = {} },
			Color3.fromRGB(115, 235, 255)
		)

		-- Bắt buộc lưu và nhả SessionLock TRƯỚC khi chuyển người chơi sang phòng mới (single-flight, tổng ngân sách <= 22s < 30s Roblox)
		local saveReport = DataManager.SaveAllForShutdown(ShutdownPolicy.PRIMARY_SAVE_BUDGET_SEC)

		-- Lấy lại danh sách người chơi còn trong phòng sau khi SaveAllForShutdown() yield để tránh TeleportAsync lỗi do player đã thoát
		local activePlayers = Players:GetPlayers()
		if #activePlayers == 0 then
			return
		end
		local byId: { [number]: Player } = {}
		local activeIds: { number } = {}
		for _, plr in ipairs(activePlayers) do
			byId[plr.UserId] = plr
			table.insert(activeIds, plr.UserId)
		end

		local plan = ShutdownPolicy.planTeleport(activeIds, saveReport)
		-- Thử lưu chốt song song có trần cứng 4s cho những người chưa lưu xong (không bao giờ kéo dài vượt hạn 30s)
		if #plan.delayedIds > 0 then
			warn("[SoftShutdownManager] Con " .. tostring(#plan.delayedIds) .. " ho so chua xac nhan luu xong; thu luu song song toi da 4s truoc khi chuyen phong.")
			local retryTargets: { Player } = {}
			for _, uid in ipairs(plan.delayedIds) do
				local plr = byId[uid]
				if plr and plr.Parent == Players then
					table.insert(retryTargets, plr)
				end
			end
			local recovered = DataManager.RetryShutdownPlayers(retryTargets, ShutdownPolicy.RETRY_SAVE_BUDGET_SEC)
			for uid, ok in pairs(recovered) do
				if ok then
					saveReport.saved[uid] = true
					saveReport.failed[uid] = nil
					saveReport.pending[uid] = nil
				end
			end
			local refreshedIds: { number } = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				byId[plr.UserId] = plr
				table.insert(refreshedIds, plr.UserId)
			end
			plan = ShutdownPolicy.planTeleport(refreshedIds, saveReport)
		end

		local readyPlayers: { Player } = {}
		for _, uid in ipairs(plan.readyIds) do
			local plr = byId[uid]
			if plr and plr.Parent == Players then
				table.insert(readyPlayers, plr)
			end
		end
		local delayedPlayers: { Player } = {}
		for _, uid in ipairs(plan.delayedIds) do
			local plr = byId[uid]
			if plr and plr.Parent == Players then
				table.insert(delayedPlayers, plr)
			end
		end
		if #readyPlayers == 0 and #delayedPlayers == 0 then
			return
		end

		local okReserve, accessCodeOrErr = pcall(function()
			return TeleportService:ReserveServer(game.PlaceId)
		end)
		if not okReserve or type(accessCodeOrErr) ~= "string" then
			warn("[SoftShutdownManager] Loi ReserveServer khi dong server: " .. tostring(accessCodeOrErr))
			return
		end
		local accessCode = accessCodeOrErr :: string

		local function teleportBatch(batch: { Player }, lockPending: boolean)
			if #batch == 0 then
				return
			end
			if lockPending then
				for _, plr in ipairs(batch) do
					RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
						plr,
						{ Key = "SoftShutdownPendingLock", Args = {} },
						Color3.fromRGB(255, 200, 95)
					)
				end
			end
			local okTp, tpErr = pcall(function()
				local options = Instance.new("TeleportOptions")
				local mutableOptions = (options :: unknown) :: { ReservedServerAccessCode: string }
				mutableOptions.ReservedServerAccessCode = accessCode
				options:SetTeleportData({ IsSoftShutdownHolding = true, LockPending = lockPending })
				TeleportService:TeleportAsync(game.PlaceId, batch, options)
			end)
			if not okTp then
				warn("[SoftShutdownManager] Loi TeleportAsync khi dong server: " .. tostring(tpErr))
			end
		end

		teleportBatch(readyPlayers, false)
		teleportBatch(delayedPlayers, true)

		local deadline = os.clock() + 6.0
		while #Players:GetPlayers() > 0 and os.clock() < deadline do
			task.wait(0.25)
		end
	end)
end

return SoftShutdownManager
