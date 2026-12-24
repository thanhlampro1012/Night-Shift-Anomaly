--!strict
-- Quản lý Sảnh Xếp Hàng Nhận Ca (Tùy chọn qua GameConfig.ENABLE_LOBBY_QUEUE):
-- Tạo 2 khu xếp hàng ngoài bãi đậu xe (ShiftDoor_1, ShiftDoor_2 — tối đa 5 nhân viên/ca),
-- đếm ngược 15s (rút còn 3s khi đủ 5/5), gọi ReserveServer + TeleportAsync trên LIVE hoặc vào ca trực ngay trong Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local ShiftQueueManager = {}

type QueueDoorState = {
	Spec: GameConfig.QueueDoorSpec,
	PadPart: BasePart,
	TitleLabel: TextLabel,
	StatusLabel: TextLabel,
	Members: { Player },
	MemberSet: { [Player]: boolean },
	Countdown: number,
	IsLaunching: boolean,
	OverrideStatus: string?,
	LastRenderedStatus: string,
}

local doors: { QueueDoorState } = {}
local initialized = false
local scanAcc = 0
local SCAN_INTERVAL = 0.25
local studioStartCallback: (({ Player }) -> ())? = nil
local storeModelRef: Model? = nil

function ShiftQueueManager.IsEnabled(): boolean
	return GameConfig.ENABLE_LOBBY_QUEUE == true
end

local function isPlayerQueuedAnywhere(player: Player): boolean
	for _, door in ipairs(doors) do
		if door.MemberSet[player] then
			return true
		end
	end
	return false
end

local function removePlayerFromDoor(door: QueueDoorState, player: Player)
	if not door.MemberSet[player] then
		return
	end
	door.MemberSet[player] = nil
	local idx = table.find(door.Members, player)
	if idx then
		table.remove(door.Members, idx)
	end
end

local function refreshDoorBillboard(door: QueueDoorState)
	local maxPlayers = GameConfig.LOBBY_QUEUE.MaxPlayersPerDoor
	local count = #door.Members
	local statusText = ""

	if door.OverrideStatus then
		statusText = door.OverrideStatus
	elseif count == 0 then
		statusText = string.format("Xếp hàng nhận ca: 0/%d\nBước vào ô để ghép đội!", maxPlayers)
	else
		local secs = math.max(0, math.ceil(door.Countdown))
		statusText = string.format("Nhân viên: %d/%d  |  Bắt đầu sau: %ds", count, maxPlayers, secs)
	end

	if statusText ~= door.LastRenderedStatus then
		door.LastRenderedStatus = statusText
		door.StatusLabel.Text = statusText
	end
end

local function teleportPlayersIntoStore(group: { Player })
	local spawnPos = Vector3.new(0, 3.0, 19)
	local store = storeModelRef or (Workspace:FindFirstChild("ConvenienceStore") :: Model?)
	if store then
		local structure = store:FindFirstChild("Structure")
		local staffSpawn = if structure then structure:FindFirstChild("StaffSpawn") else nil
		if staffSpawn and staffSpawn:IsA("BasePart") then
			spawnPos = staffSpawn.Position + Vector3.new(0, 3.0, 0)
		end
	end

	for idx, plr in ipairs(group) do
		if plr.Parent == Players then
			local char = plr.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if root and root:IsA("BasePart") then
				local offsetX = (idx - math.ceil(#group * 0.5)) * 2.5
				root.CFrame = CFrame.new(spawnPos + Vector3.new(offsetX, 0, 0))
			end
		end
	end
end

local function launchShiftGroup(door: QueueDoorState)
	if door.IsLaunching then
		return
	end

	local validGroup: { Player } = {}
	for _, plr in ipairs(door.Members) do
		if plr.Parent == Players then
			table.insert(validGroup, plr)
		end
	end
	table.clear(door.Members)
	table.clear(door.MemberSet)

	if #validGroup == 0 then
		door.Countdown = GameConfig.LOBBY_QUEUE.CountdownSeconds
		door.OverrideStatus = nil
		refreshDoorBillboard(door)
		return
	end

	door.IsLaunching = true
	door.OverrideStatus = string.format("Đang khởi tạo ca trực (%d NV)...", #validGroup)
	refreshDoorBillboard(door)

	local shiftPlaceId = GameConfig.SHIFT_PLACE_ID
	local usePrivateServer = shiftPlaceId > 0 and (not RunService:IsStudio())

	if usePrivateServer then
		task.spawn(function()
			local ok, err = pcall(function()
				local accessCode = TeleportService:ReserveServer(shiftPlaceId)
				local options = Instance.new("TeleportOptions")
				local mutableOptions = (options :: unknown) :: { ReservedServerAccessCode: string }
				mutableOptions.ReservedServerAccessCode = accessCode
				TeleportService:TeleportAsync(shiftPlaceId, validGroup, options)
			end)

			if not ok then
				warn("[ShiftQueueManager] Loi TeleportAsync sang server ca truc: " .. tostring(err))
				for _, plr in ipairs(validGroup) do
					if plr.Parent == Players then
						RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
							plr,
							{ Key = "QueueTeleportFail", Args = {} },
							Color3.fromRGB(255, 110, 95)
						)
					end
				end
				door.OverrideStatus = "Lỗi kết nối phòng! Thử lại..."
				refreshDoorBillboard(door)
				task.wait(2.5)
			else
				door.OverrideStatus = "Đã điều phối tổ đội sang siêu thị!"
				refreshDoorBillboard(door)
				task.wait(3.0)
			end

			door.Countdown = GameConfig.LOBBY_QUEUE.CountdownSeconds
			door.OverrideStatus = nil
			door.IsLaunching = false
			refreshDoorBillboard(door)
		end)
	else
		-- Chế độ test trong Studio (hoặc chưa cấu hình SHIFT_PLACE_ID): đưa đội vào siêu thị và mở ca ngay tại chỗ
		teleportPlayersIntoStore(validGroup)
		for _, plr in ipairs(validGroup) do
			if plr.Parent == Players then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					plr,
					{ Key = "QueueStartedStudio", Args = { door.Spec.DisplayName } },
					Color3.fromRGB(95, 240, 155)
				)
			end
		end
		if studioStartCallback then
			studioStartCallback(validGroup)
		end

		task.delay(2.0, function()
			door.Countdown = GameConfig.LOBBY_QUEUE.CountdownSeconds
			door.OverrideStatus = nil
			door.IsLaunching = false
			refreshDoorBillboard(door)
		end)
	end
end

local function buildQueueDoorVisual(folder: Folder, spec: GameConfig.QueueDoorSpec): QueueDoorState
	local padSize = GameConfig.LOBBY_QUEUE.PadSize
	local pad = Instance.new("Part")
	pad.Name = spec.Name
	pad.Anchored = true
	pad.CanCollide = true
	pad.Material = Enum.Material.SmoothPlastic
	pad.Color = Color3.fromRGB(30, 36, 46)
	pad.Size = padSize
	pad.Position = spec.Position
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.BottomSurface = Enum.SurfaceType.Smooth
	pad.Parent = folder

	local trim = Instance.new("Part")
	trim.Name = spec.Name .. "_NeonBorder"
	trim.Anchored = true
	trim.CanCollide = false
	trim.Material = Enum.Material.Neon
	trim.Color = spec.AccentColor
	trim.Size = Vector3.new(padSize.X + 0.4, 0.14, padSize.Z + 0.4)
	trim.Position = spec.Position + Vector3.new(0, 0.18, 0)
	trim.Transparency = 0.25
	trim.Parent = folder

	-- Cổng vòm nhận ca ngoài bãi đậu xe (giữ Shadows = false cho đèn phụ)
	local halfX = padSize.X * 0.5
	for sideIdx, dir in ipairs({ -1, 1 }) do
		local pillar = Instance.new("Part")
		pillar.Name = string.format("%s_Pillar_%d", spec.Name, sideIdx)
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.Material = Enum.Material.Metal
		pillar.Color = Color3.fromRGB(44, 52, 64)
		pillar.Size = Vector3.new(0.65, 8.2, 0.65)
		pillar.Position = spec.Position + Vector3.new(dir * (halfX - 0.3), 4.1, -padSize.Z * 0.5 + 0.4)
		pillar.Parent = folder
	end

	local header = Instance.new("Part")
	header.Name = spec.Name .. "_Header"
	header.Anchored = true
	header.CanCollide = false
	header.Material = Enum.Material.Metal
	header.Color = Color3.fromRGB(24, 30, 38)
	header.Size = Vector3.new(padSize.X, 1.3, 0.8)
	header.Position = spec.Position + Vector3.new(0, 8.2, -padSize.Z * 0.5 + 0.4)
	header.Parent = folder

	local decorLight = Instance.new("PointLight")
	decorLight.Name = "QueueDecorLight"
	decorLight.Color = spec.AccentColor
	decorLight.Brightness = 0.65
	decorLight.Range = 14
	decorLight.Shadows = false
	decorLight.Parent = header

	local bb = Instance.new("BillboardGui")
	bb.Name = "QueueStatusBillboard"
	bb.Size = UDim2.fromOffset(250, 74)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.MaxDistance = 110
	bb.AlwaysOnTop = false
	bb.Parent = header

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = spec.AccentColor
	stroke.Thickness = 2
	stroke.Parent = frame

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "QueueTitle"
	titleLbl.Position = UDim2.fromOffset(8, 5)
	titleLbl.Size = UDim2.new(1, -16, 0, 24)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextScaled = true
	titleLbl.TextColor3 = spec.AccentColor
	titleLbl.Text = spec.DisplayName
	titleLbl.Parent = frame

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Name = "QueueStatus"
	statusLbl.Position = UDim2.fromOffset(8, 31)
	statusLbl.Size = UDim2.new(1, -16, 1, -36)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Font = Enum.Font.GothamBold
	statusLbl.TextScaled = true
	statusLbl.TextWrapped = true
	statusLbl.TextColor3 = Color3.fromRGB(235, 245, 255)
	statusLbl.Text = ""
	statusLbl.Parent = frame

	local state: QueueDoorState = {
		Spec = spec,
		PadPart = pad,
		TitleLabel = titleLbl,
		StatusLabel = statusLbl,
		Members = {},
		MemberSet = {},
		Countdown = GameConfig.LOBBY_QUEUE.CountdownSeconds,
		IsLaunching = false,
		OverrideStatus = nil,
		LastRenderedStatus = "",
	}
	refreshDoorBillboard(state)
	return state
end

function ShiftQueueManager.CleanupPlayer(player: Player)
	for _, door in ipairs(doors) do
		removePlayerFromDoor(door, player)
		if #door.Members == 0 and not door.IsLaunching then
			door.Countdown = GameConfig.LOBBY_QUEUE.CountdownSeconds
		end
		refreshDoorBillboard(door)
	end
end

function ShiftQueueManager.Init(storeModel: Model, onStudioStartShift: (({ Player }) -> ())?)
	storeModelRef = storeModel
	studioStartCallback = onStudioStartShift
	if not ShiftQueueManager.IsEnabled() or initialized then
		return
	end
	initialized = true

	-- Khi bật Sảnh Tuyển Nhân Viên, đặt điểm hồi sinh ở bãi đậu xe trước 2 cửa xếp hàng
	local structure = storeModel:FindFirstChild("Structure")
	local innerSpawn = if structure then structure:FindFirstChild("StaffSpawn") else nil
	if innerSpawn and innerSpawn:IsA("SpawnLocation") then
		innerSpawn.Enabled = false
	end

	local existingFolder = Workspace:FindFirstChild("LobbyShiftQueues")
	if existingFolder then
		existingFolder:Destroy()
	end

	local queueFolder = Instance.new("Folder")
	queueFolder.Name = "LobbyShiftQueues"
	queueFolder.Parent = Workspace

	local parkingSpawn = Instance.new("SpawnLocation")
	parkingSpawn.Name = "LobbyParkingSpawn"
	parkingSpawn.Anchored = true
	parkingSpawn.Neutral = true
	parkingSpawn.Size = Vector3.new(10, 0.5, 8)
	parkingSpawn.Position = GameConfig.LOBBY_QUEUE.ParkingSpawnPosition
	parkingSpawn.Transparency = 1
	parkingSpawn.CanCollide = false
	parkingSpawn.Parent = queueFolder

	table.clear(doors)
	for _, spec in ipairs(GameConfig.LOBBY_QUEUE.Doors) do
		local doorState = buildQueueDoorVisual(queueFolder, spec)
		table.insert(doors, doorState)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		ShiftQueueManager.CleanupPlayer(player)
	end)
end

local function isPositionInsidePad(pos: Vector3, pad: BasePart): boolean
	local halfX = pad.Size.X * 0.5 + 0.5
	local halfZ = pad.Size.Z * 0.5 + 0.5
	local dx = math.abs(pos.X - pad.Position.X)
	local dz = math.abs(pos.Z - pad.Position.Z)
	local dy = pos.Y - pad.Position.Y
	return dx <= halfX and dz <= halfZ and dy >= -1.0 and dy <= 8.5
end

function ShiftQueueManager.Step(dt: number)
	if not initialized or not ShiftQueueManager.IsEnabled() then
		return
	end

	local maxPlayers = GameConfig.LOBBY_QUEUE.MaxPlayersPerDoor
	local fullCountdown = GameConfig.LOBBY_QUEUE.FullCountdownSeconds
	local baseCountdown = GameConfig.LOBBY_QUEUE.CountdownSeconds

	scanAcc += dt
	if scanAcc >= SCAN_INTERVAL then
		scanAcc = 0

		-- 1. Loại bỏ người đã thoát phòng hoặc bước ra khỏi khu xếp hàng
		for _, door in ipairs(doors) do
			if not door.IsLaunching then
				for i = #door.Members, 1, -1 do
					local plr = door.Members[i]
					local char = if plr.Parent == Players then plr.Character else nil
					local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
					local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
					local stillInside = plr.Parent == Players
						and hum ~= nil
						and hum.Health > 0
						and root ~= nil
						and root:IsA("BasePart")
						and isPositionInsidePad(root.Position, door.PadPart)
					if not stillInside then
						removePlayerFromDoor(door, plr)
					end
				end
			end
		end

		-- 2. Ghi nhận nhân viên mới bước vào ô ShiftDoor_1 / ShiftDoor_2 (tối đa 5/cửa)
		for _, plr in ipairs(Players:GetPlayers()) do
			if not isPlayerQueuedAnywhere(plr) and plr:GetAttribute("IsKnockedOut") ~= true then
				local char = plr.Character
				local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
				local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
				if hum and hum.Health > 0 and root and root:IsA("BasePart") then
					for _, door in ipairs(doors) do
						if
							not door.IsLaunching
							and #door.Members < maxPlayers
							and isPositionInsidePad(root.Position, door.PadPart)
						then
							door.MemberSet[plr] = true
							table.insert(door.Members, plr)
							if #door.Members >= maxPlayers and door.Countdown > fullCountdown then
								door.Countdown = fullCountdown
								for _, queuedPlr in ipairs(door.Members) do
									RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
										queuedPlr,
										{ Key = "QueueFullFast", Args = { door.Spec.DisplayName } },
										Color3.fromRGB(95, 240, 155)
									)
								end
							end
							break
						end
					end
				end
			end
		end
	end

	-- 3. Đếm ngược và phát lệnh khởi hành khi hết giờ
	for _, door in ipairs(doors) do
		if not door.IsLaunching then
			if #door.Members == 0 then
				door.Countdown = baseCountdown
			else
				door.Countdown -= dt
				if door.Countdown <= 0 then
					launchShiftGroup(door)
				end
			end
			refreshDoorBillboard(door)
		end
	end
end

return ShiftQueueManager
