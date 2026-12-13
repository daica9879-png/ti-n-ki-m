class_name RealmBuilder
extends RefCounted
## Builds Thiên Giới or Ma Giới from RealmLayout: island shells with collision,
## bridges, the cloud sea, falls and pools, the palace or the fortress, props
## and fauna, the vortex between the realms, and the far continent as a
## backdrop that never needs collision.

const TERRAIN_SHADER := preload("res://shaders/realm/realm_terrain.gdshader")
const CLOUD_SHADER := preload("res://shaders/realm/realm_cloud.gdshader")
const FALL_SHADER := preload("res://shaders/realm/realm_fall.gdshader")
const LIQUID_SHADER := preload("res://shaders/realm/realm_liquid.gdshader")
const VORTEX_SHADER := preload("res://shaders/realm/realm_vortex.gdshader")
const HALO_SHADER := preload("res://shaders/dao_halo_ring.gdshader")
const TEX_GROUND := preload("res://assets/textures/tex_xianxia_ground.png")
const NRM_GROUND := preload("res://assets/textures/tex_xianxia_ground_normal.png")
const TEX_CLIFF := preload("res://assets/textures/tex_xianxia_cliff.png")
const NRM_CLIFF := preload("res://assets/textures/tex_xianxia_cliff_normal.png")
const TEX_STONE := preload("res://assets/textures/tex_courtyard_stone.png")
const TEX_PLANKS := preload("res://assets/textures/tex_bamboo_floor.png")
## Models from the shared Drive pack (assets/models/drive_pack).
const DRIVE_ROCKS := ["res://assets/models/drive_pack/TallRock.fbx",
	"res://assets/models/drive_pack/TallRock_2.fbx", "res://assets/models/drive_pack/TallRock_3.fbx"]
const DRIVE_LANTERNS := "res://assets/models/drive_pack/lanterns_final.fbx"
const DRIVE_DEER := "res://assets/models/drive_pack/Realistic_Deer.fbx"

const CLOUD_Y := -70.0
const VORTEX_HEIGHT := 215.0

static var _materials := {}
static var _means := {}

static func build(parent: Node3D, zdict: Dictionary, catalog: ModelCatalog) -> void:
	var side := RealmZones.side_of(String(zdict.get("biome", "")))
	var lay := RealmLayout.for_side(side)
	var root := Node3D.new()
	root.name = "Realm_%s" % String(zdict.get("id", "realm"))
	parent.add_child(root)

	_islands(root, lay, true, Vector3.ZERO)
	_bridges(root, lay, catalog, Vector3.ZERO, true)
	_pools(root, lay, Vector3.ZERO)
	_falls(root, lay, Vector3.ZERO, true)
	_cloud_sea(root, side)
	_cloud_banks(root, lay, Vector3.ZERO)
	if side == RealmLayout.CELESTIAL:
		_palace(root, lay, catalog, Vector3.ZERO, true)
		_dress_celestial(root, lay, catalog)
	else:
		_fortress(root, lay, Vector3.ZERO, true)
		_dress_demon(root, lay, catalog)
	RealmScenery.build(root, lay, catalog)
	_debris(root, lay)
	_vortex(root, side)
	_backdrop(root, RealmLayout.for_side(1 - side), catalog)

	var ambience := RealmAmbience.new()
	ambience.name = "RealmAmbience"
	root.add_child(ambience)
	ambience.setup(side, lay)

	var beasts := RealmBeasts.new()
	beasts.name = "RealmBeasts"
	root.add_child(beasts)
	beasts.setup(side, lay)

# ------------------------------------------------------------------ materials

static func terrain_material(side: int, mode: int, face_normals := false) -> ShaderMaterial:
	var key := "terrain_%d_%d_%s" % [side, mode, face_normals]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var demon := side == RealmLayout.DEMON
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	m.set_shader_parameter("demon", 1.0 if demon else 0.0)
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("face_normals", face_normals)
	m.set_shader_parameter("ground_tex", PbrMaterialEnhancer.mipmapped(TEX_GROUND))
	m.set_shader_parameter("ground_mean", _mean(TEX_GROUND))
	m.set_shader_parameter("ground_nrm", PbrMaterialEnhancer.mipmapped(NRM_GROUND, true))
	m.set_shader_parameter("rock_tex", PbrMaterialEnhancer.mipmapped(TEX_CLIFF))
	m.set_shader_parameter("rock_mean", _mean(TEX_CLIFF))
	m.set_shader_parameter("rock_nrm", PbrMaterialEnhancer.mipmapped(NRM_CLIFF, true))
	m.set_shader_parameter("stone_tex", PbrMaterialEnhancer.mipmapped(TEX_STONE))
	m.set_shader_parameter("stone_mean", _mean(TEX_STONE))
	if demon:
		m.set_shader_parameter("top_a", Color(0.21, 0.17, 0.18))
		m.set_shader_parameter("top_b", Color(0.31, 0.19, 0.15))
		m.set_shader_parameter("rock_a", Color(0.32, 0.25, 0.27))
		m.set_shader_parameter("rock_b", Color(0.13, 0.10, 0.12))
		m.set_shader_parameter("stone_col", Color(0.22, 0.18, 0.20))
		m.set_shader_parameter("vein_col", Vector3(3.6, 0.8, 0.14))
		m.set_shader_parameter("vein_amount", 1.0)
	else:
		m.set_shader_parameter("top_a", Color(0.18, 0.36, 0.13))
		m.set_shader_parameter("top_b", Color(0.34, 0.47, 0.17))
		m.set_shader_parameter("rock_a", Color(0.76, 0.71, 0.63))
		m.set_shader_parameter("rock_b", Color(0.50, 0.46, 0.41))
		m.set_shader_parameter("stone_col", Color(0.74, 0.72, 0.68))
		m.set_shader_parameter("vein_col", Vector3(2.6, 2.0, 0.9))
		m.set_shader_parameter("vein_amount", 0.45)
	_materials[key] = m
	return m

static func _flat_material(key: String, albedo: Color, emission := Color.BLACK, energy := 0.0, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_materials[key] = m
	return m

static func _gold() -> StandardMaterial3D:
	return _flat_material("gold", Color(1.0, 0.80, 0.42), Color(1.0, 0.72, 0.30), 0.35, 0.85, 0.32)

static func _ember() -> StandardMaterial3D:
	return _flat_material("ember", Color(0.2, 0.02, 0.01), Color(1.0, 0.16, 0.05), 6.0)

static func _iron() -> StandardMaterial3D:
	return _flat_material("iron", Color(0.12, 0.11, 0.12), Color.BLACK, 0.0, 0.7, 0.55)

static func _planks() -> StandardMaterial3D:
	if _materials.has("planks"):
		return _materials["planks"] as StandardMaterial3D
	var m := _flat_material("planks", Color(0.32, 0.17, 0.12))
	m.albedo_texture = PbrMaterialEnhancer.mipmapped(TEX_PLANKS)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.4
	return m

## sRGB average of a texture, for the shaders' detail normalisation.
static func _mean(tex: Texture2D) -> Vector3:
	if _means.has(tex):
		return _means[tex] as Vector3
	var out := Vector3(0.5, 0.5, 0.5)
	var img := tex.get_image()
	if img != null and not img.is_empty():
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		while img.get_width() > 16 and img.get_height() > 16:
			img.shrink_x2()
		var acc := Vector3.ZERO
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				acc += Vector3(c.r, c.g, c.b)
		out = acc / float(img.get_width() * img.get_height())
	_means[tex] = out
	return out

# ------------------------------------------------------------------ land

static func _islands(root: Node3D, lay: RealmLayout, solid: bool, offset: Vector3) -> void:
	var mat := terrain_material(lay.side, 0)
	var holder := Node3D.new()
	holder.name = "Islands" if solid else "FarIslands"
	root.add_child(holder)
	for isl in lay.islands:
		var r: float = isl.r
		var main: bool = r > 100.0
		var ns := 168 if main else clampi(int(r * 1.8), 40, 96)
		var nr := 46 if main else clampi(int(r / 2.6), 8, 20)
		var nk := 22 if main else 13
		if not solid:
			ns = maxi(36, ns / 2)
			nr = maxi(5, nr / 3)
			nk = 10
		var built := RealmMeshes.island(lay, isl, ns, nr, nk, offset)
		var mi := MeshInstance3D.new()
		mi.name = String(isl.tag)
		mi.mesh = built.mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if solid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		if solid:
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(built.faces)
			_static_body(holder, shape, Transform3D.IDENTITY)

static func _static_body(parent: Node3D, shape: Shape3D, xf: Transform3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.transform = xf
	body.add_child(cs)
	parent.add_child(body)

## Solid box: visual plus collision (terraces, stairs, fortress walls).
static func _block(parent: Node3D, centre: Vector3, size: Vector3, mat: Material, yaw := 0.0, solid := true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = centre
	mi.rotation.y = yaw
	parent.add_child(mi)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		_static_body(parent, shape, mi.transform)
	return mi

static func _bridges(root: Node3D, lay: RealmLayout, catalog: ModelCatalog, offset: Vector3, solid: bool) -> void:
	var celestial := lay.side == RealmLayout.CELESTIAL
	var holder := Node3D.new()
	holder.name = "Bridges"
	root.add_child(holder)
	var rails: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for span in lay.bridges:
		var a: Vector3 = span.a
		var b: Vector3 = span.b
		var length := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
		var stations := maxi(8, int(length / 3.0))
		var mi := MeshInstance3D.new()
		mi.mesh = RealmMeshes.deck(lay, span, stations, 0.7 if celestial else 0.35, 3.2 if celestial else 0.0)
		mi.material_override = terrain_material(lay.side, 2) if celestial else _planks()
		mi.position = offset
		holder.add_child(mi)
		var dir := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		var hw: float = span.half_w
		if solid:
			var steps := maxi(4, int(length / 5.0))
			for i in steps:
				var t0 := float(i) / steps
				var t1 := float(i + 1) / steps
				var p0 := Vector3(lerpf(a.x, b.x, t0), lay.deck_y(span, t0), lerpf(a.z, b.z, t0))
				var p1 := Vector3(lerpf(a.x, b.x, t1), lay.deck_y(span, t1), lerpf(a.z, b.z, t1))
				var along := (p1 - p0)
				var shape := BoxShape3D.new()
				shape.size = Vector3(along.length() + 0.4, 0.5, hw * 2.0)
				var xb := Basis(along.normalized(), along.normalized().cross(side).normalized() * -1.0, side)
				_static_body(holder, shape, Transform3D(xb.orthonormalized(), (p0 + p1) * 0.5 + Vector3.DOWN * 0.25 + offset))
		# Railings: carved balustrades on marble bridges, iron posts on demon walks.
		var step := 6.1 if celestial else 3.0
		var count := int(length / step)
		for i in count:
			var t0 := (float(i) + 0.15) / (count + 0.3)
			var t1 := (float(i) + 1.15) / (count + 0.3)
			for s: float in [-1.0, 1.0]:
				var p0 := Vector3(lerpf(a.x, b.x, t0), lay.deck_y(span, t0), lerpf(a.z, b.z, t0)) + side * s * (hw - 0.25) + offset
				var p1 := Vector3(lerpf(a.x, b.x, t1), lay.deck_y(span, t1), lerpf(a.z, b.z, t1)) + side * s * (hw - 0.25) + offset
				var x_axis := (p1 - p0).normalized()
				var z_axis := x_axis.cross(Vector3.UP).normalized()
				var y_axis := z_axis.cross(x_axis).normalized()
				if celestial:
					rails.append(Transform3D(Basis(x_axis, y_axis, z_axis), (p0 + p1) * 0.5))
				else:
					posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.18, 1.3, 0.18)), p0 + Vector3.UP * 0.65))
					rails.append(Transform3D(_axes(x_axis, y_axis, z_axis, Vector3(p0.distance_to(p1), 0.09, 0.09)), (p0 + p1) * 0.5 + Vector3.UP * 1.2))
	if celestial:
		_mesh_scatter(holder, "Balustrades", catalog.extract_multimesh_array(&"jade_balustrade"), rails, null, true, 900.0)
	else:
		_box_scatter(holder, "ChainRails", rails, _iron())
		_box_scatter(holder, "Posts", posts, _iron())

## Basis from axes, each scaled along itself (Basis.scaled() would scale in world space).
static func _axes(x: Vector3, y: Vector3, z: Vector3, sc: Vector3) -> Basis:
	return Basis(x * sc.x, y * sc.y, z * sc.z)

static func _box_scatter(parent: Node3D, node_name: String, xfs: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var bm := BoxMesh.new()
	bm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi

## Instanced copies of any mesh (TallRock, peach trees, lanterns...).
static func _mesh_scatter(parent: Node3D, node_name: String, mesh: Mesh, xfs: Array[Transform3D], mat: Material = null, shadows := true, range_end := 700.0) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = range_end
	parent.add_child(mmi)

# ------------------------------------------------------------------ water, lava, cloud

static func _pools(root: Node3D, lay: RealmLayout, offset: Vector3) -> void:
	var lava := lay.side == RealmLayout.DEMON
	for pool in lay.pools:
		var c: Vector3 = pool.c
		var r: float = pool.r
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.3
		cm.radial_segments = 40
		cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.position = c + offset + Vector3.DOWN * 0.15
		var m := ShaderMaterial.new()
		m.shader = LIQUID_SHADER
		m.set_shader_parameter("lava", 1.0 if lava else 0.0)
		m.set_shader_parameter("centre", c + offset)
		m.set_shader_parameter("radius", r)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if lava:
			_light(root, c + offset + Vector3.UP * 4.0, Color(1.0, 0.38, 0.12), 3.0, r * 2.6)

static func _light(parent: Node3D, pos: Vector3, col: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	parent.add_child(l)
	return l

static func _falls(root: Node3D, lay: RealmLayout, offset: Vector3, near: bool) -> void:
	var lava := lay.side == RealmLayout.DEMON
	for f in lay.falls:
		var isl := lay.island(String(f.island))
		var th: float = f.th
		var width: float = f.width
		var top := lay.rim_point(isl, th, 0.3) + offset + Vector3.DOWN * 0.9
		var out := Vector3(cos(th), 0.0, sin(th))
		var drop := top.y - CLOUD_Y + 30.0
		var mi := MeshInstance3D.new()
		mi.mesh = RealmMeshes.fall_sheet(top, out, width, drop)
		var m := ShaderMaterial.new()
		m.shader = FALL_SHADER
		m.set_shader_parameter("lava", 1.0 if lava else 0.0)
		m.set_shader_parameter("length_m", drop)
		m.set_shader_parameter("width_m", width)
		if lava:
			m.set_shader_parameter("hot_col", Vector3(6.0, 1.6, 0.3))
			m.set_shader_parameter("speed", 0.9)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if not near:
			continue
		# The stream from the pool to the lip.
		var c: Vector2 = isl.c
		var lip := Vector2(top.x - offset.x, top.z - offset.z)
		var inner := c + Vector2(cos(th), sin(th)) * (lay.outline(isl, th) - 18.0)
		var inner3 := Vector3(inner.x, lay.height(inner.x, inner.y) + 0.3, inner.y)
		var lip3 := Vector3(lip.x, top.y - offset.y + 0.6, lip.y)
		var run := inner3.distance_to(lip3)
		var pm := PlaneMesh.new()
		pm.size = Vector2(width * 0.75, run)
		var stream := MeshInstance3D.new()
		stream.mesh = pm
		stream.basis = Basis.looking_at(-(lip3 - inner3).normalized(), Vector3.UP)
		stream.position = (inner3 + lip3) * 0.5 + offset
		var sm := m.duplicate() as ShaderMaterial
		sm.set_shader_parameter("length_m", run)
		stream.material_override = sm
		root.add_child(stream)
		if lava:
			_light(root, top + Vector3.UP * 3.0 + out * 6.0, Color(1.0, 0.42, 0.14), 4.0, 70.0)
		else:
			ZoneBuilder.add_mist_ribbon(root, top + out * 18.0 + Vector3.DOWN * (drop * 0.55), width * 3.0, drop * 0.5,
				rad_to_deg(-th) + 90.0, Color(0.95, 0.97, 1.0), 0.32)

static func _cloud_material(side: int, puff: bool) -> ShaderMaterial:
	var key := "cloud_%d_%s" % [side, puff]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = CLOUD_SHADER
	m.set_shader_parameter("sun_dir", RealmZones.SUN_DIR.normalized())
	m.set_shader_parameter("glow_col", Vector3(0.30, 0.22, 0.10))
	var seam := RealmLayout.SEPARATION * 0.5 * (1.0 if side == RealmLayout.CELESTIAL else -1.0)
	m.set_shader_parameter("seam_x", seam)
	m.set_shader_parameter("puff", 1.0 if puff else 0.0)
	m.set_shader_parameter("opacity", 0.85 if puff else 1.0)
	m.set_shader_parameter("soft_distance", 6.0 if puff else 18.0)
	_materials[key] = m
	return m

static func _cloud_sea(root: Node3D, side: int) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000.0, 9000.0)
	var mi := MeshInstance3D.new()
	mi.name = "CloudSea"
	mi.mesh = pm
	mi.position = Vector3(0.0, CLOUD_Y, 0.0)
	mi.material_override = _cloud_material(side, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# A second, sparser deck a little higher gives the sea depth.
	var upper := mi.duplicate() as MeshInstance3D
	upper.name = "CloudSeaUpper"
	upper.position.y = CLOUD_Y + 9.0
	var um := _cloud_material(side, false).duplicate() as ShaderMaterial
	um.set_shader_parameter("opacity", 0.45)
	um.set_shader_parameter("scale", 0.0075)
	um.set_shader_parameter("drift", 1.6)
	upper.material_override = um
	root.add_child(upper)

## Cloud banks wrapped around each island's waist and around its tip.
static func _cloud_banks(root: Node3D, lay: RealmLayout, offset: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 991 + lay.side
	var mat := _cloud_material(lay.side, true)
	var holder := Node3D.new()
	holder.name = "CloudBanks"
	root.add_child(holder)
	for isl in lay.islands:
		var r: float = isl.r
		var c: Vector2 = isl.c
		var depth: float = isl.depth
		var n := clampi(int(r / 9.0), 3, 18)
		for i in n:
			var th := TAU * (float(i) + rng.randf()) / n
			var rim := lay.rim_point(isl, th, 0.0)
			var size := r * rng.randf_range(0.55, 0.95)
			var qm := QuadMesh.new()
			qm.size = Vector2(size * 1.8, size)
			var q := MeshInstance3D.new()
			q.mesh = qm
			q.material_override = mat
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var drop := rng.randf_range(0.12, 0.5) * depth
			q.position = Vector3(rim.x, rim.y - drop, rim.z) + offset
			q.rotation = Vector3(-PI * 0.5 + rng.randf_range(-0.25, 0.25), -th, 0.0)
			holder.add_child(q)
		# Haze pooled around the stalactite tip, where it meets the sea.
		var tip := MeshInstance3D.new()
		var tq := QuadMesh.new()
		tq.size = Vector2(r * 3.2, r * 3.2)
		tip.mesh = tq
		tip.material_override = mat
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.position = Vector3(c.x, CLOUD_Y + 6.0, c.y) + offset
		tip.rotation.x = -PI * 0.5
		holder.add_child(tip)

static func _debris(root: Node3D, lay: RealmLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 333 + lay.side
	var xfs: Array[Transform3D] = []
	for isl in lay.islands:
		var r: float = isl.r
		var n := clampi(int(r / 6.0), 3, 26)
		for i in n:
			var th := rng.randf() * TAU
			var rim := lay.rim_point(isl, th, 0.0)
			var out := Vector3(cos(th), 0.0, sin(th))
			var p := rim + out * rng.randf_range(6.0, 40.0) + Vector3.UP * rng.randf_range(-30.0, 14.0)
			var s := rng.randf_range(0.6, 4.5) * (1.0 + float(r > 100.0))
			xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * s), p))
	_mesh_scatter(root, "Debris", RealmMeshes.rock(71 + lay.side), xfs, terrain_material(lay.side, 1, true), false, 900.0)

# ------------------------------------------------------------------ Thiên Giới

## Kim Quang Thánh Điện: white marble plinths, the gilded hall and its halo.
static func _palace(root: Node3D, lay: RealmLayout, catalog: ModelCatalog, offset: Vector3, near: bool) -> void:
	var holder := Node3D.new()
	holder.name = "Palace"
	holder.position = offset
	root.add_child(holder)
	var marble := terrain_material(RealmLayout.CELESTIAL, 2)
	var rails: Array[Transform3D] = []
	for t in lay.terraces:
		var c: Vector2 = t.c
		var half: Vector2 = t.half
		var top: float = t.top
		var depth := 10.0
		_block(holder, Vector3(c.x, top - depth * 0.5, c.y), Vector3(half.x * 2.0, depth, half.y * 2.0), marble, 0.0, near)
		# Cornice band: its top sits a hair under the deck so the two never z-fight.
		_block(holder, Vector3(c.x, top - 0.34, c.y), Vector3(half.x * 2.0 + 0.6, 0.6, half.y * 2.0 + 0.6), _gold(), 0.0, false)
		if near:
			_edge_rails(rails, c, half, top, 6.5)
	var steps: Array[Transform3D] = []
	for ramp in lay.ramps:
		_stairs(steps, ramp)
	_box_scatter(holder, "Stairs", steps, marble)
	if near:
		for ramp in lay.ramps:
			var a: Vector3 = ramp.a
			var b: Vector3 = ramp.b
			var shape := BoxShape3D.new()
			var along := b - a
			shape.size = Vector3(float(ramp.half_w) * 2.0, 0.4, along.length())
			_static_body(holder, shape, Transform3D(Basis.looking_at(-along.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.DOWN * 0.2))
		_mesh_scatter(holder, "TerraceRails", catalog.extract_multimesh_array(&"jade_balustrade"), rails, null, true, 900.0)

	var top3: Dictionary = lay.terraces[2]
	var hall_pos := Vector3((top3.c as Vector2).x, float(top3.top), (top3.c as Vector2).y - 2.0)
	var hall := catalog.spawn_raw(&"immortal_pagoda", 3.3)
	hall.position = hall_pos
	_recolor(hall, RealmLayout.CELESTIAL)
	holder.add_child(hall)
	var t2: Dictionary = lay.terraces[1]
	for s: float in [-1.0, 1.0]:
		var pav := catalog.spawn_raw(&"hex_pavilion", 1.7)
		pav.position = Vector3(s * 31.0, float(t2.top), (t2.c as Vector2).y - 14.0)
		_recolor(pav, RealmLayout.CELESTIAL)
		holder.add_child(pav)
		var wing := catalog.spawn_raw(&"ancient_house", 1.8)
		wing.position = Vector3(s * 47.0, float((lay.terraces[0] as Dictionary).top), -34.0)
		wing.rotation_degrees.y = -s * 90.0
		_recolor(wing, RealmLayout.CELESTIAL)
		holder.add_child(wing)

	# The golden halo standing behind the hall.
	var halo_pos := hall_pos + Vector3(0.0, 34.0, -8.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 27.0
	tm.outer_radius = 29.0
	tm.rings = 96
	tm.ring_segments = 10
	ring.mesh = tm
	ring.material_override = _flat_material("halo", Color(1.0, 0.84, 0.48), Color(1.0, 0.76, 0.36), 2.6, 0.9, 0.3)
	ring.position = halo_pos
	ring.rotation.x = PI * 0.5
	holder.add_child(ring)
	var outer := ring.duplicate() as MeshInstance3D
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 33.5
	tm2.outer_radius = 34.2
	tm2.rings = 96
	tm2.ring_segments = 6
	outer.mesh = tm2
	outer.name = "HaloOuter"
	outer.add_to_group("realm_spin")
	holder.add_child(outer)
	var glyphs := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(82.0, 82.0)
	glyphs.mesh = qm
	var hm := ShaderMaterial.new()
	hm.shader = HALO_SHADER
	hm.set_shader_parameter("hdr_intensity", 2.4)
	hm.set_shader_parameter("alpha_scale", 0.7)
	glyphs.material_override = hm
	glyphs.position = halo_pos + Vector3(0.0, 0.0, -1.5)
	glyphs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(glyphs)
	if near:
		_light(holder, halo_pos + Vector3(0, -6, 10), Color(1.0, 0.82, 0.5), 2.2, 110.0)

static func _edge_rails(out: Array[Transform3D], c: Vector2, half: Vector2, top: float, stair_gap: float) -> void:
	var seg := 6.1
	for edge in 4:
		var horizontal := edge < 2
		var length := half.x * 2.0 if horizontal else half.y * 2.0
		var n := int(length / seg)
		for i in n:
			var u := -length * 0.5 + seg * (float(i) + 0.5) + (length - seg * n) * 0.5
			var p: Vector3
			var yaw := 0.0
			match edge:
				0: p = Vector3(c.x + u, top, c.y + half.y - 0.3)
				1: p = Vector3(c.x + u, top, c.y - half.y + 0.3)
				2:
					p = Vector3(c.x + half.x - 0.3, top, c.y + u)
					yaw = PI * 0.5
				_:
					p = Vector3(c.x - half.x + 0.3, top, c.y + u)
					yaw = PI * 0.5
			if edge == 0 and absf(u) < stair_gap:
				continue
			out.append(Transform3D(Basis(Vector3.UP, yaw), p))

static func _stairs(out: Array[Transform3D], ramp: Dictionary) -> void:
	var a: Vector3 = ramp.a
	var b: Vector3 = ramp.b
	var rise := b.y - a.y
	var n := maxi(3, int(rise / 0.32))
	var fwd := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var run := fwd.length() / n
	var dir := fwd.normalized()
	var yaw := atan2(dir.x, dir.z)
	for i in n:
		var top := a.y + rise * float(i + 1) / n
		var p := a + dir * (run * (float(i) + 0.5))
		var h := top - a.y + 1.0
		var rot := Basis(Vector3.UP, yaw)
		out.append(Transform3D(_axes(rot.x, rot.y, rot.z, Vector3(float(ramp.half_w) * 2.0, h, run)), Vector3(p.x, top - h * 0.5, p.z)))

static func _dress_celestial(root: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var holder := Node3D.new()
	holder.name = "Dressing"
	root.add_child(holder)
	var main := lay.island("main")

	# Processional avenue: paved, lantern-lined, with lotus ponds either side.
	var avenue := {"a": Vector3(0, lay.height(0, 112), 112), "b": Vector3(0, lay.height(0, 19), 19), "half_w": 6.5, "arch": 0.0}
	var paving := MeshInstance3D.new()
	paving.mesh = RealmMeshes.deck(lay, avenue, 24, 0.5, 0.0)
	paving.position = Vector3.UP * 0.12
	paving.material_override = terrain_material(RealmLayout.CELESTIAL, 2)
	holder.add_child(paving)
	var plaza := MeshInstance3D.new()
	var plaza_mesh := CylinderMesh.new()
	plaza_mesh.top_radius = 20.0
	plaza_mesh.bottom_radius = 20.5
	plaza_mesh.height = 0.6
	plaza_mesh.radial_segments = 40
	plaza.mesh = plaza_mesh
	plaza.material_override = paving.material_override
	plaza.position = Vector3(0, lay.height(0, 124) + 0.05, 124)
	holder.add_child(plaza)

	var lanterns: Array[Transform3D] = []
	var z := 106.0
	while z > 24.0:
		for s: float in [-1.0, 1.0]:
			lanterns.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.95), Vector3(s * 8.2, lay.height(s * 8.2, z), z)))
		z -= 11.0
	_mesh_scatter(holder, "AvenueLanterns", catalog.extract_multimesh_array(&"stone_lantern"), lanterns, null, true, 500.0)
	for s: float in [-1.0, 1.0]:
		for zz: float in [16.0, 4.0]:
			_drive_lantern(holder, "lantern_tall", Vector3(s * 8.0, lay.walkable(s * 8.0, zz + 1.5), zz + 1.5), 2.2)
		var banner := catalog.spawn_sect_banner(Color(0.96, 0.94, 0.86), 1.6)
		banner.position = Vector3(s * 20.0, 13.2, 3.0)
		holder.add_child(banner)
		var banner2 := catalog.spawn_sect_banner(Color(0.98, 0.80, 0.36), 1.6)
		banner2.position = Vector3(s * 36.0, 13.2, 3.0)
		holder.add_child(banner2)

	# Lotus on the ponds by the avenue and on the lotus isle.
	var lotus: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for pool in lay.pools:
		var c: Vector3 = pool.c
		var r: float = pool.r
		var n := int(r * 0.6)
		for i in n:
			var th := rng.randf() * TAU
			var d := sqrt(rng.randf()) * (r - 3.0)
			lotus.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.35, 0.6)),
				c + Vector3(cos(th) * d, 0.75, sin(th) * d)))
	_mesh_scatter(holder, "Lotus", catalog.extract_multimesh_array(&"jade_lotus"), lotus, null, false, 500.0)

	# Peach blossom groves, cliff pines along the rims, pale limestone outcrops.
	var peaches := _scatter_points(lay, 150, 7.0, 12.0, 1201)
	var pines := _rim_points(lay, 70, 6.0, 1301)
	var rocks := _rim_points(lay, 60, 2.0, 1401)
	_trees(holder, catalog, "peach", peaches, 0.8, 1.25)
	_trees(holder, catalog, "pine", pines, 0.9, 1.4)
	_drive_rocks(holder, lay, rocks, 1.2, 3.2)
	_peach_avenue(holder, catalog, lay)

	# Spirit deer grazing on the eastern meadow and the lotus isle.
	var deer_spots := [Vector2(96, 44), Vector2(104, 52), Vector2(88, 58), Vector2(-246, 170), Vector2(-270, 128)]
	for i in deer_spots.size():
		var p: Vector2 = deer_spots[i]
		var deer := _drive_scene(DRIVE_DEER)
		deer.position = Vector3(p.x, lay.height(p.x, p.y), p.y)
		deer.rotation.y = float(i) * 1.7
		holder.add_child(deer)

	# Shafts of sunlight slanting across the palace.
	for i in 4:
		ZoneBuilder.add_god_ray(holder, Vector3(-60.0 + i * 38.0, 70.0, -20.0 + i * 12.0), 16.0, 150.0,
			Vector3(-28.0, 35.0 + i * 6.0, 18.0), Color(1.0, 0.88, 0.6), 0.16)

	_satellites_celestial(holder, lay, catalog)
	ZoneBuilder._add_ambient_particles(holder, "GoldMotes", 380, Vector3(220, 30, 220), 30.0,
		Color(1.0, 0.86, 0.5, 0.8), 2.2, Vector3(0.2, 0.4, 0.1), 0.3, 0.9, Vector3(0, 0.02, 0), Vector2(0.16, 0.16), 9.0)
	if main.is_empty():
		push_warning("RealmBuilder: celestial layout has no main continent")

static func _satellites_celestial(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var place := func(slot: StringName, tag: String, nudge: Vector2, s: float, yaw_deg: float) -> Node3D:
		var c: Vector2 = (lay.island(tag).c as Vector2) + nudge
		var n := catalog.spawn_raw(slot, s)
		n.position = Vector3(c.x, lay.height(c.x, c.y), c.y)
		n.rotation_degrees.y = yaw_deg
		_recolor(n, RealmLayout.CELESTIAL)
		holder.add_child(n)
		return n
	place.call(&"hex_pavilion", "lotus_isle", Vector2(12, -12), 1.3, 20.0)
	place.call(&"hex_pavilion", "crane_terrace", Vector2.ZERO, 1.4, 0.0)
	place.call(&"ancient_house", "jade_falls", Vector2(-4, 10), 1.4, 180.0)
	place.call(&"sword_stele", "jade_falls", Vector2(14, 18), 1.6, 0.0)
	place.call(&"sword_stele", "sky_garden", Vector2.ZERO, 1.8, 30.0)
	place.call(&"hex_pavilion", "east_watch", Vector2.ZERO, 1.2, 0.0)
	place.call(&"immortal_pagoda", "south_gate", Vector2.ZERO, 2.2, 0.0)
	var props := [&"stone_lantern", &"sword_stele", &"incense_brazier", &"spirit_vein"]
	var i := 0
	for isl in lay.islands:
		if not String(isl.tag).begins_with("isle_"):
			continue
		var slot: StringName = props[i % props.size()]
		place.call(slot, String(isl.tag), Vector2.ZERO, 1.4, float(i) * 37.0)
		i += 1

static func _peach_avenue(holder: Node3D, catalog: ModelCatalog, lay: RealmLayout) -> void:
	var xfs: Array[Transform3D] = []
	var z := 100.0
	while z > 30.0:
		for s: float in [-1.0, 1.0]:
			if absf(z - 70.0) < 20.0:
				continue
			xfs.append(Transform3D(Basis(Vector3.UP, z).scaled(Vector3.ONE * 1.1), Vector3(s * 17.0, lay.height(s * 17.0, z), z)))
		z -= 16.0
	_trees(holder, catalog, "peach", xfs, 1.0, 1.0)

## Meadow points on island tops, clear of plazas, pools, terraces and rims.
static func _scatter_points(lay: RealmLayout, count: int, rim_clear: float, spacing: float, seed_value: int) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Transform3D] = []
	var taken: Array[Vector2] = []
	var tries := 0
	while out.size() < count and tries < count * 30:
		tries += 1
		var isl: Dictionary = lay.islands[rng.randi() % lay.islands.size()]
		var c: Vector2 = isl.c
		var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(isl.r)
		if lay.edge_distance(isl, p.x, p.y) < rim_clear or _blocked(lay, isl, p):
			continue
		var crowded := false
		for q in taken:
			if q.distance_squared_to(p) < spacing * spacing:
				crowded = true
				break
		if crowded:
			continue
		taken.append(p)
		out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, lay.height(p.x, p.y) - 0.2, p.y)))
	return out

static func _rim_points(lay: RealmLayout, count: int, inset: float, seed_value: int) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Transform3D] = []
	var tries := 0
	while out.size() < count and tries < count * 20:
		tries += 1
		var isl: Dictionary = lay.islands[rng.randi() % lay.islands.size()]
		var th := rng.randf() * TAU
		var p := lay.rim_point(isl, th, inset + rng.randf() * 5.0)
		if _blocked(lay, isl, Vector2(p.x, p.z)):
			continue
		out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3.DOWN * 0.3))
	return out

static func _blocked(lay: RealmLayout, isl: Dictionary, p: Vector2) -> bool:
	for pl in isl.plazas:
		if pl.has("b"):
			var a: Vector2 = pl.a
			var ab: Vector2 = (pl.b as Vector2) - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * t) < float(pl.r) + 4.0:
				return true
		elif p.distance_to(pl.c as Vector2) < float(pl.r) + 3.0:
			return true
	for t in lay.terraces:
		var c: Vector2 = t.c
		var half: Vector2 = t.half
		if absf(p.x - c.x) < half.x + 6.0 and absf(p.y - c.y) < half.y + 6.0:
			return true
	for span in lay.bridges:
		var a: Vector3 = span.a
		if p.distance_to(Vector2(a.x, a.z)) < 10.0:
			return true
		var b: Vector3 = span.b
		if p.distance_to(Vector2(b.x, b.z)) < 10.0:
			return true
	return false

static func _trees(holder: Node3D, catalog: ModelCatalog, kind: String, xfs: Array[Transform3D], s_min: float, s_max: float) -> void:
	var tree := catalog.spawn_hh3d_tree(kind)
	var mesh := ArrayMesh.new()
	catalog._append_node_meshes(tree, Transform3D.IDENTITY, mesh)
	tree.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = xfs.size() * 7 + kind.length()
	var scaled: Array[Transform3D] = []
	for xf in xfs:
		scaled.append(Transform3D(xf.basis.scaled(Vector3.ONE * rng.randf_range(s_min, s_max)), xf.origin))
	_mesh_scatter(holder, "Trees_" + kind, mesh, scaled, null, true, 650.0)

## TallRock / TallRock_2 / TallRock_3 from the Drive pack as outcrops.
static func _drive_rocks(holder: Node3D, lay: RealmLayout, xfs: Array[Transform3D], s_min: float, s_max: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + lay.side
	var groups: Array = [[], [], []]
	for xf in xfs:
		var k := rng.randi() % 3
		var s := rng.randf_range(s_min, s_max)
		(groups[k] as Array).append(Transform3D(xf.basis.scaled(Vector3(s, s * rng.randf_range(0.8, 1.4), s)), xf.origin + Vector3.DOWN * s * 0.3))
	for k in 3:
		var mesh := _drive_mesh(DRIVE_ROCKS[k], "")
		var typed: Array[Transform3D] = []
		typed.assign(groups[k])
		_mesh_scatter(holder, "DriveRocks%d" % k, mesh, typed, terrain_material(lay.side, 1), true, 800.0)

static func _drive_scene(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return Node3D.new()
	var ps := load(path) as PackedScene
	var n := ps.instantiate() as Node3D if ps != null else null
	return n if n != null else Node3D.new()

## First mesh in a Drive file (or the named part of it).
static func _drive_mesh(path: String, part: String) -> Mesh:
	var key := "mesh_%s_%s" % [path, part]
	if _materials.has(key):
		return _materials[key] as Mesh
	var scene := _drive_scene(path)
	var found: Mesh = null
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if part == "" or mi.name == part:
			found = mi.mesh
			break
	scene.free()
	_materials[key] = found
	return found

## A stone or wooden lantern from the Drive lantern set, glowing warm.
static func _drive_lantern(holder: Node3D, part: String, pos: Vector3, s: float) -> void:
	var mesh := _drive_mesh(DRIVE_LANTERNS, part)
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for si in mesh.get_surface_count():
		var src := mesh.surface_get_material(si)
		var mat_name := src.resource_name if src != null else ""
		mi.set_surface_override_material(si, _lantern_material(mat_name))
	mi.position = pos
	mi.scale = Vector3.ONE * s
	holder.add_child(mi)
	_light(holder, pos + Vector3.UP * 1.1 * s, Color(1.0, 0.74, 0.42), 1.4, 9.0)

static func _lantern_material(mat_name: String) -> Material:
	if mat_name.contains("emission"):
		return _flat_material("lantern_flame", Color(1.0, 0.8, 0.5), Color(1.0, 0.66, 0.32), 5.0)
	if mat_name.contains("translucent"):
		return _flat_material("lantern_paper", Color(1.0, 0.92, 0.78), Color(1.0, 0.72, 0.40), 1.6)
	if mat_name.contains("metal"):
		return _iron()
	if mat_name.contains("wood"):
		return _flat_material("lantern_wood", Color(0.30, 0.10, 0.07), Color.BLACK, 0.0, 0.0, 0.6)
	return terrain_material(RealmLayout.CELESTIAL, 2)

# ------------------------------------------------------------------ Ma Giới

## U Minh Ma Thành: black-stone keep crowned by two great horns, spiked
## towers and ember-lit slits, set on the fortress terraces.
static func _fortress(root: Node3D, lay: RealmLayout, offset: Vector3, near: bool) -> void:
	var holder := Node3D.new()
	holder.name = "Fortress"
	holder.position = offset
	root.add_child(holder)
	var stone := terrain_material(RealmLayout.DEMON, 2)
	var rock := terrain_material(RealmLayout.DEMON, 1, true)
	for t in lay.terraces:
		var c: Vector2 = t.c
		var half: Vector2 = t.half
		var top: float = t.top
		_block(holder, Vector3(c.x, top - 6.0, c.y), Vector3(half.x * 2.0, 12.0, half.y * 2.0), stone, 0.0, near)
		_block(holder, Vector3(c.x, top + 0.1, c.y), Vector3(half.x * 2.0 + 0.4, 0.25, half.y * 2.0 + 0.4), _ember(), 0.0, false)
	var steps: Array[Transform3D] = []
	for ramp in lay.ramps:
		_stairs(steps, ramp)
	_box_scatter(holder, "Stairs", steps, stone)
	if near:
		for ramp in lay.ramps:
			var a: Vector3 = ramp.a
			var b: Vector3 = ramp.b
			var shape := BoxShape3D.new()
			var along := b - a
			shape.size = Vector3(float(ramp.half_w) * 2.0, 0.4, along.length())
			_static_body(holder, shape, Transform3D(Basis.looking_at(-along.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.DOWN * 0.2))

	var t2: Dictionary = lay.terraces[1]
	var base := Vector3((t2.c as Vector2).x + 4.0, float(t2.top), (t2.c as Vector2).y)
	# Keep and spire.
	_cone(holder, base + Vector3(0, 32, 0), 9.0, 14.0, 64.0, 8, stone, near)
	_cone(holder, base + Vector3(0, 64 + 17, 0), 0.0, 10.0, 34.0, 8, rock, false)
	_cone(holder, base + Vector3(0, 64 + 2, 0), 11.0, 11.0, 4.0, 8, stone, false)
	# Two great horns sweeping forward (-X, toward Thiên Giới) and up.
	for s: float in [-1.0, 1.0]:
		var h := MeshInstance3D.new()
		h.mesh = RealmMeshes.horn(base + Vector3(2, 56, s * 7.0), base + Vector3(-4, 84, s * 34.0), base + Vector3(-30, 104, s * 30.0), 6.5, 16, 8)
		h.material_override = rock
		holder.add_child(h)
		var h2 := MeshInstance3D.new()
		h2.mesh = RealmMeshes.horn(base + Vector3(6, 40, s * 9.0), base + Vector3(14, 54, s * 26.0), base + Vector3(2, 70, s * 30.0), 3.6, 12, 7)
		h2.material_override = rock
		holder.add_child(h2)
	# Corner towers with spiked crowns, curtain walls between them.
	var corners := [Vector3(-22, 0, -26), Vector3(-22, 0, 26), Vector3(22, 0, -26), Vector3(22, 0, 26)]
	for k in corners.size():
		var q: Vector3 = base + (corners[k] as Vector3)
		var tall := 40.0 if k < 2 else 34.0
		_cone(holder, q + Vector3(0, tall * 0.5 - 3.0, 0), 5.0, 7.5, tall + 6.0, 8, stone, near)
		_cone(holder, q + Vector3(0, tall + 9.0, 0), 0.0, 6.0, 18.0, 8, rock, false)
		for j in 6:
			var a := TAU * j / 6.0
			var spike := MeshInstance3D.new()
			spike.mesh = RealmMeshes.horn(q + Vector3(cos(a) * 5.0, tall - 1.0, sin(a) * 5.0),
				q + Vector3(cos(a) * 8.0, tall + 4.0, sin(a) * 8.0), q + Vector3(cos(a) * 9.0, tall + 11.0, sin(a) * 9.0), 1.2, 5, 5)
			spike.material_override = rock
			holder.add_child(spike)
	for pair in [[0, 1], [2, 3], [0, 2], [1, 3]]:
		var a: Vector3 = base + (corners[pair[0]] as Vector3)
		var b: Vector3 = base + (corners[pair[1]] as Vector3)
		var mid := (a + b) * 0.5
		var along := b - a
		var yaw := atan2(along.x, along.z)
		_block(holder, mid + Vector3(0, 9, 0), Vector3(3.5, 18.0, along.length() - 8.0), stone, yaw, near)
	# Ember-lit slits on keep and towers, the gate glowing in front.
	var slits: Array[Transform3D] = []
	for level: float in [18.0, 32.0, 46.0, 58.0]:
		var r := lerpf(14.0, 9.0, level / 64.0) + 0.15
		for j in 8:
			var a := TAU * (float(j) + 0.5) / 8.0
			var rot := Basis(Vector3.UP, -a + PI * 0.5)
			slits.append(Transform3D(_axes(rot.x, rot.y, rot.z, Vector3(0.9, 4.2, 0.4)), base + Vector3(cos(a) * r, level, sin(a) * r)))
	for k in corners.size():
		var q: Vector3 = base + (corners[k] as Vector3)
		for level: float in [14.0, 26.0]:
			for j in 4:
				var a := TAU * (float(j) + 0.5) / 4.0
				var rot := Basis(Vector3.UP, -a + PI * 0.5)
				slits.append(Transform3D(_axes(rot.x, rot.y, rot.z, Vector3(0.7, 3.0, 0.4)), q + Vector3(cos(a) * 6.6, level, sin(a) * 6.6)))
	_box_scatter(holder, "EmberSlits", slits, _ember())
	_block(holder, base + Vector3(-24.0, 7.0, 0), Vector3(1.0, 14.0, 9.0), _ember(), 0.0, false)
	if near:
		_light(holder, base + Vector3(-30.0, 8.0, 0), Color(1.0, 0.25, 0.1), 4.0, 50.0)
		_light(holder, base + Vector3(0, 70.0, 0), Color(1.0, 0.3, 0.15), 3.0, 90.0)

static func _cone(holder: Node3D, centre: Vector3, top_r: float, bottom_r: float, height: float, sides: int, mat: Material, solid: bool) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = sides
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = centre
	holder.add_child(mi)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bottom_r)
		shape.height = height
		_static_body(holder, shape, mi.transform)

static func _dress_demon(root: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var holder := Node3D.new()
	holder.name = "Dressing"
	root.add_child(holder)
	var main := lay.island("main")

	# Black road from the arrival plaza to the fortress stairs, braziers alongside.
	var road := {"a": Vector3(-104, lay.height(-104, 24), 24), "b": Vector3(-14, lay.height(-14, 2), 2), "half_w": 5.5, "arch": 0.0}
	var paving := MeshInstance3D.new()
	paving.mesh = RealmMeshes.deck(lay, road, 24, 0.5, 0.0)
	paving.position = Vector3.UP * 0.12
	paving.material_override = terrain_material(RealmLayout.DEMON, 2)
	holder.add_child(paving)
	for i in 6:
		var t := (float(i) + 0.5) / 6.0
		for s: float in [-1.0, 1.0]:
			var p := Vector2(lerpf(-104, -14, t), lerpf(24, 2, t)) + Vector2(-0.24, -0.97) * s * 8.0
			var brazier := catalog.spawn_raw(&"incense_brazier", 1.4)
			brazier.position = Vector3(p.x, lay.height(p.x, p.y), p.y)
			holder.add_child(brazier)
			if s > 0.0:
				_light(holder, brazier.position + Vector3.UP * 2.5, Color(1.0, 0.42, 0.14), 2.2, 18.0)

	# Jagged spires and dark outcrops; colossal swords driven into the rock.
	var spires := _scatter_points(lay, 46, 9.0, 22.0, 2201)
	var spire_mesh := catalog.extract_multimesh_array(&"karst_spire")
	var spire_xfs: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	for xf in spires:
		var s := rng.randf_range(0.45, 1.1)
		spire_xfs.append(Transform3D(xf.basis.scaled(Vector3(s, s * rng.randf_range(0.8, 1.5), s)), xf.origin + Vector3.UP * 12.0 * s))
	_mesh_scatter(holder, "Spires", spire_mesh, spire_xfs, terrain_material(RealmLayout.DEMON, 1, true), true, 900.0)
	_drive_rocks(holder, lay, _rim_points(lay, 80, 2.0, 2301), 1.4, 3.6)
	_drive_rocks(holder, lay, _scatter_points(lay, 40, 6.0, 10.0, 2401), 0.8, 2.0)
	for spot in [["horn_rock", Vector2(-6, 4), 1.4, 20.0], ["blood_altar", Vector2(-10, 14), 1.0, -35.0], ["main", Vector2(-60, -70), 1.2, 70.0]]:
		var c: Vector2 = (lay.island(spot[0]).c as Vector2) + (spot[1] as Vector2)
		var sword := catalog.spawn_raw(&"colossus_sword", float(spot[2]))
		sword.position = Vector3(c.x, lay.height(c.x, c.y) - 3.0, c.y)
		sword.rotation_degrees = Vector3(8.0, float(spot[3]), -12.0)
		_recolor(sword, RealmLayout.DEMON)
		holder.add_child(sword)

	# Blood altar ringed by steles; dark halls on the bone forge.
	var altar: Vector2 = lay.island("blood_altar").c
	for j in 8:
		var a := TAU * j / 8.0
		var p := altar + Vector2(cos(a), sin(a)) * 10.0
		var stele := catalog.spawn_raw(&"sword_stele", 1.6)
		stele.position = Vector3(p.x, lay.height(p.x, p.y), p.y)
		stele.rotation.y = -a
		_recolor(stele, RealmLayout.DEMON)
		holder.add_child(stele)
	var vein := catalog.spawn_raw(&"spirit_vein", 2.2)
	vein.position = Vector3(altar.x, lay.height(altar.x, altar.y), altar.y)
	_recolor(vein, RealmLayout.DEMON)
	holder.add_child(vein)
	_light(holder, vein.position + Vector3.UP * 5.0, Color(1.0, 0.15, 0.12), 3.0, 30.0)
	var forge: Vector2 = lay.island("bone_forge").c
	for s: float in [-1.0, 1.0]:
		var hall := catalog.spawn_raw(&"ancient_house", 1.5)
		hall.position = Vector3(forge.x + s * 12.0, lay.height(forge.x + s * 12.0, forge.y - 12.0), forge.y - 12.0)
		hall.rotation_degrees.y = 180.0
		_recolor(hall, RealmLayout.DEMON)
		holder.add_child(hall)
	var dark_gate := catalog.spawn_raw(&"immortal_pagoda", 2.0)
	var gate: Vector2 = lay.island("south_gate").c
	dark_gate.position = Vector3(gate.x, lay.height(gate.x, gate.y), gate.y)
	_recolor(dark_gate, RealmLayout.DEMON)
	holder.add_child(dark_gate)

	# Colossal chains binding the islands together and trailing into the abyss.
	_chains(holder, lay, catalog)
	var props := [&"incense_brazier", &"sword_stele", &"spirit_vein"]
	var i := 0
	for isl in lay.islands:
		if not String(isl.tag).begins_with("isle_"):
			continue
		var c: Vector2 = isl.c
		var n := catalog.spawn_raw(props[i % props.size()], 1.4)
		n.position = Vector3(c.x, lay.height(c.x, c.y), c.y)
		_recolor(n, RealmLayout.DEMON)
		holder.add_child(n)
		i += 1

	ZoneBuilder._add_ambient_particles(holder, "Embers", 700, Vector3(260, 40, 260), 20.0,
		Color(1.0, 0.42, 0.12, 0.9), 3.5, Vector3(0.1, 1.0, 0.05), 1.0, 3.2, Vector3(0, 0.15, 0), Vector2(0.14, 0.14), 7.0)
	if main.is_empty():
		push_warning("RealmBuilder: demon layout has no main continent")

static func _chains(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var mesh := catalog.extract_multimesh_array(&"iron_chain")
	if mesh == null:
		return
	var xfs: Array[Transform3D] = []
	var pairs := [["main", "chain_spire", 0.35], ["main", "horn_rock", -0.3], ["chain_spire", "blood_altar", 0.2],
		["main", "ember_isle", 0.25], ["horn_rock", "ember_isle", -0.2], ["main", "bone_forge", -0.25]]
	for pr in pairs:
		var ia := lay.island(pr[0])
		var ib := lay.island(pr[1])
		var ca: Vector2 = ia.c
		var cb: Vector2 = ib.c
		var dir := (cb - ca).normalized().rotated(float(pr[2]))
		var a := lay.rim_point(ia, dir.angle(), -2.0) + Vector3.DOWN * 8.0
		var b := lay.rim_point(ib, (-dir).angle(), -2.0) + Vector3.DOWN * 8.0
		_chain_links(xfs, a, b, a.distance_to(b) * 0.12, 2.4)
	# Chains hanging from the undersides into the clouds.
	for isl in lay.islands:
		var r: float = isl.r
		if r < 30.0:
			continue
		var c: Vector2 = isl.c
		for j in (4 if r > 100.0 else 2):
			var th := TAU * j / (4.0 if r > 100.0 else 2.0) + 0.6
			var p := lay.rim_point(isl, th, 3.0)
			_chain_links(xfs, p + Vector3.DOWN * 6.0, Vector3(p.x, CLOUD_Y - 10.0, p.z) + Vector3(cos(th), 0, sin(th)) * 12.0, 0.0, 1.8)
	_mesh_scatter(holder, "Chains", mesh, xfs, null, true, 1200.0)

## Links of the iron_chain model laid along a sagging curve from a to b.
static func _chain_links(xfs: Array[Transform3D], a: Vector3, b: Vector3, sag: float, s: float) -> void:
	var seg := 14.8 * s * 0.92
	var n := maxi(1, int(ceil(a.distance_to(b) / seg)))
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var along := p - prev
		var x_axis := along.normalized()
		var ref := Vector3.UP if absf(x_axis.y) < 0.9 else Vector3.FORWARD
		var z_axis := x_axis.cross(ref).normalized()
		var y_axis := z_axis.cross(x_axis).normalized()
		var basis := _axes(x_axis, y_axis, z_axis, Vector3(along.length() / 14.8, s, s))
		basis = basis.rotated(x_axis, float(i % 2) * PI * 0.5)
		xfs.append(Transform3D(basis, (prev + p) * 0.5))
		prev = p

## Re-tints the enhancer's architecture materials for a realm: gilded roofs
## and ivory lacquer in Thiên Giới, obsidian and dried blood in Ma Giới.
static func _recolor(node: Node, side: int) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var src := mi.get_active_material(si)
			if src == null:
				continue
			var key := "recolor_%d_%d" % [side, src.get_instance_id()]
			if not _materials.has(key):
				_materials[key] = _recolored(src, side)
			mi.set_surface_override_material(si, _materials[key] as Material)

static func _recolored(src: Material, side: int) -> Material:
	var demon := side == RealmLayout.DEMON
	var m := src.duplicate() as Material
	var tint := Color.WHITE
	if m is ShaderMaterial:
		var v: Variant = (m as ShaderMaterial).get_shader_parameter("tint")
		if v is Color:
			tint = v
	elif m is StandardMaterial3D:
		tint = (m as StandardMaterial3D).albedo_color
	var teal := tint.g > tint.r * 1.1 and tint.b > tint.r * 1.05
	var warm := tint.r > tint.g * 1.12 and tint.r > tint.b * 1.2
	var out: Color
	var metallic := -1.0
	var rough := -1.0
	if demon:
		if teal:
			out = Color(0.10, 0.07, 0.12)
			metallic = 0.35
			rough = 0.4
		elif warm:
			out = Color(0.32, 0.04, 0.05)
		else:
			out = tint.darkened(0.72).lerp(Color(0.16, 0.12, 0.15), 0.5)
	else:
		if teal:
			out = Color(0.98, 0.76, 0.34)
			metallic = 0.8
			rough = 0.32
		elif warm:
			out = Color(0.93, 0.89, 0.81)
		else:
			out = tint.lerp(Color(0.95, 0.93, 0.88), 0.45)
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		sm.set_shader_parameter("tint", out)
		if metallic >= 0.0:
			sm.set_shader_parameter("metallic_value", metallic)
			sm.set_shader_parameter("roughness_value", rough)
	elif m is StandardMaterial3D:
		var std := m as StandardMaterial3D
		std.albedo_color = out
		if metallic >= 0.0:
			std.metallic = metallic
			std.roughness = rough
	return m

# ------------------------------------------------------------------ between the realms

## The rift halfway to the other continent: a tilted spiral disc and a column
## of lightning running from the storm down into the cloud sea.
static func _vortex(root: Node3D, side: int) -> void:
	var holder := Node3D.new()
	holder.name = "Vortex"
	var toward := 1.0 if side == RealmLayout.CELESTIAL else -1.0
	holder.position = Vector3(toward * RealmLayout.SEPARATION * 0.5, VORTEX_HEIGHT, -80.0)
	root.add_child(holder)
	var disc := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(400.0, 400.0)
	disc.mesh = qm
	var dm := ShaderMaterial.new()
	dm.shader = VORTEX_SHADER
	dm.set_shader_parameter("part", 0)
	disc.material_override = dm
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Face back toward the continent, tipped so its spiral reads from below.
	disc.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-90.0 * toward), 0.0)
	holder.add_child(disc)
	for k in 2:
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 7.0 - k * 4.5
		cm.bottom_radius = 7.0 - k * 4.5
		cm.height = 1000.0
		cm.radial_segments = 16
		cm.rings = 1
		beam.mesh = cm
		var bm := ShaderMaterial.new()
		bm.shader = VORTEX_SHADER
		bm.set_shader_parameter("part", 1)
		bm.set_shader_parameter("hdr", 2.6 + k * 1.5)
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0.0, 250.0, 0.0)
		holder.add_child(beam)
	var ring := Node3D.new()
	ring.name = "VortexDebris"
	ring.add_to_group("realm_spin")
	holder.add_child(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var xfs: Array[Transform3D] = []
	for i in 70:
		var a := rng.randf() * TAU
		var r := rng.randf_range(150.0, 290.0)
		xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3.ONE * rng.randf_range(2.0, 9.0)),
			Vector3(cos(a) * r, rng.randf_range(-40.0, 40.0), sin(a) * r)))
	_mesh_scatter(ring, "Shards", RealmMeshes.rock(909), xfs, terrain_material(side, 1, true), false, 3600.0)
	_light(holder, Vector3.ZERO, Color(0.85, 0.7, 1.0), 6.0, 520.0)

## The other realm, seen across the void: shells, falls and its landmark.
static func _backdrop(root: Node3D, other: RealmLayout, catalog: ModelCatalog) -> void:
	var holder := Node3D.new()
	holder.name = "FarRealm"
	root.add_child(holder)
	var offset := RealmLayout.other_offset(1 - other.side)
	_islands(holder, other, false, offset)
	_bridges(holder, other, catalog, offset, false)
	_falls(holder, other, offset, false)
	_cloud_banks(holder, other, offset)
	if other.side == RealmLayout.CELESTIAL:
		_palace(holder, other, catalog, offset, false)
	else:
		_fortress(holder, other, offset, false)
	RealmScenery.backdrop(holder, other, catalog, offset)
	var own_light := Color(1.0, 0.94, 0.84) * 0.95 if other.side == RealmLayout.CELESTIAL else Color(0.62, 0.30, 0.30) * 0.6
	var far_mats := {}
	for child in holder.find_children("*", "GeometryInstance3D", true, false):
		var gi := child as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := gi.material_override as ShaderMaterial
		if sm == null or sm.shader != TERRAIN_SHADER:
			continue
		if not far_mats.has(sm):
			var far := sm.duplicate() as ShaderMaterial
			far.set_shader_parameter("self_lit", 1.0)
			far.set_shader_parameter("self_light", Vector3(own_light.r, own_light.g, own_light.b))
			far_mats[sm] = far
		gi.material_override = far_mats[sm]
