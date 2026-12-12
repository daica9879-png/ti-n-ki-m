# Bộ model Đại Việt

Bộ này gồm 77 mẫu từ kho người dùng cung cấp. Dự án chứa 15 gói GLB tự đủ dữ liệu, tổng cộng 60.034.992 byte và 898.600 tam giác ở mức chi tiết cao nhất. Có thể mở dự án trên máy khác mà không kết nối Drive. Các tệp nguồn chưa chọn và bản gốc dung lượng lớn không đi kèm.

## Chín mẫu từ thư mục gốc `tai nguyen 3d`

| Tệp FBX nguồn | Mesh trong GLB | Vị trí trong game |
|---|---|---|
| `sword (1).fbx` | `blades / sword_thanh_lien` | Thanh Liên |
| `lowpoly+sword.fbx` | `blades / sword_xich_viem` | Xích Viêm |
| `fantasy_swprd_Lp.fbx` | `blades / sword_u_minh` | U Minh |
| `Mesh_EyeSword_Lod0.FBX` | `blades / sword_van_moc` | Vạn Mộc |
| `Sword.fbx` | `blades / sword_thien_loi` | Thiên Lôi |
| `Medieval_Chest.fbx` | `ridge / chest` | Hai bên quầy hàng |
| `TallRock_2.fbx` | `ridge / spire_a` | Động phủ |
| `TallRock_3.fbx` | `ridge / spire_b` | Động phủ |
| `TallRock.fbx` | `ridge / spire_c` | Động phủ |

Các FBX dùng vật liệu mới. Rương và đá được tô màu theo đỉnh. Kênh màu trên kiếm phân biệt thép, hoa văn vàng và cạnh vát cho `shaders/legend_blade.gdshader`. Tọa độ UV chạy dọc lưỡi kiếm. Điểm cầm nằm ở gốc, mũi hướng lên trục Y. `vfx/relic_aura.gd` xoay riêng kiếm trên tay, gắn ánh sáng theo màu hệ và giữ hướng ngang khi ngự kiếm. Lựa chọn GLB riêng của người chơi vẫn được ưu tiên.

## 68 mẫu từ Đại Cồ Việt gamedv

| Tệp nguồn | Gói GLB | Số mẫu | Vị trí |
|---|---|---:|---|
| nhân vật 2, nhân vật 3 | highland, ranger | 2 | Vệ binh ở quảng trường |
| NPC 1, NPC 2 | village, market | 12 | Chợ, người hướng dẫn, bến nước, trạm nghỉ |
| Quái 1 đến Quái 4 | marsh, grove, wilds, abyss | 24 | Tuần tra và trấn giữ linh mạch ở 16 châu |
| tài nguyên 1 | bazaar | 6 | Chợ, biển đường và lư hương |
| tài nguyên 2 | garden | 6 | Vườn và hồ sen |
| tài nguyên 3 | pond | 6 | Cá, chim và động vật ven hồ |
| tài nguyên 4 | temple | 6 | Nhà sàn, tháp, cây, cầu tàu |
| tài nguyên 5 | farm | 6 | Gia súc và vật nuôi |

Các mesh đã tách rời, giảm tam giác và dùng chung bộ texture nhúng trong từng gói. Godot tạo LOD khi nhập. `world/data/viet_collection.gd` nạp từng gói khi cần, giữ mesh dùng chung và chỉ tạo đối tượng cho mẫu được chọn. Kích thước tính theo cạnh dài nhất, chân đặt ở Y bằng 0.

Các mẫu người và quái trong bộ này không có khung xương. Sáu nhân vật chơi tiếp tục dùng bộ xương của game. Chuyển động của quái mới gồm hướng nhìn, nhún khi di chuyển và nghiêng khi đánh. Thuộc tính chiến đấu vẫn do vai trò cũ quyết định. Trong `data/frontier.json`, bốn phần tử của `fauna` lần lượt là thủ lĩnh, loài bản địa, hộ vệ mặt đất và hộ vệ trên không.

Sau khi nhập dự án bằng Godot, dùng hồ sơ sạch và chạy `godot --headless --fixed-fps 15 --script res://test/test_viet_collection.gd` để kiểm tra các gói, trại quái, NPC và kiếm.
