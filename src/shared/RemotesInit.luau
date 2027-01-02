--!strict
-- Quản lý khởi tạo và truy xuất RemoteEvent cho Game 6: Ca Trực Đêm Bất Thường

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RemotesInit = {}

local REMOTE_NAMES = {
	"ShiftStateUpdate", -- Server -> Client: Giờ ca trực, KPI, Số dị thường, Trạng thái điện, EMF, khoảng cách Quái
	"ReportAnomalyRequest", -- Client -> Server: Báo cáo khu vực người chơi đang đứng có Dị thường [R]
	"TriggerSabotageRequest", -- Client -> Server: Thả Dị thường hù bạn bè [G] (Cooldown 15s)
	"ShiftAlertBanner", -- Server -> Client: Thông báo sự kiện kinh dị / tiền thưởng
	"ShopPurchaseRequest", -- Client -> Server: Mua Gamepass / Developer Product
	"PlayerPerksSync", -- Server -> Client: Đồng bộ quyền lợi EMF / Đèn pin / Lượt tạo dị thường
	"BuyStaffUpgradeRequest", -- Client -> Server: Dùng Lương Đêm mua nâng cấp F2P trong Shop Ca Đêm
	"ShiftSummaryUpdate", -- Server -> Client: Bảng tổng kết cuối ca 06:00 AM / Thua ca & vinh danh MVP
	"RedeemGiftcodeRequest", -- Client -> Server: Gửi mã Giftcode cộng đồng để Server xác thực
	"RedeemGiftcodeResult", -- Server -> Client: Phản hồi kết quả nhập Giftcode ngay trong Shop Ca Đêm
	"ProgressionSync", -- Server -> Client: Đồng bộ Sổ Tay 0/40, Điểm Danh 7 ngày, Nhiệm Vụ Ngày & Phiếu Độ Khó
	"ClaimDailyLoginRequest", -- Client -> Server: Nhận thưởng chuỗi Điểm Danh 7 ngày
	"ClaimDailyQuestRequest", -- Client -> Server: Nhận thưởng Nhiệm Vụ Ngày đã hoàn thành
	"VoteDifficultyRequest", -- Client -> Server: Bỏ phiếu chế độ Ca Thường / Ca Tăng Ca (Nightmare)
	"TeamPingRequest", -- Client -> Server: Ping tín hiệu đồng đội 1 chạm (Dị thường / Cứu tôi / Về Tủ Sắt)
	"UpdateSettingsRequest", -- Client -> Server: Lưu cài đặt cá nhân (Âm lượng SFX, Rung Cam, Đồ họa 1-3, Ngôn ngữ)
	"FlashlightSkinRequest", -- Client -> Server: Mua hoặc trang bị Skin màu ánh đèn pin bằng Lương Đêm
	"StudioQACommandRequest", -- Client -> Server (CHỈ HOẠT ĐỘNG TRONG STUDIO): Lệnh test nhanh QA
}

function RemotesInit.GetFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
	if not folder then
		if RunService:IsServer() then
			local created = Instance.new("Folder")
			created.Name = "Remotes"
			created.Parent = ReplicatedStorage
			folder = created
		else
			folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
		end
	end

	if RunService:IsServer() and folder then
		for _, remoteName in ipairs(REMOTE_NAMES) do
			if not folder:FindFirstChild(remoteName) then
				local remote = Instance.new("RemoteEvent")
				remote.Name = remoteName
				remote.Parent = folder
			end
		end
	end

	return folder :: Folder
end

function RemotesInit.GetEvent(name: string): RemoteEvent
	local folder = RemotesInit.GetFolder()
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name) :: RemoteEvent?
		if existing then
			return existing
		end
		local created = Instance.new("RemoteEvent")
		created.Name = name
		created.Parent = folder
		return created
	else
		return folder:WaitForChild(name) :: RemoteEvent
	end
end

return RemotesInit
