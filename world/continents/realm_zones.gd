class_name RealmZones
extends RefCounted
## Thiên Giới and Ma Giới: zone definitions registered in code beside the eight
## zones of data/zones.json, the gate that leads to them from Đại Hoang, and
## the light each realm is lit by.

const CELESTIAL_ID := "thien_gioi"
const DEMON_ID := "ma_gioi"
const MAINLAND_ID := "dai_hoang"
const MAINLAND_GATE := "gate_thien_gioi"
const MAINLAND_GATE_OFFSET := Vector2(-28, 0)
const BIOMES := ["celestial_realm", "demon_realm"]

const SKY_SHADER := preload("res://shaders/realm/realm_sky.gdshader")
## Sun over Thiên Giới (south-west) and blood moon over Ma Giới (north-east).
const SUN_DIR := Vector3(-0.58, 0.55, 0.60)
const MOON_DIR := Vector3(0.80, 0.34, -0.50)

static func zones() -> Array[Dictionary]:
	return [_celestial(), _demon()]

static func side_of(biome: String) -> int:
	return RealmLayout.DEMON if biome == "demon_realm" else RealmLayout.CELESTIAL

static func mainland_portal(hub: Vector2) -> Dictionary:
	var p := hub + MAINLAND_GATE_OFFSET
	return {"id": MAINLAND_GATE, "target_zone": CELESTIAL_ID, "target_portal": "tg_from_dai_hoang",
		"label": "Thiên Giới · Đại Lục Phù Không", "pos": [p.x, p.y], "yaw": 90.0,
		"style": "star_void", "color": [1.0, 0.86, 0.48], "min_realm": 0}

static func _celestial() -> Dictionary:
	var lay := RealmLayout.for_side(RealmLayout.CELESTIAL)
	return {
		"id": CELESTIAL_ID,
		"name": "Thiên Giới",
		"tier_label": "Thượng Giới · Kim Quang Thánh Vực",
		"size_label": "Đại Lục Phù Không (1320×1320m)",
		"biome": "celestial_realm",
		"half_extent": 700.0,
		"recommended_realm": 5,
		"recommended_realm_name": "Anh Biến – Vấn Đỉnh",
		"meditation_mult": 2.2,
		"cosmic_flight": true,
		"gravity_mult": 0.6,
		"default_spawn": [0.0, 104.0],
		"description": "Đại lục trôi trên biển mây: Kim Quang Thánh Điện với vầng hào quang vàng, thác ngọc đổ xuống vân hải, cầu đá cẩm thạch nối các đảo, hồ sen và đàn hạc tiên. Phía đông, qua xoáy hư không, là Ma Giới.",
		"pois": [
			{"name": "Kim Quang Thánh Điện", "pos": [0.0, -56.0], "radius": 40.0, "type": "landmark"},
			{"name": "Liên Trì Đạo", "pos": [0.0, 70.0], "radius": 50.0, "type": "scenic"},
			{"name": "Vọng Ma Đài", "pos": [152.0, 12.0], "radius": 18.0, "type": "scenic"},
			{"name": "Ngọc Bộc Đảo", "pos": _xz(lay, "jade_falls"), "radius": 50.0, "type": "scenic"},
		],
		"environment": {"realm": RealmLayout.CELESTIAL, "fog_enabled": true, "volumetric_fog": false,
			"fog_color": [0.90, 0.86, 0.78], "fog_density": 0.00013},
		"portals": [
			{"id": "tg_from_dai_hoang", "target_zone": MAINLAND_ID, "target_portal": MAINLAND_GATE,
				"label": "Về Đại Hoang", "pos": [0.0, 128.0], "yaw": 180.0, "style": "ancient_array",
				"color": [1.0, 0.86, 0.48], "min_realm": 0},
			{"id": "tg_to_ma_gioi", "target_zone": DEMON_ID, "target_portal": "mg_to_thien_gioi",
				"label": "Vượt Hư Không → Ma Giới", "pos": [152.0, 12.0], "yaw": -90.0, "style": "star_void",
				"color": [1.0, 0.36, 0.24], "min_realm": 0},
		],
		"camps": [
			_camp(lay, "tg_c1", "Thiên Binh Liên Trì", "lotus_isle", Vector2(12, -10), ["co_than_anh", "phi_yeu", "phi_yeu"], true),
			_camp(lay, "tg_c2", "Hạc Đài Thủ Vệ", "crane_terrace", Vector2(8, 10), ["phi_yeu", "phi_yeu", "tinh_mang"], false),
			_camp(lay, "tg_c3", "Ngọc Bộc Thần Tướng", "jade_falls", Vector2(-14, 12), ["co_than_anh", "co_than_anh", "tinh_mang"], true),
			_camp(lay, "tg_c4", "Vân Viên Tiên Thú", "sky_garden", Vector2(10, 8), ["linh_loc", "tinh_mang", "loi_ung"], false),
		],
	}

static func _demon() -> Dictionary:
	var lay := RealmLayout.for_side(RealmLayout.DEMON)
	return {
		"id": DEMON_ID,
		"name": "Ma Giới",
		"tier_label": "Hạ Giới · U Minh Hỏa Vực",
		"size_label": "Đại Lục Phù Không (1320×1320m)",
		"biome": "demon_realm",
		"half_extent": 700.0,
		"recommended_realm": 5,
		"recommended_realm_name": "Anh Biến – Âm Hư",
		"meditation_mult": 2.0,
		"cosmic_flight": true,
		"gravity_mult": 0.6,
		"default_spawn": [-108.0, 30.0],
		"description": "Đại lục đá đen nứt dung nham dưới huyết nguyệt: Ma Thành sừng quỷ, thác lửa đổ vào vực mây tím, xích sắt khổng lồ trói các đảo trôi. Phía tây, qua xoáy hư không, là Thiên Giới.",
		"pois": [
			{"name": "U Minh Ma Thành", "pos": [70.0, 0.0], "radius": 50.0, "type": "landmark"},
			{"name": "Hỏa Trì Huyết Nham", "pos": [-34.0, 96.0], "radius": 30.0, "type": "scenic"},
			{"name": "Vọng Thiên Đài", "pos": [-152.0, -22.0], "radius": 18.0, "type": "scenic"},
			{"name": "Xích Long Trụ", "pos": _xz(lay, "chain_spire"), "radius": 34.0, "type": "scenic"},
		],
		"environment": {"realm": RealmLayout.DEMON, "fog_enabled": true, "volumetric_fog": false,
			"fog_color": [0.32, 0.12, 0.16], "fog_density": 0.00016},
		"portals": [
			{"id": "mg_from_dai_hoang", "target_zone": MAINLAND_ID, "target_portal": MAINLAND_GATE,
				"label": "Về Đại Hoang", "pos": [-124.0, 30.0], "yaw": 90.0, "style": "ancient_array",
				"color": [1.0, 0.42, 0.30], "min_realm": 0},
			{"id": "mg_to_thien_gioi", "target_zone": CELESTIAL_ID, "target_portal": "tg_to_ma_gioi",
				"label": "Vượt Hư Không → Thiên Giới", "pos": [-152.0, -22.0], "yaw": 90.0, "style": "star_void",
				"color": [1.0, 0.86, 0.48], "min_realm": 0},
		],
		"camps": [
			_camp(lay, "mg_c1", "Huyết Tế Đàn", "blood_altar", Vector2(12, -12), ["huyet_kiem_linh", "huyet_kiem_linh", "yeu_binh"], true),
			_camp(lay, "mg_c2", "Xích Long Trụ Ma Vệ", "chain_spire", Vector2(6, 8), ["yeu_binh", "yeu_binh", "yeu_soai"], false),
			_camp(lay, "mg_c3", "Cốt Lò Ma Tượng", "bone_forge", Vector2(-14, -10), ["cot_long", "co_than_anh", "thao_thiet"], true),
			_camp(lay, "mg_c4", "Giác Nham Kiếm Ma", "horn_rock", Vector2(10, 10), ["huyet_kiem_linh", "huyet_kiem_linh", "yeu_soai"], false),
		],
	}

static func _xz(lay: RealmLayout, tag: String) -> Array:
	var c: Vector2 = lay.island(tag).c
	return [c.x, c.y]

static func _camp(lay: RealmLayout, id: String, camp_name: String, tag: String, nudge: Vector2, roles: Array, vein: bool) -> Dictionary:
	var c: Vector2 = (lay.island(tag).c as Vector2) + nudge
	return {"id": id, "name": camp_name, "pos": [c.x, c.y], "roles": roles, "respawn": 45.0, "vein": vein}

## Lights the realm the zone belongs to; for any other zone, puts back the
## height-fog settings a realm visit leaves behind.
static func apply_environment(env: Environment, sun: DirectionalLight3D, ecfg: Dictionary, high: bool) -> void:
	if env == null:
		return
	if not ecfg.has("realm"):
		env.fog_height = 0.0
		env.fog_height_density = 0.0
		env.fog_sky_affect = 1.0
		env.fog_aerial_perspective = 0.0
		return
	var demon := int(ecfg.realm) == RealmLayout.DEMON
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("realm_side", 1.0 if demon else 0.0)
	sky_mat.set_shader_parameter("sun_dir", SUN_DIR.normalized())
	sky_mat.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	if env.sky == null:
		env.sky = Sky.new()
	env.sky.sky_material = sky_mat

	env.ambient_light_color = Color(0.56, 0.45, 0.62) if demon else Color(0.68, 0.74, 0.86)
	env.ambient_light_energy = 0.95 if demon else 0.56
	env.tonemap_exposure = 1.14 if demon else 0.86
	env.fog_enabled = true
	var fog: Array = ecfg.get("fog_color", [0.9, 0.86, 0.78])
	env.fog_light_color = Color(float(fog[0]), float(fog[1]), float(fog[2]))
	env.fog_density = float(ecfg.get("fog_density", 0.0003))
	env.fog_sky_affect = 0.0
	# Distant rock takes the colour of the sky behind it, so the other realm
	# stays dark against its storm instead of greying into this realm's haze.
	env.fog_aerial_perspective = 0.8
	env.fog_height = -34.0
	env.fog_height_density = 0.006
	env.glow_enabled = true
	env.glow_intensity = 0.7 if demon else 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.25 if demon else 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.04 if demon else 1.08

	if sun != null:
		sun.light_color = Color(1.0, 0.70, 0.60) if demon else Color(1.0, 0.90, 0.72)
		sun.light_energy = 1.3 if demon else 1.3
		sun.basis = Basis.looking_at(-(MOON_DIR if demon else SUN_DIR).normalized())
		sun.directional_shadow_max_distance = 260.0 if high else 160.0

const FIELDS := ["van_thu_linh_son","xich_viem_dung_nham","u_minh_hoang_tuyen"]

static func expedition_camps(id: String) -> Array[Dictionary]:
	var camps: Array[Dictionary] = []
	var guardians := ["thanh_long_boss","bach_ho_boss","chu_tuoc_boss","huyen_vu_boss"]
	var fauna: Array = [["linh_loc","cuu_vi","loi_ung","nham_nguu"],["ky_lan","nham_nguu","thao_thiet"],["cot_long","cuu_vi","thao_thiet"]][FIELDS.find(id)]
	for row in 4:
		for col in 4:
			var i := row*4+col
			var p := Vector2((col-1.5)*82.0,[-145,-78,72,142][row])
			camps.append({"id":"%s_%02d" % [id,i],"name":"Thú sào %02d" % (i+1),
				"roles":[guardians[row] if col==row else fauna[i%fauna.size()],fauna[(i+1)%fauna.size()]],
				"pos":[p.x,p.y],"vein":col==row,"respawn":120.0})
	return camps
