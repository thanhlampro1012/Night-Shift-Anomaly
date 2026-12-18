# PLAYBOOK PROMPTS MẪU DÀNH RIÊNG CHO ANTIGRAVITY IDE (GAME 06)

Khi mở thư mục `Game_06_Night_Shift_Anomaly` trong **Antigravity IDE**, AI sẽ tự động tuân thủ hợp đồng kiến trúc trong `AGENTS.md`. Copy-paste các prompt dưới đây để mở rộng nội dung hàng tuần cực nhanh:

### Prompt 1 — Nâng Từ 20 Lên 30 Kịch Bản Dị Thường 3D Cho Bản Update Tuần 1
> "Đọc `AGENTS.md`, `src/shared/GameConfig.luau`, `src/server/StoreBuilder.luau` và `src/server/AnomalyManager.luau`. Theo đúng quy trình 3 bước trong `AGENTS.md`, hãy thêm 10 kịch bản Dị thường 3D mới (2 kịch bản cho mỗi khu vực trong 5 khu vực) sao cho mọi biến đổi đều tự động lưu và khôi phục hoàn hảo qua bảng `baseline`."

### Prompt 2 — Thêm Hệ Thống Mở Khóa Đồng Phục & Danh Hiệu Bằng Lương Đêm
> "Đọc `AGENTS.md`, `src/server/DataManager.luau` và `src/client/ShiftHUD.client.luau`. Hãy thêm một tab Đổi Thưởng Lương Đêm cho phép nhân viên dùng `NightPay` tích lũy để mở khóa các danh hiệu `BillboardGui` trên đầu nhân vật (`Thực Tập Sinh`, `Trưởng Ca Đêm - 300 Lương`, `Thợ Săn Dị Thường - 800 Lương`) và lưu vĩnh viễn vào `StaffProfile`."

### Prompt 3 — Thêm Màn Hình Bảng Tổng Kết Cuối Ca (06:00 AM Shift Summary Card)
> "Đọc `src/server/Main.server.luau`, `src/shared/RemotesInit.luau` và `src/client/ShiftHUD.client.luau`. Khi kết thúc ca trực lúc `06:00 AM`, hãy gửi bảng thống kê đóng góp của từng nhân viên trong phòng (Số KPI hoàn thành, Số Dị thường phát hiện đúng, Số lần cứu đồng đội) lên một thẻ tổng kết đẹp mắt trong 8 giây nghỉ giữa ca."
