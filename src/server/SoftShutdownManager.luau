--!strict
-- Bảo vệ CCU khi phát hành bản cập nhật mới trên Roblox LIVE (Soft-Shutdown):
-- Tự chuyển người chơi sang phòng chờ tạm rồi đưa về máy chủ mới nhất, bỏ qua êm ái trong Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local SoftShutdownManager = {}

local initialized = false
local isHoldingServer = false

local function returnPlayerToFreshServer(player: Player)
	if player.Parent ~= Players then
		return
	end
	RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
		player,
		{ Key = "SoftShutdownReturning", Args = {} },
		Color3.fromRGB(115, 235, 255)
	)
	task.wait(4.0)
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
			task.spawn(returnPlayerToFreshServer, player)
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

		-- Bắt buộc lưu và nhả SessionLock TRƯỚC khi chuyển người chơi sang phòng mới để tránh kẹt khóa 300s
		DataManager.SaveAllForShutdown()

		-- Lấy lại danh sách người chơi còn trong phòng sau khi SaveAllForShutdown() yield để tránh TeleportAsync lỗi do player đã thoát
		local activePlayers = Players:GetPlayers()
		if #activePlayers == 0 then
			return
		end

		local ok, err = pcall(function()
			local accessCode = TeleportService:ReserveServer(game.PlaceId)
			local options = Instance.new("TeleportOptions")
			local mutableOptions = (options :: unknown) :: { ReservedServerAccessCode: string }
			mutableOptions.ReservedServerAccessCode = accessCode
			options:SetTeleportData({ IsSoftShutdownHolding = true })
			TeleportService:TeleportAsync(game.PlaceId, activePlayers, options)
		end)
		if not ok then
			warn("[SoftShutdownManager] Loi ReserveServer/TeleportAsync khi dong server: " .. tostring(err))
			return
		end

		local deadline = os.clock() + 6.0
		while #Players:GetPlayers() > 0 and os.clock() < deadline do
			task.wait(0.25)
		end
	end)
end

return SoftShutdownManager
