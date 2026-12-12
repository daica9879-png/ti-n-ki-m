class_name WorldChunkBuilder
extends RefCounted
## Builds one 64x64m Vân Tiêu Linh Phong (Cloud-Soaring Jade Peaks) Chunk:
## Sheer cliff terrain + Nano Banana 3 hand-painted jade/rock textures + High-Poly Sơn Môn Cổ Lâu
## (13,980 tris), Gnarled Cliff Pines (20,816 tris), Arched Stone Bridge, Sword Steles, & 3D Đan Lô!

const TERRAIN_SHADER := preload("res://shaders/terrain_xianxia.gdshader")
const TEX_GROUND := preload("res://assets/textures/tex_xianxia_ground.png")
const NRM_GROUND := preload("res://assets/textures/tex_xianxia_ground_normal.png")
const TEX_CLIFF := preload("res://assets/textures/tex_xianxia_cliff.png")
const NRM_CLIFF := preload("res://assets/textures/tex_xianxia_cliff_normal.png")
const TEX_JADE_ALTAR := preload("res://assets/textures/tex_jade_altar.png")

static func build_chunk(cx: int, cz: int, spec: WorldSpec, catalog: ModelCatalog, lod_dist: int = 0) -> Node3D:
	var divs := spec.chunk_subdivisions if lod_dist == 0 else 20
	var chunk_root := terrain(cx,cz,spec,spec.chunk_size_m,divs,ground_material(spec))
	if cx == 0 and cz == 0:
		_build_cloud_sanctuary_core(chunk_root, spec, catalog)
	else:
		_spawn_outer_peak_props(chunk_root, cx, cz, spec, catalog)

	return chunk_root

static func terrain(cx: int, cz: int, spec: WorldSpec, size_m: float, divs: int, material: ShaderMaterial) -> Node3D:
	var chunk_root := Node3D.new()
	chunk_root.name = "Terrain_%d_%d" % [cx, cz]
	var step := size_m / float(divs)
	var center_wx := float(cx) * size_m
	var center_wz := float(cz) * size_m
	chunk_root.position = Vector3(center_wx, 0.0, center_wz)

	var rows := divs + 1
	var height_samples := PackedFloat32Array()
	height_samples.resize(rows * rows)

	for gz in range(rows):
		for gx in range(rows):
			var lx := (float(gx) - float(divs) * 0.5) * step
			var lz := (float(gz) - float(divs) * 0.5) * step
			height_samples[gz * rows + gx] = spec.sample_height(center_wx + lx, center_wz + lz)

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
			var lx := (float(gx) - float(divs) * 0.5) * step
			var lz := (float(gz) - float(divs) * 0.5) * step
			var wx := center_wx + lx
			var wz := center_wz + lz
			var h := height_samples[idx]
			verts[idx] = Vector3(lx, h, lz)
			uvs[idx] = Vector2(float(gx) / float(divs), float(gz) / float(divs))

			var hx0 := height_samples[idx-1] if gx>0 else spec.sample_height(wx - step, wz)
			var hx1 := height_samples[idx+1] if gx<divs else spec.sample_height(wx + step, wz)
			var hz0 := height_samples[idx-rows] if gz>0 else spec.sample_height(wx, wz - step)
			var hz1 := height_samples[idx+rows] if gz<divs else spec.sample_height(wx, wz + step)
			norms[idx] = Vector3(hx0 - hx1, 2.0 * step, hz0 - hz1).normalized()

			var trail_w := spec.sample_path_weight(wx, wz)
			var lush_w := clampf((h - 1.0) * 0.35, 0.0, 1.0)
			cols[idx] = spec.frontier.pigment(Vector2(wx,wz),trail_w) if spec.biome == "frontier" else Color(trail_w, 0.0, lush_w, 1.0)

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
	terrain_mesh.surface_set_material(0, material)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "JadeCliffMesh"
	mesh_inst.mesh = terrain_mesh
	chunk_root.add_child(mesh_inst)
	chunk_root.set_meta("min_height",terrain_mesh.get_aabb().position.y)

	var terrain_body := StaticBody3D.new()
	terrain_body.collision_layer = 1
	terrain_body.collision_mask = 0
	chunk_root.add_child(terrain_body)

	var h_shape := HeightMapShape3D.new()
	h_shape.map_width = rows
	h_shape.map_depth = rows
	# HeightMapShape3D expects uniform scale on both Jolt and Godot Physics.
	for i in height_samples.size():
		height_samples[i] /= step
	h_shape.map_data = height_samples
	var cs := CollisionShape3D.new()
	cs.shape = h_shape
	cs.scale = Vector3.ONE * step
	terrain_body.add_child(cs)

	return chunk_root

static func ground_material(spec: WorldSpec) -> ShaderMaterial:
	var t_mat := ShaderMaterial.new()
	t_mat.shader = TERRAIN_SHADER
	t_mat.set_shader_parameter("water_level", spec.water_level)
	t_mat.set_shader_parameter("ground_albedo", TEX_GROUND)
	t_mat.set_shader_parameter("ground_normal", NRM_GROUND)
	t_mat.set_shader_parameter("cliff_albedo", TEX_CLIFF)
	t_mat.set_shader_parameter("cliff_normal", NRM_CLIFF)
	t_mat.set_shader_parameter("normal_strength", 0.92)
	if spec.biome == "frontier":
		t_mat.set_shader_parameter("frontier",true)
		t_mat.set_shader_parameter("use_path_albedo",1.0)
		t_mat.set_shader_parameter("path_albedo",preload("res://assets/textures/tex_courtyard_stone.png"))
	Events.surface_created.emit(t_mat, spec.half_extent)
	return t_mat

static func _build_cloud_sanctuary_core(chunk_root: Node3D, spec: WorldSpec, catalog: ModelCatalog) -> void:
	var lm := Node3D.new()
	lm.name = "VanTieuSanctuary"
	chunk_root.add_child(lm)

	var cx := -2.5
	var cy := spec.sample_height(cx, 0.0)

	# 1. Carved Octagonal Jade Bagua Diễn Võ Đài (Nano Banana 3 hand-painted altar texture!)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 8.4; cyl.bottom_radius = 9.2; cyl.height = 0.60; cyl.radial_segments = 8
	base.mesh = cyl
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.36, 0.42, 0.42)
	stone_mat.roughness = 0.68
	base.material_override = stone_mat
	base.position = Vector3(cx, cy + 0.14, 0.0)
	lm.add_child(base)

	var inner := MeshInstance3D.new()
	var icyl := CylinderMesh.new()
	icyl.top_radius = 7.4; icyl.bottom_radius = 7.7; icyl.height = 0.14; icyl.radial_segments = 8
	inner.mesh = icyl
	var jade_mat := StandardMaterial3D.new()
	jade_mat.albedo_texture = TEX_JADE_ALTAR
	jade_mat.roughness = 0.40
	jade_mat.metallic = 0.18
	jade_mat.emission_enabled = true
	jade_mat.emission_texture = TEX_JADE_ALTAR
	jade_mat.emission = Color(0.45, 0.90, 0.80)
	jade_mat.emission_energy_multiplier = 0.24
	inner.material_override = jade_mat
	inner.position = Vector3(cx, cy + 0.44, 0.0)
	lm.add_child(inner)

	# Terrace walkable collision
	var tcol := StaticBody3D.new()
	tcol.collision_layer = 1; tcol.collision_mask = 0
	var csh := CollisionShape3D.new()
	var csyl := CylinderShape3D.new(); csyl.radius = 8.5; csyl.height = 0.60
	csh.shape = csyl; tcol.add_child(csh)
	tcol.position = Vector3(cx, cy + 0.20, 0.0)
	lm.add_child(tcol)

	# 2. High-Poly 13,980-tri Sơn Môn Cổ Lâu (Curved Upturned Double Pagoda Roofs!)
	var gate := catalog.spawn_raw(&"son_mon_co_lau", 1.15)
	gate.position = Vector3(cx, cy + 0.35, -9.2)
	lm.add_child(gate)

	# Warm golden palace lantern lights under Sơn Môn
	for lx in [-4.5, 4.5]:
		var lgt := OmniLight3D.new()
		lgt.light_color = Color(1.0, 0.82, 0.42)
		lgt.light_energy = 3.2
		lgt.omni_range = 12.0
		lgt.position = Vector3(cx + lx, cy + 4.2, -8.7)
		lm.add_child(lgt)

	# 3. High-Poly 2,328-tri Stone Arch Bridge spanning the misty Cloud Chasm to Eastern Sub-Peak!
	var bridge := catalog.spawn_raw(&"arch_bridge", 1.05)
	bridge.position = Vector3(11.6, cy - 0.15, -0.5)
	lm.add_child(bridge)
	# Bridge walkable box collider
	var bcol := StaticBody3D.new()
	bcol.collision_layer = 1; bcol.collision_mask = 0
	var bc := CollisionShape3D.new()
	var bbx := BoxShape3D.new(); bbx.size = Vector3(13.2, 0.6, 3.6)
	bc.shape = bbx; bcol.add_child(bc)
	bcol.position = Vector3(11.6, cy + 0.75, -0.5)
	lm.add_child(bcol)

	# 4. High-Poly 2,560-tri Ornate 3-Legged Alchemy Cauldron (Cửu Chuyển Đan Lô) on Eastern Sub-Peak!
	var caul := catalog.spawn_raw(&"dan_lo", 1.15)
	caul.position = Vector3(22.0, spec.sample_height(22.0, -1.0) + 0.05, -1.0)
	lm.add_child(caul)
	var caul_lgt := OmniLight3D.new()
	caul_lgt.light_color = Color(0.35, 1.0, 0.78)
	caul_lgt.light_energy = 3.0
	caul_lgt.omni_range = 10.0
	caul_lgt.position = caul.position + Vector3(0.0, 1.8, 0.0)
	lm.add_child(caul_lgt)

	# 5. Four High-Poly Ancient Glowing Sword Steles (Thái Cổ Kiếm Bi) framing the Sanctuary!
	for cfg in [[-11.2, -5.5, 25.0], [-11.0, 6.2, -25.0], [5.8, -7.8, -32.0], [24.5, -6.2, -18.0]]:
		var st := catalog.spawn_raw(&"sword_stele", 0.92)
		var sx: float = cfg[0]; var sz: float = cfg[1]
		st.position = Vector3(sx, spec.sample_height(sx, sz) - 0.15, sz)
		st.rotation_degrees.y = float(cfg[2])
		lm.add_child(st)

	# 6. HH3D Translucent Card-Canopy Immortal Cliff Pines (Nghênh Khách Tùng)!
	var pine_spots := [
		[-13.5, -10.5, 1.15, 22.0],
		[-14.2, 3.8, 1.00, 145.0],
		[6.8, -14.2, 1.22, 95.0],
		[26.0, 4.2, 1.08, -130.0],
		[19.5, -8.5, 0.98, 40.0],
	]
	for p in pine_spots:
		var pine := catalog.spawn_hh3d_tree("pine", float(p[2]))
		var px: float = p[0]; var pz: float = p[1]
		pine.position = Vector3(px, maxf(spec.sample_height(px, pz) - 0.35, 1.6), pz)
		pine.rotation_degrees.y = float(p[3])
		lm.add_child(pine)

	# 7. HH3D Translucent Backlit Peach Blossom Immortal Trees (Đào Hoa Tiên Thụ — ZERO blob spheres!)
	for pt in [[-10.2, 8.8, 1.12, 30.0], [5.8, 8.2, 1.04, -50.0], [25.5, -4.5, 1.14, 120.0], [-10.5, -14.8, 1.08, 15.0]]:
		var peach := catalog.spawn_hh3d_tree("peach", float(pt[2]))
		var px: float = pt[0]; var pz: float = pt[1]
		peach.position = Vector3(px, maxf(spec.sample_height(px, pz) - 0.15, 2.2), pz)
		peach.rotation_degrees.y = float(pt[3])
		lm.add_child(peach)

	# 7b. Signature HH3D Xianxia Props: Jade Balustrades, Incense Braziers, Sect Banners, Iron Chains & Cloud Waterfall!
	for bx in [-7.5, 2.5]:
		var ban := catalog.spawn_sect_banner(Color(0.22, 0.56, 0.86), 1.10)
		ban.position = Vector3(bx, cy + 0.45, -7.8)
		lm.add_child(ban)
	var braz := catalog.spawn_raw(&"incense_brazier", 1.15)
	braz.position = Vector3(cx, cy + 0.52, -5.8)
	lm.add_child(braz)
	# Giant Ancient Iron Chains (Thiết Tỏa Liên Phong) linking Main Peak to Western Peach Peak & Eastern Peak!
	ZoneBuilder.spawn_iron_chain_span(lm, catalog, Vector3(-13.0, cy + 0.8, -5.0), Vector3(-37.0, 4.4, -18.0))
	ZoneBuilder.spawn_iron_chain_span(lm, catalog, Vector3(-12.0, cy + 0.2, 2.0), Vector3(-36.0, 3.8, -12.0))
	# Celestial Waterfall plunging straight off Eastern Sub-Peak into the Sea of Clouds!
	ZoneBuilder.add_waterfall(lm, Vector3(26.5, cy + 0.6, -7.5), 5.2, 11.5, 42.0)
	ZoneBuilder.add_god_ray(lm, Vector3(cx, cy + 9.5, -8.0), 12.0, 24.0, Vector3(12.0, 30.0, -24.0), Color(1.0, 0.88, 0.62), 0.24)
	ZoneBuilder.add_mist_ribbon(lm, Vector3(11.0, cy - 1.5, -6.0), 38.0, 6.5, 18.0, Color(0.95, 0.90, 0.84), 0.34)

	# 8. Giant Floating White-Jade Lotuses (Bạch Ngọc Liên) framing the Spirit Sanctuary rim!
	for lt in [[-10.8, 0.8, 0.65], [16.8, -6.2, 0.58], [4.2, 6.2, 0.55]]:
		var lot := catalog.spawn_raw(&"jade_lotus", float(lt[2]))
		var lx: float = lt[0]; var lz: float = lt[1]
		lot.position = Vector3(lx, maxf(spec.sample_height(lx, lz) + 0.04, 3.0), lz)
		lm.add_child(lot)

	# 9. Drifting Pink Peach Blossom Petals floating across Vân Tiêu Tiên Cảnh!
	var gp := GPUParticles3D.new()
	gp.name = "PeachBlossomPetals"
	gp.amount = 110
	gp.lifetime = 5.5
	gp.preprocess = 3.0
	gp.position = Vector3(4.0, 9.5, -2.0)
	gp.visibility_aabb = AABB(Vector3(-34, -12, -34), Vector3(68, 24, 68))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26.0, 4.0, 22.0)
	pm.direction = Vector3(1.0, -0.35, 0.3).normalized()
	pm.spread = 32.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0.0, -0.28, 0.0)
	pm.color = Color(1.0, 0.72, 0.82, 0.90)
	gp.process_material = pm
	var qm := SphereMesh.new()
	qm.radial_segments = 6
	qm.rings = 3
	qm.radius = 0.18 * 0.5
	qm.height = 0.14
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1.35, 0.92, 1.05, 0.92)
	qm.material = sm
	gp.draw_pass_1 = qm
	lm.add_child(gp)

static func _spawn_outer_peak_props(chunk_root: Node3D, cx: int, cz: int, spec: WorldSpec, catalog: ModelCatalog) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([spec.seed_value, cx, cz, "outer_peaks_v2"])
	var cwx := float(cx) * spec.chunk_size_m
	var cwz := float(cz) * spec.chunk_size_m
	# Populate outer streamed sky-islands with Immortal Pavilions, Peach Blossom Groves, Pines & Spires!
	for i in range(4):
		var lx := rng.randf_range(-24.0, 24.0)
		var lz := rng.randf_range(-24.0, 24.0)
		var h := spec.sample_height(cwx + lx, cwz + lz)
		if h > 1.8:
			if i == 0:
				var pav := catalog.spawn_raw(&"hex_pavilion", 1.05)
				pav.position = Vector3(lx, h - 0.08, lz)
				chunk_root.add_child(pav)
			else:
				var tree := catalog.spawn_hh3d_tree("peach" if i % 2 == 1 else "pine", rng.randf_range(0.95, 1.25))
				tree.position = Vector3(lx, h - 0.15, lz)
				tree.rotation_degrees.y = rng.randf() * 360.0
				chunk_root.add_child(tree)
		else:
			var spire := catalog.spawn_raw(&"karst_spire", rng.randf_range(1.3, 2.5))
			spire.position = Vector3(lx, rng.randf_range(-2.5, 4.5), lz)
			spire.rotation_degrees.y = rng.randf() * 360.0
			chunk_root.add_child(spire)
