extends Node
## Autoload: XianxiaData
## Complete data definitions ported 1:1 from ma-kiem-luc/src/data/xianxia.ts

const ELEMENTS: Dictionary = {
	"hoa": {
		"id": "hoa", "name": "Hỏa Viêm", "short_name": "HỎA",
		"color": "#ff6b35", "bg_tint": "#2b1008", "rgb": [255, 107, 53],
		"counters": "bang", "status_name": "Thiêu Đốt", "weapon_style": "kiem", "icon": "炎",
	},
	"bang": {
		"id": "bang", "name": "Hàn Băng", "short_name": "BĂNG",
		"color": "#4de8ff", "bg_tint": "#081f2b", "rgb": [77, 232, 255],
		"counters": "huyet", "status_name": "Đóng Băng", "weapon_style": "thuong", "icon": "冰",
	},
	"huyet": {
		"id": "huyet", "name": "Huyết Sát", "short_name": "HUYẾT",
		"color": "#ff3864", "bg_tint": "#2b0814", "rgb": [255, 56, 100],
		"counters": "loi", "status_name": "Phệ Hồn", "weapon_style": "dao", "icon": "血",
	},
	"loi": {
		"id": "loi", "name": "Cửu Tiêu Lôi", "short_name": "LÔI",
		"color": "#d28aff", "bg_tint": "#1d0d2e", "rgb": [210, 138, 255],
		"counters": "hoa", "status_name": "Tê Liệt", "weapon_style": "songdao", "icon": "雷",
	},
}

const ELEMENT_ORDER: Array = ["hoa", "bang", "huyet", "loi"]

const RARITY_META: Dictionary = {
	"pham": {"name": "Phàm Khí", "color": "#9ca8ba", "mult": 1.0, "affix_count": 1, "visual_tier": 0},
	"linh": {"name": "Linh Bảo", "color": "#45f0a2", "mult": 1.24, "affix_count": 2, "visual_tier": 1},
	"dia": {"name": "Cổ Bảo", "color": "#56b6ff", "mult": 1.54, "affix_count": 3, "visual_tier": 2},
	"thien": {"name": "Tiên Bảo", "color": "#ffd166", "mult": 1.94, "affix_count": 4, "visual_tier": 3},
	"tien": {"name": "Thiên Bảo", "color": "#ff52a8", "mult": 2.48, "affix_count": 5, "visual_tier": 4},
	"than": {"name": "Thái Cổ Thần Binh", "color": "#ff3b3b", "mult": 3.18, "affix_count": 6, "visual_tier": 5},
}

const RARITY_STEPS: Array = ["pham", "linh", "dia", "thien", "tien", "than"]

const CULTIVATION_REALMS: Array = [
	{"name": "Ngưng Khí Kỳ", "short": "Ngưng Khí", "step": "Bước 1", "min_level": 1, "color": "#9eb3c8", "atk_bonus": 0, "hp_bonus": 0, "aura_tier": 0},
	{"name": "Trúc Cơ Kỳ", "short": "Trúc Cơ", "step": "Bước 1", "min_level": 4, "color": "#45f0a2", "atk_bonus": 8, "hp_bonus": 45, "aura_tier": 1},
	{"name": "Kết Đan Kỳ", "short": "Kết Đan", "step": "Bước 1", "min_level": 8, "color": "#56b6ff", "atk_bonus": 18, "hp_bonus": 105, "aura_tier": 2},
	{"name": "Nguyên Anh Kỳ", "short": "Nguyên Anh", "step": "Bước 1", "min_level": 13, "color": "#d28aff", "atk_bonus": 32, "hp_bonus": 185, "aura_tier": 3},
	{"name": "Hóa Thần Kỳ · Ngộ Ý Cảnh", "short": "Hóa Thần", "step": "Bước 1", "min_level": 19, "color": "#ffd166", "atk_bonus": 52, "hp_bonus": 290, "aura_tier": 4},
	{"name": "Anh Biến Kỳ", "short": "Anh Biến", "step": "Bước 1", "min_level": 26, "color": "#ff8c42", "atk_bonus": 78, "hp_bonus": 430, "aura_tier": 5},
	{"name": "Vấn Đỉnh Kỳ", "short": "Vấn Đỉnh", "step": "Đỉnh Bước 1", "min_level": 34, "color": "#ff477e", "atk_bonus": 112, "hp_bonus": 620, "aura_tier": 6},
	{"name": "Âm Hư Kỳ", "short": "Âm Hư", "step": "Bước 2", "min_level": 42, "color": "#82f7ff", "atk_bonus": 155, "hp_bonus": 860, "aura_tier": 7},
	{"name": "Dương Thực Kỳ", "short": "Dương Thực", "step": "Bước 2", "min_level": 50, "color": "#ffcf54", "atk_bonus": 205, "hp_bonus": 1150, "aura_tier": 8},
	{"name": "Khuy Niết Kỳ", "short": "Khuy Niết", "step": "Bước 2", "min_level": 60, "color": "#d58cff", "atk_bonus": 265, "hp_bonus": 1520, "aura_tier": 9},
	{"name": "Tịnh Niết Kỳ", "short": "Tịnh Niết", "step": "Bước 2", "min_level": 72, "color": "#ff52a8", "atk_bonus": 340, "hp_bonus": 2050, "aura_tier": 10},
	{"name": "Toái Niết · Đạp Thiên", "short": "Đạp Thiên", "step": "Chí Tôn", "min_level": 85, "color": "#fff4a8", "atk_bonus": 460, "hp_bonus": 2900, "aura_tier": 11},
]

const SECT_ORDER: Array = ["kiem_ton", "luyen_hon", "co_than", "chu_tuoc", "tuyet_vuc", "cam_che"]

const SECTS: Dictionary = {
	"kiem_ton": {
		"id": "kiem_ton", "name": "Hằng Nhạc Kiếm Tôn", "faction": "Chính Đạo",
		"title": "Bạch Y Ngự Kiếm · Cực Thức Huyết Lôi", "element": "hoa",
		"color": "#ff5a5f", "secondary_color": "#ffd166",
		"default_robe": "#dce8f8", "default_scarf": "#ff3b5c",
		"default_avatar": "kiem_tien", "default_pet": "kiem_linh",
		"default_intent": "cuc_canh", "default_movement_art": "suc_dia",
		"visual_signature": "Bạch Y + Kiếm Hạp sau lưng & Phi Kiếm Pixel 3D xoay vòng",
		"playstyle_tag": "Ngự Kiếm Tầm Xa · Bắn Cực Thức Xuyên Bản Đồ",
		"bonus_text": "+20% ATK · +10% Bạo Kích · Tích Cực Thức bắn sét đỏ",
		"description": "Mạch kiếm tu lấy cảm hứng từ Vương Lâm thời Cực Thức! Vung tay phóng phi kiếm, kích hoạt Cực Thức Huyết Lôi xé toạc bầu trời!",
		"start_weapon_idx": 0, "bonus_atk_pct": 20, "bonus_hp": 25, "bonus_qi": 25,
		"bonus_crit": 10, "bonus_lifesteal": 0, "bonus_def": 2,
		"skills": {
			"basic": {"name": "Ngự Kiếm Trảm", "short_name": "Ngự Kiếm", "desc": "Chém kiếm khí bán nguyệt sắc lẹm + phóng phi kiếm tự truy đuổi.", "color": "#ffd166", "qi_cost": 0, "cd": 0.25, "calligraphy": "NGỰ KIẾM"},
			"q": {"name": "Vạn Kiếm Quy Tông", "short_name": "Vạn Kiếm", "desc": "Mở cổng kiếm trên không dội mưa Phi Kiếm Pixel 3D xuyên thủng bãi quái!", "color": "#63e6ff", "qi_cost": 18, "cd": 3.4, "calligraphy": "VẠN KIẾM QUY TÔNG"},
			"e": {"name": "Cực Thức · Huyết Lôi", "short_name": "Cực Thức", "desc": "Xé không gian bằng nhát chém Huyết Lôi đỏ thẫm xuyên bản đồ, nổ bạo kích 2.6x!", "color": "#ff2a54", "qi_cost": 26, "cd": 5.2, "calligraphy": "CỰC THỨC · HUYẾT LÔI"},
			"r": {"name": "Tru Tiên Tứ Kiếm Trận", "short_name": "Tru Tiên Trận", "desc": "Giáng 4 thanh Cự Kiếm 3D cắm xuống đất mở kiếm trận xoay rực, trời hóa huyết kim!", "color": "#ffd166", "qi_cost": 46, "cd": 12.0, "calligraphy": "TRU TIÊN TỨ KIẾM TRẬN"},
			"s5": {"name": "Kiếm Vực Thôn Thiên", "short_name": "Kiếm Vực", "desc": "Khai mở Kiếm Vực gọi liên hoàn 3 cổng Mưa Cự Kiếm xối xả hủy diệt vùng chiến sự!", "color": "#ff7096", "qi_cost": 30, "cd": 9.5, "calligraphy": "KIẾM VỰC THÔN THIÊN"},
		},
	},
	"luyen_hon": {
		"id": "luyen_hon", "name": "Luyện Hồn Tông", "faction": "Ma Tông",
		"title": "Hắc Bào Tôn Hồn Phiên · Vạn Hồn Phệ Thiên", "element": "huyet",
		"color": "#c77dff", "secondary_color": "#ff3864",
		"default_robe": "#1b1429", "default_scarf": "#c77dff",
		"default_avatar": "tu_la", "default_pet": "hon_anh_pet",
		"default_intent": "sat_luc", "default_movement_art": "huyet_don",
		"visual_signature": "Hắc Bào Ma Đạo + Cờ Tôn Hồn Phiên + Quỷ Hỏa Oan Hồn xoay quanh",
		"playstyle_tag": "Triệu Hồi Hồn Tướng 3D · Hút Máu & Biển Hồn",
		"bonus_text": "+14% Hút Máu · +35 Linh Lực · Triệu hồi Kim Sắc Hồn Tướng",
		"description": "Cầm Tôn Hồn Phiên luyện hóa trăm vạn du hồn Chiến Trường Ngoại Vực! Triệu hồi Hồn Tướng 3D xông pha và hút tinh huyết hồi sinh lực không ngừng.",
		"start_weapon_idx": 2, "bonus_atk_pct": 16, "bonus_hp": 35, "bonus_qi": 35,
		"bonus_crit": 8, "bonus_lifesteal": 14, "bonus_def": 2,
		"skills": {
			"basic": {"name": "Phệ Hồn Ma Trảo", "short_name": "Phệ Hồn Trảo", "desc": "Cào 3 vệt Ma Trảo tím-đỏ + phóng 2 Oan Hồn tự đuổi cắn xé & hút máu.", "color": "#c77dff", "qi_cost": 0, "cd": 0.28, "calligraphy": "PHỆ HỒN"},
			"q": {"name": "Kim Sắc Hồn Tướng", "short_name": "Hồn Tướng", "desc": "Vẫy Tôn Hồn Phiên triệu hồi 2 Kim Sắc Hồn Tướng 3D tự động săn quái 14 giây!", "color": "#ffcf54", "qi_cost": 22, "cd": 6.0, "calligraphy": "KIM SẮC HỒN TƯỚNG"},
			"e": {"name": "Vạn Hồn Phệ Thiên", "short_name": "Vạn Hồn", "desc": "Dựng Lốc Xoáy Oan Hồn 3D hút sạch quái xung quanh, nổ sát thương & hồi 28% HP!", "color": "#ff3864", "qi_cost": 28, "cd": 5.8, "calligraphy": "VẠN HỒN PHỆ THIÊN"},
			"r": {"name": "Thập Ức Tôn Hồn Phiên", "short_name": "Tôn Hồn Phiên", "desc": "Cắm Cự Kỳ Tôn Hồn Phiên xuống đất triệu 4 Hồn Tướng, biến trời thành Tử Vong Ma Vực!", "color": "#b55cff", "qi_cost": 48, "cd": 13.0, "calligraphy": "THẬP ỨC TÔN HỒN PHIÊN"},
			"s5": {"name": "Vạn Quỷ Hắc Uyên", "short_name": "Hắc Uyên", "desc": "Xé mở Hắc Uyên Ma Vực hút xoáy yêu ma vào tâm hố đen và rút tinh huyết hồi 30% HP!", "color": "#9d4edd", "qi_cost": 32, "cd": 10.0, "calligraphy": "VẠN QUỶ HẮC UYÊN"},
		},
	},
	"co_than": {
		"id": "co_than", "name": "Cổ Thần Nhất Mạch", "faction": "Cổ Thần",
		"title": "Đồ Ti Truyền Thừa · Tinh Không Cự Nhân", "element": "hoa",
		"color": "#ff9f1c", "secondary_color": "#ff4d29",
		"default_robe": "#3d1e12", "default_scarf": "#ff9f1c",
		"default_avatar": "kim_cuong", "default_pet": "co_tinh_pet",
		"default_intent": "sat_luc", "default_movement_art": "tinh_khong",
		"visual_signature": "Cự Nhân Vạm Vỡ + 3 Sao Cổ Thần Trán + Cổ Tinh Kim Luân xoay quanh",
		"playstyle_tag": "Cận Chiến Bá Đạo · Đập Nứt Đất · Hóa Khổng Lồ 2.4x",
		"bonus_text": "+160 Sinh Lực · +14 Giáp · Đập nứt đất & Hóa Cổ Thần Chân Thân",
		"description": "Kế thừa truyền thừa Cổ Thần Đồ Ti! Nhục thân cường hãn vô song, tung quyền nứt vỡ đại địa và hóa khổng lồ càn quét cả bãi quái lẫn World Boss!",
		"start_weapon_idx": 2, "bonus_atk_pct": 18, "bonus_hp": 160, "bonus_qi": 15,
		"bonus_crit": 6, "bonus_lifesteal": 6, "bonus_def": 14,
		"skills": {
			"basic": {"name": "Cổ Thần Bá Quyền", "short_name": "Bá Quyền", "desc": "Tung quyền sóng Tinh Quang bùng nổ + đòn thứ 3 đập nứt đại địa hất tung địch!", "color": "#ff9f1c", "qi_cost": 0, "cd": 0.27, "calligraphy": "BÁ QUYỀN"},
			"q": {"name": "Tinh Không Xung Kích", "short_name": "Tinh Xung", "desc": "Lao húc bùng lửa Tinh Quang xuyên qua đàn quái, nứt toác mặt đất và vỡ đá!", "color": "#ff6b35", "qi_cost": 16, "cd": 3.6, "calligraphy": "TINH KHÔNG XUNG KÍCH"},
			"e": {"name": "Cổ Thần Trấn Thiên Chưởng", "short_name": "Trấn Thiên", "desc": "Giáng Ngũ Chỉ Cự Chưởng Cổ Thần 3D từ trời đập nát đất, làm choáng & phá giáp!", "color": "#ffd166", "qi_cost": 26, "cd": 5.4, "calligraphy": "TRẤN THIÊN CHƯỞNG"},
			"r": {"name": "Cổ Thần Chân Thân", "short_name": "Chân Thân", "desc": "Hóa thân Cự Nhân Cổ Thần to gấp 2.4 lần trong 12s, +70% ATK, miễn thương & chấn địa!", "color": "#ff521b", "qi_cost": 44, "cd": 14.0, "calligraphy": "CỔ THẦN CHÂN THÂN"},
			"s5": {"name": "Tinh Thần Đế Ấn", "short_name": "Tinh Đế Ấn", "desc": "Dậm chân gọi Trụ Tinh Thần Cổ Đế 3D kèm 3 đợt địa chấn kim-đỏ nghiền nát chiến trường!", "color": "#ffbe0b", "qi_cost": 30, "cd": 9.5, "calligraphy": "TINH THẦN ĐẾ ẤN"},
		},
	},
	"chu_tuoc": {
		"id": "chu_tuoc", "name": "Chu Tước Hỏa Tông", "faction": "Tiên Môn",
		"title": "Chu Tước Pháp Ấn · Thiên Hỏa Phần Thành", "element": "hoa",
		"color": "#ff5400", "secondary_color": "#ffe066",
		"default_robe": "#8f1622", "default_scarf": "#ffbe0b",
		"default_avatar": "kiem_tien", "default_pet": "hoa_phuong_pet",
		"default_intent": "loi_dinh", "default_movement_art": "hoa_hong",
		"visual_signature": "Cẩm Bào Đỏ Rực + Đôi Cánh Lửa Chu Tước + Hỏa Linh Châu bay quanh",
		"playstyle_tag": "Pháp Sư Dội Bom Diện Rộng · Phượng Hoàng & Sao Băng",
		"bonus_text": "+24% Sát Thương Hỏa · +40 Linh Lực · Đôi Cánh Chu Tước rực lửa",
		"description": "Chấp chưởng Chu Tước Hỏa Ấn trấn áp Chu Tước Tinh! Đôi cánh lửa rực sáng bầu trời, triệu hồi Phượng Hoàng Lửa & Mưa Thiên Thạch thiêu rụi vạn ma!",
		"start_weapon_idx": 0, "bonus_atk_pct": 24, "bonus_hp": 30, "bonus_qi": 40,
		"bonus_crit": 10, "bonus_lifesteal": 2, "bonus_def": 3,
		"skills": {
			"basic": {"name": "Chu Tước Hỏa Vũ", "short_name": "Hỏa Vũ", "desc": "Quét sóng lửa Phượng Hoàng + phóng 3 Lông Vũ Lửa hình quạt thiêu đốt địch.", "color": "#ff6b35", "qi_cost": 0, "cd": 0.27, "calligraphy": "HỎA VŨ"},
			"q": {"name": "Chu Tước Phần Thiên", "short_name": "Phần Thiên", "desc": "Triệu hồi Phượng Hoàng Lửa 3D vỗ cánh bay quét qua bãi quái, rải dải dung nham cháy!", "color": "#ff5400", "qi_cost": 20, "cd": 4.0, "calligraphy": "CHU TƯỚC PHẦN THIÊN"},
			"e": {"name": "Thiên Thạch Viêm Ấn", "short_name": "Thiên Thạch", "desc": "Gọi 3 khối Thiên Thạch rực lửa kéo đuôi sao chổi rơi từ không trung nổ tung mặt đất!", "color": "#ffbe0b", "qi_cost": 28, "cd": 5.5, "calligraphy": "THIÊN THẠCH VIÊM ẤN"},
			"r": {"name": "Chu Tước Niết Bàn Trận", "short_name": "Niết Bàn", "desc": "Trận pháp Chu Tước khổng lồ thiêu đốt 14m + đôi Phượng Hoàng cất cánh hồi 40% HP!", "color": "#ff2e00", "qi_cost": 48, "cd": 12.5, "calligraphy": "CHU TƯỚC NIẾT BÀN"},
			"s5": {"name": "Hỏa Long Phần Dã", "short_name": "Bão Hỏa Long", "desc": "Triệu hồi 2 cơn Bão Lửa Xoắn Kép 3D gào thét thiêu rụi toàn bộ ma vật trước mặt!", "color": "#ff8800", "qi_cost": 30, "cd": 9.5, "calligraphy": "HỎA LONG PHẦN DÃ"},
		},
	},
	"tuyet_vuc": {
		"id": "tuyet_vuc", "name": "Tuyết Vực Băng Cung", "faction": "Băng Tộc",
		"title": "Hàn Băng Huyền Kính · Tuyệt Đối Linh Độ", "element": "bang",
		"color": "#4de8ff", "secondary_color": "#e0f7ff",
		"default_robe": "#14426e", "default_scarf": "#7ceeff",
		"default_avatar": "kiem_tien", "default_pet": "bang_ho_pet",
		"default_intent": "sinh_tu", "default_movement_art": "hoa_hong",
		"visual_signature": "Tiên Y Lam Tuyết + 6 Lăng Kính Băng Tinh xoay quanh thân",
		"playstyle_tag": "Đóng Băng Tuyệt Đối · Nổ Tinh Thể Lan Rộng",
		"bonus_text": "+14% Bạo Kích · +45 Linh Lực · Đóng băng cứng quái thành tượng băng",
		"description": "Tuyết Vực Cổ Quốc băng phong ngàn dặm! Xoay chuyển Hàn Băng Huyền Kính đóng băng không gian, rồi bóp nát tinh thể băng nổ tung toàn màn hình!",
		"start_weapon_idx": 1, "bonus_atk_pct": 16, "bonus_hp": 45, "bonus_qi": 45,
		"bonus_crit": 14, "bonus_lifesteal": 2, "bonus_def": 6,
		"skills": {
			"basic": {"name": "Băng Kính Xuyên Tâm", "short_name": "Băng Kính", "desc": "Bắn sóng hoa tuyết + tinh thể băng xuyên thấu 2 kẻ địch kèm làm chậm.", "color": "#4de8ff", "qi_cost": 0, "cd": 0.26, "calligraphy": "BĂNG TIỄN"},
			"q": {"name": "Thiên Lý Băng Phong", "short_name": "Băng Phong", "desc": "Gọi 8 Mặt Kính Băng 3D hội tụ tia hàn quang, ĐÓNG BĂNG CỨNG mọi quái 3.0 giây!", "color": "#7ceeff", "qi_cost": 20, "cd": 4.6, "calligraphy": "THIÊN LÝ BĂNG PHONG"},
			"e": {"name": "Hàn Băng Kính Bạo", "short_name": "Kính Bạo", "desc": "Kích nổ vòng gương băng quanh người, gây sát thương x2 lên kẻ địch đang bị đóng băng!", "color": "#b5f3ff", "qi_cost": 26, "cd": 5.0, "calligraphy": "HÀN BĂNG KÍNH BẠO"},
			"r": {"name": "Tuyệt Đối Linh Độ Vực", "short_name": "Linh Độ Vực", "desc": "Nở Đại Băng Liên 3D giữa bãi kèm 6 Trụ Băng khổng lồ đóng băng cả không gian!", "color": "#4de8ff", "qi_cost": 48, "cd": 12.5, "calligraphy": "TUYỆT ĐỐI LINH ĐỘ"},
			"s5": {"name": "Băng Liên Tuyệt Sát", "short_name": "Băng Liên", "desc": "Trồng 3 đóa Cực Hàn Băng Liên 3D nở rộ tại bãi quái, đóng băng cứng rồi kích nổ!", "color": "#a8f9ff", "qi_cost": 30, "cd": 9.5, "calligraphy": "BĂNG LIÊN TUYỆT SÁT"},
		},
	},
	"cam_che": {
		"id": "cam_che", "name": "Tuế Nguyệt Cấm Điện", "faction": "Cấm Sư",
		"title": "Cấm Phiên Bát Quái · Thời Không Trận Sư", "element": "loi",
		"color": "#ffd166", "secondary_color": "#a855f7",
		"default_robe": "#171c30", "default_scarf": "#ffd166",
		"default_avatar": "loi_de", "default_pet": "loi_long_pet",
		"default_intent": "tue_nguyet", "default_movement_art": "suc_dia",
		"visual_signature": "Đạo Bào Hắc-Kim Cổ + Vòng Bát Quái & Ngọc Phù Cấm Văn xoay quanh",
		"playstyle_tag": "Trận Pháp Chữ Cổ 3D · Hút Gom & Khống Chế Thời Không",
		"bonus_text": "+18% ATK · +16% Bạo Kích · Khắc Cấm Văn 3D nổ liên hoàn",
		"description": "Bậc thầy Cổ Cấm Chế của Tiên Nghịch! Khắc hàng trăm chữ Cấm Văn phát sáng vào hư không, điều khiển Tuế Nguyệt làm mục ruỗng cả Đại Năng!",
		"start_weapon_idx": 3, "bonus_atk_pct": 18, "bonus_hp": 35, "bonus_qi": 45,
		"bonus_crit": 16, "bonus_lifesteal": 3, "bonus_def": 5,
		"skills": {
			"basic": {"name": "Cấm Văn Ấn Kích", "short_name": "Cấm Văn", "desc": "Vẽ vòng phù cổ kim-tím nổ lan sát thương chuẩn xác vào kẻ địch.", "color": "#ffd166", "qi_cost": 0, "cd": 0.26, "calligraphy": "CẤM VĂN"},
			"q": {"name": "Tuế Nguyệt Trảm", "short_name": "Tuế Nguyệt", "desc": "Mở Đồng Hồ Thời Gian 3D vàng rực làm chậm 60% quái & chém đứt sinh cơ!", "color": "#ffdf6b", "qi_cost": 20, "cd": 4.2, "calligraphy": "TUẾ NGUYỆT TRẢM"},
			"e": {"name": "Sát Lục Cấm Phiên", "short_name": "Cấm Phiên", "desc": "Dựng Trận Cấm 3D hút gom quái vào tâm rồi giáng 5 tia Tử Tiêu Lôi chẻ nhánh!", "color": "#d28aff", "qi_cost": 28, "cd": 5.5, "calligraphy": "SÁT LỤC CẤM PHIÊN"},
			"r": {"name": "Thiên Địa Cấm Trận · Cửu Kiếp", "short_name": "Cửu Kiếp Trận", "desc": "Thiên Cơ Bát Quái Chung khổng lồ phủ rợp trời đất, kích nổ liên hoàn 3 đợt Lôi Kiếp!", "color": "#ffd166", "qi_cost": 50, "cd": 13.0, "calligraphy": "THIÊN ĐỊA CẤM TRẬN"},
			"s5": {"name": "Nghịch Chuyển Tuế Nguyệt", "short_name": "Nghịch Thời", "desc": "Ngưng đọng thời gian 3.5s toàn bộ kẻ địch, giảm ngay 50% hồi chiêu [Q][E][R] & hồi 35% Khí!", "color": "#e2b6ff", "qi_cost": 30, "cd": 11.0, "calligraphy": "NGHỊCH CHUYỂN TUẾ NGUYỆT"},
		},
	},
}

const INTENT_ORDER: Array = ["sat_luc", "cuc_canh", "sinh_tu", "tue_nguyet", "loi_dinh"]

const INTENTS: Dictionary = {
	"sat_luc": {
		"id": "sat_luc", "name": "Sát Lục Ý Cảnh", "short": "Sát Lục Ý",
		"calligraphy": "SÁT LỤC Ý CẢNH · HUYẾT NHIỄM THƯƠNG KHUNG",
		"color": "#ff2a54", "sky_tint": "#4a0616", "fog_tint": "#2b050f",
		"unlock_realm_index": 0, "duration_sec": 12.0, "cooldown_sec": 26.0, "atk_bonus_pct": 45,
		"description": "Nhuộm đỏ cả bầu trời bằng sát khí ngút trời, liên tục giáng kiếm sát xuống kẻ địch trong phạm vi 14m & +45% ATK!",
	},
	"cuc_canh": {
		"id": "cuc_canh", "name": "Cực Cảnh Chi Ý", "short": "Cực Cảnh Ý",
		"calligraphy": "CỰC CẢNH CHI Ý · THẦN THỨC DĨ SÁT",
		"color": "#ff1744", "sky_tint": "#36041c", "fog_tint": "#210313",
		"unlock_realm_index": 0, "duration_sec": 11.0, "cooldown_sec": 26.0, "atk_bonus_pct": 55,
		"description": "Ý Cảnh độc quyền của Cực Thức! Mỗi 0.8s phóng tia sét đỏ tự động giật mục tiêu gần nhất, +55% ATK & +25% Bạo Kích!",
	},
	"sinh_tu": {
		"id": "sinh_tu", "name": "Sinh Tử Ý Cảnh", "short": "Sinh Tử Ý",
		"calligraphy": "SINH TỬ Ý CẢNH · ÂM DƯƠNG LUÂN HỒI",
		"color": "#7ceeff", "sky_tint": "#092438", "fog_tint": "#061826",
		"unlock_realm_index": 1, "duration_sec": 13.0, "cooldown_sec": 26.0, "atk_bonus_pct": 36,
		"description": "Trải vòng Thái Cực Âm Dương khổng lồ trên mặt đất: rút sinh cơ kẻ địch (hồi 4% HP/nhịp) và làm chậm băng giá!",
	},
	"tue_nguyet": {
		"id": "tue_nguyet", "name": "Tuế Nguyệt Ý Cảnh", "short": "Tuế Nguyệt",
		"calligraphy": "TUẾ NGUYỆT Ý CẢNH · NHẤT NIỆM THƯƠNG HẢI",
		"color": "#ffd166", "sky_tint": "#2e2208", "fog_tint": "#1f1705",
		"unlock_realm_index": 2, "duration_sec": 12.0, "cooldown_sec": 28.0, "atk_bonus_pct": 42,
		"description": "Đồng hồ cổ tự xoay trên mặt đất làm chậm 60% tốc độ quái & giảm hồi chiêu kỹ năng cực nhanh!",
	},
	"loi_dinh": {
		"id": "loi_dinh", "name": "Cửu Tiêu Lôi Đình Ý", "short": "Lôi Đình Ý",
		"calligraphy": "LÔI ĐÌNH Ý CẢNH · THẦN PHẠT GIÁNG THẾ",
		"color": "#d28aff", "sky_tint": "#1f0b3d", "fog_tint": "#140729",
		"unlock_realm_index": 3, "duration_sec": 12.0, "cooldown_sec": 28.0, "atk_bonus_pct": 52,
		"description": "Mây đen sấm tím vần vũ trên đầu, giáng cột Thiên Lôi 3D liên thanh hủy diệt cả chiến trường!",
	},
}

const MOVEMENT_ART_ORDER: Array = ["suc_dia", "hoa_hong", "huyet_don", "loi_don", "tinh_khong"]

const MOVEMENT_ARTS: Dictionary = {
	"suc_dia": {
		"id": "suc_dia", "name": "Súc Địa Thành Thốn", "short": "Súc Địa Bộ",
		"color": "#ffd166", "trail_color": "#63e6ff", "speed_mult": 1.35, "cd_sec": 0.85, "cost_ha_linh": 0,
		"description": "Thân pháp trứ danh của Vương Lâm! Thu nhỏ tấc đất dịch chuyển tức thời, tạo vòng rune không gian ở điểm đi & điểm đến!",
	},
	"hoa_hong": {
		"id": "hoa_hong", "name": "Hóa Hồng Độn Pháp", "short": "Hóa Hồng",
		"color": "#4de8ff", "trail_color": "#45f0a2", "speed_mult": 1.55, "cd_sec": 0.78, "cost_ha_linh": 120,
		"description": "Hóa thành luồng cầu vồng ánh sáng lao vút cực xa, để lại dải hào quang rực rỡ trên không trung!",
	},
	"huyet_don": {
		"id": "huyet_don", "name": "Huyết Độn Chi Thuật", "short": "Huyết Độn",
		"color": "#ff3864", "trail_color": "#ff1744", "speed_mult": 1.3, "cd_sec": 0.9, "cost_ha_linh": 180,
		"description": "Hóa sương máu đỏ lướt xuyên địch, để lại huyết ảnh phát nổ gây sát thương & hút máu!",
	},
	"loi_don": {
		"id": "loi_don", "name": "Lôi Độn · Thiên Cương", "short": "Lôi Độn",
		"color": "#d28aff", "trail_color": "#b55cff", "speed_mult": 1.48, "cd_sec": 0.82, "cost_ha_linh": 260,
		"description": "Hóa tia chớp tím xé gió, giật cột sét xuống mọi kẻ địch đứng dọc đường lướt!",
	},
	"tinh_khong": {
		"id": "tinh_khong", "name": "Tinh Không Na Di", "short": "Tinh Không",
		"color": "#ffcf54", "trail_color": "#a855f7", "speed_mult": 1.65, "cd_sec": 0.72, "cost_ha_linh": 420,
		"description": "Bước qua khe nứt tinh không vũ trụ, xuất hiện với sóng xung kích tinh tú đẩy văng kẻ địch!",
	},
}

const TITLE_ORDER: Array = [
	"hang_nhac_de_tu", "truc_co_thien_kieu", "huyet_tay_dang_gia", "cuc_thuc_ma_dau",
	"co_than_truyen_nhan", "hoa_than_ngo_dao", "do_kiep_nghich_thien", "thien_nghich_chi_chu",
	"van_dinh_thuong_khung", "dap_thien_chi_ton",
]

const TITLES: Dictionary = {
	"hang_nhac_de_tu": {"id": "hang_nhac_de_tu", "name": "Hằng Nhạc Ngoại Môn", "color": "#9eb3c8", "glow": "#4de8ff", "bonus_atk": 4, "bonus_hp": 20, "bonus_crit": 1, "requirement_text": "Mặc định khi nhập thế"},
	"truc_co_thien_kieu": {"id": "truc_co_thien_kieu", "name": "Trúc Cơ Thiên Kiêu", "color": "#45f0a2", "glow": "#45f0a2", "bonus_atk": 10, "bonus_hp": 60, "bonus_crit": 3, "requirement_text": "Đạt cảnh giới Trúc Cơ Kỳ"},
	"huyet_tay_dang_gia": {"id": "huyet_tay_dang_gia", "name": "☠ Huyết Tẩy Đằng Gia", "color": "#ff3864", "glow": "#ff1744", "bonus_atk": 18, "bonus_hp": 90, "bonus_crit": 5, "requirement_text": "Trảm Đại Năng Đằng Hóa Nguyên"},
	"cuc_thuc_ma_dau": {"id": "cuc_thuc_ma_dau", "name": "⚡ Cực Thức Ma Đầu", "color": "#ff5277", "glow": "#ff2a54", "bonus_atk": 24, "bonus_hp": 110, "bonus_crit": 7, "requirement_text": "Tiêu diệt 80 yêu ma / địch thủ"},
	"co_than_truyen_nhan": {"id": "co_than_truyen_nhan", "name": "★ Cổ Thần Truyền Nhân", "color": "#ff9f1c", "glow": "#ffd166", "bonus_atk": 28, "bonus_hp": 220, "bonus_crit": 5, "requirement_text": "Trảm Cổ Thần Ma Tượng tại Cổ Thần Chi Địa"},
	"hoa_than_ngo_dao": {"id": "hoa_than_ngo_dao", "name": "☯ Hóa Thần Ngộ Ý Cảnh", "color": "#ffd166", "glow": "#ffd166", "bonus_atk": 35, "bonus_hp": 260, "bonus_crit": 8, "requirement_text": "Đột phá cảnh giới Hóa Thần Kỳ"},
	"do_kiep_nghich_thien": {"id": "do_kiep_nghich_thien", "name": "⚡ Độ Kiếp Nghịch Thiên", "color": "#d28aff", "glow": "#b55cff", "bonus_atk": 32, "bonus_hp": 240, "bonus_crit": 9, "requirement_text": "Vượt qua 1 lần Độ Kiếp 9 Đạo Thiên Lôi"},
	"thien_nghich_chi_chu": {"id": "thien_nghich_chi_chu", "name": "❖ Chủ Nhân Thiên Nghịch Châu", "color": "#63e6ff", "glow": "#ffd166", "bonus_atk": 40, "bonus_hp": 300, "bonus_crit": 10, "requirement_text": "Nâng Linh Tuyền Thiên Nghịch Châu lên Cấp 3"},
	"van_dinh_thuong_khung": {"id": "van_dinh_thuong_khung", "name": "👑 Vấn Đỉnh Thương Khung", "color": "#ff52a8", "glow": "#ff52a8", "bonus_atk": 60, "bonus_hp": 450, "bonus_crit": 12, "requirement_text": "Đạt Vấn Đỉnh Kỳ hoặc trảm La Thiên Lôi Tôn"},
	"dap_thien_chi_ton": {"id": "dap_thien_chi_ton", "name": "✦ ĐẠP THIÊN CHÍ TÔN ✦", "color": "#fff4a8", "glow": "#ff6b35", "bonus_atk": 95, "bonus_hp": 750, "bonus_crit": 16, "requirement_text": "Trảm Thiên Đạo Ý Chí tại Đạp Thiên Chi Kiều"},
}

const SECT_RANKS: Array = [
	{"name": "Ngoại Môn Đệ Tử", "min_contrib": 0, "color": "#9eb3c8"},
	{"name": "Nội Môn Đệ Tử", "min_contrib": 80, "color": "#45f0a2"},
	{"name": "Hạch Tâm Chân Truyền", "min_contrib": 220, "color": "#56b6ff"},
	{"name": "Truyền Công Trưởng Lão", "min_contrib": 480, "color": "#ffd166"},
	{"name": "Tông Chủ Nhất Phái", "min_contrib": 900, "color": "#ff52a8"},
	{"name": "Tinh Vực Chí Tôn", "min_contrib": 1600, "color": "#fff2a6"},
]

const APPEARANCE_SWATCHES: Dictionary = {
	"hair_colors": [
		{"label": "Huyền Mặc", "hex": "#141722"},
		{"label": "Bạch Phát Tiên", "hex": "#eef4ff"},
		{"label": "Huyết Ma Đỏ", "hex": "#a81c36"},
		{"label": "Tử Lôi Tím", "hex": "#6c2eb9"},
		{"label": "Kim Dương", "hex": "#d9a441"},
		{"label": "Hàn Lam", "hex": "#287ea6"},
	],
	"robe_colors": [
		{"label": "Bạch Y Tiên", "hex": "#dce8f8"},
		{"label": "Hắc Bào Ma", "hex": "#1b1429"},
		{"label": "Chu Tước Hồng", "hex": "#8f1622"},
		{"label": "Tuyết Vực Lam", "hex": "#14426e"},
		{"label": "Cổ Thần Đồng", "hex": "#3d1e12"},
		{"label": "Hắc Kim Cấm", "hex": "#171c30"},
	],
	"scarf_colors": [
		{"label": "Huyết Lôi Đỏ", "hex": "#ff3b5c"},
		{"label": "Tôn Hồn Tím", "hex": "#c77dff"},
		{"label": "Cổ Thần Vàng", "hex": "#ff9f1c"},
		{"label": "Hàn Băng Lam", "hex": "#4de8ff"},
		{"label": "Thanh Ngọc", "hex": "#45f0a2"},
		{"label": "Đế Vương Kim", "hex": "#ffd166"},
	],
	"skin_colors": [
		{"label": "Ngọc Sáng", "hex": "#f4d3b8"},
		{"label": "Tiên Bạch", "hex": "#fae3d0"},
		{"label": "Đồng Cổ Thần", "hex": "#d49a6a"},
		{"label": "Tuyết Lãnh", "hex": "#e2e8f5"},
	],
}

const MOUNT_ORDER: Array = ["linh_ma", "ngu_kiem", "bach_ho", "hoa_ky_lan", "cuu_vi_ho", "kim_long"]

const MOUNTS: Dictionary = {
	"none": {"id": "none", "name": "Đi Bộ Khinh Công", "rarity": "pham", "speed_bonus_pct": 0, "hp_bonus": 0, "element": "hoa", "cost_ha_linh": 0, "cost_trung_linh": 0, "cost_thuong_linh": 0, "description": "Thu hồi tọa kỵ, dùng thân pháp Súc Địa Thành Thốn.", "color": "#9ca8ba"},
	"linh_ma": {"id": "linh_ma", "name": "Thanh Phong Linh Mã", "rarity": "linh", "speed_bonus_pct": 42, "hp_bonus": 45, "element": "bang", "cost_ha_linh": 0, "cost_trung_linh": 0, "cost_thuong_linh": 0, "description": "Tuấn mã linh thú mô hình .GLB chạy nước đại mượt mà.", "color": "#45f0a2"},
	"ngu_kiem": {"id": "ngu_kiem", "name": "Ngự Kiếm Phi Hành", "rarity": "dia", "speed_bonus_pct": 58, "hp_bonus": 75, "element": "loi", "cost_ha_linh": 240, "cost_trung_linh": 0, "cost_thuong_linh": 0, "description": "Đạp lên Cự Kiếm phát sáng lướt gió xuyên tầng mây tiên hiệp!", "color": "#56b6ff"},
	"bach_ho": {"id": "bach_ho", "name": "Tuyết Vực Bạch Hổ", "rarity": "dia", "speed_bonus_pct": 68, "hp_bonus": 120, "element": "bang", "cost_ha_linh": 0, "cost_trung_linh": 7, "cost_thuong_linh": 0, "description": "Thần thú Bạch Hổ Tuyết Vực, mỗi bước chân tỏa hàn khí.", "color": "#4de8ff"},
	"hoa_ky_lan": {"id": "hoa_ky_lan", "name": "Chu Tước Hỏa Kỳ Lân", "rarity": "thien", "speed_bonus_pct": 78, "hp_bonus": 175, "element": "hoa", "cost_ha_linh": 0, "cost_trung_linh": 14, "cost_thuong_linh": 0, "description": "Thụy thú Thượng Cổ toàn thân bốc hỏa diễm vàng đỏ.", "color": "#ff6b35"},
	"cuu_vi_ho": {"id": "cuu_vi_ho", "name": "Cửu Vĩ Yêu Hồ", "rarity": "tien", "speed_bonus_pct": 88, "hp_bonus": 240, "element": "loi", "cost_ha_linh": 0, "cost_trung_linh": 0, "cost_thuong_linh": 2, "description": "Linh hồ chín đuôi Yêu Linh Chi Địa phát sáng tử quang.", "color": "#d28aff"},
	"kim_long": {"id": "kim_long", "name": "Thái Cổ Tinh Long", "rarity": "than", "speed_bonus_pct": 100, "hp_bonus": 360, "element": "hoa", "cost_ha_linh": 0, "cost_trung_linh": 0, "cost_thuong_linh": 5, "description": "Chí tôn Thần Long uốn lượn bay cao giữa tinh không, +100% tốc chạy & +360 HP!", "color": "#ffdf6b"},
}

const AVATAR_ORDER: Array = ["kiem_tien", "tu_la", "kim_cuong", "loi_de"]

const DHARMA_AVATARS: Dictionary = {
	"kiem_tien": {"id": "kiem_tien", "name": "Vạn Kiếm Tiên Tôn Pháp Tướng", "subtitle": "8 Thanh Thần Kiếm Hào Quang · +65% ATK", "element": "hoa", "color": "#ffd166", "atk_bonus_pct": 65, "dmg_reduce_pct": 30, "duration_sec": 18.0, "cooldown_sec": 36.0, "unlock_cost_trung_linh": 0, "description": "Hiển hóa cự nhân Kiếm Tiên phát sáng sau lưng cùng 8 thanh thần kiếm xoay vòng!"},
	"tu_la": {"id": "tu_la", "name": "Huyết Ngục Tu La Ma Tướng", "subtitle": "Tứ Thủ Ma Thần · +80% ATK & Hút Máu", "element": "huyet", "color": "#ff3864", "atk_bonus_pct": 80, "dmg_reduce_pct": 25, "duration_sec": 18.0, "cooldown_sec": 36.0, "unlock_cost_trung_linh": 6, "description": "Triệu hồi Pháp Thân Tu La 4 tay huyết quang rực cháy, khuếch đại bạo sát và hút máu."},
	"kim_cuong": {"id": "kim_cuong", "name": "Cổ Thần Đồ Ti Hư Ảnh", "subtitle": "Thái Cổ Tinh Văn · +55% Giảm Sát Thương", "element": "hoa", "color": "#ff9f1c", "atk_bonus_pct": 55, "dmg_reduce_pct": 55, "duration_sec": 20.0, "cooldown_sec": 38.0, "unlock_cost_trung_linh": 6, "description": "Hiển hóa Cự Nhân Cổ Thần Đồ Ti rực kim quang sau lưng, bất hoại trước vạn ma!"},
	"loi_de": {"id": "loi_de", "name": "Cửu Thiên Lôi Đế Pháp Thân", "subtitle": "Lôi Trì Cấm Chế · +75% ATK & Giật Sét", "element": "loi", "color": "#d28aff", "atk_bonus_pct": 75, "dmg_reduce_pct": 32, "duration_sec": 18.0, "cooldown_sec": 36.0, "unlock_cost_trung_linh": 10, "description": "Lôi Đế đội mũ miện sấm sét giáng lâm, mỗi giây phóng Thiên Lôi hủy diệt xung quanh!"},
}

const PLANE_ORDER: Array = ["chu_tuoc_tinh", "co_than_tuyet_vuc", "la_thien_tinh_vuc", "thai_co_tien_cuong"]

const PLANES: Dictionary = {
	"chu_tuoc_tinh": {
		"id": "chu_tuoc_tinh", "order": 1, "name": "GIỚI DIỆN I · CHU TƯỚC TINH",
		"realm_band": "Ngưng Khí → Kết Đan", "color": "#45f0a2",
		"description": "Khởi nguồn tu đạo trên Chu Tước Tinh: Hằng Nhạc Sơn Môn, Huyết Hải Đằng Gia & Chiến Trường Ngoại Vực đầy oan hồn.",
		"zones": ["hang_nhac_son", "huyet_hai_dang_gia", "ngoai_vuc_chien_truong"],
	},
	"co_than_tuyet_vuc": {
		"id": "co_than_tuyet_vuc", "order": 2, "name": "GIỚI DIỆN II · CỔ THẦN & TUYẾT VỰC",
		"realm_band": "Nguyên Anh → Hóa Thần (Ý Cảnh)", "color": "#4de8ff",
		"description": "Vượt tinh môn tiến vào Cổ Thần Chi Địa đoạt truyền thừa Đồ Ti, Ngộ Ý Cảnh tại Tuyết Vực Quốc & tranh đoạt Chu Tước Mộ!",
		"zones": ["co_than_chi_dia", "tuyet_vuc_bang_quoc", "chu_tuoc_mo"],
	},
	"la_thien_tinh_vuc": {
		"id": "la_thien_tinh_vuc", "order": 3, "name": "GIỚI DIỆN III · LÔI TIÊN & LA THIÊN TINH VỰC",
		"realm_band": "Anh Biến → Vấn Đỉnh", "color": "#d28aff",
		"description": "Bước ra khỏi Chu Tước Tinh! Tiến vào Lôi Tiên Giới, Cổ Yêu Thành & Tinh Hà Đạo Trường quyết chiến các Đại Năng Vấn Đỉnh!",
		"zones": ["loi_tien_gioi", "yeu_linh_chi_dia", "la_thien_dao_truong"],
	},
	"thai_co_tien_cuong": {
		"id": "thai_co_tien_cuong", "order": 4, "name": "GIỚI DIỆN IV · THÁI CỔ TIÊN CƯƠNG (BƯỚC 2)",
		"realm_band": "Âm Hư → Toái Niết · Đạp Thiên", "color": "#ffd166",
		"description": "Cảnh giới Bước 2 rộng lớn vô biên! Phế tích Tiên Giới, Hư Không Hải & Đạp Thiên Chi Kiều nghịch thiên trảm Thiên Đạo!",
		"zones": ["thai_co_than_canh", "huyen_hai_vo_tan", "dap_thien_chi_kieu"],
	},
}

const ZONE_ORDER: Array = [
	"hang_nhac_son", "huyet_hai_dang_gia", "ngoai_vuc_chien_truong",
	"co_than_chi_dia", "tuyet_vuc_bang_quoc", "chu_tuoc_mo",
	"loi_tien_gioi", "yeu_linh_chi_dia", "la_thien_dao_truong",
	"thai_co_than_canh", "huyen_hai_vo_tan", "dap_thien_chi_kieu",
]

const WORLD_ZONES: Dictionary = {
	"hang_nhac_son": {
		"id": "hang_nhac_son", "plane_id": "chu_tuoc_tinh", "order": 1,
		"name": "Hằng Nhạc Tiên Sơn", "subtitle": "Sơn Môn Khởi Đầu · Biển Mây Trắng · Tư Đồ Nam & Chợ Giao Dịch",
		"category": "Tông Môn · Thành Trì", "min_level": 1, "recommended_realm": "Khu An Toàn · Ngưng Khí+", "is_safe_hub": true,
		"sky_top": [14, 34, 68], "sky_horizon": [74, 136, 178], "fog_color": [24, 48, 78],
		"moon_color": "#ffe9ad", "cloud_color": "#b9dcff", "terrain_palette": "jade",
		"boss_archetype": "", "boss_name": "", "boss_title": "",
		"connected_zones": ["huyet_hai_dang_gia", "ngoai_vuc_chien_truong", "co_than_chi_dia"],
	},
	"huyet_hai_dang_gia": {
		"id": "huyet_hai_dang_gia", "plane_id": "chu_tuoc_tinh", "order": 2,
		"name": "Đằng Gia Thành · Huyết Hải", "subtitle": "Thành cổ dưới Huyết Nguyệt · Nơi Cực Thức Huyết Lôi chấn động Chu Tước Tinh!",
		"category": "Chiến Trường · Luyện Cấp", "min_level": 2, "recommended_realm": "Ngưng Khí – Trúc Cơ", "is_safe_hub": false,
		"sky_top": [36, 6, 16], "sky_horizon": [115, 22, 42], "fog_color": [48, 10, 20],
		"moon_color": "#ff4268", "cloud_color": "#ff6e8a", "terrain_palette": "blood",
		"boss_archetype": "boss_dang_hoa_nguyen", "boss_name": "Đằng Hóa Nguyên", "boss_title": "Nguyên Anh Lão Tổ",
		"connected_zones": ["hang_nhac_son", "ngoai_vuc_chien_truong"],
	},
	"ngoai_vuc_chien_truong": {
		"id": "ngoai_vuc_chien_truong", "plane_id": "chu_tuoc_tinh", "order": 3,
		"name": "Chiến Trường Ngoại Vực", "subtitle": "Mảnh vỡ chiến trường cổ lơ lửng giữa hư không · Vạn oan hồn du đãng!",
		"category": "Chiến Trường · Luyện Cấp", "min_level": 6, "recommended_realm": "Trúc Cơ – Kết Đan", "is_safe_hub": false,
		"sky_top": [18, 12, 38], "sky_horizon": [64, 36, 102], "fog_color": [28, 18, 52],
		"moon_color": "#c77dff", "cloud_color": "#8d64c9", "terrain_palette": "void",
		"boss_archetype": "boss_du_hon_thong_linh", "boss_name": "Vạn Hồn Thống Lĩnh", "boss_title": "Kết Đan Hồn Ma",
		"connected_zones": ["huyet_hai_dang_gia", "co_than_chi_dia"],
	},
	"co_than_chi_dia": {
		"id": "co_than_chi_dia", "plane_id": "co_than_tuyet_vuc", "order": 4,
		"name": "Cổ Thần Chi Địa", "subtitle": "Sa mạc Tinh Quang & hài cốt Cổ Thần Đồ Ti khổng lồ!",
		"category": "Bí Cảnh · Ngộ Đạo", "min_level": 10, "recommended_realm": "Kết Đan – Nguyên Anh", "is_safe_hub": false,
		"sky_top": [44, 24, 10], "sky_horizon": [148, 86, 32], "fog_color": [56, 32, 14],
		"moon_color": "#ffb74d", "cloud_color": "#f5b864", "terrain_palette": "desert",
		"boss_archetype": "boss_co_than_ma_tuong", "boss_name": "Cổ Thần Ma Tượng", "boss_title": "Bát Tinh Cổ Thần Hư Ảnh",
		"connected_zones": ["ngoai_vuc_chien_truong", "tuyet_vuc_bang_quoc"],
	},
	"tuyet_vuc_bang_quoc": {
		"id": "tuyet_vuc_bang_quoc", "plane_id": "co_than_tuyet_vuc", "order": 5,
		"name": "Tuyết Vực Cổ Quốc", "subtitle": "Đỉnh băng ngàn năm · Nơi Hóa Thần ngộ Sinh Tử & Tuyệt Tình Ý Cảnh!",
		"category": "Bí Cảnh · Ngộ Đạo", "min_level": 15, "recommended_realm": "Nguyên Anh – Hóa Thần", "is_safe_hub": false,
		"sky_top": [10, 32, 58], "sky_horizon": [78, 174, 224], "fog_color": [20, 52, 82],
		"moon_color": "#99f3ff", "cloud_color": "#b5f0ff", "terrain_palette": "snow",
		"boss_archetype": "boss_hong_diep", "boss_name": "Hồng Điệp Tiên Tử", "boss_title": "Hóa Thần Tuyệt Tình Đại Năng",
		"connected_zones": ["co_than_chi_dia", "chu_tuoc_mo"],
	},
	"chu_tuoc_mo": {
		"id": "chu_tuoc_mo", "plane_id": "co_than_tuyet_vuc", "order": 6,
		"name": "Chu Tước Cổ Mộ", "subtitle": "Biển dung nham hỏa diễm · Nơi tranh đoạt Chu Tước Thánh Ấn!",
		"category": "Cấm Địa · Đại Năng", "min_level": 20, "recommended_realm": "Hóa Thần", "is_safe_hub": false,
		"sky_top": [46, 12, 8], "sky_horizon": [176, 56, 20], "fog_color": [64, 20, 12],
		"moon_color": "#ff7b29", "cloud_color": "#ff8a47", "terrain_palette": "lava",
		"boss_archetype": "boss_chu_tuoc_thanh_ton", "boss_name": "Chu Tước Thánh Tôn", "boss_title": "Hóa Thần Đỉnh Phong",
		"connected_zones": ["tuyet_vuc_bang_quoc", "loi_tien_gioi"],
	},
	"loi_tien_gioi": {
		"id": "loi_tien_gioi", "plane_id": "la_thien_tinh_vuc", "order": 7,
		"name": "Lôi Tiên Giới · Cửu Tiêu Trì", "subtitle": "Vỡ nát Lôi Giới · Thiên lôi tím chằng chịt giữa tầng mây!",
		"category": "Bí Cảnh · Ngộ Đạo", "min_level": 25, "recommended_realm": "Hóa Thần – Anh Biến", "is_safe_hub": false,
		"sky_top": [22, 8, 48], "sky_horizon": [98, 42, 168], "fog_color": [34, 14, 68],
		"moon_color": "#e2b6ff", "cloud_color": "#b57cff", "terrain_palette": "thunder",
		"boss_archetype": "boss_loi_tien_dien_chu", "boss_name": "Lôi Tiên Điện Chủ", "boss_title": "Anh Biến Lôi Đế",
		"connected_zones": ["chu_tuoc_mo", "yeu_linh_chi_dia"],
	},
	"yeu_linh_chi_dia": {
		"id": "yeu_linh_chi_dia", "plane_id": "la_thien_tinh_vuc", "order": 8,
		"name": "Yêu Linh Chi Địa · Cổ Yêu Thành", "subtitle": "Rừng cổ thụ phát sáng ma lực & đầm lầy yêu khí ngàn năm!",
		"category": "Chiến Trường · Luyện Cấp", "min_level": 30, "recommended_realm": "Anh Biến", "is_safe_hub": false,
		"sky_top": [8, 30, 26], "sky_horizon": [32, 112, 88], "fog_color": [14, 42, 36],
		"moon_color": "#6bffc8", "cloud_color": "#5de8b0", "terrain_palette": "swamp",
		"boss_archetype": "boss_co_yeu_hoang", "boss_name": "Cổ Yêu Hoàng", "boss_title": "Vấn Đỉnh Yêu Tôn",
		"connected_zones": ["loi_tien_gioi", "la_thien_dao_truong"],
	},
	"la_thien_dao_truong": {
		"id": "la_thien_dao_truong", "plane_id": "la_thien_tinh_vuc", "order": 9,
		"name": "La Thiên Tinh Hà Đạo Trường", "subtitle": "Đảo đá trôi giữa dải ngân hà · Đại chiến Vấn Đỉnh Tinh Vực!",
		"category": "Cấm Địa · Đại Năng", "min_level": 35, "recommended_realm": "Vấn Đỉnh Kỳ", "is_safe_hub": false,
		"sky_top": [8, 12, 42], "sky_horizon": [48, 72, 168], "fog_color": [14, 22, 58],
		"moon_color": "#a3d5ff", "cloud_color": "#789eff", "terrain_palette": "star",
		"boss_archetype": "boss_la_thien_loi_ton", "boss_name": "La Thiên Lôi Tôn", "boss_title": "Vấn Đỉnh Đại Viên Mãn",
		"connected_zones": ["yeu_linh_chi_dia", "thai_co_than_canh"],
	},
	"thai_co_than_canh": {
		"id": "thai_co_than_canh", "plane_id": "thai_co_tien_cuong", "order": 10,
		"name": "Thái Cổ Thần Cảnh", "subtitle": "Phế tích Tiên Giới lơ lửng trên biển mây vàng rực rỡ!",
		"category": "Bí Cảnh · Ngộ Đạo", "min_level": 42, "recommended_realm": "Âm Hư – Dương Thực", "is_safe_hub": false,
		"sky_top": [40, 28, 8], "sky_horizon": [188, 134, 42], "fog_color": [58, 40, 14],
		"moon_color": "#fff2a6", "cloud_color": "#ffda7d", "terrain_palette": "gold",
		"boss_archetype": "boss_thai_co_kiem_de", "boss_name": "Thái Cổ Kiếm Đế", "boss_title": "Bước 2 · Dương Thực Đại Năng",
		"connected_zones": ["la_thien_dao_truong", "huyen_hai_vo_tan"],
	},
	"huyen_hai_vo_tan": {
		"id": "huyen_hai_vo_tan", "plane_id": "thai_co_tien_cuong", "order": 11,
		"name": "Vô Tận Hư Không Hải", "subtitle": "Vết nứt thời không đen tím · Nơi Khuy Niết – Tịnh Niết tranh phong!",
		"category": "Cấm Địa · Đại Năng", "min_level": 54, "recommended_realm": "Khuy Niết – Tịnh Niết", "is_safe_hub": false,
		"sky_top": [12, 6, 26], "sky_horizon": [92, 26, 128], "fog_color": [22, 10, 42],
		"moon_color": "#ff70d9", "cloud_color": "#a55eea", "terrain_palette": "void",
		"boss_archetype": "boss_hu_khong_thien_su", "boss_name": "Hư Không Thiên Đạo Sứ", "boss_title": "Bước 2 · Tịnh Niết Chí Tôn",
		"connected_zones": ["thai_co_than_canh", "dap_thien_chi_kieu"],
	},
	"dap_thien_chi_kieu": {
		"id": "dap_thien_chi_kieu", "plane_id": "thai_co_tien_cuong", "order": 12,
		"name": "Đạp Thiên Chi Kiều", "subtitle": "Thang trời tối thượng · Đạp phá Thiên Môn, chứng đạo Đạp Thiên!",
		"category": "Cấm Địa · Đại Năng", "min_level": 68, "recommended_realm": "Toái Niết · Đạp Thiên", "is_safe_hub": false,
		"sky_top": [34, 14, 52], "sky_horizon": [215, 168, 72], "fog_color": [48, 28, 62],
		"moon_color": "#ffffff", "cloud_color": "#ffe79e", "terrain_palette": "gold",
		"boss_archetype": "boss_thien_dao_y_chi", "boss_name": "Thiên Đạo Ý Chí", "boss_title": "Thiên Môn Thủ Hộ · Đại Năng Đỉnh Cao",
		"connected_zones": ["huyen_hai_vo_tan", "hang_nhac_son"],
	},
}

const ENEMY_ARCHETYPES: Dictionary = {
	"cuong_thi": {"id": "cuong_thi", "name": "Đằng Gia Huyết Thi", "boss_title": "", "element": "huyet", "is_boss": false, "hp": 92, "atk": 12, "speed": 3.1, "range": 1.5, "attack_cd": 1.4, "windup": 0.42, "radius": 0.56, "xp": 30, "stones": 6, "bac": 18},
	"yeu_lang": {"id": "yeu_lang", "name": "Ngoại Vực Hồn Lang", "boss_title": "", "element": "loi", "is_boss": false, "hp": 78, "atk": 14, "speed": 5.0, "range": 1.4, "attack_cd": 1.1, "windup": 0.32, "radius": 0.52, "xp": 32, "stones": 7, "bac": 22},
	"hoa_ma": {"id": "hoa_ma", "name": "Chu Tước Viêm Linh", "boss_title": "", "element": "hoa", "is_boss": false, "hp": 82, "atk": 16, "speed": 3.4, "range": 7.4, "attack_cd": 1.9, "windup": 0.55, "radius": 0.52, "xp": 36, "stones": 8, "bac": 24},
	"kiem_khoi": {"id": "kiem_khoi", "name": "Cổ Thần Khôi Lỗi", "boss_title": "", "element": "hoa", "is_boss": false, "hp": 135, "atk": 19, "speed": 3.6, "range": 1.9, "attack_cd": 1.45, "windup": 0.48, "radius": 0.62, "xp": 46, "stones": 10, "bac": 30},
	"huyet_tu": {"id": "huyet_tu", "name": "Luyện Hồn Oan Linh", "boss_title": "", "element": "huyet", "is_boss": false, "hp": 112, "atk": 20, "speed": 4.1, "range": 7.0, "attack_cd": 1.75, "windup": 0.46, "radius": 0.55, "xp": 48, "stones": 11, "bac": 32},
	"han_linh": {"id": "han_linh", "name": "Tuyết Vực Hàn Hồn", "boss_title": "", "element": "bang", "is_boss": false, "hp": 104, "atk": 19, "speed": 3.8, "range": 7.8, "attack_cd": 1.75, "windup": 0.48, "radius": 0.52, "xp": 46, "stones": 10, "bac": 30},
	"loi_anh": {"id": "loi_anh", "name": "Lôi Tiên Kiếm Ảnh", "boss_title": "", "element": "loi", "is_boss": false, "hp": 115, "atk": 24, "speed": 5.2, "range": 2.1, "attack_cd": 1.2, "windup": 0.36, "radius": 0.52, "xp": 56, "stones": 13, "bac": 38},
	"yeu_ho": {"id": "yeu_ho", "name": "Cổ Yêu Cửu Vĩ", "boss_title": "", "element": "loi", "is_boss": false, "hp": 118, "atk": 22, "speed": 4.5, "range": 7.6, "attack_cd": 1.65, "windup": 0.42, "radius": 0.55, "xp": 52, "stones": 12, "bac": 36},
	"doc_thiem": {"id": "doc_thiem", "name": "Yêu Trạch Độc Thiềm", "boss_title": "", "element": "huyet", "is_boss": false, "hp": 158, "atk": 21, "speed": 2.8, "range": 6.4, "attack_cd": 2.0, "windup": 0.55, "radius": 0.68, "xp": 58, "stones": 14, "bac": 40},
	"bang_cu_nhan": {"id": "bang_cu_nhan", "name": "Băng Tinh Cổ Tướng", "boss_title": "", "element": "bang", "is_boss": false, "hp": 215, "atk": 26, "speed": 2.7, "range": 2.3, "attack_cd": 1.9, "windup": 0.65, "radius": 0.78, "xp": 72, "stones": 16, "bac": 48},
	"hu_khong_ky": {"id": "hu_khong_ky", "name": "Tinh Hà Kiếm Sứ", "boss_title": "", "element": "loi", "is_boss": false, "hp": 198, "atk": 30, "speed": 4.7, "range": 2.5, "attack_cd": 1.4, "windup": 0.45, "radius": 0.72, "xp": 82, "stones": 18, "bac": 55},
	"hoa_phuong": {"id": "hoa_phuong", "name": "Thái Cổ Viêm Điểu", "boss_title": "", "element": "hoa", "is_boss": false, "hp": 185, "atk": 32, "speed": 4.5, "range": 8.6, "attack_cd": 1.7, "windup": 0.48, "radius": 0.65, "xp": 88, "stones": 20, "bac": 62},
	"boss_dang_hoa_nguyen": {"id": "boss_dang_hoa_nguyen", "name": "Đằng Hóa Nguyên", "boss_title": "Nguyên Anh Lão Tổ", "element": "huyet", "is_boss": true, "hp": 720, "atk": 24, "speed": 3.9, "range": 3.4, "attack_cd": 1.35, "windup": 0.52, "radius": 1.25, "xp": 240, "stones": 75, "bac": 240},
	"boss_du_hon_thong_linh": {"id": "boss_du_hon_thong_linh", "name": "Vạn Hồn Thống Lĩnh", "boss_title": "Ngoại Vực Ma Tướng", "element": "loi", "is_boss": true, "hp": 960, "atk": 29, "speed": 4.1, "range": 4.2, "attack_cd": 1.4, "windup": 0.52, "radius": 1.35, "xp": 340, "stones": 105, "bac": 320},
	"boss_co_than_ma_tuong": {"id": "boss_co_than_ma_tuong", "name": "Cổ Thần Ma Tượng", "boss_title": "Bát Tinh Cổ Thần Hư Ảnh", "element": "hoa", "is_boss": true, "hp": 1320, "atk": 34, "speed": 3.6, "range": 3.8, "attack_cd": 1.35, "windup": 0.56, "radius": 1.5, "xp": 480, "stones": 145, "bac": 420},
	"boss_hong_diep": {"id": "boss_hong_diep", "name": "Hồng Điệp Tiên Tử", "boss_title": "Hóa Thần Tuyệt Tình Đại Năng", "element": "bang", "is_boss": true, "hp": 1680, "atk": 39, "speed": 4.3, "range": 5.5, "attack_cd": 1.3, "windup": 0.48, "radius": 1.35, "xp": 620, "stones": 185, "bac": 540},
	"boss_chu_tuoc_thanh_ton": {"id": "boss_chu_tuoc_thanh_ton", "name": "Chu Tước Thánh Tôn", "boss_title": "Chu Tước Tinh Chủ Hư Ảnh", "element": "hoa", "is_boss": true, "hp": 2050, "atk": 44, "speed": 4.2, "range": 5.0, "attack_cd": 1.25, "windup": 0.48, "radius": 1.48, "xp": 780, "stones": 230, "bac": 680},
	"boss_loi_tien_dien_chu": {"id": "boss_loi_tien_dien_chu", "name": "Lôi Tiên Điện Chủ", "boss_title": "Anh Biến Lôi Đế", "element": "loi", "is_boss": true, "hp": 2520, "atk": 50, "speed": 4.5, "range": 5.6, "attack_cd": 1.2, "windup": 0.46, "radius": 1.48, "xp": 960, "stones": 285, "bac": 820},
	"boss_co_yeu_hoang": {"id": "boss_co_yeu_hoang", "name": "Cổ Yêu Hoàng", "boss_title": "Vấn Đỉnh Yêu Tôn", "element": "huyet", "is_boss": true, "hp": 3100, "atk": 56, "speed": 4.4, "range": 4.5, "attack_cd": 1.2, "windup": 0.46, "radius": 1.55, "xp": 1180, "stones": 340, "bac": 980},
	"boss_la_thien_loi_ton": {"id": "boss_la_thien_loi_ton", "name": "La Thiên Lôi Tôn", "boss_title": "Vấn Đỉnh Đại Viên Mãn", "element": "loi", "is_boss": true, "hp": 3800, "atk": 64, "speed": 4.7, "range": 6.0, "attack_cd": 1.15, "windup": 0.44, "radius": 1.58, "xp": 1450, "stones": 410, "bac": 1200},
	"boss_thai_co_kiem_de": {"id": "boss_thai_co_kiem_de", "name": "Thái Cổ Kiếm Đế", "boss_title": "Bước 2 · Dương Thực Đại Năng", "element": "hoa", "is_boss": true, "hp": 4700, "atk": 74, "speed": 4.8, "range": 5.2, "attack_cd": 1.12, "windup": 0.42, "radius": 1.6, "xp": 1850, "stones": 520, "bac": 1550},
	"boss_hu_khong_thien_su": {"id": "boss_hu_khong_thien_su", "name": "Hư Không Thiên Đạo Sứ", "boss_title": "Bước 2 · Tịnh Niết Chí Tôn", "element": "bang", "is_boss": true, "hp": 5800, "atk": 86, "speed": 5.0, "range": 6.2, "attack_cd": 1.08, "windup": 0.4, "radius": 1.62, "xp": 2400, "stones": 680, "bac": 1980},
	"boss_thien_dao_y_chi": {"id": "boss_thien_dao_y_chi", "name": "Thiên Đạo Ý Chí", "boss_title": "Đạp Thiên Chi Kiều · Tối Thượng Đại Năng", "element": "loi", "is_boss": true, "hp": 7500, "atk": 102, "speed": 5.2, "range": 6.8, "attack_cd": 1.0, "windup": 0.38, "radius": 1.75, "xp": 3400, "stones": 980, "bac": 2800},
}

const MAIN_QUESTS: Array = [
	{"id": "q1_hang_nhac", "order": 1, "title": "Sơ Nhập Hằng Nhạc · Thức Tỉnh Thiên Nghịch Châu", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Đối thoại với Tư Đồ Nam tại quảng trường Hằng Nhạc Tiên Sơn để nhận chỉ dẫn nghịch thiên tu đạo.", "objective_kind": "talk_npc", "target_key": "npc_master", "target_count": 1, "target_zone_hint": "hang_nhac_son", "reward_xp": 80, "reward_bac": 240, "reward_stones": 80, "reward_souls": 2, "reward_gear_rarity": "linh"},
	{"id": "q2_y_canh", "order": 2, "title": "Khai Mở Ý Cảnh · Ngự Thân Pháp", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Bấm phím [G] kích hoạt Ý Cảnh biến đổi trời đất 1 lần và bấm [U] triệu hồi Tọa Kỵ 3D!", "objective_kind": "use_intent", "target_key": "", "target_count": 1, "target_zone_hint": "hang_nhac_son", "reward_xp": 110, "reward_bac": 280, "reward_stones": 110, "reward_souls": 3, "reward_gear_rarity": "dia"},
	{"id": "q3_dang_gia", "order": 3, "title": "Huyết Tẩy Đằng Gia Thành", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Tiến sang Đằng Gia Thành · Huyết Hải, trảm Đại Năng Đằng Hóa Nguyên đoạt Danh Hiệu Huyết Tẩy Đằng Gia!", "objective_kind": "kill_boss", "target_key": "boss_dang_hoa_nguyen", "target_count": 1, "target_zone_hint": "huyet_hai_dang_gia", "reward_xp": 260, "reward_bac": 550, "reward_stones": 180, "reward_souls": 4, "reward_gear_rarity": "thien"},
	{"id": "q4_ngoai_vuc", "order": 4, "title": "Đoạt Hồn Chiến Trường Ngoại Vực", "giver_npc": "Tôn Hồn Trưởng Lão", "description": "Săn yêu ma & trảm Vạn Hồn Thống Lĩnh tại Chiến Trường Ngoại Vực để luyện Hồn Phách.", "objective_kind": "kill_boss", "target_key": "boss_du_hon_thong_linh", "target_count": 1, "target_zone_hint": "ngoai_vuc_chien_truong", "reward_xp": 360, "reward_bac": 700, "reward_stones": 240, "reward_souls": 5, "reward_gear_rarity": ""},
	{"id": "q5_co_than", "order": 5, "title": "Vượt Giới Diện II · Truyền Thừa Cổ Thần Đồ Ti", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Bước sang Giới Diện II — Cổ Thần Chi Địa, khiêu chiến Cổ Thần Ma Tượng!", "objective_kind": "kill_boss", "target_key": "boss_co_than_ma_tuong", "target_count": 1, "target_zone_hint": "co_than_chi_dia", "reward_xp": 520, "reward_bac": 950, "reward_stones": 320, "reward_souls": 6, "reward_gear_rarity": "thien"},
	{"id": "q6_tuyet_vuc", "order": 6, "title": "Tuyết Vực Ngộ Đạo · Trảm Hồng Điệp", "giver_npc": "Tuyết Vực Sứ Giả", "description": "Tiến vào Tuyết Vực Cổ Quốc giao chiến cùng Hóa Thần Đại Năng Hồng Điệp Tiên Tử!", "objective_kind": "kill_boss", "target_key": "boss_hong_diep", "target_count": 1, "target_zone_hint": "tuyet_vuc_bang_quoc", "reward_xp": 700, "reward_bac": 1200, "reward_stones": 400, "reward_souls": 8, "reward_gear_rarity": "tien"},
	{"id": "q7_chu_tuoc_mo", "order": 7, "title": "Tranh Đoạt Chu Tước Thánh Ấn", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Đánh bại Chu Tước Thánh Tôn tại Chu Tước Cổ Mộ để mở Tinh Môn sang La Thiên Tinh Vực!", "objective_kind": "kill_boss", "target_key": "boss_chu_tuoc_thanh_ton", "target_count": 1, "target_zone_hint": "chu_tuoc_mo", "reward_xp": 900, "reward_bac": 1500, "reward_stones": 520, "reward_souls": 10, "reward_gear_rarity": "tien"},
	{"id": "q8_la_thien", "order": 8, "title": "Vượt Giới Diện III · Vấn Đỉnh La Thiên", "giver_npc": "La Thiên Chiến Sứ", "description": "Chinh phục La Thiên Tinh Hà Đạo Trường và hạ gục Đại Năng Vấn Đỉnh La Thiên Lôi Tôn!", "objective_kind": "kill_boss", "target_key": "boss_la_thien_loi_ton", "target_count": 1, "target_zone_hint": "la_thien_dao_truong", "reward_xp": 1500, "reward_bac": 2400, "reward_stones": 800, "reward_souls": 15, "reward_gear_rarity": "than"},
	{"id": "q9_thai_co", "order": 9, "title": "Bước Vào Tiên Cương · Trảm Thái Cổ Kiếm Đế", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Đặt chân lên Giới Diện IV Thái Cổ Thần Cảnh, chứng kiến uy áp Bước 2 và trảm Thái Cổ Kiếm Đế!", "objective_kind": "kill_boss", "target_key": "boss_thai_co_kiem_de", "target_count": 1, "target_zone_hint": "thai_co_than_canh", "reward_xp": 2100, "reward_bac": 3200, "reward_stones": 1100, "reward_souls": 20, "reward_gear_rarity": "than"},
	{"id": "q10_dap_thien", "order": 10, "title": "Đạp Thiên Chi Kiều · Nghịch Thiên Thành Đạo", "giver_npc": "Tư Đồ Nam (Hồn Ảnh)", "description": "Đứng trên Đạp Thiên Chi Kiều, đánh bại Thiên Đạo Ý Chí và khắc tên Đạp Thiên Chí Tôn vạn cổ!", "objective_kind": "kill_boss", "target_key": "boss_thien_dao_y_chi", "target_count": 1, "target_zone_hint": "dap_thien_chi_kieu", "reward_xp": 3600, "reward_bac": 6000, "reward_stones": 2000, "reward_souls": 35, "reward_gear_rarity": "than"},
]

const DAO_UPGRADES: Array = [
	{"id": "van_kiem_ho_than", "name": "Đạo Khí Hộ Thể Quyết", "subtitle": "+2 Hộ Thể Đạo Khí Theo Môn Phái Tự Truy Sát", "description": "Triệu hồi thêm Đạo Khí chuẩn môn phái xoay quanh tự công kích.", "tag": "HỘ THỂ", "color": "#ffd166", "icon": "✦", "max_stacks": 5},
	{"id": "phan_thien_kiem_y", "name": "Cực Thức Sát Lục Ấn", "subtitle": "+22% Công Kích & +35% Khắc Chế", "description": "Khuếch đại sát khí Cực Thức và tăng mạnh sát thương Ngũ Hành.", "tag": "CỰC THỨC", "color": "#ff3864", "icon": "炎", "max_stacks": 6},
	{"id": "han_bang_linh_giap", "name": "Tuyết Vực Hàn Kính Giáp", "subtitle": "+12 Giáp · Băng Sương Đóng Băng", "description": "Tăng giáp hộ thể và làm kẻ địch đánh trúng bạn bị đóng băng giảm tốc.", "tag": "BĂNG ĐẠO", "color": "#4de8ff", "icon": "❄", "max_stacks": 5},
	{"id": "huyet_ma_tam_phap", "name": "Tôn Hồn Phệ Huyết Kinh", "subtitle": "+7% Hút Máu & +65 Sinh Lực", "description": "Hút tinh huyết & hồn phách từ mỗi đòn đánh, càng đánh càng đầy máu.", "tag": "HỒN ĐẠO", "color": "#c77dff", "icon": "魂", "max_stacks": 5},
	{"id": "loi_linh_the", "name": "Lôi Tiên Cửu Tiêu Thể", "subtitle": "Bạo Kích Giáng Thiên Lôi +10% Crit", "description": "Tăng mạnh tỷ lệ Bạo Kích và cường hóa sức mạnh Lôi Đạo!", "tag": "LÔI ĐẠO", "color": "#d28aff", "icon": "⚡", "max_stacks": 4},
	{"id": "tan_anh_khinh_cong", "name": "Súc Địa Không Gian Quyết", "subtitle": "Thân Pháp Nổ Không Gian & -16% Hồi Chiêu", "description": "Thân pháp [Space] để lại vụ nổ rune không gian và giảm hồi toàn bộ kỹ năng & Ý Cảnh!", "tag": "THÂN PHÁP", "color": "#45f0a2", "icon": "≈", "max_stacks": 4},
	{"id": "cuu_chuyen_kim_than", "name": "Cổ Thần Cửu Tinh Quyết", "subtitle": "+100 Sinh Lực · +12 Giáp · +1 Đan", "description": "Tôi luyện Cổ Thần Nhục Thân, hồi ngay 45% máu và tăng thêm 1 bình Huyết Đan.", "tag": "CỔ THẦN", "color": "#ff9f1c", "icon": "★", "max_stacks": 5},
	{"id": "thai_co_linh_hai", "name": "Thiên Nghịch Linh Hải", "subtitle": "+55 Linh Lực & +25% Uy Lực Tuyệt Kỹ", "description": "Tốc độ hồi Linh Lực tăng vọt, tuyệt kỹ [Q][E][R] & Ý Cảnh [G] tăng mạnh uy lực!", "tag": "TIÊN ĐẠO", "color": "#56b6ff", "icon": "✦", "max_stacks": 4},
]

const RANDOM_XIANXIA_NAMES: Array = [
	"Vương Lâm", "Lý Mộ Uyển", "Tư Đồ Nam", "Hồng Điệp", "Chu Dật", "Thanh Thủy",
	"Mạc Lệ Hải", "Tất Tinh", "Cổ Thần Đồ Ti", "Thập Tam", "Lôi Cát", "Lăng Thiên Hậu",
]

const WORLD_CHAT_BANTER: Array = [
	"Ai vừa bật Cực Thức · Huyết Lôi ở Đằng Gia Thành làm đỏ rực cả bầu trời thế kia?!",
	"Luyện Hồn Tông triệu hồi Kim Sắc Hồn Tướng đi săn Vạn Hồn Thống Lĩnh nhàn thật sự!",
	"Mới bước qua Tinh Môn sang Giới Diện II Cổ Thần Chi Địa, hài cốt Cổ Thần khổng lồ nhìn đã mắt quá!",
	"Đang bật Sát Lục Ý Cảnh [G] + Súc Địa Thành Thốn [Space] cày Tháp Trấn Ma cực phê!",
	"Nhớ tích đủ Ngũ Hành trong Thiên Nghịch Châu [T] để nâng cấp Linh Tuyền x2 tốc độ tu luyện nhé đạo hữu!",
	"Đại Năng La Thiên Lôi Tôn ở Giới Diện III vừa giá lâm, bầu trời tối sầm luôn ai đi Co-op không?!",
]

const PET_ORDER: Array = ["kiem_linh", "hon_anh_pet", "co_tinh_pet", "hoa_phuong_pet", "bang_ho_pet", "loi_long_pet"]

const PETS: Dictionary = {
	"none": {"id": "none", "name": "Chưa Xuất Chiến", "rarity": "pham", "element": "hoa", "color": "#94a3b8", "bonus_text": "Không có", "cost_ha_linh": 0, "cost_trung_linh": 0, "description": "Thu hồi Linh Thú vào Linh Thú Đại."},
	"kiem_linh": {"id": "kiem_linh", "name": "Hứa Lập Quốc (Kiếm Hồn)", "rarity": "linh", "element": "huyet", "color": "#ffd166", "bonus_text": "+12% ATK · Tự Chém Phụ & Hút Đồ Xa", "cost_ha_linh": 120, "cost_trung_linh": 0, "description": "Ma đầu Kiếm Hồn lắm mồm nhưng trung thành, luôn bay theo vai Kiếm Tôn bắn kiếm khí!"},
	"hon_anh_pet": {"id": "hon_anh_pet", "name": "Tôn Hồn Quỷ Anh", "rarity": "linh", "element": "huyet", "color": "#c77dff", "bonus_text": "+14% Hút Hồn · Bắn Oan Hồn Tím", "cost_ha_linh": 120, "cost_trung_linh": 0, "description": "Quỷ Anh luyện hóa từ Thập Ức Tôn Hồn Phiên, lơ lửng tỏa u hỏa cắn xé kẻ địch."},
	"co_tinh_pet": {"id": "co_tinh_pet", "name": "Thái Cổ Tinh Hồn", "rarity": "linh", "element": "hoa", "color": "#ff9f1c", "bonus_text": "+14% ATK & +50 HP · Bắn Tinh Quang", "cost_ha_linh": 120, "cost_trung_linh": 0, "description": "Ngôi sao Cổ Thần Đồ Ti ngưng tụ thành linh thể, quay vòng tỏa kim quang hộ chủ!"},
	"hoa_phuong_pet": {"id": "hoa_phuong_pet", "name": "Chu Tước Linh Điểu", "rarity": "dia", "element": "hoa", "color": "#ff6b35", "bonus_text": "+18% ATK · Bắn Cầu Hỏa Đốt Quái", "cost_ha_linh": 160, "cost_trung_linh": 0, "description": "Ấu điểu Chu Tước rực lửa vỗ cánh bay cạnh chủ nhân, phun hỏa cầu thiêu đốt kẻ địch."},
	"bang_ho_pet": {"id": "bang_ho_pet", "name": "Tuyết Vực Hàn Hồ", "rarity": "thien", "element": "bang", "color": "#4de8ff", "bonus_text": "+28% Hồi Linh Lực · Bắn Băng Tiễn", "cost_ha_linh": 0, "cost_trung_linh": 4, "description": "Linh Hồ Tuyết Vực thanh tao, liên tục bổ sung Linh Lực và đóng băng kẻ địch."},
	"loi_long_pet": {"id": "loi_long_pet", "name": "Thái Cổ Lôi Oa", "rarity": "tien", "element": "loi", "color": "#d28aff", "bonus_text": "+16% Bạo Kích · Giáng Thiên Lôi", "cost_ha_linh": 0, "cost_trung_linh": 9, "description": "Thần thú Lôi Oa trứ danh của Vương Lâm! Nuốt thiên lôi & phun sét tím hủy diệt!"},
}

const HERB_ORDER: Array = ["huyet_lien", "bang_tam", "loi_qua", "tuyet_lien"]

const HERBS: Dictionary = {
	"huyet_lien": {"id": "huyet_lien", "name": "Huyết Liên Hoa", "color": "#ff4d6d", "zones": ["huyet_hai_dang_gia", "chu_tuoc_mo", "yeu_linh_chi_dia"]},
	"bang_tam": {"id": "bang_tam", "name": "Tuyết Vực Băng Tâm Thảo", "color": "#4de8ff", "zones": ["tuyet_vuc_bang_quoc", "ngoai_vuc_chien_truong", "huyen_hai_vo_tan"]},
	"loi_qua": {"id": "loi_qua", "name": "Lôi Tiên Linh Quả", "color": "#d28aff", "zones": ["loi_tien_gioi", "la_thien_dao_truong", "co_than_chi_dia"]},
	"tuyet_lien": {"id": "tuyet_lien", "name": "Thái Cổ Kim Liên", "color": "#ffd166", "zones": ["thai_co_than_canh", "dap_thien_chi_kieu", "tuyet_vuc_bang_quoc"]},
}

const ALCHEMY_RECIPES: Array = [
	{"id": "rec_tay_tuy", "name": "Cổ Thần Tẩy Tủy Đan", "description": "Tẩy luyện kinh mạch bằng nước Thiên Nghịch Châu, tăng VĨNH VIỄN +45 Sinh Lực!", "color": "#45f0a2", "ingredients": {"huyet_lien": 2, "bang_tam": 1}, "cost_bac": 120, "effect_kind": "perm_hp", "effect_value": 45},
	{"id": "rec_luc_dao", "name": "Cực Cảnh Lực Đạo Đan", "description": "Khai phá thần thức, tăng VĨNH VIỄN +12 Công Kích cơ bản!", "color": "#ff6b35", "ingredients": {"huyet_lien": 2, "loi_qua": 1}, "cost_bac": 150, "effect_kind": "perm_atk", "effect_value": 12},
	{"id": "rec_do_kiep", "name": "Nghịch Thiên Độ Kiếp Đan", "description": "Tích trữ 1 viên Độ Kiếp Đan: Giảm 50% sát thương 9 Đạo Thiên Lôi khi Độ Kiếp [F4]!", "color": "#ffd166", "ingredients": {"bang_tam": 2, "tuyet_lien": 1}, "cost_bac": 180, "effect_kind": "trib_pill", "effect_value": 1},
	{"id": "rec_tu_linh", "name": "Thiên Nghịch Ngưng Anh Đan", "description": "Hấp thụ tinh hoa Ngũ Hành, nhận ngay +420 Tu Vi đột phá cảnh giới!", "color": "#56b6ff", "ingredients": {"loi_qua": 2, "tuyet_lien": 1}, "cost_bac": 200, "effect_kind": "xp_burst", "effect_value": 420},
]

func get_element_multiplier(attacker: String, defender: String) -> float:
	if ELEMENTS.has(attacker) and ELEMENTS[attacker]["counters"] == defender:
		return 1.65
	if ELEMENTS.has(defender) and ELEMENTS[defender]["counters"] == attacker:
		return 0.78
	return 1.0

func get_realm_for_level(level: int) -> int:
	var idx := 0
	for i in range(CULTIVATION_REALMS.size()):
		if level >= int(CULTIVATION_REALMS[i]["min_level"]):
			idx = i
	return idx

func get_sect_rank(contrib: int) -> Dictionary:
	var cur: Dictionary = SECT_RANKS[0]
	for r in SECT_RANKS:
		if contrib >= int(r["min_contrib"]):
			cur = r
	return cur

func create_default_appearance(sect_id: String) -> Dictionary:
	var s: Dictionary = SECTS.get(sect_id, SECTS["kiem_ton"])
	return {
		"gender": "female" if sect_id == "tuyet_vuc" else "male",
		"hair_style": "flowing" if sect_id == "tuyet_vuc" else ("wild" if sect_id == "luyen_hon" else "topknot"),
		"hair_color": "#eef4ff" if (sect_id == "tuyet_vuc" or sect_id == "kiem_ton") else "#141722",
		"robe_color": s["default_robe"],
		"trim_color": s["secondary_color"],
		"scarf_color": s["default_scarf"],
		"skin_color": "#d49a6a" if sect_id == "co_than" else "#f4d3b8",
		"aura_color": s["color"],
	}

func format_wallet_compact(w: Dictionary) -> String:
	return "⚪%d Bạc · ◆%d Hạ · 💠%d Trung · 👑%d Thượng" % [
		int(w.get("bac", 0)), int(w.get("ha_linh", 0)),
		int(w.get("trung_linh", 0)), int(w.get("thuong_linh", 0)),
	]
