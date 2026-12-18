# AGENTS.md — QUY TẮC KIẾN TRÚC & AI AGENT CHO ANTIGRAVITY IDE (GAME 06: NIGHT SHIFT ANOMALY)

Tệp này định nghĩa kiến trúc chuẩn của dự án **Ca Trực Đêm Bất Thường (`Night Shift Anomaly` - Update 2.3)** để AI Agent trong **Antigravity IDE (Anti IDE)** hiểu rõ toàn bộ ngữ cảnh khi viết thêm tính năng hoặc chỉnh sửa map.

## 1. Kiến Trúc Rojo & Luau Strict Mode (21 Module, 18 RemoteEvents, 40 Dị Thường 3D)
- Mọi tệp trong `src/` dùng `--!strict` (cấu hình `.luaurc`).
- Cây ánh xạ `default.project.json`:
  - `src/shared/` -> `ReplicatedStorage.Shared` (`GameConfig`, `LocaleConfig`, `MonetizationConfig`, `RemotesInit`)
  - `src/server/` -> `ServerScriptService.Server` (`Main.server`, `StoreBuilder`, `AnomalyManager`, `BlackoutHuntDirector`, `TaskManager`, `StaffHealthManager`, `DataManager`, `MonetizationService`, `DailyRetentionManager`, `GlobalLeaderboardManager`, `AnalyticsTracker`, `BadgeManager`, `ShiftQueueManager`, `SoftShutdownManager`, `StudioQAService`)
  - `src/client/` -> `StarterPlayer.StarterPlayerScripts.Client` (`ShiftHUD.client`, `FlashlightAndHorrorFX.client`)

## 2. Hợp Đồng Tên Instance 3D Bắt Buộc Giữ Nguyên (`Workspace.ConvenienceStore`)
Khi trang trí mô hình 3D đẹp hơn cho siêu thị, **KHÔNG ĐƯỢC ĐỔI TÊN** các thư mục và Part neo logic sau:
- `ConvenienceStore` (`Model`, `PrimaryPart = Structure.StoreTileFloor`)
  - `CeilingLights` (`Folder` chứa `Lamp_Cashier`, `Lamp_AisleA`, `Lamp_AisleB`, `Lamp_Entrance`, `Lamp_ColdRoom`, `HallwayLamp`, mỗi đèn chứa `PointLight` tên `MainLight`)
  - `FuseBox` (`BasePart` chứa `ProximityPrompt` tên `FuseResetPrompt`)
  - `SafeLockers` (`Folder` chứa `SafeLocker_1`..`SafeLocker_3`, mỗi tủ có Attribute `OccupiedUserId` và `ProximityPrompt` tên `HidePrompt`)
  - `TaskPoints` (`Folder` chứa 5 điểm nhiệm vụ KPI có Attribute `TaskLabel`)
  - `AnomalyProps` (`Folder` chứa toàn bộ 40 nhóm đạo cụ biến đổi dị thường — 8 kịch bản/khu vực, giữ nguyên tên neo gốc: `WallPoster_1`, `PosterEyes`, `CounterSign`, `CashRegister`, `StoreRadio`, `ShelfADrink_1`..`6`, `CreepyBlackBottle`, `OutsideFigure`, `BrickedExitWall`, `MannequinTorso`, `MannequinHead`, `DuplicateMannequinPart`, `StoreWallClock`, `ClockHand`, `FreezerBody`, `FreezerDoor`, `ColdBox_1`..`3`, `BlackIcicle_1`..`3`, `ColdRoomCam`, `Footprint_1`..`4`, `HallwayMop`, `HallwayMirror`, `MirrorGhostFace` và các đạo cụ mở rộng trong `StoreBuilder.luau`).

## 3. Quy Tắc Thêm Kịch Bản Dị Thường Mới (3 Bước Chuẩn)
1. Thêm đạo cụ gốc vào `AnomalyProps` trong `StoreBuilder.luau` (`AnomalyManager` sẽ tự chụp `baseline` CFrame/Size/Color/Material/Transparency lúc khởi chạy).
2. Khai báo entry `{ Id, ZoneId, Title, FocalPos }` vào `GameConfig.ANOMALIES`.
3. Thêm nhánh `elseif anomalyId == "..."` trong `applyAnomalyVisual` của `AnomalyManager.luau` (nhánh `else` chỉ cần gọi `restorePart(...)`).
- Lưu ý quan trọng: Khi đóng lại cầu dao sau Blackout, `BlackoutHuntDirector` tự động gọi `AnomalyManager.ReapplyActiveVisuals()` để mọi Dị thường chưa xóa không bị đèn trần ghi đè mất hiệu ứng.

## 4. Lệnh Làm Việc Nhanh Trong Terminal Anti IDE
- Đồng bộ trực tiếp sang Roblox Studio: `rojo serve default.project.json`
- Build ra file Place độc lập: `rojo build default.project.json -o Night_Shift_Anomaly_MVP.rbxlx`
- Build, đồng bộ `.rbxlx`/`.rbxmx`, lint `selene` và kiểm định 13 lớp trong 1 lệnh: `python tools/build_release.py`
- Kiểm tra linter tĩnh độc lập: `selene src/`
