# Tiên Nghịch · Đạp Thiên Kỷ V5 — Godot 4 Edition (`ma-kiem-luc-godot`)

Phiên bản port 100% sang **Godot 4.3+ (GDScript 2.0 + Forward+ / Compatibility)** từ `ma-kiem-luc`, nâng cấp lên **6 mô hình nhân vật 3D khung xương high-poly (12,424–16,040 tam giác, 24 xương, 9 animation)**, kết hợp **texture lụa gấm PBR, 6 chân dung môn phái & 5 VFX HDR từ Nano Banana**.

## Nâng cấp 3D V5
- **6 Nhân Vật 3D Khung Xương High-Poly (`assets/models/chars/char_*.glb`):**
  - `char_kiem_ton.glb` — **16,040 tam giác**, 24 xương `Skeleton3D`, 9 animation, nhúng texture lụa gấm Nano Banana PBR.
  - `char_luyen_hon.glb` — **14,296 tam giác**, 24 xương, 9 animation.
  - `char_co_than.glb` — **14,472 tam giác**, 24 xương, 9 animation.
  - `char_chu_tuoc.glb` — **14,176 tam giác**, 24 xương, 9 animation.
  - `char_tuyet_vuc.glb` — **12,424 tam giác**, 24 xương, 9 animation.
  - `char_cam_che.glb` — **12,920 tam giác**, 24 xương, 9 animation.
  - **9 Animation Clips nhúng sẵn:** `Idle`, `Walk`, `Attack1`, `Attack2`, `Attack3`, `CastSkill`, `Dash`, `Meditate`, `Ride`.
  - **Vệt Kiếm/Pháp Bảo 3D (`RiggedCharController`):** Dải ribbon `ImmediateMesh` bám trực tiếp xương `WeaponSocket`, phát sáng HDR theo hệ/phái khi vung đòn & tung chiêu.
  - **Nhuộm Màu Đạo Bào / Tóc / Dải Lụa Thời Gian Thực:** Đổi màu trực tiếp trên material `RobeSilk`, `GoldTrim`, `ScarfRibbon`, `Skin`, `Hair` và xem xoay 360° + test cả 9 animation ngay tại Sảnh Tạo Nhân Vật.
- **Asset Nano Banana (`assets/textures/`):**
  - `portraits/`: 6 chân dung môn phái độ phân giải cao cho HUD & Lobby.
  - `pbr/xianxia_silk_albedo.jpg`: Texture lụa gấm tiên hiệp seamless (nhúng trực tiếp vào 6 `.glb`).
  - `vfx/`: 5 sprite hiệu ứng chiêu thức sắc nét (`dao_formation_vfx.jpg`, `slash_arc_vfx.jpg`, `soul_claw_vfx.jpg`, `frost_nova_vfx.jpg`, `star_burst_vfx.jpg`) chạy qua shader `shaders/vfx_additive.gdshader` (tách nền đen theo luminance, bảo toàn lõi trắng HDR).
- **11 Mô Hình Quái / Tọa Kỵ / Công Trình `.glb` (`assets/models/`):** Tổng cộng **17 file `.glb`** nạp tự động + hỗ trợ kéo-thả `.glb` tùy chỉnh lúc đang chơi (`[O]`).

## Cấu trúc dự án
- `project.godot` — Cấu hình Godot 4.3+, Autoloads (`XianxiaData`, `SaveManager`, `AudioSynth`, `MmoClient`, `GameState`).
- `scenes/main.tscn` & `scripts/main.gd` — Scene chính điều phối Input, GameState, 3D Renderer và UI.
- `tools/build_rigged_chars.mjs` — Script Node.js sinh lại toàn bộ 6 file `char_*.glb` (glTF 2.0 binary + LBS skinning + animation).
- `scripts/graphics/rigged_char_helper.gd` (`RiggedCharController`) — Quản lý khung xương, chuyển animation mượt, nhuộm màu material & dải vệt vũ khí 3D.
- `scripts/graphics/world_renderer_3d.gd` — Renderer 3D: nhân vật/đồng đạo/NPC/Boss hình người dùng rig 3D high-poly, `GPUParticles3D` linh khí, 15 loại hiệu ứng cột chiêu 3D (Sét gãy khúc 8 đoạn, Cự Kiếm, Bão Lửa, Phượng Hoàng, Băng Liên, Trận Pháp...).
- `scripts/ui/ui_controller.gd` & `overlay_2d.gd` — Sảnh tạo nhân vật có khung xem trước 3D xoay 360° (`SubViewport`), nút bấm test cả 9 animation, HUD chân dung Nano Banana và đầy đủ 16 modal.
- `scripts/net/mmo_client.gd` — WebSocket MMO client native (`WebSocketPeer`), **tương thích chéo 100%** với `ma-kiem-luc/server/mmoServer.mjs` (`ws://127.0.0.1:5188`).

## Cách mở và chạy
1. Cài **Godot 4.3+** (Standard edition, không cần bản .NET/Mono): https://godotengine.org/download/windows/
2. Mở Godot Project Manager → **Import** → chọn `c:\Users\Admin\antigraviti-mod\ma-kiem-luc-godot\project.godot`.
3. Chờ Godot import 17 file `.glb` và 12 texture lần đầu (vài giây), sau đó bấm **F5** để chạy game.
4. (Tuỳ chọn Multiplayer) Chạy `Launch-MMO-Server.bat` để mở server MMO cổng `5188`, trong game bấm `[F6]` kết nối `ws://127.0.0.1:5188`.
5. Xuất `.exe`: **Project → Export → Add Windows Desktop → Export Project**.
