--!strict
-- Điều phối đủ 40 Kịch bản Dị thường 3D (8 kịch bản mỗi khu vực - Update 1.1),
-- Nhận diện thông minh không điểm mù + đo khoảng cách EMF tới đúng vật thể & Cooldown 15s khi Hù Bạn Bè!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local AnalyticsTracker = require(script.Parent:WaitForChild("AnalyticsTracker"))
local BadgeManager = require(script.Parent:WaitForChild("BadgeManager"))
local DailyRetentionManager = require(script.Parent:WaitForChild("DailyRetentionManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))
local StaffHealthManager = require(script.Parent:WaitForChild("StaffHealthManager"))

local AnomalyManager = {}

type PropSnapshot = {
	CFrame: CFrame,
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material,
	Transparency: number,
}

local storeRef: Model? = nil
local baseline: { [BasePart]: PropSnapshot } = {}
local activeByZone: { [string]: GameConfig.AnomalySpec } = {}
local falseReportsByPlayer: { [Player]: number } = {}
local lastReportClock: { [Player]: number } = {}
local lastSabotageClock: { [Player]: number } = {}
local lastSabotageAttemptClock: { [Player]: number } = {}
local dynamicAnimAcc = 0
local DYNAMIC_ANIM_STEP_INTERVAL = 0.08 -- ~12.5 Hz giúp giảm ~80% băng thông đồng bộ mạng cho Mobile yếu

local function playStoreSound(soundName: string)
	local floor = if storeRef then storeRef.PrimaryPart else nil
	local snd = if floor then floor:FindFirstChild(soundName) :: Sound? else nil
	if snd then
		snd:Play()
	end
end

-- Vòng sóng xanh lá phản hồi tức thì tại vị trí vật thể vừa được hóa giải (không PointLight, tự hủy sau 0.55s)
local function spawnAnomalyClearedPulse(focalPos: Vector3)
	local pulse = Instance.new("Part")
	pulse.Name = "AnomalyClearedPulse"
	pulse.Shape = Enum.PartType.Ball
	pulse.Anchored = true
	pulse.CanCollide = false
	pulse.CanQuery = false
	pulse.CanTouch = false
	pulse.CastShadow = false
	pulse.Material = Enum.Material.Neon
	pulse.Color = Color3.fromRGB(95, 245, 165)
	pulse.Transparency = 0.28
	pulse.Size = Vector3.new(1.2, 1.2, 1.2)
	pulse.Position = focalPos
	pulse.Parent = Workspace

	local tween = TweenService:Create(
		pulse,
		TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(6.8, 6.8, 6.8), Transparency = 1 }
	)
	tween.Completed:Connect(function()
		if pulse.Parent then
			pulse:Destroy()
		end
	end)
	tween:Play()
end

local function saveBaselineForFolder(folder: Instance)
	for _, desc in ipairs(folder:GetDescendants()) do
		if desc:IsA("BasePart") then
			baseline[desc] = {
				CFrame = desc.CFrame,
				Size = desc.Size,
				Color = desc.Color,
				Material = desc.Material,
				Transparency = desc.Transparency,
			}
		end
	end
end

local function getBaseCFrame(part: BasePart): CFrame
	local snap = baseline[part]
	return if snap then snap.CFrame else part.CFrame
end

local function restorePart(part: BasePart?)
	if not part then
		return
	end
	local snap = baseline[part]
	if snap then
		part.Size = snap.Size
		part.CFrame = snap.CFrame
		part.Color = snap.Color
		part.Material = snap.Material
		part.Transparency = snap.Transparency
	end
end

local function setSurfaceLabel(
	part: BasePart,
	guiName: string,
	labelName: string,
	text: string,
	textColor: Color3,
	bgColor: Color3
)
	local sgui = part:FindFirstChild(guiName)
	if not sgui or not sgui:IsA("SurfaceGui") then
		return
	end
	local lbl = sgui:FindFirstChild(labelName)
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = text
		lbl.TextColor3 = textColor
		lbl.BackgroundColor3 = bgColor
	end
end

local function applyAnomalyVisual(anomalyId: string, enable: boolean)
	if not storeRef then
		return
	end
	local props = storeRef:FindFirstChild("AnomalyProps")
	local lights = storeRef:FindFirstChild("CeilingLights")
	if not props or not lights then
		return
	end

	if anomalyId == "MannequinHeadTurn" then
		local head = props:FindFirstChild("MannequinHead") :: BasePart?
		if head then
			if enable then
				head.Color = Color3.fromRGB(220, 30, 35)
				head.Material = Enum.Material.Neon
				head.CFrame = getBaseCFrame(head) * CFrame.Angles(math.rad(18), math.rad(180), math.rad(22))
			else
				restorePart(head)
			end
		end
	elseif anomalyId == "DuplicateMannequin" then
		local dup = props:FindFirstChild("DuplicateMannequinPart") :: BasePart?
		if dup then
			if enable then
				dup.Transparency = 0
			else
				restorePart(dup)
			end
		end
	elseif anomalyId == "WallClockBackwards" then
		local clk = props:FindFirstChild("StoreWallClock") :: BasePart?
		local hand = props:FindFirstChild("ClockHand") :: BasePart?
		if enable then
			if clk then
				clk.Color = Color3.fromRGB(165, 45, 235)
				clk.Material = Enum.Material.Neon
			end
			if hand then
				hand.Color = Color3.fromRGB(255, 235, 95)
				hand.CFrame = getBaseCFrame(hand) * CFrame.Angles(math.rad(-135), 0, 0)
			end
		else
			restorePart(clk)
			restorePart(hand)
		end
	elseif anomalyId == "GiantMannequin" then
		local torso = props:FindFirstChild("MannequinTorso") :: BasePart?
		local head = props:FindFirstChild("MannequinHead") :: BasePart?
		if enable then
			if torso then
				torso.Size = Vector3.new(2.4, 10.2, 1.4)
				torso.CFrame = getBaseCFrame(torso) + Vector3.new(0, 2.9, 0)
			end
			if head then
				head.Size = Vector3.new(1.8, 1.9, 1.8)
				head.CFrame = getBaseCFrame(head) + Vector3.new(0, 6.2, 0)
			end
		else
			restorePart(torso)
			restorePart(head)
		end
	elseif anomalyId == "PosterEyesRed" then
		local poster = props:FindFirstChild("WallPoster_1") :: BasePart?
		local eyes = props:FindFirstChild("PosterEyes") :: BasePart?
		if enable then
			if poster then
				poster.Color = Color3.fromRGB(155, 18, 22)
			end
			if eyes then
				eyes.Transparency = 0
			end
		else
			restorePart(poster)
			restorePart(eyes)
		end
	elseif anomalyId == "UpsideDownSign" then
		local sign = props:FindFirstChild("CounterSign") :: BasePart?
		if sign then
			if enable then
				sign.Color = Color3.fromRGB(165, 40, 235)
				sign.CFrame = getBaseCFrame(sign) * CFrame.Angles(math.rad(165), 0, math.rad(12))
			else
				restorePart(sign)
			end
		end
	elseif anomalyId == "GiantCashRegister" then
		local reg = props:FindFirstChild("CashRegister") :: BasePart?
		if reg then
			if enable then
				reg.Size = Vector3.new(6.0, 4.6, 5.2)
				reg.CFrame = getBaseCFrame(reg) + Vector3.new(0, 1.5, 0)
			else
				restorePart(reg)
			end
		end
	elseif anomalyId == "WhisperingRadio" then
		local radio = props:FindFirstChild("StoreRadio") :: BasePart?
		if radio then
			if enable then
				radio.Color = Color3.fromRGB(235, 40, 50)
				radio.Material = Enum.Material.Neon
				radio.CFrame = getBaseCFrame(radio) * CFrame.Angles(0, math.rad(35), math.rad(18))
			else
				restorePart(radio)
			end
		end
	elseif anomalyId == "ExtraCreepyDrink" then
		local bottle = props:FindFirstChild("CreepyBlackBottle") :: BasePart?
		if bottle then
			if enable then
				bottle.Transparency = 0
			else
				restorePart(bottle)
			end
		end
	elseif anomalyId == "ShadowlessCustomer" then
		local fig = props:FindFirstChild("OutsideFigure") :: BasePart?
		if fig then
			if enable then
				fig.Transparency = 0.08
			else
				restorePart(fig)
			end
		end
	elseif anomalyId == "BrickedFrontExit" then
		local wall = props:FindFirstChild("BrickedExitWall") :: BasePart?
		if wall then
			if enable then
				wall.Transparency = 0
			else
				restorePart(wall)
			end
		end
	elseif anomalyId == "InvertedDrinkRow" then
		for idx = 1, 6 do
			local dr = props:FindFirstChild("ShelfADrink_" .. tostring(idx)) :: BasePart?
			if dr then
				if enable then
					dr.Color = Color3.fromRGB(175, 22, 35)
					dr.CFrame = getBaseCFrame(dr) * CFrame.Angles(math.rad(35), math.rad(25), math.rad(180))
				else
					restorePart(dr)
				end
			end
		end
	elseif anomalyId == "FloatingBoxes" then
		for idx = 1, 3 do
			local box = props:FindFirstChild("ColdBox_" .. tostring(idx)) :: BasePart?
			if box then
				if enable then
					box.CFrame = (getBaseCFrame(box) + Vector3.new(0, 4.8 + idx * 0.6, 0))
						* CFrame.Angles(math.rad(25 * idx), math.rad(40), math.rad(18))
				else
					restorePart(box)
				end
			end
		end
	elseif anomalyId == "FlickeringFreezer" then
		local body = props:FindFirstChild("FreezerBody") :: BasePart?
		local door = props:FindFirstChild("FreezerDoor") :: BasePart?
		if enable then
			if body then
				body.Color = Color3.fromRGB(140, 50, 225)
				body.Material = Enum.Material.Neon
			end
			if door then
				door.CFrame = getBaseCFrame(door) * CFrame.new(1.5, 0, 1.8) * CFrame.Angles(0, math.rad(42), 0)
			end
		else
			restorePart(body)
			restorePart(door)
		end
	elseif anomalyId == "BlackCeilingIcicles" then
		for idx = 1, 3 do
			local ic = props:FindFirstChild("BlackIcicle_" .. tostring(idx)) :: BasePart?
			if ic then
				if enable then
					ic.Transparency = 0
				else
					restorePart(ic)
				end
			end
		end
	elseif anomalyId == "SecurityCamRedSpin" then
		local cam = props:FindFirstChild("ColdRoomCam") :: BasePart?
		if cam then
			if enable then
				cam.Color = Color3.fromRGB(235, 25, 35)
				cam.Material = Enum.Material.Neon
				cam.CFrame = getBaseCFrame(cam) * CFrame.Angles(math.rad(-55), math.rad(40), 0)
			else
				restorePart(cam)
			end
		end
	elseif anomalyId == "BloodFootprints" then
		for idx = 1, 4 do
			local fp = props:FindFirstChild("Footprint_" .. tostring(idx)) :: BasePart?
			if fp then
				if enable then
					fp.Transparency = 0
				else
					restorePart(fp)
				end
			end
		end
	elseif anomalyId == "CeilingDistortion" then
		local lamp = lights:FindFirstChild("HallwayLamp") :: BasePart?
		if lamp then
			local pl = lamp:FindFirstChild("MainLight") :: PointLight?
			if enable then
				lamp.Color = Color3.fromRGB(220, 25, 35)
				lamp.Material = Enum.Material.Neon
				if pl then
					pl.Color = Color3.fromRGB(255, 30, 40)
				end
			elseif storeRef and storeRef:GetAttribute("IsBlackout") == true then
				-- Nếu xóa CeilingDistortion trong lúc đang Blackout, giữ đèn hành lang ở trạng thái tối khẩn cấp
				lamp.Color = Color3.fromRGB(115, 18, 22)
				lamp.Material = Enum.Material.SmoothPlastic
				if pl then
					pl.Color = Color3.fromRGB(220, 25, 30)
					pl.Brightness = 0.45
					pl.Range = 16
				end
			else
				restorePart(lamp)
				if pl then
					pl.Color = Color3.fromRGB(240, 246, 255)
				end
			end
		end
	elseif anomalyId == "StandingFloatingMop" then
		local mop = props:FindFirstChild("HallwayMop") :: BasePart?
		if mop then
			if enable then
				mop.Color = Color3.fromRGB(85, 245, 195)
				mop.Material = Enum.Material.Neon
				mop.CFrame = CFrame.new(21, 3.8, -19) * CFrame.Angles(0, math.rad(45), 0)
			else
				restorePart(mop)
			end
		end
	elseif anomalyId == "HauntedMirrorShadow" then
		local mir = props:FindFirstChild("HallwayMirror") :: BasePart?
		local face = props:FindFirstChild("MirrorGhostFace") :: BasePart?
		if enable then
			if mir then
				mir.Color = Color3.fromRGB(16, 14, 22)
				mir.Transparency = 0
			end
			if face then
				face.Transparency = 0
			end
		else
			restorePart(mir)
			restorePart(face)
		end
	-- ===== 15 KỊCH BẢN DỊ THƯỜNG MỞ RỘNG (3 MỚI / KHU VỰC -> TỔNG 35) =====
	elseif anomalyId == "CursedPriceTag999" then
		local board = props:FindFirstChild("PromoPriceBoard") :: BasePart?
		if board then
			if enable then
				board.Color = Color3.fromRGB(185, 18, 24)
				board.Material = Enum.Material.Neon
				local snap = baseline[board]
				if snap then
					board.CFrame = snap.CFrame * CFrame.Angles(0, 0, math.rad(-5))
				end
				setSurfaceLabel(
					board,
					"PriceGui",
					"PriceText",
					"GIÁ ĐẶC BIỆT\n999,999",
					Color3.fromRGB(255, 235, 235),
					Color3.fromRGB(175, 15, 22)
				)
			else
				restorePart(board)
				setSurfaceLabel(
					board,
					"PriceGui",
					"PriceText",
					"COMBO ĐÊM\n25,000 VND",
					Color3.fromRGB(22, 85, 58),
					Color3.fromRGB(245, 240, 215)
				)
			end
		end
	elseif anomalyId == "CashierMonitorRedAlert" then
		local screen = props:FindFirstChild("CashierMonitorScreen") :: BasePart?
		if screen then
			if enable then
				screen.Color = Color3.fromRGB(235, 25, 35)
				screen.Material = Enum.Material.Neon
				setSurfaceLabel(
					screen,
					"MonitorGui",
					"MonitorText",
					"CẢNH BÁO ĐỎ\nRUN NOW",
					Color3.fromRGB(255, 240, 240),
					Color3.fromRGB(165, 12, 18)
				)
			else
				restorePart(screen)
				setSurfaceLabel(
					screen,
					"MonitorGui",
					"MonitorText",
					"CAM 01 OK\nNORMAL",
					Color3.fromRGB(185, 245, 225),
					Color3.fromRGB(20, 46, 62)
				)
			end
		end
	elseif anomalyId == "FloatingCashierStool" then
		local stool = props:FindFirstChild("CashierStool") :: BasePart?
		if stool then
			if enable then
				stool.Color = Color3.fromRGB(125, 95, 175)
				local snap = baseline[stool]
				if snap then
					stool.CFrame = (snap.CFrame + Vector3.new(0, 5.2, 0))
						* CFrame.Angles(math.rad(180), math.rad(35), math.rad(14))
				end
			else
				restorePart(stool)
			end
		end
	elseif anomalyId == "EmptyDrinkShelves" then
		for idx = 1, 6 do
			local dr = props:FindFirstChild("ShelfADrink_" .. tostring(idx)) :: BasePart?
			if dr then
				if enable then
					dr.Transparency = 1
				else
					restorePart(dr)
				end
			end
		end
	elseif anomalyId == "SecondGlassShadow" then
		local shadow = props:FindFirstChild("RightGlassShadow") :: BasePart?
		local shadowEyes = props:FindFirstChild("RightGlassShadowEyes") :: BasePart?
		if enable then
			if shadow then
				shadow.Transparency = 0.06
			end
			if shadowEyes then
				shadowEyes.Transparency = 0
			end
		else
			restorePart(shadow)
			restorePart(shadowEyes)
		end
	elseif anomalyId == "CrookedAisleASign" then
		local cone = props:FindFirstChild("AisleAWetFloorCone") :: BasePart?
		if cone then
			if enable then
				cone.Size = Vector3.new(1.6, 5.2, 1.4)
				cone.Color = Color3.fromRGB(215, 30, 42)
				cone.Material = Enum.Material.Neon
				local snap = baseline[cone]
				if snap then
					cone.CFrame = (snap.CFrame + Vector3.new(0, 1.55, 0))
						* CFrame.Angles(math.rad(28), math.rad(45), math.rad(-22))
				end
			else
				restorePart(cone)
			end
		end
	elseif anomalyId == "MannequinTPoseArms" then
		local armL = props:FindFirstChild("MannequinArmL") :: BasePart?
		local armR = props:FindFirstChild("MannequinArmR") :: BasePart?
		if enable then
			if armL then
				armL.Color = Color3.fromRGB(220, 225, 232)
				armL.CFrame = CFrame.new(20.3, 3.85, 13) * CFrame.Angles(0, 0, math.rad(90))
			end
			if armR then
				armR.Color = Color3.fromRGB(220, 225, 232)
				armR.CFrame = CFrame.new(25.7, 3.85, 13) * CFrame.Angles(0, 0, math.rad(-90))
			end
		else
			restorePart(armL)
			restorePart(armR)
		end
	elseif anomalyId == "CerealBoxTower" then
		local baseBox = props:FindFirstChild("CerealBoxBase") :: BasePart?
		if enable then
			if baseBox then
				local snap = baseline[baseBox]
				if snap then
					baseBox.CFrame = snap.CFrame * CFrame.Angles(0, math.rad(12), 0)
				end
			end
			for idx = 1, 4 do
				local layer = props:FindFirstChild("CerealTowerLayer_" .. tostring(idx)) :: BasePart?
				if layer then
					layer.Transparency = 0
				end
			end
		else
			restorePart(baseBox)
			for idx = 1, 4 do
				local layer = props:FindFirstChild("CerealTowerLayer_" .. tostring(idx)) :: BasePart?
				restorePart(layer)
			end
		end
	elseif anomalyId == "InvertedAisleBPoster" then
		local bPoster = props:FindFirstChild("ShelfBWallPoster") :: BasePart?
		if bPoster then
			if enable then
				bPoster.Color = Color3.fromRGB(155, 22, 28)
				bPoster.Material = Enum.Material.Neon
				local snap = baseline[bPoster]
				if snap then
					bPoster.CFrame = snap.CFrame * CFrame.Angles(math.rad(180), 0, 0)
				end
				setSurfaceLabel(
					bPoster,
					"PosterGui",
					"PosterText",
					"DON'T LOOK\nBEHIND YOU",
					Color3.fromRGB(255, 235, 235),
					Color3.fromRGB(145, 14, 20)
				)
			else
				restorePart(bPoster)
				setSurfaceLabel(
					bPoster,
					"PosterGui",
					"PosterText",
					"SNACK SALE\n24 HOURS",
					Color3.fromRGB(255, 248, 215),
					Color3.fromRGB(36, 112, 88)
				)
			end
		end
	elseif anomalyId == "BlackFloorMistPool" then
		for idx = 1, 3 do
			local mist = props:FindFirstChild("ColdFloorMist_" .. tostring(idx)) :: BasePart?
			if mist then
				if enable then
					mist.Transparency = 0.12
				else
					restorePart(mist)
				end
			end
		end
	elseif anomalyId == "SpinningColdBoxes" then
		for idx = 1, 3 do
			local box = props:FindFirstChild("ColdBox_" .. tostring(idx)) :: BasePart?
			if box then
				if enable then
					box.Color = Color3.fromRGB(125, 165, 205)
					local snap = baseline[box]
					if snap then
						box.CFrame = snap.CFrame + Vector3.new(0, 0.35, 0)
					end
				else
					restorePart(box)
				end
			end
		end
	elseif anomalyId == "FrozenThermometerAlert" then
		local thermo = props:FindFirstChild("ColdRoomThermometer") :: BasePart?
		if thermo then
			if enable then
				thermo.Color = Color3.fromRGB(220, 28, 38)
				thermo.Material = Enum.Material.Neon
				local snap = baseline[thermo]
				if snap then
					thermo.CFrame = snap.CFrame * CFrame.Angles(math.rad(12), 0, 0)
				end
				setSurfaceLabel(
					thermo,
					"ThermoGui",
					"ThermoText",
					"NGUY HIỂM\n-99°C",
					Color3.fromRGB(255, 235, 235),
					Color3.fromRGB(165, 16, 22)
				)
			else
				restorePart(thermo)
				setSurfaceLabel(
					thermo,
					"ThermoGui",
					"ThermoText",
					"KHO LẠNH\n-4°C OK",
					Color3.fromRGB(150, 235, 255),
					Color3.fromRGB(22, 36, 48)
				)
			end
		end
	elseif anomalyId == "PhantomBackDoor" then
		local pDoor = props:FindFirstChild("PhantomHallwayDoor") :: BasePart?
		local pKnob = props:FindFirstChild("PhantomDoorKnob") :: BasePart?
		if enable then
			if pDoor then
				pDoor.Transparency = 0
			end
			if pKnob then
				pKnob.Transparency = 0
			end
		else
			restorePart(pDoor)
			restorePart(pKnob)
		end
	elseif anomalyId == "PurpleFuseIndicator" then
		local bulb = props:FindFirstChild("FuseIndicatorBulb") :: BasePart?
		if bulb then
			local bulbLight = bulb:FindFirstChild("IndicatorLight") :: PointLight?
			if enable then
				bulb.Color = Color3.fromRGB(175, 45, 255)
				bulb.Size = Vector3.new(2.2, 0.52, 0.22)
				if bulbLight then
					bulbLight.Color = Color3.fromRGB(185, 55, 255)
					bulbLight.Brightness = 1.2
				end
			else
				restorePart(bulb)
				if bulbLight then
					bulbLight.Color = Color3.fromRGB(70, 230, 125)
					bulbLight.Brightness = 0.55
				end
			end
		end
	elseif anomalyId == "HallwayWallScratchMarks" then
		for idx = 1, 4 do
			local sc = props:FindFirstChild("WallScratch_" .. tostring(idx)) :: BasePart?
			if sc then
				if enable then
					sc.Transparency = 0
				else
					restorePart(sc)
				end
			end
		end
	-- ===== 5 KỊCH BẢN DỊ THƯỜNG UPDATE 1.1 (1 MỚI / KHU VỰC -> TỔNG 40) =====
	elseif anomalyId == "CursedNightRulesBoard" then
		local rulesBoard = props:FindFirstChild("ShiftRulesBoard") :: BasePart?
		if rulesBoard then
			if enable then
				rulesBoard.Color = Color3.fromRGB(175, 18, 26)
				rulesBoard.Material = Enum.Material.Neon
				rulesBoard.CFrame = getBaseCFrame(rulesBoard) * CFrame.Angles(math.rad(-14), 0, 0)
				setSurfaceLabel(
					rulesBoard,
					"RulesGui",
					"RulesText",
					"ĐỪNG MỞ CỬA!\nNÓ ĐANG ĐỨNG\nSAU LƯNG BẠN",
					Color3.fromRGB(255, 232, 232),
					Color3.fromRGB(150, 12, 18)
				)
			else
				restorePart(rulesBoard)
				setSurfaceLabel(
					rulesBoard,
					"RulesGui",
					"RulesText",
					"NỘI QUY CA ĐÊM\n1. ĐÓNG CỬA 12H\n2. KIỂM KHO ĐỦ KPI",
					Color3.fromRGB(205, 238, 255),
					Color3.fromRGB(22, 34, 48)
				)
			end
		end
	elseif anomalyId == "BloodyGlassHandprints" then
		for idx = 1, 5 do
			local hp = props:FindFirstChild("GlassHandprint_" .. tostring(idx)) :: BasePart?
			if hp then
				if enable then
					hp.Transparency = 0.08
				else
					restorePart(hp)
				end
			end
		end
	elseif anomalyId == "LevitatingStockCart" then
		local cartBody = props:FindFirstChild("StockCartBody") :: BasePart?
		local cartHandle = props:FindFirstChild("StockCartHandle") :: BasePart?
		local cartCrate = props:FindFirstChild("StockCartCrate") :: BasePart?
		if enable then
			if cartBody then
				cartBody.Color = Color3.fromRGB(165, 28, 45)
				cartBody.CFrame = (getBaseCFrame(cartBody) + Vector3.new(0, 4.4, 0))
					* CFrame.Angles(math.rad(180), math.rad(25), math.rad(12))
			end
			if cartHandle then
				cartHandle.Color = Color3.fromRGB(215, 45, 65)
				cartHandle.CFrame = (getBaseCFrame(cartHandle) + Vector3.new(0, 3.4, 0))
					* CFrame.Angles(math.rad(180), math.rad(25), math.rad(12))
			end
			if cartCrate then
				cartCrate.Color = Color3.fromRGB(170, 38, 225)
				cartCrate.Material = Enum.Material.Neon
				cartCrate.CFrame = (getBaseCFrame(cartCrate) + Vector3.new(0, 4.9, 0))
					* CFrame.Angles(math.rad(165), math.rad(-35), math.rad(18))
			end
		else
			restorePart(cartBody)
			restorePart(cartHandle)
			restorePart(cartCrate)
		end
	elseif anomalyId == "OverdriveRedColdVent" then
		local ventFrame = props:FindFirstChild("ColdRoomVentFrame") :: BasePart?
		local ventBlade = props:FindFirstChild("ColdRoomVentBlade") :: BasePart?
		if enable then
			if ventFrame then
				ventFrame.Color = Color3.fromRGB(145, 22, 28)
			end
			if ventBlade then
				ventBlade.Color = Color3.fromRGB(245, 35, 45)
				ventBlade.Material = Enum.Material.Neon
			end
		else
			restorePart(ventFrame)
			restorePart(ventBlade)
		end
	elseif anomalyId == "GiantInvertedExtinguisher" then
		local ext = props:FindFirstChild("HallwayFireExtinguisher") :: BasePart?
		local nozzle = props:FindFirstChild("FireExtNozzle") :: BasePart?
		if enable then
			if ext then
				ext.Size = Vector3.new(2.3, 6.2, 2.3)
				ext.Color = Color3.fromRGB(140, 25, 225)
				ext.Material = Enum.Material.Neon
				ext.CFrame = (getBaseCFrame(ext) + Vector3.new(0, 2.4, 0)) * CFrame.Angles(math.rad(180), 0, 0)
			end
			if nozzle then
				nozzle.Size = Vector3.new(0.95, 0.95, 1.8)
				nozzle.Color = Color3.fromRGB(215, 70, 255)
				nozzle.Material = Enum.Material.Neon
				nozzle.CFrame = (getBaseCFrame(nozzle) - Vector3.new(0, 2.2, 0)) * CFrame.Angles(math.rad(180), 0, 0)
			end
		else
			restorePart(ext)
			restorePart(nozzle)
		end
	end
end

function AnomalyManager.ReapplyActiveVisuals()
	for _, entry in pairs(activeByZone) do
		applyAnomalyVisual(entry.Id, true)
	end
end

function AnomalyManager.StepDynamicAnimations(dt: number)
	dynamicAnimAcc += dt
	if dynamicAnimAcc < DYNAMIC_ANIM_STEP_INTERVAL then
		return
	end
	dynamicAnimAcc = 0

	local props = if storeRef then storeRef:FindFirstChild("AnomalyProps") else nil
	if not props then
		return
	end
	local now = os.clock()

	-- 1. Hoạt ảnh Kệ B: Xoay kim đồng hồ giật ngược hoặc Xe đẩy kiểm kho lơ lửng xoay chậm
	local bEntry = activeByZone["KeHangB"]
	if bEntry and bEntry.Id == "WallClockBackwards" then
		local hand = props:FindFirstChild("ClockHand") :: BasePart?
		if hand and baseline[hand] then
			hand.CFrame = baseline[hand].CFrame * CFrame.Angles(now * 4.5, 0, 0)
		end
	elseif bEntry and bEntry.Id == "LevitatingStockCart" then
		local bobY = math.sin(now * 2.2) * 0.45
		local spinY = now * 0.85
		local cartBody = props:FindFirstChild("StockCartBody") :: BasePart?
		local cartHandle = props:FindFirstChild("StockCartHandle") :: BasePart?
		local cartCrate = props:FindFirstChild("StockCartCrate") :: BasePart?
		if cartBody and baseline[cartBody] then
			local bodyCF = (baseline[cartBody].CFrame + Vector3.new(0, 4.4 + bobY, 0))
				* CFrame.Angles(math.rad(180), spinY, math.rad(12))
			cartBody.CFrame = bodyCF
			if cartHandle then
				cartHandle.CFrame = bodyCF * CFrame.new(0, 1.4, -1.75)
			end
		end
		if cartCrate and baseline[cartCrate] then
			cartCrate.CFrame = (baseline[cartCrate].CFrame + Vector3.new(0, 4.9 - bobY * 0.8, 0))
				* CFrame.Angles(math.rad(165), -spinY * 1.2, math.rad(18))
		end
	end

	-- 2. Nhấp nháy cảnh báo đỏ màn hình thu ngân khi CashierMonitorRedAlert đang bật
	local qEntry = activeByZone["QuayThuNgan"]
	if qEntry and qEntry.Id == "CashierMonitorRedAlert" then
		local screen = props:FindFirstChild("CashierMonitorScreen") :: BasePart?
		if screen then
			local flash = 0.5 + 0.5 * math.sin(now * 9.0)
			screen.Color = Color3.fromRGB(115, 12, 18):Lerp(Color3.fromRGB(245, 28, 38), flash)
		end
	end

	-- 2b. Nhịp phập phồng của dấu tay máu trên cửa kính Kệ A
	local aEntry = activeByZone["KeHangA"]
	if aEntry and aEntry.Id == "BloodyGlassHandprints" then
		for idx = 1, 5 do
			local hp = props:FindFirstChild("GlassHandprint_" .. tostring(idx)) :: BasePart?
			if hp then
				local pulse = 0.5 + 0.5 * math.sin(now * 3.5 + idx * 0.9)
				hp.Transparency = 0.04 + pulse * 0.24
			end
		end
	end

	-- 3. Hoạt ảnh Kho Lạnh: Thùng hàng xoay tròn, sương đen phập phồng hoặc quạt thông gió quay cuồng đỏ
	local kEntry = activeByZone["KhoLanh"]
	if kEntry and kEntry.Id == "SpinningColdBoxes" then
		for idx = 1, 3 do
			local box = props:FindFirstChild("ColdBox_" .. tostring(idx)) :: BasePart?
			local snap = if box then baseline[box] else nil
			if box and snap then
				box.CFrame = (snap.CFrame + Vector3.new(0, 0.35, 0))
					* CFrame.Angles(0, now * (1.1 + idx * 0.25), 0)
			end
		end
	elseif kEntry and kEntry.Id == "BlackFloorMistPool" then
		for idx = 1, 3 do
			local mist = props:FindFirstChild("ColdFloorMist_" .. tostring(idx)) :: BasePart?
			if mist then
				local wave = 0.5 + 0.5 * math.sin(now * 2.4 + idx)
				mist.Transparency = 0.08 + wave * 0.22
			end
		end
	elseif kEntry and kEntry.Id == "OverdriveRedColdVent" then
		local ventBlade = props:FindFirstChild("ColdRoomVentBlade") :: BasePart?
		if ventBlade and baseline[ventBlade] then
			ventBlade.CFrame = baseline[ventBlade].CFrame * CFrame.Angles(0, 0, now * 10.5)
		end
	end

	-- 4. Hoạt ảnh Hành Lang WC: Bình chữa cháy đảo ngược xoay lơ lửng đồng bộ cùng vòi phun
	local hEntry = activeByZone["HanhLangWC"]
	if hEntry and hEntry.Id == "GiantInvertedExtinguisher" then
		local ext = props:FindFirstChild("HallwayFireExtinguisher") :: BasePart?
		local nozzle = props:FindFirstChild("FireExtNozzle") :: BasePart?
		if ext and baseline[ext] then
			local hover = math.sin(now * 2.5) * 0.3
			local extCF = (baseline[ext].CFrame + Vector3.new(0, 2.4 + hover, 0))
				* CFrame.Angles(math.rad(180), now * 1.4, 0)
			ext.CFrame = extCF
			if nozzle then
				nozzle.CFrame = extCF * CFrame.new(0, 3.35, 0)
			end
		end
	end
end

function AnomalyManager.DetectZoneAtPosition(pos: Vector3): string?
	local closestZone: string? = nil
	local bestDist = 999
	for zoneId, zInfo in pairs(GameConfig.ZONES) do
		local half = zInfo.Size * 0.5
		local dx = math.abs(pos.X - zInfo.Center.X)
		local dz = math.abs(pos.Z - zInfo.Center.Z)
		if dx <= (half.X + 0.5) and dz <= (half.Z + 0.5) then
			local d = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(zInfo.Center.X, 0, zInfo.Center.Z)).Magnitude
			if d < bestDist then
				bestDist = d
				closestZone = zoneId
			end
		end
	end
	return closestZone
end

local function findNearbyAnomalyZoneByFocalPos(pos: Vector3, maxRadius: number): string?
	local matchedZone: string? = nil
	local bestD = maxRadius
	for zoneId, entry in pairs(activeByZone) do
		local flatD = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(entry.FocalPos.X, 0, entry.FocalPos.Z)).Magnitude
		if flatD <= bestD then
			bestD = flatD
			matchedZone = zoneId
		end
	end
	return matchedZone
end

function AnomalyManager.SpawnRandomAnomaly(preferredZoneId: string?): boolean
	local candidates: { GameConfig.AnomalySpec } = {}
	for _, entry in ipairs(GameConfig.ANOMALIES) do
		if not activeByZone[entry.ZoneId] then
			if not preferredZoneId or entry.ZoneId == preferredZoneId then
				table.insert(candidates, entry)
			end
		end
	end

	if #candidates == 0 and preferredZoneId then
		for _, entry in ipairs(GameConfig.ANOMALIES) do
			if not activeByZone[entry.ZoneId] then
				table.insert(candidates, entry)
			end
		end
	end

	if #candidates == 0 then
		return false
	end

	local chosen = candidates[math.random(1, #candidates)]
	activeByZone[chosen.ZoneId] = chosen
	applyAnomalyVisual(chosen.Id, true)
	return true
end

function AnomalyManager.SpawnSpecificAnomaly(anomalyId: string): GameConfig.AnomalySpec?
	local foundSpec: GameConfig.AnomalySpec? = nil
	for _, entry in ipairs(GameConfig.ANOMALIES) do
		if entry.Id == anomalyId then
			foundSpec = entry
			break
		end
	end
	if not foundSpec then
		return nil
	end
	local existing = activeByZone[foundSpec.ZoneId]
	if existing then
		applyAnomalyVisual(existing.Id, false)
		activeByZone[foundSpec.ZoneId] = nil
	end
	activeByZone[foundSpec.ZoneId] = foundSpec
	applyAnomalyVisual(foundSpec.Id, true)
	return foundSpec
end

function AnomalyManager.ClearUpToNAnomalies(maxToClear: number)
	local cleared = 0
	for zoneId, entry in pairs(activeByZone) do
		applyAnomalyVisual(entry.Id, false)
		activeByZone[zoneId] = nil
		cleared += 1
		if cleared >= maxToClear then
			break
		end
	end
end

function AnomalyManager.ResetAll()
	for zoneId, entry in pairs(activeByZone) do
		applyAnomalyVisual(entry.Id, false)
		activeByZone[zoneId] = nil
	end
	table.clear(falseReportsByPlayer)
end

function AnomalyManager.GetActiveCount(): number
	local n = 0
	for _ in pairs(activeByZone) do
		n += 1
	end
	return n
end

function AnomalyManager.GetNearestAnomalyDistance(pos: Vector3): number?
	local best: number? = nil
	for _, entry in pairs(activeByZone) do
		local d = (pos - entry.FocalPos).Magnitude
		if not best or d < best then
			best = d
		end
	end
	return best
end

function AnomalyManager.Init(storeModel: Model)
	storeRef = storeModel
	local props = storeModel:WaitForChild("AnomalyProps")
	local lights = storeModel:WaitForChild("CeilingLights")
	saveBaselineForFolder(props)
	saveBaselineForFolder(lights)

	Players.PlayerRemoving:Connect(function(player: Player)
		falseReportsByPlayer[player] = nil
		lastReportClock[player] = nil
		lastSabotageClock[player] = nil
		lastSabotageAttemptClock[player] = nil
	end)

	-- Báo cáo Dị thường [R] (Kiểm tra vùng đứng + bù biên FocalPos 11.5 studs để không bao giờ phạt oan!)
	RemotesInit.GetEvent("ReportAnomalyRequest").OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if lastReportClock[player] and (now - lastReportClock[player]) < 1.1 then
			return
		end
		lastReportClock[player] = now

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end

		if storeRef and storeRef:GetAttribute("ShiftActive") ~= true then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "ReportWaitShift", Args = {} },
				Color3.fromRGB(255, 200, 95)
			)
			return
		end

		local char = player.Character
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not hum or hum.Health <= 0 or not root then
			return
		end

		local zoneId = AnomalyManager.DetectZoneAtPosition(root.Position)
		if not zoneId then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "ReportInsideStore", Args = {} },
				Color3.fromRGB(255, 190, 85)
			)
			return
		end

		local resolvedZoneId: string? = if activeByZone[zoneId] then zoneId else findNearbyAnomalyZoneByFocalPos(root.Position, 11.5)

		if resolvedZoneId and activeByZone[resolvedZoneId] then
			local activeEntry = activeByZone[resolvedZoneId]
			applyAnomalyVisual(activeEntry.Id, false)
			activeByZone[resolvedZoneId] = nil
			falseReportsByPlayer[player] = 0
			playStoreSound("AnomalyClearedSound")
			spawnAnomalyClearedPulse(activeEntry.FocalPos)

			local prof = DataManager.GetProfile(player)
			if prof then
				prof.AnomaliesCleared += 1
			end
			DataManager.AddPay(player, GameConfig.REWARDS.AnomalyClearedPay, "AnomalyCleared")
			DataManager.RecordShiftContribution(player, "Anomaly")
			AnalyticsTracker.LogClearedFirstAnomaly(player)

			local isNewDiscovery, totalFound, milestoneHit = DataManager.RecordAnomalyDiscovery(player, activeEntry.Id)
			DailyRetentionManager.IncrementQuest(player, "DailyAnomaly", 1)
			if isNewDiscovery then
				DailyRetentionManager.SyncProgressionToClient(player, nil)
			end
			if milestoneHit then
				if DataManager.HasLegend40Badge(player) then
					BadgeManager.Award(player, "AnomalyLegend40")
				end
				StaffHealthManager.RefreshNameBadge(player)
				task.spawn(DataManager.SavePlayer, player, false)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{
						Key = "AnomalyMilestone",
						Args = {
							player.DisplayName,
							totalFound,
							#GameConfig.ANOMALIES,
							"@milestone:" .. milestoneHit.Id,
							milestoneHit.RewardPay,
						},
					},
					Color3.fromRGB(255, 210, 95)
				)
			else
				local newTag = if isNewDiscovery
					then string.format(" [%d/%d]", totalFound, #GameConfig.ANOMALIES)
					else ""
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{
						Key = "AnomalyCleared",
						Args = {
							player.DisplayName,
							"@anom:" .. activeEntry.Id,
							"@zone:" .. resolvedZoneId,
							GameConfig.REWARDS.AnomalyClearedPay,
							newTag,
						},
					},
					Color3.fromRGB(90, 240, 145)
				)
			end
		else
			local strikes = (falseReportsByPlayer[player] or 0) + 1
			falseReportsByPlayer[player] = strikes
			playStoreSound("FalseReportSound")
			local blackoutNow = storeRef ~= nil and storeRef:GetAttribute("IsBlackout") == true

			if strikes >= GameConfig.FALSE_REPORTS_TO_PENALTY and not blackoutNow then
				falseReportsByPlayer[player] = 0
				AnomalyManager.SpawnRandomAnomaly(nil)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
					{ Key = "FalseReportPenalty", Args = { player.DisplayName } },
					Color3.fromRGB(255, 80, 80)
				)
			else
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "FalseReportWarn", Args = { "@zone:" .. zoneId } },
					Color3.fromRGB(255, 140, 75)
				)
			end
		end
	end)

	-- Thả Dị thường Hù Bạn Bè [G] (Chống spam 0.8s, chặn khi Ngất/Trong Tủ, Cooldown 15s & Bảo vệ lượt lúc Blackout!)
	RemotesInit.GetEvent("TriggerSabotageRequest").OnServerEvent:Connect(function(player: Player)
		local attemptNow = os.clock()
		if lastSabotageAttemptClock[player] and (attemptNow - lastSabotageAttemptClock[player]) < 0.8 then
			return
		end
		lastSabotageAttemptClock[player] = attemptNow

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end

		if storeRef and storeRef:GetAttribute("ShiftActive") ~= true then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "SabotageWaitShift", Args = {} },
				Color3.fromRGB(255, 195, 95)
			)
			return
		end

		if storeRef and storeRef:GetAttribute("IsBlackout") == true then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "SabotageBlackout", Args = {} },
				Color3.fromRGB(255, 185, 85)
			)
			return
		end
		local prof = DataManager.GetProfile(player)
		if not prof or prof.MonsterSabotageCharges <= 0 then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "SabotageNoCharges", Args = {} },
				Color3.fromRGB(255, 175, 80)
			)
			return
		end

		local now = os.clock()
		if lastSabotageClock[player] then
			local elapsed = now - lastSabotageClock[player]
			if elapsed < GameConfig.SABOTAGE_COOLDOWN_SECONDS then
				local remain = math.ceil(GameConfig.SABOTAGE_COOLDOWN_SECONDS - elapsed)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "SabotageCooldown", Args = { remain } },
					Color3.fromRGB(215, 150, 255)
				)
				return
			end
		end

		local char = player.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local nearZone = if root then AnomalyManager.DetectZoneAtPosition(root.Position) else nil

		if AnomalyManager.SpawnRandomAnomaly(nearZone) then
			lastSabotageClock[player] = now
			prof.MonsterSabotageCharges -= 1
			MonetizationService.SyncPerksToClient(player)
			task.spawn(DataManager.SavePlayer, player, false)
			RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
				{ Key = "SabotageUsed", Args = {} },
				Color3.fromRGB(205, 90, 255)
			)
		else
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "SabotageAllFull", Args = {} },
				Color3.fromRGB(255, 180, 90)
			)
		end
	end)
end

return AnomalyManager
