# HƯỚNG DẪN CHI TIẾT TỪNG BƯỚC PUBLISH GAME "NIGHT SHIFT ANOMALY" LÊN ROBLOX PUBLIC (LIVE)

Tài liệu này hướng dẫn trọn bộ quy trình từ bản **Update 2.3 (Cinematic Gold)** hiện tại đến khi mở **Public** chính thức trên Roblox để mọi người trên PC, Điện thoại và Máy tính bảng đều vào chơi được mượt mà.

> **Thời gian ước tính:** ~45–60 phút (chủ yếu thao tác trên Roblox Studio & Roblox Creator Hub).
> **Điểm an tâm:** Toàn bộ 21 module Luau `--!strict`, 40 Dị thường 3D, DataStore 32 trường, `AnalyticsService`, `BadgeService`, `ProcessReceipt` và `SoftShutdownManager` đã được lập trình và kiểm định 13 lớp CI sẵn sàng.

---

## TỔNG QUAN LỘ TRÌNH 7 BƯỚC

- [ ] **Bước 1:** Test thực tế trong Roblox Studio (PC + Mobile Emulator + Local Server 2 người).
- [ ] **Bước 2:** Publish bản đầu tiên ở chế độ **Private** & cấu hình chuẩn Game Settings (Max 5 người, bật API Services).
- [ ] **Bước 3:** Tạo **3 Gamepasses**, **3 Developer Products** và **4 Badges** trên Roblox Creator Hub.
- [ ] **Bước 4:** Điền 10 ID thật + chuyển cấu hình LIVE + chạy 1 lệnh `python tools/build_release.py`.
- [ ] **Bước 5:** Publish bản LIVE, hoàn thành **Content Maturity Questionnaire (bắt buộc)**, cập nhật Icon/Thumbnail/Mô tả.
- [ ] **Bước 6:** Chuyển sang **Public**, test vào game thật trên Roblox Client & kiểm tra Console `F9`.
- [ ] **Bước 7:** Theo dõi Analytics 24h đầu & quy trình ra bản Update không mất người chơi.

---

## BƯỚC 1: TEST THỰC TẾ TRONG ROBLOX STUDIO (10–15 PHÚT)

Trước khi đưa lên mây, hãy kiểm tra trực tiếp cảm giác chơi trên máy:

1. Mở **Roblox Studio** → chọn **`File → Open from File...`** → mở tệp **`Night_Shift_Anomaly_MVP.rbxlx`** trong thư mục dự án.
2. Bấm **`Play (F5)`** và kiểm tra lần lượt bằng nút **`[QA STUDIO] TEST NHANH`** (góc phải màn hình):
   - Bấm **`SPAWN & TỚI DỊ THƯỜNG NÀY`** qua 5–10 Dị thường ở 5 khu vực, sau đó bấm **`[R]`** xác nhận thấy vòng sóng xanh lá 3D và cộng `Lương Đêm`.
   - Bấm **`TEST 03:00 AM`** 3 lần để nghe thử 3 kịch bản hù (Khách gõ kính / Radio nhiễu / Đập cửa Kho Lạnh).
   - Bấm **`BẬT SẬP CẦU DAO + QUÁI`** để xem Thực Thể hộp sọ 2 mắt đỏ, dải đèn sàn khẩn cấp, chạy trốn vào **Tủ Sắt `[E]`** nhìn qua khe gió, rồi giữ **`[E]`** kéo **Cầu Dao Điện**.
   - Bấm **`TUA 05:57 AM`** để kiểm tra ánh rạng đông ngoài cửa kính và Thẻ Tổng Kết `06:00 AM` + thưởng `Ca Hoàn Hảo (+30)`.
   - Mở **`CÀI ĐẶT`**: thử đổi **`NGÔN NGỮ: VI ↔ EN`**, bật/tắt **`LOW-SPEC`**, giảm/tăng **`ÂM LƯỢNG SFX`**, mở/đóng **Radar `[M]`**, xem **CCTV `[E]`** tại Quầy Thu Ngân.
   - Mở **`SHOP CA ĐÊM`**: nhập thử 3 Giftcode `UPDATE11`, `MART247`, `ANOMALYHUNTER` và mua thử 1 Skin đèn pin.
3. **Test giao diện Điện thoại (Mobile):**
   - Trong Roblox Studio, vào tab **`Test → Device`** → chọn **iPhone SE**, **iPhone 14**, hoặc **Generic Phone** → kiểm tra không nút nào bị chồng lên nhau và nút Shop hiển thị rõ số dư `Lương Đêm`.
4. **Test Co-op 2 người (khuyến nghị):**
   - Vào tab **`Test → Clients and Servers`** → chọn **`2 Players`** → bấm **`Start`** → kiểm tra 2 người vào cùng phòng, thử Quick-Ping, thử 1 người bị ngất ngồi sụp và người kia giữ `[E]` đỡ dậy, thử tranh cùng 1 Tủ Sắt.

> **Lưu ý nếu muốn chỉnh trang trí 3D thêm trong Studio:** Đọc kỹ danh sách tên Instance neo cứng trong `AGENTS.md` — **tuyệt đối không đổi tên** `ConvenienceStore`, `CeilingLights`, `FuseBox`, `SafeLockers`, `TaskPoints`, `AnomalyProps`.

---

## BƯỚC 2: PUBLISH LẦN ĐẦU (PRIVATE) & CẤU HÌNH GAME SETTINGS

Roblox yêu cầu Experience phải được lưu lên mây trước thì mới tạo được Gamepass, Developer Product và Badge.

1. Trong Roblox Studio (đang mở `Night_Shift_Anomaly_MVP.rbxlx`), bấm **`File → Publish to Roblox...`**
2. Chọn **`Create new game`** (tạo Experience mới):
   - **Name:** `Night Shift Anomaly [24/7 Horror] 🔦` (hoặc `Ca Trực Đêm Bất Thường | Night Shift Anomaly`)
   - **Creator:** Chọn tài khoản cá nhân hoặc Group phát hành của bạn.
   - **Devices:** Tích chọn đủ **Computer, Phone, Tablet**.
   - Bấm **`Create`**.
3. Sau khi Publish xong, mở **`Home → Game Settings`** trong Roblox Studio và cài đặt đúng các mục sau:
   - **Permissions:** Đặt tạm **`Private`** (chỉ mình bạn vào được trong lúc gắn ID).
   - **Security:**
     - ✅ **BẬT `Enable Studio Access to API Services`** *(BẮT BUỘC để DataStore, BXH Toàn Cầu `OrderedDataStore` và `AnalyticsService` hoạt động).*
     - ✅ **BẬT `Allow HTTP Requests`** *(tùy chọn, không bắt buộc nhưng nên giữ sạch).*
   - **Places → chọn Start Place → Edit:**
     - **Maximum Player Count:** Đặt **`5`** *(khớp chuẩn thiết kế tổ đội 1–5 nhân viên và 3 Tủ Sắt An Toàn; chỉ tăng lên `20` nếu sau này bạn bật Sảnh Ghép Ca `ENABLE_LOBBY_QUEUE = true`)*.
     - **Server Fill:** Chọn **`Roblox optimizes server fill for me`** (tự ghép đầy phòng 3–5 người cho vui).
   - **Avatar:** Chọn **R15** (Standard), giữ nguyên ngoại hình nhân vật người chơi.
   - Bấm **`Save`**.

---

## BƯỚC 3: TẠO 3 GAMEPASSES, 3 DEVELOPER PRODUCTS & 4 BADGES TRÊN CREATOR HUB

Truy cập **https://create.roblox.com/dashboard/creations** → bấm vào Experience **Night Shift Anomaly** vừa tạo.

### 3A. Tạo 3 Gamepasses (`Monetization → Passes → Create a Pass`)
Tạo lần lượt 3 Pass sau (upload ảnh vuông `512×512` bất kỳ cho từng món, sau khi tạo bấm vào Pass → tab **`Sales`** → bật **`Item for Sale`** → điền giá Robux → bấm **`Save Changes`** → copy **Pass ID** trên thanh URL hoặc dấu `... → Copy Asset ID`):

| Key trong mã nguồn | Tên hiển thị gợi ý | Giá Robux gợi ý | Tác dụng trong game | Ghi lại ID thật |
| :--- | :--- | :---: | :--- | :--- |
| `EMFDetectorPass` | `EMF Anomaly Detector / Máy Đo Từ Trường EMF` | **129 R$** | Đo khoảng cách tới vật thể nhiễm Dị thường gần nhất + tiếng tít EMF | `____________` |
| `SeniorStaffVIP` | `Senior Staff VIP (x1.5 Pay) / Thẻ Nhân Viên VIP` | **149 R$** | Nhân x1.5 Lương Đêm mọi hoạt động + huy hiệu `[VIP]` vàng | `____________` |
| `SprintShoesPass` | `Quiet Sprint Shoes (+20% Speed) / Giày Chạy Êm` | **79 R$** | Tăng tốc độ chạy thoát Thực Thể khi Sập Cầu Dao | `____________` |

### 3B. Tạo 3 Developer Products (`Monetization → Developer Products → Create a Developer Product`)
Tạo lần lượt 3 gói tiêu hao sau, điền giá Robux và copy **Developer Product ID**:

| Key trong mã nguồn | Tên hiển thị gợi ý | Giá Robux gợi ý | Tác dụng trong game (`ProcessReceipt`) | Ghi lại ID thật |
| :--- | :--- | :---: | :--- | :--- |
| `BecomeMonsterNext` | `+3 Anomaly Prank Charges / +3 Lượt Hù Bạn Bè` | **49 R$** | Cộng ngay `+3` lượt thả Dị thường bẫy đồng đội `[G]` | `____________` |
| `InstantPowerOn` | `Instant Fuse Box Reset / Đóng Cầu Dao Tức Thì` | **35 R$** | Bật sáng toàn bộ siêu thị & trục xuất Thực Thể tức thì | `____________` |
| `EmergencyRevive` | `Emergency Squad Revive / Hồi Sức Toàn Đội` | **29 R$** | Hồi sinh 100% máu cho toàn bộ nhân viên đang ngất | `____________` |

> **Lưu ý về giá nút nhanh trên HUD:** Nếu bạn thay đổi giá `InstantPowerOn` (mặc định `35R$`) hoặc `EmergencyRevive` (mặc định `29R$`) khác với bảng trên, nhớ cập nhật đồng bộ chữ `35R$` / `29R$` tại khóa `BtnQuickPower` & `BtnQuickRevive` trong `src/shared/LocaleConfig.luau`.

### 3C. Tạo 4 Badges (`Engagement → Badges → Create a Badge`)
Roblox miễn phí tạo 5 Badge mỗi ngày! Upload ảnh `512×512` và copy **Badge ID** của 4 huy hiệu sau:

| Key trong `GameConfig.BADGES` | Tên Badge gợi ý | Điều kiện tự động trao | Ghi lại ID thật |
| :--- | :--- | :--- | :--- |
| `FirstShiftSurvived` | `First Shift Survived / Ca Trực Đầu Tiên` | Sống sót lần đầu tới `06:00 AM` | `____________` |
| `NightmareSurvivor` | `Nightmare Survivor / Sống Sót Ca Tăng Ca` | Sống sót tới `06:00 AM` ở chế độ `Nightmare x1.5` | `____________` |
| `AnomalyLegend40` | `40/40 Anomaly Legend / Huyền Thoại 40/40` | Khám phá đủ 40/40 Dị thường trong Sổ Tay | `____________` |
| `ShiftMVP` | `Night Shift MVP / Nhân Viên Xuất Sắc Nhất Ca` | Đạt điểm đóng góp cao nhất trong 1 ca thắng | `____________` |

---

## BƯỚC 4: GẮN 10 ID THẬT, CHUYỂN CHẾ ĐỘ LIVE & BUILD 1-LỆNH

Bạn có thể **tự sửa 3 tệp dưới đây** (hoặc gửi thẳng 10 con số ID vào khung chat Antigravity IDE để AI điền và kiểm định tự động):

1. Mở **`src/shared/MonetizationConfig.luau`**:
   - Đặt `MonetizationConfig.DEV_FREE_TEST_IN_STUDIO = false`
   - Thay `Id = 0` bằng 6 ID số thật tương ứng cho 3 Gamepasses (`EMFDetectorPass`, `SeniorStaffVIP`, `SprintShoesPass`) và 3 Developer Products (`BecomeMonsterNext`, `InstantPowerOn`, `EmergencyRevive`).
2. Mở **`src/shared/GameConfig.luau`** (mục `GameConfig.BADGES` gần cuối tệp):
   - Thay `Id = 0` bằng 4 Badge ID thật tương ứng (`FirstShiftSurvived`, `NightmareSurvivor`, `AnomalyLegend40`, `ShiftMVP`).
3. Mở **`src/server/DataManager.luau`** (dòng 21):
   - Đổi `local DATASTORE_NAME = "NightShiftAnomaly_Data_v2"` thành:
     ```lua
     local DATASTORE_NAME = "NightShiftAnomaly_LIVE_v1"
     ```
     *(Mục đích: mở bảng lưu dữ liệu sạch hoàn toàn cho người chơi thật ngày ra mắt, không lẫn dữ liệu test Studio).*
4. Chạy đúng **1 lệnh** trong Terminal tại thư mục dự án:
   ```powershell
   python tools/build_release.py
   ```
5. **Bắt buộc xác nhận kết quả Terminal hiển thị đủ 3 dòng xanh sau:**
   - `Results: 0 errors, 0 warnings, 0 parse errors` (`selene`)
   - `[VERIFY PASSED] 21 Luau strict modules, 40 Anomalies, 18 RemoteEvents, 2 Roblox XML packages (100% source parity) OK!`
   - `[GO-LIVE STATUS] DEV_FREE_TEST_IN_STUDIO=False | DATASTORE='NightShiftAnomaly_LIVE_v1' | MonetizationIDs=6/6 | BadgeIDs=4/4`

---

## BƯỚC 5: PUBLISH BẢN LIVE, ĐIỀN QUESTIONNAIRE (BẮT BUỘC) & TRANG TRÍ TRANG GAME

### 5A. Đẩy bản build LIVE lên Roblox
1. Mở lại tệp **`Night_Shift_Anomaly_MVP.rbxlx`** mới vừa build bằng Roblox Studio.
2. Chọn **`File → Publish to Roblox`** (hoặc `Publish to Roblox As...` → chọn đè lên đúng Experience **Night Shift Anomaly** ở Bước 2).
   > **Mẹo:** Nếu bạn đang dùng plugin Rojo trong Studio, chỉ cần chạy `rojo serve default.project.json` → Connect → rồi bấm `File → Publish to Roblox` là đồng bộ thẳng!

### 5B. Hoàn thành Content Maturity Questionnaire *(BẮT BUỘC — Không điền không Public được!)*
1. Vào **Creator Hub → Creations → Night Shift Anomaly → Audience → Questionnaire**.
2. Điền trung thực theo đúng nội dung game:
   - **Violence / Blood:** Không có máu me bạo lực chân thực (chỉ có đánh ngất/hồi sinh đồng đội và dấu màu đỏ trừu tượng).
   - **Fear / Horror:** Chọn mức nhẹ/vừa (*Mild / Repeated mild scare elements*, không có hình ảnh ghê rợn thực tế).
   - **Gambling / Lootboxes:** Chọn **No** (100% mua trực tiếp rõ ràng, không quay hũ ngẫu nhiên).
   - **Alcohol / Tobacco / Profanity:** Chọn **No**.
3. Bấm **`Submit`** → Roblox sẽ tự cấp nhãn **Content Maturity (`Minimal` hoặc `Mild`)**, giúp game hiển thị rộng rãi tới hầu hết người chơi trên nền tảng.

### 5C. Hoàn thiện Ảnh Bìa, Thumbnail & Mô Tả (Tăng Tỉ Lệ Bấm Chơi CTR)
Vào **Creator Hub → Creations → Night Shift Anomaly → Places / Experience Settings**:

1. **Game Icon (`1:1` — đã tạo sẵn trong `assets/game_icon.jpg`, `1024×1024 px`):** Upload trực tiếp tệp **`assets/game_icon.jpg`** (nhân viên rọi đèn pin trước cửa kính mưa `24/7` kèm Thực Thể hộp sọ 2 mắt đỏ rình phía sau).
2. **Thumbnails (`16:9` — đã tạo sẵn 2 ảnh Hero trong thư mục `assets/`, `1920×1080 px`):**
   - *Ảnh 1 (Hero — upload sẵn):* **`assets/game_thumbnail.jpg`** — Nhân viên rọi đèn pin đối diện Thực Thể mắt đỏ giữa dải đèn sàn khẩn cấp đỏ + đồng hồ `03:00` + bóng người ngoài kính mưa.
   - *Ảnh 2 (Blackout Co-op — upload sẵn):* **`assets/game_thumbnail_blackout.jpg`** — 2 nhân viên trốn Tủ Sắt trong pha Sập Điện, cầu dao tóe lửa, màn hình CCTV báo `ANOMALY`, Ma-nơ-canh & Thực Thể truy lùng.
   - *Ảnh 3–4 (Tùy chọn chụp thêm in-game khi chạy F5):* Góc nhìn khe thông gió Tủ Sắt khi Thực Thể đi ngang qua & màn hình CCTV 5 góc quay tại Quầy Thu Ngân.
3. **Mẫu Mô Tả Game Chuẩn Song Ngữ (copy dán trực tiếp vào Description):**
   ```text
   🔦 NIGHT SHIFT ANOMALY | CA TRỰC ĐÊM BẤT THƯỜNG (1–5 CO-OP HORROR)

   Can you survive the 12:00 AM – 06:00 AM night shift at a haunted 24/7 convenience store?
   Bạn có sống sót qua ca trực đêm 12:00 AM – 06:00 AM tại siêu thị tiện lợi 24/7 bị ám?

   👁️ SPOT 40+ 3D ANOMALIES: Watch 5 zones (in person or on Cashier CCTV [E]) and press [R] before 3 anomalies trigger a POWER BLACKOUT!
   🏃 SURVIVE THE STALKER: When the lights go out, follow the red emergency floor lights, hide in Safe Lockers [E], or reset the Fuse Box!
   🤝 100% FREE-TO-PLAY CO-OP: Complete tasks [E], revive downed teammates, unlock 5 Flashlight Skins & upgrades with Night Pay, and invite friends for +30% Pay!
   ⭐ Supports English & Vietnamese (switch anytime in Settings).

   🎁 FREE LAUNCH GIFTCODES (Redeem in Night Shop):
   • UPDATE11 (+75 Night Pay)
   • MART247 (+80 Night Pay)
   • ANOMALYHUNTER (+1 Prank Team Charge [G])

   👍 Like & Favorite for new Anomaly updates every week!
   ```

---

## BƯỚC 6: MỞ PUBLIC & KIỂM TRA TRÊN ROBLOX CLIENT THẬT

1. Vào **Creator Hub → Creations → Night Shift Anomaly → Audience → Access Settings** (hoặc trong Roblox Studio `Game Settings → Permissions`):
   - Đổi trạng thái từ **Private** → **`Public`**.
   - Bấm **`Save Changes`**.
2. **Tự vào chơi bằng ứng dụng Roblox Player thật (trên PC và 1 máy Điện thoại):**
   - Xác nhận nút **`[QA STUDIO]` KHÔNG HIỆN** trên server LIVE (đã khóa cứng `RunService:IsStudio()`).
   - Bấm **`F9`** (mở Developer Console) → kiểm tra tab **Client** và **Server** **không có lỗi chữ đỏ**.
   - Kiểm tra âm thanh nghe rõ (mưa đêm ngoài kính, đèn huỳnh quang, tách đèn pin `[F]`, nhiệm vụ KPI, báo cáo `[R]`).
   - Thử bấm vào 1 Gamepass/Product trong Shop để chắc chắn hiện đúng khung xác nhận Robux thật (có thể bấm Cancel nếu không muốn tự mua).
   - Hoàn thành 1 nhiệm vụ KPI + đổi mã `MART247` → thoát game → vào lại xác nhận **`Lương Đêm` vẫn được lưu giữ** trên `"NightShiftAnomaly_LIVE_v1"`.
   - Rủ 1–2 bạn bè cùng vào chơi trọn 1 ca tới `06:00 AM` để xác nhận **Friend Boost `+10%`**, **Huy hiệu `FirstShiftSurvived`** và **BXH 3D Toàn Cầu** cập nhật chuẩn.

---

## BƯỚC 7: THEO DÕI SAU RA MẮT & QUY TRÌNH CẬP NHẬT KHÔNG MẤT NGƯỜI CHƠI

### 7A. Theo dõi 3 bảng chỉ số vàng trên Creator Hub (24h–72h đầu)
Vào **Creator Hub → Analytics**:
1. **Onboarding Funnel:** Xem tỉ lệ rơi rớt giữa 4 bước đã gắn sẵn (`EnteredStore` → `CompletedFirstKPITask` → `ClearedFirstAnomaly` → `FinishedFirstShift`). Nếu người mới kẹt ở bước nào, chỉ cần tinh chỉnh đúng chỗ đó!
2. **Economy (`LuongDem`):** Kiểm tra cân bằng giữa tiền kiếm vào (`Source`) và tiền tiêu ra (`Sink` mua nâng cấp/Skin).
3. **Performance & Error Report:** Kiểm tra FPS trung bình trên Mobile (Client Memory & Frame Rate) và nhật ký lỗi Server.

### 7B. Quy trình đẩy bản Update mới khi đang có người chơi online
Nhờ dự án đã tích hợp sẵn **`SoftShutdownManager.luau`**, mỗi lần bạn nâng cấp game:
1. Chỉnh mã nguồn trong `src/` → chạy `python tools/build_release.py` đảm bảo đạt `[VERIFY PASSED]`.
2. Mở `Night_Shift_Anomaly_MVP.rbxlx` → **`File → Publish to Roblox`**.
3. Trên Creator Hub → chọn **`Server Management → Migrate to Latest Update`** (tránh bấm Shut Down All thô bạo). Hệ thống sẽ tự động đưa các đội đang online qua phòng tạm rồi chuyển về server bản mới mà không mất dữ liệu DataStore!

### 7C. Mở rộng khi game đạt lượng người chơi lớn (Tùy chọn sau này)
- Hiện mặc định `GameConfig.ENABLE_LOBBY_QUEUE = false` để người mới bấm Play là vào siêu thị chơi ngay trong 3 giây (tối ưu giữ chân giai đoạn đầu).
- Sau này nếu bạn muốn mở **Sảnh Tuyển Nhân Viên 20 người** ghép đội 5 người qua 2 cửa bãi đậu xe (`ShiftDoor_1`, `ShiftDoor_2`):
  1. Tạo 1 Sub-Place riêng trong cùng Experience cho phòng siêu thị (Max 5 người) và copy PlaceId.
  2. Đặt `GameConfig.ENABLE_LOBBY_QUEUE = true` và điền `GameConfig.SHIFT_PLACE_ID = <PlaceId_Phong_Sieu_Thi>` ở Lobby Place (Max 20 người), giữ `ENABLE_LOBBY_QUEUE = false` ở Sub-Place siêu thị.

---

## CHECKLIST RÀ SOÁT NHANH TRƯỚC KHI BẤM "PUBLIC"

- [ ] Đã bật **Enable Studio Access to API Services** trong Game Settings.
- [ ] Đã đặt **Max Players = 5** cho phòng siêu thị.
- [ ] Đã tạo đủ **3 Gamepasses** (đã bật *Item for Sale*) + **3 Developer Products** + **4 Badges**.
- [ ] Đã chạy `python tools/build_release.py` thấy: `DEV_FREE_TEST_IN_STUDIO=False | DATASTORE='NightShiftAnomaly_LIVE_v1' | MonetizationIDs=6/6 | BadgeIDs=4/4`.
- [ ] Đã Publish bản build mới nhất đè lên Roblox Place.
- [ ] Đã nộp xong **Content Maturity Questionnaire** trên Creator Hub.
- [ ] Đã upload **Icon + Thumbnail + Description** (có 3 Giftcode `UPDATE11`, `MART247`, `ANOMALYHUNTER`).
- [ ] Đã đổi **Access → Public** và vào test thật bằng Roblox Client (`F9` sạch lỗi, lưu DataStore tốt).
