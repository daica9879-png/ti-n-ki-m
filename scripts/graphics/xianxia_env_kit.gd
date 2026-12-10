class_name XianxiaEnvKit
extends RefCounted
## Reusable, Palette-Driven Xianxia Environment & Architecture Builder (V2 — Zero Boxy Slabs, Zero Blurry Blobs!)
## Features:
## - Continuous 1-draw-call sculpted terrain with sunken 3D riverbed & organic curved shorelines (ZERO square tile grid!)
## - 256px hand-painted PBR+Normal textures (barrel roof tiles, jade flagstones, ink-wash cliffs, carved timber)
## - Parametric sweeping concave upturned-eave Xianxia pagoda roofs & 12-segment stone arch bridges with balusters
## - Branching dark-bark trees + crisp alpha-cutout painted leaf/blossom canopies (AND auto hot-swap for user `.fbx` slots!)

const CUSTOM_ENV_DIR := "res://assets/models/env/"

const BIOME_THEMES := {
	"jade": {
		"cliff": Color("#465969"), "cliff_moss": Color("#2d6346"), "stone": Color("#9ba8ad"),
		"roof": Color("#1d4a54"), "roof_trim": Color("#e8c166"), "pillar_red": Color("#8f262a"),
		"meadow_tint": Color("#9dc999"), "stone_tint": Color("#b8c2c4"), "shore_col": Color("#475c50"),
		"pine": Color("#2d754d"), "willow": Color("#458c56"), "blossom": Color("#f5a6c0"),
		"bamboo": Color("#3f9454"), "bush": Color("#2b7044"), "flower_a": Color("#f79ec0"), "flower_b": Color("#f7d674"),
		"grass_base": Vector3(0.08, 0.28, 0.14), "grass_mid": Vector3(0.20, 0.52, 0.26), "grass_tip": Vector3(0.48, 0.76, 0.36),
		"water_shallow": Vector3(0.10, 0.62, 0.66), "water_deep": Vector3(0.02, 0.16, 0.28),
		"water_sky": Vector3(0.72, 0.88, 0.96), "water_horizon": Vector3(1.0, 0.86, 0.68),
		"ward_col": Color("#56e0d4"), "lantern_col": Color("#ffcf70"), "cloud_col": Color("#d8ecf5"),
		"has_lotus": true, "has_blossom": true, "tint_leaves": 0.0,
	},
	"blood": {
		"cliff": Color("#45222b"), "cliff_moss": Color("#631c2a"), "stone": Color("#694f56"),
		"roof": Color("#33151f"), "roof_trim": Color("#ff5a7a"), "pillar_red": Color("#70141f"),
		"meadow_tint": Color("#663038"), "stone_tint": Color("#785e64"), "shore_col": Color("#471b22"),
		"pine": Color("#5c242c"), "willow": Color("#69262e"), "blossom": Color("#d63354"),
		"bamboo": Color("#59232c"), "bush": Color("#57202b"), "flower_a": Color("#ff3864"), "flower_b": Color("#ff9f1c"),
		"grass_base": Vector3(0.22, 0.08, 0.10), "grass_mid": Vector3(0.42, 0.14, 0.18), "grass_tip": Vector3(0.68, 0.24, 0.28),
		"water_shallow": Vector3(0.55, 0.08, 0.14), "water_deep": Vector3(0.18, 0.02, 0.04),
		"water_sky": Vector3(0.55, 0.22, 0.30), "water_horizon": Vector3(0.95, 0.42, 0.45),
		"ward_col": Color("#ff3864"), "lantern_col": Color("#ff5a7a"), "cloud_col": Color("#5c1c28"),
		"has_lotus": false, "has_blossom": false, "tint_leaves": 0.72,
	},
	"snow": {
		"cliff": Color("#5a738c"), "cliff_moss": Color("#9ec8e0"), "stone": Color("#8ca8bf"),
		"roof": Color("#1d3e5e"), "roof_trim": Color("#7ceeff"), "pillar_red": Color("#2d4e78"),
		"meadow_tint": Color("#8cb5d4"), "stone_tint": Color("#9db4c9"), "shore_col": Color("#5a7c99"),
		"pine": Color("#8cc7e0"), "willow": Color("#a2dcf2"), "blossom": Color("#c8f4ff"),
		"bamboo": Color("#7cb8d4"), "bush": Color("#88c2de"), "flower_a": Color("#7ceeff"), "flower_b": Color("#e0f4ff"),
		"grass_base": Vector3(0.26, 0.42, 0.56), "grass_mid": Vector3(0.46, 0.66, 0.80), "grass_tip": Vector3(0.72, 0.88, 0.96),
		"water_shallow": Vector3(0.20, 0.72, 0.88), "water_deep": Vector3(0.05, 0.22, 0.40),
		"water_sky": Vector3(0.70, 0.86, 0.96), "water_horizon": Vector3(0.86, 0.94, 1.0),
		"ward_col": Color("#63e6ff"), "lantern_col": Color("#7ceeff"), "cloud_col": Color("#c8e4f5"),
		"has_lotus": false, "has_blossom": true, "tint_leaves": 0.65,
	},
	"swamp": {
		"cliff": Color("#2f473d"), "cliff_moss": Color("#2c6e4a"), "stone": Color("#566e62"),
		"roof": Color("#1c382d"), "roof_trim": Color("#52f29c"), "pillar_red": Color("#3a4f3c"),
		"meadow_tint": Color("#467358"), "stone_tint": Color("#6a8074"), "shore_col": Color("#2b4739"),
		"pine": Color("#26593f"), "willow": Color("#2e704c"), "blossom": Color("#5ef2a5"),
		"bamboo": Color("#388c56"), "bush": Color("#2b6644"), "flower_a": Color("#52f29c"), "flower_b": Color("#d28aff"),
		"grass_base": Vector3(0.08, 0.22, 0.14), "grass_mid": Vector3(0.18, 0.44, 0.28), "grass_tip": Vector3(0.36, 0.70, 0.42),
		"water_shallow": Vector3(0.14, 0.54, 0.42), "water_deep": Vector3(0.04, 0.18, 0.14),
		"water_sky": Vector3(0.45, 0.72, 0.62), "water_horizon": Vector3(0.68, 0.90, 0.76),
		"ward_col": Color("#45f0a2"), "lantern_col": Color("#52f29c"), "cloud_col": Color("#4a7a64"),
		"has_lotus": true, "has_blossom": false, "tint_leaves": 0.35,
	},
	"lava": {
		"cliff": Color("#422822"), "cliff_moss": Color("#6e301a"), "stone": Color("#5c4239"),
		"roof": Color("#331a14"), "roof_trim": Color("#ff9f1c"), "pillar_red": Color("#822516"),
		"meadow_tint": Color("#613626"), "stone_tint": Color("#6e5348"), "shore_col": Color("#4a2016"),
		"pine": Color("#572c20"), "willow": Color("#663222"), "blossom": Color("#ff6b2b"),
		"bamboo": Color("#592c1e"), "bush": Color("#59281c"), "flower_a": Color("#ff6b2b"), "flower_b": Color("#ffe066"),
		"grass_base": Vector3(0.22, 0.10, 0.06), "grass_mid": Vector3(0.42, 0.18, 0.09), "grass_tip": Vector3(0.76, 0.38, 0.14),
		"water_shallow": Vector3(0.95, 0.38, 0.08), "water_deep": Vector3(0.36, 0.06, 0.02),
		"water_sky": Vector3(0.75, 0.32, 0.18), "water_horizon": Vector3(1.0, 0.62, 0.25),
		"ward_col": Color("#ff6b2b"), "lantern_col": Color("#ff9f1c"), "cloud_col": Color("#692a18"),
		"has_lotus": false, "has_blossom": false, "tint_leaves": 0.78,
	},
	"thunder": {
		"cliff": Color("#352c54"), "cliff_moss": Color("#543a85"), "stone": Color("#63598a"),
		"roof": Color("#231b42"), "roof_trim": Color("#d28aff"), "pillar_red": Color("#432975"),
		"meadow_tint": Color("#524278"), "stone_tint": Color("#756c99"), "shore_col": Color("#352a54"),
		"pine": Color("#473478"), "willow": Color("#594091"), "blossom": Color("#c77dff"),
		"bamboo": Color("#4c3882"), "bush": Color("#412f6e"), "flower_a": Color("#d28aff"), "flower_b": Color("#63e6ff"),
		"grass_base": Vector3(0.14, 0.10, 0.28), "grass_mid": Vector3(0.28, 0.22, 0.54), "grass_tip": Vector3(0.58, 0.46, 0.90),
		"water_shallow": Vector3(0.36, 0.28, 0.82), "water_deep": Vector3(0.08, 0.06, 0.26),
		"water_sky": Vector3(0.55, 0.48, 0.85), "water_horizon": Vector3(0.82, 0.66, 0.98),
		"ward_col": Color("#c77dff"), "lantern_col": Color("#d28aff"), "cloud_col": Color("#49387a"),
		"has_lotus": false, "has_blossom": true, "tint_leaves": 0.72,
	},
	"void": {
		"cliff": Color("#2c2242"), "cliff_moss": Color("#4e3178"), "stone": Color("#584c78"),
		"roof": Color("#1d1633"), "roof_trim": Color("#c77dff"), "pillar_red": Color("#3f2461"),
		"meadow_tint": Color("#423466"), "stone_tint": Color("#665a85"), "shore_col": Color("#2a2042"),
		"pine": Color("#3d2a63"), "willow": Color("#523680"), "blossom": Color("#d28aff"),
		"bamboo": Color("#453070"), "bush": Color("#37265c"), "flower_a": Color("#c77dff"), "flower_b": Color("#ff5a7a"),
		"grass_base": Vector3(0.12, 0.08, 0.22), "grass_mid": Vector3(0.24, 0.18, 0.44), "grass_tip": Vector3(0.54, 0.38, 0.82),
		"water_shallow": Vector3(0.34, 0.18, 0.68), "water_deep": Vector3(0.08, 0.04, 0.20),
		"water_sky": Vector3(0.48, 0.34, 0.76), "water_horizon": Vector3(0.82, 0.52, 0.90),
		"ward_col": Color("#c77dff"), "lantern_col": Color("#d28aff"), "cloud_col": Color("#3a2b5e"),
		"has_lotus": false, "has_blossom": false, "tint_leaves": 0.76,
	},
	"desert": {
		"cliff": Color("#7a5534"), "cliff_moss": Color("#946a3f"), "stone": Color("#a8865e"),
		"roof": Color("#52321b"), "roof_trim": Color("#ffbe0b"), "pillar_red": Color("#853c20"),
		"meadow_tint": Color("#a68453"), "stone_tint": Color("#b59872"), "shore_col": Color("#755230"),
		"pine": Color("#78612c"), "willow": Color("#876c34"), "blossom": Color("#ffd166"),
		"bamboo": Color("#7d6530"), "bush": Color("#755c2c"), "flower_a": Color("#ffbe0b"), "flower_b": Color("#ff8c42"),
		"grass_base": Vector3(0.32, 0.22, 0.11), "grass_mid": Vector3(0.54, 0.40, 0.20), "grass_tip": Vector3(0.82, 0.68, 0.36),
		"water_shallow": Vector3(0.86, 0.42, 0.12), "water_deep": Vector3(0.32, 0.10, 0.04),
		"water_sky": Vector3(0.90, 0.72, 0.46), "water_horizon": Vector3(1.0, 0.84, 0.58),
		"ward_col": Color("#ffbe0b"), "lantern_col": Color("#ffd166"), "cloud_col": Color("#b88e5a"),
		"has_lotus": false, "has_blossom": false, "tint_leaves": 0.70,
	},
	"star": {
		"cliff": Color("#2a3b6b"), "cliff_moss": Color("#4162a1"), "stone": Color("#6982b8"),
		"roof": Color("#192954"), "roof_trim": Color("#63e6ff"), "pillar_red": Color("#2a4685"),
		"meadow_tint": Color("#3f598f"), "stone_tint": Color("#7890c4"), "shore_col": Color("#283c6b"),
		"pine": Color("#365994"), "willow": Color("#4775ba"), "blossom": Color("#8ce4ff"),
		"bamboo": Color("#3f69a8"), "bush": Color("#34568f"), "flower_a": Color("#63e6ff"), "flower_b": Color("#ffd166"),
		"grass_base": Vector3(0.10, 0.18, 0.34), "grass_mid": Vector3(0.22, 0.38, 0.66), "grass_tip": Vector3(0.48, 0.74, 0.98),
		"water_shallow": Vector3(0.22, 0.56, 0.95), "water_deep": Vector3(0.05, 0.14, 0.36),
		"water_sky": Vector3(0.52, 0.76, 0.98), "water_horizon": Vector3(0.80, 0.90, 1.0),
		"ward_col": Color("#63e6ff"), "lantern_col": Color("#8ce4ff"), "cloud_col": Color("#5c80c4"),
		"has_lotus": true, "has_blossom": true, "tint_leaves": 0.62,
	},
	"gold": {
		"cliff": Color("#735e33"), "cliff_moss": Color("#8f7a3f"), "stone": Color("#bfa873"),
		"roof": Color("#523217"), "roof_trim": Color("#ffe066"), "pillar_red": Color("#992828"),
		"meadow_tint": Color("#a89d58"), "stone_tint": Color("#c4b282"), "shore_col": Color("#6e5d32"),
		"pine": Color("#617d3a"), "willow": Color("#809940"), "blossom": Color("#ffe28a"),
		"bamboo": Color("#769642"), "bush": Color("#66853a"), "flower_a": Color("#ffe066"), "flower_b": Color("#ff9ebc"),
		"grass_base": Vector3(0.26, 0.28, 0.12), "grass_mid": Vector3(0.50, 0.52, 0.22), "grass_tip": Vector3(0.86, 0.80, 0.40),
		"water_shallow": Vector3(0.24, 0.72, 0.72), "water_deep": Vector3(0.06, 0.24, 0.32),
		"water_sky": Vector3(0.88, 0.84, 0.68), "water_horizon": Vector3(1.0, 0.92, 0.74),
		"ward_col": Color("#ffd166"), "lantern_col": Color("#ffe066"), "cloud_col": Color("#f5dfb0"),
		"has_lotus": true, "has_blossom": true, "tint_leaves": 0.45,
	},
}

var tex: XianxiaTextures = null
var _terrain_shader: Shader = null
var _foliage_shader: Shader = null
var _portal_vortex_shader: Shader = null
var _custom_slot_cache: Dictionary = {}

# Cached parametric curved architectural & botanical meshes (built once, reused across all 12 maps!)
var _roof_rect_cache: Dictionary = {}
var _roof_hex_cache: Dictionary = {}
var _trunk_gnarled_mesh: ArrayMesh = null
var _trunk_pine_mesh: ArrayMesh = null
var _trunk_willow_mesh: ArrayMesh = null
var _canopy_blossom_mesh: ArrayMesh = null
var _canopy_pine_mesh: ArrayMesh = null
var _canopy_willow_mesh: ArrayMesh = null
var _bamboo_stalk_mesh: ArrayMesh = null
var _bamboo_canopy_mesh: ArrayMesh = null
var _bush_card_mesh: ArrayMesh = null
var _flower_card_mesh: ArrayMesh = null
var _grass_card_mesh: ArrayMesh = null
var _reed_card_mesh: ArrayMesh = null
var _lotus_pad_mesh: ArrayMesh = null
var _lotus_bloom_mesh: ArrayMesh = null

func _ensure_resources() -> void:
	if tex == null:
		tex = XianxiaTextures.new()
	if _terrain_shader == null:
		_terrain_shader = load("res://shaders/terrain_xianxia.gdshader")
	if _foliage_shader == null:
		_foliage_shader = load("res://shaders/foliage_cutout.gdshader")
	if _portal_vortex_shader == null:
		_portal_vortex_shader = load("res://shaders/portal_vortex.gdshader")

func get_theme(palette: String) -> Dictionary:
	return BIOME_THEMES.get(palette, BIOME_THEMES["jade"])

# =========================================================================
# TEXTURED ARCHITECTURAL MATERIAL FACTORIES (CRISP BUMP/NORMAL, ZERO PLASTIC!)
# =========================================================================
func _make_roof_mat(theme: Dictionary) -> StandardMaterial3D:
	_ensure_resources()
	var m := StandardMaterial3D.new()
	m.albedo_color = (theme["roof"] as Color).lightened(0.28)
	m.albedo_texture = tex.roof_albedo
	m.normal_enabled = true
	m.normal_texture = tex.roof_normal
	m.normal_scale = 1.45
	m.roughness = 0.34
	m.metallic = 0.22
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _make_stone_mat(theme: Dictionary, brighten: float = 0.08) -> StandardMaterial3D:
	_ensure_resources()
	var m := StandardMaterial3D.new()
	m.albedo_color = (theme["stone"] as Color).lightened(brighten)
	m.albedo_texture = tex.stone_albedo
	m.normal_enabled = true
	m.normal_texture = tex.stone_normal
	m.normal_scale = 1.25
	m.roughness = 0.68
	m.metallic = 0.10
	return m

func _make_cliff_mat(theme: Dictionary) -> StandardMaterial3D:
	_ensure_resources()
	var m := StandardMaterial3D.new()
	m.albedo_color = (theme["cliff"] as Color).lightened(0.25)
	m.albedo_texture = tex.cliff_albedo
	m.normal_enabled = true
	m.normal_texture = tex.cliff_normal
	m.normal_scale = 1.65
	m.roughness = 0.82
	m.metallic = 0.06
	m.uv1_scale = Vector3(2.2, 2.2, 2.2)
	return m

func _make_wood_mat(col: Color) -> StandardMaterial3D:
	_ensure_resources()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex.wood_albedo
	m.normal_enabled = true
	m.normal_texture = tex.wood_normal
	m.normal_scale = 1.15
	m.roughness = 0.56
	m.metallic = 0.12
	return m

# =========================================================================
# 1. CONTINUOUS SCULPTED TERRAIN WITH SUNKEN 3D RIVERBED & ORGANIC SPLATMAP!
# =========================================================================
func build_sculpted_terrain(zone_root: Node3D, zmap: Dictionary, theme: Dictionary, renderer: WorldRenderer3D = null) -> ImageTexture:
	_ensure_resources()
	var W: int = int(zmap["width"])
	var H: int = int(zmap["height"])
	var tiles: Array = zmap["tiles"]

	# Build smooth blurred RGBA splat image (R=stone road, G=meadow, B=water/riverbed, A=cliff rim)
	var S: int = maxi(W, H) # 120..128 smooth splat mask (4x faster on 128x128 with identical bilinear curves!)
	var raw_r := PackedFloat32Array(); raw_r.resize(S * S)
	var raw_g := PackedFloat32Array(); raw_g.resize(S * S)
	var raw_b := PackedFloat32Array(); raw_b.resize(S * S)
	var raw_a := PackedFloat32Array(); raw_a.resize(S * S)

	for py in range(S):
		var ty: int = clampi(py, 0, H - 1)
		for px in range(S):
			var tx: int = clampi(px, 0, W - 1)
			var t: String = str(tiles[ty][tx])
			var idx: int = py * S + px
			if t == "water" or t == "lava" or t == "bridge":
				raw_b[idx] = 1.0
			elif t == "road" or t == "portal" or t == "shrine" or t == "forge" or t == "altar" or t == "trade_stall" or t == "lantern":
				raw_r[idx] = 1.0
			elif t == "wall_cliff":
				raw_a[idx] = 1.0
			else:
				raw_g[idx] = 1.0

	# 2-pass separable box blur (radius 1 on 128x128) turns EVERY 90-degree tile edge into graceful organic curves!
	var br := _blur_grid(raw_r, S, 1)
	var bg := _blur_grid(raw_g, S, 1)
	var bb := _blur_grid(raw_b, S, 1)
	var ba := _blur_grid(raw_a, S, 1)

	var splat_img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for py in range(S):
		for px in range(S):
			var idx: int = py * S + px
			splat_img.set_pixel(px, py, Color(br[idx], bg[idx], bb[idx], ba[idx]))
	var splat_tex := ImageTexture.create_from_image(splat_img)

	# Build single continuous sculpted heightfield mesh (1 draw call for entire 120..128 zone!)
	# River & Lotus Pond smoothly dip down to y = -0.64m to carve real 3D sunken riverbanks under mirror water!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := PackedFloat32Array()
	heights.resize((W + 1) * (H + 1))
	for vy in range(H + 1):
		for vx in range(W + 1):
			var sx: int = clampi(vx, 0, S - 1)
			var sy: int = clampi(vy, 0, S - 1)
			var idx: int = sy * S + sx
			var wb: float = bb[idx]
			var wa: float = ba[idx]
			var wr: float = br[idx]
			# Strictly non-negative gentle meadow rolling hills on dry land so water plane at y=-0.11 NEVER pokes puddles on grass!
			var roll := absf(sin(float(vx) * 0.24) * cos(float(vy) * 0.21)) * 0.16 * (1.0 - wr) * (1.0 - wb)
			var h: float = -wb * 0.64 + wa * 0.62 + roll
			heights[vy * (W + 1) + vx] = h

	for vy in range(H):
		for vx in range(W):
			var h00 := heights[vy * (W + 1) + vx]
			var h10 := heights[vy * (W + 1) + vx + 1]
			var h01 := heights[(vy + 1) * (W + 1) + vx]
			var h11 := heights[(vy + 1) * (W + 1) + vx + 1]
			var p00 := Vector3(float(vx), h00, float(vy))
			var p10 := Vector3(float(vx + 1), h10, float(vy))
			var p01 := Vector3(float(vx), h01, float(vy + 1))
			var p11 := Vector3(float(vx + 1), h11, float(vy + 1))
			var n0 := (p01 - p00).cross(p10 - p00).normalized()
			var n1 := (p10 - p11).cross(p01 - p11).normalized()
			st.set_normal(n0); st.set_uv(Vector2(float(vx) / float(W), float(vy) / float(H))); st.add_vertex(p00)
			st.set_normal(n0); st.set_uv(Vector2(float(vx + 1) / float(W), float(vy) / float(H))); st.add_vertex(p10)
			st.set_normal(n0); st.set_uv(Vector2(float(vx) / float(W), float(vy + 1) / float(H))); st.add_vertex(p01)
			st.set_normal(n1); st.set_uv(Vector2(float(vx + 1) / float(W), float(vy) / float(H))); st.add_vertex(p10)
			st.set_normal(n1); st.set_uv(Vector2(float(vx + 1) / float(W), float(vy + 1) / float(H))); st.add_vertex(p11)
			st.set_normal(n1); st.set_uv(Vector2(float(vx) / float(W), float(vy + 1) / float(H))); st.add_vertex(p01)

	var t_mesh := st.commit()
	var t_mat := ShaderMaterial.new()
	t_mat.shader = _terrain_shader
	t_mat.set_shader_parameter("u_splat_map", splat_tex)
	t_mat.set_shader_parameter("u_stone_alb", tex.stone_albedo)
	t_mat.set_shader_parameter("u_stone_nrm", tex.stone_normal)
	var pal_name: String = str(zmap["meta"]["terrain_palette"])
	var meadow_tex_use: Texture2D = renderer.tex_bank.world_textures["snow"] if (pal_name == "snow" and renderer != null) else tex.meadow_albedo
	t_mat.set_shader_parameter("u_meadow_alb", meadow_tex_use)
	t_mat.set_shader_parameter("u_meadow_nrm", tex.meadow_normal)
	t_mat.set_shader_parameter("u_cliff_alb", tex.cliff_albedo)
	t_mat.set_shader_parameter("u_cliff_nrm", tex.cliff_normal)
	t_mat.set_shader_parameter("u_meadow_tint", theme["meadow_tint"])
	t_mat.set_shader_parameter("u_stone_tint", theme["stone_tint"])
	t_mat.set_shader_parameter("u_cliff_tint", theme["cliff"])
	t_mat.set_shader_parameter("u_shore_color", theme["shore_col"])
	t_mat.set_shader_parameter("u_map_size", float(W))

	var t_mi := MeshInstance3D.new()
	t_mi.mesh = t_mesh
	t_mi.material_override = t_mat
	t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_root.add_child(t_mi)
	return splat_tex

func _blur_grid(src: PackedFloat32Array, S: int, rad: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array(); tmp.resize(S * S)
	var dst := PackedFloat32Array(); dst.resize(S * S)
	var span := float(rad * 2 + 1)
	for y in range(S):
		for x in range(S):
			var sum := 0.0
			for dx in range(-rad, rad + 1):
				sum += src[y * S + clampi(x + dx, 0, S - 1)]
			tmp[y * S + x] = sum / span
	for y in range(S):
		for x in range(S):
			var sum := 0.0
			for dy in range(-rad, rad + 1):
				sum += tmp[clampi(y + dy, 0, S - 1) * S + x]
			dst[y * S + x] = sum / span
	return dst

# =========================================================================
# HOT-SWAPPABLE CUSTOM .FBX / .GLB SLOT LOADER (assets/models/env/<slot>.fbx)
# =========================================================================
func get_custom_slot(slot: String) -> Variant:
	if _custom_slot_cache.has(slot):
		return _custom_slot_cache[slot]
	for ext in ["fbx", "glb", "gltf"]:
		var p := "%s%s.%s" % [CUSTOM_ENV_DIR, slot, ext]
		if ResourceLoader.exists(p):
			var sc = ResourceLoader.load(p)
			if sc is PackedScene:
				var info := _inspect_packed_scene(sc as PackedScene)
				_custom_slot_cache[slot] = info
				return info
	_custom_slot_cache[slot] = null
	return null

func _inspect_packed_scene(sc: PackedScene) -> Dictionary:
	var root := sc.instantiate() as Node3D
	var best_mi: MeshInstance3D = null
	var best_xf := Transform3D.IDENTITY
	var best_verts := 0
	var has_tex_mat := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			var vc := 0
			for si in range(mi.mesh.get_surface_count()):
				vc += mi.mesh.surface_get_array_len(si)
				var m := mi.mesh.surface_get_material(si)
				if m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null:
					has_tex_mat = true
			if vc > best_verts:
				best_verts = vc; best_mi = mi; best_xf = xf
		for ch in n.get_children():
			stack.append([ch, xf])
	var info := {"scene": sc, "mesh": null, "basis": Basis.IDENTITY, "min_y": 0.0, "center_x": 0.0, "center_z": 0.0, "size": Vector3.ONE, "has_mat": has_tex_mat}
	if best_mi != null:
		var aabb: AABB = best_mi.mesh.get_aabb()
		var rs := Transform3D(best_xf.basis, Vector3.ZERO)
		var mn := Vector3(1e9, 1e9, 1e9); var mx := Vector3(-1e9, -1e9, -1e9)
		for i in range(8):
			var c: Vector3 = rs * aabb.get_endpoint(i)
			mn = mn.min(c); mx = mx.max(c)
		info["mesh"] = best_mi.mesh; info["basis"] = best_xf.basis; info["min_y"] = mn.y
		info["center_x"] = (mn.x + mx.x) * 0.5; info["center_z"] = (mn.z + mx.z) * 0.5; info["size"] = mx - mn
	root.free()
	return info

func instantiate_custom_slot(slot: String, desired_h: float, renderer: WorldRenderer3D) -> Node3D:
	var info = get_custom_slot(slot)
	if info == null or not (info is Dictionary) or info["scene"] == null:
		return null
	var raw = (info["scene"] as PackedScene).instantiate()
	if not (raw is Node3D):
		return null
	return renderer._normalize_node3d_height(raw as Node3D, desired_h)

func add_instanced_slot(zone_root: Node3D, coords: Array, slot: String, fallback_submesh: String, fallback_mesh: Mesh, desired_h: float, mat: Material, renderer: WorldRenderer3D, y_offset: float = 0.0, cast_shadow: bool = false, scale_var: float = 0.26, rand_rot: bool = true) -> bool:
	if coords.is_empty():
		return false
	var cinfo = get_custom_slot(slot)
	if cinfo != null and cinfo is Dictionary and cinfo["mesh"] != null:
		var sz: Vector3 = cinfo["size"]
		var base_s := desired_h / maxf(0.01, sz.y)
		var use_mat: Material = null if bool(cinfo["has_mat"]) else mat
		_emit_multimesh_entry(zone_root, coords, cinfo["mesh"] as Mesh, cinfo["basis"] as Basis, float(cinfo["min_y"]), float(cinfo["center_x"]), float(cinfo["center_z"]), base_s, use_mat, y_offset, cast_shadow, scale_var, rand_rot)
		return true
	if fallback_submesh != "" and renderer._ensure_submesh(fallback_submesh):
		var d: Dictionary = renderer._fbx_submeshes[fallback_submesh]
		var sz: Vector3 = d["size"]
		var base_s := desired_h / maxf(0.01, sz.y)
		_emit_multimesh_entry(zone_root, coords, d["mesh"] as Mesh, d["basis"] as Basis, float(d["min_y"]), float(d["center_x"]), float(d["center_z"]), base_s, mat, y_offset, cast_shadow, scale_var, rand_rot)
		return true
	if fallback_mesh != null:
		var aabb := fallback_mesh.get_aabb()
		var base_s := desired_h / maxf(0.01, aabb.size.y)
		_emit_multimesh_entry(zone_root, coords, fallback_mesh, Basis.IDENTITY, aabb.position.y, aabb.get_center().x, aabb.get_center().z, base_s, mat, y_offset, cast_shadow, scale_var, rand_rot)
		return true
	return false

func _emit_multimesh_entry(zone_root: Node3D, coords: Array, mesh: Mesh, base_b: Basis, min_y: float, cx: float, cz: float, base_s: float, mat: Material, y_offset: float, cast_shadow: bool, scale_var: float, rand_rot: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = coords.size()
	for i in range(coords.size()):
		var item = coords[i]
		var wx: float = 0.0; var wz: float = 0.0; var extra_sc: float = 1.0; var fixed_yaw: float = -999.0
		if item is Vector2:
			wx = item.x + 0.5; wz = item.y + 0.5
		elif item is Dictionary:
			wx = float(item.get("x", 0.0)); wz = float(item.get("y", 0.0))
			extra_sc = float(item.get("s", 1.0)); fixed_yaw = float(item.get("rot", -999.0))
		var hval: float = sin(wx * 12.9898 + wz * 78.233) * 43758.5453
		var frac: float = hval - floor(hval)
		var sc: float = base_s * extra_sc * (1.0 - scale_var * 0.5 + frac * scale_var)
		var yaw_rot: float = fixed_yaw if fixed_yaw > -900.0 else (frac * TAU if rand_rot else 0.0)
		var local_xf := Transform3D(base_b.scaled(Vector3.ONE * sc), Vector3(-cx * sc, -min_y * sc, -cz * sc))
		var world_xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rot, 0.0)), Vector3(wx, y_offset, wz))
		mm.set_instance_transform(i, world_xf * local_xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_root.add_child(mmi)

# =========================================================================
# MASTER ZONE ENRICHMENT ENTRY POINT (REUSABLE ACROSS ALL 12 MAPS!)
# =========================================================================
func decorate_zone_3d(zone_root: Node3D, zmap: Dictionary, renderer: WorldRenderer3D, grass_shader: Shader) -> void:
	_ensure_resources()
	var meta: Dictionary = zmap["meta"]
	var pal: String = str(meta["terrain_palette"])
	var theme := get_theme(pal)
	var props: Dictionary = zmap.get("env_props", {})
	var is_low := GameState.graphics_quality == "low"
	var cast_sh := GameState.graphics_quality == "high"

	_build_cliff_perimeter(zone_root, zmap, props, theme, renderer, is_low)
	_build_river_and_pond_details(zone_root, zmap, props, theme, renderer, grass_shader, is_low)
	_build_arched_bridges(zone_root, props, theme, renderer)
	_build_layered_foliage(zone_root, props, theme, renderer, grass_shader, is_low, cast_sh)
	_build_courtyard_and_pavilions(zone_root, zmap, props, theme, renderer)

func _build_cliff_perimeter(zone_root: Node3D, zmap: Dictionary, props: Dictionary, theme: Dictionary, renderer: WorldRenderer3D, is_low: bool) -> void:
	var W: int = int(zmap["width"])
	var H: int = int(zmap["height"])
	var cliff_pts: Array = props.get("cliffs", [])
	var cliff_mat := _make_cliff_mat(theme)
	if not cliff_pts.is_empty():
		add_instanced_slot(zone_root, cliff_pts, "rock_cliff", "rock_large", null, 5.4, cliff_mat, renderer, -0.35, false, 0.48, true)

	# Towering Striated Ink-Wash Mountain Spires around the rim!
	var spire_coords := [
		Vector3(3.0, -1.2, 3.0), Vector3(W - 3.0, -1.2, 3.0), Vector3(3.0, -1.2, H - 3.0), Vector3(W - 3.0, -1.2, H - 3.0),
		Vector3(W * 0.25, -1.5, 2.0), Vector3(W * 0.75, -1.5, 2.0), Vector3(2.0, -1.5, H * 0.25), Vector3(W - 2.0, -1.5, H * 0.75),
	]
	var spire_keys := ["tall_rock_1", "tall_rock_2", "tall_rock_3"]
	for i in range(spire_coords.size()):
		if is_low and i % 2 == 1: continue
		var sp := renderer._spawn_fbx_scene(spire_keys[i % 3], 13.5 + float(i % 3) * 3.5, cliff_mat)
		if sp != null:
			sp.position = spire_coords[i]; sp.rotation.y = float(i) * 1.15; zone_root.add_child(sp)

	# Carved Jade Stone Balustrade Posts & Rails marking the cliff rim clearly
	var bal_pts: Array = props.get("balustrades", [])
	if not bal_pts.is_empty():
		var rail_mat := _make_stone_mat(theme, 0.14)
		var post_mesh := CylinderMesh.new(); post_mesh.top_radius = 0.13; post_mesh.bottom_radius = 0.16; post_mesh.height = 1.05; post_mesh.radial_segments = 8
		_emit_multimesh_entry(zone_root, bal_pts, post_mesh, Basis.IDENTITY, -0.525, 0.0, 0.0, 1.0, rail_mat, 0.0, false, 0.0, false)
		var rail_mesh := BoxMesh.new(); rail_mesh.size = Vector3(1.96, 0.13, 0.14)
		_emit_multimesh_entry(zone_root, bal_pts, rail_mesh, Basis.IDENTITY, -0.065, 0.0, 0.0, 1.0, rail_mat, 0.76, false, 0.0, false)
		_emit_multimesh_entry(zone_root, bal_pts, rail_mesh, Basis.IDENTITY, -0.065, 0.0, 0.0, 1.0, rail_mat, 0.34, false, 0.0, false)

	# 8 Sculpted Boundary Ward Pillars
	var ward_pts: Array = props.get("boundary_wards", [])
	var ward_col: Color = theme["ward_col"]
	var stone_m := _make_stone_mat(theme, 0.12)
	var ward_glow := renderer._make_std_mat(ward_col, 0.2, 0.25, ward_col, 1.35)
	for wp in ward_pts:
		var wg := Node3D.new()
		wg.position = Vector3(float(wp["x"]), 0.0, float(wp["y"]))
		renderer._add_cyl(wg, 0.56, 0.68, 0.42, Vector3(0, 0.21, 0), stone_m, 8)
		renderer._add_cyl(wg, 0.24, 0.32, 3.6, Vector3(0, 2.0, 0), stone_m, 8)
		renderer._add_cyl(wg, 0.04, 0.30, 0.68, Vector3(0, 4.1, 0), ward_glow, 6)
		var halo := renderer._make_hd_vfx_disc(2.1, "formation", ward_col, 0.55, 1.12, 0.75)
		halo.position.y = 0.08; wg.add_child(halo)
		zone_root.add_child(wg)

func _build_river_and_pond_details(zone_root: Node3D, zmap: Dictionary, props: Dictionary, theme: Dictionary, renderer: WorldRenderer3D, grass_shader: Shader, is_low: bool) -> void:
	var W: float = float(zmap.get("width", 120))
	var H: float = float(zmap.get("height", 120))
	# 1. Striated Mossy Shoreline Boulders along curved riverbanks
	var bank_rocks: Array = props.get("bank_rocks", [])
	if not bank_rocks.is_empty():
		add_instanced_slot(zone_root, bank_rocks, "rock_moss", "rock_large", null, 0.92, _make_cliff_mat(theme), renderer, -0.18, false, 0.55, true)

	# 2. Crisp Alpha-Cutout Tall Swaying Riverside Reeds
	var reeds: Array = props.get("reeds", [])
	if not reeds.is_empty() and not is_low:
		var reed_mat := ShaderMaterial.new()
		reed_mat.shader = grass_shader
		reed_mat.set_shader_parameter("u_tex", tex.tex_grass_blade)
		reed_mat.set_shader_parameter("u_base_color", theme["grass_base"] * 0.95)
		reed_mat.set_shader_parameter("u_mid_color", theme["grass_mid"])
		reed_mat.set_shader_parameter("u_tip_color", theme["grass_tip"] * 1.08)
		_emit_multimesh_entry(zone_root, reeds, _get_reed_card_mesh(), Basis.IDENTITY, 0.0, 0.0, 0.0, 1.0, reed_mat, -0.12, false, 0.35, true)

	# 3. Sculpted Floating Jade Lotus Pads, Blossoms & Warm Glowing Hoa Đăng Water Lanterns (NO blurry mist spheres!)
	var lotus_pts: Array = props.get("lotus", [])
	if not lotus_pts.is_empty() and bool(theme["has_lotus"]):
		var pad_mat := renderer._make_std_mat(Color("#257548"), 0.65, 0.08)
		var bloom_mat := renderer._make_std_mat(theme["flower_a"], 0.32, 0.08, theme["flower_a"], 0.52)
		_emit_multimesh_entry(zone_root, lotus_pts, _get_lotus_pad_mesh(), Basis.IDENTITY, 0.0, 0.0, 0.0, 1.0, pad_mat, 0.01, false, 0.32, true)
		var blooms: Array = []
		var lan_pts: Array = []
		for i in range(lotus_pts.size()):
			if i % 2 == 0: blooms.append(lotus_pts[i])
			if i % 4 == 1: lan_pts.append(lotus_pts[i])
		_emit_multimesh_entry(zone_root, blooms, _get_lotus_bloom_mesh(), Basis.IDENTITY, 0.0, 0.0, 0.0, 1.0, bloom_mat, 0.04, false, 0.25, true)
		if not lan_pts.is_empty():
			var wlan_mat := renderer._make_std_mat(Color("#ffe299"), 0.22, 0.1, Color("#ffb84d"), 1.55)
			var wlan_mesh := CylinderMesh.new(); wlan_mesh.top_radius = 0.19; wlan_mesh.bottom_radius = 0.14; wlan_mesh.height = 0.24; wlan_mesh.radial_segments = 6
			_emit_multimesh_entry(zone_root, lan_pts, wlan_mesh, Basis.IDENTITY, -0.12, 0.0, 0.0, 1.0, wlan_mat, 0.04, false, 0.18, true)

	# 4. Crisp Teardrop Peach-Blossom Petals Drifting Gently Across the Sanctuary (ZERO white pixel squares!)
	if not is_low:
		var ptc := GPUParticles3D.new()
		ptc.amount = 64 if GameState.graphics_quality == "medium" else 112
		ptc.lifetime = 6.5; ptc.preprocess = 2.5
		ptc.position = Vector3(W * 0.5, 2.5, H * 0.5)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(W * 0.42, 3.2, H * 0.42)
		pm.direction = Vector3(0.5, -0.18, 0.22); pm.spread = 32.0
		pm.initial_velocity_min = 0.4; pm.initial_velocity_max = 1.1
		pm.gravity = Vector3(0.0, -0.05, 0.0); pm.scale_min = 0.14; pm.scale_max = 0.26
		ptc.process_material = pm
		var pq := QuadMesh.new(); pq.size = Vector2(0.32, 0.32)
		var pqm := StandardMaterial3D.new()
		pqm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pqm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pqm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pqm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pqm.albedo_texture = tex.tex_petal_sprite
		pqm.albedo_color = Color.WHITE if bool(theme["has_blossom"]) else theme["ward_col"]
		pq.material = pqm
		ptc.draw_pass_1 = pq
		ptc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone_root.add_child(ptc)

	# 5. Cascading Mountain Waterfall
	var waterfalls: Array = props.get("waterfalls", [])
	for wf in waterfalls:
		var wg := Node3D.new()
		wg.position = Vector3(float(wf["x"]), 0.0, float(wf["y"]))
		wg.rotation.y = float(wf.get("rot", 0.0))
		var wf_mat := ShaderMaterial.new()
		wf_mat.shader = renderer._water_shader
		wf_mat.set_shader_parameter("u_shallow", theme["water_shallow"] * 1.15)
		wf_mat.set_shader_parameter("u_deep", theme["water_deep"] * 1.1)
		wf_mat.set_shader_parameter("u_moon", Vector3(0.95, 0.98, 1.0))
		wf_mat.set_shader_parameter("u_flow_dir", Vector2(0.0, -3.6))
		var fall_mi := MeshInstance3D.new()
		var fall_pm := PlaneMesh.new(); fall_pm.size = Vector2(3.8, 7.2)
		fall_mi.mesh = fall_pm; fall_mi.material_override = wf_mat
		fall_mi.position = Vector3(0.0, 3.2, -0.6); fall_mi.rotation.x = deg_to_rad(78.0)
		fall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wg.add_child(fall_mi)
		var rmat := _make_cliff_mat(theme)
		for sx in [-2.2, 2.2]:
			var rk := renderer._spawn_fbx_scene("tall_rock_2", 7.8, rmat)
			if rk != null: rk.position = Vector3(sx, -0.6, -1.0); wg.add_child(rk)
		var splash := renderer._make_hd_vfx_disc(4.2, "frost_nova", theme["ward_col"], 0.62, 1.1, 1.3)
		splash.position = Vector3(0.0, 0.05, 0.85); wg.add_child(splash)
		zone_root.add_child(wg)

# =========================================================================
# 2. TRUE CURVED 12-SEGMENT STONE ARCH BRIDGE WITH CARVED BALUSTERS!
# =========================================================================
func _build_arched_bridges(zone_root: Node3D, props: Dictionary, theme: Dictionary, renderer: WorldRenderer3D) -> void:
	var bridges: Array = props.get("bridges", [])
	var deck_mat := _make_wood_mat(Color("#b08d67"))
	var stone_mat := _make_stone_mat(theme, 0.14)
	var rail_mat := _make_wood_mat(theme["pillar_red"])
	var gold_mat := renderer._make_std_mat(theme["roof_trim"], 0.28, 0.78, theme["roof_trim"], 0.38)

	for br in bridges:
		var bx: float = float(br["x"]); var by: float = float(br["y"])
		var bw: float = float(br.get("w", 4.6)); var bl: float = float(br.get("l", 5.4)); var brot: float = float(br.get("rot", 0.0))
		var custom_br := instantiate_custom_slot("bridge", 2.2, renderer)
		if custom_br != null:
			custom_br.position = Vector3(bx, 0.0, by); custom_br.rotation.y = brot; zone_root.add_child(custom_br); continue
		var bg := Node3D.new()
		bg.position = Vector3(bx, 0.0, by); bg.rotation.y = brot

		# Smooth adaptive curved stone arch + side curb walls + arched stone vault beams (scales cleanly up to 24m causeways!)
		var segs: int = clampi(int(roundf(bl * 1.4)), 8, 22)
		var arch_h: float = clampf(0.46 + bl * 0.024, 0.48, 0.92)
		var tilt_max: float = clampf((arch_h * PI) / maxf(bl, 4.0), 0.10, 0.30)
		for si in range(segs):
			var frac := (float(si) + 0.5) / float(segs) - 0.5
			var arch_y := cos(frac * PI) * arch_h
			var seg_l := (bl / float(segs)) + 0.08
			var tilt := -sin(frac * PI) * tilt_max
			# Textured Curved Wooden/Stone Bridge Deck
			renderer._add_box(bg, Vector3(bw - 0.45, 0.22, seg_l), Vector3(0.0, -0.02 + arch_y, frac * bl), deck_mat, Vector3(tilt, 0.0, 0.0))
			# Carved Stone Side Arch Spandrel Curbs + Curved Top & Bottom Rails (ZERO chunky flat red slabs!)
			for sx in [-1.0, 1.0]:
				var rx: float = float(sx) * (bw * 0.5 - 0.14)
				renderer._add_box(bg, Vector3(0.28, 0.34, seg_l), Vector3(rx, -0.04 + arch_y, frac * bl), stone_mat, Vector3(tilt, 0.0, 0.0))
				renderer._add_box(bg, Vector3(0.14, 0.10, seg_l), Vector3(rx, 0.88 + arch_y, frac * bl), rail_mat, Vector3(tilt, 0.0, 0.0))
				renderer._add_box(bg, Vector3(0.10, 0.07, seg_l), Vector3(rx, 0.46 + arch_y, frac * bl), stone_mat, Vector3(tilt, 0.0, 0.0))

		# Carved Cylindrical Baluster Spindles + Ornate End Posts with Golden Lotus Finials!
		var posts: int = clampi(int(roundf(bl * 1.0)), 6, 15)
		for pi in range(posts):
			var ez := (float(pi) / float(posts - 1)) - 0.5
			var py := cos(ez * PI) * arch_h
			var is_end := (pi == 0 or pi == posts - 1)
			for sx in [-1.0, 1.0]:
				var rx: float = float(sx) * (bw * 0.5 - 0.14)
				if is_end:
					renderer._add_box(bg, Vector3(0.34, 1.18, 0.34), Vector3(rx, 0.52 + py, ez * bl), stone_mat)
					renderer._add_cyl(bg, 0.06, 0.16, 0.28, Vector3(rx, 1.24 + py, ez * bl), gold_mat, 8)
				else:
					renderer._add_cyl(bg, 0.065, 0.08, 0.86, Vector3(rx, 0.44 + py, ez * bl), stone_mat, 6)
		zone_root.add_child(bg)

# =========================================================================
# 3. BRANCHING DARK-BARK TREES + CRISP ALPHA-CUTOUT FOLIAGE (ZERO MARSHMALLOWS!)
# =========================================================================
func _make_leaf_mat(leaf_tex: Texture2D, tint: Color, tint_mix: float, sway: float = 0.09, subsurf: float = 0.12) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _foliage_shader
	sm.set_shader_parameter("u_leaf_tex", leaf_tex)
	sm.set_shader_parameter("u_tint", tint)
	sm.set_shader_parameter("u_tint_mix", tint_mix)
	sm.set_shader_parameter("u_sway_amp", sway)
	sm.set_shader_parameter("u_subsurface", subsurf)
	return sm

func _emit_two_part_tree(zone_root: Node3D, coords: Array, slot: String, trunk_mesh: Mesh, canopy_mesh: Mesh, trunk_mat: Material, canopy_mat: Material, desired_h: float, renderer: WorldRenderer3D, cast_sh: bool) -> void:
	if coords.is_empty():
		return
	# If user provided a custom `.fbx` for this tree slot -> use it directly!
	var cinfo = get_custom_slot(slot)
	if cinfo != null and cinfo is Dictionary and cinfo["mesh"] != null:
		add_instanced_slot(zone_root, coords, slot, "", null, desired_h, canopy_mat, renderer, 0.0, cast_sh, 0.30, true)
		return
	# Otherwise render real Branching Dark-Bark Trunk + Crisp Alpha-Cutout Painted Canopy Cards (2 batched MultiMeshes!)
	var sc := desired_h / 5.0
	_emit_multimesh_entry(zone_root, coords, trunk_mesh, Basis.IDENTITY, 0.0, 0.0, 0.0, sc, trunk_mat, -0.08, cast_sh, 0.30, true)
	_emit_multimesh_entry(zone_root, coords, canopy_mesh, Basis.IDENTITY, 0.0, 0.0, 0.0, sc, canopy_mat, -0.08, cast_sh, 0.30, true)

func _build_layered_foliage(zone_root: Node3D, props: Dictionary, theme: Dictionary, renderer: WorldRenderer3D, grass_shader: Shader, is_low: bool, cast_sh: bool) -> void:
	var bark_dark := _make_wood_mat(Color("#473026"))
	var bark_bamboo := _make_wood_mat(theme["bamboo"])
	var t_mix: float = float(theme.get("tint_leaves", 0.0))

	# 1. Ancient Mountain Pines (Hot-swap: `tree_pine.fbx`) — Dark Trunk + Tiered Sơn Thủy Pine Needle Fans!
	_emit_two_part_tree(zone_root, props.get("trees_pine", []), "tree_pine", _get_trunk_pine_mesh(), _get_canopy_pine_mesh(), bark_dark, _make_leaf_mat(tex.tex_pine_bough, theme["pine"], t_mix, 0.06, 0.08), 5.8, renderer, cast_sh)

	# 2. Lakeside Weeping Willows (Hot-swap: `tree_willow.fbx`) — Leaning Trunk + Flowing Hanging Frond Curtains!
	_emit_two_part_tree(zone_root, props.get("trees_willow", []), "tree_willow", _get_trunk_willow_mesh(), _get_canopy_willow_mesh(), bark_dark, _make_leaf_mat(tex.tex_willow_frond, theme["willow"], t_mix, 0.14, 0.12), 5.4, renderer, cast_sh)

	# 3. Daoist Peach / Spirit Blossoms (Hot-swap: `tree_blossom.fbx`) — Gnarled Dark Trunk + Crisp Painted Sakura/Peach Clusters!
	_emit_two_part_tree(zone_root, props.get("trees_blossom", []), "tree_blossom", _get_trunk_gnarled_mesh(), _get_canopy_blossom_mesh(), bark_dark, _make_leaf_mat(tex.tex_blossom_canopy, theme["blossom"], t_mix * 0.75, 0.09, 0.18), 5.1, renderer, cast_sh)

	# 4. Segmented Bamboo Groves (Hot-swap: `tree_bamboo.fbx`) — Jointed Stalks + Crisp Sword-Leaf Sprays!
	_emit_two_part_tree(zone_root, props.get("trees_bamboo", []), "tree_bamboo", _get_bamboo_stalk_mesh(), _get_bamboo_canopy_mesh(), bark_bamboo, _make_leaf_mat(tex.tex_bamboo_leaf, theme["bamboo"], t_mix, 0.12, 0.10), 5.8, renderer, cast_sh)

	# 5. Ancient Hero Landmark Trees (Hot-swap: `tree_ancient.fbx`)
	_emit_two_part_tree(zone_root, props.get("trees_ancient", []), "tree_ancient", _get_trunk_gnarled_mesh(), _get_canopy_pine_mesh(), bark_dark, _make_leaf_mat(tex.tex_pine_bough, theme["pine"], t_mix, 0.05, 0.08), 7.2, renderer, cast_sh)

	# 6. Forest Bushes & Ferns (Hot-swap: `bush.fbx`) — Crisp Alpha-Cutout Leaf Clumps!
	var bushes: Array = props.get("bushes", [])
	if not bushes.is_empty() and not is_low:
		var bush_mat := _make_leaf_mat(tex.tex_bamboo_leaf, theme["bush"], maxf(0.25, t_mix), 0.05, 0.08)
		add_instanced_slot(zone_root, bushes, "bush", "", _get_bush_card_mesh(), 1.25, bush_mat, renderer, -0.05, false, 0.42, true)

	# 7. Wildflower Clusters (Hot-swap: `flower.fbx`) — Crisp Painted Blossom Sprays!
	if not is_low:
		var fa: Array = props.get("flowers_a", [])
		var fb: Array = props.get("flowers_b", [])
		if not fa.is_empty():
			add_instanced_slot(zone_root, fa, "flower", "", _get_flower_card_mesh(), 0.72, _make_leaf_mat(tex.tex_blossom_canopy, theme["flower_a"], 0.2, 0.07, 0.18), renderer, -0.04, false, 0.35, true)
		if not fb.is_empty():
			add_instanced_slot(zone_root, fb, "flower", "", _get_flower_card_mesh(), 0.68, _make_leaf_mat(tex.tex_blossom_canopy, theme["flower_b"], 0.55, 0.07, 0.18), renderer, -0.04, false, 0.35, true)

	# 8. Mossy Meadow Boulders (Hot-swap: `rock_moss.fbx`)
	var rocks: Array = props.get("rocks", [])
	if not rocks.is_empty():
		add_instanced_slot(zone_root, rocks, "rock_moss", "rock_large", null, 1.35, _make_cliff_mat(theme), renderer, -0.14, false, 0.50, true)

	# 9. Crisp Alpha-Cutout Wind Meadow Grass (1 GPU Draw Call, ZERO chunky triangle cones!)
	var meadow_grass: Array = props.get("meadow_grass", [])
	if not meadow_grass.is_empty():
		var g_limit := mini(meadow_grass.size(), 260 if is_low else (680 if GameState.graphics_quality == "medium" else 1100))
		var sliced := meadow_grass.slice(0, g_limit)
		var gmat := ShaderMaterial.new()
		gmat.shader = grass_shader
		gmat.set_shader_parameter("u_tex", tex.tex_grass_blade)
		gmat.set_shader_parameter("u_base_color", theme["grass_base"])
		gmat.set_shader_parameter("u_mid_color", theme["grass_mid"])
		gmat.set_shader_parameter("u_tip_color", theme["grass_tip"])
		renderer._grass_mat = gmat
		_emit_multimesh_entry(zone_root, sliced, _get_grass_card_mesh(), Basis.IDENTITY, 0.0, 0.0, 0.0, 1.0, gmat, -0.02, false, 0.42, true)

func _build_courtyard_and_pavilions(zone_root: Node3D, zmap: Dictionary, props: Dictionary, theme: Dictionary, renderer: WorldRenderer3D) -> void:
	if bool(zmap["meta"]["is_safe_hub"]):
		var cx := float(zmap["width"]) * 0.5
		var cz := float(zmap["height"]) * 0.5
		var taiji := renderer._make_hd_vfx_disc(13.5, "formation", theme["ward_col"], 0.44, 1.06, 0.07, theme["roof_trim"])
		taiji.position = Vector3(cx + 0.5, 0.05, cz + 0.5)
		zone_root.add_child(taiji)
		var pmat := _make_stone_mat(theme, 0.14)
		var gmat := renderer._make_std_mat(theme["roof_trim"], 0.28, 0.78, theme["roof_trim"], 0.32)
		for offset in [Vector2(-5.5, -5.5), Vector2(5.5, -5.5), Vector2(-5.5, 5.5), Vector2(5.5, 5.5)]:
			var pg := Node3D.new()
			pg.position = Vector3(cx + 0.5 + offset.x, 0.0, cz + 0.5 + offset.y)
			renderer._add_cyl(pg, 0.65, 0.78, 0.42, Vector3(0, 0.21, 0), pmat, 8)
			renderer._add_cyl(pg, 0.26, 0.34, 4.4, Vector3(0, 2.4, 0), pmat, 10)
			renderer._add_cyl(pg, 0.44, 0.34, 0.26, Vector3(0, 4.55, 0), gmat, 8)
			renderer._add_cyl(pg, 0.04, 0.30, 0.62, Vector3(0, 4.98, 0), gmat, 6)
			zone_root.add_child(pg)

	var pavilions: Array = props.get("pavilions", [])
	for pv in pavilions:
		var kind: String = str(pv.get("kind", "pavilion"))
		var px: float = float(pv["x"]); var py: float = float(pv["y"]); var prot: float = float(pv.get("rot", 0.0))
		var pnode: Node3D = null
		if kind == "alchemy_gazebo":
			pnode = instantiate_custom_slot("pavilion", 5.8, renderer)
			if pnode == null: pnode = build_ornate_pavilion(theme, Color("#45f0a2"), renderer, 4.2)
		elif kind == "forge_hall":
			pnode = build_ornate_pavilion(theme, Color("#ff7b3b"), renderer, 4.4)
			var sw_rack := renderer._spawn_fbx_submesh("aegis_sword", 2.2, renderer._make_std_mat(Color("#ffd166"), 0.22, 0.85, Color("#ff6b2b"), 0.55))
			if sw_rack != null:
				sw_rack.position = Vector3(-1.4, 0.35, -1.2); sw_rack.rotation.z = 0.25; pnode.add_child(sw_rack)
		elif kind == "trade_hall":
			pnode = build_ornate_pavilion(theme, theme["roof_trim"], renderer, 4.2)
		elif kind == "stone_arch":
			pnode = build_grand_pagoda_gate(theme, renderer, 0.55)
		else:
			pnode = build_ornate_pavilion(theme, theme["lantern_col"], renderer, 3.8)
		if pnode != null:
			pnode.position = Vector3(px, 0.0, py); pnode.rotation.y = prot; zone_root.add_child(pnode)

# =========================================================================
# 4. CURVED CONCAVE UPTURNED-EAVE XIANXIA ARCHITECTURE (ZERO FLAT BOXES!)
# =========================================================================
func _add_curved_rect_roof(parent: Node3D, w: float, d: float, h: float, y_base: float, roof_mat: Material, gold_mat: Material) -> void:
	var key := "%.1f_%.1f_%.1f" % [w, d, h]
	if not _roof_rect_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 12; var nz := 8
		var grid := []
		for iz in range(nz + 1):
			var fz := (float(iz) / float(nz)) * 2.0 - 1.0 # -1..+1
			var row := []
			for ix in range(nx + 1):
				var fx := (float(ix) / float(nx)) * 2.0 - 1.0 # -1..+1
				var px := fx * (w * 0.5)
				var pz := fz * (d * 0.5)
				# Concave Xianxia catenary roof slope + dramatic sweeping upturned flying corners ("phi diêm")!
				var ridge_dist := clampf(absf(fz), 0.0, 1.0)
				var gable_drop := maxf(0.0, (absf(fx) - 0.58) / 0.42)
				var slope_y := h * pow(1.0 - maxf(ridge_dist, gable_drop * 0.85), 1.65)
				var corner_lift := pow(absf(fx), 2.4) * pow(absf(fz), 1.8) * (h * 0.42)
				var eave_curl := pow(ridge_dist, 3.2) * (h * 0.14)
				var py := slope_y + corner_lift + eave_curl
				row.append(Vector3(px, py, pz))
			grid.append(row)
		for iz in range(nz):
			for ix in range(nx):
				var p00: Vector3 = grid[iz][ix]; var p10: Vector3 = grid[iz][ix + 1]
				var p01: Vector3 = grid[iz + 1][ix]; var p11: Vector3 = grid[iz + 1][ix + 1]
				var u0 := float(ix) / float(nx) * (w * 0.45); var u1 := float(ix + 1) / float(nx) * (w * 0.45)
				var v0 := float(iz) / float(nz) * (d * 0.55); var v1 := float(iz + 1) / float(nz) * (d * 0.55)
				var n0 := (p01 - p00).cross(p10 - p00).normalized()
				var n1 := (p10 - p11).cross(p01 - p11).normalized()
				st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_normal(n0); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_normal(n0); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
				st.set_normal(n1); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_normal(n1); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
		_roof_rect_cache[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _roof_rect_cache[key]
	mi.material_override = roof_mat
	mi.position.y = y_base
	parent.add_child(mi)
	# Golden Curved Main Ridge Beam + Twin Upturned Dragon-Tail Finials ("Thú Đầu Rồng"!)
	var ridge_w := w * 0.58
	var rb := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(ridge_w, 0.22, 0.24)
	rb.mesh = rbm; rb.material_override = gold_mat; rb.position = Vector3(0.0, y_base + h + 0.08, 0.0)
	parent.add_child(rb)
	for sx in [-1.0, 1.0]:
		var fin := MeshInstance3D.new(); var fcm := CylinderMesh.new(); fcm.top_radius = 0.04; fcm.bottom_radius = 0.16; fcm.height = 0.62; fcm.radial_segments = 6
		fin.mesh = fcm; fin.material_override = gold_mat
		fin.position = Vector3(sx * (ridge_w * 0.5 + 0.08), y_base + h + 0.34, 0.0)
		fin.rotation.z = sx * -0.35
		parent.add_child(fin)

func _add_curved_hex_roof(parent: Node3D, radius: float, h: float, y_base: float, sides: int, roof_mat: Material, gold_mat: Material) -> void:
	var key := "%d_%.1f_%.1f" % [sides, radius, h]
	if not _roof_hex_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 7
		for s in range(sides):
			var a0 := (float(s) / float(sides)) * TAU + PI / float(sides)
			var a1 := (float(s + 1) / float(sides)) * TAU + PI / float(sides)
			for r in range(rings):
				var t0 := float(r) / float(rings); var t1 := float(r + 1) / float(rings)
				var r0 := radius * t0; var r1 := radius * t1
				# Concave pagoda sweep with flaring upturned corner ribs!
				var y0 := h * pow(1.0 - t0, 1.65) + pow(t0, 3.0) * (h * 0.28)
				var y1 := h * pow(1.0 - t1, 1.65) + pow(t1, 3.0) * (h * 0.28)
				var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
				var p10 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
				var p01 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
				var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
				var n0 := (p10 - p00).cross(p01 - p00).normalized()
				if n0.y < 0.0: n0 = -n0
				st.set_normal(n0); st.set_uv(Vector2(0.0, t0 * 2.5)); st.add_vertex(p00)
				st.set_normal(n0); st.set_uv(Vector2(1.8, t0 * 2.5)); st.add_vertex(p10)
				st.set_normal(n0); st.set_uv(Vector2(0.0, t1 * 2.5)); st.add_vertex(p01)
				st.set_normal(n0); st.set_uv(Vector2(1.8, t0 * 2.5)); st.add_vertex(p10)
				st.set_normal(n0); st.set_uv(Vector2(1.8, t1 * 2.5)); st.add_vertex(p11)
				st.set_normal(n0); st.set_uv(Vector2(0.0, t1 * 2.5)); st.add_vertex(p01)
		_roof_hex_cache[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _roof_hex_cache[key]
	mi.material_override = roof_mat
	mi.position.y = y_base
	parent.add_child(mi)
	var spire := MeshInstance3D.new(); var scm := CylinderMesh.new(); scm.top_radius = 0.03; scm.bottom_radius = 0.22; scm.height = 0.85; scm.radial_segments = 8
	spire.mesh = scm; spire.material_override = gold_mat; spire.position.y = y_base + h + 0.35
	parent.add_child(spire)

func build_grand_pagoda_gate(theme: Dictionary, renderer: WorldRenderer3D, scale_mult: float = 1.0) -> Node3D:
	_ensure_resources()
	var custom := instantiate_custom_slot("pagoda_gate", 9.2 * scale_mult, renderer)
	if custom != null: return custom
	var g := Node3D.new()
	var stone := _make_stone_mat(theme, 0.10)
	var red := _make_wood_mat(theme["pillar_red"])
	var roof := _make_roof_mat(theme)
	var gold := renderer._make_std_mat(theme["roof_trim"], 0.26, 0.82, theme["roof_trim"], 0.38)
	var lan := renderer._make_std_mat(theme["lantern_col"], 0.18, 0.1, theme["lantern_col"], 1.9)

	for px in [-5.1, -3.0, 3.0, 5.1]:
		var is_main: bool = absf(px) < 4.0
		var h: float = 6.3 if is_main else 4.7
		renderer._add_cyl(g, 0.54, 0.68, 0.56, Vector3(px, 0.28, 0.0), stone, 8)
		renderer._add_cyl(g, 0.26 if is_main else 0.21, 0.32 if is_main else 0.25, h, Vector3(px, 0.56 + h * 0.5, 0.0), red, 10)
		renderer._add_cyl(g, 0.36 if is_main else 0.28, 0.36 if is_main else 0.28, 0.18, Vector3(px, 0.56 + h - 0.15, 0.0), gold, 8)

	# Carved Crossbeams + Bracket Eaves ("Đấu Củng") + Sect Name Plaque
	renderer._add_box(g, Vector3(11.2, 0.40, 0.62), Vector3(0.0, 5.15, 0.0), red)
	renderer._add_box(g, Vector3(7.0, 0.45, 0.72), Vector3(0.0, 6.05, 0.0), gold)
	renderer._add_box(g, Vector3(3.4, 1.05, 0.24), Vector3(0.0, 5.95, 0.40), renderer._make_std_mat(Color("#152036"), 0.42, 0.35, theme["roof_trim"], 0.25))
	# Decorative Dou-Gong Rafter Brackets under roof!
	for rx in range(-5, 6):
		renderer._add_box(g, Vector3(0.18, 0.34, 1.45), Vector3(float(rx) * 1.0, 6.45, 0.0), red)

	# TRUE Sweeping Concave Double-Tier Curved Xianxia Pagoda Roofs!
	_add_curved_rect_roof(g, 13.4, 3.8, 1.85, 6.55, roof, gold)
	_add_curved_rect_roof(g, 8.8, 2.8, 1.55, 8.15, roof, gold)

	for sx in [-2.05, 2.05]:
		renderer._add_cyl(g, 0.03, 0.03, 0.85, Vector3(sx, 4.95, 0.52), gold, 4)
		renderer._add_cyl(g, 0.22, 0.22, 0.58, Vector3(sx, 4.35, 0.52), lan, 8)
		renderer._add_cyl(g, 0.05, 0.30, 0.20, Vector3(sx, 4.70, 0.52), roof, 6)

	g.scale = Vector3.ONE * scale_mult
	return g

func build_watchtower_pavilion(theme: Dictionary, renderer: WorldRenderer3D) -> Node3D:
	_ensure_resources()
	var g := Node3D.new()
	var stone := _make_stone_mat(theme, 0.08)
	var red := _make_wood_mat(theme["pillar_red"])
	var roof := _make_roof_mat(theme)
	var gold := renderer._make_std_mat(theme["roof_trim"], 0.28, 0.78, theme["roof_trim"], 0.36)
	var lan := renderer._make_std_mat(theme["lantern_col"], 0.2, 0.1, theme["lantern_col"], 1.8)

	renderer._add_cyl(g, 2.35, 2.65, 1.05, Vector3(0, 0.52, 0), stone, 8)
	renderer._add_cyl(g, 2.05, 2.18, 0.28, Vector3(0, 1.18, 0), stone, 8)
	for i in range(4):
		var a := float(i) * PI * 0.5 + PI * 0.25
		renderer._add_cyl(g, 0.16, 0.20, 3.55, Vector3(cos(a) * 1.65, 3.05, sin(a) * 1.65), red, 8)
	renderer._add_cyl(g, 1.85, 1.85, 0.22, Vector3(0, 4.65, 0), red, 8)
	# Double Sweeping Concave 4-Sided Pagoda Roofs!
	_add_curved_hex_roof(g, 3.45, 1.65, 4.68, 4, roof, gold)
	renderer._add_cyl(g, 1.15, 1.15, 1.25, Vector3(0, 6.45, 0), red, 4)
	_add_curved_hex_roof(g, 2.65, 1.55, 6.95, 4, roof, gold)
	renderer._add_cyl(g, 0.22, 0.22, 0.55, Vector3(0, 4.05, 0), lan, 8)
	return g

func build_ornate_pavilion(theme: Dictionary, accent_col: Color, renderer: WorldRenderer3D, span: float = 4.0) -> Node3D:
	_ensure_resources()
	var g := Node3D.new()
	var stone := _make_stone_mat(theme, 0.10)
	var red := _make_wood_mat(theme["pillar_red"])
	var roof := _make_roof_mat(theme)
	var trim := renderer._make_std_mat(accent_col, 0.28, 0.65, accent_col, 0.42)
	var r := span * 0.5
	renderer._add_cyl(g, r + 0.35, r + 0.55, 0.34, Vector3(0, 0.17, 0), stone, 6)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU + PI / 6.0
		renderer._add_cyl(g, 0.13, 0.16, 3.4, Vector3(cos(a) * r, 2.0, sin(a) * r), red, 8)
	renderer._add_cyl(g, r + 0.12, r + 0.12, 0.18, Vector3(0, 3.62, 0), red, 6)
	_add_curved_hex_roof(g, r + 1.25, 1.95, 3.65, 6, roof, trim)
	return g

func build_monumental_portal(col: Color, theme: Dictionary, renderer: WorldRenderer3D) -> Node3D:
	_ensure_resources()
	var g := Node3D.new()
	var stone := _make_stone_mat(theme, 0.12)
	var roof := _make_roof_mat(theme)
	var gold := renderer._make_std_mat(theme["roof_trim"], 0.26, 0.82, theme["roof_trim"], 0.42)
	var glow := renderer._make_std_mat(col, 0.2, 0.35, col, 1.55)

	renderer._add_cyl(g, 2.65, 2.95, 0.24, Vector3(0, 0.12, 0), stone, 8)
	renderer._add_cyl(g, 2.15, 2.35, 0.18, Vector3(0, 0.32, 0), stone, 8)
	var ground_seal := renderer._make_hd_vfx_disc(5.2, "formation", col, 0.85, 1.18, 0.85, theme["roof_trim"])
	ground_seal.position.y = 0.42; g.add_child(ground_seal)

	var custom_p := instantiate_custom_slot("portal", 5.4, renderer)
	if custom_p != null:
		custom_p.position.y = 0.38; g.add_child(custom_p)
	else:
		# Sculpted Octagonal Tapered Stone Rune Pillars + Curved Concave Xianxia Archway Roof!
		for sx in [-1.95, 1.95]:
			renderer._add_cyl(g, 0.46, 0.56, 0.48, Vector3(sx, 0.58, 0.0), stone, 8)
			renderer._add_cyl(g, 0.28, 0.35, 4.25, Vector3(sx, 2.88, 0.0), stone, 8)
			renderer._add_box(g, Vector3(0.12, 3.55, 0.62), Vector3(sx, 2.88, 0.0), glow)
			renderer._add_cyl(g, 0.15, 0.15, 0.44, Vector3(sx * 1.28, 3.92, 0.0), glow, 8)
		renderer._add_box(g, Vector3(5.0, 0.42, 0.72), Vector3(0.0, 5.05, 0.0), stone)
		_add_curved_rect_roof(g, 6.8, 2.2, 1.35, 5.18, roof, gold)

	var v_mi := MeshInstance3D.new()
	var v_pm := QuadMesh.new(); v_pm.size = Vector2(3.35, 3.95)
	v_mi.mesh = v_pm
	var vmat := ShaderMaterial.new()
	vmat.shader = _portal_vortex_shader
	vmat.set_shader_parameter("u_outer_color", col)
	vmat.set_shader_parameter("u_inner_color", theme["roof_trim"])
	vmat.set_shader_parameter("u_core_ink", Color("#0b081c"))
	vmat.set_shader_parameter("u_speed", 1.55); vmat.set_shader_parameter("u_alpha", 0.94)
	v_mi.material_override = vmat; v_mi.position = Vector3(0.0, 2.75, 0.0)
	v_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(v_mi)

	var spin_grp := Node3D.new(); spin_grp.name = "spin_ring"; spin_grp.position = Vector3(0.0, 2.75, 0.0)
	var tm := TorusMesh.new(); tm.inner_radius = 1.48; tm.outer_radius = 1.64
	var rmi := MeshInstance3D.new(); rmi.mesh = tm; rmi.material_override = glow
	rmi.rotation.x = PI * 0.5; rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin_grp.add_child(rmi)
	for ti in range(4):
		var a := float(ti) * PI * 0.5
		renderer._add_box(spin_grp, Vector3(0.22, 0.50, 0.08), Vector3(cos(a) * 1.85, sin(a) * 1.85, 0.0), gold, Vector3(0.0, 0.0, a))
	g.add_child(spin_grp)

	var b_mi := MeshInstance3D.new()
	var b_cm := CylinderMesh.new(); b_cm.top_radius = 0.24; b_cm.bottom_radius = 0.80; b_cm.height = 13.5; b_cm.radial_segments = 10
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED; bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.13)
	b_mi.mesh = b_cm; b_mi.material_override = bmat; b_mi.position.y = 7.2
	b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(b_mi)
	return g

# =========================================================================
# 5. SCULPTED BRANCHING TRUNKS & LAYERED ALPHA-CUTOUT BOTANICAL CARD MESHES
# =========================================================================
func _append_branch_tube(st: SurfaceTool, pts: Array, radii: Array, segs: int = 6) -> void:
	for i in range(pts.size() - 1):
		var p0: Vector3 = pts[i]; var p1: Vector3 = pts[i + 1]
		var r0: float = float(radii[i]); var r1: float = float(radii[i + 1])
		var dir := (p1 - p0).normalized()
		var up := Vector3.FORWARD if absf(dir.y) > 0.92 else Vector3.UP
		var right := dir.cross(up).normalized()
		var fwd := right.cross(dir).normalized()
		for k in range(segs):
			var a0 := (float(k) / float(segs)) * TAU; var a1 := (float(k + 1) / float(segs)) * TAU
			var d0 := right * cos(a0) + fwd * sin(a0); var d1 := right * cos(a1) + fwd * sin(a1)
			var v00 := p0 + d0 * r0; var v10 := p0 + d1 * r0
			var v01 := p1 + d0 * r1; var v11 := p1 + d1 * r1
			var n0 := (d0 + d1).normalized()
			st.set_normal(n0); st.set_uv(Vector2(float(k) / float(segs), float(i))); st.add_vertex(v00)
			st.set_normal(n0); st.set_uv(Vector2(float(k + 1) / float(segs), float(i))); st.add_vertex(v10)
			st.set_normal(n0); st.set_uv(Vector2(float(k + 1) / float(segs), float(i + 1))); st.add_vertex(v11)
			st.set_normal(n0); st.set_uv(Vector2(float(k) / float(segs), float(i))); st.add_vertex(v00)
			st.set_normal(n0); st.set_uv(Vector2(float(k + 1) / float(segs), float(i + 1))); st.add_vertex(v11)
			st.set_normal(n0); st.set_uv(Vector2(float(k) / float(segs), float(i + 1))); st.add_vertex(v01)

func _append_foliage_card(st: SurfaceTool, center: Vector3, w: float, h: float, rot: Vector3) -> void:
	var b := Basis.from_euler(rot)
	var p0 := center + b * Vector3(-w * 0.5, -h * 0.5, 0.0)
	var p1 := center + b * Vector3(w * 0.5, -h * 0.5, 0.0)
	var p2 := center + b * Vector3(w * 0.5, h * 0.5, 0.0)
	var p3 := center + b * Vector3(-w * 0.5, h * 0.5, 0.0)
	var n := (b * Vector3(0.0, 0.35, 1.0)).normalized()
	st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(p3)

func _get_trunk_gnarled_mesh() -> ArrayMesh:
	if _trunk_gnarled_mesh != null: return _trunk_gnarled_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_branch_tube(st, [Vector3(0, 0, 0), Vector3(0.14, 1.1, 0.06), Vector3(-0.08, 2.35, -0.05), Vector3(0.12, 3.25, 0.12)], [0.34, 0.24, 0.18, 0.08], 7)
	_append_branch_tube(st, [Vector3(-0.04, 2.0, -0.02), Vector3(0.85, 2.75, 0.42), Vector3(1.55, 3.15, 0.65)], [0.15, 0.10, 0.04], 5)
	_append_branch_tube(st, [Vector3(-0.06, 2.15, -0.04), Vector3(-0.92, 2.85, -0.36), Vector3(-1.52, 3.35, -0.58)], [0.14, 0.09, 0.04], 5)
	_append_branch_tube(st, [Vector3(0.02, 2.45, 0.02), Vector3(-0.35, 3.25, 0.88), Vector3(-0.52, 3.65, 1.35)], [0.12, 0.08, 0.03], 5)
	_trunk_gnarled_mesh = st.commit(); return _trunk_gnarled_mesh

func _get_canopy_blossom_mesh() -> ArrayMesh:
	if _canopy_blossom_mesh != null: return _canopy_blossom_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hubs := [
		[Vector3(0.12, 3.85, 0.12), 2.55], [Vector3(1.45, 3.35, 0.58), 2.15],
		[Vector3(-1.42, 3.50, -0.52), 2.20], [Vector3(-0.48, 3.72, 1.22), 2.05],
		[Vector3(0.45, 3.45, -1.05), 1.95],
	]
	for hb in hubs:
		var c: Vector3 = hb[0]; var sz: float = float(hb[1])
		_append_foliage_card(st, c, sz, sz * 0.85, Vector3(0.28, 0.2, 0.0))
		_append_foliage_card(st, c, sz, sz * 0.85, Vector3(-0.22, 1.3, 0.0))
		_append_foliage_card(st, c + Vector3(0, 0.35, 0), sz * 0.92, sz * 0.92, Vector3(1.22, 0.5, 0.0))
	_canopy_blossom_mesh = st.commit(); return _canopy_blossom_mesh

func _get_trunk_pine_mesh() -> ArrayMesh:
	if _trunk_pine_mesh != null: return _trunk_pine_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_branch_tube(st, [Vector3(0, 0, 0), Vector3(0.08, 1.6, 0.04), Vector3(-0.06, 3.2, -0.04), Vector3(0.04, 4.65, 0.02)], [0.30, 0.22, 0.14, 0.05], 7)
	for i in range(4):
		var a := float(i) * 1.62 + 0.4; var y := 2.2 + float(i) * 0.62
		_append_branch_tube(st, [Vector3(0, y, 0), Vector3(cos(a) * 1.15, y + 0.18, sin(a) * 1.15)], [0.09, 0.03], 5)
	_trunk_pine_mesh = st.commit(); return _trunk_pine_mesh

func _get_canopy_pine_mesh() -> ArrayMesh:
	if _canopy_pine_mesh != null: return _canopy_pine_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tiered horizontal Sơn Thủy Chinese cliff-pine foliage pads!
	var tiers := [
		[Vector3(0.0, 4.75, 0.0), 2.15],
		[Vector3(0.95, 3.85, 0.55), 2.35], [Vector3(-0.92, 3.65, -0.45), 2.35],
		[Vector3(-0.55, 2.95, 0.95), 2.55], [Vector3(0.65, 2.65, -0.88), 2.55],
	]
	for t in tiers:
		var c: Vector3 = t[0]; var sz: float = float(t[1])
		_append_foliage_card(st, c, sz, sz * 0.72, Vector3(0.35, 0.0, 0.0))
		_append_foliage_card(st, c, sz, sz * 0.72, Vector3(-0.35, 1.57, 0.0))
		_append_foliage_card(st, c + Vector3(0, 0.22, 0), sz * 1.05, sz * 1.05, Vector3(1.38, 0.4, 0.0))
	_canopy_pine_mesh = st.commit(); return _canopy_pine_mesh

func _get_trunk_willow_mesh() -> ArrayMesh:
	if _trunk_willow_mesh != null: return _trunk_willow_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_branch_tube(st, [Vector3(0, 0, 0), Vector3(0.28, 1.25, 0.12), Vector3(0.45, 2.55, 0.22), Vector3(0.25, 3.55, 0.15)], [0.32, 0.24, 0.16, 0.08], 7)
	for i in range(4):
		var a := float(i) * 1.57 + 0.3
		_append_branch_tube(st, [Vector3(0.35, 2.7, 0.18), Vector3(0.35 + cos(a) * 1.35, 3.45, 0.18 + sin(a) * 1.35)], [0.11, 0.04], 5)
	_trunk_willow_mesh = st.commit(); return _trunk_willow_mesh

func _get_canopy_willow_mesh() -> ArrayMesh:
	if _canopy_willow_mesh != null: return _canopy_willow_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cascading vertical weeping willow frond curtains hanging gracefully around the crown!
	for i in range(7):
		var a := (float(i) / 7.0) * TAU
		var c := Vector3(0.32 + cos(a) * 1.18, 2.55, 0.18 + sin(a) * 1.18)
		_append_foliage_card(st, c, 1.85, 2.85, Vector3(0.08, a + PI * 0.5, 0.0))
	_append_foliage_card(st, Vector3(0.32, 3.85, 0.18), 2.85, 2.85, Vector3(1.45, 0.0, 0.0))
	_canopy_willow_mesh = st.commit(); return _canopy_willow_mesh

func _get_bamboo_stalk_mesh() -> ArrayMesh:
	if _bamboo_stalk_mesh != null: return _bamboo_stalk_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stalks := [[Vector3(0, 0, 0), Vector3(0.18, 5.1, 0.10)], [Vector3(0.32, 0, 0.22), Vector3(0.55, 4.6, 0.36)], [Vector3(-0.28, 0, 0.18), Vector3(-0.48, 4.8, 0.25)], [Vector3(0.12, 0, -0.32), Vector3(0.22, 4.3, -0.52)]]
	for s in stalks:
		var p0: Vector3 = s[0]; var p1: Vector3 = s[1]
		var pm := p0.lerp(p1, 0.55) + Vector3(0.05, 0.0, 0.04)
		_append_branch_tube(st, [p0, pm, p1], [0.085, 0.070, 0.045], 5)
	_bamboo_stalk_mesh = st.commit(); return _bamboo_stalk_mesh

func _get_bamboo_canopy_mesh() -> ArrayMesh:
	if _bamboo_canopy_mesh != null: return _bamboo_canopy_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var a := float(i) * 1.25
		var y := 3.15 + float(i % 3) * 0.72
		_append_foliage_card(st, Vector3(cos(a) * 0.55, y, sin(a) * 0.55), 1.95, 1.55, Vector3(0.38, a, 0.0))
	_bamboo_canopy_mesh = st.commit(); return _bamboo_canopy_mesh

func _get_bush_card_mesh() -> ArrayMesh:
	if _bush_card_mesh != null: return _bush_card_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(3):
		var a := float(i) * (PI / 3.0)
		_append_foliage_card(st, Vector3(0.0, 0.55, 0.0), 1.35, 1.10, Vector3(0.22, a, 0.0))
	_bush_card_mesh = st.commit(); return _bush_card_mesh

func _get_flower_card_mesh() -> ArrayMesh:
	if _flower_card_mesh != null: return _flower_card_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_foliage_card(st, Vector3(0.0, 0.34, 0.0), 0.78, 0.68, Vector3(0.35, 0.2, 0.0))
	_append_foliage_card(st, Vector3(0.0, 0.34, 0.0), 0.78, 0.68, Vector3(-0.35, 1.75, 0.0))
	_flower_card_mesh = st.commit(); return _flower_card_mesh

func _get_grass_card_mesh() -> ArrayMesh:
	if _grass_card_mesh != null: return _grass_card_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(2):
		var a := float(b) * (PI * 0.5) + 0.3
		_append_foliage_card(st, Vector3(0.0, 0.36, 0.0), 0.85, 0.72, Vector3(0.0, a, 0.0))
	_grass_card_mesh = st.commit(); return _grass_card_mesh

func _get_reed_card_mesh() -> ArrayMesh:
	if _reed_card_mesh != null: return _reed_card_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(2):
		var a := float(b) * (PI * 0.5) + 0.15
		_append_foliage_card(st, Vector3(0.0, 0.68, 0.0), 0.92, 1.36, Vector3(0.0, a, 0.0))
	_reed_card_mesh = st.commit(); return _reed_card_mesh

func _get_lotus_pad_mesh() -> ArrayMesh:
	if _lotus_pad_mesh != null: return _lotus_pad_mesh
	var cm := CylinderMesh.new(); cm.top_radius = 0.52; cm.bottom_radius = 0.50; cm.height = 0.04; cm.radial_segments = 12
	var st := SurfaceTool.new(); st.create_from(cm, 0)
	_lotus_pad_mesh = st.commit(); return _lotus_pad_mesh

func _get_lotus_bloom_mesh() -> ArrayMesh:
	if _lotus_bloom_mesh != null: return _lotus_bloom_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		var p0 := Vector3(0.0, 0.02, 0.0)
		var p1 := Vector3(cos(a - 0.32) * 0.24, 0.16, sin(a - 0.32) * 0.24)
		var p2 := Vector3(cos(a + 0.32) * 0.24, 0.16, sin(a + 0.32) * 0.24)
		var tip := Vector3(cos(a) * 0.32, 0.28, sin(a) * 0.32)
		st.set_normal(Vector3.UP); st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(tip)
		st.set_normal(Vector3.UP); st.add_vertex(p0); st.add_vertex(tip); st.add_vertex(p2)
	_lotus_bloom_mesh = st.commit(); return _lotus_bloom_mesh
