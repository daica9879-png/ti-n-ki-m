# Công trình ven sông

Mở Giới Đồ bằng N và chọn một trong ba Đại Cảnh Giới. Đi về bên trái khi nhìn từ điểm xuất phát sang đầu cầu phía đối diện. Các cụm nằm gần bờ nam, phía tây trục cầu.

| Khu vực | Tệp GLB | Tam giác | Bộ PBR | Bộ phận đi kèm |
|---|---|---:|---|---|
| Vạn Thú | bell_house | 6.904 | red_cedar | Mái hai tầng, chuông và quả lắc |
| Vạn Thú | waterwheel | 3.444 | red_cedar | Chân đỡ, trục, bánh guồng và 16 cánh |
| Vạn Thú | jade_lamp | 452 | aged_bronze | Khung sáu cạnh, bấc ngọc |
| Xích Viêm | phoenix_forge | 1.536 | forge_iron | Cánh phượng, vòng lửa và lõi xoay |
| Xích Viêm | anvil | 168 | aged_bronze | Búa, chồng phôi |
| Xích Viêm | fire_lamp | 372 | forge_iron | Khung bốn cạnh, bấc lửa |
| U Minh | pier | 816 | red_cedar | Cọc và dây neo |
| U Minh | soul_ferry | 4.208 | ghost_lacquer | Mái che, mái chèo và đèn |
| U Minh | spirit_lamp | 532 | ghost_lacquer | Khung tám cạnh, bấc tím |

Mỗi GLB nhúng albedo, normal, roughness và emissive 512 × 512. Roughness dùng kênh G. Ảnh nguồn ở `assets/textures/pbr_details/`. Vị trí, ánh sáng và chuyển động do `world/continents/river_crossing.gd` điều khiển. Thuyền là cảnh động, chưa có chức năng chở người.

## Khi thêm mẫu

1. Thêm bộ màu vào cuối PALETTE để giữ seed của các texture trước. Chạy `python tools/bake_micro_pbr_textures.py` rồi `python tools/forge_crossings.py` với Pillow, scipy và numpy.
2. Đăng ký cụm trong `data/decor.json`, giữ tên khớp chuyển động và khai báo phụ kiện bắt buộc trong PARTS tại `tools/check_model_packs.py`. Giữ cấu hình nhập ảnh nhúng của Godot.
3. Chạy `python tools/check_model_packs.py` để so khớp từng pixel với các ảnh nguồn, kiểm tra UV, bảng đăng ký và thành phần bắt buộc của cụm.
4. Chạy `godot --headless --path . --import` rồi `godot --headless --path . --script res://test/test_expeditions.gd` để kiểm tra lại vật liệu, chuyển động và mặt bến sau khi nhập.
