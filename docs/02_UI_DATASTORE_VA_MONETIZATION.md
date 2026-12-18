# GIAI ĐOẠN 3: GIAO DIỆN MOBILE CCTV, DATASTORE & KIẾM ROBUX (GAME 06)

## 1. Bảng Giá Gamepass & Developer Products Đề Xuất (Nhớ Bật Regional Pricing!)

| Tên Gói Trên Roblox | Phân Loại | Giá Gốc Đề Xuất | Khóa Trong `MonetizationConfig.luau` | Tác Dụng Thực Tế Trong Game |
| :--- | :---: | :---: | :--- | :--- |
| **Máy Đo Từ Trường EMF** | Gamepass | `129 Robux` | `EMFDetectorPass` | Báo khoảng cách chính xác tới vật thể nhiễm Dị thường gần nhất |
| **Thẻ Nhân Viên Cấp Cao** | Gamepass | `149 Robux` | `SeniorStaffVIP` | Nhận `x1.5` Lương Đêm cho mọi việc vặt, báo cáo và hoàn thành ca |
| **Giày Chạy Êm Ca Đêm** | Gamepass | `79 Robux` | `SprintShoesPass` | Tăng tốc chạy lên `19.5` (nhanh hơn Thực Thể `17.5`) để cắt đuôi |
| **Tạo Dị Thường Hù Bạn (+3)** | Dev Product | `49 Robux` | `BecomeMonsterNext` | Cộng `+3` lượt chủ động thả Dị thường bẫy bạn bè (lưu vào DataStore!) |
| **Đóng Cầu Dao Tức Thì** | Dev Product | `35 Robux` | `InstantPowerOn` | Bật sáng toàn siêu thị & trục xuất Thực Thể ngay lập tức |
| **Hồi Sức Toàn Đội** | Dev Product | `29 Robux` | `EmergencyRevive` | Cứu toàn bộ nhân viên đang ngất dậy `100% HP` (cứu thua Team Wipe!) |

## 2. Checklist Chuyển Đổi Sang Bản Phát Hành Thật (`LIVE`)
1. Điền toàn bộ ID thật từ Creator Hub vào `src/shared/MonetizationConfig.luau`.
2. Đổi `MonetizationConfig.DEV_FREE_TEST_IN_STUDIO = false`.
3. Đổi `DATASTORE_NAME = "NightShiftAnomaly_LIVE_v1"` trong `src/server/DataManager.luau` để mở bảng xếp hạng mới sạch sẽ.
