--!strict
-- Từ điển Song Ngữ Việt / Anh (VI / EN) cho giao diện Night Shift Anomaly.
-- Tự nhận diện ngôn ngữ người chơi trên LIVE (mặc định VI trong Studio) và cho phép đổi tức thì trên HUD.

local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local LocaleConfig = {}

export type LanguageCode = "vi" | "en"

local STRINGS: { [string]: { [string]: string } } = {
	vi = {
		LangBtn = "NGÔN NGỮ: VI",
		BtnReport = "BÁO CÁO DỊ THƯỜNG [R]",
		BtnFlashOn = "ĐÈN PIN: BẬT [F]",
		BtnFlashOff = "ĐÈN PIN: TẮT [F]",
		BtnSabotage = "HÙ BẠN BÈ (%d) [G]",
		ShopHeader = "TRANG BỊ CA ĐÊM & ĐÓNG VAI THỰC THỂ",
		GiftPlaceholder = "Nhập Giftcode (VD: UPDATE11, MART247)...",
		GiftSubmit = "NHẬN QUÀ",
		GiftHint = "Giftcode cộng đồng: mỗi tài khoản nhận 1 lần/mã.",
		PingAnomaly = "⚠ DỊ THƯỜNG",
		PingHelp = "🆘 CỨU TÔI",
		PingShelter = "🛡 TỦ SẮT",
		BtnIndexFmt = "SỔ TAY DỊ THƯỜNG (%d/%d)",
		BtnDailyPending = "★ QUÀ & NHIỆM VỤ MỚI!",
		BtnDailyIdle = "ĐIỂM DANH & NHIỆM VỤ",
		BtnVoteNormal = "PHIẾU CA TỚI: THƯỜNG",
		BtnVoteNightmare = "PHIẾU CA TỚI: TĂNG CA x1.5",
		BtnShakeOn = "RUNG CAMERA: BẬT",
		BtnShakeOff = "RUNG CAMERA: TẮT",
		BtnQuickPower = "⚡ ĐÓNG CẦU DAO NGAY (35R$)",
		BtnQuickRevive = "❤ HỒI SỨC TOÀN ĐỘI (29R$)",
		IndexHeaderFmt = "SỔ TAY DỊ THƯỜNG • %d / %d",
		DailyHeader = "ĐIỂM DANH 7 NGÀY & NHIỆM VỤ NGÀY",
		VoteHeader = "BỎ PHIẾU ĐỘ KHÓ CA TIẾP THEO",
		CctvPrev = "◀ TRƯỚC [Q]",
		CctvNext = "SAU [E] ▶",
		CctvExit = "THOÁT [X]",
		KpiLabelFmt = "KPI VIỆC VẶT: %d / %d",
		ThreatBlackout = "SẬP CẦU DAO! TRỐN NGAY!",
		ThreatNormalFmt = "ĐE DỌA SẬP ĐIỆN: %d / %d",
		LocPrefix = "VỊ TRÍ",
		NightmareTag = "[TĂNG CA x1.5] ",
		ClockIntermission = "NGHỈ GIỮA CA",
		ClockLobby = "SẢNH NHẬN CA",
		ZoneOutside = "Sảnh Ngoài",
		EmfNotOwned = "MÁY DÒ EMF: Chưa sở hữu\n(Mở trong Shop Ca Đêm)",
		EmfSafe = "MÁY DÒ EMF: ỔN ĐỊNH\nSiêu thị hiện chưa có nhiễu",
		EmfSignalFmt = "MÁY DÒ EMF: NHIỄU TỪ!\nCách vật Dị thường ~%d studs",
		WaypointLocker = "TRỐN VÀO TỦ SẮT",
		WaypointFuse = "KÉO CẦU DAO ĐIỆN",
		FriendBoostFmt = "BẠN BÈ CÙNG PHÒNG: +%d%% LƯƠNG",
		MutatorPrefix = "BIẾN SỐ: ",
		SummaryWin = "TỔNG KẾT CA TRỰC 06:00 AM • SỐNG SÓT!",
		SummaryFail = "TỔNG KẾT CA TRỰC • CA TRỰC THẤT BẠI",
		BtnSettings = "CÀI ĐẶT",
		SettingsHeader = "CÀI ĐẶT ÂM THANH & ĐỒ HỌA",
		SettingSfxFmt = "ÂM LƯỢNG SFX: %d%%",
		SettingLowSpecOn = "CHẾ ĐỘ MÁY YẾU (LOW-SPEC): BẬT",
		SettingLowSpecOff = "CHẾ ĐỘ MÁY YẾU (LOW-SPEC): TẮT",
		SettingGraphicsLabel = "ĐỒ HỌA:",
		GraphicsLow = "THẤP",
		GraphicsMedium = "TRUNG BÌNH",
		GraphicsHigh = "CAO",
		SkinSectionTitle = "SKIN MÀU ÁNH ĐÈN PIN (THẨM MỸ - LƯƠNG ĐÊM)",
		SkinEquipped = "ĐANG DÙNG",
		SkinEquip = "TRANG BỊ",
		SkinUnlockFmt = "MỞ: %d LƯƠNG",
		StatsLineFmt = "Thắng: %d (Hoàn hảo: %d)  •  Chuỗi: %d (Max %d)  •  Dị thường: %d  •  KPI: %d  •  Cứu: %d  •  MVP: %d",
		HelpHeader = "HƯỚNG DẪN CHƠI NHANH (12:00 AM - 06:00 AM)",
		HelpStep1 = "1. LÀM VIỆC VẶT KPI [E]: Chạy tới các ô xanh lá phát sáng quanh 5 khu vực để kiếm Lương Đêm và đạt chỉ tiêu đội.",
		HelpStep2 = "2. SOI & BÁO CÁO DỊ THƯỜNG [R]: Đứng tại khu vực có vật biến đổi lạ và bấm [R]. Có thể xem 5 cam CCTV tại Quầy Thu Ngân [E]!",
		HelpStep3 = "3. SỐNG SÓT KHI SẬP CẦU DAO (3/3): Chạy ngay vào Tủ Sắt [E] trốn Thực Thể hoặc giữ [E] kéo Cầu Dao cuối Hành Lang WC!",
		HelpStep4 = "4. MẸO CO-OP & QUÀ MIỄN PHÍ: Dùng nút Ping nhanh bên trái, rủ bạn bè nhận +30% Lương, nhập mã UPDATE11 / MART247 / ANOMALYHUNTER trong Shop!",
		SumColStaff = "NHÂN VIÊN",
		SumColKpi = "KPI",
		SumColAnom = "DỊ THƯỜNG",
		SumColRevive = "CỨU ĐỘI",
		SumColScore = "ĐIỂM",
		SumSubWinFmt = "KPI Đội: %d/%d  |  Thưởng Ca: +%d Lương Đêm",
		SumSubFailFmt = "KPI Đội: %d/%d  |  Chuẩn bị bắt đầu lại từ 12:00 AM",
		SumMvpWinFmt = "★ NHÂN VIÊN XUẤT SẮC NHẤT CA: %s\nThưởng nóng +%d Lương Đêm (%d điểm đóng góp)",
		SumMvpNone = "★ NHÂN VIÊN XUẤT SẮC NHẤT CA: Chưa có ai ghi điểm đóng góp trong ca này",
		ShopHighBeamBuy = "[LƯƠNG ĐÊM: 150] Đèn Pin Cao Áp (+35% Tầm Chiếu Vĩnh Viễn)",
		ShopHighBeamOwned = "[ĐÃ SỞ HỮU] Đèn Pin Cao Áp (+35% Tầm Chiếu)",
		ShopCoffeeBuy = "[LƯƠNG ĐÊM: 220] Bình Cà Phê Đêm (+10% Tốc Chạy Vĩnh Viễn)",
		ShopCoffeeOwned = "[ĐÃ SỞ HỮU] Bình Cà Phê Đêm (+10% Tốc Chạy)",
		ShopChiefBuy = "[LƯƠNG ĐÊM: 350] Huy Hiệu Trưởng Ca Kiểm Kho [KIỂM KHO ★]",
		ShopChiefOwned = "[ĐÃ SỞ HỮU] Huy Hiệu Trưởng Ca Kiểm Kho [KIỂM KHO ★]",
		ShopSabotagePay = "[LƯƠNG ĐÊM: 180] Đổi +1 Lượt Tạo Dị Thường Hù Bạn [G]",
		ShopProdMonster = "[HOT - ROBUX] Nhận +3 Lượt Tạo Dị Thường Hù Bạn Bè!",
		ShopProdPower = "[ROBUX] Đóng Lại Cầu Dao Điện Tức Thì",
		ShopProdRevive = "[ROBUX] Hồi Sức Toàn Bộ Nhân Viên Đang Ngất",
		ShopPassEmfBuy = "[PASS] Máy Đo Từ Trường EMF (Đo đúng vật nhiễm Dị thường)",
		ShopPassEmfOwned = "[ĐÃ SỞ HỮU] Máy Đo Từ Trường EMF",
		ShopPassSprintBuy = "[PASS] Giày Chạy Êm (+20% Tốc chạy thoát Thực Thể)",
		ShopPassSprintOwned = "[ĐÃ SỞ HỮU] Giày Chạy Êm (+20% Tốc Chạy)",
		ShopPassVipBuy = "[PASS] Thẻ Nhân Viên Cấp Cao (x1.5 Lương Đêm)",
		ShopPassVipOwned = "[ĐÃ SỞ HỮU] Thẻ Nhân Viên Cấp Cao (x1.5 Lương Đêm)",
		IdxZonePrefix = "  KHU VỰC: ",
		IdxMilestoneFmt = "Mốc thưởng: %s (+100)  •  %s (+250)  •  %s (+500 & [HUYỀN THOẠI])",
		IdxUnknownFmt = "  #%02d  ???  (Chưa phát hiện)",
		DailyLoginTitle = "CHUỖI ĐIỂM DANH 7 NGÀY (Ngày 3 & Ngày 7 tặng lượt Hù Bạn [G]!)",
		DailyClaimFmt = "★ NHẬN QUÀ ĐIỂM DANH NGÀY %d/7 NGAY!",
		DailyClaimedFmt = "✓ ĐÃ ĐIỂM DANH HÔM NAY (Chuỗi %d/7 ngày)",
		DailyQuestTitle = "NHIỆM VỤ NGÀY (Làm mới mỗi ngày UTC)",
		DailyQuestRewardFmt = "%s (%d/%d)\nThưởng: %s",
		DailyQuestClaimed = "✓ ĐÃ NHẬN",
		DailyQuestClaimNow = "NHẬN THƯỞNG!",
		VoteStatusFmt = "Phiếu ca tới: Ca Thường (%d)  |  Ca Tăng Ca (%d)  •  Đang dẫn: %s",
		VoteLeadNightmare = "CA TĂNG CA x1.5",
		VoteLeadNormal = "CA THƯỜNG",
		VoteCardNormal = "CA THƯỜNG (x1.0 Lương Đêm)\nNhịp Dị thường tiêu chuẩn, phù hợp tân thủ & tổ đội",
		VoteCardNightmare = "CA TĂNG CA • NIGHTMARE (x1.5 LƯƠNG ĐÊM!)\nDị thường nhanh hơn, Thực Thể tốc độ 20 & 100% sự kiện 03:00 AM",
		DayPrefix = "N",
		ShopBalanceFmt = "LƯƠNG ĐÊM: %d",
		BtnShopFmt = "SHOP (%d)",
		WelcomeBannerFmt = "[%s] Soi 40 Dị thường, xem CCTV 5 khu vực tại Quầy & rủ bạn nhận +30%% Lương!",
		GiftEmptyErr = "Hãy nhập mã quà tặng trước khi bấm NHẬN QUÀ!",
		GiftChecking = "Đang xác thực mã trên máy chủ...",
		DailyQuestNotReady = "CHƯA ĐỦ",
		CctvOfflineBlackout = "Mất điện! Camera CCTV đã ngắt tín hiệu cho tới khi đóng cầu dao!",
		KnockedOutStatus = "BẠN ĐÃ BỊ NGẤT • CHỜ ĐỒNG ĐỘI GIỮ [E] ĐỠ DẬY!",
		TeamWipeCountdownFmt = "⚠ TOÀN ĐỘI ĐÃ GỤC NGÃ • THUA CA TRỰC SAU %ds!",
		PromptHideAction = "Nấp Vào / Bước Ra Tủ",
		PromptHideObjFmt = "Tủ Sắt An Toàn #%s",
		PromptFuseAction = "Kéo Lại Cầu Dao Điện",
		PromptFuseObj = "Tủ Điện Tổng Siêu Thị",
		PromptCctvAction = "Xem Camera CCTV 5 Khu Vực",
		PromptCctvObj = "Màn Hình Giám Sát Quầy",
		PromptTaskObjFmt = "Nhiệm Vụ KPI (+%d Lương)",
		PromptReviveActionFmt = "Đỡ Dậy %s",
		PromptReviveObj = "Nhân Viên Gục Ngã",
		MinimapHeader = "SƠ ĐỒ 5 KHU [M]",
		MinimapZoneCold = "KHO",
		MinimapZoneWc = "WC",
		MinimapZonePos = "QUẦY",
		MinimapZoneA = "KỆ A",
		MinimapZoneB = "KỆ B",
		SumFlawlessTagFmt = "  •  ★ CA HOÀN HẢO (+%d)",
		TitleName = "CA ĐÊM DỊ THƯỜNG",
		TitleSub = "Hoàn thành KPI · Soi 40 Dị Thường · Sống sót tới 06:00 AM",
		TitleLoading = "Đang đồng bộ hồ sơ...",
		TitleReady = "Sẵn sàng nhận ca!",
		BtnPlayTitle = "VÀO CA ĐÊM",
		TitleLangBtn = "NGÔN NGỮ: VI",
		SettingBgmFmt = "ÂM LƯỢNG NHẠC NỀN (BGM): %d%%",
		WpLocker3D = "🛡 TỦ SẮT AN TOÀN",
		WpFuse3D = "⚡ CẦU DAO ĐIỆN",
		WpCctv3D = "📺 MÀN HÌNH CCTV",
	},
	en = {
		LangBtn = "LANGUAGE: EN",
		BtnReport = "REPORT ANOMALY [R]",
		BtnFlashOn = "FLASHLIGHT: ON [F]",
		BtnFlashOff = "FLASHLIGHT: OFF [F]",
		BtnSabotage = "PRANK TEAM (%d) [G]",
		ShopHeader = "NIGHT SHIFT GEAR & STALKER POWERS",
		GiftPlaceholder = "Enter Giftcode (e.g. UPDATE11, MART247)...",
		GiftSubmit = "REDEEM",
		GiftHint = "Community Giftcodes: 1 claim per account.",
		PingAnomaly = "⚠ ANOMALY",
		PingHelp = "🆘 HELP ME",
		PingShelter = "🛡 LOCKERS",
		BtnIndexFmt = "ANOMALY INDEX (%d/%d)",
		BtnDailyPending = "★ REWARDS READY!",
		BtnDailyIdle = "DAILY & QUESTS",
		BtnVoteNormal = "NEXT SHIFT: NORMAL",
		BtnVoteNightmare = "NEXT SHIFT: NIGHTMARE x1.5",
		BtnShakeOn = "CAM SHAKE: ON",
		BtnShakeOff = "CAM SHAKE: OFF",
		BtnQuickPower = "⚡ RESTORE POWER NOW (35R$)",
		BtnQuickRevive = "❤ REVIVE ALL STAFF (29R$)",
		IndexHeaderFmt = "ANOMALY INDEX • %d / %d",
		DailyHeader = "7-DAY LOGIN & DAILY QUESTS",
		VoteHeader = "VOTE NEXT SHIFT DIFFICULTY",
		CctvPrev = "◀ PREV [Q]",
		CctvNext = "NEXT [E] ▶",
		CctvExit = "EXIT [X]",
		KpiLabelFmt = "SHIFT TASKS: %d / %d",
		ThreatBlackout = "BLACKOUT! HIDE NOW!",
		ThreatNormalFmt = "POWER OVERLOAD: %d / %d",
		LocPrefix = "ZONE",
		NightmareTag = "[NIGHTMARE x1.5] ",
		ClockIntermission = "INTERMISSION",
		ClockLobby = "SHIFT LOBBY",
		ZoneOutside = "Outside Lot",
		EmfNotOwned = "EMF DETECTOR: Not Owned\n(Unlock in Night Shop)",
		EmfSafe = "EMF DETECTOR: CLEAR\nNo paranormal signal detected",
		EmfSignalFmt = "EMF SIGNAL DETECTED!\nAnomaly distance ~%d studs",
		WaypointLocker = "HIDE IN LOCKER",
		WaypointFuse = "RESET FUSE BOX",
		FriendBoostFmt = "FRIEND BOOST: +%d%% PAY",
		MutatorPrefix = "EVENT: ",
		SummaryWin = "06:00 AM SHIFT SUMMARY • SURVIVED!",
		SummaryFail = "SHIFT SUMMARY • TEAM WIPED",
		BtnSettings = "SETTINGS",
		SettingsHeader = "AUDIO, GRAPHICS & LANGUAGE",
		SettingSfxFmt = "SFX VOLUME: %d%%",
		SettingBgmFmt = "BGM VOLUME: %d%%",
		TitleName = "NIGHT SHIFT ANOMALY",
		TitleSub = "Finish tasks · Spot 40 Anomalies · Survive until 06:00 AM",
		TitleLoading = "Syncing profile...",
		TitleReady = "Ready for shift!",
		BtnPlayTitle = "START SHIFT",
		TitleLangBtn = "LANGUAGE: EN",
		WpLocker3D = "🛡 SAFE LOCKER",
		WpFuse3D = "⚡ FUSE BOX",
		WpCctv3D = "📺 CCTV MONITOR",
		SettingLowSpecOn = "LOW-SPEC MOBILE MODE: ON",
		SettingLowSpecOff = "LOW-SPEC MOBILE MODE: OFF",
		SettingGraphicsLabel = "GRAPHICS:",
		GraphicsLow = "LOW",
		GraphicsMedium = "MEDIUM",
		GraphicsHigh = "HIGH",
		SkinSectionTitle = "FLASHLIGHT BEAM SKINS (COSMETIC - NIGHT PAY)",
		SkinEquipped = "EQUIPPED",
		SkinEquip = "EQUIP",
		SkinUnlockFmt = "UNLOCK: %d PAY",
		StatsLineFmt = "Wins: %d (Flawless: %d)  •  Streak: %d (Best %d)  •  Anomalies: %d  •  Tasks: %d  •  Revives: %d  •  MVP: %d",
		HelpHeader = "QUICK PLAY GUIDE (12:00 AM - 06:00 AM)",
		HelpStep1 = "1. COMPLETE SHIFT TASKS [E]: Visit glowing green markers across all 5 zones to earn Night Pay and finish team quota.",
		HelpStep2 = "2. SPOT & REPORT ANOMALIES [R]: Stand in the altered zone and press [R]. Check all 5 zones via Cashier CCTV [E]!",
		HelpStep3 = "3. SURVIVE POWER BLACKOUT (3/3): Hide inside WC Hallway Safe Lockers [E] or hold [E] on the Fuse Box to banish the Stalker!",
		HelpStep4 = "4. CO-OP & FREE REWARDS: Use left Quick-Pings, bring friends for +30% Pay, and redeem UPDATE11 / MART247 / ANOMALYHUNTER in Shop!",
		SumColStaff = "STAFF",
		SumColKpi = "TASKS",
		SumColAnom = "ANOMALIES",
		SumColRevive = "REVIVES",
		SumColScore = "SCORE",
		SumSubWinFmt = "Team Tasks: %d/%d  |  Shift Bonus: +%d Night Pay",
		SumSubFailFmt = "Team Tasks: %d/%d  |  Restarting from 12:00 AM soon",
		SumMvpWinFmt = "★ SHIFT MVP: %s\nBonus +%d Night Pay (%d contribution score)",
		SumMvpNone = "★ SHIFT MVP: No contribution points recorded this shift",
		ShopHighBeamBuy = "[NIGHT PAY: 150] High-Beam Flashlight (+35% Permanent Range)",
		ShopHighBeamOwned = "[OWNED] High-Beam Flashlight (+35% Range)",
		ShopCoffeeBuy = "[NIGHT PAY: 220] Night Coffee Thermos (+10% Permanent Speed)",
		ShopCoffeeOwned = "[OWNED] Night Coffee Thermos (+10% Speed)",
		ShopChiefBuy = "[NIGHT PAY: 350] Inventory Chief Prestige Badge [KIỂM KHO ★]",
		ShopChiefOwned = "[OWNED] Inventory Chief Prestige Badge [KIỂM KHO ★]",
		ShopSabotagePay = "[NIGHT PAY: 180] Trade +1 Anomaly Prank Charge [G]",
		ShopProdMonster = "[HOT - ROBUX] Get +3 Anomaly Prank Charges!",
		ShopProdPower = "[ROBUX] Restore Fuse Box Power Instantly",
		ShopProdRevive = "[ROBUX] Revive All Knocked-Out Staff",
		ShopPassEmfBuy = "[PASS] EMF Anomaly Detector (Measures distance to Anomaly)",
		ShopPassEmfOwned = "[OWNED] EMF Anomaly Detector",
		ShopPassSprintBuy = "[PASS] Quiet Sprint Shoes (+20% Speed vs Stalker)",
		ShopPassSprintOwned = "[OWNED] Quiet Sprint Shoes (+20% Speed)",
		ShopPassVipBuy = "[PASS] Senior Staff VIP Pass (x1.5 Night Pay)",
		ShopPassVipOwned = "[OWNED] Senior Staff VIP Pass (x1.5 Night Pay)",
		IdxZonePrefix = "  ZONE: ",
		IdxMilestoneFmt = "Milestones: %s (+100)  •  %s (+250)  •  %s (+500 & [LEGEND])",
		IdxUnknownFmt = "  #%02d  ???  (Undiscovered)",
		DailyLoginTitle = "7-DAY LOGIN STREAK (Day 3 & Day 7 grant free Prank Charge [G]!)",
		DailyClaimFmt = "★ CLAIM DAY %d/7 LOGIN REWARD NOW!",
		DailyClaimedFmt = "✓ CLAIMED TODAY (Streak: %d/7 days)",
		DailyQuestTitle = "DAILY QUESTS (Resets every UTC day)",
		DailyQuestRewardFmt = "%s (%d/%d)\nReward: %s",
		DailyQuestClaimed = "✓ CLAIMED",
		DailyQuestClaimNow = "CLAIM REWARD!",
		VoteStatusFmt = "Next Shift Votes: Normal (%d)  |  Nightmare (%d)  •  Leading: %s",
		VoteLeadNightmare = "NIGHTMARE x1.5",
		VoteLeadNormal = "NORMAL",
		VoteCardNormal = "NORMAL SHIFT (x1.0 Night Pay)\nStandard anomaly pace, great for rookies & squads",
		VoteCardNightmare = "NIGHTMARE SHIFT (x1.5 NIGHT PAY!)\nFaster anomalies, Stalker speed 20 & 100% 03:00 AM scare",
		DayPrefix = "D",
		ShopBalanceFmt = "NIGHT PAY: %d",
		BtnShopFmt = "SHOP (%d)",
		WelcomeBannerFmt = "[%s] Spot 40 Anomalies, check Cashier CCTV & play with friends for +30%% Pay!",
		GiftEmptyErr = "Enter a giftcode before pressing REDEEM!",
		GiftChecking = "Verifying code on server...",
		DailyQuestNotReady = "INCOMPLETE",
		CctvOfflineBlackout = "Power out! CCTV cameras are offline until the Fuse Box is restored!",
		KnockedOutStatus = "YOU ARE KNOCKED OUT • WAIT FOR A TEAMMATE [E] TO REVIVE YOU!",
		TeamWipeCountdownFmt = "⚠ ALL STAFF DOWN • SHIFT FAILS IN %ds!",
		PromptHideAction = "Hide / Exit Locker",
		PromptHideObjFmt = "Safe Locker #%s",
		PromptFuseAction = "Reset Main Fuse Box",
		PromptFuseObj = "Store Power Panel",
		PromptCctvAction = "View 5-Zone CCTV Monitor",
		PromptCctvObj = "Cashier Security Feed",
		PromptTaskObjFmt = "Shift Task (+%d Pay)",
		PromptReviveActionFmt = "Revive %s",
		PromptReviveObj = "Downed Staff Member",
		MinimapHeader = "STORE MAP [M]",
		MinimapZoneCold = "COLD",
		MinimapZoneWc = "WC",
		MinimapZonePos = "POS",
		MinimapZoneA = "AISLE A",
		MinimapZoneB = "AISLE B",
		SumFlawlessTagFmt = "  •  ★ NO-BLACKOUT (+%d)",
	},
}

local ZONE_NAMES: { [string]: { [string]: string } } = {
	vi = {
		QuayThuNgan = "Quầy Thu Ngân",
		KeHangA = "Kệ Hàng A & Cửa Kính",
		KeHangB = "Kệ Hàng B (Đồ Khô)",
		KhoLanh = "Kho Lạnh Lưu Trữ",
		HanhLangWC = "Hành Lang WC & Cầu Dao",
	},
	en = {
		QuayThuNgan = "Cashier Counter",
		KeHangA = "Aisle A & Front Glass",
		KeHangB = "Aisle B (Dry Goods)",
		KhoLanh = "Cold Storage Room",
		HanhLangWC = "WC Hallway & Fuse Box",
	},
}

function LocaleConfig.DetectDefaultLanguage(): LanguageCode
	if RunService:IsStudio() then
		return "vi"
	end
	local ok, localeId = pcall(function()
		return LocalizationService.RobloxLocaleId
	end)
	if ok and type(localeId) == "string" then
		local lower = string.lower(localeId)
		if string.sub(lower, 1, 2) == "vi" then
			return "vi"
		end
		return "en"
	end
	return "vi"
end

function LocaleConfig.Get(lang: LanguageCode, key: string): string
	local tbl = STRINGS[lang] or STRINGS.vi
	return tbl[key] or STRINGS.vi[key] or key
end

function LocaleConfig.ZoneName(lang: LanguageCode, zoneId: string, fallback: string?): string
	local tbl = ZONE_NAMES[lang] or ZONE_NAMES.vi
	local found = tbl[zoneId]
	if found then
		return found
	end
	return fallback or LocaleConfig.Get(lang, "ZoneOutside")
end

local BANNER_TEMPLATES: { [string]: { [string]: string } } = {
	vi = {
		BlackoutStart = "SẬP CẦU DAO TỔNG! Thực Thể Ca Đêm đã xuất hiện! Nấp vào Tủ Nhân Viên hoặc kéo Cầu Dao ở Hành Lang WC!",
		PowerRestored = "%s đã đóng lại Cầu Dao Điện! Ánh sáng đã trục xuất Thực Thể!",
		MidShiftScare3AM = "03:00 AM • *DING-DONG* Có bóng người vừa gõ nhẹ ngoài cửa kính siêu thị...",
		MidShiftScareRadio = "03:00 AM • *RÈ... RÈ...* Đài Radio Quầy Thu Ngân tự bật sóng với giọng thì thầm lạ...",
		MidShiftScareColdRoom = "03:00 AM • *CỐC... CỐC... CỐC!* Có tiếng đập mạnh vọng ra từ bên trong tủ đông Kho Lạnh...",
		FinalStretch4AM = "04:00 AM • GIỜ ÁM QUẺ! Bóng đêm đang đặc quánh, Dị thường sẽ xuất hiện dồn dập hơn — cố trụ tới 06:00 AM!",
		ShiftWin = "06:00 AM - SỐNG SÓT QUA CA TRỰC! Thưởng +%d Lương Đêm! Ca tiếp theo sau %ds...",
		ShiftWinFlawless = "06:00 AM - CA HOÀN HẢO (KHÔNG SẬP ĐIỆN)! Thưởng +%d Lương Đêm! Ca mới sau %ds...",
		ShiftFail = "CA TRỰC THẤT BẠI! Toàn bộ nhân viên đã gục ngã! Ca mới bắt đầu sau %ds...",
		ShiftStart = "[%s • %s%s] CA 12:00 AM (%s)! KPI %d & soi kỹ %d Dị thường!",
		AnomalyCleared = "%s đã phát hiện & hóa giải [%s] tại %s! (+%d Lương)%s",
		AnomalyMilestone = "★ %s ĐẠT MỐC SỔ TAY %d/%d (%s)! Thưởng +%d Lương Đêm!",
		FalseReportWarn = "BÁO CÁO SAI! Khu vực '%s' đang bình thường. Sai lần nữa sẽ bị phạt!",
		FalseReportPenalty = "%s báo cáo sai quá nhiều làm nhiễu loạn điện áp (+1 Dị thường mới)!",
		SabotageUsed = "Một luồng khí lạnh vừa lướt qua siêu thị... Có kẻ vừa gieo rắc Dị thường!",
		StaffKnockedOut = "%s đã bị Thực Thể đánh ngất! Kéo cầu dao điện hoặc lại gần giữ [E] để cứu!",
		StaffRevived = "%s đã vực dậy %s thoát khỏi bóng tối! (+%d Lương)",
		AllRevived = "Toàn bộ nhân viên ca đêm đã được hồi sức 100%!",
		KpiCompleted = "Hoàn thành '%s'! KPI Đội: %d/%d (+%d Lương)",
		TeamPing = "[PING] %s %s %s!",
		VoteCast = "%s đã bỏ phiếu chọn [%s] cho ca trực tiếp theo!",
		HiddenInLocker = "Đang nấp kín trong Tủ Sắt! Bấm [E] lần nữa để bước ra.",
		LockerOccupied = "Tủ sắt này đã có đồng đội khác đang trốn! Hãy chọn tủ bên cạnh!",
		SkinUnlocked = "Đã mở khóa & trang bị Skin Đèn Pin: %s!",
		SkinEquippedMsg = "Đã trang bị Skin Đèn Pin: %s!",
		DailyLoginClaimed = "ĐIỂM DANH NGÀY %d/7 THÀNH CÔNG: %s!",
		DailyLoginAlready = "Bạn đã điểm danh hôm nay rồi! Quay lại vào ngày mai để giữ chuỗi 7 ngày nhé!",
		DailyQuestReady = "HOÀN THÀNH NHIỆM VỤ NGÀY: %s! Mở mục [ĐIỂM DANH & NHIỆM VỤ] để nhận thưởng!",
		DailyQuestClaimedBanner = "NHẬN THƯỞNG NHIỆM VỤ NGÀY: %s!",
		DailyQuestNotEnough = "Nhiệm vụ chưa đủ tiến độ (%d/%d)!",
		ReportWaitShift = "Đang nghỉ giữa ca • Chờ ca 12:00 AM bắt đầu để báo cáo!",
		ReportInsideStore = "Hãy bước vào bên trong siêu thị để báo cáo Dị thường!",
		SabotageWaitShift = "Chờ ca trực 12:00 AM bắt đầu rồi hãy thả Dị thường hù bạn (không trừ lượt)!",
		SabotageBlackout = "Siêu thị đang Sập Cầu Dao rồi! Chờ điện sáng lại để bẫy đồng đội tiếp (không trừ lượt)!",
		SabotageNoCharges = "Bạn chưa có lượt Tạo Dị Thường! Mở Shop Ca Đêm hoặc Điểm Danh để nhận lượt.",
		SabotageCooldown = "Năng lượng hắc ám đang hồi! Chờ thêm %ds để thả Dị thường tiếp.",
		SabotageAllFull = "Mọi khu vực đều đang đầy Dị thường rồi!",
		GamepassUnlocked = "Đã mở khóa trang bị ca đêm: %s!",
		GamepassAlreadyOwned = "Bạn đã sở hữu trang bị ca đêm vĩnh viễn này rồi!",
		GamepassNotReady = "Trang bị này hiện đang tạm khóa (chưa gắn ID phát hành)!",
		ProductNotReady = "Gói vật phẩm này hiện đang tạm khóa (chưa gắn ID phát hành)!",
		ProductMonsterGranted = "BẠN NHẬN ĐƯỢC +3 LƯỢT TẠO DỊ THƯỜNG! Bấm [HÙ BẠN BÈ (G)] để bẫy đồng đội!",
		PowerAlreadyOn = "Điện siêu thị đang sáng bình thường, chưa cần đóng cầu dao!",
		StaffAllHealthy = "Toàn bộ nhân viên đang tỉnh táo khỏe mạnh, chưa cần Hồi Sức!",
		UpgradeAlreadyOwned = "Bạn đã mở khóa vĩnh viễn trang bị này rồi!",
		UpgradeBought = "Đã đổi thành công bằng Lương Đêm: %s!",
		NotEnoughPay = "Chưa đủ Lương Đêm! Cần %d Lương (Hiện có: %d).",
		GiftCooldown = "Vui lòng chờ 1 giây trước khi nhập mã tiếp theo!",
		GiftBlockedState = "Hãy ra khỏi tủ sắt / hồi tỉnh trước khi nhập Giftcode!",
		GiftInvalid = "Mã quà tặng không hợp lệ!",
		GiftEmptyHint = "Hãy nhập mã Giftcode hợp lệ (VD: UPDATE11, MART247)!",
		GiftNotFound = "Mã [%s] không tồn tại hoặc đã hết hạn!",
		GiftProfileLoading = "Đang tải hồ sơ nhân viên, hãy thử lại sau vài giây!",
		GiftAlreadyUsed = "Bạn đã nhận quà từ mã [%s] rồi!",
		GiftSuccessStatus = "Nhận thành công [%s]: %s!",
		GiftSuccessBanner = "GIFTCODE [%s]: Đã nhận %s!",
		QueueFullFast = "%s đã đủ 5/5 nhân viên! Rút gọn đếm ngược còn 3 giây!",
		QueueTeleportFail = "Không thể chuyển phòng ca trực lúc này, vui lòng bước vào hàng chờ lại!",
		QueueStartedStudio = "%s: Đã nhận ca trực tại siêu thị (Chế độ Studio/Tại chỗ)!",
		SoftShutdownIncoming = "MÁY CHỦ ĐANG CẬP NHẬT BẢN MỚI! Đang tự động chuyển đội sang phòng mới (không mất dữ liệu)...",
		SoftShutdownPendingLock = "Đang đồng bộ nốt hồ sơ cũ trước khi vào máy chủ mới (vui lòng chờ vài giây)...",
		SoftShutdownReturning = "Bản cập nhật mới đã sẵn sàng! Đang tự động đưa bạn vào máy chủ mới...",
	},
	en = {
		BlackoutStart = "POWER BLACKOUT! The Night Stalker is hunting! Hide in a Safe Locker or reset the Fuse Box in WC Hallway!",
		PowerRestored = "%s restored the Fuse Box! Bright lights banished the Stalker!",
		MidShiftScare3AM = "03:00 AM • *DING-DONG* Someone just tapped on the front glass window...",
		MidShiftScareRadio = "03:00 AM • *KSSSHH...* The Cashier Radio just turned on by itself with eerie static...",
		MidShiftScareColdRoom = "03:00 AM • *THUMP... THUMP... THUMP!* Something is knocking from inside the Cold Room freezer...",
		FinalStretch4AM = "04:00 AM • WITCHING HOUR! Anomalies are surging faster now - hold the store until 06:00 AM dawn!",
		ShiftWin = "06:00 AM - SHIFT SURVIVED! Bonus +%d Night Pay! Next shift starts in %ds...",
		ShiftWinFlawless = "06:00 AM - FLAWLESS SHIFT (NO BLACKOUTS)! Bonus +%d Night Pay! Next shift in %ds...",
		ShiftFail = "SHIFT FAILED! All staff knocked out! Restarting shift in %ds...",
		ShiftStart = "[%s • %s%s] 12:00 AM SHIFT (%s)! Complete %d tasks & watch for %d Anomalies!",
		AnomalyCleared = "%s spotted & cleared [%s] in %s! (+%d Pay)%s",
		AnomalyMilestone = "★ %s REACHED INDEX %d/%d (%s)! Bonus +%d Night Pay!",
		FalseReportWarn = "FALSE REPORT! '%s' looks normal right now. Another mistake triggers a penalty!",
		FalseReportPenalty = "%s made too many false reports (+1 new Anomaly spawned)!",
		SabotageUsed = "A cold chill swept through the store... Someone just unleashed an Anomaly!",
		StaffKnockedOut = "%s was knocked out by the Stalker! Reset the Fuse Box or hold [E] nearby to revive!",
		StaffRevived = "%s revived %s back into the shift! (+%d Pay)",
		AllRevived = "All night-shift staff have been restored to 100% health!",
		KpiCompleted = "Finished '%s'! Team Tasks: %d/%d (+%d Pay)",
		TeamPing = "[PING] %s %s %s!",
		VoteCast = "%s voted for [%s] for the next shift!",
		HiddenInLocker = "Hidden inside Safe Locker! Press [E] again to step out.",
		LockerOccupied = "This locker is already occupied by a teammate! Pick another locker!",
		SkinUnlocked = "Unlocked & equipped Flashlight Skin: %s!",
		SkinEquippedMsg = "Equipped Flashlight Skin: %s!",
		DailyLoginClaimed = "DAY %d/7 LOGIN CLAIMED: %s!",
		DailyLoginAlready = "You already claimed today's login reward! Come back tomorrow to keep your 7-day streak!",
		DailyQuestReady = "DAILY QUEST COMPLETED: %s! Open [DAILY & QUESTS] to claim!",
		DailyQuestClaimedBanner = "DAILY QUEST REWARD CLAIMED: %s!",
		DailyQuestNotEnough = "Quest progress incomplete (%d/%d)!",
		ReportWaitShift = "Intermission active • Wait for the 12:00 AM shift to start reporting!",
		ReportInsideStore = "Step inside the convenience store to report an Anomaly!",
		SabotageWaitShift = "Wait for the 12:00 AM shift to start before unleashing an Anomaly (no charge used)!",
		SabotageBlackout = "Blackout is already active! Wait for power to return before pranking (no charge used)!",
		SabotageNoCharges = "No Prank Charges left! Unlock more in Night Shop or 7-Day Login.",
		SabotageCooldown = "Dark energy recharging! Wait %ds before spawning another Anomaly.",
		SabotageAllFull = "Every zone already has an active Anomaly!",
		GamepassUnlocked = "Unlocked night-shift gear: %s!",
		GamepassAlreadyOwned = "You already own this permanent night-shift pass!",
		GamepassNotReady = "This pass is temporarily unavailable (publish ID pending)!",
		ProductNotReady = "This item is temporarily unavailable (publish ID pending)!",
		ProductMonsterGranted = "GRANTED +3 ANOMALY PRANK CHARGES! Press [PRANK TEAM (G)] to trap your squad!",
		PowerAlreadyOn = "Store power is already on, no Fuse Box reset needed!",
		StaffAllHealthy = "All staff are healthy and awake, no Emergency Revive needed!",
		UpgradeAlreadyOwned = "You already permanently own this upgrade!",
		UpgradeBought = "Purchased with Night Pay: %s!",
		NotEnoughPay = "Not enough Night Pay! Need %d Pay (Current: %d).",
		GiftCooldown = "Please wait 1 second before trying another code!",
		GiftBlockedState = "Exit the Safe Locker / recover before redeeming a Giftcode!",
		GiftInvalid = "Invalid giftcode format!",
		GiftEmptyHint = "Enter a valid Giftcode (e.g. UPDATE11, MART247)!",
		GiftNotFound = "Code [%s] does not exist or has expired!",
		GiftProfileLoading = "Loading staff profile, please try again in a moment!",
		GiftAlreadyUsed = "You have already redeemed code [%s]!",
		GiftSuccessStatus = "Redeemed [%s]: %s!",
		GiftSuccessBanner = "GIFTCODE [%s]: Claimed %s!",
		QueueFullFast = "%s reached 5/5 staff! Countdown shortened to 3 seconds!",
		QueueTeleportFail = "Could not transfer to a shift server right now, please re-enter the queue!",
		QueueStartedStudio = "%s: Shift started inside the store (Studio / Local mode)!",
		SoftShutdownIncoming = "SERVER UPDATING! Automatically transferring your squad to a fresh server (data safe)...",
		SoftShutdownPendingLock = "Finalizing your saved profile before entering the new server (please wait a few seconds)...",
		SoftShutdownReturning = "Update ready! Returning you to a brand-new server now...",
	},
}

local function resolveLocalizedArg(lang: LanguageCode, value: unknown): unknown
	if type(value) ~= "string" then
		return value
	end
	if string.sub(value, 1, 6) == "@zone:" then
		local zId = string.sub(value, 7)
		if #zId == 0 then
			return LocaleConfig.Get(lang, "ZoneOutside")
		end
		return LocaleConfig.ZoneName(lang, zId)
	elseif string.sub(value, 1, 5) == "@mut:" then
		local mId = string.sub(value, 6)
		local spec = GameConfig.SHIFT_MUTATORS[mId]
		if spec then
			return " • " .. (if lang == "en" then spec.TitleEN else spec.Title)
		end
		return ""
	elseif string.sub(value, 1, 6) == "@mode:" then
		local modeId = string.sub(value, 7)
		local spec = GameConfig.DIFFICULTY_MODES[modeId]
		if spec then
			return if lang == "en" then spec.DisplayNameEN else spec.DisplayName
		end
		return modeId
	elseif string.sub(value, 1, 7) == "@scale:" then
		local scaleKey = string.sub(value, 8)
		local spec = GameConfig.SHIFT_SCALING[scaleKey]
		if spec then
			return if lang == "en" then spec.ModeLabelEN else spec.ModeLabel
		end
		return scaleKey
	elseif string.sub(value, 1, 6) == "@ping:" then
		local pingId = string.sub(value, 7)
		local spec = GameConfig.TEAM_PINGS[pingId]
		if spec then
			return if lang == "en" then spec.BannerVerbEN else spec.BannerVerb
		end
		return pingId
	elseif string.sub(value, 1, 6) == "@skin:" then
		local skinId = string.sub(value, 7)
		local spec = GameConfig.FLASHLIGHT_SKINS[skinId]
		if spec then
			return if lang == "en" then spec.DisplayNameEN else spec.DisplayNameVI
		end
		return skinId
	elseif string.sub(value, 1, 5) == "@upg:" then
		local upgId = string.sub(value, 6)
		local spec = GameConfig.STAFF_UPGRADES[upgId]
		if spec then
			return if lang == "en" then spec.DisplayNameEN else spec.DisplayName
		end
		return upgId
	elseif string.sub(value, 1, 6) == "@pass:" then
		local passKey = string.sub(value, 7)
		local info = MonetizationConfig.GAMEPASSES[passKey]
		if info then
			return if lang == "en" then info.DisplayNameEN else info.DisplayName
		end
		return passKey
	elseif string.sub(value, 1, 6) == "@code:" then
		local codeKey = string.sub(value, 7)
		local spec = GameConfig.GIFTCODES[codeKey]
		if spec then
			return if lang == "en" then spec.RewardDescriptionEN else spec.RewardDescription
		end
		return codeKey
	elseif string.sub(value, 1, 7) == "@login:" then
		local dayNum = tonumber(string.sub(value, 8)) or 1
		local spec = GameConfig.DAILY_LOGIN_REWARDS[dayNum]
		if spec then
			return if lang == "en" then spec.LabelEN else spec.Label
		end
		return value
	elseif string.sub(value, 1, 7) == "@quest:" then
		local qId = string.sub(value, 8)
		for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
			if qSpec.Id == qId then
				return if lang == "en" then qSpec.TitleEN else qSpec.Title
			end
		end
		return qId
	elseif string.sub(value, 1, 10) == "@questrew:" then
		local qId = string.sub(value, 11)
		for _, qSpec in ipairs(GameConfig.DAILY_QUESTS) do
			if qSpec.Id == qId then
				return if lang == "en" then qSpec.RewardTextEN else qSpec.RewardText
			end
		end
		return qId
	elseif string.sub(value, 1, 6) == "@anom:" then
		local aId = string.sub(value, 7)
		return LocaleConfig.AnomalyTitle(lang, aId)
	elseif string.sub(value, 1, 11) == "@milestone:" then
		local mId = string.sub(value, 12)
		for _, spec in ipairs(GameConfig.ANOMALY_INDEX_MILESTONES) do
			if spec.Id == mId then
				return if lang == "en" then spec.RewardTitleEN else spec.RewardTitle
			end
		end
		return mId
	elseif string.sub(value, 1, 6) == "@task:" then
		local tName = string.sub(value, 7)
		return LocaleConfig.TaskLabel(lang, tName)
	elseif string.sub(value, 1, 6) == "@role:" then
		local rKey = string.sub(value, 7)
		if rKey == "System" then
			return if lang == "en" then "System" else "Hệ thống"
		elseif rKey == "Dawn" then
			return if lang == "en" then "06:00 AM Dawn" else "Bình Minh 06:00 AM"
		elseif rKey == "NewShift" then
			return if lang == "en" then "New Shift" else "Ca Trực Mới"
		elseif rKey == "AutoShutoff" then
			return if lang == "en" then "Auto Breaker" else "Hệ Thống Tự Ngắt"
		end
		return rKey
	end
	return value
end

function LocaleConfig.AnomalyTitle(lang: LanguageCode, anomalyId: string): string
	for _, spec in ipairs(GameConfig.ANOMALIES) do
		if spec.Id == anomalyId then
			return if lang == "en" then spec.TitleEN else spec.Title
		end
	end
	return anomalyId
end

function LocaleConfig.TaskLabel(lang: LanguageCode, taskName: string): string
	local entry = GameConfig.TASK_LABELS[taskName]
	if entry then
		return if lang == "en" then entry.EN else entry.VI
	end
	return if lang == "en" then "Night Shift Task" else "Làm Việc Ca Đêm"
end

function LocaleConfig.MutatorTitle(lang: LanguageCode, mutatorId: string): string
	local spec = GameConfig.SHIFT_MUTATORS[mutatorId]
	if spec then
		return if lang == "en" then spec.TitleEN else spec.Title
	end
	return ""
end

function LocaleConfig.FormatBanner(lang: LanguageCode, key: string, args: { unknown }?): string
	local tbl = BANNER_TEMPLATES[lang] or BANNER_TEMPLATES.vi
	local tmpl = tbl[key] or BANNER_TEMPLATES.vi[key]
	if not tmpl then
		return key
	end
	if args and #args > 0 then
		local resolved: { unknown } = {}
		for i, v in ipairs(args) do
			resolved[i] = resolveLocalizedArg(lang, v)
		end
		local ok, formatted = pcall(string.format, tmpl, table.unpack(resolved))
		if ok and type(formatted) == "string" then
			return formatted
		end
	end
	return tmpl
end

return LocaleConfig
