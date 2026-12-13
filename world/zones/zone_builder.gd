class_name ZoneBuilder
extends RefCounted
## Builds 4 MASSIVE (3x-6x Scale) HH3D Xianxia Biomes with Normal-Mapped PBR Terrain,
## 360° Ink-Wash Mountain Horizons, Volumetric God-Rays, Drifting Valley Mist Ribbons,
## 3D Waterfalls, Fluttering Sect Banners, Lantern Streets, Sampan Boats, Iron Chains,
## Shattered Celestial Palace Ruins, Starlight Bridges & Distant Fractured Planets!

const TERRAIN_SHADER := preload("res://shaders/terrain_xianxia.gdshader")
const WATER_SHADER := preload("res://shaders/river_water.gdshader")
const WATERFALL_SHADER := preload("res://shaders/waterfall_cascade.gdshader")
const MIST_SHADER := preload("res://shaders/mountain_mist_ribbon.gdshader")
const GODRAY_SHADER := preload("res://shaders/god_ray_beam.gdshader")
const HORIZON_SHADER := preload("res://shaders/ink_horizon_mountains.gdshader")
const BRIDGE_SHADER := preload("res://shaders/starlight_bridge.gdshader")

const TEX_BAMBOO := preload("res://assets/textures/tex_bamboo_floor.png")
const NRM_BAMBOO := preload("res://assets/textures/tex_bamboo_floor_normal.png")
const TEX_COURTYARD := preload("res://assets/textures/tex_courtyard_stone.png")
const TEX_SWORD_GRAVE := preload("res://assets/textures/tex_sword_grave_earth.png")
const NRM_SWORD_GRAVE := preload("res://assets/textures/tex_sword_grave_earth_normal.png")
const TEX_COSMIC := preload("res://assets/textures/tex_cosmic_asteroid.png")
const NRM_COSMIC := preload("res://assets/textures/tex_cosmic_asteroid_normal.png")
const TEX_CLIFF := preload("res://assets/textures/tex_xianxia_cliff.png")
const NRM_CLIFF := preload("res://assets/textures/tex_xianxia_cliff_normal.png")

static func build_zone(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	var biome: String = String(zdict.get("biome", "bamboo_courtyard"))
	if biome in RealmZones.FIELDS:
		RealmExpedition.build(parent,spec,catalog)
		return
	match biome:
		"lotus_isle":
			var garden := LotusIsle.new()
			parent.add_child(garden)
			garden.build(spec,catalog)
		"bamboo_courtyard":
			_build_bamboo_courtyard(parent, zdict, spec, catalog)
		"bamboo_town":
			_build_bamboo_town(parent, zdict, spec, catalog)
		"sword_graveyard":
			_build_sword_graveyard(parent, zdict, spec, catalog)
		"snow_peak":
			_build_snow_peak(parent, zdict, spec, catalog)
		"blood_sea":
			_build_blood_sea(parent, zdict, spec, catalog)
		"ancient_ruins":
			_build_ancient_ruins(parent, zdict, spec, catalog)
		"cosmic_battlefield":
			_build_cosmic_battlefield(parent, spec, catalog)
		"celestial_realm", "demon_realm":
			RealmBuilder.build(parent, zdict, catalog)

# ==============================================================================
# SHARED HH3D TERRAIN, INK HORIZON, WATERFALL, GOD-RAY & MIST RIBBON HELPERS
# ==============================================================================
static func _build_terrain_mesh(
	parent: Node3D,
	spec: WorldSpec,
	size_m: float,
	divs: int,
	ground_tex: Texture2D,
	ground_nrm: Texture2D,
	cliff_tex: Texture2D,
	path_tex: Texture2D = null,
	use_path_tex: bool = false
) -> void:
	var step := size_m / float(divs)
	var rows := divs + 1
	var height_samples := PackedFloat32Array()
	height_samples.resize(rows * rows)

	for gz in range(rows):
		for gx in range(rows):
			var wx := (float(gx) - float(divs) * 0.5) * step
			var wz := (float(gz) - float(divs) * 0.5) * step
			height_samples[gz * rows + gx] = spec.expedition.floor_at(wx,wz) if spec.expedition else spec.sample_height(wx, wz)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(rows * rows)
	norms.resize(rows * rows)
	cols.resize(rows * rows)
	uvs.resize(rows * rows)

	for gz in range(rows):
		for gx in range(rows):
			var idx := gz * rows + gx
			var wx := (float(gx) - float(divs) * 0.5) * step
			var wz := (float(gz) - float(divs) * 0.5) * step
			var h := height_samples[idx]
			verts[idx] = Vector3(wx, h, wz)
			uvs[idx] = Vector2(float(gx) / float(divs), float(gz) / float(divs))

			var hx0 := spec.sample_height(wx - step, wz)
			var hx1 := spec.sample_height(wx + step, wz)
			var hz0 := spec.sample_height(wx, wz - step)
			var hz1 := spec.sample_height(wx, wz + step)
			norms[idx] = Vector3(hx0 - hx1, 2.0 * step, hz0 - hz1).normalized()

			var path_w := spec.sample_path_weight(wx, wz)
			var lush_w := clampf((h + 0.5) * 0.35, 0.0, 1.0)
			cols[idx] = Color(path_w, 0.0, lush_w, 1.0)

	var indices := PackedInt32Array()
	indices.resize(divs * divs * 6)
	var ptr := 0
	for gz in range(divs):
		for gx in range(divs):
			var a := gz * rows + gx
			var b := a + 1
			var d := a + rows
			var e := d + 1
			indices[ptr] = a; ptr += 1
			indices[ptr] = b; ptr += 1
			indices[ptr] = d; ptr += 1
			indices[ptr] = b; ptr += 1
			indices[ptr] = e; ptr += 1
			indices[ptr] = d; ptr += 1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var tangents := PackedFloat32Array()
	tangents.resize(norms.size() * 4)
	for i in norms.size():
		var t := Vector3.FORWARD.cross(norms[i]).normalized()
		tangents[i * 4] = t.x
		tangents[i * 4 + 1] = t.y
		tangents[i * 4 + 2] = t.z
		tangents[i * 4 + 3] = -1.0
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var t_mat := ShaderMaterial.new()
	t_mat.shader = TERRAIN_SHADER
	t_mat.set_shader_parameter("water_level", spec.water_level)
	t_mat.set_shader_parameter("ground_albedo", ground_tex)
	t_mat.set_shader_parameter("ground_normal", ground_nrm)
	var grounds := {"snow_peak":"lake_granite","ancient_ruins":"mossy_stone","blood_sea":"lava_crust","sword_graveyard":"lake_slate"}
	if spec.expedition or grounds.has(spec.biome):
		var maps := spec.expedition.ground_path() if spec.expedition else GardenBatch.MAPS+String(grounds[spec.biome])
		t_mat.set_shader_parameter("ground_albedo",load(maps+"_albedo.png"))
		t_mat.set_shader_parameter("ground_normal",load(maps+"_normal.png"))
		t_mat.set_shader_parameter("detail_ground",true)
		t_mat.set_shader_parameter("ground_rough",load(maps+"_roughness.png"))
		t_mat.set_shader_parameter("ground_glow",load(maps+"_emissive.png"))
	t_mat.set_shader_parameter("cliff_albedo", cliff_tex)
	t_mat.set_shader_parameter("cliff_normal", NRM_CLIFF)
	t_mat.set_shader_parameter("normal_strength", 0.92)
	if use_path_tex and path_tex != null:
		t_mat.set_shader_parameter("path_albedo", path_tex)
		t_mat.set_shader_parameter("use_path_albedo", 1.0)
	else:
		t_mat.set_shader_parameter("use_path_albedo", 0.0)
	t_mat.set_shader_parameter("green_ground", 1.0 if spec.biome in ["bamboo_courtyard","bamboo_town","ancient_ruins"] else 0.0)
	Events.surface_created.emit(t_mat, spec.half_extent)
	terrain_mesh.surface_set_material(0, t_mat)

	var mi := MeshInstance3D.new()
	mi.name = "BiomeTerrainMesh"
	mi.mesh = terrain_mesh
	parent.add_child(mi)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	if spec.expedition:
		var collider := CollisionShape3D.new()
		collider.shape = terrain_mesh.create_trimesh_shape()
		body.add_child(collider)
		return
	var h_shape := HeightMapShape3D.new()
	h_shape.map_width = rows
	h_shape.map_depth = rows
	h_shape.map_data = height_samples
	var cs := CollisionShape3D.new()
	cs.shape = h_shape
	cs.scale = Vector3(step, 1.0, step)
	body.add_child(cs)

static func add_ink_horizon_ring(parent: Node3D,palette: Array = ["#2F8A52", "#3F7FA0", "#5F86C8", "#8FA8E0"]) -> void:
	for i in 4:
		var radius: float = [520.0, 900.0, 1500.0, 2400.0][i]
		var ring := MeshInstance3D.new()
		ring.name = "Karst%d" % i
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = radius * (0.24 + 0.115 * i + 0.67)
		cm.radial_segments = 120
		cm.cap_top = false
		cm.cap_bottom = false
		ring.mesh = cm
		ring.position.y = cm.height * 0.5 - radius * 0.762
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := ShaderMaterial.new()
		sm.shader = HORIZON_SHADER
		sm.set_shader_parameter("pigment", Color(palette[i]))
		sm.set_shader_parameter("layer_index", float(i))
		if palette.size()>4:
			sm.set_shader_parameter("mist",Color(palette[4]))
		ring.material_override = sm
		# SkyAscent spreads the ring outward as the player climbs.
		ring.add_to_group(&"ink_horizon")
		parent.add_child(ring)

static func add_waterfall(parent: Node3D, top_pos: Vector3, width: float, drop_h: float, yaw_deg: float) -> void:
	var wf := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, drop_h)
	pm.orientation = PlaneMesh.FACE_Z
	wf.mesh = pm
	wf.position = top_pos + Vector3(0.0, -drop_h * 0.5, 0.0)
	wf.rotation_degrees = Vector3(-8.0, yaw_deg, 0.0)
	wf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wmat := ShaderMaterial.new()
	wmat.shader = WATERFALL_SHADER
	wf.material_override = wmat
	parent.add_child(wf)

	# Plunging mist foam puff at base of waterfall!
	add_mist_ribbon(parent, top_pos + Vector3(0.0, -drop_h + 1.2, 0.0), width * 2.6, 5.5, yaw_deg, Color(0.90, 0.98, 1.0), 0.48)

static func add_mist_ribbon(parent: Node3D, pos: Vector3, width: float, height: float, yaw_deg: float, col: Color, opacity: float = 0.34) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, height)
	pm.orientation = PlaneMesh.FACE_Z
	mi.mesh = pm
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = MIST_SHADER
	sm.set_shader_parameter("mist_color", col)
	sm.set_shader_parameter("opacity", opacity)
	mi.material_override = sm
	parent.add_child(mi)

static func add_god_ray(parent: Node3D, pos: Vector3, width: float, length: float, tilt_xyz: Vector3, col: Color, intensity: float = 0.24) -> void:
	var ray := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, length)
	pm.orientation = PlaneMesh.FACE_Z
	ray.mesh = pm
	ray.position = pos
	ray.rotation_degrees = tilt_xyz
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = GODRAY_SHADER
	sm.set_shader_parameter("beam_color", col)
	sm.set_shader_parameter("intensity", intensity)
	ray.material_override = sm
	parent.add_child(ray)

static func spawn_iron_chain_span(parent: Node3D, catalog: ModelCatalog, a: Vector3, b: Vector3) -> void:
	var delta := b - a
	var dist := delta.length()
	if dist < 2.0:
		return
	var chain := catalog.spawn_raw(&"iron_chain", 1.0)
	chain.position = (a + b) * 0.5
	var yaw := atan2(-delta.z, delta.x)
	var pitch := asin(clampf(delta.y / dist, -0.95, 0.95))
	chain.rotation = Vector3(0.0, yaw, pitch)
	chain.scale = Vector3(dist / 14.0, 1.0, 1.0)
	parent.add_child(chain)

static func _spawn_multimesh_scatter(parent: Node3D, node_name: String, mesh: ArrayMesh, transforms: Array[Transform3D], cast_shadows: bool = false) -> void:
	if mesh == null or transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 185.0
	parent.add_child(mmi)

static func _add_ambient_particles(
	parent: Node3D,
	pname: String,
	count: int,
	box_extents: Vector3,
	center_y: float,
	col: Color,
	hdr: float,
	vel_dir: Vector3,
	speed_min: float,
	speed_max: float,
	grav: Vector3,
	quad_size: Vector2,
	lifetime: float
) -> void:
	var gp := GPUParticles3D.new()
	gp.name = pname
	gp.amount = count
	gp.lifetime = lifetime
	gp.preprocess = lifetime * 0.65
	gp.position = Vector3(0.0, center_y, 0.0)
	gp.visibility_aabb = AABB(-box_extents - Vector3(6, 6, 6), (box_extents + Vector3(6, 6, 6)) * 2.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.direction = vel_dir
	pm.spread = 28.0
	pm.initial_velocity_min = speed_min
	pm.initial_velocity_max = speed_max
	pm.gravity = grav
	pm.scale_min = 0.7
	pm.scale_max = 1.35
	pm.color = col
	gp.process_material = pm

	var qm := SphereMesh.new()
	qm.radial_segments = 6
	qm.rings = 3
	qm.radius = quad_size.x * 0.5
	qm.height = quad_size.y
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_color = Color(col.r * hdr, col.g * hdr, col.b * hdr, col.a)
	qm.material = sm
	gp.draw_pass_1 = qm
	parent.add_child(gp)

static func _arr_col(arr: Variant) -> Color:
	if arr is Array and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return Color.WHITE

# ==============================================================================
# 1. THANH TRÚC ĐỘNG PHỦ (EXPANDED 128x128m TIỂU SƠN CỐC + THÁC NGỌC + HỒ LIÊN!)
# ==============================================================================
static func _build_bamboo_courtyard(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 144.0, 88, TEX_BAMBOO, NRM_BAMBOO, TEX_CLIFF, TEX_COURTYARD, true)
	add_ink_horizon_ring(parent)

	# 1. Tứ Hợp Viện Cổ Trang (Main Hall + Western Study Wing + Bronze Incense Brazier + Sect Banners!)
	var house := catalog.spawn_raw(&"ancient_house", 1.18)
	house.position = Vector3(0.0, spec.sample_height(0.0, -10.5) - 0.05, -10.5)
	parent.add_child(house)
	var wing_w := catalog.spawn_raw(&"ancient_house", 0.90)
	wing_w.position = Vector3(-12.5, spec.sample_height(-12.5, -2.5) - 0.05, -2.5)
	wing_w.rotation_degrees.y = 90.0
	parent.add_child(wing_w)

	for lx in [-2.8, 2.8]:
		var lgt := OmniLight3D.new()
		lgt.light_color = Color(1.0, 0.78, 0.42)
		lgt.light_energy = 2.8
		lgt.omni_range = 12.0
		lgt.position = Vector3(lx, 3.4, -7.2)
		lgt.add_to_group("world_lantern")
		parent.add_child(lgt)

	# 2 Hub NPCs right inside Thanh Trúc Động Phủ (Chưởng Môn Trưởng Lão + Đan Sư)!
	_spawn_npc(parent, catalog, spec, "npc_master", "Chưởng Môn Trưởng Lão", "tower", &"npc_master", Vector2(-5.5, -4.5), 25.0)
	_spawn_npc(parent, catalog, spec, "npc_alchemist", "Cửu Chuyển Đan Sư", "alchemy", &"npc_alchemist", Vector2(4.2, -4.5), -25.0)

	var brazier := catalog.spawn_raw(&"incense_brazier", 1.05)
	brazier.position = Vector3(0.0, spec.sample_height(0.0, -3.2), -3.2)
	parent.add_child(brazier)

	for bx in [-6.8, 6.8]:
		var ban := catalog.spawn_sect_banner(Color(0.16, 0.56, 0.46), 1.0)
		ban.position = Vector3(bx, spec.sample_height(bx, 11.5), 11.5)
		parent.add_child(ban)

	# 2. Hexagonal Jade Pavilion + Alchemy Cauldron overlooking the expanded Turquoise Lotus Lake!
	var pav := catalog.spawn_raw(&"hex_pavilion", 1.05)
	pav.position = Vector3(-11.8, spec.sample_height(-11.8, 12.0) - 0.04, 12.0)
	pav.rotation_degrees.y = 32.0
	parent.add_child(pav)

	var caul := catalog.spawn_raw(&"dan_lo", 1.12)
	caul.position = Vector3(6.8, spec.sample_height(6.8, -2.0), -2.0)
	parent.add_child(caul)

	# 3. Jade Balustrades framing courtyard overlooking the lake!
	for bz in [-4.0, 2.0, 8.0]:
		var rail := catalog.spawn_raw(&"jade_balustrade", 1.0)
		rail.position = Vector3(10.8, spec.sample_height(10.8, bz), bz)
		rail.rotation_degrees.y = 90.0
		parent.add_child(rail)

	# 4. Expanded Turquoise Lotus Lake + Wooden Footbridge + Moored Sampan Boat + 11m Cliff Waterfall!
	var lake := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(28.0, 28.0); pm.subdivide_width = 16; pm.subdivide_depth = 16
	lake.mesh = pm
	lake.position = Vector3(24.0, spec.water_level, -12.0)
	var wmat := ShaderMaterial.new(); wmat.shader = WATER_SHADER
	Events.surface_created.emit(wmat, spec.half_extent)
	lake.material_override = wmat
	parent.add_child(lake)
	LakeMirror.attach(parent,lake,wmat)

	_build_footbridges(parent,spec,catalog)
	var boat := catalog.spawn_raw(&"sampan_boat", 1.05)
	boat.position = Vector3(26.5, spec.water_level - 0.06, -6.5)
	boat.rotation_degrees.y = -38.0
	parent.add_child(boat)

	for lpos in [Vector2(21.5, -16.5), Vector2(28.5, -13.5), Vector2(22.5, -4.5)]:
		var lot := catalog.spawn_raw(&"jade_lotus", 0.38)
		lot.position = Vector3(lpos.x, spec.water_level + 0.04, lpos.y)
		parent.add_child(lot)

	# Cascading Waterfall plunging from the Northeast Jade Cliff into the Lotus Lake!
	add_waterfall(parent, Vector3(31.0, 11.2, -21.5), 5.6, 11.8, -32.0)

	# 5. Elevated Northern Cliff Hermitage Pavilion (Động Bế Quan Cổ Tùng) at (0, -40)!
	var herm_pav := catalog.spawn_raw(&"hex_pavilion", 1.15)
	herm_pav.position = Vector3(0.0, spec.sample_height(0.0, -40.0) - 0.05, -40.0)
	parent.add_child(herm_pav)

	# 6. HH3D Translucent Card-Canopy Peach Blossom Trees & Cliff Pines (ZERO blob spheres!)
	for pt in [[12.5, -18.0, 1.15, 20.0], [34.0, -4.0, 1.08, -60.0], [-18.5, -14.0, 1.10, 45.0], [14.0, 22.0, 1.05, -25.0]]:
		var peach := BiomeGarden.blossom(float(pt[2]),hash(pt))
		peach.position = Vector3(float(pt[0]), spec.sample_height(float(pt[0]), float(pt[1])) - 0.1, float(pt[1]))
		peach.rotation_degrees.y = float(pt[3])
		parent.add_child(peach)
	for pn in [[-12.0, -38.0, 1.25, 30.0], [14.0, -36.0, 1.20, -40.0], [38.0, -24.0, 1.30, 80.0]]:
		var pine := catalog.spawn_hh3d_tree("pine", float(pn[2]))
		pine.position = Vector3(float(pn[0]), spec.sample_height(float(pn[0]), float(pn[1])) - 0.2, float(pn[1]))
		pine.rotation_degrees.y = float(pn[3])
		parent.add_child(pine)

	# 7. Stone Lanterns lining the courtyard & southern portal avenue
	for lp in [Vector2(-4.2, 6.0), Vector2(4.2, 6.0), Vector2(-4.2, 18.0), Vector2(4.2, 18.0), Vector2(-4.2, 29.0), Vector2(4.2, 29.0)]:
		var lan := catalog.spawn_raw(&"stone_lantern", 1.0)
		lan.position = Vector3(lp.x, spec.sample_height(lp.x, lp.y), lp.y)
		parent.add_child(lan)

	# 8. Lush 240-Cluster GPU-Instanced Bamboo Valley surrounding the 128x128m Động Phủ!
	var bamboo_mesh := catalog.extract_multimesh_array(&"bamboo_cluster")
	var rng := RandomNumberGenerator.new()
	rng.seed = 100422
	var b_xforms: Array[Transform3D] = []
	var tries := 0
	while b_xforms.size() < 240 and tries < 1400:
		tries += 1
		var bx := rng.randf_range(-58.0, 58.0)
		var bz := rng.randf_range(-56.0, 56.0)
		if Vector2(bx, bz + 2.0).length() < 16.5: continue
		if Vector2(bx - 24.0, bz + 12.0).length() < 14.5: continue
		if Vector2(bx + 28.0, bz - 12.0).length() < 12.0: continue
		if Vector2(bx, bz + 40.0).length() < 11.0: continue
		if absf(bx) < 5.5 and bz > 6.0 and bz < 44.0: continue
		var by := spec.sample_height(bx, bz)
		if by <= spec.water_level + 0.2 or spec.on_bridge_approach(bx,bz): continue
		var sc := rng.randf_range(0.92, 1.48)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))).scaled(Vector3.ONE * sc)
		b_xforms.append(Transform3D(basis, Vector3(bx, by - 0.15, bz)))
	_spawn_multimesh_scatter(parent, "DongPhuBamboo240", bamboo_mesh, b_xforms)

	# 9. Golden Sunbeams (God Rays) & Soft Valley Mist Ribbons!
	add_god_ray(parent, Vector3(-14.0, 9.5, 4.0), 8.5, 20.0, Vector3(12.0, 35.0, -28.0), Color(1.0, 0.92, 0.68), 0.22)
	add_god_ray(parent, Vector3(18.0, 10.5, -16.0), 9.5, 22.0, Vector3(10.0, 35.0, -28.0), Color(1.0, 0.94, 0.72), 0.24)
	add_mist_ribbon(parent, Vector3(24.0, 1.8, -12.0), 32.0, 5.0, 18.0, Color(0.84, 0.96, 0.92), 0.30)
	add_mist_ribbon(parent, Vector3(0.0, 3.5, -28.0), 46.0, 6.5, 0.0, Color(0.86, 0.92, 0.88), 0.28)
	_add_ambient_particles(parent, "JadeFireflies", 120, Vector3(42.0, 5.0, 42.0), 3.2, Color(0.70, 1.0, 0.74, 0.85), 1.9, Vector3(0.2, 0.4, 0.1), 0.2, 0.7, Vector3(0.0, 0.06, 0.0), Vector2(0.14, 0.14), 4.8)

# ==============================================================================
# 2. TRÚC HẢI CỔ TRẤN (EXPANDED 320x320m ANCIENT LANTERN TOWN + 650 BAMBOO SEA!)
# ==============================================================================
static func _build_footbridges(parent: Node3D,spec: WorldSpec,catalog: ModelCatalog) -> void:
	var reach := spec.bridge_reach()
	var width := WorldSpec.BRIDGE_HALF_WIDTH
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = preload("res://assets/textures/pbr_details/lake_granite_albedo.png")
	stone.normal_enabled = true
	stone.normal_texture = preload("res://assets/textures/pbr_details/lake_granite_normal.png")
	stone.roughness_texture = preload("res://assets/textures/pbr_details/lake_granite_roughness.png")
	for center in spec.bridge_centers:
		var base := Vector3(center.x,0,center.y)
		var bridge := catalog.spawn_raw(&"wooden_bridge",WorldSpec.BRIDGE_SCALE)
		# forge_wooden_footbridge builds a 9.6 m deck with 10 cm planks.
		bridge.scale.x *= reach/(4.8*WorldSpec.BRIDGE_SCALE)
		bridge.position = base+Vector3.UP*(spec.bridge_deck(reach)-.10*WorldSpec.BRIDGE_SCALE)
		bridge.name = "Footbridge_"+str(int(center.y))
		parent.add_child(bridge)
		# A continuous strip follows the arch, with no gaps between boards.
		var faces := PackedVector3Array()
		for i in WorldSpec.BRIDGE_SEGMENTS:
			var x0 := lerpf(-reach,reach,float(i)/WorldSpec.BRIDGE_SEGMENTS)
			var x1 := lerpf(-reach,reach,float(i+1)/WorldSpec.BRIDGE_SEGMENTS)
			var a := Vector3(x0,spec.bridge_deck(x0),-width)
			var b := Vector3(x1,spec.bridge_deck(x1),-width)
			var across := Vector3.BACK*width*2
			faces.append_array(PackedVector3Array([a,b,a+across,b,b+across,a+across]))
		var deck := ConcavePolygonShape3D.new()
		deck.set_faces(faces)
		RealmBuilder._static_body(parent,deck,Transform3D(Basis.IDENTITY,base))
		for side in [-1,1]:
			var x: float = side*reach*.72
			var top := spec.bridge_deck(x)-.17
			var bottom := spec.sample_height(center.x+x,center.y)-.75
			RealmBuilder._block(parent,base+Vector3(x,(top+bottom)*.5,0),Vector3(1.15,top-bottom,3.14),stone,0,false)

static func _build_bamboo_town(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 340.0, 170, TEX_BAMBOO, NRM_BAMBOO, TEX_CLIFF, TEX_COURTYARD, true)
	add_ink_horizon_ring(parent)

	# 1. Wide Winding Jade Spirit River running 320m north-south
	var river := MeshInstance3D.new()
	var rm := PlaneMesh.new(); rm.size = Vector2(28.0, 320.0); rm.subdivide_width = 16; rm.subdivide_depth = 72
	river.mesh = rm
	river.position = Vector3(5.5, spec.water_level, 0.0)
	var wmat := ShaderMaterial.new(); wmat.shader = WATER_SHADER
	Events.surface_created.emit(wmat, spec.half_extent)
	river.material_override = wmat
	parent.add_child(river)
	LakeMirror.attach(parent,river,wmat)

	# 2. Three Arched Wooden Footbridges + Moored Wooden Sampan Boats + White-Jade Lotuses!
	_build_footbridges(parent,spec,catalog)

	for bcfg in [[8.5, 8.0, 18.0], [3.5, -22.0, -24.0], [7.8, 42.0, 12.0], [4.0, -54.0, 28.0]]:
		var boat := catalog.spawn_raw(&"sampan_boat", 1.10)
		boat.position = Vector3(float(bcfg[0]), spec.water_level + 0.08, float(bcfg[1]))
		boat.rotation_degrees.y = float(bcfg[2])
		parent.add_child(boat)

	for lpos in [Vector2(6.0, 14.0), Vector2(4.2, -16.0), Vector2(7.5, 34.0), Vector2(5.0, -48.0), Vector2(6.8, -28.0)]:
		var lot := catalog.spawn_raw(&"jade_lotus", 0.38)
		lot.position = Vector3(lpos.x, spec.water_level + 0.04, lpos.y)
		parent.add_child(lot)

	# 3. Bustling 14-House Ancient Chinese Town Street + 5 Hanging Crimson Lantern Garlands!
	var houses := [
		[-34.5, 36.0, 90.0, 1.08], [-34.5, 22.0, 90.0, 1.12], [-34.5, 8.0, 90.0, 1.05],
		[-34.5, -6.0, 90.0, 1.15], [-34.5, -20.0, 90.0, 1.06], [-34.5, -34.0, 90.0, 1.10],
		[-34.5, -48.0, 90.0, 1.04],
		[-13.5, 34.0, -90.0, 1.02], [-13.5, 14.0, -90.0, 1.06], [-13.5, -14.0, -90.0, 1.04],
		[-13.5, -28.0, -90.0, 1.08], [-13.5, -46.0, -90.0, 1.00],
		[-82.0, -46.0, 35.0, 1.05], [-92.0, -38.0, -25.0, 0.96], # Western Mountain Bandit Stronghold!
	]
	for idx in range(houses.size()):
		var hc: Array = houses[idx]
		var hx: float = hc[0]; var hz: float = hc[1]
		var house := catalog.spawn_raw(&"ancient_house", float(hc[3]))
		house.position = Vector3(hx, spec.sample_height(hx, hz) - 0.06, hz)
		house.rotation_degrees.y = float(hc[2])
		parent.add_child(house)
		if idx < 12 and idx % 2 == 0:
			var hl := OmniLight3D.new()
			hl.light_color = Color(1.0, 0.74, 0.36)
			hl.light_energy = 3.0
			hl.omni_range = 15.0
			hl.position = Vector3(hx + (4.5 if hx < -24.0 else -4.5), 3.6, hz)
			hl.add_to_group("world_lantern")
			parent.add_child(hl)

	# 5 Interactive High-Poly Hub NPCs + Market Stalls along Trúc Hải Cổ Trấn Flagstone Street!
	_spawn_npc(parent, catalog, spec, "npc_blacksmith", "Thiết Tượng Thần Rèn", "forge", &"npc_blacksmith", Vector2(-20.0, 18.0), -90.0)
	_spawn_npc(parent, catalog, spec, "npc_auctioneer", "Đấu Giá Hành Chủ", "auction", &"npc_auctioneer", Vector2(-28.0, 6.0), 90.0)
	_spawn_npc(parent, catalog, spec, "npc_banker", "Tiên Trang Chưởng Quỹ", "bank", &"npc_banker", Vector2(-20.0, -8.0), -90.0)
	_spawn_npc(parent, catalog, spec, "npc_stable", "Linh Thú Mã Phu", "mount", &"npc_stable", Vector2(-28.0, -22.0), 90.0)
	_spawn_npc(parent, catalog, spec, "npc_merchant", "Vạn Bảo Thương Nhân", "shop", &"npc_merchant", Vector2(-20.0, 32.0), -90.0)
	for ms_z in [16.0, -10.0, 30.0]:
		var stall := catalog.spawn_raw(&"market_stall", 1.0)
		stall.position = Vector3(-18.2, spec.sample_height(-18.2, ms_z), ms_z)
		stall.rotation_degrees.y = -90.0
		parent.add_child(stall)

	# 5 Drooping Crimson Palace Lantern Garlands strung right across the Ancient Town Street!
	for gz in [28.0, 12.0, -4.0, -20.0, -36.0]:
		var gar := catalog.spawn_raw(&"lantern_string", 1.35)
		gar.position = Vector3(-24.0, 0.4, gz)
		parent.add_child(gar)

	# 4. Four Hexagonal Pavilions, Sect Banners & HH3D Peach Blossom Trees!
	for pcfg in [[-11.0, 2.0, 1.05], [26.0, 8.0, 1.05], [76.0, -68.0, 1.10], [-24.0, -62.0, 1.12]]:
		var pav := catalog.spawn_raw(&"hex_pavilion", float(pcfg[2]))
		var px: float = pcfg[0]; var pz: float = pcfg[1]
		pav.position = Vector3(px, spec.sample_height(px, pz) - 0.05, pz)
		parent.add_child(pav)

	for bpos in [[-18.0, 38.0], [-30.0, 38.0], [-18.0, -52.0], [-30.0, -52.0]]:
		var ban := catalog.spawn_sect_banner(Color(0.80, 0.16, 0.14), 1.08)
		ban.position = Vector3(float(bpos[0]), spec.sample_height(float(bpos[0]), float(bpos[1])), float(bpos[1]))
		parent.add_child(ban)

	for pt in [[-10.0, 28.0, 1.12], [-10.0, -18.0, 1.08], [22.0, -14.0, 1.15], [74.0, -56.0, 1.25], [88.0, 50.0, 1.20]]:
		var peach := BiomeGarden.blossom(float(pt[2]),hash(pt))
		peach.position = Vector3(float(pt[0]), spec.sample_height(float(pt[0]), float(pt[1])) - 0.1, float(pt[1]))
		parent.add_child(peach)

	# 5. Towering 18m Cliff Waterfall in the Northeast Bamboo Gorge (Thác Bạc Trúc Lâm)!
	add_waterfall(parent, Vector3(92.0, 17.5, -62.0), 8.5, 16.5, -40.0)

	# 6. MASSIVE 650-CLUSTER GPU-INSTANCED BAMBOO SEA (BIỂN TRÚC NGÀN NĂM — 320x320m)!
	var bamboo_mesh := catalog.extract_multimesh_array(&"bamboo_cluster")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026889
	var b_xforms: Array[Transform3D] = []
	var attempts := 0
	while b_xforms.size() < 650 and attempts < 3600:
		attempts += 1
		var bx := rng.randf_range(-148.0, 148.0)
		var bz := rng.randf_range(-148.0, 148.0)
		if bx > -42.0 and bx < 16.0 and absf(bz) < 62.0: continue # Town + River strip
		if Vector2(bx - 84.0, bz + 82.0).length() < 12.0: continue # Jade Portal
		if Vector2(bx - 94.0, bz - 62.0).length() < 13.0: continue # Boss clearing
		if Vector2(bx + 86.0, bz + 44.0).length() < 14.0: continue # Bandit camp
		var by := spec.sample_height(bx, bz)
		if by <= spec.water_level + 0.25 or spec.on_bridge_approach(bx,bz): continue
		var sc := rng.randf_range(0.95, 1.65)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05))).scaled(Vector3.ONE * sc)
		b_xforms.append(Transform3D(basis, Vector3(bx, by - 0.18, bz)))
	_spawn_multimesh_scatter(parent, "TrucHaiBambooSea650", bamboo_mesh, b_xforms)

	# 7. Autumn Golden Sunbeams (God Rays) & Drifting Bamboo Valley Mist Ribbons!
	for gr in [Vector3(24.0, 12.0, 10.0), Vector3(54.0, 14.0, -18.0), Vector3(-24.0, 11.0, 4.0), Vector3(76.0, 15.0, -64.0)]:
		add_god_ray(parent, gr, 11.5, 26.0, Vector3(14.0, 45.0, -32.0), Color(1.0, 0.85, 0.52), 0.24)
	for mr in [[Vector3(6.0, 2.2, 10.0), 48.0, 0.0], [Vector3(56.0, 4.2, -16.0), 64.0, 25.0], [Vector3(-64.0, 5.0, -34.0), 58.0, -20.0]]:
		add_mist_ribbon(parent, mr[0] as Vector3, float(mr[1]), 7.5, float(mr[2]), Color(0.90, 0.84, 0.72), 0.28)

	_add_ambient_particles(parent, "DriftingBambooLeaves", 220, Vector3(110.0, 10.0, 110.0), 8.0, Color(0.58, 0.88, 0.36, 0.90), 1.35, Vector3(-1.0, -0.45, 0.35).normalized(), 1.4, 2.8, Vector3(0.0, -0.35, 0.0), Vector2(0.26, 0.11), 6.5)

# ==============================================================================
# 3. THÁI CỔ KIẾM MỘ (EXPANDED 280x280m — 380+ PLANTED SWORDS + 34m COLOSSUS!)
# ==============================================================================
static func _build_sword_graveyard(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 300.0, 108, TEX_SWORD_GRAVE, NRM_SWORD_GRAVE, TEX_CLIFF, TEX_COURTYARD, false)
	add_ink_horizon_ring(parent)

	# 1. Monumental 34m Shattered Ancient Divine Greatsword + 2 Secondary Broken Colossus Blades in valleys!
	var colossus := catalog.spawn_raw(&"colossus_sword", 1.55)
	colossus.position = Vector3(0.0, spec.sample_height(0.0, -18.0) - 0.6, -18.0)
	parent.add_child(colossus)
	var sword_lgt := OmniLight3D.new()
	sword_lgt.light_color = Color(0.62, 0.88, 1.0)
	sword_lgt.light_energy = 6.5
	sword_lgt.omni_range = 34.0
	sword_lgt.position = Vector3(0.0, 12.0, -15.0)
	parent.add_child(sword_lgt)

	for sub_sw in [[-62.0, 8.0, 0.92, 42.0], [64.0, -22.0, 0.98, -55.0]]:
		var sc_sw := catalog.spawn_raw(&"colossus_sword", float(sub_sw[2]))
		sc_sw.position = Vector3(float(sub_sw[0]), spec.sample_height(float(sub_sw[0]), float(sub_sw[1])) - 0.5, float(sub_sw[1]))
		sc_sw.rotation_degrees.y = float(sub_sw[3])
		parent.add_child(sc_sw)

	# 2. Ceremonial Avenue of 14 Ancient Sword Steles + Bronze Incense Braziers!
	for sz in [62.0, 44.0, 26.0, -40.0, -62.0]:
		for sx in [-9.5, 9.5]:
			var st := catalog.spawn_raw(&"sword_stele", 1.22)
			st.position = Vector3(sx, spec.sample_height(sx, sz) - 0.15, sz)
			st.rotation_degrees.y = 90.0 if sx < 0.0 else -90.0
			parent.add_child(st)
	for i in range(6):
		var a := (TAU / 6.0) * float(i) + 0.45
		var br := catalog.spawn_raw(&"incense_brazier", 1.20)
		br.position = Vector3(cos(a) * 21.0, spec.sample_height(cos(a) * 21.0, sin(a) * 21.0), sin(a) * 21.0)
		parent.add_child(br)

	# 3. 380+ Vertically Planted Ancient Swords carpeting the 280x280m Graveyard Valleys!
	var rng := RandomNumberGenerator.new()
	rng.seed = 999771
	var dark_sw := catalog.extract_multimesh_array(&"sword_u_minh")
	var jade_sw := catalog.extract_multimesh_array(&"sword_thanh_lien")
	var fire_sw := catalog.extract_multimesh_array(&"sword_xich_viem")
	var dark_xf: Array[Transform3D] = []
	var jade_xf: Array[Transform3D] = []
	var fire_xf: Array[Transform3D] = []

	for idx in range(385):
		var r := rng.randf_range(16.0, 118.0)
		var ang := rng.randf() * TAU
		var sx := cos(ang) * r
		var sz := sin(ang) * r
		if absf(sx) < 7.5 and absf(sz) < 88.0: continue
		var sy := spec.sample_height(sx, sz)
		var sc := rng.randf_range(1.15, 2.85)
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.22, 0.22)) * Basis(Vector3.FORWARD, rng.randf_range(-0.20, 0.20))
		basis = basis.scaled(Vector3.ONE * sc)
		var xf := Transform3D(basis, Vector3(sx, sy + sc * 0.35, sz))
		if idx % 5 == 0:
			fire_xf.append(xf)
		elif idx % 3 == 0:
			jade_xf.append(xf)
		else:
			dark_xf.append(xf)

	_spawn_multimesh_scatter(parent, "PlantedDarkSwords", dark_sw, dark_xf)
	_spawn_multimesh_scatter(parent, "PlantedJadeSwords", jade_sw, jade_xf)
	_spawn_multimesh_scatter(parent, "PlantedBloodSwords", fire_sw, fire_xf)

	# 4. Cold Mist Ribbons, Silver Moonlight God-Rays, Slanting Rain & Rising Sword Intent!
	for mr in [[Vector3(0.0, 3.2, 22.0), 75.0, 0.0], [Vector3(-48.0, 4.5, 0.0), 82.0, 32.0], [Vector3(52.0, 4.5, -18.0), 82.0, -28.0]]:
		add_mist_ribbon(parent, mr[0] as Vector3, float(mr[1]), 9.0, float(mr[2]), Color(0.55, 0.68, 0.80), 0.34)
	add_god_ray(parent, Vector3(0.0, 16.0, -14.0), 16.0, 34.0, Vector3(8.0, 0.0, -16.0), Color(0.68, 0.88, 1.0), 0.20)
	_add_ambient_particles(parent, "GraveyardRain", 320, Vector3(85.0, 14.0, 85.0), 18.0, Color(0.70, 0.80, 0.90, 0.44), 1.25, Vector3(-0.14, -1.0, 0.08).normalized(), 18.0, 25.0, Vector3(0.0, -6.0, 0.0), Vector2(0.05, 1.20), 1.5)
	_add_ambient_particles(parent, "SwordIntentWisps", 140, Vector3(72.0, 4.0, 72.0), 3.0, Color(0.68, 0.94, 1.0, 0.85), 2.3, Vector3(0.0, 1.0, 0.0), 0.6, 1.8, Vector3(0.0, 0.25, 0.0), Vector2(0.16, 0.44), 3.8)

# ==============================================================================
# 4. TINH KHÔNG CỔ CHIẾN TRƯỜNG (640x640m — 16 CONTINENTS, PALACE RUINS, BRIDGES & PLANETS!)
# ==============================================================================
static func _build_cosmic_battlefield(parent: Node3D, spec: WorldSpec, catalog: ModelCatalog) -> void:
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_texture = TEX_COSMIC
	deck_mat.normal_enabled = true
	deck_mat.normal_texture = NRM_COSMIC
	deck_mat.normal_scale = 1.25
	deck_mat.uv1_scale = Vector3(3.6, 3.6, 1.0)
	deck_mat.roughness = 0.56
	deck_mat.metallic = 0.28
	deck_mat.emission_enabled = true
	deck_mat.emission_texture = TEX_COSMIC
	deck_mat.emission = Color(0.42, 0.62, 0.96)
	deck_mat.emission_energy_multiplier = 0.26

	# 1. 16 Sculpted Floating Shattered Continents & Monumental Ancient Celestial Palace Ruins!
	for idx in range(spec.cosmic_islands.size()):
		var isl: Dictionary = spec.cosmic_islands[idx]
		var ipos: Vector3 = isl["pos"] as Vector3
		var irad: float = float(isl["radius"])
		var iscale: float = float(isl["scale"])
		var tag: String = String(isl.get("tag", ""))

		var isl_node := Node3D.new()
		isl_node.name = "CosmicContinent_%d_%s" % [idx, tag]
		isl_node.position = ipos
		parent.add_child(isl_node)

		var rock := catalog.spawn_raw(&"cosmic_island", iscale)
		rock.position = Vector3(0.0, -0.06, 0.0)
		rock.rotation_degrees.y = float(idx) * 47.0
		isl_node.add_child(rock)

		var top_disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = irad * 0.88
		cyl.bottom_radius = irad * 0.92
		cyl.height = 0.16
		cyl.radial_segments = 28
		top_disc.mesh = cyl
		top_disc.material_override = deck_mat
		top_disc.position = Vector3(0.0, -0.02, 0.0)
		isl_node.add_child(top_disc)

		var sbody := StaticBody3D.new()
		sbody.collision_layer = 1; sbody.collision_mask = 0
		var cs := CollisionShape3D.new()
		var csh := CylinderShape3D.new(); csh.radius = irad; csh.height = 0.65
		cs.shape = csh; sbody.add_child(cs)
		sbody.position = Vector3(0.0, -0.32, 0.0)
		isl_node.add_child(sbody)

		if idx < 8:
			var lgt := OmniLight3D.new()
			lgt.light_color = Color(0.55, 0.74, 1.0) if idx % 2 == 0 else Color(0.80, 0.48, 1.0)
			lgt.light_energy = 3.6
			lgt.omni_range = irad * 2.5
			lgt.position = Vector3(0.0, 4.4, 0.0)
			isl_node.add_child(lgt)

		# Monumental Ancient Celestial Palace Ruins & Colossus Swords crowning key continents!
		if tag == "north_boss":
			var ruin := catalog.spawn_raw(&"cosmic_ruin", 1.45)
			ruin.position = Vector3(0.0, 0.0, -8.5)
			isl_node.add_child(ruin)
			var boss_sw := catalog.spawn_raw(&"colossus_sword", 1.42)
			boss_sw.position = Vector3(7.5, -0.4, -5.0)
			isl_node.add_child(boss_sw)
		elif tag in ["east_palace", "west_palace", "far_east_ruin", "far_west_ruin"]:
			var ruin := catalog.spawn_raw(&"cosmic_ruin", 1.08)
			ruin.position = Vector3(0.0, 0.0, -3.5)
			ruin.rotation_degrees.y = -32.0 if "east" in tag else 32.0
			isl_node.add_child(ruin)
		elif tag == "sovereign_center":
			for sx in [-7.8, 7.8]:
				var st := catalog.spawn_raw(&"sword_stele", 1.05)
				st.position = Vector3(sx, 0.0, -5.5)
				isl_node.add_child(st)
				var ban := catalog.spawn_sect_banner(Color(0.32, 0.22, 0.72), 1.15)
				ban.position = Vector3(sx * 1.15, 0.0, 4.5)
				isl_node.add_child(ban)
		elif tag in ["bridge_hub", "south_outpost"]:
			var braz := catalog.spawn_raw(&"incense_brazier", 1.25)
			braz.position = Vector3(0.0, 0.0, 0.0)
			isl_node.add_child(braz)

	# 2. Translucent Celestial Starlight Bridges (Tinh Quang Kiều) connecting main continents!
	var bmat := ShaderMaterial.new()
	bmat.shader = BRIDGE_SHADER
	for sb in spec.starlight_bridges:
		var a: Vector3 = sb["a"] as Vector3
		var b: Vector3 = sb["b"] as Vector3
		var diff := b - a
		var blen := diff.length()
		var bridge := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(float(sb["half_w"]) * 2.0, blen)
		bridge.mesh = pm
		bridge.position = (a + b) * 0.5
		bridge.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
		bridge.material_override = bmat
		bridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(bridge)
		# Walkable bridge collider!
		var sbcol := StaticBody3D.new()
		sbcol.collision_layer = 1; sbcol.collision_mask = 0
		var bcs := CollisionShape3D.new()
		var bx := BoxShape3D.new(); bx.size = Vector3(float(sb["half_w"]) * 2.0, 0.35, blen)
		bcs.shape = bx; sbcol.add_child(bcs)
		sbcol.look_at_from_position((a + b) * 0.5 + Vector3(0.0, -0.18, 0.0), b + Vector3(0.0, -0.18, 0.0), Vector3.UP)
		parent.add_child(sbcol)

	# 3. Monumental Ancient God Iron Chains tethering neighboring shattered continents across deep space!
	spawn_iron_chain_span(parent, catalog, Vector3(12.0, -1.5, 4.0), Vector3(40.0, -2.5, 36.0))
	spawn_iron_chain_span(parent, catalog, Vector3(-12.0, -1.5, 4.0), Vector3(-38.0, -2.0, 34.0))
	spawn_iron_chain_span(parent, catalog, Vector3(58.0, 2.0, -38.0), Vector3(102.0, 4.5, -52.0))
	spawn_iron_chain_span(parent, catalog, Vector3(-60.0, 1.5, -44.0), Vector3(-106.0, 4.0, -58.0))

	# 4. TWO COLOSSAL 3D FRACTURED PLANETS WITH TILTED PLANETARY RINGS IN MID-GROUND PARALLAX!
	for pcfg in [
		[Vector3(-185.0, 42.0, -225.0), Vector3(14.0, 28.0, -18.0), 2.45],
		[Vector3(215.0, 28.0, -195.0), Vector3(-12.0, -40.0, 22.0), 1.95],
	]:
		var planet := catalog.spawn_raw(&"shattered_planet", float(pcfg[2]))
		planet.position = pcfg[0] as Vector3
		planet.rotation_degrees = pcfg[1] as Vector3
		parent.add_child(planet)

	# 5. Colossal Distant Ancient Star-Ring Ruins + Slowly Orbiting 56-Meteor Belt!
	for rcfg in [
		[Vector3(-92.0, 28.0, -120.0), Vector3(18.0, 32.0, -14.0), 2.85],
		[Vector3(98.0, 24.0, -112.0), Vector3(-16.0, -38.0, 22.0), 2.55],
	]:
		var ring := catalog.spawn_raw(&"star_void_gate", float(rcfg[2]))
		ring.position = rcfg[0] as Vector3
		ring.rotation_degrees = rcfg[1] as Vector3
		parent.add_child(ring)

	var orbit_root := Node3D.new()
	orbit_root.name = "CosmicMeteorOrbit"
	var orb_script := GDScript.new()
	orb_script.source_code = "extends Node3D\nfunc _process(delta: float) -> void:\n\trotate_y(delta * 0.024)\n"
	orb_script.reload()
	orbit_root.set_script(orb_script)
	parent.add_child(orbit_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20269991
	var island_mesh := catalog.extract_multimesh_array(&"cosmic_island")
	var m_xforms: Array[Transform3D] = []
	for i in range(56):
		var a := (TAU / 56.0) * float(i) + rng.randf_range(-0.14, 0.14)
		var dist := rng.randf_range(95.0, 265.0)
		var my := rng.randf_range(-32.0, 48.0)
		var sc := rng.randf_range(0.24, 0.85)
		var basis := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * sc)
		m_xforms.append(Transform3D(basis, Vector3(cos(a) * dist, my, sin(a) * dist)))
	_spawn_multimesh_scatter(orbit_root, "OrbitingMeteors", island_mesh, m_xforms)

	_add_ambient_particles(parent, "CosmicStardust", 260, Vector3(145.0, 28.0, 145.0), 6.0, Color(0.62, 0.86, 1.0, 0.90), 2.4, Vector3(0.4, 0.15, -0.3).normalized(), 0.3, 1.2, Vector3.ZERO, Vector2(0.20, 0.20), 7.5)

static func _spawn_npc(parent: Node3D, catalog: ModelCatalog, spec: WorldSpec, nid: String, nname: String, role: String, slot: StringName, xz: Vector2, yaw_deg: float) -> void:
	var npc := TownNpc3D.new()
	npc.position = Vector3(xz.x, spec.sample_walkable_height(xz.x, xz.y), xz.y)
	npc.rotation_degrees.y = yaw_deg
	parent.add_child(npc)
	npc.setup(nid, nname, role, slot, catalog)

# ==============================================================================
# 5. TUYẾT VỰC HÀN PHONG (240x240m FROZEN GLACIAL XIANXIA PEAKS — FUSED FROM TI-N-KI-M!)
# ==============================================================================
static func _build_snow_peak(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 260.0, 96, TEX_COURTYARD, NRM_CLIFF, TEX_CLIFF, TEX_COURTYARD, true)
	# Tint snow terrain cool glacial white-blue!
	var tmesh := parent.get_node_or_null("BiomeTerrainMesh") as MeshInstance3D
	if tmesh and tmesh.mesh != null:
		var tmat := tmesh.mesh.surface_get_material(0) as ShaderMaterial
		if tmat:
			tmat.set_shader_parameter("snow_cover",true)
			tmat.set_shader_parameter("stone_path_col", Color(0.84, 0.92, 0.98))
			tmat.set_shader_parameter("sand_shore_col", Color(0.76, 0.88, 0.96))
	add_ink_horizon_ring(parent)

	# Glacial Frozen Lotus Lake + Jade Gate + 3 Ice-Jade Pavilions + Frost Pines!
	var lake := MeshInstance3D.new()
	var lm := PlaneMesh.new(); lm.size = Vector2(34.0, 34.0)
	lake.mesh = lm
	lake.position = Vector3(34.0, spec.water_level, -12.0)
	var ice_mat := ShaderMaterial.new()
	ice_mat.shader = WATER_SHADER
	ice_mat.set_shader_parameter("winter", 1.0)
	Events.surface_created.emit(ice_mat, spec.half_extent)
	lake.material_override = ice_mat
	parent.add_child(lake)

	var gate := catalog.spawn_raw(&"son_mon_co_lau", 1.25)
	gate.position = Vector3(0.0, spec.sample_height(0.0, 22.0), 22.0)
	parent.add_child(gate)
	for pv in [[0.0, -56.0, 1.25], [34.0, -28.0, 1.05], [-36.0, 4.0, 1.0]]:
		var p := catalog.spawn_raw(&"hex_pavilion", float(pv[2]))
		p.position = Vector3(float(pv[0]), spec.sample_height(float(pv[0]), float(pv[1])) - 0.05, float(pv[1]))
		parent.add_child(p)
	for lt in [Vector2(32.0, -10.0), Vector2(38.0, -15.0), Vector2(28.0, -16.0)]:
		var lot := catalog.spawn_raw(&"jade_lotus", 0.95)
		lot.position = Vector3(lt.x, spec.water_level + 0.06, lt.y)
		parent.add_child(lot)
	for pn in [[-18.0, 14.0, 1.2], [18.0, 12.0, 1.15], [-38.0, -16.0, 1.3], [-48.0, -24.0, 1.25], [46.0, 10.0, 1.2], [-22.0, -44.0, 1.3], [22.0, -48.0, 1.25]]:
		var pine := catalog.spawn_hh3d_tree("pine", float(pn[2]))
		pine.position = Vector3(float(pn[0]), spec.sample_height(float(pn[0]), float(pn[1])) - 0.2, float(pn[1]))
		parent.add_child(pine)
	for sx in [-8.0, 8.0]:
		var ban := catalog.spawn_sect_banner(Color(0.24, 0.62, 0.96), 1.15)
		ban.position = Vector3(sx, spec.sample_height(sx, 26.0), 26.0)
		parent.add_child(ban)
	add_mist_ribbon(parent, Vector3(0.0, 3.2, -16.0), 86.0, 9.0, 12.0, Color(0.84, 0.94, 1.0), 0.34)

# ==============================================================================
# 6. HUYẾT HẢI MA VỰC (260x260m BLOOD MOON CRIMSON OCEAN & OBSIDIAN CRAGS!)
# ==============================================================================
static func _build_blood_sea(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 280.0, 104, TEX_SWORD_GRAVE, NRM_SWORD_GRAVE, TEX_CLIFF, TEX_COURTYARD, false)
	add_ink_horizon_ring(parent,["#492039","#693354","#924161","#ba6681"])

	# Glowing Crimson Blood Ocean stretching across the entire 280x280m Blood Sea!
	var sea := MeshInstance3D.new()
	var sm := PlaneMesh.new(); sm.size = Vector2(320.0, 320.0); sm.subdivide_width = 24; sm.subdivide_depth = 24
	sea.mesh = sm
	sea.position = Vector3(0.0, spec.water_level, 0.0)
	var bmat := ShaderMaterial.new()
	bmat.shader = WATER_SHADER
	bmat.set_shader_parameter("deep_color",Color("390d27"))
	bmat.set_shader_parameter("mid_color",Color("751835"))
	bmat.set_shader_parameter("shallow_color",Color("9c3648"))
	bmat.set_shader_parameter("sky_reflect_col",Color("b37999"))
	bmat.set_shader_parameter("foam_color",Color("ed936c"))
	Events.surface_created.emit(bmat,spec.half_extent)
	sea.material_override = bmat
	parent.add_child(sea)
	LakeMirror.attach(parent,sea,bmat)

	# Giant Iron Chains (Thiết Tỏa) linking Obsidian Blood Islands + Broken Colossus Sword + Cosmic Ruins!
	spawn_iron_chain_span(parent, catalog, Vector3(0.0, 2.5, 8.0), Vector3(0.0, 2.5, -42.0))
	spawn_iron_chain_span(parent, catalog, Vector3(12.0, 2.2, 16.0), Vector3(36.0, 2.2, -6.0))
	spawn_iron_chain_span(parent, catalog, Vector3(-12.0, 2.2, 16.0), Vector3(-38.0, 2.2, -8.0))

	var boss_ruin := catalog.spawn_raw(&"cosmic_ruin", 1.35)
	boss_ruin.position = Vector3(0.0, spec.sample_height(0.0, -58.0), -64.0)
	parent.add_child(boss_ruin)
	var sw := catalog.spawn_raw(&"colossus_sword", 1.25)
	sw.position = Vector3(46.0, spec.sample_height(46.0, -12.0) - 0.4, -12.0)
	parent.add_child(sw)
	for stp in [Vector2(-10.0, 22.0), Vector2(10.0, 22.0), Vector2(-46.0, -14.0), Vector2(14.0, -52.0), Vector2(-14.0, -52.0)]:
		var st := catalog.spawn_raw(&"sword_stele", 1.20)
		st.position = Vector3(stp.x, spec.sample_height(stp.x, stp.y) - 0.1, stp.y)
		parent.add_child(st)
	for bx in [-8.0, 8.0]:
		var ban := catalog.spawn_sect_banner(Color(0.72, 0.08, 0.14), 1.20)
		ban.position = Vector3(bx, spec.sample_height(bx, 28.0), 28.0)
		parent.add_child(ban)
	add_mist_ribbon(parent, Vector3(0.0, 2.8, -14.0), 92.0, 9.0, 0.0, Color(0.72, 0.16, 0.22), 0.34)
	_add_ambient_particles(parent, "BloodEmbers", 150, Vector3(95.0, 8.0, 95.0), 4.0, Color(1.0, 0.26, 0.30, 0.88), 2.4, Vector3(0.0, 1.0, 0.0), 0.6, 1.9, Vector3(0.0, 0.2, 0.0), Vector2(0.18, 0.18), 4.2)

# ==============================================================================
# 7. THÁI CỔ PHẾ TÍCH (300x300m SUN-BLEACHED MONUMENTAL ANCIENT SECT RUINS!)
# ==============================================================================
static func _build_ancient_ruins(parent: Node3D, zdict: Dictionary, spec: WorldSpec, catalog: ModelCatalog) -> void:
	_build_terrain_mesh(parent, spec, 320.0, 108, TEX_COURTYARD, NRM_CLIFF, TEX_CLIFF, TEX_COURTYARD, true)
	add_ink_horizon_ring(parent)

	# Monumental Ancient Ruins: Shattered Gate, 4 Ancient Celestial Temple Ruins, Colossus Sword & Iron Chains!
	var gate := catalog.spawn_raw(&"son_mon_co_lau", 1.38)
	gate.position = Vector3(0.0, spec.sample_height(0.0, 26.0), 26.0)
	parent.add_child(gate)

	for rc in [[54.0, -12.0, 1.30, -35.0], [-56.0, -14.0, 1.30, 35.0], [0.0, -64.0, 1.55, 0.0], [60.0, -58.0, 1.15, -20.0], [-60.0, -58.0, 1.15, 20.0]]:
		var ruin := catalog.spawn_raw(&"cosmic_ruin", float(rc[2]))
		ruin.position = Vector3(float(rc[0]), spec.sample_height(float(rc[0]), float(rc[1])) - 0.1, float(rc[1]))
		ruin.rotation_degrees.y = float(rc[3])
		parent.add_child(ruin)

	var col := catalog.spawn_raw(&"colossus_sword", 1.35)
	col.position = Vector3(-16.0, spec.sample_height(-16.0, -48.0) - 0.4, -48.0)
	parent.add_child(col)
	spawn_iron_chain_span(parent, catalog, Vector3(-44.0, 7.5, -14.0), Vector3(-8.0, 9.0, -56.0))
	spawn_iron_chain_span(parent, catalog, Vector3(44.0, 7.5, -12.0), Vector3(8.0, 9.0, -56.0))

	for sz in [12.0, -8.0, -28.0]:
		for sx in [-12.0, 12.0]:
			var braz := catalog.spawn_raw(&"incense_brazier", 1.25)
			braz.position = Vector3(sx, spec.sample_height(sx, sz), sz)
			parent.add_child(braz)
	for pn in [[-22.0, 20.0, 1.25], [22.0, 20.0, 1.25], [-40.0, 26.0, 1.30], [40.0, 26.0, 1.30]]:
		var pine := catalog.spawn_hh3d_tree("pine", float(pn[2]))
		pine.position = Vector3(float(pn[0]), spec.sample_height(float(pn[0]), float(pn[1])) - 0.2, float(pn[1]))
		parent.add_child(pine)
	add_god_ray(parent, Vector3(0.0, 18.0, -32.0), 18.0, 38.0, Vector3(12.0, 32.0, -24.0), Color(1.0, 0.86, 0.54), 0.26)
	add_mist_ribbon(parent, Vector3(0.0, 4.0, -18.0), 96.0, 8.5, 0.0, Color(0.92, 0.82, 0.64), 0.30)
