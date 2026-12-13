# Chỗ sẵn cho model 3D của Thiên Giới và Ma Giới

Đặt file vào đúng thư mục này (`assets/models/realm/`) và đặt tên đúng như cột **Tên file**. Game nhận các đuôi `.glb`, `.gltf`, `.fbx` và `.obj`; nên dùng `.glb`.

Ví dụ: `tg_dragon.glb`, `mg_tower.fbx`.

Khi mở game lần sau, Godot tự import file và map tự dùng model đó thay cho bản dựng bằng code. Không cần sửa code.

## Quy ước

- **Kích thước không quan trọng**: game tự co giãn model theo cột **Cỡ trong game**.
- **Trục**: Y hướng lên, mặt trước hướng +Z (chuẩn glTF/Blender khi xuất glTF).
- **Gốc toạ độ**: đặt đâu cũng được, game tự đặt lại.
- **Animation**: nếu file có animation (vỗ cánh, uốn lượn, đung đưa) thì animation đầu tiên được chạy lặp.
- **Texture**: nên nhúng sẵn trong `.glb`. Nếu là `.fbx`, để texture cạnh file.
- **Số tam giác**: model rải nhiều lần (cây, hoa, xương) nên dưới 5–10 nghìn tam giác. Model đứng một mình (rồng, tháp, tượng) có thể tới 50–100 nghìn.

Khi chưa có file, mỗi chỗ dùng bản thay thế ghi ở cột cuối.

Sinh vật bay (rồng, phượng, hạc, dơi, quạ) bay theo đường bay có sẵn, đầu hướng theo chiều bay. Rồng dựng bằng code tự uốn thân; model rồng nạp vào thì thân uốn theo animation của chính file đó, nếu không có animation thì thân giữ nguyên dáng.

## Thiên Giới

| Tên file | Là gì | Cỡ trong game | Animation | Đang dùng tạm |
| --- | --- | --- | --- | --- |
| `tg_dragon` | Rồng thân dài. Dùng cho cả Kim Long (bay quanh cung điện) và Thanh Long (bay quanh các đảo ngoài) | dài 70 m | bay, uốn thân | hai rồng dựng bằng code (vàng và xanh ngọc) |
| `tg_phoenix` | Phượng hoàng đuôi dài | sải cánh 16 m | vỗ cánh | chim lửa dựng bằng code |
| `tg_crane` | Tiên hạc đầu đỏ (đàn bay chữ V giữa các đảo và đàn quanh cung điện) | sải cánh 3,2 m | vỗ cánh | hạc dựng bằng code |
| `tg_peak_a` | Núi đá tiên cao (kiểu cột đá Trương Gia Giới) | cao 60 m | — | cột đá `spire_c` tô màu đá xám |
| `tg_peak_b` | Núi đá tiên vừa | cao 46 m | — | `spire_b` |
| `tg_peak_c` | Núi đá tiên nhỏ | cao 34 m | — | `spire_c` |
| `tg_pine` | Tùng cổ thụ mọc trên vách | cao 12 m | đung đưa (tuỳ chọn) | cây tùng có sẵn |
| `tg_peach` | Đào tiên nở hoa | cao 9 m | đung đưa (tuỳ chọn) | cây đào có sẵn |
| `tg_willow` | Liễu rủ bên hồ | cao 10 m | đung đưa (tuỳ chọn) | liễu Đại Việt |
| `tg_bamboo` | Khóm trúc | cao 9 m | — | khóm trúc có sẵn |
| `tg_flowers` | Khóm hoa cỏ nhỏ | cao 0,7 m | — | hoa dựng bằng code |
| `tg_gate` | Sơn môn / cổng tam quan ở đầu cầu | rộng 16 m | — | sơn môn có sẵn, mái vàng |
| `tg_pagoda` | Bảo tháp nhiều tầng | cao 30 m | — | tháp Đại Việt |
| `tg_pavilion` | Đình bát giác trên đỉnh núi | cao 10 m | — | đình lục giác có sẵn |
| `tg_bell_tower` | Chung lâu (lầu chuông) | cao 16 m | — | đình + chuông dựng bằng code |
| `tg_spirit_beast` | Thần thú đứng canh (kỳ lân, bạch hổ, cửu vĩ hồ…) | cao 4 m | đứng thở (tuỳ chọn) | cửu vĩ hồ Đại Việt |
| `tg_statue` | Tượng tiên nhân / thần tướng khổng lồ | cao 26 m | — | thanh cự kiếm vàng trên bệ |

## Ma Giới

| Tên file | Là gì | Cỡ trong game | Animation | Đang dùng tạm |
| --- | --- | --- | --- | --- |
| `mg_dragon` | Ma long. Dùng cho cả Hắc Long (quanh Ma Thành) và Huyết Long (quanh các đảo ngoài) | dài 80 m | bay, uốn thân | hai rồng dựng bằng code (đen vân dung nham, đỏ máu) |
| `mg_bat` | Dơi ma / dực ma (bầy bay quanh ma tháp) | sải cánh 4 m | vỗ cánh | dơi dựng bằng code |
| `mg_crow` | Quạ đen | sải cánh 1,8 m | vỗ cánh | quạ dựng bằng code |
| `mg_peak_a` | Núi đá đen răng cưa cao | cao 60 m | — | cột đá `spire_c` tô đá đen |
| `mg_peak_b` | Núi đá đen vừa | cao 46 m | — | `spire_b` |
| `mg_peak_c` | Núi đá đen nhỏ | cao 34 m | — | `spire_c` |
| `mg_dead_tree` | Cây chết, cành xoắn | cao 10 m | — | cây dựng bằng code |
| `mg_bones` | Đống xương và sọ | rộng 3 m | — | xương dựng bằng code |
| `mg_crystal` | Cụm huyết tinh phát sáng | cao 5 m | — | tinh thể dựng bằng code |
| `mg_tower` | Ma tháp có gai | cao 40 m | — | tháp dựng bằng code |
| `mg_gate` | Cổng xương / cổng quỷ ở đầu cầu | rộng 16 m | — | cổng sừng dựng bằng code |
| `mg_obelisk` | Bia ma văn phát sáng | cao 9 m | — | bia kiếm có sẵn, tô đen |
| `mg_cage` | Lồng sắt treo dưới đảo | cao 5 m | đung đưa (tuỳ chọn) | lồng dựng bằng code |
| `mg_statue` | Tượng ma thần có sừng | cao 28 m | — | cặp sừng khổng lồ trên bệ |
| `mg_beast` | Ma thú canh cổng | cao 5 m | đứng thở (tuỳ chọn) | quái điểu Đại Việt |
