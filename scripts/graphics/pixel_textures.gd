class_name PixelTextures
extends RefCounted
## Procedural crisp HD-2D Pixel Art (64x64 Cultivators, NPCs, World Tiles & VFX Textures) in pure GDScript

var _cultivator_cache: Dictionary = {}
var npc_textures: Dictionary = {}
var world_textures: Dictionary = {}
var vfx_textures: Dictionary = {}
var orb_textures: Dictionary = {}
var sword_textures: Dictionary = {}
var sect_orbital_textures: Dictionary = {}

func _init() -> void:
	_build_world_textures()
	_build_vfx_textures()
	_build_npc_textures()
	_build_projectile_textures()

static func _shade(c: Color, factor: float) -> Color:
	return Color(clampf(c.r * factor, 0.0, 1.0), clampf(c.g * factor, 0.0, 1.0), clampf(c.b * factor, 0.0, 1.0), c.a)

static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width(); var ih := img.get_height()
	var x0 := maxi(0, x); var y0 := maxi(0, y)
	var x1 := mini(iw, x + w); var y1 := mini(ih, y + h)
	if x0 >= x1 or y0 >= y1: return
	img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), col)

static func _blend_pixel(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height(): return
	if col.a >= 0.99:
		img.set_pixel(x, y, col)
	elif col.a > 0.01:
		var dst := img.get_pixel(x, y)
		var out_a := col.a + dst.a * (1.0 - col.a)
		if out_a > 0.001:
			var r := (col.r * col.a + dst.r * dst.a * (1.0 - col.a)) / out_a
			var g := (col.g * col.a + dst.g * dst.a * (1.0 - col.a)) / out_a
			var b := (col.b * col.a + dst.b * dst.a * (1.0 - col.a)) / out_a
			img.set_pixel(x, y, Color(r, g, b, out_a))

func get_cultivator_texture(app: Dictionary, weapon_el: String, pose: String, weapon_tier: int, sect_id: String) -> ImageTexture:
	var key := "%s_%s_%s_%s_%s_%s_%s_%s_%d" % [
		sect_id, app.get("gender", "male"), app.get("hair_style", "topknot"),
		app.get("hair_color", "#141722"), app.get("robe_color", "#dce8f8"),
		app.get("scarf_color", "#ff3b5c"), weapon_el, pose, weapon_tier,
	]
	if _cultivator_cache.has(key):
		return _cultivator_cache[key]
	if _cultivator_cache.size() > 240:
		_cultivator_cache.clear()
	var img := _draw_cultivator_64(app, weapon_el, pose, weapon_tier, sect_id)
	var tex := ImageTexture.create_from_image(img)
	_cultivator_cache[key] = tex
	return tex

func get_sect_default_texture(sect_id: String, weapon_el: String, pose: String) -> ImageTexture:
	return get_cultivator_texture(XianxiaData.create_default_appearance(sect_id), weapon_el, pose, 2, sect_id)

func _draw_cultivator_64(app: Dictionary, weapon_el: String, pose: String, weapon_tier: int, sect_id: String) -> Image:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var ink := Color("#100c16")
	var robe_mid := Color(str(app.get("robe_color", "#dce8f8")))
	var robe_light := _shade(robe_mid, 1.18)
	var robe_shade := _shade(robe_mid, 0.74)
	var robe_deep := _shade(robe_mid, 0.5)
	var hair_col := Color(str(app.get("hair_color", "#141722")))
	var hair_light := _shade(hair_col, 1.45)
	var skin_col := Color(str(app.get("skin_color", "#f4d3b8")))
	var skin_shade := _shade(skin_col, 0.84)
	var scarf_col := Color(str(app.get("scarf_color", "#ff3b5c")))
	var scarf_dark := _shade(scarf_col, 0.72)
	var trim_col := Color(str(app.get("trim_color", "#ffd166")))

	var is_med := pose == "meditate0" or pose == "meditate1"
	var is_ride := pose == "ride0" or pose == "ride1"
	var is_slash := pose.begins_with("slash")
	var is_cast := pose == "cast0"
	var is_air := pose == "airstep"
	var is_giant := sect_id == "co_than"

	var walk_bob := -2 if (pose == "walk1" or pose == "walk3") else (-1 if (pose == "idle1" or pose == "ride1" or pose == "meditate1") else 0)
	var fy := -7 if is_air else (-6 + walk_bob if is_med else (-2 + walk_bob if is_ride else walk_bob))

	if not is_ride and not is_air:
		_fill_rect(img, 20, 58, 24, 3, Color(0, 0, 0, 0.34))
		_fill_rect(img, 23, 57, 18, 5, Color(0, 0, 0, 0.34))

	# Sect back silhouettes (distinct per sect!)
	match sect_id:
		"kiem_ton":
			_fill_rect(img, 18, 14 + fy, 6, 26, ink)
			_fill_rect(img, 19, 15 + fy, 4, 24, Color("#2c3d59"))
			_fill_rect(img, 19, 15 + fy, 4, 3, Color("#ffd166"))
			_fill_rect(img, 14, 11 + fy, 3, 12, Color("#ff3b5c"))
			_fill_rect(img, 15, 11 + fy, 1, 12, Color("#fff5d6"))
			_fill_rect(img, 44, 10 + fy, 3, 12, Color("#ffd166"))
			_fill_rect(img, 45, 10 + fy, 1, 12, Color("#ffffff"))
		"luyen_hon":
			_fill_rect(img, 14, 24 + fy, 36, 24, ink)
			_fill_rect(img, 15, 25 + fy, 34, 22, Color("#1a1029"))
			_fill_rect(img, 9, 14 + fy, 4, 4, Color("#c77dff"))
			_fill_rect(img, 10, 15 + fy, 2, 2, Color("#ffffff"))
			_fill_rect(img, 50, 18 + fy, 4, 4, Color("#ff3864"))
		"chu_tuoc":
			var wf := -3 if (pose == "walk1" or pose == "slash0" or is_air) else 0
			_fill_rect(img, 4, 15 + fy + wf, 16, 6, Color("#ff5400"))
			_fill_rect(img, 7, 21 + fy + wf, 13, 5, Color("#ff9e00"))
			_fill_rect(img, 11, 26 + fy + wf, 9, 4, Color("#ffe066"))
			_fill_rect(img, 44, 15 + fy + wf, 16, 6, Color("#ff5400"))
			_fill_rect(img, 44, 21 + fy + wf, 13, 5, Color("#ff9e00"))
			_fill_rect(img, 44, 26 + fy + wf, 9, 4, Color("#ffe066"))
		"tuyet_vuc":
			var my := int(round(sin(float(fy)) * 2.0))
			_fill_rect(img, 10, 15 + fy + my, 4, 7, Color("#4de8ff"))
			_fill_rect(img, 11, 16 + fy + my, 2, 5, Color("#ffffff"))
			_fill_rect(img, 50, 15 + fy - my, 4, 7, Color("#4de8ff"))
			_fill_rect(img, 51, 16 + fy - my, 2, 5, Color("#ffffff"))
			_fill_rect(img, 12, 34 + fy, 4, 6, Color("#7ceeff"))
			_fill_rect(img, 48, 34 + fy, 4, 6, Color("#7ceeff"))
		"cam_che":
			_fill_rect(img, 18, 12 + fy, 28, 2, Color("#ffd166"))
			_fill_rect(img, 18, 38 + fy, 28, 2, Color("#ffd166"))
			_fill_rect(img, 16, 14 + fy, 2, 24, Color("#ffd166"))
			_fill_rect(img, 46, 14 + fy, 2, 24, Color("#ffd166"))
			_fill_rect(img, 10, 21 + fy, 4, 9, Color("#ffd166"))
			_fill_rect(img, 11, 23 + fy, 2, 5, Color("#a855f7"))
			_fill_rect(img, 50, 21 + fy, 4, 9, Color("#ffd166"))
			_fill_rect(img, 51, 23 + fy, 2, 5, Color("#a855f7"))
		"co_than":
			_fill_rect(img, 14, 22 + fy, 8, 8, Color("#5c2e14"))
			_fill_rect(img, 42, 22 + fy, 8, 8, Color("#5c2e14"))
			_fill_rect(img, 16, 24 + fy, 4, 4, Color("#ff9f1c"))
			_fill_rect(img, 44, 24 + fy, 4, 4, Color("#ff9f1c"))

	# Flowing Scarf
	var sw := -7 if is_air else (-4 if (pose == "walk0" or pose == "slash0") else (3 if (pose == "walk2" or pose == "slash1") else (-5 if pose == "ride0" else 0)))
	_fill_rect(img, 15 + sw, 26 + fy, 9, 4, ink)
	_fill_rect(img, 16 + sw, 27 + fy, 8, 3, scarf_col)
	_fill_rect(img, 10 + sw, 29 + fy, 8, 4, scarf_col)
	_fill_rect(img, 10 + sw, 32 + fy, 7, 2, scarf_dark)
	_fill_rect(img, 6 + sw, 33 + fy, 6, 4, scarf_col)
	_fill_rect(img, 5 + sw, 36 + fy, 5, 2, trim_col)

	# Back long hair
	var hair_style: String = str(app.get("hair_style", "topknot"))
	if hair_style == "flowing" or hair_style == "wild" or app.get("gender", "male") == "female":
		_fill_rect(img, 22, 16 + fy, 20, 22, ink)
		_fill_rect(img, 23, 17 + fy, 18, 20, hair_col)
		_fill_rect(img, 25, 19 + fy, 4, 15, hair_light)
		if hair_style == "wild":
			_fill_rect(img, 19, 20 + fy, 4, 12, hair_col)
			_fill_rect(img, 41, 20 + fy, 4, 12, hair_col)

	# Legs / Meditate / AirStep
	if is_med:
		_fill_rect(img, 17, 43 + fy, 30, 8, ink)
		_fill_rect(img, 18, 44 + fy, 28, 6, robe_shade)
		_fill_rect(img, 20, 44 + fy, 24, 4, robe_mid)
		_fill_rect(img, 14, 51 + fy, 36, 3, Color("#ffd166"))
	elif is_air:
		_fill_rect(img, 21, 44 + fy, 8, 7, ink)
		_fill_rect(img, 22, 45 + fy, 6, 5, Color("#24293d"))
		_fill_rect(img, 35, 47 + fy, 8, 10, ink)
		_fill_rect(img, 36, 48 + fy, 6, 8, Color("#24293d"))
		_fill_rect(img, 18, 52 + fy, 14, 2, Color("#63e6ff"))
	else:
		var stride := -5 if pose == "walk0" else (-1 if pose == "walk1" else (5 if pose == "walk2" else (1 if pose == "walk3" else 0)))
		var spread := 4 if is_ride else (2 if is_giant else 0)
		_fill_rect(img, 23 - spread + mini(0, stride), 46 + fy, 7, 11, ink)
		_fill_rect(img, 24 - spread + mini(0, stride), 47 + fy, 5, 9, Color("#24293d"))
		_fill_rect(img, 24 - spread + mini(0, stride), 54 + fy, 5, 2, trim_col)
		_fill_rect(img, 34 + spread + maxi(0, stride), 46 + fy, 7, 11, ink)
		_fill_rect(img, 35 + spread + maxi(0, stride), 47 + fy, 5, 9, Color("#24293d"))
		_fill_rect(img, 35 + spread + maxi(0, stride), 54 + fy, 5, 2, trim_col)

	# Torso & Robe
	var tw := 24 if is_giant else 20
	var tx := 32 - tw / 2
	_fill_rect(img, tx - 1, 24 + fy, tw + 2, 24, ink)
	_fill_rect(img, tx, 25 + fy, tw, 22, robe_mid)
	_fill_rect(img, tx, 25 + fy, 4, 22, robe_light)
	_fill_rect(img, tx + tw - 5, 25 + fy, 5, 22, robe_shade)
	_fill_rect(img, tx - 2, 39 + fy, tw + 4, 9, robe_shade)
	_fill_rect(img, tx, 40 + fy, tw - 2, 7, robe_mid)
	# Cross-collar lapel + golden belt sash
	_fill_rect(img, 28, 25 + fy, 8, 8, robe_deep)
	_fill_rect(img, 29, 25 + fy, 2, 9, trim_col)
	_fill_rect(img, 33, 25 + fy, 2, 9, trim_col)
	_fill_rect(img, tx, 36 + fy, tw, 3, trim_col)
	_fill_rect(img, 30, 35 + fy, 4, 5, Color(XianxiaData.SECTS.get(sect_id, XianxiaData.SECTS["kiem_ton"])["color"]))

	# Head & Face
	_fill_rect(img, 24, 10 + fy, 16, 15, ink)
	_fill_rect(img, 25, 11 + fy, 14, 13, skin_col)
	_fill_rect(img, 25, 21 + fy, 14, 3, skin_shade)
	# Eyes
	_fill_rect(img, 28, 17 + fy, 2, 2, Color("#0b0c14"))
	_fill_rect(img, 34, 17 + fy, 2, 2, Color("#0b0c14"))
	_fill_rect(img, 28, 17 + fy, 1, 1, Color("#ffffff"))
	_fill_rect(img, 34, 17 + fy, 1, 1, Color("#ffffff"))
	# Ancient God 3 Forehead Stars!
	if sect_id == "co_than":
		_fill_rect(img, 28, 13 + fy, 2, 2, Color("#ffd166"))
		_fill_rect(img, 31, 12 + fy, 2, 2, Color("#ff4d29"))
		_fill_rect(img, 34, 13 + fy, 2, 2, Color("#ffd166"))
	# Front Hair & Dao Topknot
	_fill_rect(img, 24, 9 + fy, 16, 5, ink)
	_fill_rect(img, 25, 10 + fy, 14, 4, hair_col)
	_fill_rect(img, 27, 10 + fy, 5, 2, hair_light)
	if hair_style == "topknot":
		_fill_rect(img, 28, 4 + fy, 8, 6, ink)
		_fill_rect(img, 29, 5 + fy, 6, 5, hair_col)
		_fill_rect(img, 27, 7 + fy, 10, 2, trim_col)

	# Weapon / Relic in right hand
	var el_col := Color(XianxiaData.ELEMENTS.get(weapon_el, XianxiaData.ELEMENTS["hoa"])["color"])
	var w_off_y := -4 if is_slash else (-3 if is_cast else 0)
	var w_off_x := 6 if is_slash else 0
	if sect_id == "kiem_ton":
		_fill_rect(img, 42 + w_off_x, 12 + fy + w_off_y, 3, 24 + mini(6, weapon_tier), el_col)
		_fill_rect(img, 43 + w_off_x, 13 + fy + w_off_y, 1, 22 + mini(6, weapon_tier), Color("#ffffff"))
		_fill_rect(img, 40 + w_off_x, 34 + fy + w_off_y, 7, 2, trim_col)
	elif sect_id == "luyen_hon":
		_fill_rect(img, 44 + w_off_x, 8 + fy + w_off_y, 2, 38, Color("#2d2240"))
		_fill_rect(img, 46 + w_off_x, 10 + fy + w_off_y, 10, 16, Color("#3b1566"))
		_fill_rect(img, 48 + w_off_x, 13 + fy + w_off_y, 6, 10, Color("#c77dff"))
	elif sect_id == "co_than":
		_fill_rect(img, 42 + w_off_x, 28 + fy + w_off_y, 8, 8, Color("#ff9f1c"))
		_fill_rect(img, 44 + w_off_x, 30 + fy + w_off_y, 4, 4, Color("#fff5c2"))
	elif sect_id == "chu_tuoc":
		_fill_rect(img, 44 + w_off_x, 22 + fy + w_off_y, 7, 7, Color("#ff5400"))
		_fill_rect(img, 46 + w_off_x, 24 + fy + w_off_y, 3, 3, Color("#ffe066"))
	elif sect_id == "tuyet_vuc":
		_fill_rect(img, 44 + w_off_x, 12 + fy + w_off_y, 2, 34, Color("#9bdcff"))
		_fill_rect(img, 42 + w_off_x, 8 + fy + w_off_y, 6, 9, Color("#4de8ff"))
		_fill_rect(img, 44 + w_off_x, 10 + fy + w_off_y, 2, 5, Color("#ffffff"))
	else:
		_fill_rect(img, 44 + w_off_x, 14 + fy + w_off_y, 2, 28, Color("#1c2038"))
		_fill_rect(img, 41 + w_off_x, 12 + fy + w_off_y, 8, 8, Color("#ffd166"))
		_fill_rect(img, 43 + w_off_x, 14 + fy + w_off_y, 4, 4, Color("#a855f7"))

	return img

func _build_npc_textures() -> void:
	var roles := {
		"master": {"robe": "#2a2344", "scarf": "#ffd166", "hair": "#eef4ff"},
		"blacksmith": {"robe": "#4a1f16", "scarf": "#ff8c42", "hair": "#1c1c24"},
		"alchemist": {"robe": "#174238", "scarf": "#45f0a2", "hair": "#1b1d2b"},
		"auctioneer": {"robe": "#193052", "scarf": "#56b6ff", "hair": "#141722"},
		"banker": {"robe": "#4f3a12", "scarf": "#ffd166", "hair": "#2a2018"},
		"stable": {"robe": "#163b4d", "scarf": "#4de8ff", "hair": "#2c221b"},
		"merchant": {"robe": "#2d1440", "scarf": "#d28aff", "hair": "#d0d8f0"},
	}
	for role in roles.keys():
		var cfg: Dictionary = roles[role]
		var app := {
			"gender": "female" if role == "alchemist" else "male",
			"hair_style": "flowing" if role == "alchemist" else "topknot",
			"hair_color": cfg["hair"], "robe_color": cfg["robe"],
			"trim_color": "#ffd166", "scarf_color": cfg["scarf"],
			"skin_color": "#f4d3b8", "aura_color": cfg["scarf"],
		}
		npc_textures[role] = ImageTexture.create_from_image(_draw_cultivator_64(app, "hoa", "idle0", 2, "cam_che"))

func _make_noise_tile(base: Color, accent: Color, spec: String) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var h := sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453
			var n := h - floorf(h)
			var c := base.lerp(accent, n * 0.35)
			if spec == "road":
				if (x % 16 == 0 or y % 16 == 0): c = _shade(c, 0.72)
			elif spec == "pagoda":
				if (y % 12 < 2): c = _shade(accent, 0.8)
				elif ((x + (y / 12) * 8) % 16 < 2): c = _shade(c, 0.72)
			elif spec == "lava":
				var v := 0.5 + 0.5 * sin(float(x) * 0.25 + cos(float(y) * 0.22) * 2.0)
				c = base.lerp(accent, v)
			elif spec == "bamboo":
				if y % 16 == 0: c = _shade(base, 0.65)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _build_world_textures() -> void:
	world_textures["floor"] = _make_noise_tile(Color("#475166"), Color("#63708a"), "floor")
	world_textures["grass"] = _make_noise_tile(Color("#274d36"), Color("#3e754a"), "grass")
	world_textures["snow"] = _make_noise_tile(Color("#b8d9f0"), Color("#eef8ff"), "snow")
	world_textures["swamp"] = _make_noise_tile(Color("#193b2e"), Color("#32694f"), "swamp")
	world_textures["road"] = _make_noise_tile(Color("#596070"), Color("#828999"), "road")
	world_textures["pagoda"] = _make_noise_tile(Color("#6b232a"), Color("#a84038"), "pagoda")
	world_textures["obsidian"] = _make_noise_tile(Color("#1b172b"), Color("#3c2d5c"), "pagoda")
	world_textures["crimson"] = _make_noise_tile(Color("#4d131f"), Color("#8f2438"), "pagoda")
	world_textures["bamboo"] = _make_noise_tile(Color("#2d7843"), Color("#4db869"), "bamboo")
	world_textures["lava"] = _make_noise_tile(Color("#661306"), Color("#ff6a1a"), "lava")

func _build_vfx_textures() -> void:
	vfx_textures["rune_array"] = _make_ring_tex(128, "rune")
	vfx_textures["crack"] = _make_ring_tex(128, "crack")
	vfx_textures["ice_field"] = _make_ring_tex(128, "ice")
	vfx_textures["smear_arc"] = _make_slash_tex("arc")
	vfx_textures["soul_claw"] = _make_slash_tex("claw")
	vfx_textures["fist_impact"] = _make_slash_tex("star")
	vfx_textures["flame_wave"] = _make_slash_tex("flame")
	vfx_textures["frost_nova"] = _make_slash_tex("frost")
	vfx_textures["time_clock"] = _make_ring_tex(128, "clock")
	vfx_textures["spatial_rift"] = _make_slash_tex("rift")
	vfx_textures["air_ring"] = _make_ring_tex(64, "air")

func _make_ring_tex(sz: int, mode: String) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(sz) * 0.5
	var max_r := c - 3.0
	for y in range(sz):
		for x in range(sz):
			var dx := float(x) - c; var dy := float(y) - c
			var r := sqrt(dx * dx + dy * dy)
			var a := atan2(dy, dx)
			var alpha := 0.0
			if mode == "rune" or mode == "clock":
				if absf(r - max_r * 0.94) < 2.4 or absf(r - max_r * 0.78) < 1.6 or absf(r - max_r * 0.48) < 1.4:
					alpha = 0.95
				var spokes := 8.0 if mode == "rune" else 12.0
				if r < max_r * 0.92 and r > max_r * 0.48 and absf(sin(a * spokes * 0.5)) < 0.08:
					alpha = maxf(alpha, 0.7)
				if mode == "clock" and r < max_r * 0.74 and (absf(dx) < 2.0 and dy < 0.0 or absf(dy) < 2.0 and dx > 0.0):
					alpha = 1.0
				if r < max_r:
					alpha = maxf(alpha, (1.0 - r / max_r) * 0.18)
			elif mode == "crack":
				var rays := absf(sin(a * 5.5 + sin(r * 0.25) * 0.7))
				if r < max_r and rays < 0.14:
					alpha = (1.0 - r / max_r) * 0.95
				if r < max_r * 0.35:
					alpha = maxf(alpha, (1.0 - r / (max_r * 0.35)) * 0.8)
			elif mode == "ice":
				var hex := absf(sin(a * 3.0))
				if r < max_r and hex < 0.12:
					alpha = 0.92
				if r < max_r:
					alpha = maxf(alpha, (1.0 - r / max_r) * 0.42)
			elif mode == "air":
				if absf(r - max_r * 0.86) < 2.2 or absf(r - max_r * 0.56) < 1.5:
					alpha = 0.95
				if r < max_r * 0.9 and absf(sin(a * 4.0)) < 0.1:
					alpha = maxf(alpha, 0.5)
			if alpha > 0.01:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _make_slash_tex(mode: String) -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(sz):
		for x in range(sz):
			var dx := float(x) - 32.0; var dy := float(y) - 32.0
			var r := sqrt(dx * dx + dy * dy)
			var a := atan2(dy, dx)
			var col := Color(0, 0, 0, 0)
			if mode == "arc":
				var cx := float(x) - 26.0
				var rr := sqrt(cx * cx + dy * dy)
				var aa := atan2(dy, cx)
				if aa > -1.48 and aa < 1.48 and rr >= 15.0 and rr <= 31.0:
					var taper := 1.0 - absf(aa) / 1.5
					var th := 2.0 + taper * 10.0
					var d := absf(rr - 24.5)
					if d <= th * 0.5:
						col = Color(1, 1, 1, 1.0 if d <= th * 0.2 else 0.72)
			elif mode == "claw":
				for cl in [-1, 0, 1]:
					var t := (float(x) - 8.0) / 48.0
					if t >= 0.0 and t <= 1.0:
						var cy := 32.0 + float(cl) * 13.0 - sin(t * PI) * 9.0
						if absf(float(y) - cy) < 1.5 + sin(t * PI) * 2.5:
							col = Color(1, 1, 1, 0.95)
			elif mode == "star":
				var outer := 16.0 + absf(cos(a * 4.0)) * 14.0
				if r <= outer and r >= outer - 4.5:
					col = Color(1, 1, 1, 0.95)
				elif absf(r - 11.0) < 2.2:
					col = Color(1, 1, 1, 0.8)
			elif mode == "flame":
				var outer := 14.0 + (0.5 + 0.5 * sin(a * 5.0 + r * 0.35)) * 16.0
				if a > -1.35 and a < 1.35 and r > 8.0 and r < outer:
					col = Color(1, 1, 1, 0.85)
			elif mode == "frost":
				var outer := 18.0 + absf(cos(a * 3.0)) * 12.0
				if r <= outer and (absf(r - outer) < 3.0 or absf(sin(a * 3.0)) < 0.14):
					col = Color(1, 1, 1, 0.95)
			elif mode == "rift":
				var zig := sin(float(y) * 0.38) * 5.0
				var dist := absf(float(x) - 32.0 - zig)
				var env := sin(clampf(float(y) / 64.0, 0.0, 1.0) * PI)
				if dist < 1.5 + env * 5.0:
					col = Color(1, 1, 1, 1.0 if dist < 2.0 else 0.55)
			if col.a > 0.01:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _build_projectile_textures() -> void:
	for el in XianxiaData.ELEMENT_ORDER:
		var col := Color(XianxiaData.ELEMENTS[el]["color"])
		orb_textures[el] = _make_orb_tex(col)
		sword_textures[el] = _make_sword_tex(col)
	orb_textures["xp"] = _make_orb_tex(Color("#a3ff57"))
	orb_textures["bac"] = _make_orb_tex(Color("#e2e8f0"))
	orb_textures["stone"] = _make_orb_tex(Color("#ffd166"))
	orb_textures["soul"] = _make_orb_tex(Color("#d28aff"))
	orb_textures["hp"] = _make_orb_tex(Color("#ff4d6d"))
	for sid in XianxiaData.SECT_ORDER:
		sect_orbital_textures[sid] = _make_orb_tex(Color(XianxiaData.SECTS[sid]["color"]))

func _make_orb_tex(col: Color) -> ImageTexture:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(24):
		for x in range(24):
			var r := Vector2(x - 11.5, y - 11.5).length()
			if r < 10.5:
				var f := 1.0 - r / 10.5
				var c := col.lerp(Color(1, 1, 1, 1), clampf((f - 0.55) * 2.2, 0.0, 1.0))
				c.a = clampf(f * 1.4, 0.0, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _make_sword_tex(col: Color) -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 14, 3, 4, 20, col)
	_fill_rect(img, 15, 4, 2, 18, Color("#ffffff"))
	_fill_rect(img, 10, 22, 12, 3, Color("#ffd166"))
	_fill_rect(img, 15, 25, 2, 5, Color("#4a3328"))
	return ImageTexture.create_from_image(img)
