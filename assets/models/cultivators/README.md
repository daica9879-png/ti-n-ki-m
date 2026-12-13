# Trang phục nhân vật

Đặt GLB hoàn chỉnh đã skin theo KhungXuong.blend ở đây. Mỗi tệp chứa một nhân vật, tóc và trang phục đã căn sẵn, texture nhúng, hướng và đơn vị giống player.glb. Bỏ các điểm thử, mẫu cũ và clip FIT_ONLY khi xuất. Nếu chưa có tệp phù hợp, game dùng nhân vật mặc định.

| GLB | Tạo hình |
|---|---|
| kiem_tu.glb | Kiếm Tu |
| chuong_tu.glb | Chưởng Tu |
| the_tu_thien_loi.glb | Thể Tu Thiên Lôi |
| the_tu_co_than.glb | Thể Tu Cổ Thần |
| phap_tu.glb | Pháp Tu |
| dan_tran_tu.glb | Đan Trận Tu |
| khong_gian_tu.glb | Không Gian Tu |

Đạo tu quyết định diện mạo. Riêng Thể Tu dùng bản Cổ Thần khi thuộc Cổ Thần Nhất Mạch. Tệp thay thế toàn cục trong aaa_drops vẫn được ưu tiên. Chạy godot --headless --import rồi godot --headless test/test_character_fit.tscn để kiểm tra.
