# GAME 06: CA TRỰC ĐÊM BẤT THƯỜNG (*NIGHT SHIFT ANOMALY* - UPDATE 2.3 CINEMATIC GOLD)

| Ảnh Bìa Experience (16:9 • `1920×1080`) | Game Icon (1:1 • `1024×1024`) |
| :---: | :---: |
| ![Night Shift Anomaly Hero Cover](assets/game_thumbnail.jpg) | <img src="assets/game_icon.jpg" alt="Night Shift Anomaly Game Icon" width="260" /> |

<details>
<summary><b>📸 Xem thêm Ảnh Bìa Gameplay Sập Điện & Co-op (Thumbnail #2 — 16:9 • 1920×1080)</b></summary>
<br />

![Night Shift Anomaly Blackout & Co-op Thumbnail](assets/game_thumbnail_blackout.jpg)

</details>

Bộ mã nguồn hoàn chỉnh của **Game 6: Ca Trực Đêm Bất Thường** (thể loại *Co-op Observation Micro-Horror* 1–5 người lấy cảm hứng từ *The Exit 8* & *I'm on Observation Duty* kết hợp sinh tồn đồng đội). Phiên bản **Update 2.3** nâng tầm mạnh mẽ 3 trụ cột cảm giác chơi: **Mỹ thuật 3D siêu thị + Thực Thể hộp sọ mắt đỏ/vuốt dài/khói đen + Bloom & nhiệt độ màu từng phòng**, **Âm thanh đa lớp sculpted EQ/Distortion** (mưa rơi ngoài kính, nhịp tim đôi *thình-thịch*, khóa tủ sắt, loa 3D Thực Thể), và **Nhịp độ căng thẳng 3 hồi (`12:00 AM` → `03:00 AM` → Giờ Ám Quẻ `04:00 AM` → Rạng Đông `05:25–06:00 AM`)** kèm cân bằng tốc độ Solo công bằng (`15.6` + `1.2s` gầm xuất hiện), hoàn toàn chơi miễn phí (F2P-friendly) và đạt chuẩn kiểm định CI 13 lớp.

---

## 1. Tính Năng Nổi Bật Đã Hoàn Thiện
- **40 Dị thường 3D & Tự cân bằng 1–5 người:** Co giãn KPI (`7 / 10 / 14`) và nhịp sinh Dị thường theo sĩ số phòng, phủ kín 5 khu vực không điểm mù.
- **Kinh dị & Co-op chuyên sâu:** Thực Thể dáng đi khập khiễng định tuyến hành lang mở không xuyên tường/kệ, Raycast chống đánh xuyên tường, loa 3D không gian (`StalkerPresenceSound`), dải đèn sàn khẩn cấp dẫn về Cầu Dao & ngắt tiếng đèn huỳnh quang khi Blackout, nhân vật gục ngã ngồi sụp kèm đếm ngược Toàn Đội Gục Ngã (8s), Tủ Sắt nhìn lén qua khe thông gió, mưa đêm ngoài cửa kính (`OutsideRainFX`, tự tắt khi bật `Low-Spec`), **3 kịch bản sự kiện tâm lý `03:00 AM`** (*Khách gõ kính / Radio tự bật nhiễu / Tiếng đập cửa từ tủ đông Kho Lạnh*), vòng sóng 3D xanh lá xác nhận khi xóa Dị thường, Camera CCTV 5 góc quay tại Quầy Thu Ngân (`[E]`, tự ngắt khi Blackout), Quick-Ping 1 chạm Mobile, Friend Boost (`+10%` mỗi bạn bè, tối đa `+30%`) và 3 Biến số Ca Đêm (`Shift Mutators`).
- **Giữ chân người chơi, Thẩm mỹ & Song ngữ:** Sổ Tay Dị Thường `0/40` kèm **Hồ Sơ Kỷ Lục Cá Nhân** (Thắng, Ca Hoàn Hảo, Win Streak, MVP, Cứu đội, Tổng KPI), **Radar Chiến Thuật 5 Khu Vực (`[M]`)**, **Thưởng Ca Không Sập Điện (`+30 Lương`)**, **5 Skin Màu Ánh Đèn Pin** mở khóa bằng `Lương Đêm`, **Thẻ Hướng Dẫn Nhanh `[?]`**, Chuỗi Điểm Danh 7 Ngày, 3 Nhiệm Vụ Ngày, BXH 3D Toàn Cầu (`OrderedDataStore`), Bỏ phiếu `Ca Tăng Ca (Nightmare x1.5 Lương)`, Thẻ Tổng Kết MVP `06:00 AM`, 3 Giftcode (`MART247`, `ANOMALYHUNTER`, `UPDATE11`), Huy hiệu Roblox (`BadgeService`) và Song ngữ **Việt / Anh (`VI / EN`)**.
- **Tối ưu Mobile 2GB & Vận hành LIVE:** Bảng Cài Đặt lưu bền vững (Âm lượng SFX, Rung Cam, Chế độ Máy Yếu `Low-Spec Mobile`), `AnalyticsService` (Phễu Tân Thủ 4 bước + Kinh tế `LuongDem`), `SoftShutdownManager` bảo vệ CCU khi Publish, `ShiftQueueManager` tùy chọn sảnh 20 người và `[QA STUDIO]` test nhanh chỉ chạy trong Studio.

---

## 2. Cách Mở, Test Nhanh & Phát Triển Trong Antigravity IDE

1. Mở thư mục **`Game_06_Night_Shift_Anomaly`** trong **Antigravity IDE**.
2. Chạy đồng bộ trực tiếp sang Roblox Studio:
   ```bash
   rojo serve default.project.json
   ```
3. Mở **Roblox Studio** -> mở file **`Night_Shift_Anomaly_MVP.rbxlx`** -> bấm **`Play (F5)`** (hoặc **Local Server 2–5 người**). Trong Studio có sẵn nút **`[QA STUDIO] TEST NHANH`** để test từng Dị thường `#01..#40`, Sập Cầu Dao, `03:00 AM` hoặc tua `06:00 AM` trong 1 chạm!
4. Build, đồng bộ 2 gói XML và kiểm định 13 lớp chỉ bằng 1 lệnh duy nhất:
   ```bash
   python tools/build_release.py
   ```
5. **Checklist Go LIVE (khi mở bán Robux thật):** Điền 6 ID thật vào `src/shared/MonetizationConfig.luau`, đặt `DEV_FREE_TEST_IN_STUDIO = false`, điền 4 BadgeId thật vào `GameConfig.BADGES` và đổi `DATASTORE_NAME` trong `src/server/DataManager.luau` thành `"NightShiftAnomaly_LIVE_v1"`.

---

## 3. Cấu Trúc Thư Mục Dự Án

```text
Game_06_Night_Shift_Anomaly/
├── AGENTS.md                                    # Quy tắc kiến trúc & hợp đồng tên Instance 3D cho AI
├── README.md                                    # Hướng dẫn khởi chạy, QA & Go LIVE
├── HUONG_DAN_PUBLISH_ROBLOX_LIVE.md             # Checklist 7 bước cấu hình Creator Hub & mở Public
├── assets/                                      # Ảnh bìa Roblox sẵn sàng upload (1920x1080 & 1024x1024)
│   ├── game_thumbnail.jpg                       # Ảnh bìa Hero 16:9 (Siêu thị 24/7 & Thực Thể mắt đỏ)
│   ├── game_icon.jpg                            # Game Icon 1:1 chuẩn Roblox Discover
│   └── game_thumbnail_blackout.jpg              # Ảnh bìa phụ 16:9 (Sập Điện, Cầu Dao, Tủ Sắt & CCTV)
├── default.project.json / sourcemap.json        # Cấu hình Rojo & Sourcemap chuẩn
├── rokit.toml / selene.toml / .luaurc           # Toolchain (Rojo 7.4.4, Selene 0.27.1) & Strict Typing
├── Night_Shift_Anomaly_MVP.rbxlx                # File Place hoàn chỉnh mở trực tiếp bằng Roblox Studio (F5)
├── Night_Shift_Anomaly_Package.rbxmx            # Gói Model 21/21 script kéo thả vào Place có sẵn
├── STUDIO_COMMAND_BAR_BUILD_MAP.luau            # Lệnh bung Siêu Thị 3D ra Workspace ở chế độ Edit
├── tools/build_release.py                       # 1-lệnh build .rbxlx, sync .rbxmx, lint Selene, verify 13 lớp & báo cáo LIVE
├── tools/verify_project.py                      # Kiểm định CI 13 lớp (strict Luau, 40 Anomalies+EN, DataStore, VI/EN+Args, DAG, XML parity)
└── src/
    ├── shared/                                  # GameConfig (40 Anomalies), LocaleConfig (VI/EN), MonetizationConfig, RemotesInit (18 Remotes)
    ├── server/                                  # Main, StoreBuilder, AnomalyManager, BlackoutHuntDirector, TaskManager, StaffHealthManager,
    │                                            # DataManager, MonetizationService, DailyRetentionManager, GlobalLeaderboardManager,
    │                                            # AnalyticsTracker, BadgeManager, ShiftQueueManager, SoftShutdownManager, StudioQAService
    └── client/                                  # ShiftHUD (Mobile CCTV, Index, Daily, Settings, Studio QA), FlashlightAndHorrorFX
```
