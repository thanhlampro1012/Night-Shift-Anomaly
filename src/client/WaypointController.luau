--!strict
-- src/client/WaypointController.luau
-- Diem danh dau 3D (BillboardGui kem khoang cach) cho Tu Sat, Cau Dao Dien & Man Hinh CCTV

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LocaleConfig = require(Shared:WaitForChild("LocaleConfig"))

local WaypointController = {}

local cachedStore: Instance? = nil
local lockerLabel: TextLabel? = nil
local fuseLabel: TextLabel? = nil
local cctvLabel: TextLabel? = nil

local function makeBeacon(part: BasePart, name: string, offsetY: number, width: number, col: Color3): TextLabel
	local old = part:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = UDim2.new(0, width, 0, 28)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Enabled = false
	bb.Parent = part

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 19, 24)
	lbl.BackgroundTransparency = 0.2
	lbl.TextColor3 = col
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Text = ""
	lbl.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = 1.5
	s.Parent = lbl
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 9
	cap.MaxTextSize = 13
	cap.Parent = lbl
	return lbl
end

local function destroyBeacon(lbl: TextLabel?)
	if lbl and lbl.Parent then
		lbl.Parent:Destroy()
	end
end

local function setBeaconState(lbl: TextLabel?, visible: boolean, text: string?, color: Color3?)
	if not lbl or not lbl.Parent then
		return
	end
	local bb = lbl.Parent
	if bb and bb:IsA("BillboardGui") then
		bb.Enabled = visible
	end
	if visible and text then
		lbl.Text = text
	end
	if color then
		lbl.TextColor3 = color
		local st = lbl:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = color
		end
	end
end

local function findPartInStore(store: Instance, names: { string }): BasePart?
	for _, targetName in ipairs(names) do
		local found = store:FindFirstChild(targetName, true)
		if found and found:IsA("BasePart") then
			return found
		end
	end
	return nil
end

local function getPlayerPos(): Vector3?
	local lp = Players.LocalPlayer
	local char = if lp then lp.Character else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position
	end
	return nil
end

local function withDist(lbl: TextLabel?, text: string, myPos: Vector3?): string
	if not (lbl and myPos) then
		return text
	end
	local bb = lbl.Parent
	local part = if bb then bb.Parent else nil
	if part and part:IsA("BasePart") then
		local dist = math.floor((part.Position - myPos).Magnitude + 0.5)
		return text .. " · " .. tostring(dist) .. "m"
	end
	return text
end

function WaypointController.cleanup()
	destroyBeacon(lockerLabel)
	destroyBeacon(fuseLabel)
	destroyBeacon(cctvLabel)
	lockerLabel = nil
	fuseLabel = nil
	cctvLabel = nil
	cachedStore = nil
end

function WaypointController.update(lang: LocaleConfig.LanguageCode, isBlackout: boolean, isIntermission: boolean, hidden: boolean)
	if hidden then
		setBeaconState(lockerLabel, false, nil, nil)
		setBeaconState(fuseLabel, false, nil, nil)
		setBeaconState(cctvLabel, false, nil, nil)
		return
	end

	local store = Workspace:FindFirstChild("ConvenienceStore")
	if not store then
		return
	end
	if cachedStore ~= store then
		WaypointController.cleanup()
		cachedStore = store
	end

	if not lockerLabel or not lockerLabel.Parent then
		local locker = findPartInStore(store, { "SafeLocker_1", "SafeLocker1", "SafeLocker" })
		if locker then
			lockerLabel = makeBeacon(locker, "WpSafeLocker3D", 4.4, 138, Color3.fromRGB(125, 211, 252))
		end
	end
	if not fuseLabel or not fuseLabel.Parent then
		local fuse = findPartInStore(store, { "FuseBox", "MainFuseBox", "PowerPanel" })
		if fuse then
			fuseLabel = makeBeacon(fuse, "WpFuseBox3D", 4.0, 134, Color3.fromRGB(250, 204, 21))
		end
	end
	if not cctvLabel or not cctvLabel.Parent then
		local cctv = findPartInStore(store, { "CCTVMonitor", "CashierMonitor", "CashierCounter" })
		if cctv then
			cctvLabel = makeBeacon(cctv, "WpCctv3D", 3.8, 138, Color3.fromRGB(74, 222, 128))
		end
	end

	local myPos = getPlayerPos()
	setBeaconState(
		lockerLabel,
		isBlackout,
		withDist(lockerLabel, LocaleConfig.Get(lang, "WpLocker3D"), myPos),
		Color3.fromRGB(125, 211, 252)
	)
	setBeaconState(
		fuseLabel,
		isBlackout,
		withDist(fuseLabel, LocaleConfig.Get(lang, "WpFuse3D"), myPos),
		Color3.fromRGB(250, 204, 21)
	)
	setBeaconState(
		cctvLabel,
		(not isBlackout) and (not isIntermission),
		withDist(cctvLabel, LocaleConfig.Get(lang, "WpCctv3D"), myPos),
		Color3.fromRGB(74, 222, 128)
	)
end

return WaypointController
