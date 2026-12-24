--!strict
-- Điều khiển sự kiện Sập Cầu Dao (Blackout), 3 Tủ Trốn Nhân Viên (SafeLockers 1 người/tủ) và Thực Thể Ca Đêm đi săn
-- Đồng bộ hoàn hảo với AnomalyManager.ReapplyActiveVisuals() và StaffHealthManager

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local AnomalyManager = require(script.Parent:WaitForChild("AnomalyManager"))
local StaffHealthManager = require(script.Parent:WaitForChild("StaffHealthManager"))

local BlackoutHuntDirector = {}

local storeRef: Model? = nil
local isBlackout = false
local blackoutElapsed = 0
local shiftBlackoutCount = 0
local stalkerModel: Model? = nil
local stalkerRoot: Part? = nil
local stalkerHeadingCF: CFrame = CFrame.new(0, 4.1, 22)
local stalkerWalkPhase = 0
local patrolWaypointIdx = 1
local lastAttackTime = 0
local playerCurrentLocker: { [Player]: BasePart } = {}

-- Vòng tuần tra 11 điểm bám đúng hành lang mở thật (0 va chạm mọi kệ/quầy/tủ & đi ngang trước 3 Tủ Sắt!)
local STALKER_PATROL_WAYPOINTS: { Vector3 } = {
	Vector3.new(0.0, 4.1, 18.0),
	Vector3.new(-12.2, 4.1, 10.5),
	Vector3.new(-14.5, 4.1, -10.5),
	Vector3.new(-14.5, 4.1, -16.5),
	Vector3.new(-14.5, 4.1, -10.5),
	Vector3.new(6.8, 4.1, -10.5),
	Vector3.new(17.0, 4.1, -10.5),
	Vector3.new(13.0, 4.1, -24.0),
	Vector3.new(17.0, 4.1, -10.5),
	Vector3.new(6.8, 4.1, -10.5),
	Vector3.new(6.8, 4.1, 14.5),
}

-- Định tuyến thông minh kiểm tra giao cắt tường RearPartitionCenter (X: [-9.9, +9.9], Z = -12.5) & RearDividerMid (X = 2.0)
local function computeSmartPursuitPoint(fromPos: Vector3, targetPos: Vector3): Vector3
	local inRearFrom = fromPos.Z < -12.5
	local inRearTarget = targetPos.Z < -12.5

	-- Trường hợp 1: Cả Thực Thể và Mục Tiêu ở phòng sau nhưng khác bên bức tường ngăn giữa (X = 2.0)
	if inRearFrom and inRearTarget then
		local fromLeft = fromPos.X < 2.0
		local targetLeft = targetPos.X < 2.0
		if fromLeft ~= targetLeft then
			local exitX = if fromLeft then -14.5 else 17.0
			if math.abs(fromPos.X - exitX) > 2.2 then
				return Vector3.new(exitX, 4.1, -14.8)
			end
			return Vector3.new(exitX, 4.1, -10.2)
		end
	end

	-- Trường hợp 2: Một bên ở sảnh trước, một bên ở phòng sau -> kiểm tra đoạn thẳng có cắt tường RearPartitionCenter không
	if inRearFrom ~= inRearTarget then
		local dz = targetPos.Z - fromPos.Z
		local crossX = fromPos.X
		if math.abs(dz) > 0.001 then
			local t = (-12.5 - fromPos.Z) / dz
			crossX = fromPos.X + (targetPos.X - fromPos.X) * t
		end
		if math.abs(crossX) <= 9.9 then
			local rearX = if inRearTarget then targetPos.X else fromPos.X
			local doorX = if rearX < 2.0 then -14.5 else 17.0
			if math.abs(fromPos.X - doorX) > 2.2 then
				local approachZ = if inRearFrom then -14.8 else -10.2
				return Vector3.new(doorX, 4.1, approachZ)
			end
			local throughZ = if inRearFrom then -10.2 else -14.8
			return Vector3.new(doorX, 4.1, throughZ)
		end
	end

	return targetPos
end

local function hasClearAttackLineOfSight(fromPos: Vector3, targetPos: Vector3): boolean
	if not storeRef then
		return true
	end
	local structure = storeRef:FindFirstChild("Structure")
	if not structure then
		return true
	end
	local origin = Vector3.new(fromPos.X, 4.0, fromPos.Z)
	local dest = Vector3.new(targetPos.X, 4.0, targetPos.Z)
	local dir = dest - origin
	if dir.Magnitude <= 0.1 then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { structure }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(origin, dir, params)
	return hit == nil
end


local function playStoreSound(soundName: string)
	local floor = if storeRef then storeRef.PrimaryPart else nil
	local snd = if floor then floor:FindFirstChild(soundName) :: Sound? else nil
	if snd then
		snd:Play()
	end
end

local function restoreLampNormalState(lamp: BasePart)
	lamp.Color = Color3.fromRGB(245, 250, 255)
	lamp.Material = Enum.Material.Neon
	local pl = lamp:FindFirstChild("MainLight") :: PointLight?
	if pl then
		local normCol = lamp:GetAttribute("NormalLightColor")
		local normBright = lamp:GetAttribute("NormalBrightness")
		pl.Color = if typeof(normCol) == "Color3" then normCol else Color3.fromRGB(240, 246, 255)
		pl.Brightness = if typeof(normBright) == "number" then normBright else 1.45
		pl.Range = 28
	end
end

local function setStoreLightingBlackout(blackoutActive: boolean)
	local store = storeRef
	if not store then
		return
	end
	local ceilingLights = store:FindFirstChild("CeilingLights")
	if ceilingLights then
		for _, lamp in ipairs(ceilingLights:GetChildren()) do
			if lamp:IsA("BasePart") then
				local pl = lamp:FindFirstChild("MainLight") :: PointLight?
				if blackoutActive then
					lamp.Color = Color3.fromRGB(115, 18, 22)
					lamp.Material = Enum.Material.SmoothPlastic
					if pl then
						pl.Color = Color3.fromRGB(220, 25, 30)
						pl.Brightness = 0.45
						pl.Range = 16
					end
				else
					restoreLampNormalState(lamp)
				end
			end
		end
	end

	-- Bật dải đèn sàn khẩn cấp dẫn lối về Tủ Sắt & Cầu Dao khi Sập Cầu Dao (ẩn hoàn toàn khi có điện)
	local structure = store:FindFirstChild("Structure")
	if structure then
		for stripIdx = 1, 6 do
			local strip = structure:FindFirstChild("EmergencyFloorStrip_" .. tostring(stripIdx))
			if strip and strip:IsA("BasePart") then
				strip.Transparency = if blackoutActive then 0.2 else 1
			end
		end
	end

	-- Tắt tiếng rè đèn huỳnh quang khi Sập Cầu Dao (tạo khoảng lặng rùng rợn) & bật lại khi có điện
	local floor = store.PrimaryPart
	local humSnd = if floor then floor:FindFirstChild("FluorescentHum") :: Sound? else nil
	if humSnd then
		if blackoutActive then
			humSnd:Pause()
		else
			humSnd:Resume()
		end
	end

	-- Giữ nguyên hiệu ứng đèn đỏ của CeilingDistortion nếu dị thường đó vẫn chưa được xóa!
	if not blackoutActive then
		AnomalyManager.ReapplyActiveVisuals()
	end

	local fuseBox = store:FindFirstChild("FuseBox")
	local fusePrompt = if fuseBox then fuseBox:FindFirstChild("FuseResetPrompt") :: ProximityPrompt? else nil
	if fusePrompt then
		fusePrompt.Enabled = blackoutActive
	end
end

local function makeStalkerPart(
	parent: Model,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function spawnStalker()
	if stalkerModel then
		stalkerModel:Destroy()
	end

	local m = Instance.new("Model")
	m.Name = "NightShiftStalker"
	m.Parent = Workspace

	local darkSkin = Color3.fromRGB(12, 12, 17)
	local limbSkin = Color3.fromRGB(17, 15, 22)
	local clawSkin = Color3.fromRGB(48, 16, 20)
	local startCFrame = CFrame.new(0, 4.1, 22)

	-- Thân gầy gò + Vai gù rộng + Áo khoác rách tạo bóng dáng sinh vật kinh dị rõ nét trong ánh đèn đỏ
	local body = makeStalkerPart(m, "StalkerTorso", Vector3.new(1.75, 3.1, 1.05), darkSkin, Enum.Material.Slate)
	body.CFrame = startCFrame
	m.PrimaryPart = body

	makeStalkerPart(m, "StalkerShoulders", Vector3.new(2.75, 0.95, 1.32), Color3.fromRGB(15, 14, 20), Enum.Material.Slate)
	makeStalkerPart(m, "StalkerTatterCoat", Vector3.new(2.05, 1.75, 1.2), Color3.fromRGB(10, 10, 14), Enum.Material.Fabric)

	-- Đầu hộp sọ tái nhợt + 2 điểm mắt đỏ rực riêng biệt + miệng đen há rộng khi áp sát
	local head = makeStalkerPart(
		m,
		"StalkerHead",
		Vector3.new(1.55, 1.75, 1.55),
		Color3.fromRGB(36, 34, 42),
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	head.CFrame = startCFrame * CFrame.new(0, 2.45, -0.15)

	makeStalkerPart(
		m,
		"StalkerEyeL",
		Vector3.new(0.24, 0.24, 0.24),
		Color3.fromRGB(255, 30, 42),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	makeStalkerPart(
		m,
		"StalkerEyeR",
		Vector3.new(0.24, 0.24, 0.24),
		Color3.fromRGB(255, 30, 42),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	makeStalkerPart(m, "StalkerJaw", Vector3.new(0.62, 0.42, 0.3), Color3.fromRGB(5, 4, 8), Enum.Material.SmoothPlastic)

	-- Tay chân dài mảnh + vuốt nhọn vươn về trước khi truy đuổi sát
	makeStalkerPart(m, "StalkerArmL", Vector3.new(0.46, 3.65, 0.46), limbSkin, Enum.Material.Slate)
	makeStalkerPart(m, "StalkerArmR", Vector3.new(0.46, 3.65, 0.46), limbSkin, Enum.Material.Slate)
	makeStalkerPart(m, "StalkerClawL", Vector3.new(0.32, 1.15, 0.52), clawSkin, Enum.Material.Metal)
	makeStalkerPart(m, "StalkerClawR", Vector3.new(0.32, 1.15, 0.52), clawSkin, Enum.Material.Metal)
	makeStalkerPart(m, "StalkerLegL", Vector3.new(0.58, 3.45, 0.58), limbSkin, Enum.Material.Slate)
	makeStalkerPart(m, "StalkerLegR", Vector3.new(0.58, 3.45, 0.58), limbSkin, Enum.Material.Slate)

	local redAura = Instance.new("PointLight")
	redAura.Color = Color3.fromRGB(255, 28, 38)
	redAura.Range = 17
	redAura.Brightness = 2.1
	redAura.Shadows = false
	redAura.Parent = body

	-- Hơi khói bóng tối tỏa nhẹ từ thân Thực Thể (tự động tắt trên Client khi bật Low-Spec Mobile)
	local shadowMist = Instance.new("ParticleEmitter")
	shadowMist.Name = "StalkerShadowMist"
	shadowMist.Rate = 14
	shadowMist.Lifetime = NumberRange.new(0.7, 1.2)
	shadowMist.Speed = NumberRange.new(0.8, 2.2)
	shadowMist.SpreadAngle = Vector2.new(35, 35)
	shadowMist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 2.8),
	})
	shadowMist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.48),
		NumberSequenceKeypoint.new(1, 1),
	})
	shadowMist.Color = ColorSequence.new(Color3.fromRGB(16, 8, 18))
	shadowMist.Parent = body

	-- Loa 3D không gian trầm đục có Distortion + EQ giúp cảm nhận rõ hướng Thực Thể khi trốn trong Tủ Sắt
	local stalkerDrone = Instance.new("Sound")
	stalkerDrone.Name = "StalkerPresenceSound"
	stalkerDrone.SoundId = GameConfig.SOUNDS.StalkerAmbient
	stalkerDrone.Volume = 0.54
	stalkerDrone.PlaybackSpeed = 0.36
	stalkerDrone.Looped = true
	stalkerDrone.RollOffMinDistance = 6
	stalkerDrone.RollOffMaxDistance = 44
	stalkerDrone.Parent = body

	local droneDist = Instance.new("DistortionSoundEffect")
	droneDist.Level = 0.34
	droneDist.Parent = stalkerDrone
	local droneEq = Instance.new("EqualizerSoundEffect")
	droneEq.LowGain = 6
	droneEq.MidGain = 0
	droneEq.HighGain = -8
	droneEq.Parent = stalkerDrone
	stalkerDrone:Play()

	stalkerModel = m
	stalkerRoot = body
	stalkerHeadingCF = startCFrame
	stalkerWalkPhase = 0
	patrolWaypointIdx = 1
end

local function updateStalkerRigPose(rootCFrame: CFrame, phase: number, isNightmare: boolean, isLunging: boolean)
	if not stalkerModel then
		return
	end
	local stride = math.sin(phase)
	local limpBob = math.abs(math.sin(phase)) * 0.28 + (if stride > 0 then 0.18 else 0)
	local lungeForwardPitch = if isLunging then math.rad(-10) else 0
	local hunchPitch = math.rad(-15) + lungeForwardPitch + math.sin(phase * 0.5) * math.rad(4)
	local limpRoll = math.sin(phase) * math.rad(11)
	local torsoCF = rootCFrame * CFrame.new(0, limpBob, 0) * CFrame.Angles(hunchPitch, 0, limpRoll)

	local torso = stalkerModel:FindFirstChild("StalkerTorso") :: BasePart?
	if torso then
		torso.CFrame = torsoCF
	end
	local shoulders = stalkerModel:FindFirstChild("StalkerShoulders") :: BasePart?
	if shoulders then
		shoulders.CFrame = torsoCF * CFrame.new(0, 1.15, -0.08)
	end
	local coat = stalkerModel:FindFirstChild("StalkerTatterCoat") :: BasePart?
	if coat then
		coat.CFrame = torsoCF * CFrame.new(0, -1.25, 0.12) * CFrame.Angles(math.rad(6), 0, -limpRoll * 0.4)
	end

	local head = stalkerModel:FindFirstChild("StalkerHead") :: BasePart?
	local headTilt = math.sin(phase * 1.7) * math.rad(if isNightmare or isLunging then 26 else 16)
	local headCF = torsoCF * CFrame.new(0, 2.38, -0.25) * CFrame.Angles(math.rad(12), 0, headTilt)
	if head then
		head.CFrame = headCF
	end

	local eyeL = stalkerModel:FindFirstChild("StalkerEyeL") :: BasePart?
	local eyeR = stalkerModel:FindFirstChild("StalkerEyeR") :: BasePart?
	if eyeL then
		eyeL.CFrame = headCF * CFrame.new(-0.30, 0.16, -0.70)
	end
	if eyeR then
		eyeR.CFrame = headCF * CFrame.new(0.30, 0.16, -0.70)
	end
	local jaw = stalkerModel:FindFirstChild("StalkerJaw") :: BasePart?
	if jaw then
		local jawOpen = if isLunging then 0.68 else 0.36
		jaw.Size = Vector3.new(0.58, jawOpen, 0.28)
		jaw.CFrame = headCF * CFrame.new(0, -0.34 - (jawOpen - 0.36) * 0.35, -0.64)
	end

	local armBasePitch = if isLunging then math.rad(62) else math.rad(-25)
	local armSwing = if isLunging then stride * math.rad(18) else stride * math.rad(36)

	local armL = stalkerModel:FindFirstChild("StalkerArmL") :: BasePart?
	local clawL = stalkerModel:FindFirstChild("StalkerClawL") :: BasePart?
	if armL then
		local armLCF = torsoCF
			* CFrame.new(-1.42, 0.72, -0.15)
			* CFrame.Angles(armBasePitch + armSwing, 0, math.rad(-10))
			* CFrame.new(0, -1.55, 0)
		armL.CFrame = armLCF
		if clawL then
			clawL.CFrame = armLCF * CFrame.new(0, -2.05, -0.14) * CFrame.Angles(math.rad(28), 0, 0)
		end
	end
	local armR = stalkerModel:FindFirstChild("StalkerArmR") :: BasePart?
	local clawR = stalkerModel:FindFirstChild("StalkerClawR") :: BasePart?
	if armR then
		local armRCF = torsoCF
			* CFrame.new(1.42, 0.72, -0.15)
			* CFrame.Angles(armBasePitch - armSwing, 0, math.rad(10))
			* CFrame.new(0, -1.55, 0)
		armR.CFrame = armRCF
		if clawR then
			clawR.CFrame = armRCF * CFrame.new(0, -2.05, -0.14) * CFrame.Angles(math.rad(28), 0, 0)
		end
	end

	local legL = stalkerModel:FindFirstChild("StalkerLegL") :: BasePart?
	if legL then
		legL.CFrame = rootCFrame
			* CFrame.new(-0.56, -1.15, 0)
			* CFrame.Angles(-stride * math.rad(34), 0, 0)
			* CFrame.new(0, -1.45, 0)
	end
	local legR = stalkerModel:FindFirstChild("StalkerLegR") :: BasePart?
	if legR then
		legR.CFrame = rootCFrame
			* CFrame.new(0.56, -1.15, 0)
			* CFrame.Angles(stride * math.rad(22), 0, math.rad(5))
			* CFrame.new(0, -1.45, 0)
	end
end

function BlackoutHuntDirector.ForceExitLocker(player: Player)
	local locker = playerCurrentLocker[player]
	if locker then
		if locker:GetAttribute("OccupiedUserId") == player.UserId then
			locker:SetAttribute("OccupiedUserId", 0)
		end
		playerCurrentLocker[player] = nil
	end

	if player:GetAttribute("InSafeLocker") ~= true then
		return
	end
	player:SetAttribute("InSafeLocker", false)
	playStoreSound("LockerLatchSound")

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if root then
		root.Anchored = false
		if locker then
			local exitPos = locker.Position + Vector3.new(0, -0.5, 3.8)
			root.CFrame = CFrame.lookAt(exitPos, exitPos + Vector3.new(0, 0, 5))
		end
	end
	if hum and player:GetAttribute("IsKnockedOut") ~= true then
		hum.WalkSpeed = StaffHealthManager.ComputeWalkSpeed(player)
		hum.JumpPower = 50
		hum.JumpHeight = 7.2
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	end
	if char then
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				local orig = p:GetAttribute("PreHideTransparency")
				p.Transparency = if typeof(orig) == "number" then orig else 0
			elseif p:IsA("Decal") then
				local origDecal = p:GetAttribute("PreHideTransparency")
				p.Transparency = if typeof(origDecal) == "number" then origDecal else 0
			end
		end
		local head = char:FindFirstChild("Head")
		local badge = if head then head:FindFirstChild("StaffNameBadge") else nil
		if badge and badge:IsA("BillboardGui") then
			badge.Enabled = true
		end
	end
end

local function setupSafeLockers(storeModel: Model)
	local lockers = storeModel:WaitForChild("SafeLockers")
	for _, locker in ipairs(lockers:GetChildren()) do
		if locker:IsA("BasePart") then
			local prompt = locker:FindFirstChild("HidePrompt") :: ProximityPrompt?
			if prompt then
				prompt.Triggered:Connect(function(player: Player)
					local currentlyHiding = player:GetAttribute("InSafeLocker") == true
					if currentlyHiding then
						-- Luôn cho phép bước ra khỏi tủ sắt ngay cả khi người chơi bấm Reset Character
						BlackoutHuntDirector.ForceExitLocker(player)
						return
					end

					if player:GetAttribute("IsKnockedOut") == true then
						return
					end
					local char = player.Character
					local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
					local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
					if not char or not root or not hum or hum.Health <= 0 then
						return
					end

					if not currentlyHiding then
						local occId = tonumber(locker:GetAttribute("OccupiedUserId")) or 0
						if occId ~= 0 and occId ~= player.UserId then
							RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
								player,
								{ Key = "LockerOccupied", Args = {} },
								Color3.fromRGB(255, 175, 80)
							)
							return
						end

						locker:SetAttribute("OccupiedUserId", player.UserId)
						playerCurrentLocker[player] = locker
						player:SetAttribute("InSafeLocker", true)
						playStoreSound("LockerLatchSound")
						hum.WalkSpeed = 0
						hum.JumpPower = 0
						hum.JumpHeight = 0
						hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
						local hidePos = locker.Position + Vector3.new(0, -0.5, 0)
						root.CFrame = CFrame.lookAt(hidePos, hidePos + Vector3.new(0, 0, 5))
						root.Anchored = true
						for _, p in ipairs(char:GetDescendants()) do
							if p:IsA("BasePart") or p:IsA("Decal") then
								p:SetAttribute("PreHideTransparency", p.Transparency)
								p.Transparency = 1
							end
						end
						local head = char:FindFirstChild("Head")
						local badge = if head then head:FindFirstChild("StaffNameBadge") else nil
						if badge and badge:IsA("BillboardGui") then
							badge.Enabled = false
						end
						RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
							player,
							{ Key = "HiddenInLocker", Args = {} },
							Color3.fromRGB(115, 215, 255)
						)
					else
						BlackoutHuntDirector.ForceExitLocker(player)
					end
				end)
			end
		end
	end
end

function BlackoutHuntDirector.TriggerBlackout()
	if isBlackout then
		return
	end
	isBlackout = true
	blackoutElapsed = 0
	shiftBlackoutCount += 1
	if storeRef then
		storeRef:SetAttribute("IsBlackout", true)
	end
	playStoreSound("BlackoutSlamSound")
	setStoreLightingBlackout(true)
	spawnStalker()

	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "BlackoutStart", Args = {} },
		Color3.fromRGB(255, 55, 55)
	)
end

function BlackoutHuntDirector.RestorePower(restoredByName: string?)
	if not isBlackout then
		return
	end
	isBlackout = false
	blackoutElapsed = 0
	if storeRef then
		storeRef:SetAttribute("IsBlackout", false)
	end
	if stalkerModel then
		stalkerModel:Destroy()
		stalkerModel = nil
		stalkerRoot = nil
	end

	playStoreSound("PowerRestoredSound")
	-- Đảm bảo sau khi đóng cầu dao số Dị thường còn lại tối đa là 1 (tránh sập điện lại ngay khung hình kế tiếp!)
	local toClear = math.max(2, AnomalyManager.GetActiveCount() - 1)
	AnomalyManager.ClearUpToNAnomalies(toClear)
	setStoreLightingBlackout(false)

	local actor = restoredByName or "@role:System"
	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "PowerRestored", Args = { actor } },
		Color3.fromRGB(95, 240, 150)
	)
end

local function dimCeilingLampTemporarily(lamp: BasePart?, durationSec: number)
	if not lamp then
		return
	end
	local pl = lamp:FindFirstChild("MainLight") :: PointLight?
	lamp.Color = Color3.fromRGB(48, 52, 62)
	lamp.Material = Enum.Material.SmoothPlastic
	if pl then
		pl.Brightness = 0.12
	end
	task.delay(durationSec, function()
		if not isBlackout and lamp.Parent then
			restoreLampNormalState(lamp)
			AnomalyManager.ReapplyActiveVisuals()
		end
	end)
end

function BlackoutHuntDirector.TriggerMidShiftScare(forcedVariant: number?)
	local store = storeRef
	if isBlackout or not store then
		return
	end

	local variant = if typeof(forcedVariant) == "number"
		then math.clamp(math.floor(forcedVariant), 1, 3)
		else math.random(1, 3)

	local ceilingLights = store:FindFirstChild("CeilingLights")
	local props = store:FindFirstChild("AnomalyProps")

	-- Kịch bản 2: Đài Radio Quầy Thu Ngân tự bật sóng rè 3D (không biến đổi AnomalyProps để tránh báo cáo nhầm [R])
	if variant == 2 then
		RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
			{ Key = "MidShiftScareRadio", Args = {} },
			Color3.fromRGB(220, 165, 255)
		)
		local radio = if props then props:FindFirstChild("StoreRadio") else nil
		local staticSnd = if radio then radio:FindFirstChild("RadioStaticSound") :: Sound? else nil
		if staticSnd then
			staticSnd:Play()
			task.delay(1.3, function()
				if not isBlackout and staticSnd.Parent then
					staticSnd:Play()
				end
			end)
		else
			playStoreSound("DoorChimeSound")
		end
		local cashierLamp = if ceilingLights then ceilingLights:FindFirstChild("Lamp_Cashier") :: BasePart? else nil
		dimCeilingLampTemporarily(cashierLamp, 3.2)
		return
	end

	-- Kịch bản 3: 3 nhịp đập mạnh vọng từ bên trong tủ đông Kho Lạnh (âm thanh 3D thuần tâm lý)
	if variant == 3 then
		RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
			{ Key = "MidShiftScareColdRoom", Args = {} },
			Color3.fromRGB(165, 210, 255)
		)
		local freezerDoor = if props then props:FindFirstChild("FreezerDoor") else nil
		local knockSnd = if freezerDoor then freezerDoor:FindFirstChild("ColdRoomKnockSound") :: Sound? else nil
		if knockSnd then
			knockSnd:Play()
			for knockIdx = 1, 2 do
				task.delay(knockIdx * 0.58, function()
					if not isBlackout and knockSnd.Parent then
						knockSnd:Play()
					end
				end)
			end
		else
			playStoreSound("DoorChimeSound")
		end
		local coldLamp = if ceilingLights then ceilingLights:FindFirstChild("Lamp_ColdRoom") :: BasePart? else nil
		dimCeilingLampTemporarily(coldLamp, 3.4)
		return
	end

	-- Kịch bản 1 (Mặc định): *Ding-Dong* bóng khách mắt trắng đứng ngoài cửa kính + chớp 1 đèn trần
	playStoreSound("DoorChimeSound")
	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "MidShiftScare3AM", Args = {} },
		Color3.fromRGB(220, 165, 255)
	)

	local structure = store:FindFirstChild("Structure")
	local visitor = if structure then structure:FindFirstChild("MidShiftVisitor") :: BasePart? else nil
	local visitorEyes = if structure then structure:FindFirstChild("MidShiftVisitorEyes") :: BasePart? else nil
	if visitor then
		visitor.Transparency = 0.14
	end
	if visitorEyes then
		visitorEyes.Transparency = 0
	end

	if ceilingLights then
		local lamps: { BasePart } = {}
		for _, child in ipairs(ceilingLights:GetChildren()) do
			if child:IsA("BasePart") and child.Name ~= "HallwayLamp" then
				table.insert(lamps, child)
			end
		end
		if #lamps > 0 then
			dimCeilingLampTemporarily(lamps[math.random(1, #lamps)], 3.6)
		end
	end

	task.delay(3.6, function()
		if visitor then
			visitor.Transparency = 1
		end
		if visitorEyes then
			visitorEyes.Transparency = 1
		end
	end)
end

function BlackoutHuntDirector.IsBlackout(): boolean
	return isBlackout
end

function BlackoutHuntDirector.ResetShiftMetrics()
	shiftBlackoutCount = 0
end

function BlackoutHuntDirector.GetShiftBlackoutCount(): number
	return shiftBlackoutCount
end

function BlackoutHuntDirector.GetBlackoutElapsed(): number
	return blackoutElapsed
end

function BlackoutHuntDirector.GetStalkerPosition(): Vector3?
	return if stalkerRoot then stalkerRoot.Position else nil
end

function BlackoutHuntDirector.Step(dt: number)
	AnomalyManager.StepDynamicAnimations(dt)

	if not isBlackout then
		if AnomalyManager.GetActiveCount() >= GameConfig.MAX_ACTIVE_ANOMALIES_BEFORE_BLACKOUT then
			BlackoutHuntDirector.TriggerBlackout()
		end
		return
	end

	blackoutElapsed += dt
	if not stalkerRoot or not stalkerModel then
		return
	end

	local isNightmare = storeRef ~= nil and storeRef:GetAttribute("IsNightmareShift") == true
	local staffCount = #Players:GetPlayers()
	local moveSpeed = if isNightmare
		then GameConfig.STALKER.NightmareMoveSpeed
		elseif staffCount <= 1 then GameConfig.STALKER.SoloMoveSpeed
		else GameConfig.STALKER.MoveSpeed
	local atkDamage = if isNightmare then GameConfig.STALKER.NightmareAttackDamage else GameConfig.STALKER.AttackDamage

	local targetPlayer: Player? = nil
	local targetRoot: BasePart? = nil
	local bestDist = 999
	local pos = Vector3.new(stalkerHeadingCF.Position.X, 4.1, stalkerHeadingCF.Position.Z)

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr:GetAttribute("InSafeLocker") ~= true and plr:GetAttribute("IsKnockedOut") ~= true then
			local char = plr.Character
			local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			if hum and hum.Health > 0 and root then
				local d = (root.Position - pos).Magnitude
				if d < bestDist then
					bestDist = d
					targetPlayer = plr
					targetRoot = root
				end
			end
		end
	end

	-- 1.2 giây xuất hiện gầm đe dọa trước khi lao đi săn (giúp người gần cửa chính kịp phản xạ chạy trốn)
	local isTelegraphing = blackoutElapsed < GameConfig.STALKER.SpawnTelegraphSeconds
	local isLunging = isTelegraphing or (targetRoot ~= nil and bestDist < 14.5)

	local droneSnd = stalkerRoot:FindFirstChild("StalkerPresenceSound") :: Sound?
	if droneSnd then
		droneSnd.PlaybackSpeed = if isLunging then 0.54 else 0.36
	end

	local rawGoal: Vector3
	if targetRoot then
		rawGoal = targetRoot.Position
	else
		local wp = STALKER_PATROL_WAYPOINTS[patrolWaypointIdx] or STALKER_PATROL_WAYPOINTS[1]
		if (Vector3.new(wp.X - pos.X, 0, wp.Z - pos.Z)).Magnitude <= 2.4 then
			patrolWaypointIdx = (patrolWaypointIdx % #STALKER_PATROL_WAYPOINTS) + 1
			wp = STALKER_PATROL_WAYPOINTS[patrolWaypointIdx]
		end
		rawGoal = wp
	end
	local goalPos = computeSmartPursuitPoint(pos, rawGoal)

	local delta = Vector3.new(goalPos.X - pos.X, 0, goalPos.Z - pos.Z)
	local moved = false
	local stopMargin = if targetRoot then 1.5 else 0.4
	if not isTelegraphing and delta.Magnitude > (stopMargin + 0.25) then
		local stepDist = math.min(delta.Magnitude - stopMargin, moveSpeed * dt)
		local moveVec = delta.Unit * stepDist
		pos = Vector3.new(pos.X + moveVec.X, 4.1, pos.Z + moveVec.Z)
		moved = stepDist > 0.01
	end

	-- Giữ stalkerHeadingCF thẳng đứng thuần góc Yaw để không tích lũy Pitch/Roll khi dừng sát mục tiêu
	local lookTarget = Vector3.new(goalPos.X, 4.1, goalPos.Z)
	if (lookTarget - pos).Magnitude > 0.05 then
		stalkerHeadingCF = CFrame.lookAt(pos, lookTarget)
	else
		stalkerHeadingCF = CFrame.new(pos) * (stalkerHeadingCF - stalkerHeadingCF.Position)
	end

	stalkerWalkPhase += dt * (if moved then (if isNightmare then 9.2 else 7.6) else 2.6)
	updateStalkerRigPose(stalkerHeadingCF, stalkerWalkPhase, isNightmare, isLunging)

	local now = os.clock()
	if
		not isTelegraphing
		and targetPlayer
		and targetRoot
		and bestDist <= GameConfig.STALKER.AttackRange
		and (now - lastAttackTime) >= GameConfig.STALKER.AttackCooldown
		and hasClearAttackLineOfSight(pos, targetRoot.Position)
	then
		lastAttackTime = now
		StaffHealthManager.ApplyStalkerDamage(targetPlayer, atkDamage)
	end
end

function BlackoutHuntDirector.Init(storeModel: Model)
	storeRef = storeModel
	storeModel:SetAttribute("IsBlackout", false)
	setupSafeLockers(storeModel)

	Players.PlayerRemoving:Connect(function(player: Player)
		BlackoutHuntDirector.ForceExitLocker(player)
	end)

	local fuseBox = storeModel:WaitForChild("FuseBox")
	local fusePrompt = fuseBox:WaitForChild("FuseResetPrompt") :: ProximityPrompt
	fusePrompt.Triggered:Connect(function(player: Player)
		if not isBlackout or player:GetAttribute("IsKnockedOut") == true or player:GetAttribute("InSafeLocker") == true then
			return
		end
		BlackoutHuntDirector.RestorePower(player.DisplayName)
	end)
end

return BlackoutHuntDirector
