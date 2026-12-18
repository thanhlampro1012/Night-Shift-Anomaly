# GAME DESIGN DOCUMENT (GDD v2.2): CA TRỰC ĐÊM BẤT THƯỜNG (*NIGHT SHIFT ANOMALY*)

## 1. Tổng Quan Dự Án
- **Thể loại:** Kinh dị tinh mắt tổ đội (*Co-op Observation Micro-Horror*, 1–5 người chơi/ca trực).
- **Bối cảnh:** Ca trực từ **`12:00 AM` đến `06:00 AM`** (`4 phút 12 giây` thời gian thực/ca) tại cửa hàng tiện lợi 24/7 nằm sát bìa rừng.
- **Vòng lặp áp lực kép (Dual-Pressure Loop):**
  1. **KPI Việc Vặt (`10 nhiệm vụ`):** Nhân viên phải liên tục di chuyển qua 5 khu vực để quét hóa đơn, xếp lon nước, bổ sung hàng khô, kiểm kho lạnh và lau hành lang nhằm nhận thưởng KPI cuối ca.
  2. **Truy Tìm Dị Thường (`20 kịch bản 3D`):** Cứ mỗi `16–23 giây`, một đồ vật trong 5 khu vực âm thầm biến đổi. Nếu để tích tụ **`3/3 Dị thường`**, **Cầu Dao Tổng Sập (Blackout)** và *Thực Thể Ca Đêm* xuất hiện truy sát cho tới khi có người kéo lại `FuseBox` ở Hành Lang WC!

## 2. Mặt Bằng 5 Khu Vực Không Điểm Mù (`60x60 Studs`)
1. **`QuayThuNgan`** (`X: [-30, -11], Z: [-12, +28]`): Quầy tính tiền, máy thu ngân, đài radio, biển Neon 24/7, poster cà phê.
2. **`KeHangA`** (`X: [-11, +6], Z: [-12, +28]`): Hai dãy kệ đồ uống trung tâm và toàn bộ dải kính cường lực cửa chính.
3. **`KeHangB`** (`X: [+6, +30], Z: [-12, +28]`): Kệ đồ khô, ma-nơ-canh đồng phục và đồng hồ treo tường.
4. **`KhoLanh`** (`X: [-30, +2], Z: [-32, -12]`): Tủ đông cánh kính, 3 kiện hàng gỗ và camera giám sát kho.
5. **`HanhLangWC`** (`X: [+2, +30], Z: [-32, -12]`): Cầu dao điện tổng (`FuseBox`), 3 Tủ Sắt An Toàn (`SafeLocker_1..3`), gương hành lang và cây lau nhà.

## 3. Danh Sách 20 Kịch Bản Dị Thường 3D Đã Lập Trình Chạy Thật (4 Kịch Bản / Khu Vực)

### Khu 1 — Quầy Thu Ngân
1. **`PosterEyesRed`:** Poster quảng cáo sau quầy hóa đỏ máu kèm đôi mắt trắng phát sáng nhìn theo.
2. **`UpsideDownSign`:** Biển hiệu `24/7 MART` lật ngược 165 độ và đổi sang ánh tím dị giới.
3. **`GiantCashRegister`:** Máy tính tiền tự phình khổng lồ gấp 3 lần kích thước thật.
4. **`WhisperingRadio`:** Đài radio xoay lệch góc và phát sáng nhiễu sóng đỏ rực.

### Khu 2 — Kệ Hàng A & Cửa Kính Mặt Tiền
5. **`ExtraCreepyDrink`:** Xuất hiện bình chất lỏng tím đen phát sáng giữa kệ đồ uống.
6. **`ShadowlessCustomer`:** Bóng người cao gần 9 studs đứng bất động sát ngoài lớp kính mặt tiền nhìn vào.
7. **`BrickedFrontExit`:** Cửa kính lối ra chính bị bít kín hoàn toàn bởi một bức tường gạch đỏ thẫm.
8. **`InvertedDrinkRow`:** Toàn bộ 6 khay lon nước trên Kệ A hóa đỏ sẫm và lật nghiêng chúc ngược.

### Khu 3 — Kệ Hàng B (Đồ Khô)
9. **`MannequinHeadTurn`:** Đầu ma-nơ-canh đồng phục ngoảnh ngược 180 độ và phát sáng đỏ.
10. **`DuplicateMannequin`:** Mọc thêm một ma-nơ-canh bản sao màu đen đứng chắn giữa lối đi Kệ B.
11. **`WallClockBackwards`:** Đồng hồ treo tường phát sáng tím Neon và kim đồng hồ quay giật ngược liên tục.
12. **`GiantMannequin`:** Ma-nơ-canh đồng phục đột ngột kéo dài thân cao vọt chạm sát trần nhà.

### Khu 4 — Kho Lạnh Lưu Trữ
13. **`FloatingBoxes`:** Ba kiện hàng gỗ trong kho lạnh bay lơ lửng nghiêng ngả giữa không trung.
14. **`FlickeringFreezer`:** Tủ đông hóa băng tím phát sáng và cánh cửa kính bung lệch khỏi bản lề.
15. **`BlackCeilingIcicles`:** Ba khối nhũ băng đen rỉ xuống từ trần kho lạnh.
16. **`SecurityCamRedSpin`:** Camera an ninh góc trần kho lạnh hóa đỏ chói và gục thẳng ống kính xuống sàn.

### Khu 5 — Hành Lang WC & Cầu Dao
17. **`BloodFootprints`:** Chuỗi 4 vết chân đỏ phát quang dẫn dọc lối hành lang tới cầu dao.
18. **`CeilingDistortion`:** Bóng đèn huỳnh quang hành lang chuyển hẳn sang ánh sáng đỏ máu.
19. **`StandingFloatingMop`:** Cây lau nhà tự bay ra giữa hành lang, dựng thẳng đứng và phát sáng xanh ma trơi.
20. **`HauntedMirrorShadow`:** Mặt gương hành lang hóa đen kịt và hiện khuôn mặt trắng không ngũ quan nhìn ra.

## 4. Hệ Thống Ngất Xỉu, Cứu Đồng Đội & Thất Bại Ca Trực (`StaffHealthManager`)
- Khi bị *Thực Thể Ca Đêm* bắt kịp trong lúc sập cầu dao, nhân viên gục xuống trạng thái **Ngất Xỉu (`IsKnockedOut`)** thay vì tự hồi sinh miễn phí.
- Đồng đội còn tỉnh táo có thể nấp vào **3 Tủ Sắt An Toàn** (mỗi tủ chứa tối đa 1 người), chờ Thực Thể đi qua rồi chạy ra kéo `FuseBox` và giữ `E` cứu đồng đội dậy (`+10 Lương Đêm`).
- Nếu **tất cả nhân viên trong phòng đều bị ngất cùng lúc** quá `8 giây` (không ai bấm gói `Hồi Sức Toàn Đội`), Ca Trực lập tức xử **THẤT BẠI** và khởi động lại từ `12:00 AM`!

## 5. Vòng Lặp Kinh Tế Lương Đêm (F2P Progression) & Hệ Thống Cấp Bậc Nhân Viên
- **Shop Đổi Trang Bị Bằng Lương Đêm (`STAFF_UPGRADES`):**
  1. **Đèn Pin Cao Áp (`150 Lương Đêm` - Vĩnh viễn):** Tăng tầm chiếu đèn pin từ `54 -> 74 studs`, góc chiếu `56°` và độ sáng `3.5`.
  2. **Bình Cà Phê Đêm (`220 Lương Đêm` - Vĩnh viễn):** Tăng `+1.6 WalkSpeed` (cộng dồn trực tiếp với `Giày Chạy Êm` lên `21.1`).
  3. **Vé Hắc Ám Lẻ (`180 Lương Đêm` - Tiêu hao):** Đổi `+1 lượt` bấm nút `HÙ BẠN BÈ [G]` cho người chơi hệ cày chay trải nghiệm và kích thích nhu cầu mua gói `+3 lượt (49 Robux)`.
- **Bảng Tên 3D & Thăng Cấp Theo Số Ca Sống Sót (`STAFF_RANKS`):**
  - Hiển thị trực tiếp trên đầu nhân vật: `Thực Tập Sinh Ca Đêm (0 ca)` -> `Nhân Viên Chính Thức (3 ca)` -> `Trưởng Ca Đêm (10 ca)` -> `Thợ Săn Dị Thường (25 ca)` (Nhân viên sở hữu `SeniorStaffVIP` hiển thị nhãn `[VIP]` và **Bảng Tên Màu Vàng Hoàng Kim**).
- **AI Thực Thể Định Tuyến Qua Cửa (`Smart Doorway Pursuit`):** Khi sập cầu dao, Thực Thể tự động định tuyến vòng qua 2 khung cửa phòng sau (`X = -14.5` và `X = +15.5`) thay vì đi xuyên tường bê tông, cho phép người chơi khéo léo lách qua kệ hàng câu giờ cho đồng đội kéo `FuseBox`.
