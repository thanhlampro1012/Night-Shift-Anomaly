--!strict
-- Tự động dựng trọn vẹn Siêu Thị Tiện Lợi 24h Ca Đêm (5 Khu vực, Đèn huỳnh quang, Đồ vật cho đủ 40 Dị thường 3D, 3 Tủ Trốn & Cầu Dao)

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local StoreBuilder = {}

type PartProps = {
	Name: string?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Material: Enum.Material?,
	Color: Color3?,
	Size: Vector3?,
	CFrame: CFrame?,
	Position: Vector3?,
	Transparency: number?,
	Parent: Instance?,
}

local function makePart(props: PartProps): Part
	local p = Instance.new("Part")
	p.Anchored = if props.Anchored ~= nil then props.Anchored else true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Color = props.Color or Color3.fromRGB(185, 185, 190)
	p.Size = props.Size or Vector3.new(4, 1, 4)
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	if props.Transparency then
		p.Transparency = props.Transparency
	end
	p.Name = props.Name or "Part"
	p.Parent = props.Parent
	return p
end

local function attachBillboardText(parent: Instance, text: string, textColor: Color3, bgColor: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 44)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 85
	gui.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Name = "SignLabel"
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = bgColor
	lbl.BackgroundTransparency = 0.15
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = textColor
	lbl.Text = text
	lbl.Parent = gui
end

local function addSound(parent: Instance, name: string, soundId: string, vol: number, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = soundId
	s.Volume = vol
	s.Looped = looped
	s.RollOffMaxDistance = 90
	s.Parent = parent
	return s
end

local function attachSurfaceText(
	parent: BasePart,
	face: Enum.NormalId,
	text: string,
	textColor: Color3,
	bgColor: Color3,
	bgTransparency: number?,
	guiName: string?,
	labelName: string?
)
	local sgui = Instance.new("SurfaceGui")
	if guiName then
		sgui.Name = guiName
	end
	sgui.Face = face
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sgui.CanvasSize = Vector2.new(512, 128)
	sgui.LightInfluence = 0.15
	sgui.AlwaysOnTop = false
	sgui.Parent = parent

	local lbl = Instance.new("TextLabel")
	if labelName then
		lbl.Name = labelName
	end
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = bgColor
	lbl.BackgroundTransparency = if bgTransparency ~= nil then bgTransparency else 0.1
	lbl.BorderSizePixel = 0
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = textColor
	lbl.Text = text
	lbl.Parent = sgui

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = lbl
end

local function addDecorLight(parent: BasePart, color: Color3, brightness: number, range: number)
	local pl = Instance.new("PointLight")
	pl.Name = "DecorLight"
	pl.Color = color
	pl.Brightness = brightness
	pl.Range = range
	pl.Shadows = false
	pl.Parent = parent
end

local function decorateStoreStructure(structureFolder: Folder)
	-- (1) Dải bảng hiệu mặt tiền Neon xanh-cam kiểu cửa hàng tiện lợi 24h châu Á trên FrontHeaderStrip
	makePart({
		Name = "FrontNeonBand_TopGreen",
		Size = Vector3.new(59.6, 0.55, 0.14),
		Position = Vector3.new(0, 13.15, 28.46),
		Color = Color3.fromRGB(30, 215, 130),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "FrontNeonBand_MidWhite",
		Size = Vector3.new(59.6, 0.22, 0.12),
		Position = Vector3.new(0, 12.68, 28.45),
		Color = Color3.fromRGB(245, 248, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "FrontNeonBand_BotOrange",
		Size = Vector3.new(59.6, 0.55, 0.14),
		Position = Vector3.new(0, 12.20, 28.46),
		Color = Color3.fromRGB(255, 135, 35),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "FrontNeonBand_AccentGreen",
		Size = Vector3.new(59.6, 0.30, 0.12),
		Position = Vector3.new(0, 11.45, 28.45),
		Color = Color3.fromRGB(24, 175, 108),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})

	local frontSignBox = makePart({
		Name = "FrontSignCenterBox",
		Size = Vector3.new(18, 2.2, 0.32),
		Position = Vector3.new(0, 12.25, 28.60),
		Color = Color3.fromRGB(18, 26, 32),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		frontSignBox,
		Enum.NormalId.Back,
		"24/7 NIGHT MART",
		Color3.fromRGB(130, 255, 180),
		Color3.fromRGB(16, 28, 32),
		0.05
	)
	addDecorLight(frontSignBox, Color3.fromRGB(145, 240, 195), 0.7, 18)

	-- Viền Neon xanh-cam mặt trong bảng hiệu để nhìn rõ chiều sâu từ bên trong siêu thị
	makePart({
		Name = "FrontInnerNeon_Green",
		Size = Vector3.new(59.4, 0.32, 0.10),
		Position = Vector3.new(0, 12.88, 27.14),
		Color = Color3.fromRGB(30, 215, 130),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "FrontInnerNeon_Orange",
		Size = Vector3.new(59.4, 0.32, 0.10),
		Position = Vector3.new(0, 12.38, 27.14),
		Color = Color3.fromRGB(255, 135, 35),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	local frontInnerSign = makePart({
		Name = "FrontInnerSignBox",
		Size = Vector3.new(15, 1.3, 0.14),
		Position = Vector3.new(0, 11.45, 27.14),
		Color = Color3.fromRGB(20, 28, 34),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		frontInnerSign,
		Enum.NormalId.Front,
		"24/7 NIGHT MART  •  OPEN",
		Color3.fromRGB(255, 225, 145),
		Color3.fromRGB(18, 28, 34),
		0.05
	)

	-- (2) Thảm chùi chân lối vào (đặt trước cửa kính, tránh hoàn toàn BrickedExitWall & StaffSpawn)
	makePart({
		Name = "EntranceMatBorder",
		Size = Vector3.new(10.6, 0.06, 4.2),
		Position = Vector3.new(0, 0.13, 24.4),
		Color = Color3.fromRGB(24, 26, 30),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	local entranceMat = makePart({
		Name = "EntranceMatFabric",
		Size = Vector3.new(9.8, 0.08, 3.5),
		Position = Vector3.new(0, 0.14, 24.4),
		Color = Color3.fromRGB(48, 54, 62),
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		entranceMat,
		Enum.NormalId.Top,
		"WELCOME  •  24/7 MART",
		Color3.fromRGB(185, 225, 200),
		Color3.fromRGB(48, 54, 62),
		1
	)
	makePart({
		Name = "EntranceMatTrimL",
		Size = Vector3.new(0.28, 0.09, 3.5),
		Position = Vector3.new(-4.55, 0.145, 24.4),
		Color = Color3.fromRGB(32, 170, 105),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "EntranceMatTrimR",
		Size = Vector3.new(0.28, 0.09, 3.5),
		Position = Vector3.new(4.55, 0.145, 24.4),
		Color = Color3.fromRGB(235, 130, 38),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})

	-- (3) Màn hình máy POS phụ và Kệ kẹo nhỏ trên CashierDesk (tránh CashRegister, StoreRadio & Task_ScanCounter)
	makePart({
		Name = "SecondaryPOSBase",
		Size = Vector3.new(1.1, 0.14, 0.85),
		Position = Vector3.new(-18.75, 3.67, 17.35),
		Color = Color3.fromRGB(32, 36, 44),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "SecondaryPOSStand",
		Size = Vector3.new(0.28, 0.65, 0.25),
		Position = Vector3.new(-18.75, 4.02, 17.50),
		Color = Color3.fromRGB(38, 42, 50),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	local posTilt = CFrame.new(-18.75, 4.55, 17.35) * CFrame.Angles(math.rad(-10), math.rad(8), 0)
	local posFrame = makePart({
		Name = "SecondaryPOSScreenFrame",
		Size = Vector3.new(1.85, 1.15, 0.18),
		CFrame = posTilt,
		Color = Color3.fromRGB(24, 28, 34),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	local cctvPrompt = Instance.new("ProximityPrompt")
	cctvPrompt.Name = "CctvMonitorPrompt"
	cctvPrompt.ActionText = "Xem Camera CCTV 5 Khu Vực"
	cctvPrompt.ObjectText = "Màn Hình Giám Sát Quầy"
	cctvPrompt.HoldDuration = 0.2
	cctvPrompt.MaxActivationDistance = 6.0
	cctvPrompt.UIOffset = Vector2.new(0, -32)
	cctvPrompt.RequiresLineOfSight = false
	cctvPrompt.Parent = posFrame
	local posGlow = makePart({
		Name = "SecondaryPOSScreenGlow",
		Size = Vector3.new(1.65, 0.95, 0.06),
		CFrame = posTilt * CFrame.new(0, 0, -0.09),
		Color = Color3.fromRGB(38, 165, 138),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		posGlow,
		Enum.NormalId.Front,
		"POS #02  •  READY\nSHIFT ACTIVE",
		Color3.fromRGB(225, 255, 245),
		Color3.fromRGB(18, 62, 58),
		0.15
	)
	addDecorLight(posGlow, Color3.fromRGB(95, 230, 195), 0.35, 7)

	-- Kệ kẹo mini 2 tầng ở góc trái quầy thu ngân (X = -23.75)
	makePart({
		Name = "CandyRackBack",
		Size = Vector3.new(2.05, 1.45, 0.14),
		Position = Vector3.new(-23.75, 4.32, 17.45),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "CandyRackTrayBottom",
		Size = Vector3.new(2.05, 0.12, 1.35),
		Position = Vector3.new(-23.75, 3.66, 16.82),
		Color = Color3.fromRGB(58, 64, 76),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "CandyRackTrayTop",
		Size = Vector3.new(2.05, 0.10, 1.10),
		Position = Vector3.new(-23.75, 4.30, 16.92),
		Color = Color3.fromRGB(58, 64, 76),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	local candyHeader = makePart({
		Name = "CandyRackHeader",
		Size = Vector3.new(2.05, 0.34, 0.18),
		Position = Vector3.new(-23.75, 5.18, 17.42),
		Color = Color3.fromRGB(225, 78, 52),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		candyHeader,
		Enum.NormalId.Front,
		"CANDY & GUM",
		Color3.fromRGB(255, 248, 215),
		Color3.fromRGB(215, 68, 45),
		0.05
	)

	local candyColors = {
		Color3.fromRGB(235, 75, 85),
		Color3.fromRGB(245, 175, 45),
		Color3.fromRGB(70, 200, 145),
		Color3.fromRGB(85, 165, 245),
		Color3.fromRGB(185, 95, 235),
		Color3.fromRGB(245, 120, 175),
	}
	for tier = 1, 2 do
		local yPos = if tier == 1 then 3.92 else 4.56
		local zPos = if tier == 1 then 16.65 else 16.85
		for slot = 1, 3 do
			local colorIdx = (tier - 1) * 3 + slot
			makePart({
				Name = string.format("CandyPack_%d_%d", tier, slot),
				Size = Vector3.new(0.52, 0.40, 0.72),
				Position = Vector3.new(-24.38 + (slot - 1) * 0.63, yPos, zPos),
				Color = candyColors[colorIdx],
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = structureFolder,
			})
		end
	end

	-- (4) Các dãy hộp thực phẩm khô nhiều màu trên ShelfB_Main (X=14, Y=0..6.5, Z=-5..13)
	for trimIdx, trimY in ipairs({ 1.15, 3.05, 4.95 }) do
		makePart({
			Name = "ShelfB_Trim_" .. tostring(trimIdx),
			Size = Vector3.new(2.94, 0.14, 17.8),
			Position = Vector3.new(14, trimY, 4),
			Color = Color3.fromRGB(160, 168, 178),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = structureFolder,
		})
	end

	local dryFoodPalette = {
		Color3.fromRGB(235, 185, 48), -- Hộp ngũ cốc vàng
		Color3.fromRGB(210, 62, 58), -- Mì cay đỏ
		Color3.fromRGB(64, 175, 112), -- Trà xanh / rong biển
		Color3.fromRGB(58, 132, 215), -- Bánh quy xanh dương
		Color3.fromRGB(238, 128, 45), -- Snack cam
		Color3.fromRGB(228, 214, 178), -- Hộp bánh quy kem
		Color3.fromRGB(152, 82, 195), -- Khoai môn tím
	}
	local shelfBTiers = { 1.80, 3.70, 5.60 }
	local shelfBBays = { -3.2, 0.4, 4.0, 7.6, 11.2 }
	for tierIdx, tierY in ipairs(shelfBTiers) do
		for bayIdx, bayZ in ipairs(shelfBBays) do
			local paletteIdx = ((tierIdx * 3 + bayIdx - 1) % #dryFoodPalette) + 1
			makePart({
				Name = string.format("ShelfB_DryFood_%d_%d", tierIdx, bayIdx),
				Size = Vector3.new(3.08, 1.14, 2.72),
				Position = Vector3.new(14, tierY, bayZ),
				Color = dryFoodPalette[paletteIdx],
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = structureFolder,
			})
		end
	end

	local shelfBHeader = makePart({
		Name = "ShelfB_TopHeader",
		Size = Vector3.new(0.28, 0.72, 9.2),
		Position = Vector3.new(14, 6.86, 4),
		Color = Color3.fromRGB(28, 108, 72),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		shelfBHeader,
		Enum.NormalId.Left,
		"ĐỒ KHÔ  •  MÌ & SNACK",
		Color3.fromRGB(255, 245, 200),
		Color3.fromRGB(24, 92, 62),
		0.05
	)
	attachSurfaceText(
		shelfBHeader,
		Enum.NormalId.Right,
		"ĐỒ KHÔ  •  MÌ & SNACK",
		Color3.fromRGB(255, 245, 200),
		Color3.fromRGB(24, 92, 62),
		0.05
	)

	-- (5) Vạch kẻ sàn vàng-đen cảnh báo trước FuseBox (FuseBox tại X=23.5, Z=-30.2)
	local hazardPad = makePart({
		Name = "FuseHazardPad",
		Size = Vector3.new(5.6, 0.04, 3.2),
		Position = Vector3.new(23.5, 0.12, -27.7),
		Color = Color3.fromRGB(28, 30, 34),
		Material = Enum.Material.Concrete,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		hazardPad,
		Enum.NormalId.Top,
		"CAUTION  •  HIGH VOLTAGE",
		Color3.fromRGB(245, 205, 45),
		Color3.fromRGB(28, 30, 34),
		1
	)
	for stripeIdx = 1, 7 do
		local isYellow = (stripeIdx % 2) == 1
		makePart({
			Name = "FuseHazardStripe_" .. tostring(stripeIdx),
			Size = Vector3.new(0.76, 0.06, 0.44),
			Position = Vector3.new(20.9 + (stripeIdx - 1) * 0.86, 0.14, -26.25),
			Color = if isYellow then Color3.fromRGB(240, 198, 32) else Color3.fromRGB(20, 22, 26),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = structureFolder,
		})
	end
	makePart({
		Name = "FuseHazardSideL",
		Size = Vector3.new(0.26, 0.06, 2.8),
		Position = Vector3.new(20.82, 0.14, -27.85),
		Color = Color3.fromRGB(240, 198, 32),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "FuseHazardSideR",
		Size = Vector3.new(0.26, 0.06, 2.8),
		Position = Vector3.new(26.18, 0.14, -27.85),
		Color = Color3.fromRGB(240, 198, 32),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	local fuseStatusLED = makePart({
		Name = "FuseStatusLED",
		Size = Vector3.new(1.5, 0.18, 0.18),
		Position = Vector3.new(23.5, 7.65, -30.8),
		Color = Color3.fromRGB(255, 175, 42),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	addDecorLight(fuseStatusLED, Color3.fromRGB(255, 175, 55), 0.25, 7)

	-- (6) Bảng hiệu STAFF ONLY / WC cuối hành lang & khung cửa WC trang trí trên tường phải
	local staffWCSign = makePart({
		Name = "HallwayStaffWCSign",
		Size = Vector3.new(6.2, 1.45, 0.28),
		Position = Vector3.new(19.4, 10.5, -30.78),
		Color = Color3.fromRGB(24, 28, 36),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		staffWCSign,
		Enum.NormalId.Back,
		"STAFF ONLY  /  WC",
		Color3.fromRGB(255, 240, 235),
		Color3.fromRGB(145, 26, 32),
		0.08
	)
	makePart({
		Name = "HallwayStaffWCTrim",
		Size = Vector3.new(6.3, 0.16, 0.30),
		Position = Vector3.new(19.4, 9.72, -30.78),
		Color = Color3.fromRGB(245, 85, 75),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = structureFolder,
	})
	addDecorLight(staffWCSign, Color3.fromRGB(255, 115, 95), 0.35, 10)

	makePart({
		Name = "HallwayWCDoorFrame",
		Size = Vector3.new(0.28, 8.6, 4.6),
		Position = Vector3.new(28.84, 4.3, -27.4),
		Color = Color3.fromRGB(68, 74, 84),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	local wcDoor = makePart({
		Name = "HallwayWCDoor",
		Size = Vector3.new(0.24, 8.2, 4.1),
		Position = Vector3.new(28.76, 4.2, -27.4),
		Color = Color3.fromRGB(135, 144, 155),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		wcDoor,
		Enum.NormalId.Left,
		"WC",
		Color3.fromRGB(235, 242, 250),
		Color3.fromRGB(38, 46, 58),
		0.85
	)
	makePart({
		Name = "HallwayWCDoorHandle",
		Size = Vector3.new(0.22, 0.20, 0.72),
		Position = Vector3.new(28.58, 3.85, -25.85),
		Color = Color3.fromRGB(205, 210, 218),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})

	-- (7) Hiệu ứng mưa đêm nhẹ ngoài cửa kính mặt tiền (tự động tắt trên Client khi bật Low-Spec Mobile Mode)
	local rainEmitterPart = makePart({
		Name = "OutsideRainEmitter",
		Size = Vector3.new(62, 0.2, 12),
		Position = Vector3.new(0, 14.5, 34.5),
		Transparency = 1,
		CanCollide = false,
		Parent = structureFolder,
	})
	rainEmitterPart.CanQuery = false
	rainEmitterPart.CanTouch = false

	local rainFx = Instance.new("ParticleEmitter")
	rainFx.Name = "NightRainParticles"
	rainFx.EmissionDirection = Enum.NormalId.Bottom
	rainFx.Rate = 48
	rainFx.Lifetime = NumberRange.new(0.85, 1.15)
	rainFx.Speed = NumberRange.new(26, 34)
	rainFx.SpreadAngle = Vector2.new(3, 3)
	rainFx.Size = NumberSequence.new(0.14)
	rainFx.Squash = NumberSequence.new(2.4)
	rainFx.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.8, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	rainFx.Color = ColorSequence.new(Color3.fromRGB(185, 215, 245))
	rainFx.LightEmission = 0.2
	rainFx.Parent = rainEmitterPart

	-- Tiếng mưa đêm rì rào ngoài cửa kính mặt tiền (chỉ nghe rõ khi đứng gần khu cửa kính)
	local rainSnd = addSound(rainEmitterPart, "OutsideRainSound", GameConfig.SOUNDS.FluorescentHum, 0.14, true)
	rainSnd.PlaybackSpeed = 2.55
	rainSnd.RollOffMinDistance = 10
	rainSnd.RollOffMaxDistance = 54
	local rainEq = Instance.new("EqualizerSoundEffect")
	rainEq.LowGain = -14
	rainEq.MidGain = -6
	rainEq.HighGain = 8
	rainEq.Parent = rainSnd
	rainSnd:Play()

	-- (8) Khung nhôm cửa kính mặt tiền, khung cửa trượt tự động & biển Neon OPEN 24H
	for mIdx, mx in ipairs({ -24, -15, -6, 6, 15, 24 }) do
		makePart({
			Name = "FrontGlassMullion_" .. tostring(mIdx),
			Size = Vector3.new(0.24, 11.0, 0.22),
			Position = Vector3.new(mx, 5.5, 27.82),
			Color = Color3.fromRGB(42, 48, 56),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = structureFolder,
		})
	end
	makePart({
		Name = "SlidingDoorHeaderRail",
		Size = Vector3.new(12.2, 0.30, 0.28),
		Position = Vector3.new(0, 8.6, 27.82),
		Color = Color3.fromRGB(36, 42, 50),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	local openWindowSign = makePart({
		Name = "WindowOpen24Sign",
		Size = Vector3.new(4.2, 1.35, 0.14),
		Position = Vector3.new(-19.5, 8.4, 27.45),
		Color = Color3.fromRGB(22, 26, 34),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		openWindowSign,
		Enum.NormalId.Front,
		"OPEN 24H",
		Color3.fromRGB(255, 92, 115),
		Color3.fromRGB(18, 22, 30),
		0.08
	)
	attachSurfaceText(
		openWindowSign,
		Enum.NormalId.Back,
		"OPEN 24H",
		Color3.fromRGB(255, 92, 115),
		Color3.fromRGB(18, 22, 30),
		0.08
	)
	addDecorLight(openWindowSign, Color3.fromRGB(255, 105, 130), 0.35, 9)

	-- (9) Hai cột đèn đường đêm ngoài bãi đậu xe (chiếu ánh vàng ấm qua màn mưa, Shadows = false) & vạch đỗ xe
	for lampIdx, lx in ipairs({ -19, 19 }) do
		makePart({
			Name = "OutsideStreetPole_" .. tostring(lampIdx),
			Size = Vector3.new(0.65, 15.0, 0.65),
			Position = Vector3.new(lx, 7.0, 48.0),
			Color = Color3.fromRGB(48, 52, 60),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = structureFolder,
		})
		local headDir = if lx < 0 then 1.4 else -1.4
		local lampHead = makePart({
			Name = "OutsideStreetLampHead_" .. tostring(lampIdx),
			Size = Vector3.new(2.6, 0.45, 1.1),
			Position = Vector3.new(lx + headDir, 14.3, 48.0),
			Color = Color3.fromRGB(255, 205, 125),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = structureFolder,
		})
		addDecorLight(lampHead, Color3.fromRGB(255, 195, 115), 1.05, 36)
	end
	for lineIdx, px in ipairs({ -26, -20, 20, 26 }) do
		makePart({
			Name = "ParkingLine_" .. tostring(lineIdx),
			Size = Vector3.new(0.28, 0.04, 8.5),
			Position = Vector3.new(px, -0.48, 42.0),
			Color = Color3.fromRGB(215, 220, 225),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = structureFolder,
		})
	end

	-- (10) Ống thông gió trần công nghiệp & Biển treo chỉ dẫn 2 lối phòng sau (Kho Lạnh & Hành Lang WC)
	for dIdx, dx in ipairs({ -12.0, 8.0 }) do
		makePart({
			Name = "CeilingHvacDuct_" .. tostring(dIdx),
			Size = Vector3.new(1.1, 0.65, 30.0),
			Position = Vector3.new(dx, 13.15, 4.0),
			Color = Color3.fromRGB(132, 138, 148),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = structureFolder,
		})
	end
	local coldDoorSign = makePart({
		Name = "OverheadSign_ColdRoom",
		Size = Vector3.new(7.4, 1.15, 0.24),
		Position = Vector3.new(-18.5, 11.8, -12.5),
		Color = Color3.fromRGB(20, 44, 64),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		coldDoorSign,
		Enum.NormalId.Back,
		"KHO LẠNH  •  COLD ROOM",
		Color3.fromRGB(155, 235, 255),
		Color3.fromRGB(18, 40, 58),
		0.06
	)
	attachSurfaceText(
		coldDoorSign,
		Enum.NormalId.Front,
		"SẢNH SIÊU THỊ  •  MAIN STORE",
		Color3.fromRGB(205, 245, 235),
		Color3.fromRGB(18, 40, 58),
		0.06
	)
	local wcHallSign = makePart({
		Name = "OverheadSign_HallwayWC",
		Size = Vector3.new(9.2, 1.15, 0.24),
		Position = Vector3.new(16.5, 11.8, -12.5),
		Color = Color3.fromRGB(58, 30, 24),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		wcHallSign,
		Enum.NormalId.Back,
		"WC • TỦ SẮT • CẦU DAO",
		Color3.fromRGB(255, 225, 125),
		Color3.fromRGB(52, 26, 20),
		0.06
	)
	attachSurfaceText(
		wcHallSign,
		Enum.NormalId.Front,
		"SẢNH SIÊU THỊ  •  MAIN STORE",
		Color3.fromRGB(255, 232, 175),
		Color3.fromRGB(52, 26, 20),
		0.06
	)

	-- (11) Góc quầy pha cà phê & nước nóng 24h sát kính trái (tách thoáng khỏi Quầy Thu Ngân & BXH)
	makePart({
		Name = "CoffeeCornerCounter",
		Size = Vector3.new(5.6, 3.1, 2.1),
		Position = Vector3.new(-21.5, 1.55, 25.5),
		Color = Color3.fromRGB(64, 52, 46),
		Material = Enum.Material.WoodPlanks,
		Parent = structureFolder,
	})
	local coffeeMachine = makePart({
		Name = "CoffeeMakerUnit",
		Size = Vector3.new(1.8, 1.7, 1.3),
		Position = Vector3.new(-22.8, 3.95, 25.6),
		Color = Color3.fromRGB(34, 38, 46),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		coffeeMachine,
		Enum.NormalId.Front,
		"FRESH BREW\n24H COFFEE",
		Color3.fromRGB(255, 220, 145),
		Color3.fromRGB(30, 24, 22),
		0.1
	)
	makePart({
		Name = "CupDispenserStack",
		Size = Vector3.new(1.2, 1.1, 1.0),
		Position = Vector3.new(-20.2, 3.65, 25.6),
		Color = Color3.fromRGB(235, 232, 222),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})

	-- (12) Dải đèn dẫn lối khẩn cấp trên sàn (ẩn lúc có điện, tự phát sáng đỏ-cam mờ dẫn về Tủ Sắt & Cầu Dao khi Blackout, 0 PointLight)
	local emergencyStrips = {
		{ Pos = Vector3.new(6.8, 0.13, 10.0), Size = Vector3.new(0.42, 0.04, 6.2) },
		{ Pos = Vector3.new(6.8, 0.13, 1.0), Size = Vector3.new(0.42, 0.04, 6.2) },
		{ Pos = Vector3.new(6.8, 0.13, -7.8), Size = Vector3.new(0.42, 0.04, 5.2) },
		{ Pos = Vector3.new(12.2, 0.13, -10.5), Size = Vector3.new(9.6, 0.04, 0.42) },
		{ Pos = Vector3.new(18.2, 0.13, -14.8), Size = Vector3.new(0.42, 0.04, 6.4) },
		{ Pos = Vector3.new(21.0, 0.13, -22.2), Size = Vector3.new(0.42, 0.04, 6.2) },
	}
	for sIdx, stripInfo in ipairs(emergencyStrips) do
		local strip = makePart({
			Name = "EmergencyFloorStrip_" .. tostring(sIdx),
			Size = stripInfo.Size,
			Position = stripInfo.Pos,
			Color = Color3.fromRGB(245, 72, 48),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			Parent = structureFolder,
		})
		strip.CanQuery = false
		strip.CanTouch = false
	end

	-- (13) Nâng cấp Mỹ Thuật 3D: Chân tường tối, nẹp gạch hành lang, kệ nước Kệ A, kính chắn & máy quét Quầy, khe thông gió 3 Tủ Sắt
	makePart({
		Name = "WallBaseboard_Back",
		Size = Vector3.new(58.4, 0.65, 0.14),
		Position = Vector3.new(0, 0.42, -30.84),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "WallBaseboard_Left",
		Size = Vector3.new(0.14, 0.65, 58.6),
		Position = Vector3.new(-28.84, 0.42, -2),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "WallBaseboard_Right",
		Size = Vector3.new(0.14, 0.65, 58.6),
		Position = Vector3.new(28.84, 0.42, -2),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})

	-- Nẹp sàn phân làn hành lang (tăng cảm giác chiều sâu gạch siêu thị dưới ánh đèn pin)
	for runnerIdx, rx in ipairs({ -12.2, 6.8 }) do
		makePart({
			Name = "FloorAisleRunner_" .. tostring(runnerIdx),
			Size = Vector3.new(1.5, 0.02, 32.0),
			Position = Vector3.new(rx, 0.11, 4.0),
			Color = Color3.fromRGB(184, 190, 188),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = structureFolder,
		})
	end

	-- Chi tiết giá đỡ, biển đầu kệ & dãy chai tầng thấp cho ShelfA_1 & ShelfA_2 (tránh hoàn toàn Y=4.2 của ShelfADrink_1..6)
	local lowDrinkColors = {
		Color3.fromRGB(42, 165, 118),
		Color3.fromRGB(232, 145, 42),
		Color3.fromRGB(195, 58, 68),
	}
	for sIdx, xPos in ipairs({ -8.5, -1.0 }) do
		for tIdx, trimY in ipairs({ 1.12, 2.75, 5.45 }) do
			makePart({
				Name = string.format("ShelfA_%d_Trim_%d", sIdx, tIdx),
				Size = Vector3.new(2.74, 0.12, 15.8),
				Position = Vector3.new(xPos, trimY, -1),
				Color = Color3.fromRGB(148, 158, 170),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = structureFolder,
			})
		end
		local shelfAHeader = makePart({
			Name = "ShelfA_TopHeader_" .. tostring(sIdx),
			Size = Vector3.new(0.26, 0.68, 8.4),
			Position = Vector3.new(xPos, 6.84, -1),
			Color = Color3.fromRGB(22, 82, 128),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = structureFolder,
		})
		attachSurfaceText(
			shelfAHeader,
			Enum.NormalId.Left,
			"NƯỚC GIẢI KHÁT  •  COLD DRINKS",
			Color3.fromRGB(215, 245, 255),
			Color3.fromRGB(18, 68, 108),
			0.05
		)
		attachSurfaceText(
			shelfAHeader,
			Enum.NormalId.Right,
			"NƯỚC GIẢI KHÁT  •  COLD DRINKS",
			Color3.fromRGB(215, 245, 255),
			Color3.fromRGB(18, 68, 108),
			0.05
		)
		for bayIdx, bayZ in ipairs({ -5.5, -1.0, 3.5 }) do
			makePart({
				Name = string.format("ShelfA_%d_LowPack_%d", sIdx, bayIdx),
				Size = Vector3.new(2.84, 0.94, 2.65),
				Position = Vector3.new(xPos, 1.66, bayZ),
				Color = lowDrinkColors[((sIdx + bayIdx) % #lowDrinkColors) + 1],
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = structureFolder,
			})
		end
	end

	-- Quầy Thu Ngân chân thực: kính chắn chống bụi, máy quét mã vạch tia laser đỏ mờ & tủ đựng đồ sau lưng quầy
	makePart({
		Name = "CounterGlassShield",
		Size = Vector3.new(5.4, 2.2, 0.08),
		Position = Vector3.new(-16.0, 4.75, 15.36),
		Color = Color3.fromRGB(195, 232, 245),
		Material = Enum.Material.Glass,
		Transparency = 0.78,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "BarcodeScannerPad",
		Size = Vector3.new(0.85, 0.08, 0.75),
		Position = Vector3.new(-13.9, 3.64, 16.0),
		Color = Color3.fromRGB(28, 32, 38),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "BarcodeScannerLaser",
		Size = Vector3.new(0.55, 0.04, 0.08),
		Position = Vector3.new(-13.9, 3.70, 16.0),
		Color = Color3.fromRGB(255, 45, 55),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "CashierBackCabinet",
		Size = Vector3.new(1.5, 3.6, 6.8),
		Position = Vector3.new(-27.95, 1.8, 17.0),
		Color = Color3.fromRGB(48, 54, 66),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})

	-- Khe thông gió 3D & tay nắm inox mặt trước 3 Tủ Sắt An Toàn (đồng bộ với khung nhìn khe gió khi trốn!)
	for lockerIdx, lx in ipairs({ 6.0, 10.6, 15.2 }) do
		for ventIdx = 1, 3 do
			makePart({
				Name = string.format("SafeLocker_%d_Vent_%d", lockerIdx, ventIdx),
				Size = Vector3.new(2.2, 0.16, 0.08),
				Position = Vector3.new(lx, 6.45 - (ventIdx - 1) * 0.42, -27.37),
				Color = Color3.fromRGB(16, 20, 28),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = structureFolder,
			})
		end
		makePart({
			Name = string.format("SafeLocker_%d_Handle", lockerIdx),
			Size = Vector3.new(0.18, 0.78, 0.18),
			Position = Vector3.new(lx + 1.25, 4.1, -27.32),
			Color = Color3.fromRGB(195, 205, 218),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = structureFolder,
		})
	end

	-- (14) Bối cảnh bãi đậu xe đêm ngoài cửa kính: Xe giao hàng bật đèn pha qua màn mưa & Trụ biển cao 24H MART
	local vanCF = CFrame.new(-28.0, 2.4, 56.0) * CFrame.Angles(0, math.rad(22), 0)
	makePart({
		Name = "DeliveryVan_Cargo",
		Size = Vector3.new(6.8, 5.4, 12.2),
		CFrame = vanCF,
		Color = Color3.fromRGB(205, 212, 220),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "DeliveryVan_Cab",
		Size = Vector3.new(6.4, 3.8, 4.2),
		CFrame = vanCF * CFrame.new(0, -0.7, -8.1),
		Color = Color3.fromRGB(48, 128, 92),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "DeliveryVan_Windshield",
		Size = Vector3.new(5.6, 1.8, 0.25),
		CFrame = vanCF * CFrame.new(0, 0.2, -10.15),
		Color = Color3.fromRGB(22, 32, 44),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CanCollide = false,
		Parent = structureFolder,
	})
	for hlIdx, hx in ipairs({ -2.2, 2.2 }) do
		local headlight = makePart({
			Name = "DeliveryVan_Headlight_" .. tostring(hlIdx),
			Size = Vector3.new(1.1, 0.6, 0.2),
			CFrame = vanCF * CFrame.new(hx, -1.35, -10.22),
			Color = Color3.fromRGB(255, 232, 165),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = structureFolder,
		})
		if hlIdx == 1 then
			addDecorLight(headlight, Color3.fromRGB(255, 220, 145), 0.85, 24)
		end
	end

	makePart({
		Name = "RoadsidePylon_Pole",
		Size = Vector3.new(1.1, 18.0, 1.1),
		Position = Vector3.new(25.0, 8.5, 56.0),
		Color = Color3.fromRGB(52, 58, 68),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = structureFolder,
	})
	local pylonBox = makePart({
		Name = "RoadsidePylon_SignBox",
		Size = Vector3.new(8.2, 4.4, 1.2),
		Position = Vector3.new(25.0, 17.5, 56.0),
		Color = Color3.fromRGB(18, 28, 34),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = structureFolder,
	})
	attachSurfaceText(
		pylonBox,
		Enum.NormalId.Front,
		"24H\nNIGHT MART",
		Color3.fromRGB(130, 255, 185),
		Color3.fromRGB(16, 36, 34),
		0.05
	)
	attachSurfaceText(
		pylonBox,
		Enum.NormalId.Back,
		"24H\nNIGHT MART",
		Color3.fromRGB(130, 255, 185),
		Color3.fromRGB(16, 36, 34),
		0.05
	)
	addDecorLight(pylonBox, Color3.fromRGB(95, 235, 165), 0.9, 26)
end

function StoreBuilder.SetupLighting()
	Lighting.ClockTime = 1.0
	Lighting.Brightness = 0.45
	Lighting.Ambient = Color3.fromRGB(18, 22, 30)
	Lighting.OutdoorAmbient = Color3.fromRGB(14, 18, 28)
	Lighting.GlobalShadows = true

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.26
	atmosphere.Color = Color3.fromRGB(34, 40, 52)
	atmosphere.Decay = Color3.fromRGB(16, 20, 28)
	atmosphere.Parent = Lighting

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Contrast = 0.16
	cc.Saturation = -0.14
	cc.Parent = Lighting

	local bloom = Lighting:FindFirstChild("NightShiftBloom") :: BloomEffect?
	if not bloom then
		local createdBloom = Instance.new("BloomEffect")
		createdBloom.Name = "NightShiftBloom"
		createdBloom.Parent = Lighting
		bloom = createdBloom
	end
	if bloom then
		bloom.Enabled = true
		bloom.Intensity = 0.28
		bloom.Size = 18
		bloom.Threshold = 1.15
	end
end

function StoreBuilder.EnsureStore(): Model
	local existing = Workspace:FindFirstChild("ConvenienceStore") :: Model?
	if existing then
		return existing
	end

	local store = Instance.new("Model")
	store.Name = "ConvenienceStore"
	store:SetAttribute("ShiftActive", false)
	pcall(function()
		store.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	store.Parent = Workspace

	local structureFolder = Instance.new("Folder")
	structureFolder.Name = "Structure"
	structureFolder.Parent = store

	local anomalyProps = Instance.new("Folder")
	anomalyProps.Name = "AnomalyProps"
	anomalyProps.Parent = store

	local ceilingLights = Instance.new("Folder")
	ceilingLights.Name = "CeilingLights"
	ceilingLights.Parent = store

	local taskPoints = Instance.new("Folder")
	taskPoints.Name = "TaskPoints"
	taskPoints.Parent = store

	local lockersFolder = Instance.new("Folder")
	lockersFolder.Name = "SafeLockers"
	lockersFolder.Parent = store

	-- 1. Nền gạch sáng siêu thị, Sân nhựa bên ngoài, Trần nhà và 4 Bức tường bao
	makePart({
		Name = "OutsideParking",
		Size = Vector3.new(120, 1, 120),
		Position = Vector3.new(0, -1.0, 10),
		Color = Color3.fromRGB(36, 38, 44),
		Material = Enum.Material.Asphalt,
		Parent = structureFolder,
	})

	local floorPart = makePart({
		Name = "StoreTileFloor",
		Size = Vector3.new(60, 1, 60),
		Position = Vector3.new(0, -0.4, -2),
		Color = Color3.fromRGB(218, 220, 212),
		Material = Enum.Material.Marble,
		Parent = structureFolder,
	})
	store.PrimaryPart = floorPart

	-- Loa âm thanh trung tâm của siêu thị (có tinh chỉnh Equalizer tạo độ dày chân thực)
	local humSnd = addSound(floorPart, "FluorescentHum", GameConfig.SOUNDS.FluorescentHum, 0.14, true)
	local humEq = Instance.new("EqualizerSoundEffect")
	humEq.LowGain = -6
	humEq.MidGain = -4
	humEq.HighGain = 2
	humEq.Parent = humSnd
	humSnd:Play()

	addSound(floorPart, "AnomalyClearedSound", GameConfig.SOUNDS.AnomalyCleared, 0.75, false)
	addSound(floorPart, "FalseReportSound", GameConfig.SOUNDS.FalseReportBuzz, 0.75, false)

	local blackoutSnd = addSound(floorPart, "BlackoutSlamSound", GameConfig.SOUNDS.BlackoutSlam, 0.95, false)
	blackoutSnd.PlaybackSpeed = 0.72
	local blackoutEq = Instance.new("EqualizerSoundEffect")
	blackoutEq.LowGain = 8
	blackoutEq.MidGain = 1
	blackoutEq.HighGain = -4
	blackoutEq.Parent = blackoutSnd

	addSound(floorPart, "PowerRestoredSound", GameConfig.SOUNDS.PowerRestored, 0.85, false)
	local chimeSnd = addSound(floorPart, "DoorChimeSound", GameConfig.SOUNDS.DoorChime3AM, 0.65, false)
	chimeSnd.PlaybackSpeed = 1.35

	local taskDoneSnd = addSound(floorPart, "TaskCompleteSound", GameConfig.SOUNDS.AnomalyCleared, 0.36, false)
	taskDoneSnd.PlaybackSpeed = 1.82

	local lockerLatchSnd = addSound(floorPart, "LockerLatchSound", GameConfig.SOUNDS.PowerRestored, 0.38, false)
	lockerLatchSnd.PlaybackSpeed = 1.48

	-- Bóng khách lạ ngoài kính cho sự kiện tâm lý 03:00 AM (nằm trong Structure để không gây báo cáo nhầm AnomalyProps)
	makePart({
		Name = "MidShiftVisitor",
		Size = Vector3.new(2.2, 8.2, 1.4),
		Position = Vector3.new(1.2, 4.3, 29.8),
		Color = Color3.fromRGB(10, 10, 15),
		Material = Enum.Material.Slate,
		Transparency = 1,
		CanCollide = false,
		Parent = structureFolder,
	})
	makePart({
		Name = "MidShiftVisitorEyes",
		Size = Vector3.new(1.0, 0.22, 0.14),
		Position = Vector3.new(1.2, 7.1, 29.05),
		Color = Color3.fromRGB(235, 240, 255),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CanCollide = false,
		Parent = structureFolder,
	})

	makePart({
		Name = "StoreCeiling",
		Size = Vector3.new(62, 1, 62),
		Position = Vector3.new(0, 14.0, -2),
		Color = Color3.fromRGB(175, 178, 182),
		Material = Enum.Material.Concrete,
		Parent = structureFolder,
	})

	makePart({
		Name = "BackWall",
		Size = Vector3.new(60, 14, 1.2),
		Position = Vector3.new(0, 6.8, -31.5),
		Color = Color3.fromRGB(195, 198, 202),
		Parent = structureFolder,
	})
	makePart({
		Name = "LeftWall",
		Size = Vector3.new(1.2, 14, 60),
		Position = Vector3.new(-29.5, 6.8, -2),
		Color = Color3.fromRGB(195, 198, 202),
		Parent = structureFolder,
	})
	makePart({
		Name = "RightWall",
		Size = Vector3.new(1.2, 14, 60),
		Position = Vector3.new(29.5, 6.8, -2),
		Color = Color3.fromRGB(195, 198, 202),
		Parent = structureFolder,
	})

	makePart({
		Name = "FrontGlassWall",
		Size = Vector3.new(58, 11, 0.5),
		Position = Vector3.new(0, 5.5, 27.8),
		Color = Color3.fromRGB(145, 195, 215),
		Material = Enum.Material.Glass,
		Transparency = 0.62,
		Parent = structureFolder,
	})
	makePart({
		Name = "FrontHeaderStrip",
		Size = Vector3.new(60, 3, 1.2),
		Position = Vector3.new(0, 12.2, 27.8),
		Color = Color3.fromRGB(35, 125, 85),
		Parent = structureFolder,
	})

	makePart({
		Name = "RearPartitionCenter",
		Size = Vector3.new(18, 14, 1),
		Position = Vector3.new(0, 6.8, -12.5),
		Color = Color3.fromRGB(175, 180, 188),
		Parent = structureFolder,
	})
	makePart({
		Name = "RearDividerMid",
		Size = Vector3.new(1, 14, 19),
		Position = Vector3.new(2, 6.8, -22),
		Color = Color3.fromRGB(175, 180, 188),
		Parent = structureFolder,
	})

	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "StaffSpawn"
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Size = Vector3.new(6, 0.5, 6)
	spawnLoc.Position = Vector3.new(0, 0.2, 19)
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Parent = structureFolder

	-- 2. Hệ Thống 6 Đèn Huỳnh Quang Trần Nhà (Tách nhiệt độ màu theo khu vực + chỉ bật Shadows trên 2 đèn sảnh chính)
	local lampCoords = {
		{ Name = "Lamp_Cashier", Pos = Vector3.new(-18, 13.3, 16), LightColor = Color3.fromRGB(246, 244, 232), Brightness = 1.4 },
		{ Name = "Lamp_AisleA", Pos = Vector3.new(-4, 13.3, 2), LightColor = Color3.fromRGB(238, 248, 255), Brightness = 1.45 },
		{ Name = "Lamp_AisleB", Pos = Vector3.new(17, 13.3, 6), LightColor = Color3.fromRGB(238, 248, 255), Brightness = 1.45 },
		{ Name = "Lamp_Entrance", Pos = Vector3.new(2, 13.3, 20), LightColor = Color3.fromRGB(232, 246, 255), Brightness = 1.35 },
		{ Name = "Lamp_ColdRoom", Pos = Vector3.new(-14, 13.3, -22), LightColor = Color3.fromRGB(205, 238, 255), Brightness = 1.35 },
		{ Name = "HallwayLamp", Pos = Vector3.new(16, 13.3, -22), LightColor = Color3.fromRGB(232, 230, 196), Brightness = 1.15 },
	}
	for _, info in ipairs(lampCoords) do
		local fixture = makePart({
			Name = info.Name,
			Size = Vector3.new(2.2, 0.35, 8.5),
			Position = info.Pos,
			Color = Color3.fromRGB(245, 250, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = ceilingLights,
		})
		fixture:SetAttribute("NormalLightColor", info.LightColor)
		fixture:SetAttribute("NormalBrightness", info.Brightness)
		local pl = Instance.new("PointLight")
		pl.Name = "MainLight"
		pl.Color = info.LightColor
		pl.Brightness = info.Brightness
		pl.Range = 28
		pl.Shadows = (info.Name == "Lamp_AisleA" or info.Name == "Lamp_AisleB")
		pl.Parent = fixture
	end

	-- 3. KHU VỰC 1: QUẦY THU NGÂN (QuayThuNgan)
	makePart({
		Name = "CashierDesk",
		Size = Vector3.new(12, 3.6, 3.4),
		Position = Vector3.new(-19, 1.8, 17),
		Color = Color3.fromRGB(58, 66, 78),
		Parent = structureFolder,
	})

	makePart({
		Name = "CashRegister",
		Size = Vector3.new(2.2, 1.6, 2.0),
		Position = Vector3.new(-16, 4.4, 17),
		Color = Color3.fromRGB(210, 215, 220),
		Material = Enum.Material.Metal,
		Parent = anomalyProps,
	})

	local storeRadio = makePart({
		Name = "StoreRadio",
		Size = Vector3.new(1.8, 1.0, 0.9),
		Position = Vector3.new(-21.5, 4.1, 17),
		Color = Color3.fromRGB(45, 48, 55),
		Parent = anomalyProps,
	})
	local radioStatic = addSound(storeRadio, "RadioStaticSound", GameConfig.SOUNDS.FalseReportBuzz, 0.48, false)
	radioStatic.PlaybackSpeed = 0.55
	radioStatic.RollOffMaxDistance = 68

	local counterSign = makePart({
		Name = "CounterSign",
		Size = Vector3.new(0.4, 2.6, 8.5),
		CFrame = CFrame.new(-28.6, 8.5, 17),
		Color = Color3.fromRGB(35, 165, 95),
		Material = Enum.Material.Neon,
		Parent = anomalyProps,
	})
	attachBillboardText(counterSign, "24/7 MART - OPEN", Color3.fromRGB(255, 255, 255), Color3.fromRGB(25, 110, 65))

	local poster = makePart({
		Name = "WallPoster_1",
		Size = Vector3.new(0.25, 4.5, 3.4),
		Position = Vector3.new(-28.7, 6.2, 8),
		Color = Color3.fromRGB(85, 175, 235),
		Parent = anomalyProps,
	})
	makePart({
		Name = "PosterEyes",
		Size = Vector3.new(0.3, 0.5, 1.6),
		Position = Vector3.new(-28.55, 6.9, 8),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachBillboardText(poster, "FRESH COFFEE", Color3.fromRGB(255, 245, 210), Color3.fromRGB(45, 90, 145))

	-- Đạo cụ mở rộng Khu 1 (CursedPriceTag999, CashierMonitorRedAlert, FloatingCashierStool)
	local promoPriceBoard = makePart({
		Name = "PromoPriceBoard",
		Size = Vector3.new(3.8, 1.8, 0.16),
		CFrame = CFrame.new(-19.8, 2.2, 15.18),
		Color = Color3.fromRGB(245, 240, 215),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachSurfaceText(
		promoPriceBoard,
		Enum.NormalId.Front,
		"COMBO ĐÊM\n25,000 VND",
		Color3.fromRGB(22, 85, 58),
		Color3.fromRGB(245, 240, 215),
		0.05,
		"PriceGui",
		"PriceText"
	)

	local cashierMonitor = makePart({
		Name = "CashierMonitorScreen",
		Size = Vector3.new(1.35, 1.05, 0.22),
		CFrame = CFrame.new(-13.85, 4.35, 17.55),
		Color = Color3.fromRGB(32, 95, 130),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachSurfaceText(
		cashierMonitor,
		Enum.NormalId.Front,
		"CAM 01 OK\nNORMAL",
		Color3.fromRGB(185, 245, 225),
		Color3.fromRGB(20, 46, 62),
		0.08,
		"MonitorGui",
		"MonitorText"
	)

	makePart({
		Name = "CashierStool",
		Size = Vector3.new(1.8, 2.5, 1.8),
		CFrame = CFrame.new(-19.2, 1.35, 20.6),
		Color = Color3.fromRGB(72, 78, 92),
		Material = Enum.Material.Metal,
		Parent = anomalyProps,
	})

	-- Đạo cụ Update 1.1 Khu 1 (CursedNightRulesBoard)
	local shiftRulesBoard = makePart({
		Name = "ShiftRulesBoard",
		Size = Vector3.new(0.24, 3.8, 3.2),
		CFrame = CFrame.new(-28.75, 6.2, -2.5),
		Color = Color3.fromRGB(28, 38, 52),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachSurfaceText(
		shiftRulesBoard,
		Enum.NormalId.Right,
		"NỘI QUY CA ĐÊM\n1. ĐÓNG CỬA 12H\n2. KIỂM KHO ĐỦ KPI",
		Color3.fromRGB(205, 238, 255),
		Color3.fromRGB(22, 34, 48),
		0.08,
		"RulesGui",
		"RulesText"
	)

	-- 4. KHU VỰC 2: KỆ HÀNG A & CỬA KÍNH MẶT TIỀN (KeHangA)
	local drinkIndex = 0
	for idx, xPos in ipairs({ -8.5, -1.0 }) do
		makePart({
			Name = "ShelfA_" .. tostring(idx),
			Size = Vector3.new(2.6, 6.5, 16),
			Position = Vector3.new(xPos, 3.25, -1),
			Color = Color3.fromRGB(210, 212, 218),
			Material = Enum.Material.Metal,
			Parent = structureFolder,
		})
		for row = -5, 5, 5 do
			drinkIndex += 1
			makePart({
				Name = "ShelfADrink_" .. tostring(drinkIndex),
				Size = Vector3.new(2.8, 1.1, 2.8),
				Position = Vector3.new(xPos, 4.2, -1 + row),
				Color = Color3.fromRGB(55, 155, 235),
				Parent = anomalyProps,
			})
		end
	end

	makePart({
		Name = "CreepyBlackBottle",
		Size = Vector3.new(1.8, 2.6, 1.8),
		Position = Vector3.new(-4.8, 4.2, -1),
		Color = Color3.fromRGB(165, 35, 235),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đặt tại X = -3.5 để người chơi đứng trước cửa kính luôn nằm trọn trong vùng KeHangA!
	makePart({
		Name = "OutsideFigure",
		Size = Vector3.new(2.6, 8.8, 1.6),
		Position = Vector3.new(-3.5, 4.4, 30.2),
		Color = Color3.fromRGB(12, 12, 16),
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Bức tường gạch dị thường bít kín cửa kính mặt tiền (ẩn mặc định)
	makePart({
		Name = "BrickedExitWall",
		Size = Vector3.new(18, 10.5, 1.0),
		Position = Vector3.new(-2.0, 5.2, 27.2),
		Color = Color3.fromRGB(125, 42, 36),
		Material = Enum.Material.Brick,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đạo cụ mở rộng Khu 2 (SecondGlassShadow, CrookedAisleASign; EmptyDrinkShelves dùng lại ShelfADrink_1..6)
	makePart({
		Name = "RightGlassShadow",
		Size = Vector3.new(2.3, 8.4, 1.5),
		Position = Vector3.new(4.4, 4.3, 29.8),
		Color = Color3.fromRGB(10, 10, 14),
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "RightGlassShadowEyes",
		Size = Vector3.new(1.1, 0.24, 0.16),
		Position = Vector3.new(4.4, 7.2, 29.0),
		Color = Color3.fromRGB(235, 240, 255),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "AisleAWetFloorCone",
		Size = Vector3.new(1.4, 2.1, 1.2),
		CFrame = CFrame.new(-4.8, 1.15, 11.5),
		Color = Color3.fromRGB(240, 200, 38),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đạo cụ Update 1.1 Khu 2 (BloodyGlassHandprints - ẩn mặc định sát mặt trong kính mặt tiền)
	local handprintSpecs = {
		{ Pos = Vector3.new(-7.8, 4.2, 27.46), Size = Vector3.new(1.15, 1.45, 0.08), Tilt = 14 },
		{ Pos = Vector3.new(-5.1, 6.4, 27.46), Size = Vector3.new(1.25, 1.55, 0.08), Tilt = -18 },
		{ Pos = Vector3.new(-2.4, 4.9, 27.46), Size = Vector3.new(1.30, 1.65, 0.08), Tilt = 8 },
		{ Pos = Vector3.new(0.4, 6.8, 27.46), Size = Vector3.new(1.20, 1.50, 0.08), Tilt = -12 },
		{ Pos = Vector3.new(3.1, 3.8, 27.46), Size = Vector3.new(1.15, 1.45, 0.08), Tilt = 22 },
	}
	for hpIdx, hpInfo in ipairs(handprintSpecs) do
		makePart({
			Name = "GlassHandprint_" .. tostring(hpIdx),
			Size = hpInfo.Size,
			CFrame = CFrame.new(hpInfo.Pos) * CFrame.Angles(0, 0, math.rad(hpInfo.Tilt)),
			Color = Color3.fromRGB(175, 16, 28),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	-- 5. KHU VỰC 3: KỆ HÀNG B (KeHangB)
	makePart({
		Name = "ShelfB_Main",
		Size = Vector3.new(2.8, 6.5, 18),
		Position = Vector3.new(14, 3.25, 4),
		Color = Color3.fromRGB(210, 212, 218),
		Material = Enum.Material.Metal,
		Parent = structureFolder,
	})

	makePart({
		Name = "MannequinTorso",
		Size = Vector3.new(2.0, 4.4, 1.2),
		Position = Vector3.new(23, 2.3, 13),
		Color = Color3.fromRGB(45, 125, 85),
		Parent = anomalyProps,
	})
	makePart({
		Name = "MannequinHead",
		Size = Vector3.new(1.3, 1.4, 1.3),
		CFrame = CFrame.new(23, 5.3, 13),
		Color = Color3.fromRGB(235, 225, 210),
		Parent = anomalyProps,
	})

	makePart({
		Name = "DuplicateMannequinPart",
		Size = Vector3.new(2.1, 6.0, 1.3),
		Position = Vector3.new(19, 3.0, 3),
		Color = Color3.fromRGB(30, 35, 42),
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đồng hồ treo tường khu Kệ B (cho kịch bản WallClockBackwards)
	makePart({
		Name = "StoreWallClock",
		Size = Vector3.new(0.35, 2.6, 2.6),
		Position = Vector3.new(28.7, 8.2, 4),
		Color = Color3.fromRGB(235, 238, 242),
		Parent = anomalyProps,
	})
	makePart({
		Name = "ClockHand",
		Size = Vector3.new(0.45, 1.1, 0.22),
		CFrame = CFrame.new(28.5, 8.5, 4),
		Color = Color3.fromRGB(25, 28, 34),
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đạo cụ mở rộng Khu 3 (MannequinTPoseArms, CerealBoxTower, InvertedAisleBPoster)
	makePart({
		Name = "MannequinArmL",
		Size = Vector3.new(0.65, 3.4, 0.75),
		CFrame = CFrame.new(21.65, 2.55, 13),
		Color = Color3.fromRGB(45, 125, 85),
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "MannequinArmR",
		Size = Vector3.new(0.65, 3.4, 0.75),
		CFrame = CFrame.new(24.35, 2.55, 13),
		Color = Color3.fromRGB(45, 125, 85),
		CanCollide = false,
		Parent = anomalyProps,
	})

	makePart({
		Name = "CerealBoxBase",
		Size = Vector3.new(1.9, 1.24, 1.4),
		CFrame = CFrame.new(14, 7.12, 11.2),
		Color = Color3.fromRGB(238, 190, 48),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = anomalyProps,
	})
	local cerealColors = {
		Color3.fromRGB(220, 68, 58),
		Color3.fromRGB(242, 145, 42),
		Color3.fromRGB(64, 178, 118),
		Color3.fromRGB(238, 195, 52),
	}
	for layerIdx = 1, 4 do
		local twistDeg = if (layerIdx % 2) == 0 then 14 else -14
		makePart({
			Name = "CerealTowerLayer_" .. tostring(layerIdx),
			Size = Vector3.new(1.85, 1.22, 1.38),
			CFrame = CFrame.new(14, 7.12 + layerIdx * 1.24, 11.2) * CFrame.Angles(0, math.rad(twistDeg), 0),
			Color = cerealColors[layerIdx],
			Material = Enum.Material.SmoothPlastic,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	local shelfBPoster = makePart({
		Name = "ShelfBWallPoster",
		Size = Vector3.new(0.25, 4.2, 3.2),
		CFrame = CFrame.new(28.7, 6.2, 17.5),
		Color = Color3.fromRGB(68, 158, 128),
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachSurfaceText(
		shelfBPoster,
		Enum.NormalId.Left,
		"SNACK SALE\n24 HOURS",
		Color3.fromRGB(255, 248, 215),
		Color3.fromRGB(36, 112, 88),
		0.08,
		"PosterGui",
		"PosterText"
	)

	-- Đạo cụ Update 1.1 Khu 3 (LevitatingStockCart - xe đẩy kiểm kho đỗ gọn góc cuối lối Kệ B)
	makePart({
		Name = "StockCartBody",
		Size = Vector3.new(2.4, 0.35, 3.8),
		CFrame = CFrame.new(25.6, 0.65, -5.5),
		Color = Color3.fromRGB(72, 108, 152),
		Material = Enum.Material.Metal,
		Parent = anomalyProps,
	})
	makePart({
		Name = "StockCartHandle",
		Size = Vector3.new(2.2, 2.7, 0.22),
		CFrame = CFrame.new(25.6, 2.05, -7.25),
		Color = Color3.fromRGB(165, 172, 182),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "StockCartCrate",
		Size = Vector3.new(1.9, 1.65, 2.2),
		CFrame = CFrame.new(25.6, 1.65, -5.2),
		Color = Color3.fromRGB(178, 132, 78),
		Material = Enum.Material.Wood,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- 6. KHU VỰC 4: KHO LẠNH (KhoLanh)
	makePart({
		Name = "FreezerBody",
		Size = Vector3.new(10, 7.5, 3.2),
		Position = Vector3.new(-21, 3.75, -28),
		Color = Color3.fromRGB(165, 195, 215),
		Material = Enum.Material.Metal,
		Parent = anomalyProps,
	})
	local freezerDoor = makePart({
		Name = "FreezerDoor",
		Size = Vector3.new(9.6, 6.8, 0.4),
		CFrame = CFrame.new(-21, 3.75, -26.2),
		Color = Color3.fromRGB(200, 230, 245),
		Material = Enum.Material.Glass,
		Transparency = 0.35,
		Parent = anomalyProps,
	})
	local coldKnock = addSound(freezerDoor, "ColdRoomKnockSound", GameConfig.SOUNDS.BlackoutSlam, 0.78, false)
	coldKnock.PlaybackSpeed = 1.65
	coldKnock.RollOffMaxDistance = 78

	for boxIdx = 1, 3 do
		makePart({
			Name = "ColdBox_" .. tostring(boxIdx),
			Size = Vector3.new(2.6, 2.4, 2.6),
			CFrame = CFrame.new(-11 + boxIdx * 3.2, 1.3, -21),
			Color = Color3.fromRGB(170, 130, 82),
			Material = Enum.Material.Wood,
			Parent = anomalyProps,
		})
	end

	-- Cụm nhũ băng đen rỉ từ trần Kho Lạnh (ẩn mặc định)
	for icIdx = 1, 3 do
		makePart({
			Name = "BlackIcicle_" .. tostring(icIdx),
			Size = Vector3.new(0.9, 5.2, 0.9),
			Position = Vector3.new(-17 + icIdx * 3.0, 10.9, -22),
			Color = Color3.fromRGB(22, 16, 32),
			Material = Enum.Material.Slate,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	-- Camera giám sát góc trần Kho Lạnh
	makePart({
		Name = "ColdRoomCam",
		Size = Vector3.new(1.2, 0.9, 2.0),
		CFrame = CFrame.lookAt(Vector3.new(-27.8, 11.8, -15), Vector3.new(-16, 5, -22)),
		Color = Color3.fromRGB(70, 75, 85),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đạo cụ mở rộng Khu 4 (BlackFloorMistPool, FrozenThermometerAlert; SpinningColdBoxes dùng lại ColdBox_1..3)
	local mistSpecs = {
		{ Pos = Vector3.new(-15.5, 0.16, -20.5), Size = Vector3.new(7.2, 0.12, 5.4) },
		{ Pos = Vector3.new(-12.0, 0.18, -18.2), Size = Vector3.new(5.4, 0.14, 4.6) },
		{ Pos = Vector3.new(-18.5, 0.17, -22.2), Size = Vector3.new(5.0, 0.12, 4.2) },
	}
	for mistIdx, mInfo in ipairs(mistSpecs) do
		makePart({
			Name = "ColdFloorMist_" .. tostring(mistIdx),
			Size = mInfo.Size,
			Position = mInfo.Pos,
			Color = Color3.fromRGB(16, 10, 24),
			Material = Enum.Material.Slate,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	local coldThermo = makePart({
		Name = "ColdRoomThermometer",
		Size = Vector3.new(0.28, 2.2, 3.2),
		CFrame = CFrame.new(-28.7, 6.4, -22.5),
		Color = Color3.fromRGB(32, 48, 62),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})
	attachSurfaceText(
		coldThermo,
		Enum.NormalId.Right,
		"KHO LẠNH\n-4°C OK",
		Color3.fromRGB(150, 235, 255),
		Color3.fromRGB(22, 36, 48),
		0.08,
		"ThermoGui",
		"ThermoText"
	)

	-- Đạo cụ Update 1.1 Khu 4 (OverdriveRedColdVent - quạt thông gió trên tường sau Kho Lạnh)
	makePart({
		Name = "ColdRoomVentFrame",
		Size = Vector3.new(3.6, 3.6, 0.32),
		CFrame = CFrame.new(-8.5, 8.4, -30.72),
		Color = Color3.fromRGB(68, 76, 86),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "ColdRoomVentBlade",
		Size = Vector3.new(2.9, 0.56, 0.26),
		CFrame = CFrame.new(-8.5, 8.4, -30.50),
		Color = Color3.fromRGB(130, 142, 156),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- 7. KHU VỰC 5: HÀNH LANG WC, CẦU DAO TỔNG & 3 TỦ TRỐN NHÂN VIÊN
	local fuseBox = makePart({
		Name = "FuseBox",
		Size = Vector3.new(3.2, 4.2, 1.2),
		Position = Vector3.new(23.5, 5.2, -30.2),
		Color = Color3.fromRGB(215, 165, 35),
		Material = Enum.Material.Metal,
		Parent = store,
	})
	attachBillboardText(fuseBox, "CẦU DAO ĐIỆN TỔNG", Color3.fromRGB(255, 230, 95), Color3.fromRGB(30, 32, 38))

	local fusePrompt = Instance.new("ProximityPrompt")
	fusePrompt.Name = "FuseResetPrompt"
	fusePrompt.ActionText = "Kéo Lại Cầu Dao Điện"
	fusePrompt.ObjectText = "Tủ Điện Tổng Siêu Thị"
	fusePrompt.HoldDuration = 2.5
	fusePrompt.MaxActivationDistance = 9
	fusePrompt.RequiresLineOfSight = false
	fusePrompt.Enabled = false
	fusePrompt.Parent = fuseBox

	for stepIdx = 1, 4 do
		makePart({
			Name = "Footprint_" .. tostring(stepIdx),
			Size = Vector3.new(1.2, 0.08, 2.0),
			Position = Vector3.new(15 + (stepIdx % 2) * 1.6, 0.16, -15 - stepIdx * 3.2),
			Color = Color3.fromRGB(160, 20, 40),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	-- Cây lau nhà dựa tường hành lang (cho kịch bản StandingFloatingMop)
	makePart({
		Name = "HallwayMop",
		Size = Vector3.new(0.45, 5.0, 0.8),
		CFrame = CFrame.new(27.8, 2.5, -16) * CFrame.Angles(0, 0, math.rad(14)),
		Color = Color3.fromRGB(155, 120, 75),
		Material = Enum.Material.Wood,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Gương treo tường Hành Lang WC (cho kịch bản HauntedMirrorShadow)
	makePart({
		Name = "HallwayMirror",
		Size = Vector3.new(0.25, 4.2, 3.0),
		Position = Vector3.new(28.7, 5.8, -22),
		Color = Color3.fromRGB(185, 220, 235),
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		Parent = anomalyProps,
	})
	makePart({
		Name = "MirrorGhostFace",
		Size = Vector3.new(0.32, 1.4, 1.1),
		Position = Vector3.new(28.55, 6.1, -22),
		Color = Color3.fromRGB(245, 245, 255),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- Đạo cụ mở rộng Khu 5 (PhantomBackDoor, PurpleFuseIndicator, HallwayWallScratchMarks)
	makePart({
		Name = "PhantomHallwayDoor",
		Size = Vector3.new(3.8, 8.2, 0.35),
		Position = Vector3.new(19.4, 4.2, -30.72),
		Color = Color3.fromRGB(52, 24, 28),
		Material = Enum.Material.WoodPlanks,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "PhantomDoorKnob",
		Size = Vector3.new(0.32, 0.32, 0.36),
		Position = Vector3.new(20.85, 3.85, -30.42),
		Color = Color3.fromRGB(220, 185, 75),
		Material = Enum.Material.Metal,
		Transparency = 1,
		CanCollide = false,
		Parent = anomalyProps,
	})

	local fuseBulb = makePart({
		Name = "FuseIndicatorBulb",
		Size = Vector3.new(1.8, 0.36, 0.16),
		Position = Vector3.new(23.5, 6.85, -29.56),
		Color = Color3.fromRGB(55, 225, 115),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = anomalyProps,
	})
	local bulbLight = Instance.new("PointLight")
	bulbLight.Name = "IndicatorLight"
	bulbLight.Color = Color3.fromRGB(70, 230, 125)
	bulbLight.Brightness = 0.55
	bulbLight.Range = 8
	bulbLight.Shadows = false
	bulbLight.Parent = fuseBulb

	for scIdx = 1, 4 do
		makePart({
			Name = "WallScratch_" .. tostring(scIdx),
			Size = Vector3.new(0.10, 3.2, 0.16),
			CFrame = CFrame.new(2.58, 4.9, -21.6 + (scIdx - 1) * 0.72) * CFrame.Angles(math.rad(28), 0, 0),
			Color = Color3.fromRGB(155, 14, 24),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			Parent = anomalyProps,
		})
	end

	-- Đạo cụ Update 1.1 Khu 5 (GiantInvertedExtinguisher - bình chữa cháy cạnh tường hành lang)
	makePart({
		Name = "HallwayFireExtinguisher",
		Size = Vector3.new(1.0, 2.7, 1.0),
		CFrame = CFrame.new(3.2, 1.45, -14.8),
		Color = Color3.fromRGB(195, 38, 42),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})
	makePart({
		Name = "FireExtNozzle",
		Size = Vector3.new(0.45, 0.45, 0.95),
		CFrame = CFrame.new(3.2, 3.0, -14.8),
		Color = Color3.fromRGB(30, 32, 38),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = anomalyProps,
	})

	-- 3 Tủ Đồ Nhân Viên (Đủ chỗ ẩn nấp cho tổ đội đông người, kiểm soát 1 người/tủ)
	for lockerIdx, lx in ipairs({ 6.0, 10.6, 15.2 }) do
		local locker = makePart({
			Name = "SafeLocker_" .. tostring(lockerIdx),
			Size = Vector3.new(3.6, 8.2, 3.2),
			Position = Vector3.new(lx, 4.1, -29.0),
			Color = Color3.fromRGB(65, 95, 135),
			Material = Enum.Material.Metal,
			Parent = lockersFolder,
		})
		locker:SetAttribute("OccupiedUserId", 0)
		if lockerIdx == 2 then
			attachBillboardText(locker, "TỦ TRỐN NHÂN VIÊN", Color3.fromRGB(170, 225, 255), Color3.fromRGB(25, 45, 70))
		end

		local hidePrompt = Instance.new("ProximityPrompt")
		hidePrompt.Name = "HidePrompt"
		hidePrompt.ActionText = "Nấp Vào / Bước Ra Tủ"
		hidePrompt.ObjectText = "Tủ Sắt An Toàn #" .. tostring(lockerIdx)
		hidePrompt.HoldDuration = 0.25
		hidePrompt.MaxActivationDistance = 8
		hidePrompt.RequiresLineOfSight = false
		hidePrompt.Parent = locker
	end

	-- 8. Năm Điểm Làm Việc Vặt KPI Rải Đều Khắp 5 Khu Vực
	local tasksLayout = {
		{ Name = "Task_ScanCounter", Label = "Kiểm Tra Hóa Đơn Quầy", Pos = Vector3.new(-15, 3.8, 15.2) },
		{ Name = "Task_RestockDrinks", Label = "Xếp Lại Lon Nước Kệ A", Pos = Vector3.new(-4.8, 3.2, 5.5) },
		{ Name = "Task_RestockDryFood", Label = "Bổ Sung Hàng Khô Kệ B", Pos = Vector3.new(12, 3.2, 8.0) },
		{ Name = "Task_CountColdBoxes", Label = "Kiểm Kê Kho Lạnh", Pos = Vector3.new(-12, 2.5, -24.5) },
		{ Name = "Task_MopHallway", Label = "Lau Sạch Nền Hành Lang", Pos = Vector3.new(19, 1.0, -18.5) },
	}
	for _, tInfo in ipairs(tasksLayout) do
		local marker = makePart({
			Name = tInfo.Name,
			Size = Vector3.new(2.2, 0.5, 2.2),
			Position = tInfo.Pos,
			Color = Color3.fromRGB(90, 215, 130),
			Material = Enum.Material.Neon,
			Transparency = 0.45,
			CanCollide = false,
			Parent = taskPoints,
		})
		marker:SetAttribute("TaskLabel", tInfo.Label)
	end

	-- 9. Bổ sung chi tiết trang trí không gian 3D cửa hàng 24/7 trong Structure (giữ nguyên toàn bộ Part neo logic)
	decorateStoreStructure(structureFolder)

	return store
end

function StoreBuilder.BuildAll(): Model
	StoreBuilder.SetupLighting()
	return StoreBuilder.EnsureStore()
end

return StoreBuilder
