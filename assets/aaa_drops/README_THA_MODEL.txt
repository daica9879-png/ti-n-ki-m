====================================================================
  ĐẠP THIÊN CỬU UYÊN — HƯỚNG DẪN THẢ MODEL 3D AAA (PLUG-AND-PLAY)
====================================================================

[Ctrl+O] chọn thư mục GLB bất kỳ. Game đọc cả thư mục con và đề xuất
vị trí theo tên. Kiểm tra danh sách, sửa các lựa chọn rồi bấm Áp dụng.
Game lưu liên kết ở user://local_models.json. Bấm [O] sau khi sửa model.
Chọn Dùng model dự án để tắt liên kết ngoài và dùng lại bộ model mặc định.

Cũng có thể đóng gói model với game bằng cách đặt tệp dưới assets/aaa_drops/
theo các đường dẫn dưới đây. GLB nên nhúng sẵn texture. Hãy chuyển FBX,
OBJ hoặc BLEND sang GLB trước. Game ưu tiên tệp được liên kết trên máy.

--- PHI KIẾM ---
  weapons/flying_sword_legend.glb  Thanh Liên, lam ngọc
  weapons/sword_xich_viem.glb      Xích Viêm, cam lửa
  weapons/sword_u_minh.glb         U Minh, tím
  weapons/sword_van_moc.glb        Vạn Mộc, lục bích
  weapons/sword_thien_loi.glb      Thiên Lôi, xanh điện

Mỗi GLB chứa một model rời. Mũi hướng theo trục dương dài nhất (+Y, +X
hoặc +Z sau khi nhập), chuôi ở đầu âm. Game đưa chiều dài về 2,2 đơn vị
trước khi co giãn theo tay hoặc tư thế bay. Điểm gắn nằm cách đầu chuôi
khoảng 1/4 chiều dài. Nhân vật ngoài dự án cần có xương WeaponSocket
hoặc xương tay phải tương thích. Dùng rig tay trống để tránh hai model
chồng nhau. Ánh sáng và hiệu ứng 3D được game gắn tự động.

--- ĐỢT P0 (THAY PHÁT LỘT XÁC AAA NGAY) ---
  chars/hero_male_sword.glb        (1.82m · Rigged + Anim)
  chars/hero_female_immortal.glb   (1.72m · Rigged + Anim)
  arch/son_mon_gate.glb            (12.5m · Cổng Sơn Môn Đại Tông)
  arch/courtyard_hall.glb          (8.5m  · Nhà Cổ Chính Điện)
  arch/town_shop_house.glb         (7.5m  · Nhà Phố Cổ Trấn)
  arch/hex_pavilion.glb            (7.5m  · Đình Lục Giác)
  arch/immortal_pagoda.glb         (24.0m · Tháp Cổ 5-7 Tầng Chân Trời)
  arch/arch_bridge.glb             (12.0m · Cầu Đá / Cầu Gỗ Vòm Cổ)
  nature/peach_tree_aaa.glb        (8.5m  · Cây Đào Tiên)
  nature/cliff_pine_aaa.glb        (9.0m  · Nghênh Khách Tùng)
  nature/bamboo_clump_aaa.glb      (9.5m  · Cụm Trúc Xanh < 3.5k tris)

--- ĐỢT P1 (QUÁI, BOSS, TỌA KỴ & PHẾ TÍCH TIÊN NGHỊCH) ---
  enemies/mob_bamboo_wolf.glb      (1.3m)
  enemies/mob_sky_crane.glb        (2.4m)
  enemies/mob_sword_wraith.glb     (2.1m)
  enemies/mob_cosmic_wyrm.glb      (4.5m)
  enemies/boss_sword_emperor.glb   (4.2m)
  enemies/boss_ancient_god.glb     (6.5m)
  mounts/spirit_mount.glb          (2.2m)
  props/teleport_gate_aaa.glb      (6.5m)
  props/colossus_broken_sword.glb  (28.0m)
  props/cosmic_temple_ruin.glb     (15.0m)

--- ĐỢT P2 (CHI TIẾT SỐNG ĐỘNG AAA) ---
  nature/karst_mountain_peak.glb   (35.0m)
  props/stone_lantern.glb          (2.4m)
  props/incense_brazier.glb        (2.2m)
  props/alchemy_cauldron.glb       (2.4m)
  props/sampan_boat.glb            (5.5m)
  props/market_stall.glb           (4.2m)
  props/jade_lotus.glb             (3.5m)
  props/spirit_vein_crystal.glb    (4.0m)
  npcs/npc_elder_master.glb        (1.85m)
