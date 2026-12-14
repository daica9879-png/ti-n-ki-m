# Trang phục nhân vật

Trong Bí Tịch, chọn Dáng (Tự động, Nam hoặc Nữ) và Y phục. Tự động lấy đầu và đồ mặc định theo đạo tu. Với Nam hoặc Nữ, chọn Đồ cơ bản để khôi phục thân gốc. Hai khóa body_id và outfit_id được lưu độc lập với chỉ số trang bị. Bản lưu cũ mặc định dùng Tự động.

## Dáng nền Tripo

- base_nam.glb và base_nu.glb dùng đầu của FBX toàn thân. Cổ cắt tại 1,585 m trên cùng khung 31 khớp. HemMesh trên dáng cơ bản là phần dưới cơ thể, chỉ dùng xương cơ thể. Tám khớp vải dành cho bộ đồ có tà.
- Bảy bộ cũ thay cả thân và chân, giữ đầu đang chọn. Tỉ lệ tay, chân và màu da có thể thay đổi khi mặc. Tóc và đồ lót vẫn gắn với mesh gốc. Chưa có blend shape khuôn mặt.
- Để dựng lại, giải nén từng ZIP riêng, giữ thư mục .fbm cạnh FBX và chạy `python3 tools/fit_athletes.py THU_MUC_NAM THU_MUC_NU assets/models/cultivators` với Blender 4.3, NumPy, Pillow và SciPy. Giữ kiem_tu.glb làm mẫu khung xương. Chỉ dùng công cụ này với hai FBX Tripo đã căn. Bản nữ dùng độ nhám cố định do thiếu texture độ nhám.

## Cấu trúc bản 31 khớp

- HeadMesh giữ đầu, tóc và đồ đội đầu của nhân vật.
- BodyMesh gồm thân, tay, phần chân và phụ kiện đi cùng bộ đồ. HemMesh là phần tà dưới. Hai mesh được đổi cùng nhau để khớp đường nối và giữ nguyên đầu cùng bộ xương. Chưa hỗ trợ thay riêng giày hoặc tay áo.
- Giữ 23 khớp cơ thể. Hips có bốn nhánh DrapeFrontL, DrapeFrontR, DrapeBackL và DrapeBackR. Mỗi nhánh có một khớp Hem cùng hậu tố. CultivatorAnimator tạo chuyển động theo từng clip, không có mô phỏng va chạm vải.
- Khi làm mẫu mới, dùng đúng tên mesh, tên xương, tư thế nghỉ và điểm nối cổ của bản 31 khớp. Kiểm tra cả mặt trước và sau khi mặc chéo. Một số cổ áo cao và gấu áo dài có thể giao nhau khi chuyển tư thế.

Để tái tạo từ bảy GLB gốc ở commit 7edd808, chạy `python tools/split_cultivator.py THU_MUC_GOC assets/models/cultivators` với NumPy và SciPy. Công cụ dùng thông số riêng cho từng mẫu gốc, không áp dụng lại cho mẫu đã tách.

Mỗi tệp chứa một nhân vật, tóc và trang phục đã căn sẵn, texture nhúng, hướng và đơn vị giống player.glb. Bỏ các điểm thử, mẫu cũ và clip FIT_ONLY khi xuất. Nếu chưa có tệp phù hợp, game dùng nhân vật mặc định.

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

## Nguồn tạo hình

Các GLB Tripo gốc do chủ dự án cung cấp chứa nhiều hình người và các bộ phận trưng bày trong cùng một mesh. Bản game lấy nhân vật toàn thân đầu tiên của mỗi bảng. Mỗi mẫu dùng chung cấu trúc 23 khớp của player.glb và tối đa bốn trọng số trên mỗi đỉnh. Giữ texture gốc bên trong GLB để tránh trùng tên texture giữa các bộ.

| Mẫu | Tệp gốc, trước đuôi 3d model.glb |
|---|---|
| kiem_tu | male character |
| chuong_tu | female warrior outfit |
| the_tu_thien_loi | warrior character |
| the_tu_co_than | ancient warrior |
| phap_tu | elegant lady dress |
| dan_tran_tu | female fantasy character |
| khong_gian_tu | purple female outfit |

Hai dáng nền từ asian character được bàn giao riêng cho Blender. Khi thay toàn bộ tạo hình, game bỏ qua shader nhuộm áo và các lớp tóc, tà, pháp bảo mặc định. Chuyển động do CultivatorAnimator tạo lúc chạy. Các GLB không nhúng clip.

Bài kiểm tra test_character_fit.tscn yêu cầu đủ chín GLB, kiểm tra vật liệu, đổi tông môn, đổi sang Pháp Tu, tư thế chạy, tàn ảnh và từ chối khung xương sai. Có thể thêm đường dẫn GLB đã rig sau dấu -- để kiểm tra thêm dáng nền.
