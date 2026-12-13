class_name PbrMaterialEnhancer
extends RefCounted
## Upgrades flat-colored GLB architecture/prop surfaces into textured PBR
## (albedo + normal + roughness, world-space triplanar) using the baked texture
## sets, and dresses the bundled cultivator rigs and foliage cards.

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

## Recursively binds Albedo + Normal + Roughness maps onto architectural/natural GLB instances.
##
## The bundled architecture GLBs carry no normals or tangents, so a plain
## StandardMaterial3D lights every face identically and cannot use the normal
## maps. Surfaces are therefore dressed with ARCH_SHADER (per-face normals plus
## tangent-free triplanar detail) and classified by their geometry as well as
## their color: a flat, high, jade-tinted shell is a tiled roof, warm hues are
## timber, bright walls on buildings are plaster, other neutrals are stone.
static func enhance_node(root: Node, theme: String = "arch") -> void:
	var instances: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		instances.append(root as MeshInstance3D)
	for found in root.find_children("*", "MeshInstance3D", true, false):
		instances.append(found as MeshInstance3D)
	var bounds := _model_bounds(root, instances)
	for mi in instances:
		if mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var orig := mi.get_active_material(si)
			if orig == null:
				orig = mi.mesh.surface_get_material(si)
			if not orig is StandardMaterial3D:
				continue
			var sm := orig as StandardMaterial3D
			var family := theme if DETAIL.has(theme) else sm.resource_name.to_lower()
			if DETAIL.has(family):
				if not sm.albedo_texture or not sm.normal_texture or not sm.roughness_texture:
					mi.set_surface_override_material(si,detail_material(sm,family))
				continue
			# Keep strongly glowing emissive lanterns/crystals/runes untouched.
			if sm.emission_enabled and sm.emission.get_luminance() > 0.22:
				continue
			if sm.albedo_texture != null:
				continue
			var stats := _surface_stats(mi, si, root, bounds)
			mi.set_surface_override_material(si, _arch_material(sm, theme, stats))

static var _arch_mats: Dictionary = {}
static var _stat_cache: Dictionary = {}

const ARCH_SHADER := preload("res://shaders/arch_surface.gdshader")

## sRGB average color of each albedo set, so the shader normalises its detail.
const _TEX_MEANS := {
	"roof": Color8(45, 96, 87),
	"wood": Color8(145, 49, 29),
	"stone": Color8(163, 178, 171),
	"plaster": Color8(229, 221, 202),
	"bark": Color8(79, 66, 48),
	"cosmic": Color8(58, 67, 84),
}

static func _texture_set(kind: String) -> Array:
	var maps: Array = []
	match kind:
		"roof": maps = [TEX_ROOF, NRM_ROOF, RGH_ROOF]
		"wood": maps = [TEX_WOOD, NRM_WOOD, RGH_WOOD]
		"stone", "jade": maps = [TEX_STONE, NRM_STONE, RGH_STONE]
		"plaster": maps = [TEX_PLASTER, NRM_PLASTER, RGH_PLASTER]
		"bark": maps = [TEX_BARK, NRM_BARK, RGH_BARK]
		"cosmic": maps = [TEX_COSMIC, NRM_COSMIC, RGH_COSMIC]
	if maps.is_empty():
		return maps
	return [mipmapped(maps[0], false), mipmapped(maps[1], true), mipmapped(maps[2], false)]

static var _mip_cache: Dictionary = {}

## The texture sets are imported without mipmaps, which makes tiled detail
## shimmer and moire at any distance. Build a mipmapped copy in memory once
## (the imported assets are left untouched); fall back to the original when the
## renderer cannot read the image back (e.g. headless).
static func mipmapped(tex: Texture2D, is_normal: bool = false) -> Texture2D:
	if tex == null:
		return tex
	if _mip_cache.has(tex):
		return _mip_cache[tex] as Texture2D
	var out: Texture2D = tex
	var img := tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if not img.has_mipmaps():
			img.generate_mipmaps(is_normal)
		out = ImageTexture.create_from_image(img)
	_mip_cache[tex] = out
	return out

static func classify_surface(c: Color, metallic: float, theme: String, stats: Dictionary) -> String:
	if metallic >= 0.55:
		return "gold"
	if theme == "bark":
		return "bark"
	if theme == "cosmic":
		return "cosmic"
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	var sat := (hi - lo) / maxf(hi, 0.001)
	var flat: float = stats.get("flat", 0.0)
	if c.g > c.r * 1.1 and c.b > c.r * 1.05 and sat > 0.12:
		# Jade glaze: a broad, mostly horizontal shell is a tiled roof, the
		# rest (railings, trims) is polished jade stone.
		return "roof" if flat >= 0.68 else "jade"
	if c.r > c.g * 1.12 and c.r > c.b * 1.2 and sat > 0.2:
		return "wood"
	if sat < 0.22:
		var side: float = stats.get("side", 0.0)
		var height: float = stats.get("model_height", 0.0)
		if lo > 0.88 and side > 0.4 and height > 3.0:
			return "plaster"
		return "stone"
	return "plain"

static func _arch_material(src: StandardMaterial3D, theme: String, stats: Dictionary) -> ShaderMaterial:
	var c := src.albedo_color
	var kind := classify_surface(c, src.metallic, theme, stats)
	var emission := Color.BLACK
	var emission_energy := 0.0
	if src.emission_enabled:
		emission = src.emission
		emission_energy = src.emission_energy_multiplier
	var key := "%s|%s|%.2f|%s|%.2f" % [kind, c.to_html(false), src.metallic, emission.to_html(false), emission_energy]
	if _arch_mats.has(key):
		return _arch_mats[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = ARCH_SHADER
	mat.resource_name = "Arch_%s" % kind
	var tint := c
	var params := {
		"tex_color": 0.25, "detail_contrast": 1.0, "tile_meters": 2.2, "normal_strength": 1.0,
		"metallic_value": src.metallic, "roughness_value": 0.8, "roughness_tex_amount": 0.7,
		"specular_value": 0.5, "grime_height": 1.1, "grime_strength": 0.35,
		"weathering": 0.35, "streaks": 0.25,
	}
	match kind:
		"roof":
			# Fired glaze reads deeper and less candy-bright than the flat GLB color.
			tint = c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance()), 0.22).darkened(0.12)
			params.merge({"tex_color": 0.4, "tile_meters": 2.0, "normal_strength": 1.15,
				"roughness_value": 0.42, "roughness_tex_amount": 0.55, "specular_value": 0.6,
				"metallic_value": 0.0, "grime_strength": 0.0, "streaks": 0.1}, true)
		"wood":
			params.merge({"tex_color": 0.1, "detail_contrast": 0.45, "tile_meters": 2.4, "detail_range": Vector2(0.7, 1.12),
				"normal_strength": 0.8, "roughness_value": 0.55, "roughness_tex_amount": 0.5,
				"metallic_value": 0.0, "weathering": 0.3}, true)
		"stone":
			params.merge({"tex_color": 0.2, "tile_meters": 2.8, "normal_strength": 1.1,
				"roughness_value": 0.86, "metallic_value": 0.0, "grime_strength": 0.45}, true)
		"jade":
			params.merge({"tex_color": 0.1, "detail_contrast": 0.6, "tile_meters": 2.8,
				"normal_strength": 0.7, "roughness_value": 0.32, "roughness_tex_amount": 0.35,
				"specular_value": 0.65, "metallic_value": 0.0, "weathering": 0.2}, true)
		"plaster":
			params.merge({"tex_color": 0.35, "detail_contrast": 0.65, "tile_meters": 3.2, "normal_strength": 0.8,
				"roughness_value": 0.92, "metallic_value": 0.0, "streaks": 0.4}, true)
		"bark":
			tint = c.darkened(0.25)
			params.merge({"tex_color": 0.6, "detail_contrast": 1.1, "tile_meters": 1.6,
				"normal_strength": 1.25, "roughness_value": 0.95, "metallic_value": 0.0,
				"specular_value": 0.3, "grime_height": 0.8, "grime_strength": 0.4, "streaks": 0.0}, true)
		"cosmic":
			params.merge({"tex_color": 0.5, "tile_meters": 4.5, "normal_strength": 1.1,
				"roughness_value": 0.6, "streaks": 0.0, "grime_strength": 0.2}, true)
		"gold":
			params.merge({"metallic_value": clampf(src.metallic, 0.7, 0.92), "roughness_value": 0.3,
				"weathering": 0.3, "streaks": 0.1, "grime_strength": 0.15, "specular_value": 0.5}, true)
		_:
			params.merge({"roughness_value": src.roughness, "weathering": 0.25}, true)
	var maps := _texture_set(kind)
	mat.set_shader_parameter("use_textures", not maps.is_empty())
	if not maps.is_empty():
		mat.set_shader_parameter("albedo_tex", maps[0])
		mat.set_shader_parameter("normal_tex", maps[1])
		mat.set_shader_parameter("roughness_tex", maps[2])
		var mean: Color = _TEX_MEANS.get("stone" if kind == "jade" else kind, Color(0.5, 0.5, 0.5))
		mat.set_shader_parameter("tex_mean_srgb", Vector3(mean.r, mean.g, mean.b))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("emission_color", emission)
	mat.set_shader_parameter("emission_energy", emission_energy)
	for p in params:
		mat.set_shader_parameter(p, params[p])
	_arch_mats[key] = mat
	return mat

static func _relative_xform(root: Node, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf

static func _model_bounds(root: Node, instances: Array[MeshInstance3D]) -> AABB:
	var out := AABB()
	var first := true
	for mi in instances:
		if mi.mesh == null:
			continue
		var box := _relative_xform(root, mi) * mi.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out

## Fraction of face area that is horizontal vs vertical, plus where the surface
## sits within the whole model. Cached per mesh surface.
static func _surface_stats(mi: MeshInstance3D, si: int, root: Node, bounds: AABB) -> Dictionary:
	var key := "%d:%d" % [mi.mesh.get_instance_id(), si]
	var face: Dictionary
	if _stat_cache.has(key):
		face = _stat_cache[key]
	else:
		face = _face_fractions(mi.mesh, si)
		_stat_cache[key] = face
	var box := _relative_xform(root, mi) * mi.mesh.get_aabb()
	var h := maxf(bounds.size.y, 0.001)
	var out := face.duplicate()
	out["model_height"] = bounds.size.y
	return out

static func _face_fractions(mesh: Mesh, si: int) -> Dictionary:
	var arrays := mesh.surface_get_arrays(si)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var tri_count: int = idx.size() / 3 if not idx.is_empty() else verts.size() / 3
	var flat := 0.0
	var side := 0.0
	var total := 0.0
	for t in tri_count:
		var a: Vector3 = verts[idx[t * 3]] if not idx.is_empty() else verts[t * 3]
		var b: Vector3 = verts[idx[t * 3 + 1]] if not idx.is_empty() else verts[t * 3 + 1]
		var c: Vector3 = verts[idx[t * 3 + 2]] if not idx.is_empty() else verts[t * 3 + 2]
		var cr := (b - a).cross(c - a)
		var area := cr.length() * 0.5
		if area <= 0.0:
			continue
		total += area
		if absf(cr.y / (area * 2.0)) > 0.35:
			flat += area
		else:
			side += area
	if total <= 0.0:
		return {"flat": 0.0, "side": 0.0}
	return {"flat": flat / total, "side": side / total}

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

const DETAIL := {"scales":"dragon_scales","fur":"beast_fur","lava":"lava_crust",
	"ice":"crystal_ice","bronze":"aged_bronze","moss_stone":"mossy_stone"}

static func detail_material(src: StandardMaterial3D,family: String) -> StandardMaterial3D:
	var path := "res://assets/textures/pbr_details/"+String(DETAIL[family])
	var mat := src.duplicate() as StandardMaterial3D
	if not mat.albedo_texture:
		mat.albedo_texture = load(path+"_albedo.png")
	if not mat.normal_texture:
		mat.normal_enabled = true
		mat.normal_texture = load(path+"_normal.png")
	if not mat.roughness_texture:
		mat.roughness_texture = load(path+"_roughness.png")
	if not mat.emission_enabled:
		mat.emission_enabled = true
		mat.emission_texture = load(path+"_emissive.png")
	return mat

# Imported glTF can retain COLOR_0 without enabling it on the material.
# Only opt in on painted meshes in the two generated packs.
static func use_painted_colors(part: MeshInstance3D) -> void:
	if not part.mesh or not part.mesh.resource_path.begins_with("res://assets/models/"):
		return
	for i in part.mesh.get_surface_count():
		var mat := part.get_active_material(i) as StandardMaterial3D
		if mat and not mat.vertex_color_use_as_albedo and part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
			mat.vertex_color_use_as_albedo = true
