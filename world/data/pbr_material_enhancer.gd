class_name PbrMaterialEnhancer
extends RefCounted
## Upgrades solid vertex-color GLB architecture/prop surfaces into true textured PBR
## (Albedo + Tangent-Space Normal + Roughness!) using cached Nano Banana 3 & baked maps.
## Eliminates the "plastic untextured model" look across ALL buildings, bridges, ruins & trees!

const TEX_ROOF := preload("res://assets/textures/tex_roof_tiles_jade.png")
const NRM_ROOF := preload("res://assets/textures/tex_roof_tiles_jade_normal.png")
const RGH_ROOF := preload("res://assets/textures/tex_roof_tiles_jade_roughness.png")

const TEX_WOOD := preload("res://assets/textures/tex_lacquer_wood_carved.png")
const NRM_WOOD := preload("res://assets/textures/tex_lacquer_wood_carved_normal.png")
const RGH_WOOD := preload("res://assets/textures/tex_lacquer_wood_carved_roughness.png")

const TEX_STONE := preload("res://assets/textures/tex_weathered_jade_stone.png")
const NRM_STONE := preload("res://assets/textures/tex_weathered_jade_stone_normal.png")
const RGH_STONE := preload("res://assets/textures/tex_weathered_jade_stone_roughness.png")

const TEX_PLASTER := preload("res://assets/textures/tex_ancient_plaster_wall.png")
const NRM_PLASTER := preload("res://assets/textures/tex_ancient_plaster_wall_normal.png")
const RGH_PLASTER := preload("res://assets/textures/tex_ancient_plaster_wall_roughness.png")

const TEX_BARK := preload("res://assets/textures/tex_bark_ancient_pine.png")
const NRM_BARK := preload("res://assets/textures/tex_bark_ancient_pine_normal.png")
const RGH_BARK := preload("res://assets/textures/tex_bark_ancient_pine_roughness.png")

const TEX_COSMIC := preload("res://assets/textures/tex_cosmic_ruin_pillar.png")
const NRM_COSMIC := preload("res://assets/textures/tex_cosmic_ruin_pillar_normal.png")
const RGH_COSMIC := preload("res://assets/textures/tex_cosmic_ruin_pillar_roughness.png")

const FOLIAGE_SHADER := preload("res://shaders/xianxia_foliage_lit.gdshader")
const CARD_PEACH := preload("res://assets/textures/tex_peach_blossom_card.png")
const CARD_PINE := preload("res://assets/textures/tex_pine_needle_card.png")

static var _foliage_mats: Dictionary = {}

static func get_foliage_material(kind: String) -> ShaderMaterial:
	if _foliage_mats.has(kind):
		return _foliage_mats[kind] as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_SHADER
	sm.set_shader_parameter("blossom", kind == "peach")
	sm.set_shader_parameter("bamboo", kind == "bamboo")
	if kind == "peach":
		sm.set_shader_parameter("albedo_tex", CARD_PEACH)
		sm.set_shader_parameter("tint_col", Color(1.0, 0.96, 0.98))
		sm.set_shader_parameter("backlight_col", Color(1.0, 0.68, 0.78))
		sm.set_shader_parameter("backlight_strength", 0.55)
		sm.set_shader_parameter("wind_strength", 0.16)
	else:
		sm.set_shader_parameter("albedo_tex", CARD_PINE)
		sm.set_shader_parameter("tint_col", Color(0.95, 1.0, 0.96))
		sm.set_shader_parameter("backlight_col", Color(0.55, 0.92, 0.60))
		sm.set_shader_parameter("backlight_strength", 0.36)
		sm.set_shader_parameter("wind_strength", 0.08)
	_foliage_mats[kind] = sm
	return sm

## Recursively binds Albedo + Normal + Roughness maps onto architectural/natural GLB instances!
static func enhance_node(root: Node, theme: String = "arch") -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var orig := mi.get_active_material(si)
				if orig == null:
					orig = mi.mesh.surface_get_material(si)
				if orig is StandardMaterial3D:
					var sm := orig as StandardMaterial3D
					# Keep strongly glowing emissive lanterns/crystals/runes untouched!
					if sm.emission_enabled and sm.emission.get_luminance() > 0.22:
						continue
					if sm.albedo_texture != null:
						continue
					var dup := sm.duplicate() as StandardMaterial3D
					_apply_pbr_by_color(dup, theme)
					if mi.mesh is ArrayMesh and not (mi.mesh.surface_get_format(si) & Mesh.ARRAY_FORMAT_TANGENT):
						dup.normal_enabled = false
						dup.normal_texture = null
						dup.uv1_triplanar = false
					mi.set_surface_override_material(si, dup)
	for c in root.get_children():
		enhance_node(c, theme)

static func _apply_pbr_by_color(mat: StandardMaterial3D, theme: String) -> void:
	var c := mat.albedo_color
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 3.5

	if theme == "bark":
		mat.albedo_texture = TEX_BARK
		mat.normal_enabled = true; mat.normal_texture = NRM_BARK; mat.normal_scale = 1.25
		mat.roughness_texture = RGH_BARK
		mat.albedo_color = Color(0.95, 0.92, 0.90)
		mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
		return

	if theme == "cosmic":
		if mat.metallic < 0.72:
			mat.albedo_texture = TEX_COSMIC
			mat.normal_enabled = true; mat.normal_texture = NRM_COSMIC; mat.normal_scale = 1.15
			mat.roughness_texture = RGH_COSMIC
			mat.albedo_color = Color(0.92, 0.94, 1.0)
			mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
		return

	# Architectural smart classification by surface color:
	# 1. Cream / Ivory Walls -> Nano Banana 3 Ancient Plaster Wall!
	if c.r > 0.78 and c.g > 0.76 and c.b > 0.68 and mat.metallic < 0.25:
		mat.albedo_texture = TEX_PLASTER
		mat.normal_enabled = true; mat.normal_texture = NRM_PLASTER; mat.normal_scale = 0.85
		mat.roughness_texture = RGH_PLASTER
		mat.albedo_color = Color(0.96, 0.94, 0.90)
		mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	# 2. Jade / Teal / Slate Roofs -> Glazed Barrel Roof Tiles w/ Moss!
	elif c.g > c.r * 1.18 and c.b > c.r * 1.10 and c.r < 0.32:
		mat.albedo_texture = TEX_ROOF
		mat.normal_enabled = true; mat.normal_texture = NRM_ROOF; mat.normal_scale = 1.35
		mat.roughness_texture = RGH_ROOF
		mat.albedo_color = Color(0.92, 0.96, 0.95)
		mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	# 3. Vermilion Red / Mahogany Timber Pillars & Bridges -> Carved Lacquer Wood!
	elif c.r > c.g * 1.45 and c.r > 0.25 and mat.metallic < 0.55:
		mat.albedo_texture = TEX_WOOD
		mat.normal_enabled = true; mat.normal_texture = NRM_WOOD; mat.normal_scale = 1.0
		mat.roughness_texture = RGH_WOOD
		mat.albedo_color = Color(0.94, 0.90, 0.88)
		mat.uv1_scale = Vector3(0.48, 0.48, 0.48)
	# 4. Neutral Stone / Bluestone / Jade Plinths & Balustrades -> Weathered Carved Jade Stone!
	elif absf(c.r - c.g) < 0.14 and absf(c.g - c.b) < 0.14 and mat.metallic < 0.45:
		mat.albedo_texture = TEX_STONE
		mat.normal_enabled = true; mat.normal_texture = NRM_STONE; mat.normal_scale = 1.15
		mat.roughness_texture = RGH_STONE
		mat.albedo_color = Color(clampf(c.r + 0.32, 0.45, 0.96), clampf(c.g + 0.32, 0.45, 0.98), clampf(c.b + 0.32, 0.45, 0.96))
		mat.uv1_scale = Vector3(0.32, 0.32, 0.32)

## Preserve imported skinning and per-sect dyes. Only the bundled rig uses
## these named surfaces, so player-supplied models keep their own materials.
static func dress_cultivator(root: Node3D) -> void:
	for instance in root.find_children("*","MeshInstance3D",true,false):
		var mi := instance as MeshInstance3D
		if not mi.mesh:
			continue
		for index in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(index) as StandardMaterial3D
			if mat == null:
				continue
			var part := mat.resource_name
			if part not in ["RobeSilk","InnerRobe","GoldTrim","Hair","ArmorBoot","SteelBlade","ScarfRibbon","Skin","BananaFace"]:
				continue
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://shaders/sect_silk.gdshader")
			paint.set_shader_parameter("pigment",mat.albedo_color)
			paint.set_shader_parameter("brocade",part == "RobeSilk")
			paint.set_shader_parameter("trim",part == "GoldTrim")
			paint.set_shader_parameter("hair",part == "Hair")
			paint.set_shader_parameter("face",part == "BananaFace")
			paint.set_shader_parameter("steel",part == "SteelBlade")
			if mat.albedo_texture:
				paint.set_shader_parameter("silk",mat.albedo_texture)
			mi.set_surface_override_material(index,paint)
