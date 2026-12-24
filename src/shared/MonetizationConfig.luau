--!strict
-- Cấu hình Gamepass & Developer Products cho Game 6: Ca Trực Đêm Bất Thường

local MonetizationConfig = {}

MonetizationConfig.DEV_FREE_TEST_IN_STUDIO = true

export type GamepassSpec = {
	Id: number,
	DisplayName: string,
	DisplayNameEN: string,
	PriceRobux: number,
	Description: string,
}

export type ProductSpec = {
	Id: number,
	DisplayName: string,
	PriceRobux: number,
	RewardAction: string,
}

MonetizationConfig.GAMEPASSES = {
	EMFDetectorPass = {
		Id = 0,
		DisplayName = "Máy Đo Từ Trường EMF",
		DisplayNameEN = "EMF Anomaly Detector",
		PriceRobux = 129,
		Description = "Đo khoảng cách chính xác tới vật thể đang bị nhiễm Dị thường gần nhất",
	},
	SeniorStaffVIP = {
		Id = 0,
		DisplayName = "Thẻ Nhân Viên Cấp Cao (x1.5 Lương)",
		DisplayNameEN = "Senior Staff VIP Pass (x1.5 Pay)",
		PriceRobux = 149,
		Description = "Nhận x1.5 Lương Đêm cho mọi việc vặt, báo cáo dị thường và thưởng ca",
	},
	SprintShoesPass = {
		Id = 0,
		DisplayName = "Giày Chạy Êm Ca Đêm (+20% Tốc Độ)",
		DisplayNameEN = "Quiet Sprint Shoes (+20% Speed)",
		PriceRobux = 79,
		Description = "Tăng tốc độ chạy lên 19.5 để cắt đuôi Thực Thể khi sập cầu dao",
	},
} :: { [string]: GamepassSpec }

MonetizationConfig.PRODUCTS = {
	BecomeMonsterNext = {
		Id = 0,
		DisplayName = "Quyền Tạo Dị Thường Hù Bạn Bè (+3 Lượt)",
		PriceRobux = 49,
		RewardAction = "GrantMonsterPower",
	},
	InstantPowerOn = {
		Id = 0,
		DisplayName = "Đóng Cầu Dao Điện Tức Thì",
		PriceRobux = 35,
		RewardAction = "RestorePowerNow",
	},
	EmergencyRevive = {
		Id = 0,
		DisplayName = "Hồi Sức Toàn Đội Ngay Lập Tức",
		PriceRobux = 29,
		RewardAction = "ReviveStaff",
	},
} :: { [string]: ProductSpec }

return MonetizationConfig
