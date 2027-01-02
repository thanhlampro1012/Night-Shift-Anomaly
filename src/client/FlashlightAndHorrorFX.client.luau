--!strict
-- Đèn pin cầm tay xoay mượt theo hướng nhìn Camera & Hiệu ứng viền máu nhịp tim khi Thực Thể tiến gần hoặc bị ngất

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local beamHolder = Instance.new("Part")
beamHolder.Name = "LocalCameraFlashlight"
beamHolder.Anchored = true
beamHolder.CanCollide = false
beamHolder.CanQuery = false
beamHolder.CanTouch = false
beamHolder.Transparency = 1
beamHolder.Size = Vector3.new(0.5, 0.5, 0.5)
beamHolder.Parent = Workspace

local spotLight = Instance.new("SpotLight")
spotLight.Face = Enum.NormalId.Front
spotLight.Angle = 48
spotLight.Range = 54
spotLight.Brightness = 2.6
spotLight.Shadows = true
spotLight.Color = Color3.fromRGB(255, 246, 215)
spotLight.Parent = beamHolder

local horrorOverlayGui = Instance.new("ScreenGui")
horrorOverlayGui.Name = "HorrorProximityFX"
horrorOverlayGui.IgnoreGuiInset = true
horrorOverlayGui.ResetOnSpawn = false
horrorOverlayGui.DisplayOrder = -1
horrorOverlayGui.Parent = playerGui

local redPulse = Instance.new("Frame")
redPulse.Size = UDim2.fromScale(1, 1)
redPulse.BackgroundColor3 = Color3.fromRGB(170, 12, 20)
redPulse.BackgroundTransparency = 1
redPulse.BorderSizePixel = 0
redPulse.Active = false
redPulse.ZIndex = 5
redPulse.Parent = horrorOverlayGui

-- Khung nhìn khe thông gió Tủ Sắt khi nhân viên đang trốn (InSafeLocker == true)
local lockerOverlay = Instance.new("Frame")
lockerOverlay.Name = "SafeLockerPeepOverlay"
lockerOverlay.Size = UDim2.fromScale(1, 1)
lockerOverlay.Position = UDim2.fromScale(0, 0)
lockerOverlay.BackgroundTransparency = 1
lockerOverlay.BorderSizePixel = 0
lockerOverlay.Active = false
lockerOverlay.Visible = false
lockerOverlay.ZIndex = 1
lockerOverlay.Parent = horrorOverlayGui

local function makeLockerMaskBar(
	name: string,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	transparency: number,
	zIndex: number
): Frame
	local bar = Instance.new("Frame")
	bar.Name = name
	bar.Position = pos
	bar.Size = size
	bar.BackgroundColor3 = color
	bar.BackgroundTransparency = transparency
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.ZIndex = zIndex
	bar.Parent = lockerOverlay
	return bar
end

-- Hai dải thép tối lớn trên-dưới đóng khung tầm nhìn khe ngang ở giữa
makeLockerMaskBar("TopDoorPanel", UDim2.fromScale(0, -0.04), UDim2.fromScale(1, 0.38), Color3.fromRGB(6, 8, 12), 0.03, 1)
makeLockerMaskBar("BottomDoorPanel", UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.38), Color3.fromRGB(6, 8, 12), 0.03, 1)
-- Viền mép thép phản sáng nhẹ dọc khe nhìn
makeLockerMaskBar("TopSlitBevel", UDim2.fromScale(0, 0.34), UDim2.new(1, 0, 0, 3), Color3.fromRGB(34, 44, 58), 0.15, 2)
makeLockerMaskBar("BottomSlitBevel", UDim2.new(0, 0, 0.66, -3), UDim2.new(1, 0, 0, 3), Color3.fromRGB(34, 44, 58), 0.15, 2)
-- Hai khung hông tủ hai bên trái-phải
makeLockerMaskBar("LeftSideRail", UDim2.fromScale(0, 0.34), UDim2.fromScale(0.08, 0.32), Color3.fromRGB(8, 10, 15), 0.08, 2)
makeLockerMaskBar("RightSideRail", UDim2.fromScale(0.92, 0.34), UDim2.fromScale(0.08, 0.32), Color3.fromRGB(8, 10, 15), 0.08, 2)
-- Hai nan thông gió ngang mảnh chia khe nhìn lén thành 3 khe thông gió sắt chân thực
makeLockerMaskBar("VentLouverTop", UDim2.fromScale(0.08, 0.425), UDim2.fromScale(0.84, 0.026), Color3.fromRGB(10, 13, 19), 0.1, 2)
makeLockerMaskBar("VentLouverBottom", UDim2.fromScale(0.08, 0.555), UDim2.fromScale(0.84, 0.026), Color3.fromRGB(10, 13, 19), 0.1, 2)

local OVERLOAD_FLICKER_DURATION = 0.07
local OVERLOAD_FLICKER_INTERVAL_MIN = 8
local OVERLOAD_FLICKER_INTERVAL_MAX = 12

-- Âm thanh tâm lý cục bộ (Nhịp tim tăng tốc theo khoảng cách Thực Thể + tiếng tít Máy Đo EMF)
local heartbeatSound = Instance.new("Sound")
heartbeatSound.Name = "LocalHeartbeatPulse"
heartbeatSound.SoundId = GameConfig.SOUNDS.HeartbeatPulse
heartbeatSound.Volume = 0.35
heartbeatSound.PlaybackSpeed = 0.58
heartbeatSound.Looped = false
heartbeatSound.Parent = horrorOverlayGui

local emfBeepSound = Instance.new("Sound")
emfBeepSound.Name = "LocalEmfBeep"
emfBeepSound.SoundId = GameConfig.SOUNDS.EmfBeep
emfBeepSound.Volume = 0.24
emfBeepSound.PlaybackSpeed = 2.0
emfBeepSound.Looped = false
emfBeepSound.Parent = horrorOverlayGui

local flashlightClickSound = Instance.new("Sound")
flashlightClickSound.Name = "LocalFlashlightClick"
flashlightClickSound.SoundId = GameConfig.SOUNDS.FlashlightClick
flashlightClickSound.Volume = 0.22
flashlightClickSound.PlaybackSpeed = 2.8
flashlightClickSound.Looped = false
flashlightClickSound.Parent = horrorOverlayGui

-- Chỉ đặt giá trị mặc định nếu PlayerPerksSync chưa nạp cài đặt đã lưu từ DataStore
if localPlayer:GetAttribute("CameraShakeEnabled") == nil then
	localPlayer:SetAttribute("CameraShakeEnabled", true)
end
if localPlayer:GetAttribute("SfxVolumeScale") == nil then
	localPlayer:SetAttribute("SfxVolumeScale", 1.0)
end
if localPlayer:GetAttribute("BgmVolumeScale") == nil then
	localPlayer:SetAttribute("BgmVolumeScale", 0.7)
end
if localPlayer:GetAttribute("LowSpecMode") == nil then
	localPlayer:SetAttribute("LowSpecMode", false)
end
if localPlayer:GetAttribute("GraphicsQuality") == nil then
	local initLow = localPlayer:GetAttribute("LowSpecMode") == true
	localPlayer:SetAttribute("GraphicsQuality", if initLow then 1 else 2)
end

local bgmGroup = Instance.new("SoundGroup")
bgmGroup.Name = "NSA_BGM"
bgmGroup.Parent = horrorOverlayGui

local ambientBgmSound = Instance.new("Sound")
ambientBgmSound.Name = "NightShiftAmbientBgm"
ambientBgmSound.SoundId = "rbxasset://sounds/bass.wav"
ambientBgmSound.Looped = true
ambientBgmSound.Volume = 0.08
ambientBgmSound.PlaybackSpeed = 0.52
ambientBgmSound.SoundGroup = bgmGroup
ambientBgmSound.Parent = horrorOverlayGui

local bgmEq = Instance.new("EqualizerSoundEffect")
bgmEq.LowGain = 3
bgmEq.MidGain = -4
bgmEq.HighGain = -12
bgmEq.Parent = ambientBgmSound

local function applyBgmVolume()
	local rawScale = localPlayer:GetAttribute("BgmVolumeScale")
	local scale = if typeof(rawScale) == "number" then math.clamp(rawScale, 0, 1) else 0.7
	bgmGroup.Volume = scale
	if scale <= 0.01 then
		if ambientBgmSound.IsPlaying then
			ambientBgmSound:Pause()
		end
	elseif not ambientBgmSound.IsPlaying then
		pcall(function()
			ambientBgmSound:Play()
		end)
	end
end
localPlayer:GetAttributeChangedSignal("BgmVolumeScale"):Connect(applyBgmVolume)
applyBgmVolume()

local function scaleSingleSound(snd: Sound, scale: number)
	local baseVol = snd:GetAttribute("BaseSfxVolume")
	if typeof(baseVol) ~= "number" then
		snd:SetAttribute("BaseSfxVolume", snd.Volume)
		baseVol = snd.Volume
	end
	snd.Volume = (baseVol :: number) * scale
end

local function applyStoreAudioScale()
	local rawScale = localPlayer:GetAttribute("SfxVolumeScale")
	local scale = if typeof(rawScale) == "number" then math.clamp(rawScale, 0, 1) else 1.0
	local store = Workspace:FindFirstChild("ConvenienceStore")
	local structure = if store then store:FindFirstChild("Structure") else nil
	local floor = if structure then structure:FindFirstChild("StoreTileFloor") else nil
	if floor then
		for _, child in ipairs(floor:GetChildren()) do
			if child:IsA("Sound") then
				scaleSingleSound(child, scale)
			end
		end
	end
	local rainEmitter = if structure then structure:FindFirstChild("OutsideRainEmitter") else nil
	local rainSnd = if rainEmitter then rainEmitter:FindFirstChild("OutsideRainSound") else nil
	if rainSnd and rainSnd:IsA("Sound") then
		scaleSingleSound(rainSnd, scale)
	end
	local anomalyProps = if store then store:FindFirstChild("AnomalyProps") else nil
	if anomalyProps then
		local radio = anomalyProps:FindFirstChild("StoreRadio")
		local radioSnd = if radio then radio:FindFirstChild("RadioStaticSound") else nil
		if radioSnd and radioSnd:IsA("Sound") then
			scaleSingleSound(radioSnd, scale)
		end
		local freezer = anomalyProps:FindFirstChild("FreezerDoor")
		local knockSnd = if freezer then freezer:FindFirstChild("ColdRoomKnockSound") else nil
		if knockSnd and knockSnd:IsA("Sound") then
			scaleSingleSound(knockSnd, scale)
		end
	end
	local stalker = Workspace:FindFirstChild("NightShiftStalker")
	local stalkerTorso = if stalker then stalker:FindFirstChild("StalkerTorso") else nil
	local stalkerSnd = if stalkerTorso then stalkerTorso:FindFirstChild("StalkerPresenceSound") else nil
	if stalkerSnd and stalkerSnd:IsA("Sound") then
		scaleSingleSound(stalkerSnd, scale)
	end
end

local currentGraphicsQuality = 2
local lastAppliedLightQuality = -1

local function getGraphicsQuality(): number
	local rawQ = localPlayer:GetAttribute("GraphicsQuality")
	if typeof(rawQ) == "number" then
		local q = math.floor(rawQ + 0.5)
		if q == 1 or q == 2 or q == 3 then
			return q
		end
	end
	if localPlayer:GetAttribute("LowSpecMode") == true then
		return 1
	end
	return 2
end

local function scaleParticleEmitter(pe: ParticleEmitter, quality: number)
	local origRate = pe:GetAttribute("ClientOrigRate")
	if typeof(origRate) ~= "number" then
		pe:SetAttribute("ClientOrigRate", pe.Rate)
		origRate = pe.Rate
	end
	local baseRate = origRate :: number
	if quality == 1 then
		if pe.Name == "NightRainParticles" then
			pe.Rate = 0
			pe.Enabled = false
		else
			local lowRate = math.floor(baseRate * 0.25)
			pe.Rate = lowRate
			pe.Enabled = lowRate > 0
		end
	elseif quality == 2 then
		pe.Rate = math.max(1, math.floor(baseRate * 0.6))
		pe.Enabled = true
	else
		pe.Rate = baseRate
		pe.Enabled = true
	end
end

local function applyGraphicsDescendant(desc: Instance, quality: number)
	if desc:IsA("PointLight") then
		if desc.Name == "DecorLight" or desc.Name == "LeaderboardDecorLight" or desc.Name == "QueueDecorLight" then
			desc.Enabled = quality >= 2
		end
	elseif desc:IsA("ParticleEmitter") then
		scaleParticleEmitter(desc, quality)
	end
end

local function applyGraphicsQuality()
	local quality = getGraphicsQuality()
	currentGraphicsQuality = quality

	-- 1 (Low): tat GlobalShadows & bong den pin nhung van giu den pin sang ro de soi di thuong
	-- 2 (Medium): can bang, bat GlobalShadows, tat bong dong den pin, hieu ung vua phai
	-- 3 (High): bat day du GlobalShadows, bong den pin, Bloom & hieu ung kinh di toi da
	Lighting.GlobalShadows = quality >= 2
	spotLight.Shadows = quality >= 3

	local bloom = Lighting:FindFirstChild("NightShiftBloom")
	if bloom and bloom:IsA("BloomEffect") then
		if quality == 1 then
			bloom.Enabled = false
		elseif quality == 2 then
			bloom.Enabled = true
			bloom.Intensity = 0.18
			bloom.Size = 14
		else
			bloom.Enabled = true
			bloom.Intensity = 0.34
			bloom.Size = 22
		end
	end

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		if quality == 1 then
			cc.Enabled = false
		elseif quality == 2 then
			cc.Enabled = true
			cc.Contrast = 0.12
			cc.Saturation = -0.10
		else
			cc.Enabled = true
			cc.Contrast = 0.18
			cc.Saturation = -0.16
		end
	end

	local store = Workspace:FindFirstChild("ConvenienceStore")
	if store then
		for _, desc in ipairs(store:GetDescendants()) do
			applyGraphicsDescendant(desc, quality)
		end
	end
	local stalker = Workspace:FindFirstChild("NightShiftStalker")
	if stalker then
		for _, desc in ipairs(stalker:GetDescendants()) do
			if desc:IsA("ParticleEmitter") then
				scaleParticleEmitter(desc, quality)
			end
		end
	end
end

local function applyFlashlightSkinColor()
	local rawId = localPlayer:GetAttribute("FlashlightSkinId")
	local skinId = if typeof(rawId) == "string" then rawId else "ClassicWarm"
	local spec = GameConfig.FLASHLIGHT_SKINS[skinId] or GameConfig.FLASHLIGHT_SKINS.ClassicWarm
	if spec then
		spotLight.Color = spec.BeamColor
	end
end

localPlayer:GetAttributeChangedSignal("SfxVolumeScale"):Connect(applyStoreAudioScale)
localPlayer:GetAttributeChangedSignal("GraphicsQuality"):Connect(applyGraphicsQuality)
localPlayer:GetAttributeChangedSignal("LowSpecMode"):Connect(applyGraphicsQuality)
localPlayer:GetAttributeChangedSignal("FlashlightSkinId"):Connect(applyFlashlightSkinColor)
localPlayer:GetAttributeChangedSignal("FlashlightOn"):Connect(function()
	local rawScale = localPlayer:GetAttribute("SfxVolumeScale")
	local scale = if typeof(rawScale) == "number" then math.clamp(rawScale, 0, 1) else 1.0
	if scale > 0.01 then
		flashlightClickSound.Volume = 0.22 * scale
		flashlightClickSound.TimePosition = 0
		flashlightClickSound:Play()
	end
end)

Lighting.ChildAdded:Connect(function(child: Instance)
	if child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") then
		task.defer(applyGraphicsQuality)
	end
end)

Workspace.ChildAdded:Connect(function(child: Instance)
	if child.Name == "NightShiftStalker" then
		task.defer(applyStoreAudioScale)
		task.defer(applyGraphicsQuality)
	end
end)

applyGraphicsQuality()
applyFlashlightSkinColor()

task.spawn(function()
	local store = Workspace:WaitForChild("ConvenienceStore", 15)
	if store then
		store.DescendantAdded:Connect(function(desc: Instance)
			applyGraphicsDescendant(desc, getGraphicsQuality())
		end)
	end
	applyStoreAudioScale()
	applyGraphicsQuality()
	applyFlashlightSkinColor()
end)

local currentStalkerDist: number? = nil
local currentEmfDist: number? = nil
local ownsEMF = false
local currentActiveAnomalies = 0
local currentIsBlackout = false
local prevIsBlackout = false
local currentIsNightmare = false
local nextOverloadFlickerClock: number? = nil
local overloadFlickerEndClock = 0
local nextHeartbeatClock = 0
local nextEmfBeepClock = 0
local blackoutShakeEndClock = 0
local lastHasHighBeam: boolean? = nil
local lastHidingState = false

local function rollNextFlickerDelay(): number
	local minInt = if currentIsNightmare then 6 else OVERLOAD_FLICKER_INTERVAL_MIN
	local maxInt = if currentIsNightmare then 9.5 else OVERLOAD_FLICKER_INTERVAL_MAX
	return minInt + math.random() * (maxInt - minInt)
end

RemotesInit.GetEvent("PlayerPerksSync").OnClientEvent:Connect(function(perks: { [string]: unknown })
	ownsEMF = perks.HasEMF == true
end)

RemotesInit.GetEvent("ShiftStateUpdate").OnClientEvent:Connect(function(snap: { [string]: unknown })
	if typeof(snap.StalkerDistance) == "number" then
		currentStalkerDist = snap.StalkerDistance
	else
		currentStalkerDist = nil
	end

	if typeof(snap.EMFDistance) == "number" then
		currentEmfDist = snap.EMFDistance
	else
		currentEmfDist = nil
	end

	if typeof(snap.ActiveAnomalies) == "number" then
		currentActiveAnomalies = snap.ActiveAnomalies
	else
		currentActiveAnomalies = 0
	end
	currentIsNightmare = snap.IsNightmare == true
	currentIsBlackout = snap.IsBlackout == true
	if currentIsBlackout and not prevIsBlackout then
		blackoutShakeEndClock = os.clock() + 0.5
	end
	prevIsBlackout = currentIsBlackout
end)

RunService:BindToRenderStep("NightShiftHorrorFX", Enum.RenderPriority.Camera.Value + 1, function()
	local now = os.clock()
	local cam = Workspace.CurrentCamera
	local isLightOn = localPlayer:GetAttribute("FlashlightOn") ~= false
	local isHiding = localPlayer:GetAttribute("InSafeLocker") == true
	local isKnocked = localPlayer:GetAttribute("IsKnockedOut") == true
	local isViewingCctv = localPlayer:GetAttribute("ViewingCCTV") == true
	local shakeEnabled = localPlayer:GetAttribute("CameraShakeEnabled") ~= false

	-- Nhịp chớp đèn pin siêu ngắn (0.07s) khi mức đe dọa sập điện đạt 2/3
	local isOverloadWarning = (not currentIsBlackout) and (currentActiveAnomalies >= 2)
	if isOverloadWarning then
		if nextOverloadFlickerClock == nil then
			nextOverloadFlickerClock = now + rollNextFlickerDelay()
		elseif now >= nextOverloadFlickerClock then
			overloadFlickerEndClock = now + OVERLOAD_FLICKER_DURATION
			nextOverloadFlickerClock = now + rollNextFlickerDelay()
		end
	else
		nextOverloadFlickerClock = nil
		overloadFlickerEndClock = 0
	end
	local isFlickeringOff = now < overloadFlickerEndClock

	local hasHighBeam = localPlayer:GetAttribute("HasHighBeam") == true
	if hasHighBeam ~= lastHasHighBeam or currentGraphicsQuality ~= lastAppliedLightQuality then
		lastHasHighBeam = hasHighBeam
		lastAppliedLightQuality = currentGraphicsQuality
		if currentGraphicsQuality == 1 then
			spotLight.Range = if hasHighBeam then 74 else 54
			spotLight.Brightness = if hasHighBeam then 3.5 else 2.75
			spotLight.Angle = if hasHighBeam then 56 else 50
		elseif currentGraphicsQuality == 2 then
			spotLight.Range = if hasHighBeam then 74 else 54
			spotLight.Brightness = if hasHighBeam then 3.5 else 2.6
			spotLight.Angle = if hasHighBeam then 56 else 48
		else
			spotLight.Range = if hasHighBeam then 76 else 56
			spotLight.Brightness = if hasHighBeam then 3.6 else 2.75
			spotLight.Angle = if hasHighBeam then 56 else 48
		end
	end
	local shouldEnableLight = isLightOn
		and (not isHiding)
		and (not isKnocked)
		and (not isViewingCctv)
		and (not isFlickeringOff)
	if spotLight.Enabled ~= shouldEnableLight then
		spotLight.Enabled = shouldEnableLight
	end

	-- Rung nhẹ camera lúc Sập Cầu Dao hoặc Thực Thể áp sát (tắt/bật được trên HUD; bỏ qua khi đang xem CCTV)
	if cam then
		if shakeEnabled and not isViewingCctv then
			local shakeIntensity = 0
			if now < blackoutShakeEndClock then
				local remain = (blackoutShakeEndClock - now) / 0.5
				shakeIntensity = math.max(shakeIntensity, remain * 0.014)
			end
			if currentStalkerDist and currentStalkerDist < 15 and not isKnocked then
				local nearFactor = math.clamp(1 - (currentStalkerDist / 15), 0, 1)
				shakeIntensity = math.max(shakeIntensity, nearFactor * 0.0055)
			end
			if shakeIntensity > 0.0005 then
				local rx = math.sin(now * 47) * shakeIntensity
				local ry = math.cos(now * 53) * shakeIntensity
				cam.CFrame = cam.CFrame * CFrame.Angles(rx, ry, 0)
			end
		end
		beamHolder.CFrame = cam.CFrame
	end

	local rawVol = localPlayer:GetAttribute("SfxVolumeScale")
	local sfxScale = if typeof(rawVol) == "number" then math.clamp(rawVol, 0, 1) else 1.0

	-- Âm thanh nhịp tim đôi "thình-thịch" dồn dập khi Thực Thể áp sát (< 28 studs)
	if sfxScale > 0.01 and currentStalkerDist and currentStalkerDist < 28 and not isKnocked then
		local closeness = math.clamp(1 - (currentStalkerDist / 28), 0, 1)
		local interval = 1.02 - closeness * 0.54
		if now >= nextHeartbeatClock then
			nextHeartbeatClock = now + interval
			local lubVol = (0.15 + closeness * 0.42) * sfxScale
			local lubPitch = 0.52 + closeness * 0.22
			heartbeatSound.Volume = lubVol
			heartbeatSound.PlaybackSpeed = lubPitch
			heartbeatSound.TimePosition = 0
			heartbeatSound:Play()
			task.delay(0.18, function()
				local rawV = localPlayer:GetAttribute("SfxVolumeScale")
				local curScale = if typeof(rawV) == "number" then math.clamp(rawV, 0, 1) else 1.0
				if
					curScale > 0.01
					and currentStalkerDist
					and currentStalkerDist < 28
					and localPlayer:GetAttribute("IsKnockedOut") ~= true
				then
					heartbeatSound.Volume = lubVol * 0.68
					heartbeatSound.PlaybackSpeed = lubPitch * 0.86
					heartbeatSound.TimePosition = 0
					heartbeatSound:Play()
				end
			end)
		end
	end

	-- Tiếng tít-tít tăng nhịp của Máy Đo EMF khi tiến gần vật nhiễm Dị thường
	if sfxScale > 0.01 and ownsEMF and currentEmfDist and currentEmfDist < 38 and (not isHiding) and (not isKnocked) then
		local emfNear = math.clamp(1 - (currentEmfDist / 38), 0, 1)
		local beepInterval = 1.05 - emfNear * 0.84
		if now >= nextEmfBeepClock then
			nextEmfBeepClock = now + beepInterval
			emfBeepSound.Volume = (0.12 + emfNear * 0.22) * sfxScale
			emfBeepSound.PlaybackSpeed = 1.75 + emfNear * 0.85
			emfBeepSound.TimePosition = 0
			emfBeepSound:Play()
		end
	end

	-- Lớp khung nhìn khe thông gió Tủ Sắt kèm nhịp thở khẽ tăng tốc khi Thực Thể đi ngang gần tủ
	if isHiding ~= lastHidingState then
		lastHidingState = isHiding
		lockerOverlay.Visible = isHiding
		if not isHiding then
			lockerOverlay.Position = UDim2.fromScale(0, 0)
		end
	end
	if isHiding then
		local breathSpeed = if currentStalkerDist and currentStalkerDist < 24 then 4.2 else 1.9
		local breathOffsetY = math.sin(now * breathSpeed) * 0.0045
		lockerOverlay.Position = UDim2.fromScale(0, breathOffsetY)
	end

	if isKnocked then
		redPulse.BackgroundTransparency = 0.68 + math.sin(now * 7) * 0.08
	elseif currentStalkerDist and currentStalkerDist < 30 then
		local closeness = math.clamp(1 - (currentStalkerDist / 30), 0, 1)
		local beat = math.abs(math.sin(now * (4 + closeness * 6)))
		local pulseStrength = if currentGraphicsQuality == 1
			then 0.24
			elseif currentGraphicsQuality == 2 then 0.32
			else 0.42
		redPulse.BackgroundTransparency = 1 - (closeness * pulseStrength * beat)
	elseif redPulse.BackgroundTransparency ~= 1 then
		redPulse.BackgroundTransparency = 1
	end
end)
