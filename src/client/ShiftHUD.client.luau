--!strict
-- Giao diện Camera Giám Sát Ca Đêm chuẩn Mobile-First cho Game 6 (v2.0):
-- Co giãn UIScale tự động cho màn hình điện thoại nhỏ, ScrollingFrame đầy đủ cả gói Hồi Sức & nút [X] đóng gọn.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LocaleConfig = require(Shared:WaitForChild("LocaleConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local WaypointController = require(script.Parent:WaitForChild("WaypointController"))

local currentLang: LocaleConfig.LanguageCode = LocaleConfig.DetectDefaultLanguage()
local function L(key: string): string
	return LocaleConfig.Get(currentLang, key)
end

local gui = Instance.new("ScreenGui")
gui.Name = "NightShiftHUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Parent = gui

local waypointScales: { UIScale } = {}

local function refreshResponsiveScale()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	local minRatio = math.min(vp.X / 920, vp.Y / 520)
	local clamped = math.clamp(minRatio, 0.68, 1.05)
	uiScale.Scale = clamped
	for _, markerScale in ipairs(waypointScales) do
		markerScale.Scale = clamped
	end
end
local cameraConn: RBXScriptConnection? = nil
local function bindCameraViewport()
	if cameraConn then
		cameraConn:Disconnect()
		cameraConn = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		refreshResponsiveScale()
		cameraConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(refreshResponsiveScale)
	end
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraViewport)
bindCameraViewport()

local function roundCorner(obj: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = obj
end

-- 1. Khung Thông Tin Ca Trực CCTV
local topPanel = Instance.new("Frame")
topPanel.AnchorPoint = Vector2.new(0.5, 0)
topPanel.Position = UDim2.new(0.5, 0, 0, 8)
topPanel.Size = UDim2.fromOffset(480, 74)
topPanel.BackgroundColor3 = Color3.fromRGB(16, 19, 24)
topPanel.BackgroundTransparency = 0.14
topPanel.Parent = gui
roundCorner(topPanel, 11)

local topStroke = Instance.new("UIStroke")
topStroke.Color = Color3.fromRGB(65, 165, 115)
topStroke.Thickness = 1.5
topStroke.Parent = topPanel

local clockAndZoneLabel = Instance.new("TextLabel")
clockAndZoneLabel.Position = UDim2.fromOffset(12, 6)
clockAndZoneLabel.Size = UDim2.new(1, -44, 0, 26)
clockAndZoneLabel.BackgroundTransparency = 1
clockAndZoneLabel.Font = Enum.Font.GothamBold
clockAndZoneLabel.TextSize = 14
clockAndZoneLabel.TextTruncate = Enum.TextTruncate.AtEnd
clockAndZoneLabel.TextColor3 = Color3.fromRGB(130, 245, 175)
clockAndZoneLabel.Text = "REC ● 12:00 AM  |  VỊ TRÍ: Kệ Hàng A & Cửa Kính"
clockAndZoneLabel.Parent = topPanel

local btnQuickHelp = Instance.new("TextButton")
btnQuickHelp.Name = "QuickHelpBtn"
btnQuickHelp.AnchorPoint = Vector2.new(1, 0)
btnQuickHelp.Position = UDim2.new(1, -8, 0, 6)
btnQuickHelp.Size = UDim2.fromOffset(24, 24)
btnQuickHelp.BackgroundColor3 = Color3.fromRGB(36, 78, 96)
btnQuickHelp.Font = Enum.Font.GothamBold
btnQuickHelp.TextSize = 13
btnQuickHelp.TextColor3 = Color3.fromRGB(220, 248, 255)
btnQuickHelp.Text = "?"
btnQuickHelp.Parent = topPanel
roundCorner(btnQuickHelp, 12)

local kpiLabel = Instance.new("TextLabel")
kpiLabel.Position = UDim2.fromOffset(12, 36)
kpiLabel.Size = UDim2.fromOffset(215, 30)
kpiLabel.BackgroundColor3 = Color3.fromRGB(26, 32, 40)
kpiLabel.Font = Enum.Font.GothamBold
kpiLabel.TextSize = 13
kpiLabel.TextColor3 = Color3.fromRGB(220, 235, 250)
kpiLabel.Text = "KPI VIỆC VẶT: 0 / 10"
kpiLabel.Parent = topPanel
roundCorner(kpiLabel, 7)

local anomalyThreatLabel = Instance.new("TextLabel")
anomalyThreatLabel.Position = UDim2.fromOffset(238, 36)
anomalyThreatLabel.Size = UDim2.fromOffset(230, 30)
anomalyThreatLabel.BackgroundColor3 = Color3.fromRGB(36, 26, 32)
anomalyThreatLabel.Font = Enum.Font.GothamBold
anomalyThreatLabel.TextSize = 13
anomalyThreatLabel.TextColor3 = Color3.fromRGB(255, 195, 95)
anomalyThreatLabel.Text = "ĐE DỌA SẬP ĐIỆN: 0 / 3"
anomalyThreatLabel.Parent = topPanel
roundCorner(anomalyThreatLabel, 7)

-- 1b. Cụm Tiện Ích Cột Trái (UIListLayout chống chồng lấn tuyệt đối trên mọi màn hình Mobile 640x360 -> PC 4K)
local leftHudStack = Instance.new("Frame")
leftHudStack.Name = "LeftHudStack"
leftHudStack.Position = UDim2.fromOffset(14, 8)
leftHudStack.Size = UDim2.fromOffset(192, 340)
leftHudStack.BackgroundTransparency = 1
leftHudStack.Parent = gui

local leftHudLayout = Instance.new("UIListLayout")
leftHudLayout.Padding = UDim.new(0, 6)
leftHudLayout.SortOrder = Enum.SortOrder.LayoutOrder
leftHudLayout.Parent = leftHudStack

-- Sơ Đồ Radar Chiến Thuật 5 Khu Vực Thu Gọn (Bật/Tắt [M], 0 tạo Instance mỗi khung, không lộ Dị thường)
local minimapExpanded = true
local minimapPanel = Instance.new("Frame")
minimapPanel.Name = "TacticalStoreMinimap"
minimapPanel.LayoutOrder = 1
minimapPanel.Size = UDim2.fromOffset(192, 124)
minimapPanel.BackgroundColor3 = Color3.fromRGB(14, 18, 25)
minimapPanel.BackgroundTransparency = 0.14
minimapPanel.Parent = leftHudStack
roundCorner(minimapPanel, 9)

local minimapStroke = Instance.new("UIStroke")
minimapStroke.Color = Color3.fromRGB(58, 142, 118)
minimapStroke.Thickness = 1.3
minimapStroke.Parent = minimapPanel

local minimapTitle = Instance.new("TextLabel")
minimapTitle.Position = UDim2.fromOffset(8, 2)
minimapTitle.Size = UDim2.new(1, -34, 0, 20)
minimapTitle.BackgroundTransparency = 1
minimapTitle.Font = Enum.Font.GothamBold
minimapTitle.TextSize = 10
minimapTitle.TextXAlignment = Enum.TextXAlignment.Left
minimapTitle.TextColor3 = Color3.fromRGB(140, 238, 195)
minimapTitle.Text = L("MinimapHeader")
minimapTitle.Parent = minimapPanel

local btnMinimapToggle = Instance.new("TextButton")
btnMinimapToggle.Name = "MinimapToggleBtn"
btnMinimapToggle.AnchorPoint = Vector2.new(1, 0)
btnMinimapToggle.Position = UDim2.new(1, -4, 0, 3)
btnMinimapToggle.Size = UDim2.fromOffset(20, 18)
btnMinimapToggle.BackgroundColor3 = Color3.fromRGB(34, 46, 60)
btnMinimapToggle.Font = Enum.Font.GothamBold
btnMinimapToggle.TextSize = 12
btnMinimapToggle.TextColor3 = Color3.fromRGB(220, 240, 255)
btnMinimapToggle.Text = "-"
btnMinimapToggle.Parent = minimapPanel
roundCorner(btnMinimapToggle, 5)

local minimapCanvas = Instance.new("Frame")
minimapCanvas.Name = "MinimapCanvas"
minimapCanvas.Position = UDim2.fromOffset(6, 24)
minimapCanvas.Size = UDim2.fromOffset(180, 94)
minimapCanvas.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
minimapCanvas.BorderSizePixel = 0
minimapCanvas.ClipsDescendants = true
minimapCanvas.Parent = minimapPanel
roundCorner(minimapCanvas, 6)

type MinimapZoneUI = {
	Frame: Frame,
	Label: TextLabel,
	BaseColor: Color3,
	LocaleKey: string,
}
local minimapZones: { [string]: MinimapZoneUI } = {}
local minimapZoneSpecs = {
	{ Id = "KhoLanh", X = 0, Y = 0, W = 32 / 60, H = 20 / 60, Color = Color3.fromRGB(24, 42, 58), Key = "MinimapZoneCold" },
	{ Id = "HanhLangWC", X = 32 / 60, Y = 0, W = 28 / 60, H = 20 / 60, Color = Color3.fromRGB(48, 34, 30), Key = "MinimapZoneWc" },
	{ Id = "QuayThuNgan", X = 0, Y = 20 / 60, W = 19 / 60, H = 40 / 60, Color = Color3.fromRGB(22, 46, 46), Key = "MinimapZonePos" },
	{ Id = "KeHangA", X = 19 / 60, Y = 20 / 60, W = 17 / 60, H = 40 / 60, Color = Color3.fromRGB(28, 33, 44), Key = "MinimapZoneA" },
	{ Id = "KeHangB", X = 36 / 60, Y = 20 / 60, W = 24 / 60, H = 40 / 60, Color = Color3.fromRGB(32, 36, 48), Key = "MinimapZoneB" },
}
for _, zDef in ipairs(minimapZoneSpecs) do
	local zf = Instance.new("Frame")
	zf.Name = "MapZone_" .. zDef.Id
	zf.Position = UDim2.fromScale(zDef.X, zDef.Y)
	zf.Size = UDim2.fromScale(zDef.W, zDef.H)
	zf.BackgroundColor3 = zDef.Color
	zf.BorderColor3 = Color3.fromRGB(48, 58, 72)
	zf.BorderSizePixel = 1
	zf.ZIndex = 2
	zf.Parent = minimapCanvas

	local zLbl = Instance.new("TextLabel")
	zLbl.Size = UDim2.fromScale(1, 1)
	zLbl.BackgroundTransparency = 1
	zLbl.Font = Enum.Font.GothamBold
	zLbl.TextSize = 8
	zLbl.TextColor3 = Color3.fromRGB(145, 168, 192)
	zLbl.Text = L(zDef.Key)
	zLbl.ZIndex = 3
	zLbl.Parent = zf

	minimapZones[zDef.Id] = {
		Frame = zf,
		Label = zLbl,
		BaseColor = zDef.Color,
		LocaleKey = zDef.Key,
	}
end

-- Hai đường tường bê tông phân tách phòng sau (giúp thấy rõ 2 cửa mở vào Kho Lạnh & Hành Lang WC)
local rearWallLine = Instance.new("Frame")
rearWallLine.Position = UDim2.fromScale(21 / 60, 19.5 / 60)
rearWallLine.Size = UDim2.new(18 / 60, 0, 0, 2)
rearWallLine.BackgroundColor3 = Color3.fromRGB(165, 178, 195)
rearWallLine.BorderSizePixel = 0
rearWallLine.ZIndex = 4
rearWallLine.Parent = minimapCanvas

local rearDivLine = Instance.new("Frame")
rearDivLine.Position = UDim2.fromScale(32 / 60, 0)
rearDivLine.Size = UDim2.new(0, 2, 20 / 60, 0)
rearDivLine.BackgroundColor3 = Color3.fromRGB(165, 178, 195)
rearDivLine.BorderSizePixel = 0
rearDivLine.ZIndex = 4
rearDivLine.Parent = minimapCanvas

local minimapLockerMark = Instance.new("Frame")
minimapLockerMark.AnchorPoint = Vector2.new(0.5, 0.5)
minimapLockerMark.Position = UDim2.fromScale((10.6 + 30) / 60, (-29.0 + 32) / 60)
minimapLockerMark.Size = UDim2.fromOffset(22, 5)
minimapLockerMark.BackgroundColor3 = Color3.fromRGB(95, 185, 245)
minimapLockerMark.BorderSizePixel = 0
minimapLockerMark.ZIndex = 5
minimapLockerMark.Parent = minimapCanvas
roundCorner(minimapLockerMark, 2)

local minimapFuseMark = Instance.new("Frame")
minimapFuseMark.AnchorPoint = Vector2.new(0.5, 0.5)
minimapFuseMark.Position = UDim2.fromScale((23.5 + 30) / 60, (-30.2 + 32) / 60)
minimapFuseMark.Size = UDim2.fromOffset(7, 7)
minimapFuseMark.BackgroundColor3 = Color3.fromRGB(255, 205, 65)
minimapFuseMark.BorderSizePixel = 0
minimapFuseMark.ZIndex = 5
minimapFuseMark.Parent = minimapCanvas
roundCorner(minimapFuseMark, 2)

local minimapPingPulse = Instance.new("Frame")
minimapPingPulse.AnchorPoint = Vector2.new(0.5, 0.5)
minimapPingPulse.Size = UDim2.fromOffset(18, 18)
minimapPingPulse.BackgroundTransparency = 0.65
minimapPingPulse.BackgroundColor3 = Color3.fromRGB(255, 195, 70)
minimapPingPulse.Visible = false
minimapPingPulse.ZIndex = 5
minimapPingPulse.Parent = minimapCanvas
roundCorner(minimapPingPulse, 9)
local minimapPingStroke = Instance.new("UIStroke")
minimapPingStroke.Color = Color3.fromRGB(255, 225, 105)
minimapPingStroke.Thickness = 1.6
minimapPingStroke.Parent = minimapPingPulse

-- Pool 6 chấm nhân viên tạo sẵn (0 cấp phát Instance trong RenderStepped)
local minimapStaffDots: { { Frame: Frame, Stroke: UIStroke } } = {}
for dotIdx = 1, 6 do
	local dot = Instance.new("Frame")
	dot.Name = "StaffDot_" .. tostring(dotIdx)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Size = UDim2.fromOffset(7, 7)
	dot.BackgroundColor3 = Color3.fromRGB(115, 220, 255)
	dot.BorderSizePixel = 0
	dot.Visible = false
	dot.ZIndex = 6
	dot.Parent = minimapCanvas
	roundCorner(dot, 5)
	local dStroke = Instance.new("UIStroke")
	dStroke.Color = Color3.fromRGB(255, 255, 255)
	dStroke.Thickness = 1
	dStroke.Enabled = false
	dStroke.Parent = dot
	table.insert(minimapStaffDots, { Frame = dot, Stroke = dStroke })
end

local minimapPingEndClock = 0
local minimapUpdateAcc = 0
local latestCurrentZoneId = ""

local function setMinimapExpanded(expanded: boolean)
	minimapExpanded = expanded
	minimapCanvas.Visible = expanded
	minimapPanel.Size = if expanded then UDim2.fromOffset(192, 124) else UDim2.fromOffset(192, 24)
	btnMinimapToggle.Text = if expanded then "-" else "+"
end

btnMinimapToggle.Activated:Connect(function()
	setMinimapExpanded(not minimapExpanded)
end)

-- 2. Đồng Hồ Máy Đo Từ Trường EMF (nằm trong LeftHudStack)
local emfBadge = Instance.new("TextLabel")
emfBadge.LayoutOrder = 2
emfBadge.Size = UDim2.fromOffset(192, 44)
emfBadge.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
emfBadge.BackgroundTransparency = 0.2
emfBadge.Font = Enum.Font.GothamBold
emfBadge.TextSize = 11
emfBadge.TextWrapped = true
emfBadge.TextColor3 = Color3.fromRGB(150, 165, 185)
emfBadge.Text = "MÁY DÒ EMF: Chưa sở hữu\n(Mở trong Shop Ca Đêm)"
emfBadge.Parent = leftHudStack
roundCorner(emfBadge, 9)

-- 2b. Thanh Quick-Ping Đồng Đội 1 Chạm (Mobile-First) & Nhãn Friend Boost / Biến Số Đêm
local pingBar = Instance.new("Frame")
pingBar.Name = "QuickPingBar"
pingBar.LayoutOrder = 3
pingBar.Size = UDim2.fromOffset(192, 28)
pingBar.BackgroundTransparency = 1
pingBar.Parent = leftHudStack

local function createPingBtn(idx: number, labelText: string, bg: Color3, pingId: string): TextButton
	local b = Instance.new("TextButton")
	b.Position = UDim2.new((idx - 1) / 3, 2, 0, 0)
	b.Size = UDim2.new(1 / 3, -4, 1, 0)
	b.BackgroundColor3 = bg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 9
	b.TextWrapped = true
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = labelText
	b.Parent = pingBar
	roundCorner(b, 7)
	b.Activated:Connect(function()
		RemotesInit.GetEvent("TeamPingRequest"):FireServer(pingId)
	end)
	return b
end

local btnPingAnomaly = createPingBtn(1, "⚠ DỊ THƯỜNG", Color3.fromRGB(165, 112, 26), "Anomaly")
local btnPingHelp = createPingBtn(2, "🆘 CỨU TÔI", Color3.fromRGB(178, 42, 48), "Help")
local btnPingShelter = createPingBtn(3, "🛡 TỦ SẮT", Color3.fromRGB(36, 108, 155), "Shelter")

local shiftBoostBadge = Instance.new("TextLabel")
shiftBoostBadge.Name = "ShiftBoostBadge"
shiftBoostBadge.LayoutOrder = 4
shiftBoostBadge.Size = UDim2.fromOffset(192, 0)
shiftBoostBadge.AutomaticSize = Enum.AutomaticSize.Y
shiftBoostBadge.BackgroundColor3 = Color3.fromRGB(24, 34, 46)
shiftBoostBadge.BackgroundTransparency = 0.18
shiftBoostBadge.Font = Enum.Font.GothamBold
shiftBoostBadge.TextSize = 10
shiftBoostBadge.TextWrapped = true
shiftBoostBadge.TextColor3 = Color3.fromRGB(140, 235, 255)
shiftBoostBadge.Visible = false
shiftBoostBadge.Parent = leftHudStack
roundCorner(shiftBoostBadge, 8)
local shiftBoostPad = Instance.new("UIPadding")
shiftBoostPad.PaddingTop = UDim.new(0, 5)
shiftBoostPad.PaddingBottom = UDim.new(0, 5)
shiftBoostPad.PaddingLeft = UDim.new(0, 7)
shiftBoostPad.PaddingRight = UDim.new(0, 7)
shiftBoostPad.Parent = shiftBoostBadge

-- 3. Banner Cảnh Báo Sự Kiện & Thanh Cảnh Báo Ngất / Đếm Ngược Toàn Đội Gục Ngã (rộng 480px khớp topPanel)
local alertBanner = Instance.new("TextLabel")
alertBanner.AnchorPoint = Vector2.new(0.5, 0)
alertBanner.Position = UDim2.new(0.5, 0, 0, 88)
alertBanner.Size = UDim2.fromOffset(480, 44)
alertBanner.BackgroundColor3 = Color3.fromRGB(22, 20, 26)
alertBanner.BackgroundTransparency = 0.18
alertBanner.Font = Enum.Font.GothamBold
alertBanner.TextSize = 13
alertBanner.TextWrapped = true
alertBanner.TextColor3 = Color3.fromRGB(255, 225, 120)
alertBanner.Text = string.format(L("WelcomeBannerFmt"), GameConfig.CURRENT_UPDATE_NAME)
alertBanner.Parent = gui
roundCorner(alertBanner, 8)

local koStatusBanner = Instance.new("TextLabel")
koStatusBanner.Name = "KnockoutStatusBanner"
koStatusBanner.AnchorPoint = Vector2.new(0.5, 0)
koStatusBanner.Position = UDim2.new(0.5, 0, 0, 138)
koStatusBanner.Size = UDim2.fromOffset(480, 34)
koStatusBanner.BackgroundColor3 = Color3.fromRGB(145, 18, 24)
koStatusBanner.BackgroundTransparency = 0.1
koStatusBanner.Font = Enum.Font.GothamBold
koStatusBanner.TextSize = 13
koStatusBanner.TextWrapped = true
koStatusBanner.TextColor3 = Color3.fromRGB(255, 238, 238)
koStatusBanner.Text = ""
koStatusBanner.Visible = false
koStatusBanner.ZIndex = 8
koStatusBanner.Parent = gui
roundCorner(koStatusBanner, 8)
local koStatusStroke = Instance.new("UIStroke")
koStatusStroke.Color = Color3.fromRGB(255, 125, 125)
koStatusStroke.Thickness = 1.6
koStatusStroke.Parent = koStatusBanner

-- 4. Cụm Nút Cảm Ứng Chính Giữa Dưới
local bottomBar = Instance.new("Frame")
bottomBar.AnchorPoint = Vector2.new(0.5, 1)
bottomBar.Position = UDim2.new(0.5, 0, 1, -12)
bottomBar.Size = UDim2.fromOffset(480, 46)
bottomBar.BackgroundTransparency = 1
bottomBar.Parent = gui

local function createBottomBtn(idx: number, title: string, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Position = UDim2.new((idx - 1) * 0.25, 4, 0, 0)
	b.Size = UDim2.new(0.25, -8, 1, 0)
	b.BackgroundColor3 = bg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextWrapped = true
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = title
	b.Parent = bottomBar
	roundCorner(b, 9)
	return b
end

local REPORT_BTN_BASE_COLOR = Color3.fromRGB(205, 55, 55)
local btnReport = createBottomBtn(1, "BÁO CÁO DỊ THƯỜNG [R]", REPORT_BTN_BASE_COLOR)
local reportPulseStroke = Instance.new("UIStroke")
reportPulseStroke.Name = "FirstAnomalyPulseStroke"
reportPulseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
reportPulseStroke.Color = Color3.fromRGB(255, 225, 95)
reportPulseStroke.Thickness = 2
reportPulseStroke.Transparency = 1
reportPulseStroke.Enabled = false
reportPulseStroke.Parent = btnReport

local btnFlashlight = createBottomBtn(2, "ĐÈN PIN: BẬT [F]", Color3.fromRGB(195, 145, 35))
local btnSabotage = createBottomBtn(3, "HÙ BẠN BÈ (0) [G]", Color3.fromRGB(125, 55, 185))
local btnShop = createBottomBtn(4, "SHOP CA ĐÊM", Color3.fromRGB(45, 115, 185))

-- 5. Bảng Shop Ca Đêm (Có ScrollingFrame, Nhãn Số Dư Lương Đêm & Nút Đóng [X])
local shopModal = Instance.new("Frame")
shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
shopModal.Position = UDim2.fromScale(0.5, 0.5)
shopModal.Size = UDim2.fromOffset(430, 305)
shopModal.BackgroundColor3 = Color3.fromRGB(18, 21, 28)
shopModal.Visible = false
shopModal.ZIndex = 10
shopModal.Parent = gui
roundCorner(shopModal, 14)

local modalStroke = Instance.new("UIStroke")
modalStroke.Color = Color3.fromRGB(65, 165, 115)
modalStroke.Thickness = 1.5
modalStroke.Parent = shopModal

local modalHeader = Instance.new("TextLabel")
modalHeader.Position = UDim2.fromOffset(14, 0)
modalHeader.Size = UDim2.new(1, -172, 0, 38)
modalHeader.BackgroundTransparency = 1
modalHeader.Font = Enum.Font.GothamBold
modalHeader.TextSize = 14
modalHeader.TextTruncate = Enum.TextTruncate.AtEnd
modalHeader.TextXAlignment = Enum.TextXAlignment.Left
modalHeader.TextColor3 = Color3.fromRGB(130, 245, 175)
modalHeader.Text = "TRANG BỊ CA ĐÊM & ĐÓNG VAI THỰC THỂ"
modalHeader.ZIndex = 11
modalHeader.Parent = shopModal

local shopBalancePill = Instance.new("TextLabel")
shopBalancePill.Name = "ShopBalancePill"
shopBalancePill.AnchorPoint = Vector2.new(1, 0)
shopBalancePill.Position = UDim2.new(1, -44, 0, 7)
shopBalancePill.Size = UDim2.fromOffset(118, 24)
shopBalancePill.BackgroundColor3 = Color3.fromRGB(38, 32, 16)
shopBalancePill.Font = Enum.Font.GothamBold
shopBalancePill.TextSize = 11
shopBalancePill.TextColor3 = Color3.fromRGB(255, 224, 102)
shopBalancePill.Text = string.format(L("ShopBalanceFmt"), 0)
shopBalancePill.ZIndex = 11
shopBalancePill.Parent = shopModal
roundCorner(shopBalancePill, 7)
local shopBalanceStroke = Instance.new("UIStroke")
shopBalanceStroke.Color = Color3.fromRGB(225, 180, 58)
shopBalanceStroke.Thickness = 1.1
shopBalanceStroke.Parent = shopBalancePill

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -8, 0, 6)
closeBtn.Size = UDim2.fromOffset(30, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 55)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Text = "X"
closeBtn.ZIndex = 11
closeBtn.Parent = shopModal
roundCorner(closeBtn, 7)

closeBtn.Activated:Connect(function()
	shopModal.Visible = false
end)

local modalScroll = Instance.new("ScrollingFrame")
modalScroll.Position = UDim2.fromOffset(12, 42)
modalScroll.Size = UDim2.new(1, -24, 1, -52)
modalScroll.BackgroundTransparency = 1
modalScroll.BorderSizePixel = 0
modalScroll.ScrollBarThickness = 5
modalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
modalScroll.CanvasSize = UDim2.fromOffset(0, 0)
modalScroll.ZIndex = 11
modalScroll.Parent = shopModal

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = modalScroll

-- Khung nhập Giftcode Tân Thủ ngay đầu bảng SHOP CA ĐÊM
local giftcodeCard = Instance.new("Frame")
giftcodeCard.Name = "GiftcodeCard"
giftcodeCard.LayoutOrder = 1
giftcodeCard.Size = UDim2.new(1, -8, 0, 70)
giftcodeCard.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
giftcodeCard.ZIndex = 11
giftcodeCard.Parent = modalScroll
roundCorner(giftcodeCard, 9)

local giftcodeStroke = Instance.new("UIStroke")
giftcodeStroke.Color = Color3.fromRGB(65, 175, 125)
giftcodeStroke.Thickness = 1.2
giftcodeStroke.Parent = giftcodeCard

local giftcodeInput = Instance.new("TextBox")
giftcodeInput.Name = "GiftcodeInput"
giftcodeInput.Position = UDim2.fromOffset(8, 8)
giftcodeInput.Size = UDim2.new(1, -112, 0, 32)
giftcodeInput.BackgroundColor3 = Color3.fromRGB(14, 18, 25)
giftcodeInput.Font = Enum.Font.GothamBold
giftcodeInput.TextSize = 12
giftcodeInput.TextColor3 = Color3.fromRGB(240, 248, 255)
giftcodeInput.PlaceholderColor3 = Color3.fromRGB(130, 145, 165)
giftcodeInput.PlaceholderText = "Nhập Giftcode (VD: UPDATE11, MART247)..."
giftcodeInput.ClearTextOnFocus = false
giftcodeInput.Text = ""
giftcodeInput.ZIndex = 12
giftcodeInput.Parent = giftcodeCard
roundCorner(giftcodeInput, 7)

local giftcodeSubmitBtn = Instance.new("TextButton")
giftcodeSubmitBtn.Name = "GiftcodeSubmitBtn"
giftcodeSubmitBtn.AnchorPoint = Vector2.new(1, 0)
giftcodeSubmitBtn.Position = UDim2.new(1, -8, 0, 8)
giftcodeSubmitBtn.Size = UDim2.fromOffset(90, 32)
giftcodeSubmitBtn.BackgroundColor3 = Color3.fromRGB(40, 165, 95)
giftcodeSubmitBtn.Font = Enum.Font.GothamBold
giftcodeSubmitBtn.TextSize = 12
giftcodeSubmitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
giftcodeSubmitBtn.Text = "NHẬN QUÀ"
giftcodeSubmitBtn.ZIndex = 12
giftcodeSubmitBtn.Parent = giftcodeCard
roundCorner(giftcodeSubmitBtn, 7)

local giftcodeStatusLabel = Instance.new("TextLabel")
giftcodeStatusLabel.Name = "GiftcodeStatusLabel"
giftcodeStatusLabel.Position = UDim2.fromOffset(10, 44)
giftcodeStatusLabel.Size = UDim2.new(1, -20, 0, 20)
giftcodeStatusLabel.BackgroundTransparency = 1
giftcodeStatusLabel.Font = Enum.Font.Gotham
giftcodeStatusLabel.TextSize = 11
giftcodeStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
giftcodeStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
giftcodeStatusLabel.TextColor3 = Color3.fromRGB(155, 180, 200)
giftcodeStatusLabel.Text = "Giftcode cộng đồng: mỗi tài khoản nhận 1 lần/mã."
giftcodeStatusLabel.ZIndex = 12
giftcodeStatusLabel.Parent = giftcodeCard

local function submitGiftcode()
	local codeText = giftcodeInput.Text
	if #codeText == 0 then
		giftcodeStatusLabel.Text = L("GiftEmptyErr")
		giftcodeStatusLabel.TextColor3 = Color3.fromRGB(255, 190, 90)
		return
	end
	giftcodeStatusLabel.Text = L("GiftChecking")
	giftcodeStatusLabel.TextColor3 = Color3.fromRGB(175, 215, 255)
	RemotesInit.GetEvent("RedeemGiftcodeRequest"):FireServer(codeText)
end

giftcodeSubmitBtn.Activated:Connect(submitGiftcode)
giftcodeInput.FocusLost:Connect(function(enterPressed: boolean)
	if enterPressed then
		submitGiftcode()
	end
end)

RemotesInit.GetEvent("RedeemGiftcodeResult").OnClientEvent:Connect(function(isOk: unknown, msg: unknown)
	local okFlag = isOk == true
	local renderedMsg = ""
	if typeof(msg) == "table" then
		local msgTbl = msg :: { [string]: unknown }
		if typeof(msgTbl.Key) == "string" then
			local msgArgs: { unknown }? = if typeof(msgTbl.Args) == "table" then (msgTbl.Args :: { unknown }) else nil
			renderedMsg = LocaleConfig.FormatBanner(currentLang, msgTbl.Key, msgArgs)
		else
			renderedMsg = tostring(msg or "")
		end
	else
		renderedMsg = tostring(msg or "")
	end
	giftcodeStatusLabel.Text = renderedMsg
	giftcodeStatusLabel.TextColor3 = if okFlag
		then Color3.fromRGB(100, 245, 155)
		else Color3.fromRGB(255, 115, 105)
	if okFlag then
		giftcodeInput.Text = ""
	end
end)

local shopItemOrder = 1
local function addShopItem(text: string, bg: Color3, callback: () -> ()): TextButton
	shopItemOrder += 1
	local itemBtn = Instance.new("TextButton")
	itemBtn.LayoutOrder = shopItemOrder
	itemBtn.Size = UDim2.new(1, -8, 0, 36)
	itemBtn.BackgroundColor3 = bg
	itemBtn.Font = Enum.Font.GothamBold
	itemBtn.TextSize = 12
	itemBtn.TextWrapped = true
	itemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	itemBtn.Text = text
	itemBtn.ZIndex = 11
	itemBtn.Parent = modalScroll
	roundCorner(itemBtn, 8)
	itemBtn.Activated:Connect(function()
		callback()
	end)
	return itemBtn
end

local btnHighBeamUpgrade = addShopItem(
	"[LƯƠNG ĐÊM: 150] Đèn Pin Cao Áp (+35% Tầm Chiếu Vĩnh Viễn)",
	Color3.fromRGB(38, 115, 110),
	function()
		RemotesInit.GetEvent("BuyStaffUpgradeRequest"):FireServer("HighBeamFlashlight")
	end
)

local btnCoffeeUpgrade = addShopItem(
	"[LƯƠNG ĐÊM: 220] Bình Cà Phê Đêm (+10% Tốc Chạy Vĩnh Viễn)",
	Color3.fromRGB(115, 80, 42),
	function()
		RemotesInit.GetEvent("BuyStaffUpgradeRequest"):FireServer("NightCoffeeThermos")
	end
)

local btnInventoryChiefUpgrade = addShopItem(
	"[LƯƠNG ĐÊM: 350] Huy Hiệu Trưởng Ca Kiểm Kho [KIỂM KHO ★]",
	Color3.fromRGB(34, 128, 108),
	function()
		RemotesInit.GetEvent("BuyStaffUpgradeRequest"):FireServer("InventoryChiefBadge")
	end
)

local btnSabotagePayItem = addShopItem(L("ShopSabotagePay"), Color3.fromRGB(95, 65, 145), function()
	RemotesInit.GetEvent("BuyStaffUpgradeRequest"):FireServer("SingleSabotageTicket")
end)

local btnProdMonsterItem = addShopItem(L("ShopProdMonster"), Color3.fromRGB(145, 50, 195), function()
	RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Product", "BecomeMonsterNext")
end)

local btnProdPowerItem = addShopItem(L("ShopProdPower"), Color3.fromRGB(195, 75, 45), function()
	RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Product", "InstantPowerOn")
end)

local btnProdReviveItem = addShopItem(L("ShopProdRevive"), Color3.fromRGB(45, 155, 90), function()
	RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Product", "EmergencyRevive")
end)

local btnEMFPass = addShopItem(
	"[PASS] Máy Đo Từ Trường EMF (Đo đúng vật nhiễm Dị thường)",
	Color3.fromRGB(45, 130, 165),
	function()
		RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Gamepass", "EMFDetectorPass")
	end
)

local btnSprintPass = addShopItem(
	"[PASS] Giày Chạy Êm (+20% Tốc chạy thoát Thực Thể)",
	Color3.fromRGB(55, 140, 95),
	function()
		RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Gamepass", "SprintShoesPass")
	end
)

local btnVIPPass = addShopItem(
	"[PASS] Thẻ Nhân Viên Cấp Cao (x1.5 Lương Đêm)",
	Color3.fromRGB(175, 130, 35),
	function()
		RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Gamepass", "SeniorStaffVIP")
	end
)

-- Mục Skin Màu Ánh Đèn Pin (100% thẩm mỹ mua bằng Lương Đêm)
shopItemOrder += 1
local skinSectionHeader = Instance.new("TextLabel")
skinSectionHeader.LayoutOrder = shopItemOrder
skinSectionHeader.Size = UDim2.new(1, -8, 0, 24)
skinSectionHeader.BackgroundColor3 = Color3.fromRGB(26, 32, 44)
skinSectionHeader.Font = Enum.Font.GothamBold
skinSectionHeader.TextSize = 11
skinSectionHeader.TextColor3 = Color3.fromRGB(155, 225, 255)
skinSectionHeader.Text = L("SkinSectionTitle")
skinSectionHeader.ZIndex = 11
skinSectionHeader.Parent = modalScroll
roundCorner(skinSectionHeader, 6)

local sortedSkins: { GameConfig.FlashlightSkinSpec } = {}
for _, spec in pairs(GameConfig.FLASHLIGHT_SKINS) do
	table.insert(sortedSkins, spec)
end
table.sort(sortedSkins, function(a: GameConfig.FlashlightSkinSpec, b: GameConfig.FlashlightSkinSpec): boolean
	return a.Order < b.Order
end)

local function makeFlashlightSkinViewport(parent: Instance, spec: GameConfig.FlashlightSkinSpec): (ViewportFrame, Model)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview3D_" .. spec.Id
	vp.Size = UDim2.fromOffset(52, 42)
	vp.Position = UDim2.fromOffset(0, 3)
	vp.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
	vp.Ambient = Color3.fromRGB(215, 222, 238)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.BorderSizePixel = 0
	vp.ZIndex = 12
	vp.Parent = parent
	roundCorner(vp, 7)
	local vpStroke = Instance.new("UIStroke")
	vpStroke.Color = spec.BeamColor
	vpStroke.Thickness = 1.4
	vpStroke.Parent = vp

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	local model = Instance.new("Model")
	model.Name = "FlashlightPreview"

	local function addPart(name: string, size: Vector3, col: Color3, mat: Enum.Material, offset: CFrame, transp: number?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = col
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		p.CFrame = offset
		p.Transparency = transp or 0
		p.Parent = model
		return p
	end

	local handle = addPart("Handle", Vector3.new(0.42, 0.42, 1.3), Color3.fromRGB(30, 36, 48), Enum.Material.Metal, CFrame.new(0, 0, 0.25))
	addPart("Head", Vector3.new(0.66, 0.66, 0.45), Color3.fromRGB(52, 60, 74), Enum.Material.Metal, CFrame.new(0, 0, -0.52))
	addPart("Lens", Vector3.new(0.56, 0.56, 0.10), spec.BeamColor, Enum.Material.Neon, CFrame.new(0, 0, -0.76))
	addPart("BeamCone", Vector3.new(0.95, 0.95, 1.15), spec.BeamColor, Enum.Material.Neon, CFrame.new(0, 0, -1.35), 0.72)
	addPart("GripRing", Vector3.new(0.46, 0.46, 0.16), spec.BeamColor, Enum.Material.Neon, CFrame.new(0, 0, 0.15))
	model.PrimaryPart = handle
	model.Parent = wm

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(Vector3.new(1.85, 0.85, -1.95), Vector3.new(0, 0, -0.25))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp, model
end

local skinButtonsById: { [string]: { Btn: TextButton, Spec: GameConfig.FlashlightSkinSpec } } = {}
local skinPreviewModels: { Model } = {}
for _, spec in ipairs(sortedSkins) do
	local skinIdCapture = spec.Id
	shopItemOrder += 1
	local row = Instance.new("Frame")
	row.Name = "SkinRow_" .. spec.Id
	row.LayoutOrder = shopItemOrder
	row.Size = UDim2.new(1, -8, 0, 48)
	row.BackgroundTransparency = 1
	row.ZIndex = 11
	row.Parent = modalScroll
	local _vp, flModel = makeFlashlightSkinViewport(row, spec)
	table.insert(skinPreviewModels, flModel)

	local btn = Instance.new("TextButton")
	btn.Position = UDim2.fromOffset(58, 2)
	btn.Size = UDim2.new(1, -58, 0, 44)
	btn.BackgroundColor3 = Color3.fromRGB(46, 56, 72)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextWrapped = true
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Text = spec.DisplayNameVI
	btn.ZIndex = 12
	btn.Parent = row
	roundCorner(btn, 8)
	btn.Activated:Connect(function()
		RemotesInit.GetEvent("FlashlightSkinRequest"):FireServer(skinIdCapture)
	end)

	skinButtonsById[spec.Id] = {
		Btn = btn,
		Spec = spec,
	}
end

-- 5b. Thẻ Tổng Kết Ca Trực 06:00 AM & Vinh Danh MVP (Hiển thị 8s nghỉ giữa ca, tự ẩn khi vào ca 12:00 AM)
local summaryCard = Instance.new("Frame")
summaryCard.Name = "ShiftSummaryCard"
summaryCard.AnchorPoint = Vector2.new(0.5, 0.5)
summaryCard.Position = UDim2.fromScale(0.5, 0.52)
summaryCard.Size = UDim2.fromOffset(476, 296)
summaryCard.BackgroundColor3 = Color3.fromRGB(15, 19, 26)
summaryCard.BackgroundTransparency = 0.06
summaryCard.Visible = false
summaryCard.ZIndex = 12
summaryCard.Parent = gui
roundCorner(summaryCard, 14)

local summaryStroke = Instance.new("UIStroke")
summaryStroke.Color = Color3.fromRGB(75, 225, 145)
summaryStroke.Thickness = 2
summaryStroke.Parent = summaryCard

local summaryTitle = Instance.new("TextLabel")
summaryTitle.Name = "SummaryTitle"
summaryTitle.Position = UDim2.fromOffset(14, 10)
summaryTitle.Size = UDim2.new(1, -28, 0, 26)
summaryTitle.BackgroundTransparency = 1
summaryTitle.Font = Enum.Font.GothamBold
summaryTitle.TextSize = 16
summaryTitle.TextColor3 = Color3.fromRGB(115, 245, 165)
summaryTitle.Text = "TỔNG KẾT CA TRỰC 06:00 AM"
summaryTitle.ZIndex = 13
summaryTitle.Parent = summaryCard

local summarySubtitle = Instance.new("TextLabel")
summarySubtitle.Name = "SummarySubtitle"
summarySubtitle.Position = UDim2.fromOffset(14, 36)
summarySubtitle.Size = UDim2.new(1, -28, 0, 18)
summarySubtitle.BackgroundTransparency = 1
summarySubtitle.Font = Enum.Font.Gotham
summarySubtitle.TextSize = 11
summarySubtitle.TextColor3 = Color3.fromRGB(185, 200, 220)
summarySubtitle.Text = "KPI Đội: 0/10  |  Nghỉ giữa ca"
summarySubtitle.ZIndex = 13
summarySubtitle.Parent = summaryCard

local mvpBanner = Instance.new("Frame")
mvpBanner.Name = "MvpBanner"
mvpBanner.Position = UDim2.fromOffset(14, 60)
mvpBanner.Size = UDim2.new(1, -28, 0, 44)
mvpBanner.BackgroundColor3 = Color3.fromRGB(40, 32, 16)
mvpBanner.ZIndex = 13
mvpBanner.Parent = summaryCard
roundCorner(mvpBanner, 9)

local mvpStroke = Instance.new("UIStroke")
mvpStroke.Color = Color3.fromRGB(255, 205, 65)
mvpStroke.Thickness = 1.5
mvpStroke.Parent = mvpBanner

local mvpLabel = Instance.new("TextLabel")
mvpLabel.Name = "MvpLabel"
mvpLabel.Position = UDim2.fromOffset(10, 4)
mvpLabel.Size = UDim2.new(1, -20, 1, -8)
mvpLabel.BackgroundTransparency = 1
mvpLabel.Font = Enum.Font.GothamBold
mvpLabel.TextSize = 12
mvpLabel.TextWrapped = true
mvpLabel.TextColor3 = Color3.fromRGB(255, 225, 105)
mvpLabel.Text = "NHÂN VIÊN XUẤT SẮC NHẤT CA"
mvpLabel.ZIndex = 14
mvpLabel.Parent = mvpBanner

local summaryHeaderRow = Instance.new("Frame")
summaryHeaderRow.Position = UDim2.fromOffset(14, 112)
summaryHeaderRow.Size = UDim2.new(1, -28, 0, 24)
summaryHeaderRow.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
summaryHeaderRow.ZIndex = 13
summaryHeaderRow.Parent = summaryCard
roundCorner(summaryHeaderRow, 6)

local function makeSummaryCell(
	parent: Instance,
	xScale: number,
	wScale: number,
	text: string,
	color: Color3,
	align: Enum.TextXAlignment,
	isBold: boolean
): TextLabel
	local cell = Instance.new("TextLabel")
	cell.Position = UDim2.new(xScale, 6, 0, 0)
	cell.Size = UDim2.new(wScale, -10, 1, 0)
	cell.BackgroundTransparency = 1
	cell.Font = if isBold then Enum.Font.GothamBold else Enum.Font.Gotham
	cell.TextSize = 11
	cell.TextXAlignment = align
	cell.TextTruncate = Enum.TextTruncate.AtEnd
	cell.TextColor3 = color
	cell.Text = text
	cell.ZIndex = 14
	cell.Parent = parent
	return cell
end

local sumHdrStaff = makeSummaryCell(summaryHeaderRow, 0.00, 0.42, L("SumColStaff"), Color3.fromRGB(165, 190, 215), Enum.TextXAlignment.Left, true)
local sumHdrKpi = makeSummaryCell(summaryHeaderRow, 0.42, 0.13, L("SumColKpi"), Color3.fromRGB(165, 190, 215), Enum.TextXAlignment.Center, true)
local sumHdrAnom = makeSummaryCell(summaryHeaderRow, 0.55, 0.17, L("SumColAnom"), Color3.fromRGB(165, 190, 215), Enum.TextXAlignment.Center, true)
local sumHdrRevive = makeSummaryCell(summaryHeaderRow, 0.72, 0.14, L("SumColRevive"), Color3.fromRGB(165, 190, 215), Enum.TextXAlignment.Center, true)
local sumHdrScore = makeSummaryCell(summaryHeaderRow, 0.86, 0.14, L("SumColScore"), Color3.fromRGB(255, 220, 110), Enum.TextXAlignment.Right, true)

local summaryRowsScroll = Instance.new("ScrollingFrame")
summaryRowsScroll.Name = "SummaryRows"
summaryRowsScroll.Position = UDim2.fromOffset(14, 140)
summaryRowsScroll.Size = UDim2.new(1, -28, 1, -152)
summaryRowsScroll.BackgroundTransparency = 1
summaryRowsScroll.BorderSizePixel = 0
summaryRowsScroll.ScrollBarThickness = 4
summaryRowsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
summaryRowsScroll.CanvasSize = UDim2.fromOffset(0, 0)
summaryRowsScroll.ZIndex = 13
summaryRowsScroll.Parent = summaryCard

local summaryRowsLayout = Instance.new("UIListLayout")
summaryRowsLayout.Padding = UDim.new(0, 5)
summaryRowsLayout.SortOrder = Enum.SortOrder.LayoutOrder
summaryRowsLayout.Parent = summaryRowsScroll

local summarySeq = 0
local prevShiftRunning = false
local closeAllModalsFn: (() -> ())? = nil

local function clearSummaryRows()
	for _, child in ipairs(summaryRowsScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

RemotesInit.GetEvent("ShiftSummaryUpdate").OnClientEvent:Connect(function(rawPayload: unknown)
	summarySeq += 1
	local curSeq = summarySeq

	if typeof(rawPayload) ~= "table" then
		summaryCard.Visible = false
		return
	end
	local payload = rawPayload :: { [string]: unknown }
	if payload.Visible ~= true then
		summaryCard.Visible = false
		return
	end

	local isVictory = payload.IsVictory == true
	local isFlawlessGrid = payload.IsFlawlessGrid == true
	local flawlessBonusVal = tonumber(payload.FlawlessBonusPay) or 0
	local tasksDoneVal = tonumber(payload.TasksDone) or 0
	local tasksReqVal = tonumber(payload.TasksRequired) or 10
	local teamBonusVal = tonumber(payload.TeamBonusPay) or 0
	local mvpBonusVal = tonumber(payload.MvpBonusPay) or 25
	local mvpName = tostring(payload.MvpName or "")
	local mvpScore = tonumber(payload.MvpScore) or 0
	local displaySec = tonumber(payload.DisplaySeconds) or 8

	if isVictory then
		summaryTitle.Text = L("SummaryWin")
		summaryTitle.TextColor3 = Color3.fromRGB(105, 245, 160)
		summaryStroke.Color = Color3.fromRGB(75, 225, 145)
		local flawlessTag = if isFlawlessGrid and flawlessBonusVal > 0
			then string.format(L("SumFlawlessTagFmt"), flawlessBonusVal)
			else ""
		summarySubtitle.Text = string.format(L("SumSubWinFmt"), tasksDoneVal, tasksReqVal, teamBonusVal) .. flawlessTag
	else
		summaryTitle.Text = L("SummaryFail")
		summaryTitle.TextColor3 = Color3.fromRGB(255, 95, 95)
		summaryStroke.Color = Color3.fromRGB(235, 65, 65)
		summarySubtitle.Text = string.format(L("SumSubFailFmt"), tasksDoneVal, tasksReqVal)
	end

	if #mvpName > 0 and mvpScore > 0 then
		mvpLabel.Text = string.format(L("SumMvpWinFmt"), mvpName, mvpBonusVal, mvpScore)
		mvpLabel.TextColor3 = Color3.fromRGB(255, 225, 105)
	else
		mvpLabel.Text = L("SumMvpNone")
		mvpLabel.TextColor3 = Color3.fromRGB(185, 195, 210)
	end

	clearSummaryRows()
	if typeof(payload.Entries) == "table" then
		for idx, rawItem in ipairs(payload.Entries :: { unknown }) do
			if typeof(rawItem) == "table" then
				local item = rawItem :: { [string]: unknown }
				local row = Instance.new("Frame")
				row.Name = "StaffRow_" .. tostring(idx)
				row.LayoutOrder = idx
				row.Size = UDim2.new(1, -4, 0, 26)
				local isMvpRow = item.IsMVP == true
				local isSelfRow = tonumber(item.UserId) == localPlayer.UserId
				if isMvpRow then
					row.BackgroundColor3 = Color3.fromRGB(52, 42, 20)
				elseif isSelfRow then
					row.BackgroundColor3 = Color3.fromRGB(24, 40, 54)
				else
					row.BackgroundColor3 = Color3.fromRGB(22, 27, 36)
				end
				row.ZIndex = 13
				row.Parent = summaryRowsScroll
				roundCorner(row, 6)

				local nameText = tostring(item.DisplayName or "Nhân Viên")
				if isMvpRow then
					nameText = "★ " .. nameText
				end
				local nameColor = if isMvpRow
					then Color3.fromRGB(255, 225, 105)
					else Color3.fromRGB(230, 240, 250)

				makeSummaryCell(row, 0.00, 0.42, nameText, nameColor, Enum.TextXAlignment.Left, isMvpRow or isSelfRow)
				makeSummaryCell(
					row,
					0.42,
					0.13,
					tostring(tonumber(item.TasksDone) or 0),
					Color3.fromRGB(150, 235, 175),
					Enum.TextXAlignment.Center,
					false
				)
				makeSummaryCell(
					row,
					0.55,
					0.17,
					tostring(tonumber(item.AnomaliesCleared) or 0),
					Color3.fromRGB(255, 170, 125),
					Enum.TextXAlignment.Center,
					false
				)
				makeSummaryCell(
					row,
					0.72,
					0.14,
					tostring(tonumber(item.RevivesDone) or 0),
					Color3.fromRGB(130, 215, 255),
					Enum.TextXAlignment.Center,
					false
				)
				makeSummaryCell(
					row,
					0.86,
					0.14,
					tostring(tonumber(item.Score) or 0),
					Color3.fromRGB(255, 225, 115),
					Enum.TextXAlignment.Right,
					true
				)
			end
		end
	end

	if closeAllModalsFn then
		closeAllModalsFn()
	else
		shopModal.Visible = false
	end
	koStatusBanner.Visible = false
	summaryCard.Visible = true

	task.delay(displaySec, function()
		if summarySeq == curSeq then
			summaryCard.Visible = false
		end
	end)
end)

-- 5c. Cụm Nút Tiện Ích Bên Phải (Sổ Tay 0/40, Điểm Danh & Nhiệm Vụ, Bỏ Phiếu Khó, Tắt/Bật Rung Cam & Cứu Viện Khẩn Cấp)
local rightQuickCol = Instance.new("Frame")
rightQuickCol.Name = "RightQuickColumn"
rightQuickCol.AnchorPoint = Vector2.new(1, 0)
rightQuickCol.Position = UDim2.new(1, -14, 0.22, 0)
rightQuickCol.Size = UDim2.fromOffset(172, 276)
rightQuickCol.BackgroundTransparency = 1
rightQuickCol.Parent = gui

local rightQuickLayout = Instance.new("UIListLayout")
rightQuickLayout.Padding = UDim.new(0, 6)
rightQuickLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightQuickLayout.Parent = rightQuickCol

local function createQuickPill(order: number, height: number, text: string, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, height)
	b.BackgroundColor3 = bg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextWrapped = true
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = text
	b.Parent = rightQuickCol
	roundCorner(b, 8)
	return b
end

local btnIndex = createQuickPill(1, 34, "SỔ TAY DỊ THƯỜNG (0/40)", Color3.fromRGB(28, 112, 108))
local btnDaily = createQuickPill(2, 34, "ĐIỂM DANH & NHIỆM VỤ", Color3.fromRGB(165, 112, 28))
local btnDifficulty = createQuickPill(3, 32, "PHIẾU CA TỚI: THƯỜNG", Color3.fromRGB(108, 46, 72))
local btnSettings = createQuickPill(4, 30, L("BtnSettings"), Color3.fromRGB(48, 64, 86))

local btnStudioQA: TextButton? = nil
if RunService:IsStudio() then
	btnStudioQA = createQuickPill(5, 28, "[QA STUDIO] TEST NHANH", Color3.fromRGB(122, 54, 165))
end

local btnQuickPower = createQuickPill(6, 38, "⚡ ĐÓNG CẦU DAO NGAY (35R$)", Color3.fromRGB(210, 72, 38))
btnQuickPower.Visible = false
local quickPowerStroke = Instance.new("UIStroke")
quickPowerStroke.Color = Color3.fromRGB(255, 220, 95)
quickPowerStroke.Thickness = 2
quickPowerStroke.Parent = btnQuickPower

local btnQuickRevive = createQuickPill(7, 38, "❤ HỒI SỨC TOÀN ĐỘI (29R$)", Color3.fromRGB(36, 165, 92))
btnQuickRevive.Visible = false
local quickReviveStroke = Instance.new("UIStroke")
quickReviveStroke.Color = Color3.fromRGB(165, 255, 195)
quickReviveStroke.Thickness = 2
quickReviveStroke.Parent = btnQuickRevive

-- Helper tạo Modal chuẩn phong cách CCTV (tự đóng các Modal khác khi mở)
local allModals: { Frame } = { shopModal }

local function closeAllModals(exceptModal: Frame?)
	for _, m in ipairs(allModals) do
		if m ~= exceptModal then
			m.Visible = false
		end
	end
end
closeAllModalsFn = function()
	closeAllModals(nil)
end

local function createCenterModal(name: string, titleText: string, w: number, h: number, accent: Color3): (Frame, TextLabel)
	local modal = Instance.new("Frame")
	modal.Name = name
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromOffset(w, h)
	modal.BackgroundColor3 = Color3.fromRGB(17, 20, 27)
	modal.Visible = false
	modal.ZIndex = 10
	modal.Parent = gui
	roundCorner(modal, 14)

	local st = Instance.new("UIStroke")
	st.Color = accent
	st.Thickness = 1.6
	st.Parent = modal

	local hdr = Instance.new("TextLabel")
	hdr.Position = UDim2.fromOffset(14, 0)
	hdr.Size = UDim2.new(1, -56, 0, 38)
	hdr.BackgroundTransparency = 1
	hdr.Font = Enum.Font.GothamBold
	hdr.TextSize = 15
	hdr.TextXAlignment = Enum.TextXAlignment.Left
	hdr.TextColor3 = accent
	hdr.Text = titleText
	hdr.ZIndex = 11
	hdr.Parent = modal

	local xBtn = Instance.new("TextButton")
	xBtn.AnchorPoint = Vector2.new(1, 0)
	xBtn.Position = UDim2.new(1, -8, 0, 6)
	xBtn.Size = UDim2.fromOffset(30, 26)
	xBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 55)
	xBtn.Font = Enum.Font.GothamBold
	xBtn.TextSize = 14
	xBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	xBtn.Text = "X"
	xBtn.ZIndex = 11
	xBtn.Parent = modal
	roundCorner(xBtn, 7)
	xBtn.Activated:Connect(function()
		modal.Visible = false
	end)

	table.insert(allModals, modal)
	return modal, hdr
end

-- Modal 1: Sổ Tay Sưu Tập Dị Thường (0/40)
local indexModal, indexHeader = createCenterModal(
	"AnomalyIndexModal",
	"SỔ TAY DỊ THƯỜNG • 0 / 40",
	470,
	320,
	Color3.fromRGB(115, 240, 205)
)

local indexMilestoneBar = Instance.new("TextLabel")
indexMilestoneBar.Position = UDim2.fromOffset(12, 38)
indexMilestoneBar.Size = UDim2.new(1, -24, 0, 24)
indexMilestoneBar.BackgroundColor3 = Color3.fromRGB(24, 31, 42)
indexMilestoneBar.Font = Enum.Font.GothamBold
indexMilestoneBar.TextSize = 11
indexMilestoneBar.TextColor3 = Color3.fromRGB(240, 220, 145)
indexMilestoneBar.Text = "Mốc thưởng: 10 (+100)  •  25 (+250)  •  40 (+500 & [HUYỀN THOẠI])"
indexMilestoneBar.ZIndex = 11
indexMilestoneBar.Parent = indexModal
roundCorner(indexMilestoneBar, 7)

local careerStatsBar = Instance.new("TextLabel")
careerStatsBar.Name = "CareerStatsBar"
careerStatsBar.Position = UDim2.fromOffset(12, 66)
careerStatsBar.Size = UDim2.new(1, -24, 0, 26)
careerStatsBar.BackgroundColor3 = Color3.fromRGB(20, 34, 44)
careerStatsBar.Font = Enum.Font.GothamBold
careerStatsBar.TextSize = 10
careerStatsBar.TextWrapped = true
careerStatsBar.TextColor3 = Color3.fromRGB(155, 232, 255)
careerStatsBar.Text = string.format(L("StatsLineFmt"), 0, 0, 0, 0, 0, 0, 0, 0)
careerStatsBar.ZIndex = 11
careerStatsBar.Parent = indexModal
roundCorner(careerStatsBar, 7)

local indexScroll = Instance.new("ScrollingFrame")
indexScroll.Position = UDim2.fromOffset(12, 98)
indexScroll.Size = UDim2.new(1, -24, 1, -108)
indexScroll.BackgroundTransparency = 1
indexScroll.BorderSizePixel = 0
indexScroll.ScrollBarThickness = 5
indexScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
indexScroll.CanvasSize = UDim2.fromOffset(0, 0)
indexScroll.ZIndex = 11
indexScroll.Parent = indexModal

local indexListLayout = Instance.new("UIListLayout")
indexListLayout.Padding = UDim.new(0, 5)
indexListLayout.SortOrder = Enum.SortOrder.LayoutOrder
indexListLayout.Parent = indexScroll

local indexRowByAnomalyId: { [string]: { Label: TextLabel, OrderNum: number } } = {}
local indexZoneHeaders: { { ZoneId: string, Fallback: string, Label: TextLabel } } = {}
local zoneOrder = { "QuayThuNgan", "KeHangA", "KeHangB", "KhoLanh", "HanhLangWC" }
local idxLayoutOrder = 0
local globalAnomNum = 0
for _, zId in ipairs(zoneOrder) do
	local zSpec = GameConfig.ZONES[zId]
	if zSpec then
		idxLayoutOrder += 1
		local zHdr = Instance.new("TextLabel")
		zHdr.LayoutOrder = idxLayoutOrder
		zHdr.Size = UDim2.new(1, -8, 0, 24)
		zHdr.BackgroundColor3 = Color3.fromRGB(26, 36, 48)
		zHdr.Font = Enum.Font.GothamBold
		zHdr.TextSize = 12
		zHdr.TextXAlignment = Enum.TextXAlignment.Left
		zHdr.TextColor3 = Color3.fromRGB(130, 225, 255)
		zHdr.Text = L("IdxZonePrefix") .. LocaleConfig.ZoneName(currentLang, zId, zSpec.DisplayName)
		zHdr.ZIndex = 11
		zHdr.Parent = indexScroll
		roundCorner(zHdr, 6)
		table.insert(indexZoneHeaders, { ZoneId = zId, Fallback = zSpec.DisplayName, Label = zHdr })

		for _, aSpec in ipairs(GameConfig.ANOMALIES) do
			if aSpec.ZoneId == zId then
				idxLayoutOrder += 1
				globalAnomNum += 1
				local rowLbl = Instance.new("TextLabel")
				rowLbl.LayoutOrder = idxLayoutOrder
				rowLbl.Size = UDim2.new(1, -8, 0, 24)
				rowLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
				rowLbl.Font = Enum.Font.Gotham
				rowLbl.TextSize = 11
				rowLbl.TextXAlignment = Enum.TextXAlignment.Left
				rowLbl.TextTruncate = Enum.TextTruncate.AtEnd
				rowLbl.TextColor3 = Color3.fromRGB(128, 140, 158)
				rowLbl.Text = string.format("  #%02d  ???  (Chưa phát hiện)", globalAnomNum)
				rowLbl.ZIndex = 11
				rowLbl.Parent = indexScroll
				roundCorner(rowLbl, 6)

				indexRowByAnomalyId[aSpec.Id] = {
					Label = rowLbl,
					OrderNum = globalAnomNum,
				}
			end
		end
	end
end

-- Modal 2: Điểm Danh 7 Ngày & 3 Nhiệm Vụ Ngày
local dailyModal, dailyHeader = createCenterModal(
	"DailyRetentionModal",
	"ĐIỂM DANH 7 NGÀY & NHIỆM VỤ NGÀY",
	470,
	322,
	Color3.fromRGB(255, 205, 85)
)

local loginSectionTitle = Instance.new("TextLabel")
loginSectionTitle.Position = UDim2.fromOffset(14, 38)
loginSectionTitle.Size = UDim2.new(1, -28, 0, 20)
loginSectionTitle.BackgroundTransparency = 1
loginSectionTitle.Font = Enum.Font.GothamBold
loginSectionTitle.TextSize = 12
loginSectionTitle.TextXAlignment = Enum.TextXAlignment.Left
loginSectionTitle.TextColor3 = Color3.fromRGB(255, 225, 130)
loginSectionTitle.Text = "CHUỖI ĐIỂM DANH 7 NGÀY (Ngày 3 & Ngày 7 tặng lượt Hù Bạn [G]!)"
loginSectionTitle.ZIndex = 11
loginSectionTitle.Parent = dailyModal

local dayGridFrame = Instance.new("Frame")
dayGridFrame.Position = UDim2.fromOffset(12, 60)
dayGridFrame.Size = UDim2.new(1, -24, 0, 48)
dayGridFrame.BackgroundTransparency = 1
dayGridFrame.ZIndex = 11
dayGridFrame.Parent = dailyModal

local dayCardFrames: { Frame } = {}
local dayCardLabels: { TextLabel } = {}
for dayIdx, rewardSpec in ipairs(GameConfig.DAILY_LOGIN_REWARDS) do
	local cell = Instance.new("Frame")
	cell.Position = UDim2.new((dayIdx - 1) / 7, 2, 0, 0)
	cell.Size = UDim2.new(1 / 7, -4, 1, 0)
	cell.BackgroundColor3 = Color3.fromRGB(26, 31, 42)
	cell.ZIndex = 11
	cell.Parent = dayGridFrame
	roundCorner(cell, 7)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextWrapped = true
	lbl.TextColor3 = Color3.fromRGB(210, 225, 240)
	lbl.Text = string.format("N%d\n%s", rewardSpec.Day, rewardSpec.Label)
	lbl.ZIndex = 12
	lbl.Parent = cell

	dayCardFrames[dayIdx] = cell
	dayCardLabels[dayIdx] = lbl
end

local btnClaimDailyLogin = Instance.new("TextButton")
btnClaimDailyLogin.Position = UDim2.fromOffset(14, 114)
btnClaimDailyLogin.Size = UDim2.new(1, -28, 0, 32)
btnClaimDailyLogin.BackgroundColor3 = Color3.fromRGB(40, 165, 95)
btnClaimDailyLogin.Font = Enum.Font.GothamBold
btnClaimDailyLogin.TextSize = 12
btnClaimDailyLogin.TextColor3 = Color3.fromRGB(255, 255, 255)
btnClaimDailyLogin.Text = string.format(L("DailyClaimFmt"), 1)
btnClaimDailyLogin.ZIndex = 11
btnClaimDailyLogin.Parent = dailyModal
roundCorner(btnClaimDailyLogin, 8)
btnClaimDailyLogin.Activated:Connect(function()
	RemotesInit.GetEvent("ClaimDailyLoginRequest"):FireServer()
end)

local questSectionTitle = Instance.new("TextLabel")
questSectionTitle.Position = UDim2.fromOffset(14, 154)
questSectionTitle.Size = UDim2.new(1, -28, 0, 20)
questSectionTitle.BackgroundTransparency = 1
questSectionTitle.Font = Enum.Font.GothamBold
questSectionTitle.TextSize = 12
questSectionTitle.TextXAlignment = Enum.TextXAlignment.Left
questSectionTitle.TextColor3 = Color3.fromRGB(130, 235, 195)
questSectionTitle.Text = "NHIỆM VỤ NGÀY (Làm mới mỗi ngày UTC)"
questSectionTitle.ZIndex = 11
questSectionTitle.Parent = dailyModal

type QuestRowUI = {
	InfoLabel: TextLabel,
	ClaimBtn: TextButton,
}
local questRowsUI: { [string]: QuestRowUI } = {}
for qIdx, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(14, 178 + (qIdx - 1) * 44)
	row.Size = UDim2.new(1, -28, 0, 38)
	row.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
	row.ZIndex = 11
	row.Parent = dailyModal
	roundCorner(row, 8)

	local infoLbl = Instance.new("TextLabel")
	infoLbl.Position = UDim2.fromOffset(10, 2)
	infoLbl.Size = UDim2.new(1, -124, 1, -4)
	infoLbl.BackgroundTransparency = 1
	infoLbl.Font = Enum.Font.GothamBold
	infoLbl.TextSize = 11
	infoLbl.TextWrapped = true
	infoLbl.TextXAlignment = Enum.TextXAlignment.Left
	infoLbl.TextColor3 = Color3.fromRGB(225, 238, 250)
	infoLbl.Text = string.format("%s (0/%d)\nThưởng: %s", qSpec.Title, qSpec.Target, qSpec.RewardText)
	infoLbl.ZIndex = 12
	infoLbl.Parent = row

	local qBtn = Instance.new("TextButton")
	qBtn.AnchorPoint = Vector2.new(1, 0.5)
	qBtn.Position = UDim2.new(1, -8, 0.5, 0)
	qBtn.Size = UDim2.fromOffset(104, 28)
	qBtn.BackgroundColor3 = Color3.fromRGB(56, 64, 78)
	qBtn.Font = Enum.Font.GothamBold
	qBtn.TextSize = 11
	qBtn.TextColor3 = Color3.fromRGB(220, 230, 240)
	qBtn.Text = L("DailyQuestNotReady")
	qBtn.ZIndex = 12
	qBtn.Parent = row
	roundCorner(qBtn, 7)

	local qIdCapture = qSpec.Id
	qBtn.Activated:Connect(function()
		RemotesInit.GetEvent("ClaimDailyQuestRequest"):FireServer(qIdCapture)
	end)

	questRowsUI[qSpec.Id] = {
		InfoLabel = infoLbl,
		ClaimBtn = qBtn,
	}
end

-- Modal 3: Bỏ Phiếu Chế Độ Khó (Ca Thường vs Ca Tăng Ca Nightmare)
local difficultyModal, voteHeader = createCenterModal(
	"DifficultyVoteModal",
	"BỎ PHIẾU ĐỘ KHÓ CA TIẾP THEO",
	430,
	214,
	Color3.fromRGB(255, 130, 115)
)

local voteStatusLabel = Instance.new("TextLabel")
voteStatusLabel.Position = UDim2.fromOffset(14, 42)
voteStatusLabel.Size = UDim2.new(1, -28, 0, 32)
voteStatusLabel.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
voteStatusLabel.Font = Enum.Font.GothamBold
voteStatusLabel.TextSize = 12
voteStatusLabel.TextWrapped = true
voteStatusLabel.TextColor3 = Color3.fromRGB(230, 240, 250)
voteStatusLabel.Text = "Phiếu hiện tại: Ca Thường (0)  |  Ca Tăng Ca (0)"
voteStatusLabel.ZIndex = 11
voteStatusLabel.Parent = difficultyModal
roundCorner(voteStatusLabel, 8)

local btnVoteNormal = Instance.new("TextButton")
btnVoteNormal.Position = UDim2.fromOffset(14, 84)
btnVoteNormal.Size = UDim2.new(1, -28, 0, 50)
btnVoteNormal.BackgroundColor3 = Color3.fromRGB(36, 108, 135)
btnVoteNormal.Font = Enum.Font.GothamBold
btnVoteNormal.TextSize = 12
btnVoteNormal.TextWrapped = true
btnVoteNormal.TextColor3 = Color3.fromRGB(255, 255, 255)
btnVoteNormal.Text = "CA THƯỜNG (x1.0 Lương Đêm)\nNhịp Dị thường tiêu chuẩn, phù hợp tân thủ & tổ đội"
btnVoteNormal.ZIndex = 11
btnVoteNormal.Parent = difficultyModal
roundCorner(btnVoteNormal, 9)
btnVoteNormal.Activated:Connect(function()
	RemotesInit.GetEvent("VoteDifficultyRequest"):FireServer("Normal")
end)

local btnVoteNightmare = Instance.new("TextButton")
btnVoteNightmare.Position = UDim2.fromOffset(14, 144)
btnVoteNightmare.Size = UDim2.new(1, -28, 0, 54)
btnVoteNightmare.BackgroundColor3 = Color3.fromRGB(165, 38, 48)
btnVoteNightmare.Font = Enum.Font.GothamBold
btnVoteNightmare.TextSize = 12
btnVoteNightmare.TextWrapped = true
btnVoteNightmare.TextColor3 = Color3.fromRGB(255, 240, 235)
btnVoteNightmare.Text = "CA TĂNG CA • NIGHTMARE (x1.5 LƯƠNG ĐÊM!)\nDị thường nhanh hơn, Thực Thể tốc độ 20 & 100% sự kiện 03:00 AM"
btnVoteNightmare.ZIndex = 11
btnVoteNightmare.Parent = difficultyModal
roundCorner(btnVoteNightmare, 9)
btnVoteNightmare.Activated:Connect(function()
	RemotesInit.GetEvent("VoteDifficultyRequest"):FireServer("Nightmare")
end)

-- Modal 4: Bảng Cài Đặt Người Chơi (Âm lượng SFX, Rung Cam, Low-Spec Mobile, Ngôn ngữ VI/EN)
local settingsModal, settingsHeader = createCenterModal(
	"PlayerSettingsModal",
	L("SettingsHeader"),
	430,
	294,
	Color3.fromRGB(125, 215, 255)
)

local sfxRow = Instance.new("Frame")
sfxRow.Position = UDim2.fromOffset(14, 46)
sfxRow.Size = UDim2.new(1, -28, 0, 38)
sfxRow.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
sfxRow.ZIndex = 11
sfxRow.Parent = settingsModal
roundCorner(sfxRow, 8)

local sfxLabel = Instance.new("TextLabel")
sfxLabel.Position = UDim2.fromOffset(12, 0)
sfxLabel.Size = UDim2.new(1, -132, 1, 0)
sfxLabel.BackgroundTransparency = 1
sfxLabel.Font = Enum.Font.GothamBold
sfxLabel.TextSize = 12
sfxLabel.TextXAlignment = Enum.TextXAlignment.Left
sfxLabel.TextColor3 = Color3.fromRGB(230, 242, 255)
sfxLabel.Text = string.format(L("SettingSfxFmt"), 100)
sfxLabel.ZIndex = 12
sfxLabel.Parent = sfxRow

local btnSfxDown = Instance.new("TextButton")
btnSfxDown.AnchorPoint = Vector2.new(1, 0.5)
btnSfxDown.Position = UDim2.new(1, -64, 0.5, 0)
btnSfxDown.Size = UDim2.fromOffset(50, 28)
btnSfxDown.BackgroundColor3 = Color3.fromRGB(72, 82, 98)
btnSfxDown.Font = Enum.Font.GothamBold
btnSfxDown.TextSize = 12
btnSfxDown.TextColor3 = Color3.fromRGB(255, 255, 255)
btnSfxDown.Text = "-25%"
btnSfxDown.ZIndex = 12
btnSfxDown.Parent = sfxRow
roundCorner(btnSfxDown, 7)

local btnSfxUp = Instance.new("TextButton")
btnSfxUp.AnchorPoint = Vector2.new(1, 0.5)
btnSfxUp.Position = UDim2.new(1, -8, 0.5, 0)
btnSfxUp.Size = UDim2.fromOffset(50, 28)
btnSfxUp.BackgroundColor3 = Color3.fromRGB(40, 145, 98)
btnSfxUp.Font = Enum.Font.GothamBold
btnSfxUp.TextSize = 12
btnSfxUp.TextColor3 = Color3.fromRGB(255, 255, 255)
btnSfxUp.Text = "+25%"
btnSfxUp.ZIndex = 12
btnSfxUp.Parent = sfxRow
roundCorner(btnSfxUp, 7)

local function makeSettingsToggleBtn(yPos: number, text: string, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(14, yPos)
	b.Size = UDim2.new(1, -28, 0, 38)
	b.BackgroundColor3 = bg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = text
	b.ZIndex = 11
	b.Parent = settingsModal
	roundCorner(b, 8)
	return b
end

local bgmRow = Instance.new("Frame")
bgmRow.Position = UDim2.fromOffset(14, 92)
bgmRow.Size = UDim2.new(1, -28, 0, 38)
bgmRow.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
bgmRow.ZIndex = 11
bgmRow.Parent = settingsModal
roundCorner(bgmRow, 8)

local bgmLabel = Instance.new("TextLabel")
bgmLabel.Position = UDim2.fromOffset(12, 0)
bgmLabel.Size = UDim2.new(1, -132, 1, 0)
bgmLabel.BackgroundTransparency = 1
bgmLabel.Font = Enum.Font.GothamBold
bgmLabel.TextSize = 12
bgmLabel.TextXAlignment = Enum.TextXAlignment.Left
bgmLabel.TextColor3 = Color3.fromRGB(230, 242, 255)
bgmLabel.Text = string.format(L("SettingBgmFmt"), 70)
bgmLabel.ZIndex = 12
bgmLabel.Parent = bgmRow

local btnBgmDown = Instance.new("TextButton")
btnBgmDown.AnchorPoint = Vector2.new(1, 0.5)
btnBgmDown.Position = UDim2.new(1, -64, 0.5, 0)
btnBgmDown.Size = UDim2.fromOffset(50, 28)
btnBgmDown.BackgroundColor3 = Color3.fromRGB(72, 82, 98)
btnBgmDown.Font = Enum.Font.GothamBold
btnBgmDown.TextSize = 12
btnBgmDown.TextColor3 = Color3.fromRGB(255, 255, 255)
btnBgmDown.Text = "-25%"
btnBgmDown.ZIndex = 12
btnBgmDown.Parent = bgmRow
roundCorner(btnBgmDown, 7)

local btnBgmUp = Instance.new("TextButton")
btnBgmUp.AnchorPoint = Vector2.new(1, 0.5)
btnBgmUp.Position = UDim2.new(1, -8, 0.5, 0)
btnBgmUp.Size = UDim2.fromOffset(50, 28)
btnBgmUp.BackgroundColor3 = Color3.fromRGB(40, 145, 98)
btnBgmUp.Font = Enum.Font.GothamBold
btnBgmUp.TextSize = 12
btnBgmUp.TextColor3 = Color3.fromRGB(255, 255, 255)
btnBgmUp.Text = "+25%"
btnBgmUp.ZIndex = 12
btnBgmUp.Parent = bgmRow
roundCorner(btnBgmUp, 7)

local btnCameraShake = makeSettingsToggleBtn(140, L("BtnShakeOn"), Color3.fromRGB(48, 66, 86))

local graphicsRow = Instance.new("Frame")
graphicsRow.Name = "GraphicsQualityRow"
graphicsRow.Position = UDim2.fromOffset(14, 188)
graphicsRow.Size = UDim2.new(1, -28, 0, 38)
graphicsRow.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
graphicsRow.ZIndex = 11
graphicsRow.Parent = settingsModal
roundCorner(graphicsRow, 8)

local graphicsLabel = Instance.new("TextLabel")
graphicsLabel.Position = UDim2.fromOffset(12, 0)
graphicsLabel.Size = UDim2.new(1, -284, 1, 0)
graphicsLabel.BackgroundTransparency = 1
graphicsLabel.Font = Enum.Font.GothamBold
graphicsLabel.TextSize = 12
graphicsLabel.TextXAlignment = Enum.TextXAlignment.Left
graphicsLabel.TextTruncate = Enum.TextTruncate.AtEnd
graphicsLabel.TextColor3 = Color3.fromRGB(230, 242, 255)
graphicsLabel.Text = L("SettingGraphicsLabel")
graphicsLabel.ZIndex = 12
graphicsLabel.Parent = graphicsRow

local function makeGraphicsLevelBtn(name: string, rightOffset: number, width: number, text: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, rightOffset, 0.5, 0)
	b.Size = UDim2.fromOffset(width, 28)
	b.BackgroundColor3 = Color3.fromRGB(52, 58, 72)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextColor3 = Color3.fromRGB(185, 198, 215)
	b.Text = text
	b.ZIndex = 12
	b.Parent = graphicsRow
	roundCorner(b, 7)
	return b
end

local btnGfxLow = makeGraphicsLevelBtn("GraphicsLowBtn", -190, 76, L("GraphicsLow"))
local btnGfxMed = makeGraphicsLevelBtn("GraphicsMedBtn", -90, 94, L("GraphicsMedium"))
local btnGfxHigh = makeGraphicsLevelBtn("GraphicsHighBtn", -8, 76, L("GraphicsHigh"))

local btnLanguage = makeSettingsToggleBtn(236, L("LangBtn"), Color3.fromRGB(42, 82, 118))

local sfxVolumeVal = 1.0
local bgmVolumeVal = 0.7
local graphicsQualityVal = 2
local lowSpecVal = false
local lastSettingsPushClock = 0
local pendingSettingsPushSeq = 0

local function sendSettingsPayloadNow()
	lastSettingsPushClock = os.clock()
	RemotesInit.GetEvent("UpdateSettingsRequest"):FireServer({
		SfxVolume = sfxVolumeVal,
		CameraShake = localPlayer:GetAttribute("CameraShakeEnabled") ~= false,
		LowSpecMode = lowSpecVal,
		GraphicsQuality = graphicsQualityVal,
		Language = currentLang,
	})
end

local function pushSettingsToServer()
	pendingSettingsPushSeq += 1
	local seq = pendingSettingsPushSeq
	local elapsed = os.clock() - lastSettingsPushClock
	if elapsed >= 0.5 then
		sendSettingsPayloadNow()
	else
		task.delay(0.52 - elapsed, function()
			if pendingSettingsPushSeq == seq then
				sendSettingsPayloadNow()
			end
		end)
	end
end

local function styleGraphicsBtn(btn: TextButton, selected: boolean, activeColor: Color3)
	btn.BackgroundColor3 = if selected then activeColor else Color3.fromRGB(52, 58, 72)
	btn.TextColor3 = if selected then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(185, 198, 215)
end

local function refreshSettingsButtons()
	local pct = math.floor(sfxVolumeVal * 100 + 0.5)
	sfxLabel.Text = string.format(L("SettingSfxFmt"), pct)
	local bgmPct = math.floor(bgmVolumeVal * 100 + 0.5)
	bgmLabel.Text = string.format(L("SettingBgmFmt"), bgmPct)
	local shakeOn = localPlayer:GetAttribute("CameraShakeEnabled") ~= false
	btnCameraShake.Text = if shakeOn then L("BtnShakeOn") else L("BtnShakeOff")
	btnCameraShake.BackgroundColor3 = if shakeOn then Color3.fromRGB(48, 78, 96) else Color3.fromRGB(46, 50, 62)
	graphicsLabel.Text = L("SettingGraphicsLabel")
	btnGfxLow.Text = L("GraphicsLow")
	btnGfxMed.Text = L("GraphicsMedium")
	btnGfxHigh.Text = L("GraphicsHigh")
	styleGraphicsBtn(btnGfxLow, graphicsQualityVal == 1, Color3.fromRGB(40, 145, 98))
	styleGraphicsBtn(btnGfxMed, graphicsQualityVal == 2, Color3.fromRGB(45, 130, 185))
	styleGraphicsBtn(btnGfxHigh, graphicsQualityVal == 3, Color3.fromRGB(185, 120, 38))
	btnLanguage.Text = L("LangBtn")
end

btnSfxDown.Activated:Connect(function()
	sfxVolumeVal = math.max(0, math.floor(sfxVolumeVal * 4 - 0.5) / 4)
	localPlayer:SetAttribute("SfxVolumeScale", sfxVolumeVal)
	refreshSettingsButtons()
	pushSettingsToServer()
end)

btnSfxUp.Activated:Connect(function()
	sfxVolumeVal = math.min(1, math.floor(sfxVolumeVal * 4 + 1.5) / 4)
	localPlayer:SetAttribute("SfxVolumeScale", sfxVolumeVal)
	refreshSettingsButtons()
	pushSettingsToServer()
end)

btnBgmDown.Activated:Connect(function()
	bgmVolumeVal = math.max(0, math.floor(bgmVolumeVal * 4 - 0.5) / 4)
	localPlayer:SetAttribute("BgmVolumeScale", bgmVolumeVal)
	refreshSettingsButtons()
end)

btnBgmUp.Activated:Connect(function()
	bgmVolumeVal = math.min(1, math.floor(bgmVolumeVal * 4 + 1.5) / 4)
	localPlayer:SetAttribute("BgmVolumeScale", bgmVolumeVal)
	refreshSettingsButtons()
end)

local function setGraphicsQuality(level: number)
	if level ~= 1 and level ~= 2 and level ~= 3 then
		return
	end
	if graphicsQualityVal == level then
		return
	end
	graphicsQualityVal = level
	lowSpecVal = level == 1
	localPlayer:SetAttribute("GraphicsQuality", graphicsQualityVal)
	localPlayer:SetAttribute("LowSpecMode", lowSpecVal)
	refreshSettingsButtons()
	pushSettingsToServer()
end

btnGfxLow.Activated:Connect(function()
	setGraphicsQuality(1)
end)

btnGfxMed.Activated:Connect(function()
	setGraphicsQuality(2)
end)

btnGfxHigh.Activated:Connect(function()
	setGraphicsQuality(3)
end)

-- Modal 5 (CHỈ HIỆN TRONG ROBLOX STUDIO): Công cụ QA Test Nhanh 40 Dị Thường / Blackout / 03:00 AM / 06:00 AM
if RunService:IsStudio() and btnStudioQA then
	local qaModal = select(1, createCenterModal(
		"StudioQAModal",
		"[STUDIO QA] TEST NHANH 40 DỊ THƯỜNG & SỰ KIỆN",
		450,
		278,
		Color3.fromRGB(215, 135, 255)
	))

	local qaIdx = 1
	local qaPickLbl = Instance.new("TextLabel")
	qaPickLbl.Position = UDim2.fromOffset(14, 44)
	qaPickLbl.Size = UDim2.new(1, -28, 0, 34)
	qaPickLbl.BackgroundColor3 = Color3.fromRGB(24, 30, 42)
	qaPickLbl.Font = Enum.Font.GothamBold
	qaPickLbl.TextSize = 11
	qaPickLbl.TextWrapped = true
	qaPickLbl.TextColor3 = Color3.fromRGB(165, 245, 210)
	qaPickLbl.ZIndex = 11
	qaPickLbl.Parent = qaModal
	roundCorner(qaPickLbl, 7)

	local function refreshQaLabel()
		local sp = GameConfig.ANOMALIES[qaIdx]
		if sp then
			qaPickLbl.Text = string.format("#%02d/%d [%s] %s", qaIdx, #GameConfig.ANOMALIES, sp.ZoneId, sp.Title)
		end
	end
	refreshQaLabel()

	local function makeQaBtn(xPos: number, yPos: number, wFrac: number, text: string, bg: Color3, cb: () -> ())
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(xPos, 6, 0, yPos)
		b.Size = UDim2.new(wFrac, -12, 0, 34)
		b.BackgroundColor3 = bg
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextWrapped = true
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Text = text
		b.ZIndex = 11
		b.Parent = qaModal
		roundCorner(b, 7)
		b.Activated:Connect(function()
			cb()
		end)
	end

	makeQaBtn(0.0, 86, 0.25, "◀ TRƯỚC", Color3.fromRGB(58, 72, 92), function()
		qaIdx = ((qaIdx - 2) % #GameConfig.ANOMALIES) + 1
		refreshQaLabel()
	end)
	makeQaBtn(0.25, 86, 0.50, "SPAWN & TỚI DỊ THƯỜNG NÀY", Color3.fromRGB(36, 145, 112), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("SpawnByIndex", qaIdx)
	end)
	makeQaBtn(0.75, 86, 0.25, "SAU ▶", Color3.fromRGB(58, 72, 92), function()
		qaIdx = (qaIdx % #GameConfig.ANOMALIES) + 1
		refreshQaLabel()
	end)

	makeQaBtn(0.0, 128, 0.5, "GỌI DỊ THƯỜNG NGẪU NHIÊN", Color3.fromRGB(135, 82, 32), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("SpawnRandom")
	end)
	makeQaBtn(0.5, 128, 0.5, "XÓA SẠCH DỊ THƯỜNG", Color3.fromRGB(46, 118, 86), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("ClearAll")
	end)

	makeQaBtn(0.0, 170, 0.5, "BẬT SẬP CẦU DAO + QUÁI", Color3.fromRGB(178, 38, 46), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("TriggerBlackout")
	end)
	makeQaBtn(0.5, 170, 0.5, "ĐÓNG CẦU DAO TỨC THÌ", Color3.fromRGB(40, 138, 92), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("RestorePower")
	end)

	makeQaBtn(0.0, 212, 0.34, "TEST 03:00 AM", Color3.fromRGB(125, 55, 165), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("Trigger3AM")
	end)
	makeQaBtn(0.34, 212, 0.33, "+500 LƯƠNG", Color3.fromRGB(165, 125, 32), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("AddPay500")
	end)
	makeQaBtn(0.67, 212, 0.33, "TUA 05:57 AM", Color3.fromRGB(38, 115, 165), function()
		RemotesInit.GetEvent("StudioQACommandRequest"):FireServer("FastForward06AM")
	end)

	btnStudioQA.Activated:Connect(function()
		local willShow = not qaModal.Visible
		closeAllModals(qaModal)
		qaModal.Visible = willShow
	end)
end

-- Modal 6: Thẻ Hướng Dẫn Nhanh [?] (Song ngữ VI / EN cho người mới)
local helpModal, helpHeader = createCenterModal(
	"QuickHelpModal",
	L("HelpHeader"),
	465,
	276,
	Color3.fromRGB(115, 235, 210)
)

local helpCardColors = {
	Color3.fromRGB(24, 44, 38),
	Color3.fromRGB(46, 34, 24),
	Color3.fromRGB(48, 24, 28),
	Color3.fromRGB(26, 36, 52),
}
local helpCardKeys = { "HelpStep1", "HelpStep2", "HelpStep3", "HelpStep4" }
local helpStepLabels: { TextLabel } = {}
for stepIdx = 1, 4 do
	local card = Instance.new("Frame")
	card.Position = UDim2.fromOffset(14, 44 + (stepIdx - 1) * 55)
	card.Size = UDim2.new(1, -28, 0, 49)
	card.BackgroundColor3 = helpCardColors[stepIdx]
	card.ZIndex = 11
	card.Parent = helpModal
	roundCorner(card, 8)

	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(10, 4)
	lbl.Size = UDim2.new(1, -20, 1, -8)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextWrapped = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(235, 245, 252)
	lbl.Text = L(helpCardKeys[stepIdx])
	lbl.ZIndex = 12
	lbl.Parent = card
	helpStepLabels[stepIdx] = lbl
end

btnQuickHelp.Activated:Connect(function()
	local willShow = not helpModal.Visible
	closeAllModals(helpModal)
	helpModal.Visible = willShow
end)

-- Gắn sự kiện cho các nút tiện ích bên phải & nút cứu viện khẩn cấp
btnIndex.Activated:Connect(function()
	local willShow = not indexModal.Visible
	closeAllModals(indexModal)
	indexModal.Visible = willShow
end)

btnDaily.Activated:Connect(function()
	local willShow = not dailyModal.Visible
	closeAllModals(dailyModal)
	dailyModal.Visible = willShow
end)

btnDifficulty.Activated:Connect(function()
	local willShow = not difficultyModal.Visible
	closeAllModals(difficultyModal)
	difficultyModal.Visible = willShow
end)

btnSettings.Activated:Connect(function()
	local willShow = not settingsModal.Visible
	closeAllModals(settingsModal)
	settingsModal.Visible = willShow
end)

btnCameraShake.Activated:Connect(function()
	local cur = localPlayer:GetAttribute("CameraShakeEnabled") ~= false
	local nextVal = not cur
	localPlayer:SetAttribute("CameraShakeEnabled", nextVal)
	refreshSettingsButtons()
	pushSettingsToServer()
end)

btnQuickPower.Activated:Connect(function()
	RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Product", "InstantPowerOn")
end)

btnQuickRevive.Activated:Connect(function()
	RemotesInit.GetEvent("ShopPurchaseRequest"):FireServer("Product", "EmergencyRevive")
end)

-- 5d. Hệ Thống Xem Camera CCTV 5 Khu Vực Trực Tiếp (Kích hoạt từ Màn Hình Quầy Thu Ngân [E])
local cctvBar = Instance.new("Frame")
cctvBar.Name = "CctvControlBar"
cctvBar.AnchorPoint = Vector2.new(0.5, 1)
cctvBar.Position = UDim2.new(0.5, 0, 1, -66)
cctvBar.Size = UDim2.fromOffset(480, 44)
cctvBar.BackgroundColor3 = Color3.fromRGB(12, 22, 20)
cctvBar.BackgroundTransparency = 0.08
cctvBar.Visible = false
cctvBar.ZIndex = 9
cctvBar.Parent = gui
roundCorner(cctvBar, 10)

local cctvStroke = Instance.new("UIStroke")
cctvStroke.Color = Color3.fromRGB(80, 235, 165)
cctvStroke.Thickness = 1.8
cctvStroke.Parent = cctvBar

local btnCctvPrev = Instance.new("TextButton")
btnCctvPrev.Position = UDim2.fromOffset(8, 6)
btnCctvPrev.Size = UDim2.fromOffset(78, 32)
btnCctvPrev.BackgroundColor3 = Color3.fromRGB(28, 72, 62)
btnCctvPrev.Font = Enum.Font.GothamBold
btnCctvPrev.TextSize = 11
btnCctvPrev.TextColor3 = Color3.fromRGB(220, 255, 235)
btnCctvPrev.Text = "◀ TRƯỚC [Q]"
btnCctvPrev.ZIndex = 10
btnCctvPrev.Parent = cctvBar
roundCorner(btnCctvPrev, 7)

local cctvCamLabel = Instance.new("TextLabel")
cctvCamLabel.Position = UDim2.fromOffset(92, 4)
cctvCamLabel.Size = UDim2.new(1, -264, 1, -8)
cctvCamLabel.BackgroundTransparency = 1
cctvCamLabel.Font = Enum.Font.GothamBold
cctvCamLabel.TextSize = 12
cctvCamLabel.TextWrapped = true
cctvCamLabel.TextColor3 = Color3.fromRGB(125, 250, 185)
cctvCamLabel.Text = "REC ● CAM 01 • Quầy Thu Ngân"
cctvCamLabel.ZIndex = 10
cctvCamLabel.Parent = cctvBar

local btnCctvNext = Instance.new("TextButton")
btnCctvNext.AnchorPoint = Vector2.new(1, 0)
btnCctvNext.Position = UDim2.new(1, -92, 0, 6)
btnCctvNext.Size = UDim2.fromOffset(76, 32)
btnCctvNext.BackgroundColor3 = Color3.fromRGB(28, 72, 62)
btnCctvNext.Font = Enum.Font.GothamBold
btnCctvNext.TextSize = 11
btnCctvNext.TextColor3 = Color3.fromRGB(220, 255, 235)
btnCctvNext.Text = "SAU [E] ▶"
btnCctvNext.ZIndex = 10
btnCctvNext.Parent = cctvBar
roundCorner(btnCctvNext, 7)

local btnCctvExit = Instance.new("TextButton")
btnCctvExit.AnchorPoint = Vector2.new(1, 0)
btnCctvExit.Position = UDim2.new(1, -8, 0, 6)
btnCctvExit.Size = UDim2.fromOffset(78, 32)
btnCctvExit.BackgroundColor3 = Color3.fromRGB(178, 46, 52)
btnCctvExit.Font = Enum.Font.GothamBold
btnCctvExit.TextSize = 11
btnCctvExit.TextColor3 = Color3.fromRGB(255, 255, 255)
btnCctvExit.Text = "THOÁT [X]"
btnCctvExit.ZIndex = 10
btnCctvExit.Parent = cctvBar
roundCorner(btnCctvExit, 7)

local viewingCctv = false
local latestIsBlackout = false
local latestIsIntermission = true
local profileLoaded = false
local titleDismissed = false
local titleOpenedAt = os.clock()

local titleOverlay = Instance.new("Frame")
titleOverlay.Name = "TitleOverlay"
titleOverlay.Size = UDim2.fromScale(1, 1)
titleOverlay.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
titleOverlay.BackgroundTransparency = 0.28
titleOverlay.BorderSizePixel = 0
titleOverlay.Active = true
titleOverlay.ZIndex = 60
titleOverlay.Parent = gui

local titleCard = Instance.new("Frame")
titleCard.Name = "TitleCard"
titleCard.AnchorPoint = Vector2.new(0.5, 0.5)
titleCard.Position = UDim2.fromScale(0.5, 0.5)
titleCard.Size = UDim2.fromOffset(430, 264)
titleCard.BackgroundColor3 = Color3.fromRGB(16, 19, 24)
titleCard.BackgroundTransparency = 0.06
titleCard.ZIndex = 61
titleCard.Parent = titleOverlay
roundCorner(titleCard, 16)
local tcStroke = Instance.new("UIStroke")
tcStroke.Color = Color3.fromRGB(65, 165, 115)
tcStroke.Thickness = 2
tcStroke.Parent = titleCard

local tcTitle = Instance.new("TextLabel")
tcTitle.Position = UDim2.fromOffset(14, 18)
tcTitle.Size = UDim2.new(1, -28, 0, 44)
tcTitle.BackgroundTransparency = 1
tcTitle.Font = Enum.Font.GothamBlack
tcTitle.TextScaled = true
tcTitle.TextColor3 = Color3.fromRGB(130, 245, 175)
tcTitle.Text = L("TitleName")
tcTitle.ZIndex = 62
tcTitle.Parent = titleCard
local tcTitleCap = Instance.new("UITextSizeConstraint")
tcTitleCap.MinTextSize = 15
tcTitleCap.MaxTextSize = 25
tcTitleCap.Parent = tcTitle

local tcSub = Instance.new("TextLabel")
tcSub.Position = UDim2.fromOffset(16, 66)
tcSub.Size = UDim2.new(1, -32, 0, 42)
tcSub.BackgroundTransparency = 1
tcSub.Font = Enum.Font.GothamMedium
tcSub.TextScaled = true
tcSub.TextWrapped = true
tcSub.TextColor3 = Color3.fromRGB(226, 232, 240)
tcSub.Text = L("TitleSub")
tcSub.ZIndex = 62
tcSub.Parent = titleCard
local tcSubCap = Instance.new("UITextSizeConstraint")
tcSubCap.MinTextSize = 11
tcSubCap.MaxTextSize = 14
tcSubCap.Parent = tcSub

local tcStatus = Instance.new("TextLabel")
tcStatus.Position = UDim2.fromOffset(16, 114)
tcStatus.Size = UDim2.new(1, -32, 0, 24)
tcStatus.BackgroundTransparency = 1
tcStatus.Font = Enum.Font.GothamBold
tcStatus.TextScaled = true
tcStatus.TextColor3 = Color3.fromRGB(56, 189, 248)
tcStatus.Text = L("TitleLoading")
tcStatus.ZIndex = 62
tcStatus.Parent = titleCard
local tcStatusCap = Instance.new("UITextSizeConstraint")
tcStatusCap.MinTextSize = 10
tcStatusCap.MaxTextSize = 14
tcStatusCap.Parent = tcStatus

local btnPlayTitle = Instance.new("TextButton")
btnPlayTitle.Name = "BtnPlayTitle"
btnPlayTitle.Position = UDim2.new(0.16, 0, 0, 148)
btnPlayTitle.Size = UDim2.new(0.68, 0, 0, 48)
btnPlayTitle.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
btnPlayTitle.Font = Enum.Font.GothamBlack
btnPlayTitle.TextSize = 15
btnPlayTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
btnPlayTitle.Text = L("BtnPlayTitle")
btnPlayTitle.ZIndex = 62
btnPlayTitle.Parent = titleCard
roundCorner(btnPlayTitle, 10)

local btnTitleLang = Instance.new("TextButton")
btnTitleLang.Name = "TitleLangBtn"
btnTitleLang.Position = UDim2.new(0.26, 0, 0, 204)
btnTitleLang.Size = UDim2.new(0.48, 0, 0, 44)
btnTitleLang.BackgroundColor3 = Color3.fromRGB(42, 82, 118)
btnTitleLang.Font = Enum.Font.GothamBold
btnTitleLang.TextSize = 12
btnTitleLang.TextColor3 = Color3.fromRGB(255, 255, 255)
btnTitleLang.Text = L("TitleLangBtn")
btnTitleLang.ZIndex = 62
btnTitleLang.Parent = titleCard
roundCorner(btnTitleLang, 8)

local function refreshTitleTexts()
	local ready = profileLoaded or (os.clock() - titleOpenedAt >= 5.0)
	tcTitle.Text = L("TitleName")
	tcSub.Text = L("TitleSub")
	tcStatus.Text = if ready then L("TitleReady") else L("TitleLoading")
	tcStatus.TextColor3 = if ready then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(56, 189, 248)
	btnPlayTitle.Text = L("BtnPlayTitle")
	btnPlayTitle.BackgroundColor3 = if ready then Color3.fromRGB(22, 163, 74) else Color3.fromRGB(71, 85, 105)
	btnTitleLang.Text = L("TitleLangBtn")
end
refreshTitleTexts()

local camForTitle = Workspace.CurrentCamera
if camForTitle then
	local initL = HudLayout.compute(camForTitle.ViewportSize.X, camForTitle.ViewportSize.Y, UserInputService.TouchEnabled, 0)
	titleCard.Size = UDim2.fromOffset(initL.titleCard.w, initL.titleCard.h)
end

topPanel.Visible = false
btnPlayTitle.Activated:Connect(function()
	if not profileLoaded and (os.clock() - titleOpenedAt) < 5.0 then
		return
	end
	titleDismissed = true
	titleOverlay.Visible = false
	topPanel.Visible = true
end)
task.delay(5.2, function()
	if not titleDismissed and titleOverlay.Parent then
		refreshTitleTexts()
	end
end)
gui.Destroying:Connect(function()
	WaypointController.cleanup()
end)
local currentCctvIndex = 1
local cctvAnchorPos: Vector3? = nil
local activeCctvPrompt: ProximityPrompt? = nil
localPlayer:SetAttribute("ViewingCCTV", false)

local function refreshCctvLabel()
	local spec = GameConfig.CCTV_CAMERAS[currentCctvIndex]
	if spec then
		local zLabel = LocaleConfig.ZoneName(currentLang, spec.ZoneId, spec.ZoneName)
		cctvCamLabel.Text = string.format("REC ● %s • %s", spec.Code, zLabel)
	end
end

local function exitCctvMode()
	if not viewingCctv then
		return
	end
	viewingCctv = false
	cctvAnchorPos = nil
	if activeCctvPrompt and activeCctvPrompt.Parent then
		activeCctvPrompt.Enabled = true
	end
	activeCctvPrompt = nil
	localPlayer:SetAttribute("ViewingCCTV", false)
	cctvBar.Visible = false
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
	end
end

local function cycleCctv(delta: number)
	local total = #GameConfig.CCTV_CAMERAS
	if total == 0 then
		return
	end
	currentCctvIndex = ((currentCctvIndex - 1 + delta) % total) + 1
	refreshCctvLabel()
end

local alertSeq = 0
local function showLocalAlert(text: string, color: Color3)
	alertSeq += 1
	local cur = alertSeq
	alertBanner.Visible = true
	alertBanner.Text = text
	alertBanner.TextColor3 = color
	task.delay(4.5, function()
		if alertSeq == cur then
			alertBanner.Visible = false
		end
	end)
end

local function enterCctvMode(anchorPos: Vector3?, prompt: ProximityPrompt?)
	if localPlayer:GetAttribute("IsKnockedOut") == true or localPlayer:GetAttribute("InSafeLocker") == true then
		return
	end
	if latestIsBlackout then
		showLocalAlert(L("CctvOfflineBlackout"), Color3.fromRGB(255, 115, 95))
		return
	end
	closeAllModals(nil)
	viewingCctv = true
	cctvAnchorPos = anchorPos
	activeCctvPrompt = prompt
	if prompt then
		prompt.Enabled = false
	end
	localPlayer:SetAttribute("ViewingCCTV", true)
	cctvBar.Visible = true
	refreshCctvLabel()
end

btnCctvPrev.Activated:Connect(function()
	cycleCctv(-1)
end)
btnCctvNext.Activated:Connect(function()
	cycleCctv(1)
end)
btnCctvExit.Activated:Connect(exitCctvMode)

local function localizeProximityPrompt(prompt: ProximityPrompt)
	local parent = prompt.Parent
	if not parent then
		return
	end
	if prompt.Name == "HidePrompt" then
		local numStr = string.match(parent.Name, "(%d+)$") or ""
		prompt.ActionText = L("PromptHideAction")
		prompt.ObjectText = string.format(L("PromptHideObjFmt"), numStr)
	elseif prompt.Name == "FuseResetPrompt" then
		prompt.ActionText = L("PromptFuseAction")
		prompt.ObjectText = L("PromptFuseObj")
	elseif prompt.Name == "CctvMonitorPrompt" then
		prompt.ActionText = L("PromptCctvAction")
		prompt.ObjectText = L("PromptCctvObj")
	elseif prompt.Name == "StaffRevivePrompt" then
		local ownerName = tostring(prompt:GetAttribute("KnockoutOwnerName") or "Staff")
		prompt.ActionText = string.format(L("PromptReviveActionFmt"), ownerName)
		prompt.ObjectText = L("PromptReviveObj")
	elseif GameConfig.TASK_LABELS[parent.Name] then
		prompt.ActionText = LocaleConfig.TaskLabel(currentLang, parent.Name)
		prompt.ObjectText = string.format(L("PromptTaskObjFmt"), GameConfig.REWARDS.TaskCompletedPay)
	end
end

local function refreshAllStorePromptsLocalization()
	local store = Workspace:FindFirstChild("ConvenienceStore")
	if store then
		for _, desc in ipairs(store:GetDescendants()) do
			if desc:IsA("ProximityPrompt") then
				localizeProximityPrompt(desc)
			end
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local revivePrompt = if root then root:FindFirstChild("StaffRevivePrompt") else nil
		if revivePrompt and revivePrompt:IsA("ProximityPrompt") then
			localizeProximityPrompt(revivePrompt)
		end
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	localizeProximityPrompt(prompt)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, triggerPlayer: Player)
	if triggerPlayer ~= localPlayer or prompt.Name ~= "CctvMonitorPrompt" then
		return
	end
	if viewingCctv then
		exitCctvMode()
		return
	end
	local parentPart = prompt.Parent
	local anchor = if parentPart and parentPart:IsA("BasePart") then parentPart.Position else nil
	enterCctvMode(anchor, prompt)
end)

-- 6. Điều khiển Nút bấm & Phím tắt PC (R: Báo cáo, F: Đèn pin, G: Thả dị thường)
local flashlightEnabled = true
localPlayer:SetAttribute("FlashlightOn", true)

local function toggleFlashlight()
	flashlightEnabled = not flashlightEnabled
	localPlayer:SetAttribute("FlashlightOn", flashlightEnabled)
	if flashlightEnabled then
		btnFlashlight.Text = L("BtnFlashOn")
		btnFlashlight.BackgroundColor3 = Color3.fromRGB(195, 145, 35)
	else
		btnFlashlight.Text = L("BtnFlashOff")
		btnFlashlight.BackgroundColor3 = Color3.fromRGB(65, 70, 82)
	end
end

btnReport.Activated:Connect(function()
	RemotesInit.GetEvent("ReportAnomalyRequest"):FireServer()
end)

btnFlashlight.Activated:Connect(toggleFlashlight)

btnSabotage.Activated:Connect(function()
	RemotesInit.GetEvent("TriggerSabotageRequest"):FireServer()
end)

btnShop.Activated:Connect(function()
	local willShow = not shopModal.Visible
	closeAllModals(shopModal)
	shopModal.Visible = willShow
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
	if gp or titleOverlay.Visible then
		return
	end
	if viewingCctv then
		if input.KeyCode == Enum.KeyCode.Q then
			cycleCctv(-1)
			return
		elseif input.KeyCode == Enum.KeyCode.E then
			cycleCctv(1)
			return
		elseif input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.Escape then
			exitCctvMode()
			return
		end
	end
	if input.KeyCode == Enum.KeyCode.R then
		RemotesInit.GetEvent("ReportAnomalyRequest"):FireServer()
	elseif input.KeyCode == Enum.KeyCode.F then
		toggleFlashlight()
	elseif input.KeyCode == Enum.KeyCode.G then
		RemotesInit.GetEvent("TriggerSabotageRequest"):FireServer()
	elseif input.KeyCode == Enum.KeyCode.M then
		setMinimapExpanded(not minimapExpanded)
	end
end)

-- 7. Hệ Thống Chỉ Dẫn Tân Thủ 60s (FTUE):
--    (a) Highlight xanh lá điểm KPI gần nhất trong 45s đầu ca trực đầu tiên
--    (b) Nhấp nháy viền nút BÁO CÁO DỊ THƯỜNG [R] trong 6s khi lần đầu thấy ActiveAnomalies >= 1
--    (c) Nhãn chỉ hướng trên màn hình tới SafeLockers & FuseBox trong 5s đầu khi Sập Cầu Dao
local FTUE_TASK_GUIDE_DURATION = 45
local FTUE_REPORT_PULSE_DURATION = 6
local BLACKOUT_WAYPOINT_DURATION = 5

local waypointGui = Instance.new("ScreenGui")
waypointGui.Name = "NightShiftBlackoutWaypoints"
waypointGui.ResetOnSpawn = false
waypointGui.IgnoreGuiInset = true
waypointGui.DisplayOrder = 5
waypointGui.Parent = playerGui

type WaypointBadge = {
	Frame: Frame,
	Label: TextLabel,
	Stroke: UIStroke,
	BaseText: string,
}

local function createWaypointBadge(name: string, baseText: string, bgColor: Color3, accentColor: Color3): WaypointBadge
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(206, 36)
	frame.BackgroundColor3 = bgColor
	frame.BackgroundTransparency = 0.14
	frame.Visible = false
	frame.Parent = waypointGui
	roundCorner(frame, 9)

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 2
	stroke.Parent = frame

	local badgeScale = Instance.new("UIScale")
	badgeScale.Scale = uiScale.Scale
	badgeScale.Parent = frame
	table.insert(waypointScales, badgeScale)

	local lbl = Instance.new("TextLabel")
	lbl.Name = "WaypointLabel"
	lbl.Size = UDim2.new(1, -12, 1, 0)
	lbl.Position = UDim2.fromOffset(6, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextColor3 = accentColor
	lbl.Text = baseText
	lbl.Parent = frame

	return {
		Frame = frame,
		Label = lbl,
		Stroke = stroke,
		BaseText = baseText,
	}
end

local lockerWaypoint = createWaypointBadge(
	"SafeLockerWaypoint",
	"TRỐN VÀO TỦ SẮT",
	Color3.fromRGB(16, 44, 72),
	Color3.fromRGB(130, 225, 255)
)
local fuseWaypoint = createWaypointBadge(
	"FuseBoxWaypoint",
	"KÉO CẦU DAO ĐIỆN",
	Color3.fromRGB(66, 34, 14),
	Color3.fromRGB(255, 220, 85)
)

local firstShiftStartClock: number? = nil
local firstShiftGuideDone = false
local taskGuideHighlight: Highlight? = nil
local currentGuidedTaskPart: BasePart? = nil
local taskGuideSearchAcc = 0

local hasTriggeredFirstAnomalyCue = false
local reportPulseEndClock = 0
local hudFlashEndClock = 0
local hudFlashColor = Color3.fromRGB(95, 245, 165)

local prevIsBlackout = false
local blackoutWaypointEndClock = 0
local cachedStoreRef: Instance? = nil

local function getStoreRef(): Instance?
	if cachedStoreRef and cachedStoreRef.Parent ~= nil then
		return cachedStoreRef
	end
	cachedStoreRef = Workspace:FindFirstChild("ConvenienceStore")
	return cachedStoreRef
end

local function destroyTaskGuideHighlight()
	if taskGuideHighlight then
		taskGuideHighlight.Enabled = false
		taskGuideHighlight.Adornee = nil
		taskGuideHighlight:Destroy()
		taskGuideHighlight = nil
	end
	currentGuidedTaskPart = nil
end

local function hideTaskGuideHighlight()
	if taskGuideHighlight then
		taskGuideHighlight.Enabled = false
	end
end

local function getCharacterRoot(): BasePart?
	local char = localPlayer.Character
	if not char then
		return nil
	end
	local rootInst = char:FindFirstChild("HumanoidRootPart")
	if rootInst and rootInst:IsA("BasePart") then
		return rootInst
	end
	return nil
end

local function findNearestOpenTaskPoint(origin: Vector3): BasePart?
	local store = getStoreRef()
	if not store then
		return nil
	end
	local taskPoints = store:FindFirstChild("TaskPoints")
	if not taskPoints then
		return nil
	end

	local nearestPart: BasePart? = nil
	local nearestDist = math.huge
	for _, child in ipairs(taskPoints:GetChildren()) do
		if child:IsA("BasePart") then
			local prompt = child:FindFirstChildOfClass("ProximityPrompt")
			if prompt and prompt.Enabled then
				local dist = (child.Position - origin).Magnitude
				if dist < nearestDist then
					nearestDist = dist
					nearestPart = child
				end
			end
		end
	end
	return nearestPart
end

local function findBestSafeLockerPart(origin: Vector3?): BasePart?
	local store = getStoreRef()
	if not store then
		return nil
	end
	local lockersFolder = store:FindFirstChild("SafeLockers")
	if not lockersFolder then
		return nil
	end

	local bestFree: BasePart? = nil
	local bestFreeDist = math.huge
	local bestAny: BasePart? = nil
	local bestAnyDist = math.huge

	for _, child in ipairs(lockersFolder:GetChildren()) do
		if child:IsA("BasePart") then
			local dist = if origin then (child.Position - origin).Magnitude else 0
			if dist < bestAnyDist then
				bestAnyDist = dist
				bestAny = child
			end
			local occRaw = child:GetAttribute("OccupiedUserId")
			local occId = if typeof(occRaw) == "number" then occRaw else 0
			if (occId == 0 or occId == localPlayer.UserId) and dist < bestFreeDist then
				bestFreeDist = dist
				bestFree = child
			end
		end
	end

	return bestFree or bestAny
end

local function findFuseBoxPart(): BasePart?
	local store = getStoreRef()
	if not store then
		return nil
	end
	local fuseInst = store:FindFirstChild("FuseBox")
	if fuseInst and fuseInst:IsA("BasePart") then
		return fuseInst
	end
	return nil
end

local function projectWaypointToViewport(
	cam: Camera,
	worldPos: Vector3,
	marginX: number,
	marginY: number
): (number, number, boolean, string)
	local vp = cam.ViewportSize
	local screenPos, onScreen = cam:WorldToViewportPoint(worldPos)
	local minX = marginX
	local maxX = math.max(minX, vp.X - marginX)
	local minY = marginY
	local maxY = math.max(minY, vp.Y - marginY)

	local isInFront = screenPos.Z > 0
	if isInFront and onScreen and screenPos.X >= minX and screenPos.X <= maxX and screenPos.Y >= minY and screenPos.Y <= maxY then
		return screenPos.X, screenPos.Y, true, ""
	end

	local cx = vp.X * 0.5
	local cy = vp.Y * 0.5
	local dx = screenPos.X - cx
	local dy = screenPos.Y - cy

	-- Nếu mục tiêu ở sau lưng camera, tính hướng trực tiếp trong không gian camera để mũi tên không bị đảo ngược
	if not isInFront then
		local rel = cam.CFrame:PointToObjectSpace(worldPos)
		dx = rel.X
		dy = -rel.Y
		if math.abs(dx) < 0.05 and math.abs(dy) < 0.05 then
			dy = 1
		end
	elseif math.abs(dx) < 0.001 and math.abs(dy) < 0.001 then
		dy = 1
	end

	local halfW = math.max(1, (maxX - minX) * 0.5)
	local halfH = math.max(1, (maxY - minY) * 0.5)
	local scaleX = if math.abs(dx) > 0.001 then halfW / math.abs(dx) else math.huge
	local scaleY = if math.abs(dy) > 0.001 then halfH / math.abs(dy) else math.huge
	local factor = math.min(scaleX, scaleY)

	local clampedX = math.clamp(cx + dx * factor, minX, maxX)
	local clampedY = math.clamp(cy + dy * factor, minY, maxY)

	local angle = math.atan2(dy, dx)
	local arrow = "▶"
	if angle >= -math.pi * 0.25 and angle < math.pi * 0.25 then
		arrow = "▶"
	elseif angle >= math.pi * 0.25 and angle < math.pi * 0.75 then
		arrow = "▼"
	elseif angle >= -math.pi * 0.75 and angle < -math.pi * 0.25 then
		arrow = "▲"
	else
		arrow = "◀"
	end

	return clampedX, clampedY, false, arrow
end

local function updateSingleWaypoint(
	badge: WaypointBadge,
	targetPart: BasePart?,
	cam: Camera,
	rootPos: Vector3?,
	marginX: number,
	marginY: number,
	pulseWave: number
): (boolean, number, number)
	if not targetPart then
		badge.Frame.Visible = false
		return false, 0, 0
	end

	local worldPos = targetPart.Position + Vector3.new(0, 2.0, 0)
	local sx, sy, isOnScreen, arrow = projectWaypointToViewport(cam, worldPos, marginX, marginY)
	local distSuffix = ""
	if rootPos then
		local distStuds = math.floor((targetPart.Position - rootPos).Magnitude + 0.5)
		distSuffix = string.format(" (%dm)", distStuds)
	end

	if isOnScreen then
		badge.Label.Text = badge.BaseText .. distSuffix
	else
		badge.Label.Text = string.format("%s %s%s", arrow, badge.BaseText, distSuffix)
	end
	badge.Stroke.Thickness = 1.8 + pulseWave * 1.4
	badge.Frame.Position = UDim2.fromOffset(sx, sy)
	badge.Frame.Visible = true
	return true, sx, sy
end

local previewSpinAngle = 0
RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()

	if shopModal.Visible and localPlayer:GetAttribute("CameraShakeEnabled") ~= false then
		previewSpinAngle += dt * 1.15
		local rotCf = CFrame.new(0, 0, 0.25) * CFrame.Angles(0, previewSpinAngle, 0)
		for _, m in ipairs(skinPreviewModels) do
			if m.Parent then
				m:PivotTo(rotCf)
			end
		end
	end

	-- (0) Điều khiển góc quay Camera CCTV 5 khu vực (tự thoát khi Sập Cầu Dao, bị Ngất, nấp Tủ hoặc rời xa quầy)
	if viewingCctv then
		local root = getCharacterRoot()
		local walkedAway = cctvAnchorPos ~= nil
			and (root == nil or (root.Position - (cctvAnchorPos :: Vector3)).Magnitude > 11.5)
		if
			latestIsBlackout
			or localPlayer:GetAttribute("IsKnockedOut") == true
			or localPlayer:GetAttribute("InSafeLocker") == true
			or walkedAway
		then
			exitCctvMode()
		else
			local cam = Workspace.CurrentCamera
			local spec = GameConfig.CCTV_CAMERAS[currentCctvIndex]
			if cam and spec then
				if cam.CameraType ~= Enum.CameraType.Scriptable then
					cam.CameraType = Enum.CameraType.Scriptable
				end
				local panYaw = math.sin(now * 0.45) * math.rad(13)
				cam.CFrame = CFrame.lookAt(spec.Position, spec.LookAt) * CFrame.Angles(0, panYaw, 0)
			end
		end
	end

	-- (a) FTUE 45s đầu ca trực đầu tiên: Highlight xanh lá nhẹ lên TaskPoint đang mở gần nhất
	local startClock = firstShiftStartClock
	if startClock ~= nil and not firstShiftGuideDone then
		if (now - startClock) >= FTUE_TASK_GUIDE_DURATION then
			firstShiftGuideDone = true
			destroyTaskGuideHighlight()
		else
			local isBlocked = latestIsBlackout
				or localPlayer:GetAttribute("IsKnockedOut") == true
				or localPlayer:GetAttribute("InSafeLocker") == true
			if isBlocked then
				hideTaskGuideHighlight()
			else
				taskGuideSearchAcc += dt
				local currentPrompt = if currentGuidedTaskPart
					then currentGuidedTaskPart:FindFirstChildOfClass("ProximityPrompt")
					else nil
				local needsRefresh = taskGuideSearchAcc >= 0.15
					or currentGuidedTaskPart == nil
					or (currentGuidedTaskPart ~= nil and currentGuidedTaskPart.Parent == nil)
					or currentPrompt == nil
					or not currentPrompt.Enabled

				if needsRefresh then
					taskGuideSearchAcc = 0
					local root = getCharacterRoot()
					local nearestTask = if root then findNearestOpenTaskPoint(root.Position) else nil
					if nearestTask then
						local hl = taskGuideHighlight
						if not hl then
							local created = Instance.new("Highlight")
							created.Name = "FTUETaskGuideHighlight"
							created.FillColor = Color3.fromRGB(90, 235, 145)
							created.FillTransparency = 0.84
							created.OutlineColor = Color3.fromRGB(115, 255, 165)
							created.OutlineTransparency = 0.12
							created.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							taskGuideHighlight = created
							hl = created
						end
						if hl then
							if currentGuidedTaskPart ~= nearestTask or hl.Parent ~= nearestTask then
								hl.Adornee = nearestTask
								hl.Parent = nearestTask
								currentGuidedTaskPart = nearestTask
							end
							hl.Enabled = true
						end
					else
						currentGuidedTaskPart = nil
						hideTaskGuideHighlight()
					end
				end

				if taskGuideHighlight and taskGuideHighlight.Enabled then
					local glowWave = 0.5 + 0.5 * math.sin(now * 4.5)
					taskGuideHighlight.OutlineTransparency = 0.08 + (1 - glowWave) * 0.24
				end
			end
		end
	elseif taskGuideHighlight then
		destroyTaskGuideHighlight()
	end

	-- (b) Nhấp nháy viền chú ý nút BÁO CÁO DỊ THƯỜNG [R] trong 6s khi lần đầu có Dị thường
	if reportPulseEndClock > 0 then
		if now < reportPulseEndClock then
			local wave = 0.5 + 0.5 * math.sin(now * 10)
			reportPulseStroke.Enabled = true
			reportPulseStroke.Thickness = 2.0 + wave * 2.5
			reportPulseStroke.Transparency = 0.05 + (1 - wave) * 0.45
			reportPulseStroke.Color = Color3.fromRGB(255, 205, 75):Lerp(Color3.fromRGB(255, 255, 225), wave)
			btnReport.BackgroundColor3 = REPORT_BTN_BASE_COLOR:Lerp(Color3.fromRGB(245, 95, 70), wave * 0.65)
		else
			reportPulseEndClock = 0
			reportPulseStroke.Enabled = false
			reportPulseStroke.Transparency = 1
			btnReport.BackgroundColor3 = REPORT_BTN_BASE_COLOR
		end
	end

	-- (b2) Chớp viền khung trên xác nhận báo cáo Đúng (xanh lá) / Sai (đỏ cam) trong 0.55s
	if hudFlashEndClock > 0 then
		if now < hudFlashEndClock then
			local remainFrac = math.clamp((hudFlashEndClock - now) / 0.55, 0, 1)
			topStroke.Color = hudFlashColor
			topStroke.Thickness = 1.5 + remainFrac * 2.2
		else
			hudFlashEndClock = 0
			topStroke.Thickness = 1.5
			topStroke.Color = if latestIsBlackout
				then Color3.fromRGB(235, 45, 45)
				else Color3.fromRGB(65, 165, 115)
		end
	end

	-- (b3) Cập nhật Radar Chiến Thuật 5 Khu Vực (tối đa ~6.5 Hz, 0 Instance.new, không lộ Dị thường/Thực Thể)
	if minimapExpanded then
		minimapUpdateAcc += dt
		if minimapUpdateAcc >= 0.15 then
			minimapUpdateAcc = 0
			local pulse = 0.5 + 0.5 * math.sin(now * 9)

			for zId, zUI in pairs(minimapZones) do
				local isHere = zId == latestCurrentZoneId
				zUI.Frame.BackgroundColor3 = if isHere
					then zUI.BaseColor:Lerp(Color3.fromRGB(70, 175, 130), 0.35)
					else zUI.BaseColor
				zUI.Label.TextColor3 = if isHere
					then Color3.fromRGB(215, 255, 232)
					else Color3.fromRGB(140, 162, 186)
			end

			if latestIsBlackout then
				minimapStroke.Color = Color3.fromRGB(220, 52, 52)
				minimapFuseMark.BackgroundColor3 = Color3.fromRGB(255, 205, 65):Lerp(Color3.fromRGB(255, 255, 230), pulse)
				local fuseSz = math.floor(7 + pulse * 3)
				minimapFuseMark.Size = UDim2.fromOffset(fuseSz, fuseSz)
				minimapLockerMark.BackgroundColor3 = Color3.fromRGB(120, 215, 255)
			else
				minimapStroke.Color = Color3.fromRGB(58, 142, 118)
				minimapFuseMark.BackgroundColor3 = Color3.fromRGB(215, 168, 52)
				minimapFuseMark.Size = UDim2.fromOffset(7, 7)
				minimapLockerMark.BackgroundColor3 = Color3.fromRGB(78, 145, 198)
			end

			if minimapPingEndClock > 0 then
				if now < minimapPingEndClock then
					minimapPingPulse.Visible = true
					local pingSz = math.floor(14 + pulse * 10)
					minimapPingPulse.Size = UDim2.fromOffset(pingSz, pingSz)
					minimapPingPulse.BackgroundTransparency = 0.5 + pulse * 0.35
				else
					minimapPingEndClock = 0
					minimapPingPulse.Visible = false
				end
			end

			local dotUsed = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				if dotUsed >= #minimapStaffDots then
					break
				end
				local ch = plr.Character
				local rt = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
				if rt and rt:IsA("BasePart") then
					dotUsed += 1
					local slot = minimapStaffDots[dotUsed]
					local u = math.clamp((rt.Position.X + 30) / 60, 0.04, 0.96)
					local v = math.clamp((rt.Position.Z + 32) / 60, 0.04, 0.96)
					slot.Frame.Position = UDim2.fromScale(u, v)
					slot.Frame.Visible = true

					local isSelf = plr == localPlayer
					local isKo = plr:GetAttribute("IsKnockedOut") == true
					local isHide = plr:GetAttribute("InSafeLocker") == true
					if isKo then
						slot.Frame.BackgroundColor3 = Color3.fromRGB(255, 55, 65):Lerp(Color3.fromRGB(255, 220, 220), pulse * 0.5)
						slot.Frame.Size = UDim2.fromOffset(9, 9)
						slot.Frame.ZIndex = 8
						slot.Stroke.Enabled = true
					elseif isSelf then
						slot.Frame.BackgroundColor3 = Color3.fromRGB(90, 250, 155)
						slot.Frame.Size = UDim2.fromOffset(8, 8)
						slot.Frame.ZIndex = 7
						slot.Stroke.Enabled = true
					elseif isHide then
						slot.Frame.BackgroundColor3 = Color3.fromRGB(115, 175, 235)
						slot.Frame.Size = UDim2.fromOffset(6, 6)
						slot.Frame.ZIndex = 6
						slot.Stroke.Enabled = false
					else
						slot.Frame.BackgroundColor3 = Color3.fromRGB(115, 225, 255)
						slot.Frame.Size = UDim2.fromOffset(7, 7)
						slot.Frame.ZIndex = 6
						slot.Stroke.Enabled = false
					end
				end
			end
			for hideIdx = dotUsed + 1, #minimapStaffDots do
				minimapStaffDots[hideIdx].Frame.Visible = false
			end
		end
	end

	-- (c) Nhãn chỉ hướng màn hình tới SafeLockers & FuseBox trong 5s đầu khi Sập Cầu Dao
	if latestIsBlackout and now < blackoutWaypointEndClock then
		local cam = Workspace.CurrentCamera
		if cam then
			local vp = cam.ViewportSize
			local marginX = math.clamp(112 * uiScale.Scale, 76, 130)
			local marginY = math.clamp(92 * uiScale.Scale, 72, 118)
			local root = getCharacterRoot()
			local rootPos = if root then root.Position else nil
			local pulseWave = 0.5 + 0.5 * math.sin(now * 8)

			local lockerPart = findBestSafeLockerPart(rootPos)
			local fusePart = findFuseBoxPart()

			local lockerShown, lx, ly = updateSingleWaypoint(
				lockerWaypoint,
				lockerPart,
				cam,
				rootPos,
				marginX,
				marginY,
				pulseWave
			)
			local fuseShown, fx, fy = updateSingleWaypoint(
				fuseWaypoint,
				fusePart,
				cam,
				rootPos,
				marginX,
				marginY,
				pulseWave
			)

			-- Tách nhẹ hai nhãn nếu cùng bám một mép màn hình để không bị chồng chữ
			if lockerShown and fuseShown then
				local sepX = math.abs(fx - lx)
				local sepY = math.abs(fy - ly)
				local minSepX = 190 * uiScale.Scale
				local minSepY = 42 * uiScale.Scale
				if sepX < minSepX and sepY < minSepY then
					local shift = 46 * uiScale.Scale
					local adjustedY = if fy >= ly then (ly + shift) else (ly - shift)
					adjustedY = math.clamp(adjustedY, marginY, math.max(marginY, vp.Y - marginY))
					if math.abs(adjustedY - ly) < minSepY then
						adjustedY = math.clamp(ly - shift, marginY, math.max(marginY, vp.Y - marginY))
					end
					fuseWaypoint.Frame.Position = UDim2.fromOffset(fx, adjustedY)
				end
			end
		else
			if lockerWaypoint.Frame.Visible then
				lockerWaypoint.Frame.Visible = false
			end
			if fuseWaypoint.Frame.Visible then
				fuseWaypoint.Frame.Visible = false
			end
		end
	else
		if lockerWaypoint.Frame.Visible then
			lockerWaypoint.Frame.Visible = false
		end
		if fuseWaypoint.Frame.Visible then
			fuseWaypoint.Frame.Visible = false
		end
	end
end)

-- 8. Cập nhật HUD & Đồng Bộ Song Ngữ VI / EN theo thời gian thực
local ownsEMF = false
local ownsHighBeam = false
local ownsCoffeeBoost = false
local ownsChiefBadge = false
local ownsSprintShoes = false
local ownsVIP = false
local latestSabotageCharges = 0
local latestNightPay = 0
local latestDiscoveredCount = 0
local latestTotalAnoms = #GameConfig.ANOMALIES
local latestHasPendingDaily = false
local latestVoteSelected = "Normal"
local latestProgressionData: { [string]: unknown }? = nil
local renderProgressionFn: (({ [string]: unknown }) -> ())? = nil
local ownedSkinsSet: { [string]: boolean } = { ClassicWarm = true }
local equippedSkinId = "ClassicWarm"
local latestCareerStats = {
	ShiftsSurvived = 0,
	FlawlessShifts = 0,
	CurrentStreak = 0,
	BestStreak = 0,
	AnomaliesCleared = 0,
	TasksCompleted = 0,
	TeammatesRevived = 0,
	MvpCount = 0,
}

local function refreshNightPayDisplay()
	shopBalancePill.Text = string.format(L("ShopBalanceFmt"), latestNightPay)
	btnShop.Text = string.format(L("BtnShopFmt"), latestNightPay)
end

local function bindNightPayLeaderstat(ls: Instance)
	local function attachVal(child: Instance)
		if child.Name == "Luong Dem" and child:IsA("IntValue") then
			latestNightPay = child.Value
			refreshNightPayDisplay()
			child.Changed:Connect(function(newVal: number)
				latestNightPay = newVal
				refreshNightPayDisplay()
			end)
		end
	end
	local existingVal = ls:FindFirstChild("Luong Dem")
	if existingVal then
		attachVal(existingVal)
	end
	ls.ChildAdded:Connect(attachVal)
end

local existingLs = localPlayer:FindFirstChild("leaderstats")
if existingLs then
	bindNightPayLeaderstat(existingLs)
end
localPlayer.ChildAdded:Connect(function(child: Instance)
	if child.Name == "leaderstats" then
		bindNightPayLeaderstat(child)
	end
end)

local function refreshShopButtonsLocalization()
	btnHighBeamUpgrade.Text = if ownsHighBeam then L("ShopHighBeamOwned") else L("ShopHighBeamBuy")
	btnCoffeeUpgrade.Text = if ownsCoffeeBoost then L("ShopCoffeeOwned") else L("ShopCoffeeBuy")
	btnInventoryChiefUpgrade.Text = if ownsChiefBadge then L("ShopChiefOwned") else L("ShopChiefBuy")
	btnSabotagePayItem.Text = L("ShopSabotagePay")
	btnProdMonsterItem.Text = L("ShopProdMonster")
	btnProdPowerItem.Text = L("ShopProdPower")
	btnProdReviveItem.Text = L("ShopProdRevive")
	btnEMFPass.Text = if ownsEMF then L("ShopPassEmfOwned") else L("ShopPassEmfBuy")
	btnSprintPass.Text = if ownsSprintShoes then L("ShopPassSprintOwned") else L("ShopPassSprintBuy")
	btnVIPPass.Text = if ownsVIP then L("ShopPassVipOwned") else L("ShopPassVipBuy")
end

local function refreshFlashlightSkinButtons()
	skinSectionHeader.Text = L("SkinSectionTitle")
	for skinId, item in pairs(skinButtonsById) do
		local name = if currentLang == "en" then item.Spec.DisplayNameEN else item.Spec.DisplayNameVI
		local isOwned = ownedSkinsSet[skinId] == true or item.Spec.CostPay <= 0
		if equippedSkinId == skinId then
			item.Btn.Text = string.format("    [%s] %s", L("SkinEquipped"), name)
			item.Btn.BackgroundColor3 = Color3.fromRGB(38, 118, 86)
		elseif isOwned then
			item.Btn.Text = string.format("    [%s] %s", L("SkinEquip"), name)
			item.Btn.BackgroundColor3 = Color3.fromRGB(48, 68, 92)
		else
			item.Btn.Text = string.format("    [%s] %s", string.format(L("SkinUnlockFmt"), item.Spec.CostPay), name)
			item.Btn.BackgroundColor3 = Color3.fromRGB(58, 52, 74)
		end
	end
end

local function refreshCareerStatsBar()
	careerStatsBar.Text = string.format(
		L("StatsLineFmt"),
		latestCareerStats.ShiftsSurvived,
		latestCareerStats.FlawlessShifts,
		latestCareerStats.CurrentStreak,
		latestCareerStats.BestStreak,
		latestCareerStats.AnomaliesCleared,
		latestCareerStats.TasksCompleted,
		latestCareerStats.TeammatesRevived,
		latestCareerStats.MvpCount
	)
end

local function applyLanguageUI()
	btnSettings.Text = L("BtnSettings")
	settingsHeader.Text = L("SettingsHeader")
	helpHeader.Text = L("HelpHeader")
	for stepIdx = 1, 4 do
		if helpStepLabels[stepIdx] then
			helpStepLabels[stepIdx].Text = L(helpCardKeys[stepIdx])
		end
	end
	sumHdrStaff.Text = L("SumColStaff")
	sumHdrKpi.Text = L("SumColKpi")
	sumHdrAnom.Text = L("SumColAnom")
	sumHdrRevive.Text = L("SumColRevive")
	sumHdrScore.Text = L("SumColScore")
	refreshSettingsButtons()
	refreshShopButtonsLocalization()
	refreshFlashlightSkinButtons()
	refreshCareerStatsBar()
	for _, zh in ipairs(indexZoneHeaders) do
		zh.Label.Text = L("IdxZonePrefix") .. LocaleConfig.ZoneName(currentLang, zh.ZoneId, zh.Fallback)
	end
	loginSectionTitle.Text = L("DailyLoginTitle")
	questSectionTitle.Text = L("DailyQuestTitle")
	btnVoteNormal.Text = L("VoteCardNormal")
	btnVoteNightmare.Text = L("VoteCardNightmare")
	for dayIdx, rewardSpec in ipairs(GameConfig.DAILY_LOGIN_REWARDS) do
		local dLbl = dayCardLabels[dayIdx]
		if dLbl then
			local dayRewardText = if currentLang == "en" then rewardSpec.LabelEN else rewardSpec.Label
			dLbl.Text = string.format("%s%d\n%s", L("DayPrefix"), rewardSpec.Day, dayRewardText)
		end
	end
	if latestProgressionData and renderProgressionFn then
		renderProgressionFn(latestProgressionData)
	else
		indexMilestoneBar.Text = string.format(L("IdxMilestoneFmt"), "10", "25", "40")
		for _, rowInfo in pairs(indexRowByAnomalyId) do
			rowInfo.Label.Text = string.format(L("IdxUnknownFmt"), rowInfo.OrderNum)
		end
		btnClaimDailyLogin.Text = string.format(L("DailyClaimFmt"), 1)
		for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
			local rowUI = questRowsUI[qSpec.Id]
			if rowUI then
				local title = if currentLang == "en" then qSpec.TitleEN else qSpec.Title
				local rew = if currentLang == "en" then qSpec.RewardTextEN else qSpec.RewardText
				rowUI.InfoLabel.Text = string.format(L("DailyQuestRewardFmt"), title, 0, qSpec.Target, rew)
				rowUI.ClaimBtn.Text = L("DailyQuestNotReady")
			end
		end
		voteStatusLabel.Text = string.format(L("VoteStatusFmt"), 0, 0, L("VoteLeadNormal"))
	end
	if alertSeq == 0 then
		clockAndZoneLabel.Text = string.format("REC ● 12:00 AM  |  %s: %s", L("LocPrefix"), LocaleConfig.ZoneName(currentLang, "KeHangA"))
		kpiLabel.Text = string.format(L("KpiLabelFmt"), 0, GameConfig.TASKS_REQUIRED_PER_SHIFT)
		anomalyThreatLabel.Text = string.format(L("ThreatNormalFmt"), 0, GameConfig.MAX_ACTIVE_ANOMALIES_BEFORE_BLACKOUT)
	end
	btnReport.Text = L("BtnReport")
	btnFlashlight.Text = if flashlightEnabled then L("BtnFlashOn") else L("BtnFlashOff")
	btnSabotage.Text = string.format(L("BtnSabotage"), latestSabotageCharges)
	refreshNightPayDisplay()
	if alertSeq == 0 then
		alertBanner.Text = string.format(L("WelcomeBannerFmt"), GameConfig.CURRENT_UPDATE_NAME)
	end
	modalHeader.Text = L("ShopHeader")
	giftcodeInput.PlaceholderText = L("GiftPlaceholder")
	giftcodeSubmitBtn.Text = L("GiftSubmit")
	giftcodeStatusLabel.Text = L("GiftHint")
	btnPingAnomaly.Text = L("PingAnomaly")
	btnPingHelp.Text = L("PingHelp")
	btnPingShelter.Text = L("PingShelter")
	btnIndex.Text = string.format(L("BtnIndexFmt"), latestDiscoveredCount, latestTotalAnoms)
	indexHeader.Text = string.format(L("IndexHeaderFmt"), latestDiscoveredCount, latestTotalAnoms)
	btnDaily.Text = if latestHasPendingDaily then L("BtnDailyPending") else L("BtnDailyIdle")
	dailyHeader.Text = L("DailyHeader")
	voteHeader.Text = L("VoteHeader")
	btnDifficulty.Text = if latestVoteSelected == "Nightmare" then L("BtnVoteNightmare") else L("BtnVoteNormal")
	btnQuickPower.Text = L("BtnQuickPower")
	btnQuickRevive.Text = L("BtnQuickRevive")
	btnCctvPrev.Text = L("CctvPrev")
	btnCctvNext.Text = L("CctvNext")
	btnCctvExit.Text = L("CctvExit")
	lockerWaypoint.BaseText = L("WaypointLocker")
	fuseWaypoint.BaseText = L("WaypointFuse")
	if not ownsEMF then
		emfBadge.Text = L("EmfNotOwned")
	end
	refreshCctvLabel()
	refreshAllStorePromptsLocalization()
	minimapTitle.Text = L("MinimapHeader")
	for _, zUI in pairs(minimapZones) do
		zUI.Label.Text = L(zUI.LocaleKey)
	end
	refreshTitleTexts()
end

btnTitleLang.Activated:Connect(function()
	currentLang = if currentLang == "vi" then "en" else "vi"
	applyLanguageUI()
	pushSettingsToServer()
end)

btnLanguage.Activated:Connect(function()
	currentLang = if currentLang == "vi" then "en" else "vi"
	applyLanguageUI()
	pushSettingsToServer()
end)
applyLanguageUI()

local hasLoadedSavedSettings = false
RemotesInit.GetEvent("PlayerPerksSync").OnClientEvent:Connect(function(perks: { [string]: unknown })
	if not profileLoaded then
		profileLoaded = true
		if not titleDismissed then
			refreshTitleTexts()
		end
	end
	ownsEMF = perks.HasEMF == true
	latestSabotageCharges = tonumber(perks.SabotageCharges) or 0
	btnSabotage.Text = string.format(L("BtnSabotage"), latestSabotageCharges)
	if not hasLoadedSavedSettings and typeof(perks.Settings) == "table" then
		hasLoadedSavedSettings = true
		local s = perks.Settings :: { [string]: unknown }
		if typeof(s.SfxVolume) == "number" then
			sfxVolumeVal = math.clamp(s.SfxVolume, 0, 1)
			localPlayer:SetAttribute("SfxVolumeScale", sfxVolumeVal)
		end
		if typeof(s.CameraShake) == "boolean" then
			localPlayer:SetAttribute("CameraShakeEnabled", s.CameraShake)
		end
		if typeof(s.GraphicsQuality) == "number" then
			local gq = math.floor(s.GraphicsQuality + 0.5)
			if gq == 1 or gq == 2 or gq == 3 then
				graphicsQualityVal = gq
				lowSpecVal = gq == 1
				localPlayer:SetAttribute("GraphicsQuality", graphicsQualityVal)
				localPlayer:SetAttribute("LowSpecMode", lowSpecVal)
			end
		elseif typeof(s.LowSpecMode) == "boolean" then
			lowSpecVal = s.LowSpecMode
			graphicsQualityVal = if lowSpecVal then 1 else 2
			localPlayer:SetAttribute("GraphicsQuality", graphicsQualityVal)
			localPlayer:SetAttribute("LowSpecMode", lowSpecVal)
		end
		if s.Language == "vi" or s.Language == "en" then
			currentLang = s.Language
		end
		applyLanguageUI()
	end
	if typeof(perks.OwnedFlashlightSkins) == "table" then
		table.clear(ownedSkinsSet)
		ownedSkinsSet["ClassicWarm"] = true
		for skinId, owned in pairs(perks.OwnedFlashlightSkins :: { [unknown]: unknown }) do
			if typeof(skinId) == "string" and owned == true then
				ownedSkinsSet[skinId] = true
			end
		end
	end
	if typeof(perks.EquippedFlashlightSkin) == "string" then
		equippedSkinId = perks.EquippedFlashlightSkin
	end
	refreshFlashlightSkinButtons()
	ownsHighBeam = perks.HasHighBeam == true
	ownsCoffeeBoost = perks.HasCoffeeBoost == true
	ownsChiefBadge = perks.HasInventoryChiefBadge == true
	ownsSprintShoes = perks.HasSprintShoes == true
	ownsVIP = perks.HasVIP == true
	if ownsHighBeam then
		btnHighBeamUpgrade.BackgroundColor3 = Color3.fromRGB(48, 72, 74)
	end
	if ownsCoffeeBoost then
		btnCoffeeUpgrade.BackgroundColor3 = Color3.fromRGB(64, 58, 48)
	end
	if ownsChiefBadge then
		btnInventoryChiefUpgrade.BackgroundColor3 = Color3.fromRGB(42, 78, 70)
	end
	if ownsSprintShoes then
		btnSprintPass.BackgroundColor3 = Color3.fromRGB(46, 76, 62)
	end
	if ownsVIP then
		btnVIPPass.BackgroundColor3 = Color3.fromRGB(82, 70, 42)
	end
	if ownsEMF then
		btnEMFPass.BackgroundColor3 = Color3.fromRGB(44, 70, 84)
		emfBadge.Text = L("EmfSafe")
		emfBadge.TextColor3 = Color3.fromRGB(115, 240, 155)
	end
	refreshShopButtonsLocalization()
end)

local function renderProgressionData(data: { [string]: unknown })
	-- 1. Cập nhật Sổ Tay Dị Thường 0/40
	local discoveredSet: { [string]: boolean } = {}
	if typeof(data.DiscoveredIds) == "table" then
		for _, aId in ipairs(data.DiscoveredIds :: { unknown }) do
			if typeof(aId) == "string" then
				discoveredSet[aId] = true
			end
		end
	end
	local foundCount = tonumber(data.DiscoveredCount) or 0
	local totalAnoms = tonumber(data.TotalAnomalies) or #GameConfig.ANOMALIES
	latestDiscoveredCount = foundCount
	latestTotalAnoms = totalAnoms
	btnIndex.Text = string.format(L("BtnIndexFmt"), foundCount, totalAnoms)
	indexHeader.Text = string.format(L("IndexHeaderFmt"), foundCount, totalAnoms)

	local mDone: { [string]: unknown } = if typeof(data.ClaimedMilestones) == "table"
		then (data.ClaimedMilestones :: { [string]: unknown })
		else {}
	local m10 = if mDone["10"] == true then "✓10" else "10"
	local m25 = if mDone["25"] == true then "✓25" else "25"
	local m40 = if mDone["40"] == true then "✓40" else "40"
	indexMilestoneBar.Text = string.format(L("IdxMilestoneFmt"), m10, m25, m40)

	for aId, rowInfo in pairs(indexRowByAnomalyId) do
		if discoveredSet[aId] then
			rowInfo.Label.Text = string.format("  #%02d  ✓ %s", rowInfo.OrderNum, LocaleConfig.AnomalyTitle(currentLang, aId))
			rowInfo.Label.TextColor3 = Color3.fromRGB(125, 248, 180)
			rowInfo.Label.BackgroundColor3 = Color3.fromRGB(22, 42, 38)
		else
			rowInfo.Label.Text = string.format(L("IdxUnknownFmt"), rowInfo.OrderNum)
			rowInfo.Label.TextColor3 = Color3.fromRGB(128, 140, 158)
			rowInfo.Label.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
		end
	end

	-- 2. Cập nhật Chuỗi Điểm Danh 7 Ngày & 3 Nhiệm Vụ Ngày
	local canClaimLogin = data.CanClaimLogin == true
	local nextDay = math.clamp(tonumber(data.NextLoginDay) or 1, 1, 7)
	local streak = tonumber(data.LoginStreak) or 0
	for dayIdx = 1, 7 do
		local frame = dayCardFrames[dayIdx]
		local lbl = dayCardLabels[dayIdx]
		if frame and lbl then
			if (not canClaimLogin and dayIdx <= streak) or (canClaimLogin and dayIdx < nextDay) then
				frame.BackgroundColor3 = Color3.fromRGB(32, 86, 62)
				lbl.TextColor3 = Color3.fromRGB(145, 250, 190)
			elseif canClaimLogin and dayIdx == nextDay then
				frame.BackgroundColor3 = Color3.fromRGB(155, 112, 26)
				lbl.TextColor3 = Color3.fromRGB(255, 248, 210)
			else
				frame.BackgroundColor3 = Color3.fromRGB(26, 31, 42)
				lbl.TextColor3 = Color3.fromRGB(185, 200, 220)
			end
		end
	end

	if canClaimLogin then
		btnClaimDailyLogin.Text = string.format(L("DailyClaimFmt"), nextDay)
		btnClaimDailyLogin.BackgroundColor3 = Color3.fromRGB(40, 165, 95)
	else
		btnClaimDailyLogin.Text = string.format(L("DailyClaimedFmt"), streak)
		btnClaimDailyLogin.BackgroundColor3 = Color3.fromRGB(52, 62, 74)
	end

	local hasPendingReward = canClaimLogin
	if typeof(data.DailyQuests) == "table" then
		for _, rawQ in ipairs(data.DailyQuests :: { unknown }) do
			if typeof(rawQ) == "table" then
				local qItem = rawQ :: { [string]: unknown }
				if typeof(qItem.Id) == "string" then
					local rowUI = questRowsUI[qItem.Id]
					if rowUI then
						local prog = tonumber(qItem.Progress) or 0
						local target = math.max(1, tonumber(qItem.Target) or 1)
						local claimed = qItem.Claimed == true
						local title = if currentLang == "en"
							then tostring(qItem.TitleEN or qItem.Title or "")
							else tostring(qItem.Title or "")
						local rewText = if currentLang == "en"
							then tostring(qItem.RewardTextEN or qItem.RewardText or "")
							else tostring(qItem.RewardText or "")
						rowUI.InfoLabel.Text = string.format(L("DailyQuestRewardFmt"), title, prog, target, rewText)

						if claimed then
							rowUI.ClaimBtn.Text = L("DailyQuestClaimed")
							rowUI.ClaimBtn.BackgroundColor3 = Color3.fromRGB(46, 68, 58)
							rowUI.ClaimBtn.TextColor3 = Color3.fromRGB(145, 235, 180)
						elseif prog >= target then
							hasPendingReward = true
							rowUI.ClaimBtn.Text = L("DailyQuestClaimNow")
							rowUI.ClaimBtn.BackgroundColor3 = Color3.fromRGB(42, 165, 95)
							rowUI.ClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
						else
							rowUI.ClaimBtn.Text = string.format("%d / %d", prog, target)
							rowUI.ClaimBtn.BackgroundColor3 = Color3.fromRGB(56, 64, 78)
							rowUI.ClaimBtn.TextColor3 = Color3.fromRGB(210, 220, 235)
						end
					end
				end
			end
		end
	end

	latestHasPendingDaily = hasPendingReward
	if hasPendingReward then
		btnDaily.Text = L("BtnDailyPending")
		btnDaily.BackgroundColor3 = Color3.fromRGB(195, 132, 28)
	else
		btnDaily.Text = L("BtnDailyIdle")
		btnDaily.BackgroundColor3 = Color3.fromRGB(115, 86, 36)
	end

	-- 2b. Cập nhật Hồ Sơ Kỷ Lục Cá Nhân (Win Streak, MVP, Cứu đội, Tổng KPI)
	if typeof(data.Stats) == "table" then
		local statsTbl = data.Stats :: { [string]: unknown }
		latestCareerStats.ShiftsSurvived = tonumber(statsTbl.ShiftsSurvived) or 0
		latestCareerStats.FlawlessShifts = tonumber(statsTbl.FlawlessShifts) or 0
		latestCareerStats.CurrentStreak = tonumber(statsTbl.CurrentStreak) or 0
		latestCareerStats.BestStreak = tonumber(statsTbl.BestStreak) or 0
		latestCareerStats.AnomaliesCleared = tonumber(statsTbl.AnomaliesCleared) or 0
		latestCareerStats.TasksCompleted = tonumber(statsTbl.TasksCompleted) or 0
		latestCareerStats.TeammatesRevived = tonumber(statsTbl.TeammatesRevived) or 0
		latestCareerStats.MvpCount = tonumber(statsTbl.MvpCount) or 0
		refreshCareerStatsBar()
	end

	-- 3. Cập nhật Bỏ Phiếu Độ Khó (Ca Thường / Ca Tăng Ca Nightmare)
	if typeof(data.DifficultyVotes) == "table" then
		local votesTbl = data.DifficultyVotes :: { [string]: unknown }
		local vNorm = tonumber(votesTbl.Normal) or 0
		local vNight = tonumber(votesTbl.Nightmare) or 0
		local selected = tostring(votesTbl.SelectedMode or "Normal")
		latestVoteSelected = selected
		local myVote = votesTbl.MyVote
		voteStatusLabel.Text = string.format(
			L("VoteStatusFmt"),
			vNorm,
			vNight,
			if selected == "Nightmare" then L("VoteLeadNightmare") else L("VoteLeadNormal")
		)
		btnDifficulty.Text = if selected == "Nightmare" then L("BtnVoteNightmare") else L("BtnVoteNormal")
		btnDifficulty.BackgroundColor3 = if selected == "Nightmare"
			then Color3.fromRGB(165, 42, 52)
			else Color3.fromRGB(78, 56, 88)

		btnVoteNormal.BackgroundColor3 = if myVote == "Normal"
			then Color3.fromRGB(45, 145, 185)
			else Color3.fromRGB(36, 92, 118)
		btnVoteNightmare.BackgroundColor3 = if myVote == "Nightmare"
			then Color3.fromRGB(205, 45, 55)
			else Color3.fromRGB(140, 36, 46)
	end
end

renderProgressionFn = renderProgressionData

RemotesInit.GetEvent("ProgressionSync").OnClientEvent:Connect(function(rawData: unknown)
	if typeof(rawData) ~= "table" then
		return
	end
	local data = rawData :: { [string]: unknown }
	latestProgressionData = data
	renderProgressionData(data)
end)

RemotesInit.GetEvent("ShiftStateUpdate").OnClientEvent:Connect(function(snap: { [string]: unknown })
	if not profileLoaded then
		profileLoaded = true
		if not titleDismissed then
			refreshTitleTexts()
		end
	end
	local rawClockText = tostring(snap.ClockText or "00:00 AM")
	local clockText = rawClockText
	if rawClockText == "NGHỈ GIỮA CA" then
		clockText = L("ClockIntermission")
	elseif rawClockText == "SẢNH NHẬN CA" then
		clockText = L("ClockLobby")
	end
	local zoneIdStr = tostring(snap.CurrentZoneId or "")
	latestCurrentZoneId = zoneIdStr
	local zoneName = if #zoneIdStr > 0
		then LocaleConfig.ZoneName(currentLang, zoneIdStr, tostring(snap.CurrentZoneName or ""))
		else L("ZoneOutside")
	local tasksDone = tonumber(snap.TasksDone) or 0
	local tasksRequired = tonumber(snap.TasksRequired) or 10
	local activeAnomalies = tonumber(snap.ActiveAnomalies) or 0
	local maxAnomalies = tonumber(snap.MaxAnomalies) or 3
	local isBlackout = snap.IsBlackout == true
	local blackoutElapsed = tonumber(snap.BlackoutElapsed) or 0
	local anyStaffKnockedOut = snap.AnyStaffKnockedOut == true
	local teamWipeElapsed = tonumber(snap.TeamWipeElapsed) or 0
	local isNightmare = snap.IsNightmare == true
	local mutatorId = tostring(snap.MutatorId or "")
	local mutatorTitle = if #mutatorId > 0
		then LocaleConfig.MutatorTitle(currentLang, mutatorId)
		else tostring(snap.MutatorTitle or "")
	local isShiftRunning = if typeof(snap.ShiftActive) == "boolean"
		then snap.ShiftActive
		else (rawClockText ~= "NGHỈ GIỮA CA")

	-- Hiển thị thanh trạng thái Ngất hoặc Đếm ngược Toàn Đội Gục Ngã (8s)
	if isShiftRunning and teamWipeElapsed > 0 then
		local remainWipe = math.max(1, math.ceil(GameConfig.TEAM_WIPE_GRACE_SECONDS - teamWipeElapsed))
		koStatusBanner.Text = string.format(L("TeamWipeCountdownFmt"), remainWipe)
		koStatusBanner.BackgroundColor3 = Color3.fromRGB(175, 20, 26)
		koStatusBanner.Visible = true
	elseif localPlayer:GetAttribute("IsKnockedOut") == true then
		koStatusBanner.Text = L("KnockedOutStatus")
		koStatusBanner.BackgroundColor3 = Color3.fromRGB(128, 24, 30)
		koStatusBanner.Visible = true
	elseif koStatusBanner.Visible then
		koStatusBanner.Visible = false
	end

	-- Hiển thị nhãn Friend Boost (+10%..+30%) & Biến Số Đêm (Shift Mutator)
	local friendPctRaw = localPlayer:GetAttribute("FriendBonusPct")
	local friendPct = if typeof(friendPctRaw) == "number" then math.floor(friendPctRaw) else 0
	local boostLines: { string } = {}
	if friendPct > 0 then
		table.insert(boostLines, string.format(L("FriendBoostFmt"), friendPct))
	end
	if #mutatorTitle > 0 then
		table.insert(boostLines, L("MutatorPrefix") .. mutatorTitle)
	end
	if #boostLines > 0 then
		shiftBoostBadge.Text = table.concat(boostLines, "\n")
		shiftBoostBadge.Visible = true
	elseif shiftBoostBadge.Visible then
		shiftBoostBadge.Visible = false
	end

	-- Tự ẩn thẻ tổng kết ca khi ca 12:00 AM mới bắt đầu
	if isShiftRunning and not prevShiftRunning then
		summaryCard.Visible = false
	end
	prevShiftRunning = isShiftRunning

	-- Ghi nhận mốc bắt đầu ca trực đầu tiên cho hiệu ứng Highlight FTUE 45s
	if isShiftRunning then
		if firstShiftStartClock == nil and not firstShiftGuideDone then
			firstShiftStartClock = os.clock()
		end
	elseif firstShiftStartClock ~= nil then
		firstShiftGuideDone = true
	end

	-- Kích hoạt nhấp nháy viền nút BÁO CÁO DỊ THƯỜNG [R] trong 6s ở lần đầu có Dị thường
	if not hasTriggeredFirstAnomalyCue and activeAnomalies >= 1 then
		hasTriggeredFirstAnomalyCue = true
		reportPulseEndClock = os.clock() + FTUE_REPORT_PULSE_DURATION
		reportPulseStroke.Enabled = true
	end

	-- Kích hoạt nhãn chỉ hướng Tủ Sắt & Cầu Dao trong 5s đầu khi Sập Cầu Dao
	latestIsBlackout = isBlackout
	latestIsIntermission = not isShiftRunning
	WaypointController.update(currentLang, latestIsBlackout, latestIsIntermission, lowSpecVal)
	if isBlackout and not prevIsBlackout then
		blackoutWaypointEndClock = os.clock() + BLACKOUT_WAYPOINT_DURATION
	elseif not isBlackout then
		blackoutWaypointEndClock = 0
	end
	prevIsBlackout = isBlackout

	local modePrefix = if isNightmare then L("NightmareTag") else ""
	clockAndZoneLabel.Text = string.format("%sREC ● %s  |  %s: %s", modePrefix, clockText, L("LocPrefix"), zoneName)
	clockAndZoneLabel.TextColor3 = if isNightmare
		then Color3.fromRGB(255, 155, 130)
		else Color3.fromRGB(130, 245, 175)
	kpiLabel.Text = string.format(L("KpiLabelFmt"), tasksDone, tasksRequired)

	-- Nút Cứu Viện Khẩn Cấp Theo Ngữ Cảnh (tự ẩn khi an toàn)
	local showQuickPower = isBlackout and blackoutElapsed >= 15
	if btnQuickPower.Visible ~= showQuickPower then
		btnQuickPower.Visible = showQuickPower
	end
	local showQuickRevive = anyStaffKnockedOut
		and (localPlayer:GetAttribute("IsKnockedOut") == true or teamWipeElapsed > 0 or isBlackout)
	if btnQuickRevive.Visible ~= showQuickRevive then
		btnQuickRevive.Visible = showQuickRevive
	end

	if isBlackout then
		anomalyThreatLabel.Text = L("ThreatBlackout")
		anomalyThreatLabel.TextColor3 = Color3.fromRGB(255, 70, 70)
		if hudFlashEndClock == 0 then
			topStroke.Color = Color3.fromRGB(235, 45, 45)
		end
	else
		anomalyThreatLabel.Text = string.format(L("ThreatNormalFmt"), activeAnomalies, maxAnomalies)
		anomalyThreatLabel.TextColor3 = if activeAnomalies >= 2
			then Color3.fromRGB(255, 110, 85)
			else Color3.fromRGB(255, 205, 95)
		if hudFlashEndClock == 0 then
			topStroke.Color = Color3.fromRGB(65, 165, 115)
		end
	end

	if ownsEMF then
		if typeof(snap.EMFDistance) == "number" then
			local d = math.floor(snap.EMFDistance)
			emfBadge.Text = string.format(L("EmfSignalFmt"), d)
			emfBadge.TextColor3 = if d <= 12
				then Color3.fromRGB(255, 75, 75)
				else Color3.fromRGB(255, 215, 85)
		else
			emfBadge.Text = L("EmfSafe")
			emfBadge.TextColor3 = Color3.fromRGB(115, 240, 155)
		end
	end
end)

RemotesInit.GetEvent("ShiftAlertBanner").OnClientEvent:Connect(function(msg: unknown, color: Color3?)
	alertSeq += 1
	local cur = alertSeq
	local renderedText = ""
	if typeof(msg) == "table" then
		local msgTbl = msg :: { [string]: unknown }
		if typeof(msgTbl.Key) == "string" then
			local msgArgs: { unknown }? = if typeof(msgTbl.Args) == "table" then (msgTbl.Args :: { unknown }) else nil
			renderedText = LocaleConfig.FormatBanner(currentLang, msgTbl.Key, msgArgs)
			if msgTbl.Key == "AnomalyCleared" or msgTbl.Key == "AnomalyMilestone" then
				hudFlashColor = Color3.fromRGB(95, 248, 165)
				hudFlashEndClock = os.clock() + 0.55
			elseif msgTbl.Key == "FalseReportWarn" or msgTbl.Key == "FalseReportPenalty" then
				hudFlashColor = Color3.fromRGB(255, 95, 75)
				hudFlashEndClock = os.clock() + 0.55
			elseif msgTbl.Key == "TeamPing" and msgArgs then
				local zoneArg = tostring(msgArgs[3] or "")
				if string.sub(zoneArg, 1, 6) == "@zone:" then
					local zId = string.sub(zoneArg, 7)
					local zSpec = GameConfig.ZONES[zId]
					if zSpec then
						local pu = math.clamp((zSpec.Center.X + 30) / 60, 0.08, 0.92)
						local pv = math.clamp((zSpec.Center.Z + 32) / 60, 0.08, 0.92)
						minimapPingPulse.Position = UDim2.fromScale(pu, pv)
						minimapPingPulse.BackgroundColor3 = color or Color3.fromRGB(255, 195, 70)
						minimapPingStroke.Color = color or Color3.fromRGB(255, 225, 105)
						minimapPingEndClock = os.clock() + 4.5
					end
				end
			end
		else
			renderedText = tostring(msg or "")
		end
	else
		renderedText = tostring(msg or "")
	end
	alertBanner.Visible = true
	alertBanner.Text = renderedText
	alertBanner.TextColor3 = color or Color3.fromRGB(255, 225, 120)
	task.delay(5.5, function()
		if alertSeq == cur then
			alertBanner.Visible = false
		end
	end)
end)
