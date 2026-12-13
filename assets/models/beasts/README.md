# Tài nguyên Đại Cảnh Giới

13 linh thú trong `assets/models/beasts/` và 20 tiểu cảnh trong `assets/models/details/`. Số tam giác tính từ chỉ mục GLB trước khi Godot sinh LOD. Mỗi tệp nhúng 4 ảnh 512 × 512. Tên bộ trong bảng ghép lần lượt với `_albedo.png`, `_normal.png`, `_roughness.png`, `_emissive.png` tại `assets/textures/pbr_details/`. Trong GLB, độ nhám dùng kênh G. Hai bộ có đuôi `_card` dùng alpha của albedo.

| Mẫu | Tệp | Tam giác | Node | Bộ PBR | Byte |
|---|---|---:|---:|---|---:|
| Cửu Tiêu Thanh Long | `thanh_long.glb` | 4324 | 18 | dragon_scales | 799,540 |
| Canh Kim Bạch Hổ | `bach_ho.glb` | 3616 | 7 | beast_fur | 1,027,588 |
| Phần Thiên Chu Tước | `chu_tuoc.glb` | 2836 | 5 | lava_crust | 1,022,500 |
| Bắc Minh Huyền Vũ | `huyen_vu.glb` | 3724 | 6 | crystal_ice | 1,190,376 |
| Cửu Vĩ Yêu Hồ | `cuu_vi.glb` | 3364 | 15 | beast_fur | 1,031,528 |
| Xích Diễm Kỳ Lân | `ky_lan.glb` | 3040 | 7 | lava_crust | 1,018,992 |
| Thiên Bằng Lôi Ưng | `loi_ung.glb` | 2836 | 5 | crystal_ice | 1,172,464 |
| Hàn Sương Linh Lộc | `linh_loc.glb` | 3112 | 7 | beast_fur | 1,004,536 |
| Huyền Giáp Nham Ngưu | `nham_nguu.glb` | 3760 | 7 | aged_bronze | 1,041,912 |
| U Minh Cốt Long | `cot_long.glb` | 4996 | 18 | beast_fur | 1,110,348 |
| Hỗn Độn Thao Thiết | `thao_thiet.glb` | 3832 | 7 | mossy_stone | 1,006,300 |
| Tiên Hạc | `tien_hac.glb` | 2836 | 5 | beast_fur | 1,003,656 |
| Cẩm Lý | `cam_ly.glb` | 3040 | 5 | beast_fur | 1,010,608 |
| Bàn trà | `tea_table.glb` | 572 | 1 | mossy_stone | 864,552 |
| Bia kiếm ý | `stele.glb` | 264 | 1 | mossy_stone | 849,576 |
| Bậc đá | `steps.glb` | 72 | 1 | mossy_stone | 842,368 |
| Đá rêu | `moss_rocks.glb` | 210 | 1 | mossy_stone | 845,340 |
| Lư hương | `censer.glb` | 824 | 1 | aged_bronze | 913,240 |
| Giá kiếm | `sword_rack.glb` | 472 | 1 | aged_bronze | 909,048 |
| Chuông gió | `chimes.glb` | 460 | 1 | aged_bronze | 901,320 |
| Kiếm gãy | `broken_sword.glb` | 80 | 1 | aged_bronze | 881,004 |
| Vò rượu | `wine_jars.glb` | 800 | 1 | beast_fur | 903,236 |
| Đèn lồng | `lantern.glb` | 428 | 1 | beast_fur | 892,696 |
| Cờ tông môn | `banner.glb` | 688 | 1 | beast_fur | 929,748 |
| Xương cự thú | `ribs.glb` | 1728 | 1 | beast_fur | 951,224 |
| Băng Liên | `bang_lien.glb` | 856 | 1 | crystal_ice | 1,079,284 |
| Linh thạch | `crystals.glb` | 240 | 1 | crystal_ice | 1,052,936 |
| Nấm dạ quang | `mushrooms.glb` | 512 | 1 | crystal_ice | 1,062,456 |
| Tử Chi | `tu_chi.glb` | 856 | 1 | dragon_scales | 639,936 |
| Sen | `lotus.glb` | 1000 | 1 | dragon_scales | 645,304 |
| Huyết Sâm | `huyet_sam.glb` | 856 | 1 | lava_crust | 929,356 |
| Bỉ Ngạn Hoa | `spider_lily.glb` | 6 | 1 | spider_lily_card | 570,120 |
| Linh Thảo | `herb.glb` | 6 | 1 | spirit_herb_card | 619,668 |

## Ba lớp nền

| Cảnh giới | Cạnh | Cổng phía nam | Bộ PBR |
|---|---:|---|---|
| Vạn Thú Linh Sơn | 480 m | Linh Sơn | sanctuary_ground |
| Xích Viêm Dung Nham Cốc | 400 m | Xích Địa | caldera_ground |
| U Minh Hoàng Tuyền Độ | 420 m | U Minh | ferry_ground |

## Tạo lại

Cài numpy, scipy và Pillow. Chạy lần lượt `python tools/bake_micro_pbr_textures.py`, `python tools/forge_mythical_beasts_pack.py`, `python tools/forge_micro_details_pack.py` và `godot --headless --path . --import`. Giữ các tệp .import trong Git để Godot dùng texture nhúng. Mẫu thay thế được đọc từ `assets/aaa_drops/beasts/`. Chuyển động điều khiển bằng các node, không dùng clip xương.
