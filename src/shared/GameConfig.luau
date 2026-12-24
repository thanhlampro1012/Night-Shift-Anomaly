--!strict
-- Cấu hình trung tâm cho Game 6: Ca Trực Đêm Bất Thường (Night Shift Anomaly)
-- Update 2.3 - Đêm Trực Kinh Hoàng (Nâng Tầm Mỹ Thuật 3D, Âm Thanh Đa Lớp, Thực Thể Kinh Dị & Nhịp Độ 3 Hồi)

local GameConfig = {}

GameConfig.CURRENT_UPDATE_NAME = "Update 2.3 - Đêm Trực Kinh Hoàng"

-- 1. Thời lượng và luật thắng/thua của một Ca Trực Đêm (12:00 AM -> 06:00 AM)
GameConfig.INTERMISSION_SECONDS = 10
GameConfig.REAL_SECONDS_PER_GAME_HOUR = 42 -- 6 tiếng * 42s = 4 phút 12 giây mỗi ca trực
GameConfig.TOTAL_HOURS = 6
GameConfig.TASKS_REQUIRED_PER_SHIFT = 10
GameConfig.TEAM_WIPE_GRACE_SECONDS = 8 -- Thời gian chờ hồi sinh Robux trước khi xử thua cả ca

GameConfig.ANOMALY_SPAWN_INTERVAL_MIN = 16
GameConfig.ANOMALY_SPAWN_INTERVAL_MAX = 23
GameConfig.MAX_ACTIVE_ANOMALIES_BEFORE_BLACKOUT = 3
GameConfig.FALSE_REPORTS_TO_PENALTY = 2
GameConfig.SABOTAGE_COOLDOWN_SECONDS = 15 -- Cooldown 15s giữa 2 lần thả Dị thường hù bạn theo đúng GDD

-- 1a. Sảnh Tuyển Nhân Viên & Ghép Ca 5 Người (Mặc định tắt để vào trực ngay; bật true khi mở Lobby 20 người)
GameConfig.ENABLE_LOBBY_QUEUE = false
GameConfig.SHIFT_PLACE_ID = 0 -- Điền PlaceId phòng siêu thị 5 người khi triển khai đa phòng trên Roblox LIVE

export type QueueDoorSpec = {
	Name: string,
	DisplayName: string,
	Position: Vector3,
	AccentColor: Color3,
}

GameConfig.LOBBY_QUEUE = {
	MaxPlayersPerDoor = 5,
	CountdownSeconds = 15,
	FullCountdownSeconds = 3,
	PadSize = Vector3.new(10, 0.4, 8),
	ParkingSpawnPosition = Vector3.new(0, -0.2, 56),
	Doors = {
		{
			Name = "ShiftDoor_1",
			DisplayName = "CỬA NHẬN CA #1",
			Position = Vector3.new(-12, -0.3, 42),
			AccentColor = Color3.fromRGB(55, 210, 140),
		},
		{
			Name = "ShiftDoor_2",
			DisplayName = "CỬA NHẬN CA #2",
			Position = Vector3.new(12, -0.3, 42),
			AccentColor = Color3.fromRGB(70, 180, 245),
		},
	} :: { QueueDoorSpec },
}

-- 1b. Tự động co giãn chỉ tiêu KPI và nhịp sinh Dị thường theo quy mô ca trực (1–5 nhân viên)
export type ShiftScalingSpec = {
	Key: string,
	ModeLabel: string,
	ModeLabelEN: string,
	TasksRequired: number,
	AnomalySpawnMin: number,
	AnomalySpawnMax: number,
}

GameConfig.SHIFT_SCALING = {
	Solo = {
		Key = "Solo",
		ModeLabel = "Solo 1 NV",
		ModeLabelEN = "Solo (1 Staff)",
		TasksRequired = 7,
		AnomalySpawnMin = GameConfig.ANOMALY_SPAWN_INTERVAL_MIN + 3, -- 19s
		AnomalySpawnMax = GameConfig.ANOMALY_SPAWN_INTERVAL_MAX + 3, -- 26s
	},
	Standard = {
		Key = "Standard",
		ModeLabel = "Tổ Đội 2-3 NV",
		ModeLabelEN = "Squad (2-3 Staff)",
		TasksRequired = GameConfig.TASKS_REQUIRED_PER_SHIFT, -- 10
		AnomalySpawnMin = GameConfig.ANOMALY_SPAWN_INTERVAL_MIN, -- 16s
		AnomalySpawnMax = GameConfig.ANOMALY_SPAWN_INTERVAL_MAX, -- 23s
	},
	Crowded = {
		Key = "Crowded",
		ModeLabel = "Đông Người 4-5 NV",
		ModeLabelEN = "Full Crew (4-5 Staff)",
		TasksRequired = 14,
		AnomalySpawnMin = 13,
		AnomalySpawnMax = 19,
	},
} :: { [string]: ShiftScalingSpec }

function GameConfig.GetShiftScaling(staffCount: number): ShiftScalingSpec
	if staffCount <= 1 then
		return GameConfig.SHIFT_SCALING.Solo
	elseif staffCount >= 4 then
		return GameConfig.SHIFT_SCALING.Crowded
	else
		return GameConfig.SHIFT_SCALING.Standard
	end
end

-- 2. Phần thưởng Lương Đêm & Thẻ Tổng Kết Ca Trực (MVP)
GameConfig.SHIFT_SUMMARY_DISPLAY_SECONDS = 8

GameConfig.REWARDS = {
	TaskCompletedPay = 15,
	AnomalyClearedPay = 35,
	TeammateRevivePay = 10,
	ShiftSurvivedPay = 120,
	KpiBonusPay = 60,
	FlawlessGridBonusPay = 30,
	MvpBonusPay = 25,
}

GameConfig.CONTRIBUTION_WEIGHTS = {
	Task = 10,
	Anomaly = 25,
	Revive = 15,
}

export type GiftcodeSpec = {
	Code: string,
	RewardPay: number,
	RewardSabotageCharges: number,
	RewardDescription: string,
	RewardDescriptionEN: string,
}

GameConfig.GIFTCODES = {
	MART247 = {
		Code = "MART247",
		RewardPay = 80,
		RewardSabotageCharges = 0,
		RewardDescription = "+80 Lương Đêm",
		RewardDescriptionEN = "+80 Night Pay",
	},
	ANOMALYHUNTER = {
		Code = "ANOMALYHUNTER",
		RewardPay = 0,
		RewardSabotageCharges = 1,
		RewardDescription = "+1 Lượt Tạo Dị Thường Hù Bạn Bè",
		RewardDescriptionEN = "+1 Anomaly Prank Charge [G]",
	},
	UPDATE11 = {
		Code = "UPDATE11",
		RewardPay = 75,
		RewardSabotageCharges = 0,
		RewardDescription = "+75 Lương Đêm (Quà Update)",
		RewardDescriptionEN = "+75 Night Pay (Update Gift)",
	},
} :: { [string]: GiftcodeSpec }

-- 3. Phân vùng 5 Khu vực phủ kín 100% mặt sàn Siêu Thị 60x60 (X: [-30, +30], Z: [-32, +28]) — Không còn điểm mù!
export type ZoneSpec = {
	Id: string,
	DisplayName: string,
	Center: Vector3,
	Size: Vector3,
}

GameConfig.ZONES = {
	QuayThuNgan = {
		Id = "QuayThuNgan",
		DisplayName = "Quầy Thu Ngân",
		Center = Vector3.new(-20.5, 3, 8),
		Size = Vector3.new(19, 12, 40), -- Phủ X: [-30, -11], Z: [-12, +28]
	},
	KeHangA = {
		Id = "KeHangA",
		DisplayName = "Kệ Hàng A & Cửa Kính",
		Center = Vector3.new(-2.5, 3, 8),
		Size = Vector3.new(17, 12, 40), -- Phủ X: [-11, +6], Z: [-12, +28] (Bao trọn Kệ A & Cửa kính mặt tiền!)
	},
	KeHangB = {
		Id = "KeHangB",
		DisplayName = "Kệ Hàng B (Đồ Khô)",
		Center = Vector3.new(18.0, 3, 8),
		Size = Vector3.new(24, 12, 40), -- Phủ X: [+6, +30], Z: [-12, +28]
	},
	KhoLanh = {
		Id = "KhoLanh",
		DisplayName = "Kho Lạnh Lưu Trữ",
		Center = Vector3.new(-14.0, 3, -22),
		Size = Vector3.new(32, 12, 20), -- Phủ X: [-30, +2], Z: [-32, -12]
	},
	HanhLangWC = {
		Id = "HanhLangWC",
		DisplayName = "Hành Lang WC & Cầu Dao",
		Center = Vector3.new(16.0, 3, -22),
		Size = Vector3.new(28, 12, 20), -- Phủ X: [+2, +30], Z: [-32, -12]
	},
} :: { [string]: ZoneSpec }

-- 4. Danh sách 40 Kịch Bản Dị Thường 3D chạy thật (8 kịch bản mỗi khu vực + Tọa độ tâm FocalPos cho Máy đo EMF)
export type AnomalySpec = {
	Id: string,
	ZoneId: string,
	Title: string,
	TitleEN: string,
	FocalPos: Vector3,
}

GameConfig.ANOMALIES = {
	-- Khu 1: Quầy Thu Ngân (8)
	{
		Id = "PosterEyesRed",
		ZoneId = "QuayThuNgan",
		Title = "Poster Đổi Màu Đỏ Liếc Mắt",
		TitleEN = "Red Staring Eyes Poster",
		FocalPos = Vector3.new(-28.6, 6.2, 8),
	},
	{
		Id = "UpsideDownSign",
		ZoneId = "QuayThuNgan",
		Title = "Biển Hiệu 24/7 Lật Nghiêng Tím",
		TitleEN = "Tilted Purple 24/7 Counter Sign",
		FocalPos = Vector3.new(-28.6, 8.5, 17),
	},
	{
		Id = "GiantCashRegister",
		ZoneId = "QuayThuNgan",
		Title = "Máy Tính Tiền Phình Khổng Lồ",
		TitleEN = "Oversized Cash Register",
		FocalPos = Vector3.new(-16, 4.4, 17),
	},
	{
		Id = "WhisperingRadio",
		ZoneId = "QuayThuNgan",
		Title = "Đài Radio Nhiễu Sóng Đỏ",
		TitleEN = "Glowing Red Whispering Radio",
		FocalPos = Vector3.new(-21.5, 4.1, 17),
	},
	{
		Id = "CursedPriceTag999",
		ZoneId = "QuayThuNgan",
		Title = "Bảng Giá Khuyến Mãi Hóa Đỏ 999,999",
		TitleEN = "Cursed Red 999,999 Price Board",
		FocalPos = Vector3.new(-19.8, 2.2, 15.2),
	},
	{
		Id = "CashierMonitorRedAlert",
		ZoneId = "QuayThuNgan",
		Title = "Màn Hình Quầy Thu Ngân Báo Đỏ Nhấp Nháy",
		TitleEN = "Flashing Red Cashier Alert Monitor",
		FocalPos = Vector3.new(-13.85, 4.4, 17.55),
	},
	{
		Id = "FloatingCashierStool",
		ZoneId = "QuayThuNgan",
		Title = "Ghế Thu Ngân Lật Ngược Bay Lơ Lửng",
		TitleEN = "Levitating Inverted Cashier Stool",
		FocalPos = Vector3.new(-19.2, 4.0, 20.6),
	},
	{
		Id = "CursedNightRulesBoard",
		ZoneId = "QuayThuNgan",
		Title = "Bảng Nội Quy Ca Đêm Đổi Chữ Cảnh Báo Đỏ",
		TitleEN = "Altered Red Night-Shift Rules Board",
		FocalPos = Vector3.new(-28.3, 6.2, -2.5),
	},

	-- Khu 2: Kệ Hàng A & Cửa Kính Mặt Tiền (8)
	{
		Id = "ExtraCreepyDrink",
		ZoneId = "KeHangA",
		Title = "Chai Chất Lỏng Đen Phát Sáng",
		TitleEN = "Glowing Black Mystery Bottle",
		FocalPos = Vector3.new(-6, 4.2, -2),
	},
	{
		Id = "ShadowlessCustomer",
		ZoneId = "KeHangA",
		Title = "Bóng Người Đứng Ngoài Cửa Kính",
		TitleEN = "Shadow Figure Outside Front Glass",
		FocalPos = Vector3.new(-3.5, 4.4, 27.5),
	},
	{
		Id = "BrickedFrontExit",
		ZoneId = "KeHangA",
		Title = "Cửa Kính Bị Bít Kín Bằng Tường Gạch",
		TitleEN = "Bricked-Over Front Glass Exit",
		FocalPos = Vector3.new(0, 5.5, 27.2),
	},
	{
		Id = "InvertedDrinkRow",
		ZoneId = "KeHangA",
		Title = "Toàn Bộ Lon Nước Kệ A Đảo Ngược Đỏ",
		TitleEN = "Upside-Down Red Aisle A Drinks",
		FocalPos = Vector3.new(-6, 4.2, 3),
	},
	{
		Id = "EmptyDrinkShelves",
		ZoneId = "KeHangA",
		Title = "Toàn Bộ Khay Nước Kệ A Biến Mất Trống Trơn",
		TitleEN = "Vanished Aisle A Drink Trays",
		FocalPos = Vector3.new(-4.8, 4.2, -1),
	},
	{
		Id = "SecondGlassShadow",
		ZoneId = "KeHangA",
		Title = "Bóng Khách Hàng Thứ Hai Góc Kính Phải",
		TitleEN = "Second Window Shadow on Right Glass",
		FocalPos = Vector3.new(4.2, 4.3, 27.2),
	},
	{
		Id = "CrookedAisleASign",
		ZoneId = "KeHangA",
		Title = "Biển Sàn Ướt Lối Kệ A Kéo Dài Hóa Đỏ",
		TitleEN = "Stretched Red Wet-Floor Cone",
		FocalPos = Vector3.new(-4.8, 1.6, 11.5),
	},
	{
		Id = "BloodyGlassHandprints",
		ZoneId = "KeHangA",
		Title = "Dấu Tay Đỏ Áp Kín Mặt Kính Cửa Ra Vào",
		TitleEN = "Crimson Handprints Across Front Glass",
		FocalPos = Vector3.new(-2.5, 5.2, 27.2),
	},

	-- Khu 3: Kệ Hàng B (8)
	{
		Id = "MannequinHeadTurn",
		ZoneId = "KeHangB",
		Title = "Ma-nơ-canh Ngoảnh Đầu Đỏ",
		TitleEN = "Twisted Red-Head Mannequin",
		FocalPos = Vector3.new(23, 5.3, 13),
	},
	{
		Id = "DuplicateMannequin",
		ZoneId = "KeHangB",
		Title = "Xuất Hiện Ma-nơ-canh Bản Sao",
		TitleEN = "Duplicate Shadow Mannequin",
		FocalPos = Vector3.new(19, 3.0, 3),
	},
	{
		Id = "WallClockBackwards",
		ZoneId = "KeHangB",
		Title = "Đồng Hồ Treo Tường Quay Ngược Tím",
		TitleEN = "Backwards-Spinning Purple Wall Clock",
		FocalPos = Vector3.new(28.6, 8.2, 4),
	},
	{
		Id = "GiantMannequin",
		ZoneId = "KeHangB",
		Title = "Ma-nơ-canh Cao Vọt Chạm Trần Nhà",
		TitleEN = "Ceiling-High Stretched Mannequin",
		FocalPos = Vector3.new(23, 6.0, 13),
	},
	{
		Id = "MannequinTPoseArms",
		ZoneId = "KeHangB",
		Title = "Ma-nơ-canh Giơ Ngang Hai Cánh Tay",
		TitleEN = "T-Posing Outstretched Mannequin",
		FocalPos = Vector3.new(23, 3.8, 13),
	},
	{
		Id = "CerealBoxTower",
		ZoneId = "KeHangB",
		Title = "Hộp Ngũ Cốc Kệ B Xếp Thành Tháp Cao Chạm Trần",
		TitleEN = "Impossible Cereal Box Tower",
		FocalPos = Vector3.new(14, 8.8, 11.2),
	},
	{
		Id = "InvertedAisleBPoster",
		ZoneId = "KeHangB",
		Title = "Poster Quảng Cáo Kệ B Lật Ngược Đỏ",
		TitleEN = "Upside-Down Red Aisle B Poster",
		FocalPos = Vector3.new(28.4, 6.2, 17.5),
	},
	{
		Id = "LevitatingStockCart",
		ZoneId = "KeHangB",
		Title = "Xe Đẩy Kiểm Kho Lật Úp Bay Giữa Lối Đi",
		TitleEN = "Levitating Inverted Stock Cart",
		FocalPos = Vector3.new(25.6, 4.5, -5.5),
	},

	-- Khu 4: Kho Lạnh Lưu Trữ (8)
	{
		Id = "FloatingBoxes",
		ZoneId = "KhoLanh",
		Title = "Thùng Hàng Kho Lạnh Bay Lơ Lửng",
		TitleEN = "Floating Cold-Storage Crates",
		FocalPos = Vector3.new(-4.6, 5.5, -21),
	},
	{
		Id = "FlickeringFreezer",
		ZoneId = "KhoLanh",
		Title = "Tủ Đông Bung Cửa Phát Băng Tím",
		TitleEN = "Glowing Violet Open Freezer",
		FocalPos = Vector3.new(-21, 3.8, -26.5),
	},
	{
		Id = "BlackCeilingIcicles",
		ZoneId = "KhoLanh",
		Title = "Nhũ Băng Đen Mọc Rỉ Từ Trần Kho Lạnh",
		TitleEN = "Black Ceiling Icicles in Cold Room",
		FocalPos = Vector3.new(-13, 10.5, -22),
	},
	{
		Id = "SecurityCamRedSpin",
		ZoneId = "KhoLanh",
		Title = "Camera Kho Lạnh Đỏ Quạch Chĩa Xuống Sàn",
		TitleEN = "Red Downward-Staring Security Cam",
		FocalPos = Vector3.new(-27.5, 11.8, -15),
	},
	{
		Id = "BlackFloorMistPool",
		ZoneId = "KhoLanh",
		Title = "Vệt Sương Đen Loang Trên Sàn Kho Lạnh",
		TitleEN = "Spreading Black Floor Mist Pool",
		FocalPos = Vector3.new(-15.5, 0.6, -20.5),
	},
	{
		Id = "SpinningColdBoxes",
		ZoneId = "KhoLanh",
		Title = "Thùng Hàng Kho Lạnh Tự Xoay Tròn Chậm",
		TitleEN = "Self-Spinning Cold-Room Crates",
		FocalPos = Vector3.new(-4.6, 1.8, -21),
	},
	{
		Id = "FrozenThermometerAlert",
		ZoneId = "KhoLanh",
		Title = "Nhiệt Kế Kho Lạnh Tụt -99°C Phát Đỏ",
		TitleEN = "-99°C Red Thermometer Warning",
		FocalPos = Vector3.new(-28.2, 6.4, -22.5),
	},
	{
		Id = "OverdriveRedColdVent",
		ZoneId = "KhoLanh",
		Title = "Quạt Thông Gió Kho Lạnh Quay Cuồng Đỏ Rực",
		TitleEN = "Overdrive Red Exhaust Fan",
		FocalPos = Vector3.new(-8.5, 8.4, -30.2),
	},

	-- Khu 5: Hành Lang WC & Cầu Dao (8)
	{
		Id = "BloodFootprints",
		ZoneId = "HanhLangWC",
		Title = "Dấu Chân Đỏ Dọc Hành Lang",
		TitleEN = "Crimson Footprints Down Hallway",
		FocalPos = Vector3.new(15, 0.5, -21),
	},
	{
		Id = "CeilingDistortion",
		ZoneId = "HanhLangWC",
		Title = "Đèn Hành Lang Hóa Đỏ Máu",
		TitleEN = "Blood-Red Hallway Ceiling Lamp",
		FocalPos = Vector3.new(16, 12.5, -22),
	},
	{
		Id = "StandingFloatingMop",
		ZoneId = "HanhLangWC",
		Title = "Cây Lau Nhà Tự Dựng Lơ Lửng Giữa Sàn",
		TitleEN = "Self-Standing Floating Hallway Mop",
		FocalPos = Vector3.new(21, 3.2, -19),
	},
	{
		Id = "HauntedMirrorShadow",
		ZoneId = "HanhLangWC",
		Title = "Gương Hành Lang Hiện Bóng Khuôn Mặt Trắng",
		TitleEN = "Pale Ghost Face in Hallway Mirror",
		FocalPos = Vector3.new(28.7, 5.8, -21),
	},
	{
		Id = "PhantomBackDoor",
		ZoneId = "HanhLangWC",
		Title = "Cánh Cửa Giả Mọc Cuối Hành Lang WC",
		TitleEN = "Phantom Door on Back Hallway Wall",
		FocalPos = Vector3.new(19.4, 4.2, -29.8),
	},
	{
		Id = "PurpleFuseIndicator",
		ZoneId = "HanhLangWC",
		Title = "Đèn Báo Trên Cầu Dao Điện Đổi Màu Tím",
		TitleEN = "Purple Fuse-Box Indicator Light",
		FocalPos = Vector3.new(23.5, 6.5, -29.5),
	},
	{
		Id = "HallwayWallScratchMarks",
		ZoneId = "HanhLangWC",
		Title = "Vết Cào Đỏ Sẫm Trên Tường Hành Lang",
		TitleEN = "Deep Red Claw Marks on Hallway Wall",
		FocalPos = Vector3.new(3.2, 5.0, -20.3),
	},
	{
		Id = "GiantInvertedExtinguisher",
		ZoneId = "HanhLangWC",
		Title = "Bình Chữa Cháy Hành Lang Phình To Đảo Ngược Tím",
		TitleEN = "Giant Inverted Purple Extinguisher",
		FocalPos = Vector3.new(3.2, 3.0, -14.8),
	},
} :: { AnomalySpec }

-- 5. Thông số Thực Thể Săn Đuổi khi Sập Cầu Dao (Blackout Hunt) & Chế độ Ca Tăng Ca (Nightmare)
GameConfig.STALKER = {
	DisplayName = "Thực Thể Ca Đêm",
	SoloMoveSpeed = 15.6, -- Cân bằng công bằng cho tân thủ Solo F2P (WalkSpeed 16.0) vẫn lách kệ thoát được
	MoveSpeed = 17.5,
	NightmareMoveSpeed = 20.0,
	SpawnTelegraphSeconds = 1.2, -- 1.2s gầm xuất hiện giúp người chơi gần cửa chính kịp phản xạ chạy trốn
	AttackRange = 4.6,
	AttackDamage = 55,
	NightmareAttackDamage = 65,
	AttackCooldown = 1.2,
}

export type DifficultyModeSpec = {
	Id: string,
	DisplayName: string,
	DisplayNameEN: string,
	PayMultiplier: number,
	AnomalyIntervalDelta: number,
	MidShiftScareChance: number,
}

GameConfig.DIFFICULTY_MODES = {
	Normal = {
		Id = "Normal",
		DisplayName = "Ca Thường",
		DisplayNameEN = "Normal Shift",
		PayMultiplier = 1.0,
		AnomalyIntervalDelta = 0,
		MidShiftScareChance = 0.45,
	},
	Nightmare = {
		Id = "Nightmare",
		DisplayName = "Ca Tăng Ca (x1.5 Lương)",
		DisplayNameEN = "Nightmare (x1.5 Pay)",
		PayMultiplier = 1.5,
		AnomalyIntervalDelta = -3,
		MidShiftScareChance = 1.0,
	},
} :: { [string]: DifficultyModeSpec }

-- 6. Bảng Âm Thanh 3D & Tâm Lý trong Siêu Thị
GameConfig.SOUNDS = {
	FluorescentHum = "rbxassetid://9114223996",
	AnomalyCleared = "rbxassetid://9119713951",
	FalseReportBuzz = "rbxassetid://9114224721",
	BlackoutSlam = "rbxassetid://9114221580",
	PowerRestored = "rbxassetid://9114488653",
	DoorChime3AM = "rbxassetid://9119713951",
	HeartbeatPulse = "rbxassetid://9114221580",
	EmfBeep = "rbxassetid://9114224721",
	FlashlightClick = "rbxassetid://9114224721",
	StalkerAmbient = "rbxassetid://9114223996",
}

-- 6b. Mốc Thưởng Sổ Tay Sưu Tập Dị Thường (Anomaly Index 0/40)
export type IndexMilestoneSpec = {
	Id: string,
	RequiredCount: number,
	RewardPay: number,
	RewardTitle: string,
	RewardTitleEN: string,
}

GameConfig.ANOMALY_INDEX_MILESTONES = {
	{
		Id = "10",
		RequiredCount = 10,
		RewardPay = 100,
		RewardTitle = "Trinh Sát Ca Đêm (10/40)",
		RewardTitleEN = "Night Shift Scout (10/40)",
	},
	{
		Id = "25",
		RequiredCount = 25,
		RewardPay = 250,
		RewardTitle = "Chuyên Gia Dị Thường (25/40)",
		RewardTitleEN = "Anomaly Specialist (25/40)",
	},
	{
		Id = "40",
		RequiredCount = 40,
		RewardPay = 500,
		RewardTitle = "Huyền Thoại 40/40 [HUYỀN THOẠI]",
		RewardTitleEN = "40/40 Legend [LEGEND]",
	},
} :: { IndexMilestoneSpec }

-- 6b2. Nhãn Song Ngữ Cho 5 Điểm Việc Vặt KPI (Dùng chung cho TaskManager & bộ dịch ProximityPrompt phía Client)
GameConfig.TASK_LABELS = {
	Task_ScanCounter = { VI = "Kiểm Tra Hóa Đơn Quầy", EN = "Scan Counter Receipts" },
	Task_RestockDrinks = { VI = "Xếp Lại Lon Nước Kệ A", EN = "Restock Aisle A Drinks" },
	Task_RestockDryFood = { VI = "Bổ Sung Hàng Khô Kệ B", EN = "Restock Aisle B Dry Goods" },
	Task_CountColdBoxes = { VI = "Kiểm Kê Kho Lạnh", EN = "Audit Cold Room Crates" },
	Task_MopHallway = { VI = "Lau Sạch Nền Hành Lang", EN = "Mop WC Hallway Floor" },
} :: { [string]: { VI: string, EN: string } }

-- 6c. Chuỗi Điểm Danh 7 Ngày (Tặng miễn phí lượt Hù Bạn Bè [G] ngày 3 & ngày 7 để kích thích trải nghiệm)
export type DailyLoginRewardSpec = {
	Day: number,
	RewardPay: number,
	RewardSabotageCharges: number,
	Label: string,
	LabelEN: string,
}

GameConfig.DAILY_LOGIN_REWARDS = {
	{ Day = 1, RewardPay = 50, RewardSabotageCharges = 0, Label = "+50 Lương", LabelEN = "+50 Pay" },
	{ Day = 2, RewardPay = 75, RewardSabotageCharges = 0, Label = "+75 Lương", LabelEN = "+75 Pay" },
	{ Day = 3, RewardPay = 0, RewardSabotageCharges = 1, Label = "+1 Hù Bạn [G]", LabelEN = "+1 Prank [G]" },
	{ Day = 4, RewardPay = 100, RewardSabotageCharges = 0, Label = "+100 Lương", LabelEN = "+100 Pay" },
	{ Day = 5, RewardPay = 125, RewardSabotageCharges = 0, Label = "+125 Lương", LabelEN = "+125 Pay" },
	{ Day = 6, RewardPay = 150, RewardSabotageCharges = 0, Label = "+150 Lương", LabelEN = "+150 Pay" },
	{ Day = 7, RewardPay = 200, RewardSabotageCharges = 1, Label = "+200 & +1 [G]", LabelEN = "+200 & +1 [G]" },
} :: { DailyLoginRewardSpec }

-- 6d. 3 Nhiệm Vụ Ngày (Tự làm mới mỗi ngày UTC)
export type DailyQuestSpec = {
	Id: string,
	Title: string,
	TitleEN: string,
	Target: number,
	RewardPay: number,
	RewardSabotageCharges: number,
	RewardText: string,
	RewardTextEN: string,
}

GameConfig.DAILY_QUESTS = {
	{
		Id = "DailyKPI",
		Title = "Hoàn thành 5 nhiệm vụ KPI",
		TitleEN = "Complete 5 Shift Tasks",
		Target = 5,
		RewardPay = 60,
		RewardSabotageCharges = 0,
		RewardText = "+60 Lương Đêm",
		RewardTextEN = "+60 Night Pay",
	},
	{
		Id = "DailyAnomaly",
		Title = "Phát hiện đúng 3 Dị thường",
		TitleEN = "Clear 3 Anomalies",
		Target = 3,
		RewardPay = 90,
		RewardSabotageCharges = 0,
		RewardText = "+90 Lương Đêm",
		RewardTextEN = "+90 Night Pay",
	},
	{
		Id = "DailySurvive",
		Title = "Sống sót 1 ca đến 06:00 AM",
		TitleEN = "Survive 1 Shift to 06:00 AM",
		Target = 1,
		RewardPay = 50,
		RewardSabotageCharges = 1,
		RewardText = "+50 Lương & +1 Hù Bạn [G]",
		RewardTextEN = "+50 Pay & +1 Prank [G]",
	},
} :: { DailyQuestSpec }


-- 6e. Góc quay 5 Camera CCTV An Ninh cho Màn Hình Quầy Thu Ngân
export type CctvCameraSpec = {
	Code: string,
	ZoneId: string,
	ZoneName: string,
	Position: Vector3,
	LookAt: Vector3,
}

GameConfig.CCTV_CAMERAS = {
	{
		Code = "CAM 01",
		ZoneId = "QuayThuNgan",
		ZoneName = "Quầy Thu Ngân",
		Position = Vector3.new(-12.5, 11.6, 5.0),
		LookAt = Vector3.new(-21.5, 4.5, 16.5),
	},
	{
		Code = "CAM 02",
		ZoneId = "KeHangA",
		ZoneName = "Kệ Hàng A & Cửa Kính",
		Position = Vector3.new(-10.2, 11.6, 25.2),
		LookAt = Vector3.new(-3.0, 4.0, 2.0),
	},
	{
		Code = "CAM 03",
		ZoneId = "KeHangB",
		ZoneName = "Kệ Hàng B (Đồ Khô)",
		Position = Vector3.new(27.5, 11.6, 24.5),
		LookAt = Vector3.new(17.5, 4.2, 4.0),
	},
	{
		Code = "CAM 04",
		ZoneId = "KhoLanh",
		ZoneName = "Kho Lạnh Lưu Trữ",
		Position = Vector3.new(-1.5, 11.5, -14.2),
		LookAt = Vector3.new(-18.5, 4.2, -25.0),
	},
	{
		Code = "CAM 05",
		ZoneId = "HanhLangWC",
		ZoneName = "Hành Lang WC & Cầu Dao",
		Position = Vector3.new(5.5, 11.5, -14.2),
		LookAt = Vector3.new(21.5, 4.5, -26.5),
	},
} :: { CctvCameraSpec }

-- 6f. Biến Số Ca Đêm Ngẫu Nhiên (Shift Mutators - 35% kích hoạt mỗi ca để mỗi lượt chơi luôn mới lạ)
export type ShiftMutatorSpec = {
	Id: string,
	Title: string,
	TitleEN: string,
	BannerDesc: string,
	PayMultiplier: number,
	ExtraTasks: number,
	FogDensity: number,
	FogColor: Color3,
	GridFlicker: boolean,
}

GameConfig.SHIFT_MUTATOR_CHANCE = 0.35

GameConfig.SHIFT_MUTATORS = {
	FreezingFog = {
		Id = "FreezingFog",
		Title = "Sương Mù Lạnh (+15% Lương)",
		TitleEN = "Freezing Fog (+15% Pay)",
		BannerDesc = "BIẾN SỐ ĐÊM: Sương Mù Đông Lạnh tràn vào siêu thị! Thưởng +15% Lương Đêm suốt ca!",
		PayMultiplier = 1.15,
		ExtraTasks = 0,
		FogDensity = 0.42,
		FogColor = Color3.fromRGB(70, 102, 128),
		GridFlicker = false,
	},
	UnstableGrid = {
		Id = "UnstableGrid",
		Title = "Điện Áp Bất Ổn (+20% Lương)",
		TitleEN = "Unstable Power Grid (+20% Pay)",
		BannerDesc = "BIẾN SỐ ĐÊM: Lưới Điện Chập Chờn khiến đèn trần nháy bất ngờ! Thưởng +20% Lương Đêm!",
		PayMultiplier = 1.20,
		ExtraTasks = 0,
		FogDensity = 0.28,
		FogColor = Color3.fromRGB(38, 44, 56),
		GridFlicker = true,
	},
	RushHourBonus = {
		Id = "RushHourBonus",
		Title = "Ca Cao Điểm (+2 KPI • +25% Lương)",
		TitleEN = "Rush Restock (+2 Tasks • +25% Pay)",
		BannerDesc = "BIẾN SỐ ĐÊM: Ca Nhập Hàng Cao Điểm (+2 KPI mục tiêu), toàn đội nhận +25% Lương Đêm!",
		PayMultiplier = 1.25,
		ExtraTasks = 2,
		FogDensity = 0.24,
		FogColor = Color3.fromRGB(48, 44, 58),
		GridFlicker = false,
	},
} :: { [string]: ShiftMutatorSpec }

-- 6g. Quick-Ping Đồng Đội 1 Chạm (Tối ưu phối hợp trên Mobile)
export type TeamPingSpec = {
	Id: string,
	OverheadText: string,
	BannerVerb: string,
	BannerVerbEN: string,
	Color: Color3,
}

GameConfig.TEAM_PINGS = {
	Anomaly = {
		Id = "Anomaly",
		OverheadText = "⚠ CÓ DỊ THƯỜNG!",
		BannerVerb = "báo có DỊ THƯỜNG tại",
		BannerVerbEN = "spotted an ANOMALY in",
		Color = Color3.fromRGB(255, 195, 70),
	},
	Help = {
		Id = "Help",
		OverheadText = "🆘 CỨU TÔI!",
		BannerVerb = "đang CẦN CỨU GẤP tại",
		BannerVerbEN = "NEEDS HELP in",
		Color = Color3.fromRGB(255, 85, 85),
	},
	Shelter = {
		Id = "Shelter",
		OverheadText = "🛡 VỀ TỦ SẮT!",
		BannerVerb = "hô cả đội CHẠY VỀ TỦ SẮT / CẦU DAO từ",
		BannerVerbEN = "calls everyone to LOCKERS / FUSE BOX from",
		Color = Color3.fromRGB(115, 225, 255),
	},
} :: { [string]: TeamPingSpec }

-- 7. Cửa hàng Nâng Cấp Vĩnh Viễn & Tiêu Hao Bằng Lương Đêm (Khép kín vòng lặp kinh tế F2P & tăng giá trị VIP x1.5!)
export type StaffUpgradeSpec = {
	Id: string,
	DisplayName: string,
	DisplayNameEN: string,
	CostPay: number,
	IsConsumable: boolean,
	Description: string,
}

GameConfig.STAFF_UPGRADES = {
	HighBeamFlashlight = {
		Id = "HighBeamFlashlight",
		DisplayName = "Đèn Pin Cao Áp (+35% Tầm Chiếu)",
		DisplayNameEN = "High-Beam Flashlight (+35% Range)",
		CostPay = 150,
		IsConsumable = false,
		Description = "Tăng vĩnh viễn tầm chiếu xa (74 studs) và độ sáng đèn pin soi góc tối.",
	},
	NightCoffeeThermos = {
		Id = "NightCoffeeThermos",
		DisplayName = "Bình Cà Phê Đêm (+10% Tốc Độ Tuần Tra)",
		DisplayNameEN = "Night Coffee Thermos (+10% Speed)",
		CostPay = 220,
		IsConsumable = false,
		Description = "Tăng vĩnh viễn +1.6 tốc độ chạy (cộng dồn với Giày Chạy Êm!).",
	},
	SingleSabotageTicket = {
		Id = "SingleSabotageTicket",
		DisplayName = "Đổi +1 Lượt Tạo Dị Thường Hù Bạn",
		DisplayNameEN = "+1 Anomaly Prank Charge [G]",
		CostPay = 180,
		IsConsumable = true,
		Description = "Dùng Lương Đêm đổi 1 lượt bấm [HÙ BẠN BÈ (G)] ngay trong ca trực.",
	},
	InventoryChiefBadge = {
		Id = "InventoryChiefBadge",
		DisplayName = "Huy Hiệu Trưởng Ca Kiểm Kho [KIỂM KHO ★]",
		DisplayNameEN = "Inventory Chief Prestige Badge [KIỂM KHO ★]",
		CostPay = 350,
		IsConsumable = false,
		Description = "Mở khóa vĩnh viễn danh hiệu [KIỂM KHO ★] ánh ngọc nổi bật trên bảng tên đầu nhân vật.",
	},
} :: { [string]: StaffUpgradeSpec }

-- 7b. Kho Skin Màu Ánh Đèn Pin Thẩm Mỹ (100% mở khóa bằng Lương Đêm, không ảnh hưởng cân bằng sức mạnh)
export type FlashlightSkinSpec = {
	Id: string,
	DisplayNameVI: string,
	DisplayNameEN: string,
	CostPay: number,
	BeamColor: Color3,
	Order: number,
}

GameConfig.FLASHLIGHT_SKINS = {
	ClassicWarm = {
		Id = "ClassicWarm",
		DisplayNameVI = "Ánh Đèn Pin Cổ Điển",
		DisplayNameEN = "Classic Warm Beam",
		CostPay = 0,
		BeamColor = Color3.fromRGB(255, 246, 215),
		Order = 1,
	},
	HospitalCold = {
		Id = "HospitalCold",
		DisplayNameVI = "Trắng Lạnh Bệnh Viện",
		DisplayNameEN = "Clinical Cold White",
		CostPay = 160,
		BeamColor = Color3.fromRGB(210, 242, 255),
		Order = 2,
	},
	RetroAmber = {
		Id = "RetroAmber",
		DisplayNameVI = "Hổ Phách Retro 1990",
		DisplayNameEN = "Retro Amber 1990",
		CostPay = 210,
		BeamColor = Color3.fromRGB(255, 198, 105),
		Order = 3,
	},
	NightVisionGreen = {
		Id = "NightVisionGreen",
		DisplayNameVI = "Xanh Đêm Quân Đội",
		DisplayNameEN = "Tactical Night Green",
		CostPay = 280,
		BeamColor = Color3.fromRGB(130, 255, 168),
		Order = 4,
	},
	UVViolet = {
		Id = "UVViolet",
		DisplayNameVI = "Tia UV Tím Truy Vết",
		DisplayNameEN = "Forensic UV Violet",
		CostPay = 340,
		BeamColor = Color3.fromRGB(198, 145, 255),
		Order = 5,
	},
} :: { [string]: FlashlightSkinSpec }

GameConfig.STAFF_RANKS = {
	{ MinShifts = 25, Title = "Thợ Săn Dị Thường", TitleEN = "Anomaly Hunter" },
	{ MinShifts = 10, Title = "Trưởng Ca Đêm", TitleEN = "Night Shift Lead" },
	{ MinShifts = 3, Title = "Nhân Viên Chính Thức", TitleEN = "Store Clerk" },
	{ MinShifts = 0, Title = "Thực Tập Sinh Ca Đêm", TitleEN = "Night Trainee" },
}

-- 8. Huy hiệu Roblox chính thức (Điền BadgeId thật từ Roblox Creator Hub khi Publish LIVE)
export type BadgeSpec = {
	Key: string,
	Id: number,
	NameVI: string,
	NameEN: string,
}

GameConfig.BADGES = {
	FirstShiftSurvived = {
		Key = "FirstShiftSurvived",
		Id = 0,
		NameVI = "Ca Trực Đầu Tiên",
		NameEN = "First Shift Survived",
	},
	NightmareSurvivor = {
		Key = "NightmareSurvivor",
		Id = 0,
		NameVI = "Sống Sót Ca Tăng Ca",
		NameEN = "Nightmare Shift Survivor",
	},
	AnomalyLegend40 = {
		Key = "AnomalyLegend40",
		Id = 0,
		NameVI = "Huyền Thoại 40/40",
		NameEN = "40/40 Anomaly Legend",
	},
	ShiftMVP = {
		Key = "ShiftMVP",
		Id = 0,
		NameVI = "Nhân Viên Xuất Sắc Nhất Ca",
		NameEN = "Night Shift MVP",
	},
} :: { [string]: BadgeSpec }

return GameConfig
