class_name WorldSpec
extends Resource
## Expanded 3x–6x Multi-Biome 3D World Height & Layout Spec for Cửu Uyên Tinh Hải Đồ.
## Supports:
##   - bamboo_courtyard   (128x128m Tiểu Sơn Cốc: Courtyard + Waterfall Lake + Cliff Hermitage!)
##   - bamboo_town        (320x320m Thung Lũng Cổ: 14-House Lantern Street + Jade River + 650 Bamboo Sea!)
##   - cloud_peaks        (512x512m Quần Đảo Bồng Lai: Connected Sky Peaks over Sea of Clouds!)
##   - sword_graveyard    (280x280m Thái Cổ Kiếm Mộ: Undulating Battle Valleys + Central Arena!)
##   - cosmic_battlefield (640x640m Tinh Vực Vũ Trụ: 16 Shattered Continents + Starlight Bridges!)
##   - celestial_realm / demon_realm (1320x1320m Thiên Giới & Ma Giới, delegated to RealmLayout)

@export var seed_value: int = 8888
@export var zone_id: String = "van_tieu_tien_canh"
@export var biome: String = "cloud_peaks"
@export var half_extent: float = 160.0
@export var chunk_size_m: float = 64.0
@export var chunk_subdivisions: int = 36
@export_range(0, 3) var chunk_radius: int = 1 # 3x3 expanded streaming default for Cloud Peaks!
@export var unload_radius: int = 3
@export var water_level: float = -4.2

## Cosmic asteroid islands: Array of {pos: Vector3, radius: float, scale: float, tag: String}
var cosmic_islands: Array[Dictionary] = []
## Starlight bridges connecting cosmic islands: Array of {a: Vector3, b: Vector3, half_w: float}
var starlight_bridges: Array[Dictionary] = []

var frontier := preload("res://world/frontier/atlas.gd").new()
## Floating-continent layout while in Thiên Giới / Ma Giới (see world/continents).
var expedition: ExpeditionLayout
var realm: RealmLayout = null
var _noise: FastNoiseLite

# Shared by the terrain, visible timber, collision and navigation height.
const RIVER_BANK := 7.8
const LAKE_RADIUS := 13.5
const LAKE_CENTER := Vector2(24,-12)
const BRIDGE_SCALE := 1.12
const BRIDGE_HALF_WIDTH := 1.325 * BRIDGE_SCALE
const LAKE_CROSSING := LAKE_CENTER + Vector2(0,2)
const BRIDGE_SEGMENTS := 28
var bridge_centers: Array[Vector2] = []

static func river_center(z: float) -> float:
	return 5.5+5.0*sin(z*.032)

func bridge_reach() -> float:
	return (RIVER_BANK if biome=="bamboo_town" else LAKE_RADIUS)+1.8

func on_bridge_approach(x: float,z: float) -> bool:
	for center in bridge_centers:
		if absf(z-center.y)<BRIDGE_HALF_WIDTH+1.5 and absf(x-center.x)<bridge_reach()+3.0:
			return true
	return false

func bridge_deck(dx: float) -> float:
	var u := dx/bridge_reach()
	# Sink the last board slightly into dry land to avoid a step at the seam.
	return 1.15*BRIDGE_SCALE*(1.0-u*u)-.04

func configure_for_zone(zdict: Dictionary) -> void:
	zone_id = String(zdict.get("id", "van_tieu_tien_canh"))
	biome = String(zdict.get("biome", "cloud_peaks"))
	half_extent = float(zdict.get("half_extent", 128.0))
	bridge_centers.clear()
	cosmic_islands.clear()
	starlight_bridges.clear()
	realm = null
	expedition = null
	if biome == "lotus_isle":
		water_level = 0.0
		return
	if biome in RealmZones.FIELDS:
		expedition = ExpeditionLayout.new(biome,half_extent)
		water_level = 0.0
		return
	match biome:
		"frontier":
			water_level = frontier.SEA
			chunk_radius = 3
		"bamboo_courtyard":
			water_level = -0.35
			bridge_centers.append(LAKE_CROSSING)
			chunk_radius = 0
		"bamboo_town":
			water_level = -0.38
			for z in [22.0,-6.0,-38.0]:
				bridge_centers.append(Vector2(river_center(z),z))
			chunk_radius = 0
		"cloud_peaks":
			water_level = -4.2
			chunk_radius = 1 # Default 3x3 (192m active streaming window across 512m bounds!)
		"sword_graveyard":
			water_level = -10.0
			chunk_radius = 0
		"snow_peak":
			water_level = -0.55
			chunk_radius = 0
		"blood_sea":
			water_level = -0.45
			chunk_radius = 0
		"ancient_ruins":
			water_level = -12.0
			chunk_radius = 0
		"cosmic_battlefield":
			water_level = -40.0
			chunk_radius = 0
			_init_cosmic_continents()
		"celestial_realm", "demon_realm":
			water_level = RealmLayout.VOID_Y
			chunk_radius = 0
			realm = RealmLayout.for_side(RealmZones.side_of(biome))
			cosmic_islands = realm.rescue_points()

func _init_cosmic_continents() -> void:
	# 16 Monumental Shattered Continents & Cosmic Ruins spanning 320m+ diameter!
	cosmic_islands = [
		{"pos": Vector3(0.0, 0.0, 0.0), "radius": 14.5, "scale": 1.68, "tag": "sovereign_center"},
		{"pos": Vector3(54.0, 3.2, -28.0), "radius": 12.8, "scale": 1.50, "tag": "east_palace"},
		{"pos": Vector3(-56.0, 2.4, -34.0), "radius": 13.0, "scale": 1.52, "tag": "west_palace"},
		{"pos": Vector3(0.0, 4.0, -66.0), "radius": 11.8, "scale": 1.38, "tag": "bridge_hub"},
		{"pos": Vector3(0.0, 7.5, -138.0), "radius": 17.5, "scale": 2.02, "tag": "north_boss"},
		{"pos": Vector3(48.0, -1.8, 44.0), "radius": 10.5, "scale": 1.22, "tag": "se_meteor"},
		{"pos": Vector3(-46.0, -1.2, 42.0), "radius": 10.5, "scale": 1.22, "tag": "sw_meteor"},
		{"pos": Vector3(112.0, 6.0, -56.0), "radius": 11.6, "scale": 1.34, "tag": "far_east_ruin"},
		{"pos": Vector3(-116.0, 5.2, -62.0), "radius": 11.6, "scale": 1.34, "tag": "far_west_ruin"},
		{"pos": Vector3(68.0, 8.2, -104.0), "radius": 10.0, "scale": 1.15, "tag": "ne_spire"},
		{"pos": Vector3(-68.0, 7.8, -108.0), "radius": 10.0, "scale": 1.15, "tag": "nw_spire"},
		{"pos": Vector3(8.0, -2.5, 96.0), "radius": 11.5, "scale": 1.32, "tag": "south_outpost"},
		{"pos": Vector3(108.0, 0.8, 68.0), "radius": 9.8, "scale": 1.12, "tag": "far_se"},
		{"pos": Vector3(-106.0, 1.2, 72.0), "radius": 9.8, "scale": 1.12, "tag": "far_sw"},
		{"pos": Vector3(148.0, 9.5, -118.0), "radius": 9.2, "scale": 1.06, "tag": "outer_ne"},
		{"pos": Vector3(-148.0, 9.0, -124.0), "radius": 9.2, "scale": 1.06, "tag": "outer_nw"},
	]
	# Luminous Starlight Bridges (Tinh Quang Kiều) linking central routes!
	starlight_bridges = [
		{"a": Vector3(0.0, 0.1, -13.0), "b": Vector3(0.0, 4.1, -55.0), "half_w": 2.6},
		{"a": Vector3(0.0, 4.1, -76.5), "b": Vector3(0.0, 7.6, -121.0), "half_w": 3.0},
		{"a": Vector3(12.5, 0.1, -6.5), "b": Vector3(43.0, 3.3, -22.5), "half_w": 2.4},
		{"a": Vector3(-12.5, 0.1, -7.5), "b": Vector3(-44.5, 2.5, -27.5), "half_w": 2.4},
	]

func _ensure_noise() -> void:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = seed_value
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		_noise.fractal_octaves = 4
		_noise.frequency = 0.018

func get_bound_radius() -> float:
	return maxf(24.0, half_extent - 4.0)

func sample_height(wx: float, wz: float) -> float:
	if biome == "lotus_isle":
		return LotusLayout.height(wx,wz)
	if expedition:
		return expedition.surface(wx,wz)
	if biome == "frontier":
		return frontier.height(wx, wz)
	if realm != null:
		return realm.height(wx, wz)
	_ensure_noise()
	match biome:
		"bamboo_courtyard":
			return _sample_bamboo_courtyard(wx, wz)
		"bamboo_town":
			return _sample_bamboo_town(wx, wz)
		"sword_graveyard":
			return _sample_sword_graveyard(wx, wz)
		"snow_peak":
			return _sample_snow_peak(wx, wz)
		"blood_sea":
			return _sample_blood_sea(wx, wz)
		"ancient_ruins":
			return _sample_ancient_ruins(wx, wz)
		"cosmic_battlefield":
			return _sample_cosmic_height(wx, wz)
		_:
			return _sample_cloud_peaks(wx, wz)

func sample_walkable_height(wx: float, wz: float) -> float:
	if biome == "lotus_isle":
		return LotusLayout.walkable(wx,wz)
	if realm != null:
		return realm.walkable(wx, wz)
	var h := sample_height(wx, wz)
	if biome == "cloud_peaks":
		if Vector2(wx + 2.5, wz).length() <= 8.5:
			h = maxf(h, _sample_cloud_peaks(-2.5, 0.0) + 0.50)
		if wx >= 5.0 and wx <= 18.2 and absf(wz + 0.5) <= 2.2:
			var u: float = (wx - 11.6) / 6.6
			h = maxf(h, _sample_cloud_peaks(-2.5, 0.0) + 1.50 * (1.0 - clampf(u * u, 0.0, 1.0)))
	elif biome in ["bamboo_town","bamboo_courtyard"]:
		for center in bridge_centers:
			var dx := wx-center.x
			if absf(dx)<=bridge_reach() and absf(wz-center.y)<=BRIDGE_HALF_WIDTH:
				h = maxf(h,bridge_deck(dx))
	elif biome == "cosmic_battlefield":
		for sb in starlight_bridges:
			var a: Vector3 = sb["a"] as Vector3
			var b: Vector3 = sb["b"] as Vector3
			var ab := Vector2(b.x - a.x, b.z - a.z)
			var len_sq := ab.length_squared()
			if len_sq > 0.1:
				var ap := Vector2(wx - a.x, wz - a.z)
				var t := clampf(ap.dot(ab) / len_sq, 0.0, 1.0)
				var closest := Vector2(a.x, a.z) + ab * t
				if Vector2(wx, wz).distance_to(closest) <= float(sb["half_w"]):
					h = maxf(h, lerpf(a.y, b.y, t))
	return h

## Zones floating over a void, where fliers hover instead of following the ground.
func has_void() -> bool:
	return biome == "cosmic_battlefield" or realm != null

func get_nearest_cosmic_island_pos(from_pos: Vector3) -> Vector3:
	if cosmic_islands.is_empty():
		return Vector3(0.0, 0.5, 0.0)
	var best: Vector3 = (cosmic_islands[0]["pos"] as Vector3) + Vector3(0.0, 0.4, 0.0)
	var best_d := 1e9
	for isl in cosmic_islands:
		var p: Vector3 = isl["pos"] as Vector3
		var d := Vector2(from_pos.x - p.x, from_pos.z - p.z).length()
		if d < best_d:
			best_d = d
			best = p + Vector3(0.0, 0.4, 0.0)
	return best

func _sample_bamboo_courtyard(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 1.1, wz * 1.1)
	# Turquoise Jade Lotus Lake on east side (24, -12), radius 14m!
	var d_lake := Vector2(wx,wz).distance_to(LAKE_CENTER)
	if d_lake < LAKE_RADIUS:
		return lerpf(-1.35, 0.0, smoothstep(6.2, LAKE_RADIUS, d_lake))
	# Elevated Northern Cliff behind Courtyard & Waterfall Cliff on Northeast!
	var north_cliff := smoothstep(-24.0, -48.0, wz) * (9.5 + n * 2.8)
	var ne_waterfall_cliff := (1.0 - smoothstep(10.0, 24.0, Vector2(wx - 34.0, wz + 28.0).length())) * 12.0
	# Outer valley mountain walls around 128x128m valley rim
	var rim := smoothstep(42.0, 66.0, Vector2(wx, wz).length()) * (7.5 + n * 3.5)
	# Flat main courtyard (0, 0) & western training yard (-28, 12)
	var h := maxf(maxf(north_cliff, ne_waterfall_cliff), rim) + n * 0.25
	var d_yard := Vector2(wx, wz - 4.0).length()
	if d_yard < 16.0:
		h = lerpf(0.0, h, smoothstep(11.0, 16.0, d_yard))
	var d_train := Vector2(wx + 28.0, wz - 12.0).length()
	if d_train < 14.0:
		h = lerpf(0.25, h, smoothstep(9.0, 14.0, d_train))
	# Flat hermitage meditation terrace at (0, -40)
	var d_herm := Vector2(wx, wz + 40.0).length()
	if d_herm < 9.5:
		h = lerpf(5.8, h, smoothstep(6.5, 9.5, d_herm))
	# Cut a level approach into the waterfall hillside only outside the lake.
	var landing := absf(wz-LAKE_CROSSING.y)
	return h*maxf(smoothstep(2.4,6.5,landing),smoothstep(17.5,22.0,d_lake))

func _sample_bamboo_town(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 0.65, wz * 0.65)
	# Wide Winding Jade River running north-south near X = 5.5 + 5.0 * sin(wz * 0.032)
	var river_x := river_center(wz)
	var d_river := absf(wx - river_x)
	if d_river < RIVER_BANK:
		return lerpf(-1.65, 0.0, smoothstep(3.2, RIVER_BANK, d_river))

	# Dramatic Waterfall Cliff towering in the Northeast Bamboo Gorge (94, -66)!
	var wf_cliff := (1.0 - smoothstep(12.0, 32.0, Vector2(wx - 98.0, wz + 68.0).length())) * 18.0
	# Western Mountain Bandit Highland (-88, -48)
	var west_ridge := smoothstep(-48.0, -92.0, wx) * (4.5 + (n * 0.5 + 0.5) * 4.2)
	# Eastern Rolling Bamboo Sea Hills!
	var east_hills := smoothstep(river_x + 8.0, river_x + 36.0, wx) * (1.2 + (n * 0.5 + 0.5) * 5.8)
	var outer := smoothstep(118.0, 162.0, maxf(absf(wx), absf(wz))) * (12.0 + n * 4.0)
	var h := maxf(maxf(west_ridge, east_hills), wf_cliff) + outer

	# Flatten Town Street (-34..-16, Z in [-58..+54])
	if wx > -42.0 and wx < -6.0 and absf(wz) < 58.0:
		var town_f := (1.0 - smoothstep(12.0, 20.0, absf(wx + 24.0))) * (1.0 - smoothstep(46.0, 58.0, absf(wz)))
		h = lerpf(h, 0.0, town_f)
	# Flatten Portal Plateau (84, -82) & Boss Clearing (94, 62)
	var d_p := Vector2(wx - 84.0, wz + 82.0).length()
	if d_p < 14.0:
		h = lerpf(2.2, h, smoothstep(8.0, 14.0, d_p))
	var d_b := Vector2(wx - 94.0, wz - 62.0).length()
	if d_b < 16.0:
		h = lerpf(2.0, h, smoothstep(10.0, 16.0, d_b))
	return h

func _sample_sword_graveyard(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 0.72, wz * 0.72)
	var r := Vector2(wx, wz).length()
	# Undulating 280x280m ancient war basin: Central Colossus Arena -> Twin Sword Valleys -> Jagged Crater Rim!
	var valley_wave := (n * 0.5 + 0.5) * 4.8 * smoothstep(20.0, 54.0, r)
	var outer_rim := smoothstep(86.0, 142.0, r) * (14.5 + n * 5.5)
	var h := valley_wave + outer_rim
	# Keep central arena (R < 22m) and ceremonial North-South avenue flat & dramatic!
	if r < 24.0:
		h = lerpf(0.0, h, smoothstep(17.0, 24.0, r))
	if absf(wx) < 8.5 and absf(wz) < 94.0:
		h = lerpf(0.25, h, smoothstep(4.5, 8.5, absf(wx)))
	return h

func _sample_cosmic_height(wx: float, wz: float) -> float:
	for isl in cosmic_islands:
		var p: Vector3 = isl["pos"] as Vector3
		var rad: float = float(isl["radius"])
		if Vector2(wx - p.x, wz - p.z).length() <= rad:
			return p.y
	return -28.0

func _sample_snow_peak(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 0.8, wz * 0.8)
	var d_lake := Vector2(wx - 34.0, wz + 12.0).length()
	if d_lake < 15.0:
		return lerpf(-1.25, 0.0, smoothstep(6.5, 15.0, d_lake))
	var r := Vector2(wx, wz).length()
	var peak_rim := smoothstep(64.0, 122.0, r) * (16.5 + n * 5.5)
	var north_summit := (1.0 - smoothstep(14.0, 32.0, Vector2(wx, wz + 56.0).length())) * 4.2
	var h := peak_rim + north_summit + (n * 0.5 + 0.5) * 3.0 * smoothstep(18.0, 48.0, r)
	if absf(wx) < 9.0 and wz > -60.0 and wz < 48.0:
		h = lerpf(north_summit, h, smoothstep(4.5, 9.0, absf(wx)))
	return h

func _sample_blood_sea(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 0.75, wz * 0.75)
	# Archipelago of dark obsidian crag islands rising out of a glowing crimson Blood Sea!
	var islands := [
		Vector3(0.0, 24.0, 22.0), Vector3(0.0, -58.0, 24.0),
		Vector3(46.0, -12.0, 20.0), Vector3(-48.0, -14.0, 20.0),
		Vector3(58.0, 44.0, 18.0), Vector3(-58.0, 42.0, 18.0),
		Vector3(44.0, -56.0, 16.0), Vector3(-44.0, -56.0, 16.0),
		Vector3(0.0, -16.0, 14.0),
	]
	var m := 0.0
	for isl: Vector3 in islands:
		var d := Vector2(wx - isl.x, wz - isl.y).length()
		m = maxf(m, 1.0 - smoothstep(isl.z * 0.55, isl.z, d + n * 3.0))
	var sea := -2.2 + n * 0.35
	var crag := 1.85 + n * 1.4
	return lerpf(sea, crag, smoothstep(0.06, 0.72, m))

func _sample_ancient_ruins(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx * 0.65, wz * 0.65)
	var r := Vector2(wx, wz).length()
	var dunes := (n * 0.5 + 0.5) * 4.5 * smoothstep(22.0, 62.0, r)
	var wall := smoothstep(98.0, 152.0, r) * (15.0 + n * 5.0)
	var h := dunes + wall
	if absf(wx) < 10.0 and absf(wz) < 92.0:
		h = lerpf(0.2, h, smoothstep(5.5, 10.0, absf(wx)))
	return h

func _sample_cloud_peaks(wx: float, wz: float) -> float:
	var n := _noise.get_noise_2d(wx, wz)
	var d_main := Vector2(wx + 2.5, wz).length()
	var main_p := 1.0 - smoothstep(11.5, 19.5, d_main + n * 2.4)
	var d_east := Vector2(wx - 22.0, wz + 1.0).length()
	var east_p := 1.0 - smoothstep(6.2, 12.2, d_east + n * 1.8)
	var d_north := Vector2(wx + 2.5, wz + 20.5).length()
	var north_p := (1.0 - smoothstep(6.5, 14.0, d_north + n * 1.8)) * 0.96
	# Major Named Sky-Peaks in the 512x512m Archipelago!
	var d_peach := Vector2(wx + 48.0, wz + 24.0).length()
	var peach_p := (1.0 - smoothstep(11.0, 20.0, d_peach + n * 2.4)) * 1.05
	var d_south := Vector2(wx - 12.0, wz - 56.0).length()
	var south_p := (1.0 - smoothstep(10.5, 19.0, d_south + n * 2.2)) * 1.02
	var d_wf := Vector2(wx - 48.0, wz + 44.0).length()
	var wf_p := (1.0 - smoothstep(10.0, 19.0, d_wf + n * 2.2)) * 1.15

	var outer_peak := 0.0
	if Vector2(wx, wz).length() > 62.0:
		var cell_x := roundf(wx / 58.0) * 58.0
		var cell_z := roundf(wz / 58.0) * 58.0
		var d_island := Vector2(wx - cell_x, wz - cell_z).length()
		outer_peak = (1.0 - smoothstep(9.5, 20.0, d_island + n * 3.2)) * 1.18

	var mask := maxf(maxf(maxf(main_p, east_p), maxf(north_p, peach_p)), maxf(maxf(south_p, wf_p), outer_peak))
	var summit_h := 3.50 + n * 0.95 + north_p * 1.4 + wf_p * 4.5 + outer_peak * 2.6
	var abyss_h := -10.5 + n * 1.4
	var h := lerpf(abyss_h, summit_h, smoothstep(0.08, 0.78, mask))

	if d_main < 10.5: h = lerpf(3.45, h, smoothstep(7.8, 10.5, d_main))
	if d_east < 7.2: h = lerpf(3.45, h, smoothstep(5.0, 7.2, d_east))
	if d_north < 7.2: h = lerpf(4.60, h, smoothstep(4.8, 7.2, d_north))
	if d_peach < 10.0: h = lerpf(4.20, h, smoothstep(7.0, 10.0, d_peach))
	if d_south < 9.5: h = lerpf(3.80, h, smoothstep(6.5, 9.5, d_south))
	return h

func sample_path_weight(wx: float, wz: float) -> float:
	if expedition:
		return 1.0-smoothstep(3.0,6.0,absf(wx))
	if biome == "frontier":
		return frontier.path_weight(wx, wz)
	match biome:
		"bamboo_courtyard":
			var yard := (1.0 - smoothstep(7.5, 9.8, absf(wx))) * (1.0 - smoothstep(8.0, 10.8, absf(wz + 1.0)))
			var south := (1.0 - smoothstep(2.0, 3.2, absf(wx))) * (1.0 if (wz > 4.0 and wz < 38.0) else 0.0)
			var north := (1.0 - smoothstep(1.8, 2.8, absf(wx))) * (1.0 if (wz < -12.0 and wz > -40.0) else 0.0)
			var west := (1.0 - smoothstep(1.8, 2.8, absf(wz - 10.0))) * (1.0 if (wx < -6.0 and wx > -28.0) else 0.0)
			return clampf(maxf(maxf(yard, south), maxf(north, west)), 0.0, 1.0)
		"bamboo_town":
			var main_st := (1.0 - smoothstep(4.2, 6.8, absf(wx + 24.0))) * (1.0 - smoothstep(48.0, 56.0, absf(wz)))
			var br1 := (1.0 - smoothstep(1.8, 3.0, absf(wz - 22.0))) * (1.0 if (wx > -24.0 and wx < 36.0) else 0.0)
			var br2 := (1.0 - smoothstep(1.8, 3.0, absf(wz + 6.0))) * (1.0 if (wx > -24.0 and wx < 58.0) else 0.0)
			var br3 := (1.0 - smoothstep(1.8, 3.0, absf(wz + 38.0))) * (1.0 if (wx > -24.0 and wx < 84.0) else 0.0)
			return clampf(maxf(maxf(main_st, br1), maxf(br2, br3)), 0.0, 1.0)
		"sword_graveyard":
			var arena := 1.0 - smoothstep(16.0, 22.0, Vector2(wx, wz).length())
			var walk := (1.0 - smoothstep(2.8, 4.8, absf(wx))) * (1.0 - smoothstep(76.0, 88.0, absf(wz)))
			return clampf(maxf(arena * 0.55, walk * 0.72), 0.0, 1.0)
		_:
			if wx > 4.0 and wx < 22.0 and absf(wz + 0.5) < 2.2:
				return 1.0 - smoothstep(1.1, 2.2, absf(wz + 0.5))
			if absf(wx + 2.5) < 2.6 and wz < -6.0 and wz > -24.0:
				return 1.0 - smoothstep(1.2, 2.6, absf(wx + 2.5))
			return 0.0

func is_under_water(wx: float, wz: float) -> bool:
	return sample_height(wx, wz) <= water_level
