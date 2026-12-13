# ĐẠP THIÊN CỬU UYÊN — AAA 2.5D-on-3D Eastern Xianxia Action-RPG (Godot 4.7.2)

Siêu dự án hợp nhất toàn diện (thay thế các bản dựng cũ thành **1 nhánh `main` duy nhất**) trên nền **Godot 4.7.2 Forward+ + Jolt Physics**, kết hợp chiến đấu Ngự Không 3D đa tầng, 8 Thế Giới Liên Thông quy mô lớn (`128m – 640m`), 12 Đại Cảnh Giới *Tiên Nghịch*, 6 Thế Lực Đỉnh Cấp (24 chiêu độc bản · `17,915,904` nhánh tu Vạn Đạo), hệ thống MMORPG 7 NPC và cổng nạp model 3D AAA Plug-and-Play.

---

## Đại Hoang và kho model 3D

[Bộ Đại Việt](assets/models/dai_viet/README.md) có sẵn 65 mẫu trong 13 gói GLB. Xem chợ và nhà sàn tại Linh Khê, hồ sen ở Đào Nguyên và Băng Hồ, thạch trụ tại Đan Cốc và U Minh. Mỗi châu có quái riêng. Năm mẫu kiếm từ thư mục gốc dùng được cả trên tay và khi ngự kiếm. Chỉ cần mở dự án để dùng bộ này.

Nhân vật mới xuất hiện tại Linh Khê Tiên Thành trên lục địa rộng **12 × 12 km**. Ba mươi sáu châu dùng chung hệ tọa độ và địa hình. Băng qua biên giới bằng đường bộ hoặc bấm **Space** để nhảy, bấm tiếp trên không để đạp vân cất cánh và bấm liên tiếp để vọt lên cao (giữ để bay lên, **X** để hạ, **F** bật hoặc tắt bay), giữ **Ctrl** khi di chuyển trên không để tăng tốc. **N** mở Giới Đồ có hai trang Đại Hoang và Bát Giới. Bản lưu cũ vẫn mở tại thế giới đã lưu. Đại Hoang lưu tọa độ X/Z và đặt nhân vật ở cao độ địa hình khi nạp.

- **20 châu ngoại vi** bao quanh 16 châu cũ. Nhấn **N** và chọn Thanh Vân để ngự kiếm qua núi đá, Liên Hoa để ngắm hồ sen hoặc Vân Hải để thăm các đảo nổi. Tìm hoa ngọc, bướm và chuồn chuồn ven quảng trường.
- Trên la bàn, màu ngọc đánh dấu trung tâm châu, tím đánh dấu điểm thu thập gần đó và vàng đánh dấu thủ lĩnh. Từ trung tâm đi về bắc 200 m để tới linh mạch. Dùng **G** cạnh tài nguyên, NPC hoặc cổng dịch chuyển. Tài nguyên hồi sau 90 giây trong phiên chơi.
- Trên máy có thư mục model, bấm **Ctrl+O** hoặc **U → Chọn kho 3D**. Chọn thư mục đã giải nén, xem gợi ý theo tên và chọn lại tệp cho từng vị trí nếu cần. Bấm **Áp dụng**. Phím **O** nạp lại khi sửa tệp. Chọn **Dùng model dự án** để bỏ các liên kết ngoài.
- Kho nhận **GLB** và quét cả thư mục con. Hãy nhúng texture vào GLB khi xuất. Game lưu đường dẫn trên máy trong `user://local_models.json`. Thư mục gốc được giữ nguyên. Khi chuyển sang máy khác, chọn lại thư mục hoặc đưa tệp vào `assets/aaa_drops/`. Mỗi lần áp dụng sẽ thay danh sách đã lưu.
- Năm dòng phi kiếm dùng màu riêng và ánh sáng thay đổi khi đánh, tụ lực hoặc xuất chiêu. Trên sáu nhân vật kèm game, model vũ khí thay thế được ghép vào tay và dùng khi ngự kiếm. Nhân vật tự nhập cần xương `WeaponSocket` hoặc xương bàn tay phải tương thích và bàn tay trống để gắn model rời.
- Xem [quy ước GLB](assets/aaa_drops/README_THA_MODEL.txt) và [danh sách công trình](assets/aaa_drops/frontier/README.md).

## Tính Năng Cốt Lõi

- **8 Thế Giới Liên Thông (`128m – 640m`) nối qua Cổ Truyền Tống Trận 3D (`[G]`) & Giới Đồ (`[N]`):**
  1. **Thanh Trúc Động Phủ** (`128×128m`) — Tứ Hợp Viện, Thác Ngọc Hồ Liên, Thuyền Độc Mộc, 240 cụm trúc, 2 NPC (*Chưởng Môn*, *Đan Sư*), Đả Tọa `×1.5`.
  2. **Trúc Hải Cổ Trấn** (`320×320m`) — 14 Nhà Cổ + 5 Dây Đèn Lồng tự bật lúc Hoàng Hôn/Đêm, 5 NPC Phố Cổ, 3 Cầu Gỗ, 650 cụm Biển Trúc xuyên nắng & 14 ổ quái.
  3. **Vân Tiêu Tiên Cảnh** (`512×512m`) — Biển Mây 3×3 Streaming, Đào Hoa & Tùng tán xuyên sáng, Thiết Tỏa Liên Phong, Thác Tiên & Tinh Không Cổ Môn.
  4. **Thái Cổ Kiếm Mộ** (`280×280m`) — Cự Kiếm Thái Cổ 34m, 380+ cổ kiếm cắm đất, mưa phùn & Huyết Sát Kiếm Linh.
  5. **Tuyết Vực Hàn Phong** (`240×240m`) — Băng sơn tuyết rơi, Hồ Băng Bạch Liên & Hàn Phong Tùng Lâm.
  6. **Huyết Hải Ma Vực** (`260×260m`) — Huyết Nguyệt, Biển Máu phát sáng, đảo hắc thạch nối bằng Thiết Tỏa & Ma Đàn.
  7. **Thái Cổ Phế Tích** (`300×300m`) — Di chỉ thượng cổ, 5 Phế Tích Cổ Điện, Cự Kiếm & Cổ Thần Tàn Ảnh.
  8. **Tinh Không Cổ Chiến Trường** (`640×640m`) — Vũ Trụ 360° Tinh Vân, 16 Đại Lục Vỡ, 4 Cầu Tinh Quang, 2 Hành Tinh Vỡ có vành đai 3D, Ngự Không Vô Hạn & Boss Vực Ngoại Tinh Hoàng.
- **12 Đại Cảnh Giới (*Ngưng Khí → Toái Niết · Đạp Thiên*):** Thời gian bay & độ dài xuyên không tăng theo cảnh giới (`10s → 240s → Vô Hạn` + Xé Vết Nứt Không Gian `12m → 48m`).
- **6 Thế Lực Đỉnh Cấp (`[F1]–[F6]`) × 24 Chiêu Độc Bản (0% trùng lặp):** *Thái Thanh Kiếm Các*, *Cửu Tiêu Chưởng Điện*, *U Minh Độn Tông*, *Vạn Mộc Đan Cốc*, *Thiên Lôi Chiến Viện*, *Cổ Thần Nhất Mạch* — kèm Vệt Vũ Khí Ribbon 3D, Thư Pháp Đại Chiêu `[R]`, Phá Thế & Cộng Hưởng Song Giới.
- **Thế Giới Sống & Hệ Thống MMORPG:** `WorldEncounterDirector` (12–16 ổ quái hồi sinh động + Trụ Linh Mạch Tranh Đoạt), La Bàn Mini-Map Radar, Chu kỳ Ngày/Đêm (`[F9]`), 5 Thời Tiết (`[F10]`), Camera 3 góc (`[V]` + Cinematic `[F7]`), Tọa Kỵ Linh Mã (`[H]`), Rèn Khí 6 Phẩm / Luyện Đan / Thông Thiên Tháp / Lưu Game (`[U]`), AudioSynth Cổ Phong & MMO Co-op (`[F11]`).

---

## Cổng Thả Model 3D AAA Tự Động (`assets/aaa_drops/`)

Thả file `.glb` chuẩn PBR vào `assets/aaa_drops/<nhóm>/<tên_slot>.glb` (xem bảng chi tiết tại `assets/aaa_drops/README_THA_MODEL.txt`), sau đó bấm **`[O]`** ngay trong game để **Hot-Reload** (`AssetDropRegistry` tự căn đúng chiều cao mét, đặt chân sát `Y = 0`, giữ nguyên PBR gốc và tự map xương/animation Mixamo/Tripo/Meshy).

---

## Phím Điều Khiển Nhanh

| Phím | Chức Năng |
| :---: | :--- |
| **`WASD` · `Space` · `Shift`** | Di chuyển · Nhảy → Đạp Vân → Thê Vân Tung → Cửu Tiêu Thăng Long (bấm liên tiếp, giữ để bay cao) · Lướt / Xé Không Gian (`12m–48m`) |
| **`F` · `X`** | Bật/tắt Ngự Kiếm · Hạ độ cao (bấm khi sát đất để đáp) |
| **Cảnh giới ≥ Vấn Đỉnh** | Thuấn Bộ: không bay mà dịch chuyển chớp nhoáng theo đường zig-zag, để lại tàn ảnh |
| **`LClick / J` · `Q` · `E` · `R`** | Đánh thường (Vệt Kiếm 3D) · 24 Chiêu Độc Bản · Tuyệt Kỹ Thư Pháp `[R]` |
| **`N` · `G` · `U` · `K`** | Giới Đồ **36 châu và 8 thế giới** · Cổng Truyền Tống / Gặp NPC · Tiên Phủ (Rèn/Đan/Tháp/Lưu) · Vạn Đạo |
| **`V` · `F7` · `F8`** | Đổi 3 Góc Camera (2.5D / Ortho / 360° OTS) · Cinematic Orbit · Đồ họa HH3D Cân Bằng / Ultra |
| **`F9` · `F10` · `H` · `O`** | Chu kỳ Ngày/Đêm · Thời Tiết · Cưỡi Tọa Kỵ · **Hot-Reload Model `.glb` AAA** |
| **`F1–F6` · `1–9, 0, -, =`** | Chuyển nhanh 6 Thế Lực · Chuyển nhanh 12 Đại Cảnh Giới |
| **`C` · `B` · `T` · `F11`** | Đả Tọa · Độ Thiên Kiếp · Thú Triều · Kết nối MMO Co-op (`ws://127.0.0.1:5188`) |

---

## Chạy Game & Kiểm Thử Tự Động

Dùng **Godot 4.7 Forward+** hoặc **Godot 4.3 GL Compatibility**. Mở dự án trong trình biên tập để nhập tài nguyên trước khi chạy lệnh.

```powershell
# Mở & chạy trực tiếp
godot.exe --path .

# Chạy kiểm thử tự động (12 Đại Cảnh Giới + 24 Chiêu + 8 Thế Giới + NPC + Save/Load + AssetDropRegistry)
godot_console.exe --headless --path . --script res://test/test_combat_math.gd
godot_console.exe --headless --path . res://test/test_world_transitions.tscn
godot_console.exe --headless --fixed-fps 15 --path . --script res://test/test_frontier.gd
godot_console.exe --headless --fixed-fps 15 --path . --script res://test/test_model_library.gd
godot_console.exe --headless --fixed-fps 15 --path . --script res://test/test_visual_flow.gd
```
