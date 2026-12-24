# Release Checklist — Night Shift Anomaly (Ca Trực Đêm Bất Thường)

Danh sách kiểm tra kỹ thuật, playtest Studio và chuẩn bị media DevOrbit trước khi publish public.
*(Hướng dẫn chi tiết xem thêm [HUONG_DAN_PUBLISH_ROBLOX_LIVE.md](HUONG_DAN_PUBLISH_ROBLOX_LIVE.md).)*

## 1. Kiểm tra tự động
- [x] `Python 3.13`, `Rojo 7.4.4`, `Selene 0.27.1`, `luau-lsp`.
- [x] Đồng bộ 3 lớp (`src/`, `Night_Shift_Anomaly_MVP.rbxlx`, `Night_Shift_Anomaly_Package.rbxmx`, `sourcemap.json`).
- [x] `python -X utf8 tools/verify_project.py` đạt **`[VERIFY PASSED]`**, `0 : any`, `0 SetAsync`, `0` API deprecated (`AwardBadgeAsync`, `IsFriendsWithAsync`), `Selene 0/0`, `Rojo OK`, **`luau-lsp` 0 lỗi**.
- [x] CI `.github/workflows/ci.yml` tự cài Rokit `v1.2.0` + `luau-lsp` và chạy kiểm định mỗi lần push.
- [x] `DataManager.luau` có `SessionLock` (TTL 300s), `IsLoading`, `IsReady`, `UpdateAsync` và lưu bền `ProcessedReceipts` (FIFO 50 ID); `GlobalLeaderboardManager.luau` dùng `OrderedDataStore:UpdateAsync`.

## 2. Playtest Matrix (Roblox Studio / Private Server)
- [ ] **40 Dị thường 3D (5 khu vực):** Dùng bảng Studio QA duyệt mẫu đủ 5 khu (`QuayThuNgan`, `KeHangA`, `KeHangB`, `KhoLanh`, `HanhLangWC`), kiểm tra khôi phục baseline khi xóa và sau khi đóng cầu dao.
- [ ] **Blackout & Thực Thể Ca Đêm:** Sập cầu dao khi `>= 3` Dị thường, dải đèn sàn khẩn cấp, Thực Thể đi săn, 3 Tủ Sắt (`SafeLocker_1..3`), đóng lại `FuseBox` (`FuseResetPrompt`).
- [ ] **Co-op 2P–5P & Chế độ chơi:** Cấp cứu đồng đội gục, Quick-Ping `[Anomaly / Help / Shelter]`, Vote độ khó `Normal` / `Nightmare`, Shift Mutators, thưởng bạn bè (`IsFriendsWithAsync`), Sảnh xếp hàng (`ShiftQueueManager` khi bật `ENABLE_LOBBY_QUEUE`).
- [ ] **Retention & Economy:** Sổ tay Dị thường `0/40`, Điểm danh 7 ngày, 3 Nhiệm vụ ngày, Shop Lương Đêm, Skin đèn pin, Giftcode (`MART247`, `ANOMALYHUNTER`, `UPDATE11`).

### Device Emulator (bắt buộc kiểm cả **VI** và **EN**)
| Cỡ màn hình | Chế độ | Kiểm tra chính | VI | EN |
| :--- | :--- | :--- | :---: | :---: |
| `320×568` | Dọc · Touch | Nút Báo cáo `[R]`, Đèn pin, Quick-Ping, CCTV, Shop không cắt chữ | [ ] | [ ] |
| `390×844` | Dọc · Touch | Không vướng thumbstick/jump, minimap & EMF badge rõ | [ ] | [ ] |
| `844×390` | Ngang · Touch | Roblox topbar inset không che đồng hồ `12:00 AM` / Tổng kết ca | [ ] | [ ] |
| `768×1024` | iPad | Quan sát tốt Camera CCTV, Sổ tay 40 dị thường, Bảng xếp hạng | [ ] | [ ] |
| `1920×1080` | PC | Ánh sáng đèn huỳnh quang, sương mù, hiệu ứng Blackout & Low-Spec toggle | [ ] | [ ] |

## 3. Asset ID, Badge ID & Place ID trước khi Publish LIVE
Điền đủ **6 Asset ID** vào [MonetizationConfig.luau](src/shared/MonetizationConfig.luau) và đổi **`DEV_FREE_TEST_IN_STUDIO = false`**:

| Loại | Key | Giá | ID |
| :--- | :--- | :---: | :---: |
| GamePass | `EMFDetectorPass` | 129 R$ | `0` |
| GamePass | `SeniorStaffVIP` | 149 R$ | `0` |
| GamePass | `SprintShoesPass` | 79 R$ | `0` |
| DevProduct | `BecomeMonsterNext` | 49 R$ | `0` |
| DevProduct | `InstantPowerOn` | 35 R$ | `0` |
| DevProduct | `EmergencyRevive` | 29 R$ | `0` |

Điền thêm trong [GameConfig.luau](src/shared/GameConfig.luau):
- **4 Badge IDs** trong `GameConfig.BADGES`: `FirstShiftSurvived`, `NightmareSurvivor`, `AnomalyLegend40`, `ShiftMVP`.
- **`SHIFT_PLACE_ID`** (nếu bật `ENABLE_LOBBY_QUEUE = true` để tách riêng Place phòng siêu thị 5 người).

Chạy cổng kiểm tra cuối trước khi mở public:
```powershell
python -X utf8 tools/build_release.py; python -X utf8 tools/verify_project.py --release
```

## 4. Ảnh thật & Clip cho Roblox / DevOrbit
- [ ] Đối chiếu Icon `512×512` và ảnh in-game thật (`16:9`) trong `assets/`.
- [ ] Quay 1 clip `10–15s` cảnh phát hiện dị thường + sự kiện sập cầu dao / Thực Thể đi săn.
- [ ] Thay ảnh `D:\GITHUB\DevOrbit\media\covers\night-shift-anomaly.jpg`, sau đó chạy trong `D:\GITHUB\DevOrbit`:
```powershell
python scripts/media_variants.py; python scripts/media_variants.py --check
```
- [ ] Bật API Services trên bản thử riêng, test `SessionLock` & `ProcessReceipt`, mở Public sau khi PASS hết.
