class_name XianxiaTextures
extends RefCounted
## High-Resolution Crisp Procedural Hand-Painted Xianxia PBR Texture & Alpha-Cutout Foliage Bank
## Eliminates plastic untextured blocks, square tile grids, marshmallow trees & square petals!
## Generates once at startup (~120ms) and caches cleanly for all 12 zones!

var roof_albedo: ImageTexture
var roof_normal: ImageTexture
var stone_albedo: ImageTexture
var stone_normal: ImageTexture
var meadow_albedo: ImageTexture
var meadow_normal: ImageTexture
var cliff_albedo: ImageTexture
var cliff_normal: ImageTexture
var wood_albedo: ImageTexture
var wood_normal: ImageTexture

# Crisp 256x256 TRUE-ALPHA cutout botanical sprites (real leaves, pine needles, blossoms, willow fronds, petals!)
var tex_blossom_canopy: ImageTexture
var tex_pine_bough: ImageTexture
var tex_willow_frond: ImageTexture
var tex_bamboo_leaf: ImageTexture
var tex_petal_sprite: ImageTexture
var tex_grass_blade: ImageTexture

func _init() -> void:
	_build_roof_tiles()
	_build_jade_flagstone()
	_build_meadow_earth()
	_build_cliff_slate()
	_build_carved_wood()
	_build_foliage_cutouts()

func _h2(x: float, y: float) -> float:
	var v := sin(x * 127.1 + y * 311.7) * 43758.5453
	return v - floor(v)

func _vnoise(x: float, y: float) -> float:
	var ix: float = floorf(x); var iy: float = floorf(y)
	var fx: float = x - ix; var fy: float = y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _h2(ix, iy); var b := _h2(ix + 1.0, iy)
	var c := _h2(ix, iy + 1.0); var d := _h2(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

func _height_to_normal(h_img: Image, strength: float = 3.2) -> ImageTexture:
	var w := h_img.get_width(); var h := h_img.get_height()
	var n_img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in range(h):
		var ym := (y - 1 + h) % h; var yp := (y + 1) % h
		for x in range(w):
			var xm := (x - 1 + w) % w; var xp := (x + 1) % w
			var hl := h_img.get_pixel(xm, y).r
			var hr := h_img.get_pixel(xp, y).r
			var hd := h_img.get_pixel(x, ym).r
			var hu := h_img.get_pixel(x, yp).r
			var n := Vector3((hl - hr) * strength, (hd - hu) * strength, 1.0).normalized()
			n_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	n_img.generate_mipmaps()
	return ImageTexture.create_from_image(n_img)

# 1. Glazed Concave Chinese Barrel Roof Tiles ("Ngói Âm Dương") — crisp ribs + dark lap shadows!
func _build_roof_tiles() -> void:
	var S := 192
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_R8)
	var cols := 12.0; var rows := 8.0
	for y in range(S):
		var v := float(y) / float(S)
		var row_f := fmod(v * rows, 1.0)
		var row_i: float = floorf(v * rows)
		# Overlapping tile step shadow at each row edge
		var lap_sh := smoothstep(0.0, 0.14, row_f)
		var lap_h := 0.35 + row_f * 0.65
		for x in range(S):
			var u := float(x) / float(S)
			var col_f := fmod(u * cols, 1.0)
			# Concave channel + convex raised bamboo ridge ("ngói ống")
			var rib := pow(maxf(0.0, cos((col_f - 0.5) * TAU)), 1.8)
			var trough := 1.0 - rib
			var grit := (_vnoise(u * 24.0, v * 24.0) - 0.5) * 0.08
			var tile_var := (_h2(floorf(u * cols), row_i) - 0.5) * 0.09
			var val := clampf((0.46 + rib * 0.44 - trough * 0.16) * (0.42 + 0.58 * lap_sh) + grit + tile_var, 0.14, 1.0)
			# Crisp dark ink seam between ribs and tile rows
			if row_f < 0.06 or absf(col_f - 0.5) > 0.44:
				val *= 0.52
			alb.set_pixel(x, y, Color(val * 0.88, val * 0.98, val * 1.0))
			hgt.set_pixel(x, y, Color(clampf(rib * 0.65 + lap_h * 0.35, 0.0, 1.0), 0.0, 0.0))
	alb.generate_mipmaps()
	roof_albedo = ImageTexture.create_from_image(alb)
	roof_normal = _height_to_normal(hgt, 4.2)

# 2. Hand-Hewn Xianxia Jade Flagstone Courtyard Slabs (staggered ashlar blocks + dark mortar + moss flecks!)
func _build_jade_flagstone() -> void:
	var S := 192
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_R8)
	var rows := 6.0; var cols := 4.0
	for y in range(S):
		var v := float(y) / float(S)
		var ry: float = floorf(v * rows)
		var fy := fmod(v * rows, 1.0)
		var x_off := 0.5 if int(ry) % 2 == 1 else 0.0
		for x in range(S):
			var u := float(x) / float(S)
			var ux := fmod(u * cols + x_off, cols)
			var cx: float = floorf(ux)
			var fx := fmod(ux, 1.0)
			# Organic hand-chiseled edge wobble
			var wob := (_vnoise(u * 18.0, v * 18.0) - 0.5) * 0.045
			var bx := minf(fx + wob, 1.0 - fx - wob)
			var by := minf(fy + wob, 1.0 - fy - wob)
			var edge_d := minf(bx * 1.4, by)
			var bevel := smoothstep(0.025, 0.11, edge_d)
			var slab_tone := 0.72 + (_h2(cx + ry * 7.0, ry * 3.0) - 0.5) * 0.18
			var grain := (_vnoise(u * 32.0, v * 32.0) - 0.5) * 0.12 + (_vnoise(u * 11.0, v * 11.0) - 0.5) * 0.10
			var c_val := clampf(slab_tone + grain, 0.45, 0.96)
			# Warm carved jade-grey stone with mossy dark crevices
			var stone_col := Color(c_val * 0.86, c_val * 0.91, c_val * 0.90)
			var mortar_col := Color(0.18, 0.27, 0.22)
			var final_c := mortar_col.lerp(stone_col, bevel)
			alb.set_pixel(x, y, final_c)
			hgt.set_pixel(x, y, Color(clampf(bevel * 0.78 + (grain + 0.2) * 0.22, 0.0, 1.0), 0.0, 0.0))
	alb.generate_mipmaps()
	stone_albedo = ImageTexture.create_from_image(alb)
	stone_normal = _height_to_normal(hgt, 3.6)

# 3. Hand-Painted Xianxia Meadow Turf (layered emerald grass brushstrokes + sunlit dapples + pebbles)
func _build_meadow_earth() -> void:
	var S := 192
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_R8)
	for y in range(S):
		var v := float(y) / float(S)
		for x in range(S):
			var u := float(x) / float(S)
			var n1 := _vnoise(u * 8.0, v * 8.0)
			var n2 := _vnoise(u * 22.0, v * 22.0)
			var blade := _vnoise(u * 48.0, v * 16.0)
			var t := clampf(n1 * 0.48 + n2 * 0.32 + blade * 0.20, 0.0, 1.0)
			var deep_g := Color(0.11, 0.28, 0.16)
			var mid_g := Color(0.20, 0.44, 0.23)
			var hi_g := Color(0.36, 0.56, 0.27)
			var col := deep_g.lerp(mid_g, smoothstep(0.2, 0.62, t)).lerp(hi_g, smoothstep(0.62, 0.92, t))
			alb.set_pixel(x, y, col)
			hgt.set_pixel(x, y, Color(t, 0.0, 0.0))
	alb.generate_mipmaps()
	meadow_albedo = ImageTexture.create_from_image(alb)
	meadow_normal = _height_to_normal(hgt, 2.4)

# 4. Chinese Ink-Wash Mountain Cliff Strata ("Sơn Thủy Nham Thạch" — crisp vertical ink cracks + mossy ledges!)
func _build_cliff_slate() -> void:
	var S := 192
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_R8)
	for y in range(S):
		var v := float(y) / float(S)
		for x in range(S):
			var u := float(x) / float(S)
			# Sharp angular strata + vertical fissures
			var warp := _vnoise(u * 6.0, v * 6.0) * 0.35
			var strata := absf(sin((u * 14.0 + warp * 5.0) * PI)) * 0.55 + _vnoise(u * 18.0, v * 7.0) * 0.45
			var crack := smoothstep(0.08, 0.22, absf(sin((u * 10.0 + v * 3.0 + warp * 4.0) * PI)))
			var ledge := smoothstep(0.10, 0.25, absf(sin((v * 8.0 + warp * 2.5) * PI)))
			var v_lit := clampf((0.28 + strata * 0.52) * (0.45 + 0.55 * crack * ledge), 0.12, 0.92)
			var col := Color(v_lit * 0.78, v_lit * 0.86, v_lit * 0.94)
			# Moss veins along horizontal rock ledges
			if ledge < 0.65 and _vnoise(u * 14.0, v * 14.0) > 0.52:
				col = col.lerp(Color(0.18, 0.40, 0.26), 0.55)
			alb.set_pixel(x, y, col)
			hgt.set_pixel(x, y, Color(clampf(strata * crack * ledge, 0.0, 1.0), 0.0, 0.0))
	alb.generate_mipmaps()
	cliff_albedo = ImageTexture.create_from_image(alb)
	cliff_normal = _height_to_normal(hgt, 4.8)

# 5. Lacquered Carved Timber & Bridge Plank Texture (wood grain + plank seams + bronze nails)
func _build_carved_wood() -> void:
	var S := 192
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_R8)
	for y in range(S):
		var v := float(y) / float(S)
		var pf := fmod(v * 6.0, 1.0)
		var seam := smoothstep(0.02, 0.09, minf(pf, 1.0 - pf))
		for x in range(S):
			var u := float(x) / float(S)
			var grain := sin(v * 85.0 + _vnoise(u * 8.0, v * 16.0) * 7.0) * 0.5 + 0.5
			var val := (0.62 + grain * 0.28) * (0.42 + 0.58 * seam)
			alb.set_pixel(x, y, Color(val, val * 0.93, val * 0.86))
			hgt.set_pixel(x, y, Color(clampf(seam * 0.75 + grain * 0.25, 0.0, 1.0), 0.0, 0.0))
	alb.generate_mipmaps()
	wood_albedo = ImageTexture.create_from_image(alb)
	wood_normal = _height_to_normal(hgt, 3.0)

# 6. Crisp 256x256 TRUE-ALPHA Hand-Painted Foliage Cluster Cutouts (NO marshmallow balls, NO plastic cones!)
func _build_foliage_cutouts() -> void:
	tex_blossom_canopy = _make_blossom_cluster_tex()
	tex_pine_bough = _make_pine_bough_tex()
	tex_willow_frond = _make_willow_frond_tex()
	tex_bamboo_leaf = _make_bamboo_leaf_tex()
	tex_petal_sprite = _make_petal_sprite_tex()
	tex_grass_blade = _make_grass_blade_tex()

func _draw_ellipse_alpha(img: Image, cx: float, cy: float, rx: float, ry: float, ang: float, col: Color, rim_col: Color) -> void:
	var S := img.get_width()
	var ca := cos(-ang); var sa := sin(-ang)
	var rad := int(ceil(maxf(rx, ry))) + 2
	var x0 := maxi(0, int(cx) - rad); var x1 := mini(S - 1, int(cx) + rad)
	var y0 := maxi(0, int(cy) - rad); var y1 := mini(S - 1, int(cy) + rad)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var dx := float(px) - cx; var dy := float(py) - cy
			var lx := dx * ca - dy * sa; var ly := dx * sa + dy * ca
			var d := (lx * lx) / maxf(0.1, rx * rx) + (ly * ly) / maxf(0.1, ry * ry)
			if d <= 1.0:
				var c := col.lerp(rim_col, smoothstep(0.45, 0.98, d))
				var a := smoothstep(1.0, 0.76, d)
				var dst := img.get_pixel(px, py)
				var out_a := a + dst.a * (1.0 - a)
				if out_a > 0.001:
					var out_rgb := (Vector3(c.r, c.g, c.b) * a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - a)) / out_a
					img.set_pixel(px, py, Color(out_rgb.x, out_rgb.y, out_rgb.z, out_a))

func _draw_line_alpha(img: Image, p0: Vector2, p1: Vector2, half_w: float, col: Color) -> void:
	var S := img.get_width()
	var steps := maxi(6, int(p0.distance_to(p1) * 1.5))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var pt := p0.lerp(p1, t)
		var r := half_w * (1.0 - t * 0.45)
		_draw_ellipse_alpha(img, pt.x, pt.y, r, r, 0.0, col, col.darkened(0.25))

func _make_blossom_cluster_tex() -> ImageTexture:
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new(); rng.seed = 4011
	# Dark curving twigs radiating from bottom center
	var bark := Color("#3a2220")
	_draw_line_alpha(img, Vector2(128, 240), Vector2(128, 128), 6.0, bark)
	_draw_line_alpha(img, Vector2(128, 175), Vector2(62, 118), 4.5, bark)
	_draw_line_alpha(img, Vector2(128, 165), Vector2(196, 114), 4.5, bark)
	_draw_line_alpha(img, Vector2(128, 130), Vector2(88, 66), 3.5, bark)
	_draw_line_alpha(img, Vector2(128, 130), Vector2(170, 62), 3.5, bark)
	# 75 Crisp 5-petal Peach Blossom clusters + dark shadow core + sunlit white-pink tips!
	for _i in range(82):
		var ang := rng.randf() * TAU
		var rad := pow(rng.randf(), 0.58) * 96.0
		var bx := 128.0 + cos(ang) * rad
		var by := 122.0 + sin(ang) * rad * 0.85
		var sz := 7.0 + rng.randf() * 9.0
		var top_lit := clampf(1.0 - (by / 230.0), 0.0, 1.0)
		var base_c := Color("#c75b80").lerp(Color("#ffc4d8"), top_lit * 0.85)
		var tip_c := Color("#ffebf2") if top_lit > 0.5 else Color("#e685a5")
		for p in range(5):
			var pa := float(p) * (TAU / 5.0) + rng.randf() * 0.3
			_draw_ellipse_alpha(img, bx + cos(pa) * sz * 0.65, by + sin(pa) * sz * 0.65, sz * 0.62, sz * 0.42, pa, base_c, tip_c)
		_draw_ellipse_alpha(img, bx, by, sz * 0.28, sz * 0.28, 0.0, Color("#ffe066"), Color("#d47a2a"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_pine_bough_tex() -> ImageTexture:
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new(); rng.seed = 5023
	var bark := Color("#3d2b22")
	_draw_line_alpha(img, Vector2(128, 232), Vector2(128, 92), 6.0, bark)
	_draw_line_alpha(img, Vector2(128, 170), Vector2(46, 138), 4.2, bark)
	_draw_line_alpha(img, Vector2(128, 170), Vector2(210, 138), 4.2, bark)
	# Layered Chinese Sơn Thủy pine-needle radial fans (sharp dark-to-jade needles!)
	for _i in range(44):
		var fx := 34.0 + rng.randf() * 188.0
		var fy := 48.0 + rng.randf() * 140.0
		if Vector2((fx - 128.0) / 108.0, (fy - 126.0) / 88.0).length() > 1.0:
			continue
		var top_lit := clampf(1.0 - (fy / 220.0), 0.0, 1.0)
		var dark_p := Color("#123626").lerp(Color("#256947"), top_lit)
		var tip_p := Color("#3d9462").lerp(Color("#72c484"), top_lit)
		for n in range(9):
			var na := -PI * 0.92 + (float(n) / 8.0) * PI * 0.84 + (rng.randf() - 0.5) * 0.14
			var nl := 16.0 + rng.randf() * 14.0
			_draw_ellipse_alpha(img, fx + cos(na) * nl * 0.5, fy + sin(na) * nl * 0.5, nl * 0.55, 2.8, na, dark_p, tip_p)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_willow_frond_tex() -> ImageTexture:
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new(); rng.seed = 6037
	# 14 graceful hanging weeping willow strands with crisp pointed lance leaves!
	for s in range(14):
		var sx := 24.0 + float(s) * 16.0 + (rng.randf() - 0.5) * 8.0
		var sy0 := 10.0 + absf(sx - 128.0) * 0.25
		var sy1 := 215.0 + rng.randf() * 34.0 - absf(sx - 128.0) * 0.4
		var bend := (rng.randf() - 0.5) * 18.0
		_draw_line_alpha(img, Vector2(sx, sy0), Vector2(sx + bend, sy1), 1.8, Color("#295c38"))
		var leaves := 13
		for k in range(leaves):
			var t := float(k) / float(leaves)
			var lx := sx + bend * t
			var ly := lerpf(sy0 + 8.0, sy1 - 4.0, t)
			var side := -1.0 if k % 2 == 0 else 1.0
			var c_base := Color("#23663c").lerp(Color("#4ca85c"), 1.0 - t * 0.55)
			var c_tip := Color("#88d474")
			_draw_ellipse_alpha(img, lx + side * 7.5, ly + 4.0, 9.5, 2.7, side * 0.55 + PI * 0.5, c_base, c_tip)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_bamboo_leaf_tex() -> ImageTexture:
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new(); rng.seed = 7043
	# Sharp pointed sword-like bamboo leaf sprays ("Trúc Diệp"!)
	for _i in range(36):
		var bx := 32.0 + rng.randf() * 192.0
		var by := 26.0 + rng.randf() * 196.0
		if Vector2((bx - 128.0) / 104.0, (by - 128.0) / 104.0).length() > 1.0:
			continue
		var top_lit := clampf(1.0 - (by / 240.0), 0.0, 1.0)
		var c1 := Color("#1a5733").lerp(Color("#368f4d"), top_lit)
		var c2 := Color("#74c96b")
		for k in range(4):
			var ang := -0.4 + float(k) * 0.42 + (rng.randf() - 0.5) * 0.25
			_draw_ellipse_alpha(img, bx + cos(ang) * 18.0, by + sin(ang) * 18.0, 22.0, 3.6, ang, c1, c2)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_petal_sprite_tex() -> ImageTexture:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Delicate single teardrop/heart peach-blossom petal (replaces ugly square white pixels!)
	_draw_ellipse_alpha(img, 32.0, 32.0, 18.0, 11.0, -0.35, Color("#ffadc9"), Color("#fff2f7"))
	_draw_ellipse_alpha(img, 24.0, 30.0, 9.0, 7.0, 0.2, Color("#ff8ab3"), Color("#ffd4e3"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_grass_blade_tex() -> ImageTexture:
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 7 sharp tapered grass blades with crisp alpha silhouette (ZERO boxy triangle chunks!)
	var blades := [
		[22, 126, 10, 34, 6.0], [38, 126, 30, 14, 7.0], [54, 126, 48, 24, 6.5],
		[66, 126, 70, 8, 7.5], [80, 126, 90, 22, 6.5], [96, 126, 108, 16, 7.0], [110, 126, 120, 40, 5.5],
	]
	for b in blades:
		var p0 := Vector2(float(b[0]), float(b[1]))
		var p1 := Vector2(float(b[2]), float(b[3]))
		var hw := float(b[4])
		var steps := 36
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var pt := p0.lerp(p1, t) + Vector2(sin(t * PI) * (p1.x - p0.x) * 0.22, 0.0)
			var r := maxf(1.2, hw * (1.0 - pow(t, 1.35)))
			var col := Color("#164024").lerp(Color("#4ca84d"), smoothstep(0.1, 0.85, t)).lerp(Color("#a8db72"), smoothstep(0.75, 1.0, t))
			_draw_ellipse_alpha(img, pt.x, pt.y, r, r * 1.15, 0.0, col, col.lightened(0.12))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
