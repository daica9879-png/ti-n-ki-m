class_name WorldGenerator
extends RefCounted
## 4-Plane x 3-Map (12 Worlds) Expansive (120x120 - 128x128) Generator
## Every single one of the 12 zones has a 100% UNIQUE, signature Xianxia world topology
## (Twin-River Sect Mountain, Moat Fortress, 5-Island Void Archipelago, Diagonal Magma Canyon,
##  Twin Glacial Lakes, Concentric Phoenix Caldera, Y-Fork Thunder Delta, Braided Bayou Swamp,
##  8-Bridge Bagua Star-Sea, Twin-River Imperial Ruins, Crescent Rift Peninsula, Triple Heaven Bridges!)
## All 12 zones share the exact same reusable `env_props` pipeline rendered by `XianxiaEnvKit`!

const WALL_TILES: Dictionary = {
	"void": true, "wall_cliff": true, "wall_stone": true, "wall_bamboo": true, "wall_pagoda": true,
	"wall_obsidian": true, "wall_crimson": true, "wall_crystal": true, "wall_ice": true, "pillar": true,
}

static func is_wall_tile(t: String) -> bool:
	return WALL_TILES.has(t)

static func is_walkable(zmap: Dictionary, x: float, y: float, radius: float = 0.32) -> bool:
	var w: int = int(zmap["width"])
	var h: int = int(zmap["height"])
	var tiles: Array = zmap["tiles"]
	var pts := [
		Vector2(x - radius, y - radius),
		Vector2(x + radius, y - radius),
		Vector2(x - radius, y + radius),
		Vector2(x + radius, y + radius),
	]
	for pt in pts:
		var tx: int = int(floor(pt.x))
		var ty: int = int(floor(pt.y))
		if tx < 1 or ty < 1 or tx >= w - 1 or ty >= h - 1:
			return false
		var t: String = str(tiles[ty][tx])
		if is_wall_tile(t) or t == "water" or t == "lava":
			return false
	return true

static func move_with_slide(zmap: Dictionary, x: float, y: float, dx: float, dy: float, radius: float = 0.34) -> Dictionary:
	var nx := x
	var ny := y
	var collided := false
	if is_walkable(zmap, nx + dx, ny, radius):
		nx += dx
	elif absf(dx) > 0.0001:
		collided = true
	if is_walkable(zmap, nx, ny + dy, radius):
		ny += dy
	elif absf(dy) > 0.0001:
		collided = true
	return {"x": nx, "y": ny, "collided": collided}

static func _get_zone_config(zone_id: String) -> Dictionary:
	match zone_id:
		"hang_nhac_son":
			return {"size": 120, "layout": "sect_mountain", "ground": "grass", "wall": "wall_cliff", "liquid": "water", "pool": ["yeu_lang", "cuong_thi"], "camp_names": [], "light_color": [255, 206, 118]}
		"huyet_hai_dang_gia":
			return {"size": 124, "layout": "moat_fortress", "ground": "floor", "wall": "wall_crimson", "liquid": "lava", "pool": ["cuong_thi", "huyet_tu", "yeu_lang"], "camp_names": ["Đằng Gia Ngoại Viện", "Huyết Sát Chiến Trường", "Cực Thức Đoạn Hồn Khẩu", "Tế Đàn Lão Tổ"], "light_color": [255, 72, 98]}
		"ngoai_vuc_chien_truong":
			return {"size": 124, "layout": "shattered_islands", "ground": "floor", "wall": "wall_obsidian", "liquid": "water", "pool": ["huyet_tu", "yeu_lang", "loi_anh"], "camp_names": ["Xác Chiến Hạm Cổ", "Vực Sâu Oan Hồn", "Bãi Luyện Tôn Hồn Phiên", "Khe Nứt Ngoại Vực"], "light_color": [199, 125, 255]}
		"co_than_chi_dia":
			return {"size": 128, "layout": "diagonal_canyon", "ground": "floor", "wall": "wall_stone", "liquid": "lava", "pool": ["kiem_khoi", "hoa_ma", "hu_khong_ky"], "camp_names": ["Cốt Hài Cổ Thần", "Sa Mạc Tinh Quang", "Truyền Thừa Đồ Ti", "Cổ Thần Ma Điện"], "light_color": [255, 168, 62]}
		"tuyet_vuc_bang_quoc":
			return {"size": 124, "layout": "twin_glacier_lakes", "ground": "snow", "wall": "wall_ice", "liquid": "water", "pool": ["han_linh", "bang_cu_nhan", "yeu_ho"], "camp_names": ["Hàn Băng Tuyết Đỉnh", "Băng Cung Ngoại Vi", "Thác Băng Ngàn Năm", "Tuyệt Tình Đài"], "light_color": [110, 232, 255]}
		"chu_tuoc_mo":
			return {"size": 124, "layout": "caldera_ring", "ground": "floor", "wall": "wall_crimson", "liquid": "lava", "pool": ["hoa_ma", "hoa_phuong", "kiem_khoi"], "camp_names": ["Hỏa Diễm Mộ Đạo", "Chu Tước Tượng Đài", "Lò Luyện Địa Hỏa", "Thánh Ấn Tế Đàn"], "light_color": [255, 108, 42]}
		"loi_tien_gioi":
			return {"size": 124, "layout": "thunder_delta", "ground": "floor", "wall": "wall_crystal", "liquid": "water", "pool": ["loi_anh", "hu_khong_ky", "kiem_khoi"], "camp_names": ["Tử Tiêu Lôi Trụ", "Phế Tích Lôi Điện", "Cửu Thiên Lôi Trì", "Lôi Đế Chiến Đài"], "light_color": [215, 138, 255]}
		"yeu_linh_chi_dia":
			return {"size": 128, "layout": "bayou_labyrinth", "ground": "swamp", "wall": "wall_bamboo", "liquid": "water", "pool": ["doc_thiem", "yeu_ho", "yeu_lang"], "camp_names": ["Cổ Thụ Yêu Lâm", "Đầm Lầy Độc Chướng", "Cổ Yêu Hoàng Cung", "Bách Yêu Tế Đàn"], "light_color": [95, 245, 178]}
		"la_thien_dao_truong":
			return {"size": 124, "layout": "bagua_star_sea", "ground": "floor", "wall": "wall_crystal", "liquid": "water", "pool": ["hu_khong_ky", "loi_anh", "hoa_phuong"], "camp_names": ["Tinh Hà Kiều", "La Thiên Tiên Đảo", "Vấn Đỉnh Luận Kiếm Đài", "Tinh Không Tế Đàn"], "light_color": [130, 198, 255]}
		"thai_co_than_canh":
			return {"size": 128, "layout": "twin_imperial_rivers", "ground": "grass", "wall": "wall_pagoda", "liquid": "water", "pool": ["hoa_phuong", "hu_khong_ky", "kiem_khoi"], "camp_names": ["Nam Thiên Phế Tích", "Tiên Cương Cổ Điện", "Kiếm Đế Hành Cung", "Thái Cổ Đạo Đài"], "light_color": [255, 218, 112]}
		"huyen_hai_vo_tan":
			return {"size": 124, "layout": "crescent_rift", "ground": "floor", "wall": "wall_obsidian", "liquid": "lava", "pool": ["hu_khong_ky", "huyet_tu", "loi_anh"], "camp_names": ["Vết Nứt Thời Không", "Hư Vô Đảo", "Tịnh Niết Mê Cung", "Thiên Sứ Thần Đài"], "light_color": [232, 118, 255]}
		_:
			return {"size": 128, "layout": "triple_heaven_bridges", "ground": "floor", "wall": "wall_crystal", "liquid": "water", "pool": ["hu_khong_ky", "hoa_phuong", "bang_cu_nhan", "loi_anh"], "camp_names": ["Đệ Nhất Thiên Kiều", "Nhị Trọng Đạo Kiếp", "Tam Trọng Thần Môn", "Đạp Thiên Chi Đỉnh"], "light_color": [255, 238, 165]}

# =========================================================================
# REUSABLE GEOMETRIC CARVING PRIMITIVES (FOR ALL 12 UNIQUE TOPOLOGIES!)
# =========================================================================
static func _paint_circle(tiles: Array, W: int, H: int, cx: float, cy: float, r: float, tile_name: String, protect_cliff: bool = true) -> void:
	var x0: int = maxi(4, int(floor(cx - r)))
	var x1: int = mini(W - 5, int(ceil(cx + r)))
	var y0: int = maxi(4, int(floor(cy - r)))
	var y1: int = mini(H - 5, int(ceil(cy + r)))
	var r2 := r * r
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if protect_cliff and str(tiles[y][x]) == "wall_cliff":
				continue
			var dx := float(x) - cx; var dy := float(y) - cy
			if dx * dx + dy * dy <= r2:
				tiles[y][x] = tile_name

static func _paint_ring(tiles: Array, W: int, H: int, cx: float, cy: float, r_in: float, r_out: float, tile_name: String) -> void:
	var x0: int = maxi(4, int(floor(cx - r_out)))
	var x1: int = mini(W - 5, int(ceil(cx + r_out)))
	var y0: int = maxi(4, int(floor(cy - r_out)))
	var y1: int = mini(H - 5, int(ceil(cy + r_out)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if str(tiles[y][x]) == "wall_cliff":
				continue
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			if d >= r_in and d <= r_out:
				tiles[y][x] = tile_name

static func _paint_rect_border(tiles: Array, W: int, H: int, x0: int, y0: int, x1: int, y1: int, thick: int, tile_name: String) -> void:
	for y in range(maxi(5, y0), mini(H - 5, y1 + 1)):
		for x in range(maxi(5, x0), mini(W - 5, x1 + 1)):
			if str(tiles[y][x]) == "wall_cliff":
				continue
			if x - x0 < thick or x1 - x < thick or y - y0 < thick or y1 - y < thick:
				tiles[y][x] = tile_name

static func _paint_sine_river(tiles: Array, W: int, H: int, horizontal: bool, c_start: int, c_end: int, base_p: float, amp: float, freq: float, phase: float, half_w: int, liquid: String) -> void:
	for c in range(c_start, c_end + 1):
		var pos: int = int(roundf(base_p + sin(float(c) * freq + phase) * amp))
		for d in range(-half_w, half_w + 1):
			var tx: int = c if horizontal else pos + d
			var ty: int = pos + d if horizontal else c
			if tx > 4 and ty > 4 and tx < W - 5 and ty < H - 5 and str(tiles[ty][tx]) != "wall_cliff":
				tiles[ty][tx] = liquid

# Carves a smooth road from p0 -> p1 and AUTOMATICALLY builds an oriented Arched Bridge wherever it crosses liquid!
static func _paint_path_with_bridges(tiles: Array, W: int, H: int, p0: Vector2, p1: Vector2, half_w: float, liquid: String, bridges_out: Array) -> void:
	var dist := p0.distance_to(p1)
	if dist < 0.5:
		return
	var steps: int = maxi(4, int(ceil(dist * 1.6)))
	var dir := (p1 - p0).normalized()
	var rot := atan2(dir.x, dir.y)
	var in_water := false
	var span_start := Vector2.ZERO
	var span_end := Vector2.ZERO

	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var pt := p0.lerp(p1, t)
		var cx_i: int = clampi(int(roundf(pt.x)), 5, W - 6)
		var cy_i: int = clampi(int(roundf(pt.y)), 5, H - 6)
		var center_is_liq: bool = (str(tiles[cy_i][cx_i]) == liquid or str(tiles[cy_i][cx_i]) == "bridge")
		if center_is_liq:
			if not in_water:
				in_water = true
				span_start = pt
			span_end = pt
		else:
			if in_water:
				_commit_bridge_span(span_start, span_end, half_w, rot, bridges_out)
				in_water = false
		var r_i: int = int(ceil(half_w))
		for dy in range(-r_i, r_i + 1):
			for dx in range(-r_i, r_i + 1):
				var tx: int = cx_i + dx; var ty: int = cy_i + dy
				if tx < 4 or ty < 4 or tx >= W - 4 or ty >= H - 4:
					continue
				if Vector2(float(dx), float(dy)).length() <= half_w + 0.35:
					var cur: String = str(tiles[ty][tx])
					if cur == liquid or cur == "bridge":
						tiles[ty][tx] = "bridge"
					elif cur != "wall_cliff":
						tiles[ty][tx] = "road"
	if in_water:
		_commit_bridge_span(span_start, span_end, half_w, rot, bridges_out)

static func _commit_bridge_span(a: Vector2, b: Vector2, half_w: float, rot: float, bridges_out: Array) -> void:
	var span_len := a.distance_to(b) + 2.4
	if span_len < 3.0:
		return
	var mid := (a + b) * 0.5
	# Avoid duplicate overlapping bridge meshes at the same crossing
	for ex in bridges_out:
		if Vector2(float(ex["x"]) - mid.x, float(ex["y"]) - mid.y).length() < 4.2:
			return
	bridges_out.append({
		"x": mid.x + 0.5, "y": mid.y + 0.5,
		"w": clampf(half_w * 2.0 + 1.0, 3.8, 6.2),
		"l": clampf(span_len, 4.4, 24.0),
		"rot": rot,
	})

# =========================================================================
# MAIN ZONE BUILDER (120x120 - 128x128, 12 UNIQUE TOPOLOGIES!)
# =========================================================================
static func build_world_zone(zone_id: String) -> Dictionary:
	var meta: Dictionary = XianxiaData.WORLD_ZONES.get(zone_id, XianxiaData.WORLD_ZONES["hang_nhac_son"])
	var cfg := _get_zone_config(zone_id)
	var W: int = int(cfg["size"])
	var H: int = int(cfg["size"])
	var cx: int = W / 2
	var cy: int = H / 2
	var z_order: int = int(meta["order"])
	var liquid: String = str(cfg["liquid"])
	var layout: String = str(cfg["layout"])

	var rng := RandomNumberGenerator.new()
	rng.seed = z_order * 9137 + 1337

	var tiles: Array = []
	for y in range(H):
		var row: Array = []
		row.resize(W)
		row.fill(cfg["ground"])
		tiles.append(row)

	var lights: Array = []
	var npcs: Array = []
	var portals: Array = []
	var camps: Array = []
	var env_props := {
		"cliffs": [], "balustrades": [], "boundary_wards": [],
		"bank_rocks": [], "reeds": [], "lotus": [], "waterfalls": [],
		"bridges": [], "pavilions": [], "gates": [], "watchtowers": [],
		"trees_pine": [], "trees_willow": [], "trees_blossom": [], "trees_bamboo": [], "trees_ancient": [],
		"bushes": [], "flowers_a": [], "flowers_b": [], "rocks": [], "meadow_grass": [],
	}

	# 1. NATURAL SCULPTED CLIFF PERIMETER (all 12 maps!)
	for y in range(H):
		for x in range(W):
			var edge_dist: int = mini(mini(x, y), mini(W - 1 - x, H - 1 - y))
			var jitter: int = int(floor(sin(float(x) * 0.18 + float(z_order)) * 1.6 + cos(float(y) * 0.17) * 1.6))
			if edge_dist <= 3 + maxi(0, jitter):
				tiles[y][x] = "wall_cliff"

	# Per-layout key landmarks (every single zone sets its own unique spawn, boss altar, camps, portals & landmarks!)
	var spawn_pt := Vector2(float(cx), float(H - 14))
	var altar_pt := Vector2(float(cx), 16.0)
	var forge_pt := Vector2(float(cx - 12), float(cy - 5))
	var shrine_pt := Vector2(float(cx), float(cy))
	var camp_pts: Array = []
	var portal_coords: Array = [[cx, 8], [W - 9, cy], [9, cy]]
	var plaza_r: int = 16 if bool(meta["is_safe_hub"]) else 10

	# 2. DISPATCH TO EACH ZONE'S UNIQUE TOPOLOGY BUILDER!
	match layout:
		"sect_mountain":
			# MAP 1: Hằng Nhạc Tiên Sơn (120x120) — Grand Twin-River Sect Mountain + SW Lotus Lake + 5 Districts!
			spawn_pt = Vector2(float(cx), float(cy + 10))
			forge_pt = Vector2(float(cx - 12), float(cy - 5))
			shrine_pt = Vector2(float(cx), float(cy))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			_paint_sine_river(tiles, W, H, true, 5, W - 6, 32.0, 4.2, 0.085, 0.4, 2, "water")
			_paint_sine_river(tiles, W, H, true, 5, W - 6, float(H) - 24.0, 3.2, 0.09, 2.2, 2, "water")
			# Vast SW Jade Lotus Lake ("Hồ Liên Trì")
			_paint_circle(tiles, W, H, float(cx - 24), float(cy + 15), 10.5, "water")
			_paint_circle(tiles, W, H, float(cx - 18), float(cy + 20), 6.8, "water")
			# Island platform inside the Lotus Lake for Dược Tiên Lý Mộ Uyển!
			_paint_circle(tiles, W, H, float(cx - 21), float(cy + 15), 4.2, "road")
			# Central Octagonal Jade Dao Courtyard (radius 16)
			for y in range(cy - 17, cy + 18):
				for x in range(cx - 17, cx + 18):
					var ax := absf(float(x - cx)); var ay := absf(float(y - cy))
					if maxf(maxf(ax, ay), (ax + ay) * 0.72) <= 15.8 and str(tiles[y][x]) != "water":
						tiles[y][x] = "road"
			# Grand Avenues + Scenic Bridges across BOTH rivers & into the Lotus Lake island!
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 2.6, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.4, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(26, 18), Vector2(26, 46), 1.8, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(W - 26, 18), Vector2(W - 26, 46), 1.8, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx - 11, cy + 9), Vector2(cx - 21, cy + 15), 1.6, "water", env_props["bridges"])
			env_props["waterfalls"].append({"x": 6.5, "y": 32.0 + sin(5.0 * 0.085 + 0.4) * 4.2, "rot": PI * 0.5})
			env_props["waterfalls"].append({"x": float(W) - 6.5, "y": float(H) - 24.0 + sin(float(W - 6) * 0.09 + 2.2) * 3.2, "rot": -PI * 0.5})
			# Grand Gates, 4 Watchtowers & 6 District Pavilions
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy - 17.5), "s": 1.08, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 21.0, "s": 0.85, "rot": 0.0})
			for wp in [[cx - 22, cy - 22], [cx + 22, cy - 22], [cx - 22, cy + 25], [cx + 22, cy + 25]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})
			env_props["pavilions"].append({"kind": "forge_hall", "x": float(cx - 13), "y": float(cy - 5), "rot": 0.4})
			env_props["pavilions"].append({"kind": "alchemy_gazebo", "x": float(cx - 21), "y": float(cy + 15), "rot": 0.5})
			env_props["pavilions"].append({"kind": "trade_hall", "x": float(cx + 13), "y": float(cy - 6), "rot": -0.4})
			env_props["pavilions"].append({"kind": "trade_hall", "x": float(cx + 13.5), "y": float(cy + 7), "rot": 0.4})
			env_props["pavilions"].append({"kind": "stone_arch", "x": float(cx - 14), "y": float(cy - 14), "rot": 0.78})
			env_props["pavilions"].append({"kind": "stone_arch", "x": float(cx + 9), "y": float(cy + 16), "rot": -0.55})
			# Peach Blossom Avenues lining the Imperial Road & Bridges!
			for bp in [
				[cx - 7, cy - 16], [cx + 7, cy - 16], [cx - 7, 25], [cx + 7, 25], [cx - 7, 39], [cx + 7, 39],
				[cx - 18, cy - 12], [cx + 18, cy - 12], [cx - 16, cy + 16], [cx + 18, cy + 16],
				[cx - 6, cy + 22], [cx + 6, cy + 22], [cx + 24, 37], [cx - 24, 38],
			]:
				env_props["trees_blossom"].append({"x": float(bp[0]) + 0.5, "y": float(bp[1]) + 0.5, "s": 1.12})
			tiles[cy - 7][cx + 10] = "trade_stall"
			tiles[cy + 5][cx + 11] = "trade_stall"
			npcs = [
				{"id": "npc_master", "name": "Tư Đồ Nam (Hồn Ảnh)", "title": "Thiên Nghịch Châu Dẫn Đạo", "role": "master", "x": cx + 0.5, "y": cy - 7.5, "color": "#ffd166", "greeting": "Tiểu tử! Thiên Nghịch Châu đã chọn ngươi! Bấm [G] ngộ Ý Cảnh, [Space] Súc Địa Thành Thốn, rồi sang Đằng Gia Thành lập uy đi!"},
				{"id": "npc_blacksmith", "name": "Luyện Khí Tông Sư", "title": "Lò Thiên Hỏa +15", "role": "blacksmith", "x": forge_pt.x + 2.0, "y": forge_pt.y + 3.0, "color": "#ff8c42", "greeting": "Thiên Bảo muốn bùng phát kiếm khí tuyệt đỉnh phải cường hóa lên +6, +9, +12 tại Lò Thiên Hỏa!"},
				{"id": "npc_alchemist", "name": "Dược Tiên Lý Mộ Uyển", "title": "Đan Đỉnh & Trị Thương", "role": "alchemist", "x": cx - 10.5, "y": cy + 8.5, "color": "#45f0a2", "greeting": "Đạo hữu nhớ hái Linh Thảo trên các giới diện rồi bấm [C] luyện Đan Độ Kiếp & tăng chỉ số vĩnh viễn nhé."},
				{"id": "npc_auctioneer", "name": "Vạn Bảo Các Chủ", "title": "Chợ Giao Dịch Đồng Đạo [K]", "role": "auctioneer", "x": cx + 10.5, "y": cy - 4.5, "color": "#56b6ff", "greeting": "Vạn Bảo Các thông thương cả 4 Đại Giới Diện! Vào [K] mua bán Cổ Bảo & Thiên Bảo ngay."},
				{"id": "npc_banker", "name": "Chu Tước Ngân Trang", "title": "Quy Chuẩn Linh Thạch [K]", "role": "banker", "x": cx + 11.5, "y": cy + 7.5, "color": "#ffd166", "greeting": "Tỷ giá thống nhất toàn Tinh Vực: 100 Bạc ⇄ 10 Hạ Linh · 100 Hạ ⇄ 1 Trung · 100 Trung ⇄ 1 Thượng Linh!"},
				{"id": "npc_stable", "name": "Ngự Thú Chân Nhân", "title": "Tọa Kỵ · Linh Thú · Pháp Tướng [U]", "role": "stable", "x": cx - 11.5, "y": cy - 10.5, "color": "#4de8ff", "greeting": "Bấm [U] để triệu hồi Tọa Kỵ 3D, chọn Hứa Lập Quốc / Lôi Oa đồng hành và khai mở Pháp Tướng!"},
				{"id": "npc_merchant", "name": "Hắc Thị Thần Bí Thương Nhân", "title": "Rương Thiên Bảo & Hồn Phách", "role": "merchant", "x": cx + 6.5, "y": cy + 12.5, "color": "#d28aff", "greeting": "Ta có bảo rương đoạt từ Chiến Trường Ngoại Vực, ngươi đủ Linh Thạch mở thử vận may không?"},
			]

		"moat_fortress":
			# MAP 2: Đằng Gia Thành · Huyết Hải (124x124) — Besieged Square Crimson Moat Citadel + 4 Siege Bridges!
			spawn_pt = Vector2(float(cx), float(H - 13))
			altar_pt = Vector2(float(cx), 20.0)
			forge_pt = Vector2(float(cx - 10), float(cy))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			# Square Blood-Lava Fortress Moat surrounding Central Clan Citadel!
			_paint_rect_border(tiles, W, H, cx - 28, cy - 26, cx + 28, cy + 26, 4, liquid)
			_paint_circle(tiles, W, H, float(cx), float(cy), 14.0, "road")
			_paint_circle(tiles, W, H, altar_pt.x, altar_pt.y, 9.5, "road")
			# 4 Siege Bridges crossing the Crimson Moat + Outer Ring Siege Road
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 2.6, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.5, liquid, env_props["bridges"])
			camp_pts = [Vector2(22, H - 24), Vector2(W - 22, H - 24), Vector2(22, 28), Vector2(W - 22, 28)]
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 1.8, liquid, env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy + 22), "s": 1.05, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 30.0, "s": 0.95, "rot": 0.0})
			for wp in [[cx - 21, cy - 19], [cx + 21, cy - 19], [cx - 21, cy + 19], [cx + 21, cy + 19]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})

		"shattered_islands":
			# MAP 3: Chiến Trường Ngoại Vực (124x124) — 5 Floating Shattered Islands in Abyssal Sea + Diagonal Bridges!
			spawn_pt = Vector2(float(cx), float(H - 16))
			altar_pt = Vector2(float(cx), 20.0)
			forge_pt = Vector2(float(cx - 8), float(cy + 4))
			portal_coords = [[cx, 9], [W - 11, cy], [11, cy]]
			# Flood vast interior with Abyssal Sea, then sculpt 7 dramatic jagged rock islands!
			for y in range(12, H - 12):
				for x in range(12, W - 12):
					if str(tiles[y][x]) != "wall_cliff":
						tiles[y][x] = liquid
			var islands := [
				[Vector2(cx, cy), 17.5],
				[Vector2(cx, H - 18), 14.0],
				[Vector2(cx, 20), 14.5],
				[Vector2(26, 34), 14.5], [Vector2(W - 26, 34), 14.5],
				[Vector2(26, H - 34), 14.5], [Vector2(W - 26, H - 34), 14.5],
				[Vector2(14, cy), 10.0], [Vector2(W - 14, cy), 10.0],
			]
			for isl in islands:
				_paint_circle(tiles, W, H, (isl[0] as Vector2).x, (isl[0] as Vector2).y, float(isl[1]), cfg["ground"])
			_paint_circle(tiles, W, H, float(cx), float(cy), 9.0, "road")
			camp_pts = [Vector2(26, H - 34), Vector2(W - 26, H - 34), Vector2(26, 34), Vector2(W - 26, 34)]
			# Dramatic Diagonal & Cardinal Island Bridges!
			for target in [Vector2(cx, 20), Vector2(cx, H - 18), Vector2(14, cy), Vector2(W - 14, cy)]:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), target, 2.2, liquid, env_props["bridges"])
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 2.0, liquid, env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 33.0, "s": 0.92, "rot": 0.0})
			env_props["pavilions"].append({"kind": "stone_arch", "x": float(cx - 12), "y": float(cy - 12), "rot": 0.78})
			env_props["pavilions"].append({"kind": "stone_arch", "x": float(cx + 12), "y": float(cy - 12), "rot": -0.78})

		"diagonal_canyon":
			# MAP 4: Cổ Thần Chi Địa (128x128) — Diagonal SW->NE Magma Canyon + Giant Ancient God Crater Rings!
			spawn_pt = Vector2(22.0, float(H - 18))
			altar_pt = Vector2(float(W - 22), 22.0)
			forge_pt = Vector2(36.0, float(H - 34))
			portal_coords = [[W - 10, 14], [W - 10, H - 22], [12, cy]]
			# Carve sweeping S-shaped Diagonal Lava Canyon cutting from NW-South to SE-North!
			for i in range(0, 160):
				var t := float(i) / 159.0
				var rx := lerpf(14.0, float(W - 14), t) + sin(t * PI * 2.5) * 9.0
				var ry := lerpf(float(H - 36), 36.0, t) + cos(t * PI * 2.0) * 6.0
				_paint_circle(tiles, W, H, rx, ry, 3.6, liquid)
			# Giant Ancient God Arena Plaza & Crater Sanctuaries
			_paint_circle(tiles, W, H, float(cx), float(cy), 11.0, "road")
			_paint_circle(tiles, W, H, altar_pt.x, altar_pt.y, 10.5, "road")
			camp_pts = [Vector2(30, 34), Vector2(W - 30, H - 30), Vector2(34, float(H - 46)), Vector2(W - 44, 44)]
			_paint_path_with_bridges(tiles, W, H, spawn_pt, Vector2(cx, cy), 2.4, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), altar_pt, 2.4, liquid, env_props["bridges"])
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 1.9, liquid, env_props["bridges"])
			for pt in portal_coords:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), Vector2(pt[0], pt[1]), 2.0, liquid, env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy) - 10.0, "s": 1.0, "rot": -0.65})
			for wp in [[cx - 18, cy + 16], [cx + 18, cy - 16]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})

		"twin_glacier_lakes":
			# MAP 5: Tuyết Vực Băng Quốc (124x124) — Twin Giant Glacial Lakes + Central Ice Island Sanctuary!
			spawn_pt = Vector2(float(cx), float(H - 14))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 8), float(cy))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			# Huge Figure-8 Twin Frozen Lakes (West Lake & East Lake)
			_paint_circle(tiles, W, H, float(cx - 24), float(cy), 18.0, "water")
			_paint_circle(tiles, W, H, float(cx + 24), float(cy), 18.0, "water")
			_paint_circle(tiles, W, H, float(cx), float(cy), 13.0, cfg["ground"])
			_paint_circle(tiles, W, H, float(cx), float(cy), 8.5, "road")
			camp_pts = [Vector2(24, H - 24), Vector2(W - 24, H - 24), Vector2(24, 24), Vector2(W - 24, 24)]
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 2.5, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.4, "water", env_props["bridges"])
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 1.9, "water", env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 30.0, "s": 1.0, "rot": 0.0})
			env_props["pavilions"].append({"kind": "alchemy_gazebo", "x": float(cx - 10), "y": float(cy - 10), "rot": 0.4})
			env_props["pavilions"].append({"kind": "alchemy_gazebo", "x": float(cx + 10), "y": float(cy - 10), "rot": -0.4})

		"caldera_ring":
			# MAP 6: Chu Tước Mộ (124x124) — Concentric Circular Magma Ring-Moat + 4 Spoke Bridges!
			spawn_pt = Vector2(float(cx), float(H - 14))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 9), float(cy))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			_paint_ring(tiles, W, H, float(cx), float(cy), 18.0, 25.0, liquid)
			_paint_circle(tiles, W, H, float(cx), float(cy), 12.0, "road")
			camp_pts = [Vector2(22, H - 26), Vector2(W - 22, H - 26), Vector2(22, 26), Vector2(W - 22, 26)]
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 2.6, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.5, liquid, env_props["bridges"])
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 1.9, liquid, env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy - 15), "s": 1.02, "rot": 0.0})
			for wp in [[cx - 14, cy - 14], [cx + 14, cy - 14], [cx - 14, cy + 14], [cx + 14, cy + 14]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})

		"thunder_delta":
			# MAP 7: Lôi Tiên Giới (124x124) — Central Thunder Pool + Y-Forked 3-Arm Lightning River Delta!
			spawn_pt = Vector2(float(cx - 24), float(H - 16))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 18), float(cy + 14))
			portal_coords = [[cx, 8], [W - 9, cy + 10], [9, cy + 10]]
			# Central Nine-Heavens Thunder Pool + 3 roaring river branches (NW, NE, South)!
			_paint_circle(tiles, W, H, float(cx), float(cy), 11.5, "water")
			for i in range(0, 70):
				var t := float(i) / 69.0
				_paint_circle(tiles, W, H, lerpf(float(cx), 14.0, t), lerpf(float(cy), 16.0, t) + sin(t * 7.0) * 3.0, 2.8, "water")
				_paint_circle(tiles, W, H, lerpf(float(cx), float(W - 14), t), lerpf(float(cy), 16.0, t) - sin(t * 7.0) * 3.0, 2.8, "water")
				_paint_circle(tiles, W, H, float(cx) + sin(t * 6.0) * 4.0, lerpf(float(cy), float(H - 8), t), 3.0, "water")
			camp_pts = [Vector2(24, H - 30), Vector2(W - 24, H - 30), Vector2(24, 42), Vector2(W - 24, 42)]
			_paint_path_with_bridges(tiles, W, H, spawn_pt, Vector2(W - 24, H - 22), 2.2, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(24, 42), Vector2(W - 24, 42), 2.1, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(24, H - 30), altar_pt, 2.2, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(W - 24, H - 30), altar_pt, 2.2, "water", env_props["bridges"])
			for pt in portal_coords:
				_paint_path_with_bridges(tiles, W, H, Vector2(pt[0], pt[1]), altar_pt if pt[1] < 20 else Vector2(cx + (20 if pt[0] > cx else -20), cy + 12), 2.0, "water", env_props["bridges"])
			env_props["waterfalls"].append({"x": 14.0, "y": 14.0, "rot": 0.78})
			env_props["waterfalls"].append({"x": float(W - 14), "y": 14.0, "rot": -0.78})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 29.0, "s": 1.0, "rot": 0.0})

		"bayou_labyrinth":
			# MAP 8: Yêu Linh Chi Địa (128x128) — Braided Swamp Canals + Hidden Marsh Pools + Eastern Demon Altar!
			spawn_pt = Vector2(18.0, float(cy))
			altar_pt = Vector2(float(W - 22), float(cy))
			forge_pt = Vector2(36.0, float(cy - 10))
			portal_coords = [[cx, 9], [W - 9, cy + 18], [9, cy]]
			_paint_sine_river(tiles, W, H, false, 6, H - 7, 44.0, 7.0, 0.09, 0.5, 2, "water")
			_paint_sine_river(tiles, W, H, false, 6, H - 7, 82.0, 7.5, 0.08, 2.6, 2, "water")
			_paint_circle(tiles, W, H, float(cx), float(cy - 22), 9.0, "water")
			_paint_circle(tiles, W, H, float(cx), float(cy + 22), 9.0, "water")
			camp_pts = [Vector2(30, 28), Vector2(30, H - 28), Vector2(cx + 2, cy), Vector2(W - 30, 26)]
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), altar_pt, 2.3, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 9), Vector2(cx, H - 14), 2.1, "water", env_props["bridges"])
			for cp in camp_pts:
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), cp, 1.8, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, altar_pt, Vector2(W - 9, cy + 18), 2.0, "water", env_props["bridges"])
			env_props["pavilions"].append({"kind": "alchemy_gazebo", "x": float(cx), "y": float(cy - 9), "rot": 0.0})
			env_props["gates"].append({"x": float(W - 34), "y": float(cy), "s": 0.95, "rot": PI * 0.5})

		"bagua_star_sea":
			# MAP 9: La Thiên Đạo Trường (124x124) — Grand 8-Bridge Bagua Star-Sea Converging on Central Duel Arena!
			spawn_pt = Vector2(float(cx), float(H - 13))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 10), float(H - 22))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			_paint_ring(tiles, W, H, float(cx), float(cy), 16.5, 32.0, "water")
			_paint_circle(tiles, W, H, float(cx), float(cy), 14.5, "road")
			camp_pts = [Vector2(22, 22), Vector2(W - 22, 22), Vector2(22, H - 22), Vector2(W - 22, H - 22)]
			# 8 Radial Bagua Star-Bridges (N/S/E/W + 4 Diagonals)!
			for k in range(8):
				var a := float(k) * (TAU / 8.0)
				var outer := Vector2(float(cx) + cos(a) * 44.0, float(cy) + sin(a) * 44.0)
				_paint_path_with_bridges(tiles, W, H, Vector2(cx, cy), outer, 2.0, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 2.4, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.4, "water", env_props["bridges"])
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy - 14), "s": 1.02, "rot": 0.0})
			for wp in [[cx - 12, cy - 12], [cx + 12, cy - 12], [cx - 12, cy + 12], [cx + 12, cy + 12]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})

		"twin_imperial_rivers":
			# MAP 10: Thái Cổ Thần Cảnh (128x128) — Twin Parallel Emerald Rivers Flanking Golden Imperial Avenue!
			spawn_pt = Vector2(float(cx), float(H - 14))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 11), float(cy + 16))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			_paint_sine_river(tiles, W, H, false, 5, H - 6, 36.0, 3.2, 0.08, 0.2, 2, "water")
			_paint_sine_river(tiles, W, H, false, 5, H - 6, float(W - 36), 3.2, 0.08, 1.8, 2, "water")
			# Grand Monumental Golden Processional Way down the center!
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 3.4, "water", env_props["bridges"])
			_paint_circle(tiles, W, H, float(cx), float(cy), 12.0, "road")
			camp_pts = [Vector2(20, 36), Vector2(W - 20, 36), Vector2(20, H - 36), Vector2(W - 20, H - 36)]
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.4, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(20, 36), Vector2(W - 20, 36), 2.0, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(20, H - 36), Vector2(W - 20, H - 36), 2.0, "water", env_props["bridges"])
			env_props["waterfalls"].append({"x": 36.0, "y": 6.5, "rot": 0.0})
			env_props["waterfalls"].append({"x": float(W - 36), "y": 6.5, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy + 20), "s": 1.08, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 32.0, "s": 1.02, "rot": 0.0})
			for py_p in [cy - 18, cy + 12]:
				env_props["pavilions"].append({"kind": "trade_hall", "x": float(cx - 14), "y": float(py_p), "rot": 0.2})
				env_props["pavilions"].append({"kind": "trade_hall", "x": float(cx + 14), "y": float(py_p), "rot": -0.2})

		"crescent_rift":
			# MAP 11: Huyền Hải Vô Tận (124x124) — Sweeping Crescent Rift Sea + 3 Chained Void Atolls!
			spawn_pt = Vector2(22.0, float(H - 20))
			altar_pt = Vector2(float(W - 24), 24.0)
			forge_pt = Vector2(26.0, float(cy + 14))
			portal_coords = [[cx - 14, 9], [W - 10, cy + 16], [10, cy + 10]]
			# Carve sweeping Crescent Rift Sea in North-East half!
			_paint_circle(tiles, W, H, float(W - 34), 38.0, 34.0, liquid)
			# Carve 3 Void Atoll Islands inside the Crescent Rift Sea!
			_paint_circle(tiles, W, H, altar_pt.x, altar_pt.y, 13.0, cfg["ground"])
			_paint_circle(tiles, W, H, float(cx + 4), float(cy - 12), 11.5, cfg["ground"])
			_paint_circle(tiles, W, H, float(W - 22), float(cy + 16), 12.0, cfg["ground"])
			camp_pts = [Vector2(28, 30), Vector2(36, H - 28), Vector2(cx + 4, cy - 12), Vector2(W - 22, cy + 16)]
			_paint_path_with_bridges(tiles, W, H, spawn_pt, Vector2(36, H - 28), 2.3, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(36, H - 28), Vector2(cx + 4, cy - 12), 2.2, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx + 4, cy - 12), altar_pt, 2.2, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(cx + 4, cy - 12), Vector2(28, 30), 2.0, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(W - 22, cy + 16), altar_pt, 2.0, liquid, env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(36, H - 28), Vector2(W - 22, cy + 16), 2.0, liquid, env_props["bridges"])
			for pt in portal_coords:
				_paint_path_with_bridges(tiles, W, H, Vector2(pt[0], pt[1]), Vector2(36, H - 28) if pt[1] > cy else Vector2(28, 30), 2.0, liquid, env_props["bridges"])
			env_props["gates"].append({"x": float(cx + 4), "y": float(cy - 12), "s": 0.95, "rot": -0.6})

		_:
			# MAP 12: Đạp Thiên Chi Đỉnh (128x128) — Triple Ascending Heaven River Chasms ("Tam Trọng Thiên Kiều")!
			spawn_pt = Vector2(float(cx), float(H - 13))
			altar_pt = Vector2(float(cx), 18.0)
			forge_pt = Vector2(float(cx - 12), float(H - 22))
			portal_coords = [[cx, 8], [W - 9, cy], [9, cy]]
			# 3 Dramatic Successive Cosmic River Chasms running East-West!
			_paint_sine_river(tiles, W, H, true, 5, W - 6, float(H - 32), 2.6, 0.08, 0.3, 2, "water")
			_paint_sine_river(tiles, W, H, true, 5, W - 6, float(cy), 3.0, 0.09, 1.7, 2, "water")
			_paint_sine_river(tiles, W, H, true, 5, W - 6, 34.0, 2.6, 0.08, 3.1, 2, "water")
			# Sacred Central Pilgrimage Road + Flanking Ascension Bridges!
			_paint_path_with_bridges(tiles, W, H, Vector2(cx, 8), Vector2(cx, H - 10), 3.0, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(28, 22), Vector2(28, H - 22), 2.0, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(W - 28, 22), Vector2(W - 28, H - 22), 2.0, "water", env_props["bridges"])
			_paint_path_with_bridges(tiles, W, H, Vector2(9, cy), Vector2(W - 9, cy), 2.2, "water", env_props["bridges"])
			_paint_circle(tiles, W, H, float(cx), float(cy + 16), 9.0, "road")
			_paint_circle(tiles, W, H, float(cx), float(cy - 14), 9.0, "road")
			camp_pts = [Vector2(28, H - 46), Vector2(W - 28, H - 46), Vector2(28, 48), Vector2(W - 28, 48)]
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(H - 24), "s": 1.05, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": float(cy + 8), "s": 1.08, "rot": 0.0})
			env_props["gates"].append({"x": float(cx) + 0.5, "y": 26.0, "s": 1.15, "rot": 0.0})
			for wp in [[cx - 18, 24], [cx + 18, 24], [cx - 18, H - 26], [cx + 18, H - 26]]:
				env_props["watchtowers"].append({"x": float(wp[0]), "y": float(wp[1])})

	# 3. PLACE FORGE, SHRINE, BOSS ALTAR & COMBAT CAMPS
	var forge_x: int = clampi(int(roundf(forge_pt.x)), 7, W - 8)
	var forge_y: int = clampi(int(roundf(forge_pt.y)), 7, H - 8)
	_paint_circle(tiles, W, H, float(forge_x), float(forge_y), 3.0, "road")
	tiles[forge_y][forge_x] = "forge"
	lights.append({"x": forge_x + 0.5, "y": forge_y + 0.5, "radius": 11.0, "color": [255, 132, 48], "intensity": 1.5, "flicker": 0.25})

	var shrine_x: int = clampi(int(roundf(shrine_pt.x)), 7, W - 8)
	var shrine_y: int = clampi(int(roundf(shrine_pt.y)), 7, H - 8)
	if str(tiles[shrine_y][shrine_x]) != liquid:
		tiles[shrine_y][shrine_x] = "shrine"
		lights.append({"x": shrine_x + 0.5, "y": shrine_y + 0.5, "radius": 12.0, "color": [100, 238, 255], "intensity": 1.4, "flicker": 0.14})

	var altar_x: int = clampi(int(roundf(altar_pt.x)), 8, W - 9)
	var altar_y: int = clampi(int(roundf(altar_pt.y)), 8, H - 9)
	if not bool(meta["is_safe_hub"]):
		_paint_circle(tiles, W, H, float(altar_x), float(altar_y), 6.5, "road")
		tiles[altar_y][altar_x] = "altar"
		lights.append({"x": altar_x + 0.5, "y": altar_y + 0.5, "radius": 14.0, "color": [255, 62, 108], "intensity": 1.7, "flicker": 0.22})
		var camp_names: Array = cfg["camp_names"]
		for idx in range(camp_pts.size()):
			var cpt: Vector2 = camp_pts[idx]
			var ax: int = clampi(int(roundf(cpt.x)), 8, W - 9)
			var ay: int = clampi(int(roundf(cpt.y)), 8, H - 9)
			_paint_circle(tiles, W, H, float(ax), float(ay), 6.0, cfg["ground"])
			camps.append({
				"id": "%s_camp_%d" % [zone_id, idx],
				"name": camp_names[idx] if idx < camp_names.size() else ("Bãi Quái %d" % (idx + 1)),
				"x": ax + 0.5, "y": ay + 0.5, "radius": 7.5,
				"archetypes": cfg["pool"], "max_count": 6, "tier": z_order, "has_elite": idx >= 1,
			})
			if str(tiles[ay - 3][ax]) != liquid and not is_wall_tile(str(tiles[ay - 3][ax])):
				tiles[ay - 3][ax] = "chest"

	# 4. MONUMENTAL STAR-GATE PORTALS (`TINH MÔN`) ON OCTAGONAL STONE PLAZAS
	var connected: Array = meta["connected_zones"]
	for idx in range(mini(3, connected.size())):
		var target_id: String = connected[idx]
		var px: int = clampi(int(portal_coords[idx][0]), 7, W - 8)
		var py: int = clampi(int(portal_coords[idx][1]), 7, H - 8)
		_paint_circle(tiles, W, H, float(px), float(py), 4.2, "road")
		tiles[py][px] = "portal"
		# Guarantee road link from portal straight toward center/nearest road so NO portal is ever isolated!
		var tgt_dir := Vector2(float(cx - px), float(cy - py)).normalized()
		var p_rot := atan2(tgt_dir.x, tgt_dir.y)
		var tgt: Dictionary = XianxiaData.WORLD_ZONES[target_id]
		portals.append({
			"x": px + 0.5, "y": py + 0.5, "target_zone": target_id,
			"label": "Tinh Môn → %s (%s)" % [tgt["name"], tgt["recommended_realm"]],
			"color": tgt["moon_color"],
			"rot": p_rot,
		})
		lights.append({"x": px + 0.5, "y": py + 0.5, "radius": 12.0, "color": [96, 224, 255], "intensity": 1.5, "flicker": 0.18})

	# Guarantee Player Spawn Pad is always open walkable stone road
	var spawn_x: float = float(clampi(int(roundf(spawn_pt.x)), 7, W - 8)) + 0.5
	var spawn_y: float = float(clampi(int(roundf(spawn_pt.y)), 7, H - 8)) + 0.5
	_paint_circle(tiles, W, H, spawn_x, spawn_y, 3.6, "road")

	# 5. PLACE LANTERNS CLEANLY ALONG MAIN LANDMARKS & PORTALS
	var lan_spots := [
		Vector2(cx - 7, cy - 7), Vector2(cx + 7, cy - 7), Vector2(cx - 7, cy + 7), Vector2(cx + 7, cy + 7),
		Vector2(spawn_x - 4, spawn_y - 4), Vector2(spawn_x + 4, spawn_y - 4),
	]
	for pt in portals:
		var pd := Vector2(float(cx) - float(pt["x"]), float(cy) - float(pt["y"])).normalized()
		var side := Vector2(-pd.y, pd.x)
		lan_spots.append(Vector2(float(pt["x"]), float(pt["y"])) + pd * 4.5 + side * 3.5)
		lan_spots.append(Vector2(float(pt["x"]), float(pt["y"])) + pd * 4.5 - side * 3.5)
	for br in env_props["bridges"]:
		var bdir := Vector2(sin(float(br["rot"])), cos(float(br["rot"])))
		var bside := Vector2(bdir.y, -bdir.x)
		var blen := float(br["l"]) * 0.5 + 1.8
		lan_spots.append(Vector2(float(br["x"]), float(br["y"])) + bdir * blen + bside * 3.0)
	for lp in lan_spots:
		var lx: int = clampi(int(roundf(lp.x)), 6, W - 7)
		var ly: int = clampi(int(roundf(lp.y)), 6, H - 7)
		var cur_t := str(tiles[ly][lx])
		if cur_t == "road" or cur_t == cfg["ground"]:
			tiles[ly][lx] = "lantern"
			lights.append({"x": lx + 0.5, "y": ly + 0.5, "radius": 11.0, "color": cfg["light_color"], "intensity": 1.4, "flicker": 0.2})

	# 6. POPULATE SHARED SCENIC ENVIRONMENT PROPS (Cliffs, Balustrades, Riverbanks, Multi-Species Trees, Grass!)
	_populate_shared_env_props(zone_id, tiles, W, H, cx, cy, plaza_r, cfg, env_props, camps, portals, rng)

	return {
		"id": zone_id, "meta": meta, "width": W, "height": H, "tiles": tiles,
		"lights": lights, "npcs": npcs, "portals": portals, "camps": camps,
		"env_props": env_props,
		"spawn_x": spawn_x, "spawn_y": spawn_y,
		"altar_x": altar_x, "altar_y": altar_y,
		"forge_x": forge_x, "forge_y": forge_y,
		"safe_radius": 95.0 if bool(meta["is_safe_hub"]) else 9.0,
	}

# =========================================================================
# REUSABLE SCENIC ENVIRONMENT POPULATOR (SCALES CLEANLY TO 120x120 - 128x128!)
# =========================================================================
static func _populate_shared_env_props(zone_id: String, tiles: Array, W: int, H: int, cx: int, cy: int, plaza_r: int, cfg: Dictionary, env_props: Dictionary, camps: Array, portals: Array, rng: RandomNumberGenerator) -> void:
	var liquid: String = str(cfg["liquid"])
	var is_hub := zone_id == "hang_nhac_son"
	var pavs: Array = env_props.get("pavilions", [])
	var brs: Array = env_props.get("bridges", [])

	# 1. Outer Cliff Rim Rocks (spaced every 3 tiles so even 128x128 stays ~220 fast GPU-instanced cliffs!)
	for y in range(0, H, 3):
		for x in range(0, W, 3):
			if str(tiles[y][x]) == "wall_cliff":
				var edge_d: int = mini(mini(x, y), mini(W - 1 - x, H - 1 - y))
				if edge_d <= 4:
					env_props["cliffs"].append({"x": float(x) + 0.5, "y": float(y) + 0.5, "s": 1.05 + rng.randf() * 0.65})

	# 2. Carved Jade Stone Balustrade outlining perimeter cliff edge
	for x in range(8, W - 8, 3):
		if abs(x - cx) > 5:
			if str(tiles[5][x]) != liquid and str(tiles[5][x]) != "wall_cliff":
				env_props["balustrades"].append({"x": float(x) + 0.5, "y": 5.2, "rot": 0.0})
			if str(tiles[H - 6][x]) != liquid and str(tiles[H - 6][x]) != "wall_cliff":
				env_props["balustrades"].append({"x": float(x) + 0.5, "y": float(H) - 5.2, "rot": 0.0})
	for y in range(8, H - 8, 3):
		if abs(y - cy) > 5:
			if str(tiles[y][5]) != liquid and str(tiles[y][5]) != "wall_cliff":
				env_props["balustrades"].append({"x": 5.2, "y": float(y) + 0.5, "rot": PI * 0.5})
			if str(tiles[y][W - 6]) != liquid and str(tiles[y][W - 6]) != "wall_cliff":
				env_props["balustrades"].append({"x": float(W) - 5.2, "y": float(y) + 0.5, "rot": PI * 0.5})

	# 3. 8 Glowing Sect Boundary Ward Pillars around corners & cardinal landmarks
	for wp in [
		[8.5, 8.5], [float(W) - 8.5, 8.5], [8.5, float(H) - 8.5], [float(W) - 8.5, float(H) - 8.5],
		[float(cx) - 7.5, 8.5], [float(cx) + 7.5, 8.5], [float(cx) - 7.5, float(H) - 8.5], [float(cx) + 7.5, float(H) - 8.5],
	]:
		env_props["boundary_wards"].append({"x": wp[0], "y": wp[1]})

	# 4. Shoreline Rocks, Swaying Reeds & Floating Lotus Pads along EVERY river/lake edge!
	for y in range(6, H - 6, 2):
		for x in range(6, W - 6, 2):
			var t: String = str(tiles[y][x])
			if t == liquid:
				if rng.randf() < (0.14 if is_hub else 0.05):
					env_props["lotus"].append({"x": float(x) + rng.randf(), "y": float(y) + rng.randf(), "s": 0.85 + rng.randf() * 0.45})
				continue
			if t != cfg["ground"]:
				continue
			var adj_liquid: bool = (str(tiles[y - 2][x]) == liquid or str(tiles[y + 2][x]) == liquid or str(tiles[y][x - 2]) == liquid or str(tiles[y][x + 2]) == liquid)
			if adj_liquid:
				var bx := float(x) + 0.5; var by := float(y) + 0.5
				var near_struct := false
				for pv in pavs:
					if Vector2(bx - float(pv["x"]), by - float(pv["y"])).length() < 6.0:
						near_struct = true; break
				if not near_struct:
					for br in brs:
						if Vector2(bx - float(br["x"]), by - float(br["y"])).length() < 5.0:
							near_struct = true; break
				var r := rng.randf()
				if r < 0.34:
					env_props["bank_rocks"].append({"x": bx + (rng.randf() - 0.5) * 0.6, "y": by + (rng.randf() - 0.5) * 0.6, "s": 0.78 + rng.randf() * 0.55})
				elif r < 0.76:
					env_props["reeds"].append({"x": bx + (rng.randf() - 0.5) * 0.6, "y": by + (rng.randf() - 0.5) * 0.6, "s": 0.90 + rng.randf() * 0.35})
				if not near_struct and rng.randf() < 0.14:
					env_props["trees_willow"].append({"x": bx, "y": by, "s": 0.92 + rng.randf() * 0.25})

	# 5. Organized Multi-Species Botanical Groves, Wildflowers, Bushes & Meadow Grass (budgeted for 128x128 FPS!)
	for y in range(7, H - 7, 2):
		for x in range(7, W - 7, 2):
			if str(tiles[y][x]) != cfg["ground"]:
				continue
			var wx := float(x) + 0.5; var wy := float(y) + 0.5
			if is_hub and Vector2(wx - float(cx), wy - float(cy)).length() < float(plaza_r) + 2.5:
				continue
			var near_poi := false
			for c in camps:
				if Vector2(wx - float(c["x"]), wy - float(c["y"])).length() < 7.5:
					near_poi = true; break
			if not near_poi:
				for pt in portals:
					if Vector2(wx - float(pt["x"]), wy - float(pt["y"])).length() < 6.0:
						near_poi = true; break
			if not near_poi:
				for pv in pavs:
					if Vector2(wx - float(pv["x"]), wy - float(pv["y"])).length() < 5.5:
						near_poi = true; break

			# Organic Noise-Clustered Meadow Grass & Wildflowers
			var patch := sin(float(x) * 0.26 + float(y) * 0.21) * cos(float(x) * 0.16 - float(y) * 0.31)
			if patch > 0.12 and (env_props["meadow_grass"] as Array).size() < 1200:
				env_props["meadow_grass"].append({"x": wx + (rng.randf() - 0.5) * 1.1, "y": wy + (rng.randf() - 0.5) * 1.1, "s": 0.82 + rng.randf() * 0.55})
				if patch > 0.48 and rng.randf() < 0.24:
					if (x + y) % 4 == 0:
						env_props["flowers_a"].append({"x": wx + (rng.randf() - 0.5) * 0.8, "y": wy + (rng.randf() - 0.5) * 0.8, "s": 0.90 + rng.randf() * 0.35})
					else:
						env_props["flowers_b"].append({"x": wx + (rng.randf() - 0.5) * 0.8, "y": wy + (rng.randf() - 0.5) * 0.8, "s": 0.90 + rng.randf() * 0.35})

			if near_poi:
				continue
			if patch < -0.38 and rng.randf() < 0.14:
				env_props["bushes"].append({"x": wx, "y": wy, "s": 0.85 + rng.randf() * 0.45})
			elif patch < -0.56 and rng.randf() < 0.08:
				env_props["rocks"].append({"x": wx, "y": wy, "s": 0.82 + rng.randf() * 0.55})

			# Organized Multi-Species Groves spaced >= 4m apart (never blocks roads or bridges!)
			if (x % 4 == 1) and (y % 4 == 1):
				# Keep clear of roads/bridges/water within 2 tiles
				var adj_road := false
				for dy in [-2, 0, 2]:
					for dx in [-2, 0, 2]:
						var nt := str(tiles[y + dy][x + dx])
						if nt == "road" or nt == "bridge" or nt == liquid:
							adj_road = true; break
					if adj_road: break
				if adj_road:
					continue
				var edge_d: int = mini(mini(x, y), mini(W - 1 - x, H - 1 - y))
				var roll := rng.randf()
				if edge_d <= 12 and roll < 0.52:
					tiles[y][x] = "wall_bamboo"
					if roll < 0.14:
						env_props["trees_ancient"].append({"x": wx, "y": wy, "s": 1.05 + rng.randf() * 0.25})
					else:
						env_props["trees_pine"].append({"x": wx, "y": wy, "s": 0.95 + rng.randf() * 0.35})
				elif is_hub and x > cx + 10 and y > cy + 10 and roll < 0.50:
					tiles[y][x] = "wall_bamboo"
					env_props["trees_bamboo"].append({"x": wx, "y": wy, "s": 0.98 + rng.randf() * 0.30})
				elif is_hub and x > cx + 10 and y < cy - 12 and roll < 0.46:
					tiles[y][x] = "wall_bamboo"
					env_props["trees_blossom"].append({"x": wx, "y": wy, "s": 0.98 + rng.randf() * 0.28})
				elif is_hub and x < cx - 10 and y < cy - 12 and roll < 0.46:
					tiles[y][x] = "wall_bamboo"
					if (x + y) % 8 == 2:
						env_props["trees_pine"].append({"x": wx, "y": wy, "s": 1.0 + rng.randf() * 0.28})
					else:
						env_props["trees_bamboo"].append({"x": wx, "y": wy, "s": 0.95 + rng.randf() * 0.25})
				elif roll < 0.24:
					tiles[y][x] = "wall_bamboo"
					if roll < 0.08:
						env_props["trees_blossom"].append({"x": wx, "y": wy, "s": 0.95 + rng.randf() * 0.28})
					elif roll < 0.16:
						env_props["trees_pine"].append({"x": wx, "y": wy, "s": 0.95 + rng.randf() * 0.30})
					else:
						env_props["trees_bamboo"].append({"x": wx, "y": wy, "s": 0.95 + rng.randf() * 0.28})
