# BÁO CÁO KIỂM ĐỊNH CHẤT LƯỢNG & NHẬT KÝ NÂNG CẤP v2.2 (GAME 06)

## 1. Các Lỗi Nghiêm Trọng Đã Phát Hiện & Khắc Phục Triệt Để

1. **[CRITICAL] Lỗi Điểm Mù Phân Vùng & Phạt Oan Báo Cáo Sai Ở Cửa Kính (`ShadowlessCustomer`):**
   - *Nguyên nhân bản cũ:* Khu `KeHangA` chỉ kéo dài tới `Z = +11`, trong khi bóng người `OutsideFigure` của `KeHangA` lại đặt ở ngoài cửa kính `Z = +30.5`, còn vùng `X = -6, Z = 24` sát cửa kính lại bị lấn sang `QuayThuNgan` (và khoảng `X in [-3, +3], Z in [11, 28]` không thuộc bất kỳ Zone nào -> báo `"Sảnh Ngoài"`). Khi người chơi thấy bóng người ngoài kính, bước lại gần cửa kính bấm `R` báo cáo thì bị Server tính là đứng ở `QuayThuNgan` hoặc `Sảnh Ngoài` và **phạt oan Báo Cáo Sai**!
   - *Đã khắc phục:* Quy hoạch lại 5 `ZONES` phủ khít 100% diện tích sàn `60x60` không còn bất kỳ khe hở nào, căn tọa độ `OutsideFigure` và `BrickedExitWall` nằm chính diện `KeHangA`, đồng thời bổ sung cơ chế kiểm tra kép theo bán kính `FocalPos` (`11.5 studs`) quanh vật thể dị thường và dùng chính `FocalPos` cho **Máy Đo EMF** để đo khoảng cách chính xác tới đúng đồ vật bị ám.

2. **[CRITICAL] Lỗi Mất Hiệu Ứng Dị Thường Đèn Đỏ Sau Khi Đóng Lại Cầu Dao (`Blackout` ghi đè `CeilingDistortion`):**
   - *Nguyên nhân bản cũ:* Khi `RestorePower` bật sáng lại siêu thị, hàm `setStoreLightingBlackout(false)` ép toàn bộ đèn trần về màu trắng. Nếu dị thường `CeilingDistortion` chưa nằm trong 2 dị thường được xóa miễn phí, nó vẫn tồn tại ngầm trong `activeByZone["HanhLangWC"]` nhưng bóng đèn lại màu trắng bình thường, khiến người chơi không thể nhìn thấy mà vẫn bị tích điểm sập cầu dao lần nữa!
   - *Đã khắc phục:* Gọi `AnomalyManager.ReapplyActiveVisuals()` ngay sau khi khôi phục ánh sáng trần nhà.

3. **[CRITICAL] Lỗi Trốn Chung Tủ Đồ, Kẹt Thuộc Tính Khi Chết & Không Thể Thua Ca Trực:**
   - *Nguyên nhân bản cũ:* Nhiều người chơi chui chung 1 tủ sắt đè trạng thái lên nhau; người chơi bị Thực Thể giết tự động hồi sinh miễn phí sau 5 giây và đến `06:00 AM` vẫn được tính Thắng Ca Trực 100%, làm mất độ căng thẳng sinh tồn và khiến gói Robux `EmergencyRevive` vô tác dụng.
   - *Đã khắc phục:* Nâng lên **3 Tủ Sắt An Toàn** kiểm soát `OccupiedUserId` (1 người/tủ) + hàm `ForceExitLocker` dọn sạch trạng thái; bổ sung module mới `src/server/StaffHealthManager.luau` quản lý trạng thái **Ngất Xỉu (`IsKnockedOut`)**, cho đồng đội giữ `E` cứu nhau và xử **Thua Ca Trực (Team Wipe)** nếu cả đội cùng gục quá `8 giây`.

4. **[GAMEPLAY & MONETIZATION] Mở Rộng Lên 20 Kịch Bản Dị Thường 3D, Cooldown Hù Bạn 15s & Idempotent Receipt:**
   - *Đã khắc phục:* Nâng cấp từ 12 lên **20 kịch bản Dị thường 3D chạy thật** (đủ 4 kịch bản mỗi khu vực, có cả hoạt ảnh kim đồng hồ quay ngược thời gian thực), bổ sung đúng Cooldown `15 giây` cho nút `Hù Bạn Bè [G]`, lưu biên lai `ProcessReceipt` chống trùng vào `DataStore`, thêm âm thanh 3D siêu thị và nâng cấp `ShiftHUD` với `UIScale` co giãn tự động trên Mobile + nút `[X]` đóng Shop.

## 2. Hoàn Thiện Trọn Vẹn Chuẩn MVP Thương Mại (Bản v2.1 – v2.2)
5. **[ECONOMY LOOP] Bổ sung Shop Tiêu Dùng `Lương Đêm` (`Đèn Pin Cao Áp`, `Bình Cà Phê Đêm`, `Đổi Lượt Hù Bạn`) & Bảng Tên Thăng Cấp 3D + Bảng Tên Vàng VIP:** Khép kín 100% mục đích tích lũy tiền `Lương Đêm` và khớp hoàn toàn với quyền lợi `SeniorStaffVIP` trong lộ trình Giai đoạn 3.
6. **[AI PATHING] Nâng cấp AI Thực Thể định tuyến qua khung cửa (`computeSmartPursuitPoint`):** Triệt tiêu hiện tượng quái đi xuyên vách tường bê tông giữa `Kho Lạnh` và `Hành Lang WC`.
7. **[HARDENING] Bảo vệ `LoadedFromStore` chống mất dữ liệu, khóa nhảy R15/R6 (`JumpHeight` + `Jumping`), chặn trừ lượt Hù Bạn khi đang Sập Cầu Dao và chặn mua nhầm gói tiêu hao Robux.**
