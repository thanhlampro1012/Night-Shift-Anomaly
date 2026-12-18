# GIAI ĐOẠN 1 & 2: TỪ PROTOTYPE GREYBOX ĐẾN SIÊU THỊ 3D & ÂM THANH (GAME 06 - CA TRỰC ĐÊM)

## 1. Kiểm Chứng Core Loop Trong 5 Phút (Tuần 1)
1. Mở `Night_Shift_Anomaly_MVP.rbxlx` trong Roblox Studio -> bật `View` -> `Output`.
2. Lưu Place nháp lên Roblox (`Private`) -> `Game Settings` -> `Security` -> bật **`Enable Studio Access to API Services` = ON**.
3. Nhấn `Play (F5)` và nghiệm thu 6 tính năng cốt lõi:
   - [ ] Đi qua cả 5 khu vực trong siêu thị: dòng `VỊ TRÍ:` trên màn hình CCTV chuyển đổi mượt giữa 5 khu vực, không còn khoảng trống báo `"Sảnh Ngoài"` bên trong cửa hàng.
   - [ ] Giữ `E` tại các ô xanh lá để làm nhiệm vụ KPI và nhận `+15 Lương Đêm`.
   - [ ] Mở `SHOP CA ĐÊM`, bấm kích hoạt thử miễn phí `Máy Đo Từ Trường EMF` và `+3 Lượt Tạo Dị Thường` -> đóng bảng bằng nút `[X]`.
   - [ ] Bấm phím `G` (`HÙ BẠN BÈ`) để tạo ngay 1 Dị thường tại khu đang đứng, thử bấm `G` lần nữa ngay lập tức để kiểm tra bộ đếm Cooldown `15 giây`.
   - [ ] Quan sát khoảng cách trên `MÁY DÒ EMF` giảm dần khi tiến sát tới đúng món đồ bị biến đổi -> bấm `R` hóa giải nhận `+35 Lương Đêm`.
   - [ ] Để tích tụ đủ `3/3` Dị thường kích hoạt **Sập Cầu Dao**: chạy vào `Tủ Sắt An Toàn` giữ `E` nấp thử, sau đó bước ra kéo `Cầu Dao Điện Tổng` khôi phục ánh sáng!

## 2. Trang Trí Mô Hình 3D Siêu Thị Mà Không Làm Hỏng Code (Tuần 2 – 3)
1. Ở chế độ Edit, mở `Command Bar`, dán nội dung file `STUDIO_COMMAND_BAR_BUILD_MAP.luau` và nhấn `Enter`.
2. Trang trí thêm các kệ bánh kẹo, quầy mì ly, tủ kem, cửa ra vào kiểu chuỗi cửa hàng tiện lợi châu Á (phong cách **Retro Low-Poly** hoặc **Stylized Roblox Studs** rất nhẹ cho điện thoại).
3. Giữ nguyên tên các đối tượng trong `ConvenienceStore.AnomalyProps`, `CeilingLights`, `FuseBox`, `SafeLockers` và `TaskPoints` theo danh sách trong `AGENTS.md`.
