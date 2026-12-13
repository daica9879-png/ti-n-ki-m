class_name RealmScenery
extends RefCounted
## Second dressing pass over the twin realms, after RealmBuilder has laid the
## islands, bridges, palace and fortress: crags on the mountains RealmLayout
## raised, floating islets, cloud drifting between the islands, trees and
## flowers (dead trees, bones and blood crystals in Ma Giới), more
## architecture, and the streams of kim quang (golden light) and ma khí
## (demonic miasma) that bind each realm together.
##
## Every model goes through a RealmModels slot first, so a supplied file
## replaces its stand-in without touching this code.

const STREAM_SHADER := preload("res://shaders/realm/realm_stream.gdshader")
## Đại Việt rock spires (normalised to 1 m tall) standing in for the
## mountain slots until real models arrive: slender, medium, stubby.
const VIET_SPIRES := ["spire_c", "spire_b", "spire_a"]
const PEAK_SLOTS := ["peak_a", "peak_b", "peak_c"]

## Circles (x, z, radius) taken by architecture, kept clear of flora.
static var _reserved: Array[Vector3] = []
## Spots where a pillar of light (or of miasma) rises from a building.
static var _pillars: Array[Vector3] = []
static var _materials := {}

static func build(root: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	_reserved.clear()
	_pillars.clear()
	var holder := Node3D.new()
	holder.name = "Scenery"
	root.add_child(holder)
	for isl in lay.islands:
		if isl.tag != "main":
			_reserved.append(Vector3((isl.c as Vector2).x, (isl.c as Vector2).y, 22.0))
	var celestial := lay.side == RealmLayout.CELESTIAL
	if celestial:
		_architecture_celestial(holder, lay, catalog)
	else:
		_architecture_demon(holder, lay, catalog)
	_mountains(holder, lay, catalog, Vector3.ZERO, true)
	_islets(holder, lay, catalog)
	_drifting_clouds(holder, lay)
	if celestial:
		_flora_celestial(holder, lay, catalog)
		_kim_quang(holder, lay, Vector3.ZERO, true)
	else:
		_flora_demon(holder, lay, catalog)
		_ma_khi(holder, lay, Vector3.ZERO, true)

## The far realm across the void keeps its silhouette: crags and great streams.
static func backdrop(holder: Node3D, other: RealmLayout, catalog: ModelCatalog, offset: Vector3) -> void:
	_mountains(holder, other, catalog, offset, false)
	if other.side == RealmLayout.CELESTIAL:
		_kim_quang(holder, other, offset, false)
	else:
		_ma_khi(holder, other, offset, false)

# ------------------------------------------------------------------ helpers

static func _prefix(lay: RealmLayout) -> String:
	return "tg" if lay.side == RealmLayout.CELESTIAL else "mg"

## Mesh for a slot, else the fallback; `native` receives the height the mesh
## stands at scale 1 so callers can size either alike.
static func _slot_mesh(slot: String, fallback: Mesh, fallback_height: float) -> Array:
	var supplied := RealmModels.mesh(slot)
	if supplied != null:
		return [supplied, float(RealmModels.SLOTS[slot][1]), true]
	return [fallback, fallback_height, false]

## Node for a slot, else the fallback node (which may be null).
static func _slot_node(slot: String, fallback: Node3D, fallback_height: float, want_height: float) -> Node3D:
	var supplied := RealmModels.scene(slot)
	if supplied != null:
		if fallback != null:
			fallback.free()
		supplied.scale = Vector3.ONE * (want_height / float(RealmModels.SLOTS[slot][1]))
		return supplied
	if fallback != null:
		fallback.scale *= want_height / maxf(fallback_height, 0.001)
	return fallback

static func _viet_mesh(catalog: ModelCatalog, piece: String) -> Mesh:
	var mi := catalog.viet.make(piece) if catalog != null else null
	if mi == null:
		return null
	var m := mi.mesh
	mi.free()
	return m

static func _ground(lay: RealmLayout, p: Vector2) -> Vector3:
	return Vector3(p.x, lay.walkable(p.x, p.y), p.y)

static func _is_free(lay: RealmLayout, p: Vector2, clear := 2.0) -> bool:
	for c in _reserved:
		if p.distance_to(Vector2(c.x, c.y)) < c.z + clear:
			return false
	for isl in lay.islands:
		if lay.edge_distance(isl, p.x, p.y) >= 0.0:
			return not RealmBuilder._blocked(lay, isl, p)
	return false

## Points on island tops, weighted by island area, clear of everything planned.
static func _points(lay: RealmLayout, count: int, seed_value: int, rim_clear: float, spacing: float, on_slopes := true) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var weights: Array[float] = []
	var total := 0.0
	for isl in lay.islands:
		total += float(isl.r) * float(isl.r)
		weights.append(total)
	var out: Array[Transform3D] = []
	var taken: Array[Vector2] = []
	var tries := 0
	while out.size() < count and tries < count * 25:
		tries += 1
		var pick := rng.randf() * total
		var isl: Dictionary = lay.islands[0]
		for i in weights.size():
			if pick <= weights[i]:
				isl = lay.islands[i]
				break
		var p := (isl.c as Vector2) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(isl.r)
		if lay.edge_distance(isl, p.x, p.y) < rim_clear or not _is_free(lay, p):
			continue
		if not on_slopes and _slope(lay, p) > 0.6:
			continue
		var crowded := false
		for q in taken:
			if q.distance_squared_to(p) < spacing * spacing:
				crowded = true
				break
		if crowded:
			continue
		taken.append(p)
		out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, lay.height(p.x, p.y) - 0.25, p.y)))
	return out

static func _slope(lay: RealmLayout, p: Vector2) -> float:
	var dx := lay.height(p.x + 1.5, p.y) - lay.height(p.x - 1.5, p.y)
	var dz := lay.height(p.x, p.y + 1.5) - lay.height(p.x, p.y - 1.5)
	return Vector2(dx, dz).length() / 3.0

static func _scaled(xfs: Array[Transform3D], s_min: float, s_max: float, seed_value: int, squash := 1.0) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Transform3D] = []
	for xf in xfs:
		var s := rng.randf_range(s_min, s_max)
		out.append(Transform3D(xf.basis.scaled(Vector3(s, s * squash, s)), xf.origin))
	return out

static func _std(key: String, albedo: Color, emission := Color.BLACK, energy := 0.0, rough := 0.85, vertex_colour := false) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	if vertex_colour:
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m

## Golden glazed tiles on the arch shader's roof texture set, matching the
## palace roofs the enhancer dresses.
static func _roof_material() -> ShaderMaterial:
	if _materials.has("roof_tiles"):
		return _materials["roof_tiles"] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = PbrMaterialEnhancer.ARCH_SHADER
	var maps := PbrMaterialEnhancer._texture_set("roof")
	m.set_shader_parameter("use_textures", not maps.is_empty())
	if not maps.is_empty():
		m.set_shader_parameter("albedo_tex", maps[0])
		m.set_shader_parameter("normal_tex", maps[1])
		m.set_shader_parameter("roughness_tex", maps[2])
		var mean: Color = PbrMaterialEnhancer._TEX_MEANS.get("roof", Color(0.5, 0.5, 0.5))
		m.set_shader_parameter("tex_mean_srgb", Vector3(mean.r, mean.g, mean.b))
	var params := {"tint": Color(0.66, 0.42, 0.12), "tex_color": 0.2, "detail_contrast": 1.35, "tile_meters": 2.0, "normal_strength": 1.15,
		"roughness_value": 0.42, "roughness_tex_amount": 0.55, "specular_value": 0.6, "metallic_value": 0.15,
		"grime_strength": 0.0, "streaks": 0.1}
	for k in params:
		m.set_shader_parameter(k, params[k])
	_materials["roof_tiles"] = m
	return m

static func _add(holder: Node3D, n: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	if n == null:
		return null
	n.position = pos
	n.rotation.y = yaw
	holder.add_child(n)
	return n

static func _catalog_node(catalog: ModelCatalog, slot: StringName, s: float, side: int) -> Node3D:
	var n := catalog.spawn_raw(slot, s)
	if n != null:
		RealmBuilder._recolor(n, side)
	return n

# ------------------------------------------------------------------ mountains

## Crags on RealmLayout's peaks: a tall pillar on each "spire" with smaller ones
## on its flanks, stubby rocks on the hills, cloud wrapped round the slopes,
## and pines (dead trees in Ma Giới) clinging to them.
static func _mountains(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog, offset: Vector3, near: bool) -> void:
	var celestial := lay.side == RealmLayout.CELESTIAL
	var rng := RandomNumberGenerator.new()
	rng.seed = 5501 + lay.side
	var buckets: Array = [[], [], []]
	var variants: Array = []
	for k in 3:
		var fallback := _viet_mesh(catalog, VIET_SPIRES[k])
		var native := 1.0
		if fallback == null:
			fallback = RealmMeshes.rock(400 + k, 3)
			native = 1.2
		variants.append(_slot_mesh("%s_%s" % [_prefix(lay), PEAK_SLOTS[k]], fallback, native))
	var slopes: Array[Transform3D] = []
	var wisps: Array[Transform3D] = []
	for pk in lay.peaks:
		var c: Vector2 = pk.c
		var h: float = pk.h
		var r: float = pk.r
		var summit := Vector3(c.x, lay.height(c.x, c.y), c.y)
		var kind := String(pk.kind)
		if kind == "spire":
			# A cluster of stone pillars, the tallest sunk deep into the peak so
			# the rock, not the smooth cone under it, makes the silhouette.
			var tall := h * rng.randf_range(0.95, 1.25)
			_crag(buckets, rng, 0 if tall > 34.0 else 1, summit + Vector3.DOWN * tall * 0.34, tall, rng.randf_range(0.72, 0.95), holder, near, offset)
			var n := rng.randi_range(4, 6)
			for j in n:
				var th := TAU * (float(j) + rng.randf_range(-0.25, 0.25)) / n
				var d := Vector2.from_angle(th) * r * rng.randf_range(0.22, 0.6)
				var g := lay.height(c.x + d.x, c.y + d.y)
				if g <= RealmLayout.VOID_Y + 1.0:
					continue
				var small := h * rng.randf_range(0.3, 0.62)
				_crag(buckets, rng, rng.randi_range(1, 2), Vector3(c.x + d.x, g - small * 0.22, c.y + d.y), small, rng.randf_range(0.6, 0.95), holder, near, offset)
		elif kind == "hill":
			for j in rng.randi_range(1, 2):
				var d := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.0, 0.45)
				var g := lay.height(c.x + d.x, c.y + d.y)
				if g > RealmLayout.VOID_Y + 1.0:
					var small := rng.randf_range(5.0, 13.0)
					_crag(buckets, rng, 2, Vector3(c.x + d.x, g - small * 0.2, c.y + d.y), small, rng.randf_range(0.8, 1.2), holder, near, offset)
		# Trees on the slopes, kept off the summit where a building may stand.
		for j in int(r * 0.32):
			var d := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.22, 0.9)
			var p := c + d
			if not _is_free(lay, p, 0.0):
				continue
			slopes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, lay.height(p.x, p.y) - 0.3, p.y)))
		# Bands of cloud wrapped round the mountain's waist.
		if kind != "hill" and h > 14.0:
			for j in rng.randi_range(2, 3):
				var y := summit.y - h * rng.randf_range(0.25, 0.6)
				var s := r * rng.randf_range(1.1, 1.8)
				var at := Vector3(c.x, y, c.y) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * r
				wisps.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, -PI * 0.5) * Basis.IDENTITY.scaled(Vector3(s * 1.6, s, 1.0)), at + offset))
	var rock_mat := RealmBuilder.terrain_material(lay.side, 1, true)
	if celestial:
		# Grey karst for the crags, darker than the cream island cliffs so a
		# tall pillar reads as rock and not as a whitewashed stupa.
		rock_mat = _crag_material(rock_mat)
	for k in 3:
		var v: Array = variants[k]
		var xfs: Array[Transform3D] = []
		xfs.assign(buckets[k])
		var scaled: Array[Transform3D] = []
		for xf in xfs:
			scaled.append(Transform3D(xf.basis.scaled(Vector3.ONE / float(v[1])), xf.origin + offset))
		RealmBuilder._mesh_scatter(holder, "Crags%d" % k, v[0], scaled, null if bool(v[2]) else rock_mat, near, 3600.0)
	if not wisps.is_empty():
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		RealmBuilder._mesh_scatter(holder, "PeakCloud", qm, wisps, RealmBuilder._cloud_material(lay.side, true), false, 3600.0)
	if near and not slopes.is_empty():
		if celestial:
			_trees(holder, catalog, "tg_pine", "pine", slopes, 0.7, 1.25)
		else:
			_dead_trees(holder, slopes, 0.6, 1.1, 811)

static func _crag_material(base: ShaderMaterial) -> ShaderMaterial:
	if _materials.has("crag_celestial"):
		return _materials["crag_celestial"] as ShaderMaterial
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("rock_a", Color(0.55, 0.55, 0.51))
	m.set_shader_parameter("rock_b", Color(0.29, 0.31, 0.29))
	m.set_shader_parameter("top_a", Color(0.16, 0.30, 0.12))
	m.set_shader_parameter("top_b", Color(0.26, 0.38, 0.15))
	_materials["crag_celestial"] = m
	return m

## One crag: a basis sized to `height` (in units of the variant's native
## height, divided out later) with slender horizontal scale, plus collision.
static func _crag(buckets: Array, rng: RandomNumberGenerator, k: int, base: Vector3, height: float, slender: float, holder: Node3D, near: bool, offset: Vector3) -> void:
	var yaw := rng.randf() * TAU
	var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.08))
	var b := tilt * Basis(Vector3.UP, yaw).scaled(Vector3(height * slender, height, height * slender))
	(buckets[k] as Array).append(Transform3D(b, base))
	if near and height > 12.0:
		var shape := CylinderShape3D.new()
		shape.radius = height * slender * (0.26 if k == 0 else 0.3)
		shape.height = height * 0.85
		RealmBuilder._static_body(holder, shape, Transform3D(Basis.IDENTITY, base + offset + Vector3.UP * height * 0.42))

# ------------------------------------------------------------------ islets

## Small floating islets off the rims and through the open sky, each crowned
## with a tree, a shrine or (in Ma Giới) a dead tree, crystals or a brazier.
static func _islets(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var celestial := lay.side == RealmLayout.CELESTIAL
	var rng := RandomNumberGenerator.new()
	rng.seed = 6107 + lay.side
	var spots: Array[Vector4] = []
	for isl in lay.islands:
		var r: float = isl.r
		if r < 30.0:
			continue
		for i in (8 if r > 100.0 else 2):
			var th := rng.randf() * TAU
			var rim := lay.rim_point(isl, th, 0.0)
			var ir := rng.randf_range(4.0, 11.0)
			var p := rim + Vector3(cos(th), 0, sin(th)) * (ir + rng.randf_range(12.0, 45.0)) + Vector3.UP * rng.randf_range(-14.0, 36.0)
			if _islet_clear(lay, p, ir, spots):
				spots.append(Vector4(p.x, p.y, p.z, ir))
	var tries := 0
	while spots.size() < 52 and tries < 3000:
		tries += 1
		var p := Vector3(rng.randf_range(-620.0, 620.0), rng.randf_range(-24.0, 72.0), rng.randf_range(-620.0, 620.0))
		var ir := rng.randf_range(3.5, 9.0)
		if _islet_clear(lay, p, ir, spots):
			spots.append(Vector4(p.x, p.y, p.z, ir))
	var mat := RealmBuilder.terrain_material(lay.side, 0)
	var crowns: Array[Transform3D] = []
	var shrines := 0
	var group := Node3D.new()
	group.name = "Islets"
	holder.add_child(group)
	for i in spots.size():
		var sp := spots[i]
		var ir := sp.w
		var mesh := RealmMeshes.islet(7000 + i + lay.side * 100, ir, ir * rng.randf_range(1.6, 2.8))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = Vector3(sp.x, sp.y, sp.z)
		mi.rotation.y = rng.randf() * TAU
		group.add_child(mi)
		RealmBuilder._static_body(group, mesh.create_convex_shape(), mi.transform)
		var top := mi.position + Vector3.UP * ir * 0.1
		if celestial and ir > 7.0 and shrines < 6:
			shrines += 1
			var pav := _catalog_node(catalog, &"hex_pavilion", ir * 0.12, lay.side)
			_add(group, pav, top, rng.randf() * TAU)
			_pillars.append(top)
		elif not celestial and ir > 7.0 and shrines < 6:
			shrines += 1
			var brazier := catalog.spawn_raw(&"incense_brazier", 1.6)
			RealmBuilder._recolor(brazier, lay.side)
			_add(group, brazier, top)
			RealmBuilder._light(group, top + Vector3.UP * 2.0, Color(1.0, 0.35, 0.12), 2.0, 16.0)
		else:
			for j in (1 if ir < 6.0 else 2):
				var d := Vector2.from_angle(rng.randf() * TAU) * ir * rng.randf_range(0.0, 0.45)
				crowns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), top + Vector3(d.x, 0.0, d.y)))
	if celestial:
		var half := crowns.size() / 2
		_trees(holder, catalog, "tg_pine", "pine", crowns.slice(0, half), 0.6, 1.0)
		_trees(holder, catalog, "tg_peach", "peach", crowns.slice(half), 0.6, 0.95)
	else:
		_dead_trees(holder, crowns, 0.5, 0.9, 977)

static func _islet_clear(lay: RealmLayout, p: Vector3, ir: float, spots: Array[Vector4]) -> bool:
	for isl in lay.islands:
		if Vector2(p.x, p.z).distance_to(isl.c as Vector2) < float(isl.r) * 1.32 + ir + 12.0:
			return false
	for span in lay.bridges:
		var a: Vector3 = span.a
		var b: Vector3 = span.b
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if Vector2(p.x, p.z).distance_to(Vector2(a.x, a.z) + ab * t) < ir + 16.0:
			return false
	for s in spots:
		if Vector3(s.x, s.y, s.z).distance_to(p) < (s.w + ir) * 2.4:
			return false
	return absf(p.x) < RealmLayout.BOUND and absf(p.z) < RealmLayout.BOUND

# ------------------------------------------------------------------ cloud

## Camera-facing puffs drifting round the islands' flanks and in the open sky.
static func _drifting_clouds(holder: Node3D, lay: RealmLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3301 + lay.side
	var xfs: Array[Transform3D] = []
	for isl in lay.islands:
		var r: float = isl.r
		var depth: float = isl.depth
		for i in clampi(int(r / 11.0), 2, 14):
			var th := rng.randf() * TAU
			var rim := lay.rim_point(isl, th, 0.0)
			var s := clampf(r * rng.randf_range(0.5, 1.0), 18.0, 80.0)
			var p := rim + Vector3(cos(th), 0, sin(th)) * rng.randf_range(0.0, 26.0) + Vector3.DOWN * rng.randf_range(4.0, depth * 0.45)
			xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s * 1.5, s * 0.7, 1.0)), p))
	for i in 46:
		var p := Vector3(rng.randf_range(-640.0, 640.0), rng.randf_range(-45.0, 95.0), rng.randf_range(-640.0, 640.0))
		if lay.height(p.x, p.z) > p.y - 6.0:
			continue
		var s := rng.randf_range(40.0, 110.0)
		xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s * 1.6, s * 0.6, 1.0)), p))
	var mat := RealmBuilder._cloud_material(lay.side, true).duplicate() as ShaderMaterial
	mat.set_shader_parameter("billboard", 1.0)
	mat.set_shader_parameter("opacity", 0.55)
	mat.set_shader_parameter("soft_distance", 12.0)
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	RealmBuilder._mesh_scatter(holder, "DriftingCloud", qm, xfs, mat, false, 3600.0)

# ------------------------------------------------------------------ flora

static func _trees(holder: Node3D, catalog: ModelCatalog, slot: String, kind: String, xfs: Array[Transform3D], s_min: float, s_max: float) -> void:
	if xfs.is_empty():
		return
	var supplied := RealmModels.mesh(slot)
	# The library's cliff pine (about 35k vertices) is light enough to
	# instance by the hundred; the AAA peach is not, so peaches stay low-poly.
	if supplied == null and kind == "pine":
		supplied = _drop_mesh(&"cliff_pine")
	if supplied == null:
		RealmBuilder._trees(holder, catalog, kind, xfs, s_min, s_max)
		return
	RealmBuilder._mesh_scatter(holder, "Trees_" + slot, supplied, _scaled(xfs, s_min, s_max, xfs.size()), null, true, 700.0)

static var _drops := {}

## A drop-in library model merged into one mesh at its normalised size.
static func _drop_mesh(slot: StringName) -> Mesh:
	if _drops.has(slot):
		return _drops[slot]
	var mesh: ArrayMesh = null
	var node := AssetDropRegistry.try_spawn_drop(slot)
	if node != null:
		mesh = ArrayMesh.new()
		_merge_into(node, Transform3D.IDENTITY, mesh)
		node.free()
		if mesh.get_surface_count() == 0:
			mesh = null
	_drops[slot] = mesh
	return mesh

## Bakes every surface under `node` into `out`. Custom channels are dropped:
## they need format flags that add_surface_from_arrays cannot infer.
static func _merge_into(node: Node, parent: Transform3D, out: ArrayMesh) -> void:
	var xf := parent
	if node is Node3D:
		xf = parent * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mi := node as MeshInstance3D
		var normal_basis := xf.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			if arrays.is_empty():
				continue
			for k in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				arrays[k] = null
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				verts[i] = xf * verts[i]
			arrays[Mesh.ARRAY_VERTEX] = verts
			if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for i in normals.size():
					normals[i] = (normal_basis * normals[i]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
				var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
				for i in range(0, tangents.size(), 4):
					var t := (xf.basis * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])).normalized()
					tangents[i] = t.x
					tangents[i + 1] = t.y
					tangents[i + 2] = t.z
				arrays[Mesh.ARRAY_TANGENT] = tangents
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(out.get_surface_count() - 1, mi.get_active_material(s))
	for child in node.get_children():
		_merge_into(child, xf, out)

static func _dead_trees(holder: Node3D, xfs: Array[Transform3D], s_min: float, s_max: float, seed_value: int) -> void:
	if xfs.is_empty():
		return
	var supplied := RealmModels.mesh("mg_dead_tree")
	var bark := _std("bark", Color(0.11, 0.075, 0.07), Color(0.9, 0.12, 0.04), 0.0, 0.95)
	if supplied != null:
		RealmBuilder._mesh_scatter(holder, "DeadTrees", supplied, _scaled(xfs, s_min, s_max, seed_value), null, true, 700.0)
		return
	var groups: Array = [[], [], []]
	for i in xfs.size():
		(groups[i % 3] as Array).append(xfs[i])
	for k in 3:
		var typed: Array[Transform3D] = []
		typed.assign(groups[k])
		RealmBuilder._mesh_scatter(holder, "DeadTrees%d" % k, RealmMeshes.dead_tree(seed_value + k * 13, 9.0), _scaled(typed, s_min, s_max, seed_value + k), bark, true, 700.0)

## Flowers, one MultiMesh per island so distant islands drop theirs.
static func _flower_beds(holder: Node3D, lay: RealmLayout, per_area: float, palette: Array, seed_value: int) -> void:
	var supplied := RealmModels.mesh("tg_flowers") if lay.side == RealmLayout.CELESTIAL else null
	var meshes: Array[Mesh] = []
	if supplied != null:
		meshes.append(supplied)
	else:
		for k in 3:
			meshes.append(RealmMeshes.flowers(seed_value + k, palette))
	var mat: Material = null if supplied != null else _std("flowers_%d" % lay.side, Color.WHITE, Color.BLACK, 0.0, 0.9, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for isl in lay.islands:
		var r: float = isl.r
		var want := int(r * r * per_area)
		var buckets: Array = []
		for k in meshes.size():
			buckets.append([])
		var c: Vector2 = isl.c
		for i in want * 3:
			if i >= want * 3 or (buckets[0] as Array).size() + (buckets[buckets.size() - 1] as Array).size() > want:
				break
			var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r
			if lay.edge_distance(isl, p.x, p.y) < 3.0 or not _is_free(lay, p, 0.0) or _slope(lay, p) > 0.45:
				continue
			var s := rng.randf_range(0.8, 1.5)
			(buckets[rng.randi() % meshes.size()] as Array).append(
				Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, lay.height(p.x, p.y) - 0.05, p.y)))
		for k in meshes.size():
			var typed: Array[Transform3D] = []
			typed.assign(buckets[k])
			RealmBuilder._mesh_scatter(holder, "Flowers_%s_%d" % [isl.tag, k], meshes[k], typed, mat, false, 170.0)

static func _flora_celestial(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var group := Node3D.new()
	group.name = "Flora"
	holder.add_child(group)
	_trees(group, catalog, "tg_peach", "peach", _points(lay, 170, 3101, 6.0, 11.0, false), 0.75, 1.2)
	_trees(group, catalog, "tg_pine", "pine", RealmBuilder._rim_points(lay, 110, 4.0, 3201), 0.8, 1.35)
	_flower_beds(group, lay, 0.06, [Color(1.0, 0.62, 0.74), Color(0.98, 0.96, 0.92), Color(1.0, 0.82, 0.32), Color(0.78, 0.66, 1.0), Color(0.95, 0.32, 0.36)], 3301)

	# Weeping willows leaning over the ponds.
	var willows: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3401
	for pool in lay.pools:
		var pc: Vector3 = pool.c
		var pr: float = pool.r
		for j in 4:
			var th := rng.randf() * TAU
			var p := Vector2(pc.x, pc.z) + Vector2.from_angle(th) * (pr + rng.randf_range(3.0, 6.0))
			if _is_free(lay, p, 0.0):
				willows.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, lay.height(p.x, p.y) - 0.2, p.y)))
	var willow := _slot_mesh("tg_willow", _viet_mesh(catalog, "willow"), 0.93)
	if willow[0] != null:
		RealmBuilder._mesh_scatter(group, "Willows", willow[0], _scaled(willows, 9.0 / float(willow[1]), 11.5 / float(willow[1]), 3402), null, true, 700.0)
	else:
		RealmBuilder._trees(group, catalog, "peach", willows, 0.9, 1.1)

	# Bamboo groves on the western meadows and the larger satellites.
	var bamboo := _slot_mesh("tg_bamboo", catalog.extract_multimesh_array(&"bamboo_cluster"), 8.2)
	var groves: Array[Transform3D] = []
	for centre in _points(lay, 9, 3501, 10.0, 60.0, false):
		for j in 7:
			var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 7.0)
			var p := Vector2(centre.origin.x, centre.origin.z) + d
			if _is_free(lay, p, 0.0):
				groves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, lay.height(p.x, p.y) - 0.2, p.y)))
	RealmBuilder._mesh_scatter(group, "Bamboo", bamboo[0], _scaled(groves, 7.0 / float(bamboo[1]), 10.5 / float(bamboo[1]), 3502), null, true, 600.0)

	# Mossy boulders and stone lanterns.
	var moss := _viet_mesh(catalog, "moss_rock")
	if moss != null:
		RealmBuilder._mesh_scatter(group, "MossRocks", moss, _scaled(_points(lay, 90, 3601, 4.0, 8.0), 2.2, 5.5, 3602), null, true, 500.0)
	var lanterns: Array[Transform3D] = []
	for span in lay.bridges:
		for end in [span.a, span.b]:
			var e: Vector3 = end
			var other: Vector3 = span.b if end == span.a else span.a
			var inward := Vector3(e.x - other.x, 0, e.z - other.z).normalized()
			var side := inward.cross(Vector3.UP)
			for s: float in [-1.0, 1.0]:
				var p := e + inward * 5.5 + side * s * 5.2
				var g := lay.height(p.x, p.z)
				if g > RealmLayout.VOID_Y + 1.0:
					lanterns.append(Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.z)), Vector3(p.x, g - 0.1, p.z)))
	var toro := _viet_mesh(catalog, "toro")
	if toro != null:
		RealmBuilder._mesh_scatter(group, "Toro", toro, _scaled(lanterns, 2.2, 2.4, 3701), null, true, 500.0)
	else:
		RealmBuilder._mesh_scatter(group, "Toro", catalog.extract_multimesh_array(&"stone_lantern"), lanterns, null, true, 500.0)

	# Spirit beasts guarding the avenue, the palace steps and the isles.
	var beast_spots := [[Vector2(-12, 100), 0.0], [Vector2(12, 100), 0.0], [Vector2(-28, -1), 0.0], [Vector2(28, -1), 0.0]]
	for tag in ["lotus_isle", "crane_terrace", "sky_garden"]:
		var isl := lay.island(tag)
		if not isl.is_empty():
			beast_spots.append([(isl.c as Vector2) + Vector2(-9, -6), 2.4])
	for spot in beast_spots:
		var at: Vector2 = spot[0]
		var fallback: Node3D = catalog.viet.make("nine_tails")
		var beast := _slot_node("tg_spirit_beast", fallback, 1.0, 3.6)
		_add(group, beast, _ground(lay, at), float(spot[1]))

static func _flora_demon(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var group := Node3D.new()
	group.name = "Blight"
	holder.add_child(group)
	_dead_trees(group, _points(lay, 150, 4101, 5.0, 10.0), 0.6, 1.25, 4102)
	_dead_trees(group, RealmBuilder._rim_points(lay, 70, 3.0, 4103), 0.55, 1.0, 4104)

	var bone_mat := _std("bone", Color(0.66, 0.60, 0.50), Color.BLACK, 0.0, 0.8)
	var bones := _slot_mesh("mg_bones", RealmMeshes.bones(4201), 1.0)
	RealmBuilder._mesh_scatter(group, "Bones", bones[0], _scaled(_points(lay, 130, 4202, 3.0, 6.0), 0.8, 1.6, 4203), null if bool(bones[2]) else bone_mat, true, 400.0)

	var glow := _std("blood_crystal", Color(0.42, 0.03, 0.05), Color(1.0, 0.1, 0.08), 3.2, 0.25)
	var crystal := _slot_mesh("mg_crystal", RealmMeshes.crystals(4301), 5.0)
	var crystal_xfs := _points(lay, 64, 4302, 4.0, 14.0)
	RealmBuilder._mesh_scatter(group, "BloodCrystals", crystal[0], _scaled(crystal_xfs, 0.5, 1.3, 4303), null if bool(crystal[2]) else glow, true, 700.0)
	for i in mini(12, crystal_xfs.size()):
		RealmBuilder._light(group, crystal_xfs[i * crystal_xfs.size() / 12].origin + Vector3.UP * 2.5, Color(1.0, 0.18, 0.14), 1.8, 18.0)

	# Spike thickets of black rock.
	var spikes := RealmMeshes.compose([[null, [RealmMeshes.strut(Vector3.ZERO, Vector3(0.3, 4.2, 0.1), 0.7, 0.0, 5),
		RealmMeshes.strut(Vector3(0.9, 0, 0.4), Vector3(1.8, 2.8, 0.9), 0.45, 0.0, 5),
		RealmMeshes.strut(Vector3(-0.8, 0, -0.3), Vector3(-1.6, 3.2, -0.5), 0.5, 0.0, 5)]]])
	RealmBuilder._mesh_scatter(group, "Spikes", spikes, _scaled(_points(lay, 110, 4401, 3.0, 7.0), 0.7, 1.8, 4402), RealmBuilder.terrain_material(RealmLayout.DEMON, 1, true), true, 600.0)

	# A field of fallen sect blades below the blood altar and on the main isle.
	var blades: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4501
	var fields: Array[Vector2] = [Vector2(-70, 110), Vector2(-120, -80)]
	var altar := lay.island("blood_altar")
	if not altar.is_empty():
		fields.append((altar.c as Vector2) + Vector2(14, 14))
	for f in fields:
		for j in 18:
			var p := f + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 14.0
			if not _is_free(lay, p, 0.0):
				continue
			var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.05, 0.4))
			blades.append(Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI), Vector3(p.x, lay.height(p.x, p.y) + 0.8, p.y)))
	for k in 2:
		var typed: Array[Transform3D] = []
		for i in blades.size():
			if i % 2 == k:
				typed.append(blades[i])
		RealmBuilder._mesh_scatter(group, "FallenBlades%d" % k, catalog.extract_multimesh_array(&"sword_u_minh" if k == 0 else &"sword_xich_viem"), typed, null, true, 400.0)

	# Tattered war banners along the black road.
	for i in 5:
		var t := (float(i) + 0.2) / 5.0
		for s: float in [-1.0, 1.0]:
			var p := Vector2(lerpf(-104, -14, t), lerpf(24, 2, t)) + Vector2(-0.24, -0.97) * s * 11.0
			var banner := catalog.spawn_sect_banner(Color(0.30, 0.02, 0.03), 1.5)
			_add(group, banner, _ground(lay, p), rng.randf() * TAU)

# ------------------------------------------------------------------ architecture

static func _architecture_celestial(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var side := RealmLayout.CELESTIAL
	var group := Node3D.new()
	group.name = "Architecture"
	holder.add_child(group)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5101

	# Sơn môn gates over every bridge landing on the larger islands.
	_landing_gates(group, lay, func() -> Node3D:
		var g := _catalog_node(catalog, &"son_mon_co_lau", 1.0, side)
		return _slot_node("tg_gate", g, 12.4, 16.5))

	# Pavilions crowning the flat summits; pagodas on the higher hills.
	var hills: Array[Dictionary] = []
	for pk in lay.peaks:
		var c: Vector2 = pk.c
		if pk.kind == "summit":
			var top := Vector3(c.x, lay.height(c.x, c.y), c.y)
			var pav := _slot_node("tg_pavilion", _catalog_node(catalog, &"hex_pavilion", 1.0, side), 6.5, 10.0)
			_add(group, pav, top, rng.randf() * TAU)
			_reserved.append(Vector3(c.x, c.y, 9.0))
			_pillars.append(top)
		elif pk.kind == "hill" and float(pk.r) > 16.0:
			hills.append(pk)
	hills.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.h) > float(b.h))
	for i in mini(4, hills.size()):
		var c: Vector2 = hills[i].c
		var top := Vector3(c.x, lay.height(c.x, c.y) - 0.4, c.y)
		var fallback: Node3D = catalog.viet.make("pagoda")
		var fallback_h := 1.0
		if fallback == null:
			fallback = _catalog_node(catalog, &"immortal_pagoda", 1.0, side)
			fallback_h = 9.0
		_add(group, _slot_node("tg_pagoda", fallback, fallback_h, 28.0), top, rng.randf() * TAU)
		_reserved.append(Vector3(c.x, c.y, 10.0))
		_pillars.append(top + Vector3.UP * 28.0)

	# Bell and drum towers flanking the first flight of palace stairs.
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * 25.0, 14.0)
		var base := _ground(lay, at)
		var tower := _slot_node("tg_bell_tower", null, 1.0, 16.0)
		if tower == null:
			tower = Node3D.new()
			var pav := _catalog_node(catalog, &"hex_pavilion", 1.5, side)
			pav.position.y = 2.4
			tower.add_child(pav)
			var plinth := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(9.0, 2.4, 9.0)
			plinth.mesh = bm
			plinth.position.y = 1.2
			plinth.material_override = RealmBuilder.terrain_material(side, 2)
			tower.add_child(plinth)
			var hung := MeshInstance3D.new()
			if s < 0.0:
				hung.mesh = RealmMeshes.bell()
				hung.position.y = 4.6
			else:
				var cm := CylinderMesh.new()
				cm.top_radius = 1.3
				cm.bottom_radius = 1.3
				cm.height = 1.6
				hung.mesh = cm
				hung.rotation.x = PI * 0.5
				hung.position.y = 5.4
			hung.material_override = RealmBuilder._gold() if s < 0.0 else _std("drum", Color(0.55, 0.08, 0.06), Color.BLACK, 0.0, 0.5)
			tower.add_child(hung)
		_add(group, tower, base, PI if s > 0.0 else 0.0)
		_reserved.append(Vector3(at.x, at.y, 7.0))

	# Red-pillared colonnades along both flanks of the first terrace.
	var t1: Dictionary = lay.terraces[0]
	var cols: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var beams: Array[Transform3D] = []
	var t1c: Vector2 = t1.c
	var t1h: Vector2 = t1.half
	var top1: float = t1.top
	for s: float in [-1.0, 1.0]:
		var x := t1c.x + s * (t1h.x - 3.0)
		var z0 := t1c.y - t1h.y + 3.0
		var z1 := t1c.y + t1h.y - 8.0
		var z := z0
		while z <= z1:
			for dx: float in [-1.6, 1.6]:
				cols.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.7, 5.6, 0.7)), Vector3(x + dx, top1 + 2.8, z)))
			z += 5.0
		var length := z1 - z0 + 4.0
		var mid := Vector3(x, top1, (z0 + z1) * 0.5)
		beams.append(Transform3D(Basis.IDENTITY.scaled(Vector3(4.6, 0.6, length)), mid + Vector3.UP * 5.9))
		roofs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(6.4, 1.7, length + 1.0)), mid + Vector3.UP * 7.05))
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 10
	RealmBuilder._mesh_scatter(group, "ColonnadePillars", cyl, cols, _std("lacquer", Color(0.62, 0.07, 0.05), Color.BLACK, 0.0, 0.45), true, 900.0)
	var box := BoxMesh.new()
	RealmBuilder._mesh_scatter(group, "ColonnadeBeams", box, beams, RealmBuilder._gold(), true, 900.0)
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	RealmBuilder._mesh_scatter(group, "ColonnadeRoofs", prism, roofs, _roof_material(), true, 900.0)

	# A colossal statue in the rear garden (a golden sword until a statue model arrives).
	var garden := Vector2(0, -128)
	var plinth_h := 3.0
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 7.0
	pm.bottom_radius = 8.0
	pm.height = plinth_h
	pm.radial_segments = 8
	plinth.mesh = pm
	plinth.material_override = RealmBuilder.terrain_material(side, 2)
	var g := _ground(lay, garden)
	_add(group, plinth, g + Vector3.UP * plinth_h * 0.5)
	var statue := RealmModels.scene("tg_statue")
	if statue == null:
		statue = _catalog_node(catalog, &"colossus_sword", 1.0, side)
		statue.rotation_degrees = Vector3(0, 0, 90)
		statue.position = g + Vector3(0, plinth_h + 21.0, 0)
		group.add_child(statue)
	else:
		_add(group, statue, g + Vector3.UP * plinth_h, PI)
	_reserved.append(Vector3(garden.x, garden.y, 10.0))
	_pillars.append(g + Vector3.UP * 30.0)

static func _architecture_demon(holder: Node3D, lay: RealmLayout, catalog: ModelCatalog) -> void:
	var side := RealmLayout.DEMON
	var group := Node3D.new()
	group.name = "Architecture"
	holder.add_child(group)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5201
	var stone := RealmBuilder.terrain_material(side, 2)
	var bone := _std("bone", Color(0.66, 0.60, 0.50), Color.BLACK, 0.0, 0.8)
	var ember := RealmBuilder._ember()

	_landing_gates(group, lay, func() -> Node3D:
		var mi := MeshInstance3D.new()
		mi.mesh = RealmMeshes.horn_gate(16.0, bone, stone)
		return _slot_node("mg_gate", mi, 16.0, 16.0))

	# Spiked towers on the summits and the higher hills.
	var tower_mesh := RealmMeshes.demon_tower(40.0, stone, ember)
	var spots: Array[Vector3] = []
	for pk in lay.peaks:
		var c: Vector2 = pk.c
		if pk.kind == "summit" or (pk.kind == "hill" and float(pk.r) > 18.0):
			spots.append(Vector3(c.x, lay.height(c.x, c.y) - 0.6, c.y))
			_reserved.append(Vector3(c.x, c.y, 10.0))
	for isl in lay.islands:
		if String(isl.tag).begins_with("isle_") and float(isl.r) > 24.0 and spots.size() < 12:
			var c: Vector2 = isl.c
			spots.append(Vector3(c.x, lay.height(c.x, c.y) - 0.6, c.y))
	for i in spots.size():
		var h := 40.0 if i % 3 else 30.0
		var mi := MeshInstance3D.new()
		mi.mesh = tower_mesh
		var tower := _slot_node("mg_tower", mi, 40.0, h)
		_add(group, tower, spots[i], rng.randf() * TAU)
		RealmBuilder._light(group, spots[i] + Vector3.UP * h * 0.45, Color(1.0, 0.28, 0.1), 2.4, 30.0)
		_pillars.append(spots[i] + Vector3.UP * h)

	# Glowing rune obelisks along the black road and round the fortress plateau.
	var ob_xfs: Array[Vector3] = []
	for i in 4:
		var t := (float(i) + 0.6) / 4.5
		for s: float in [-1.0, 1.0]:
			var p := Vector2(lerpf(-104, -14, t), lerpf(24, 2, t)) + Vector2(-0.24, -0.97) * s * 15.0
			ob_xfs.append(_ground(lay, p))
	for j in 8:
		var a := TAU * j / 8.0
		ob_xfs.append(_ground(lay, Vector2(46, 0) + Vector2.from_angle(a) * 64.0))
	for p in ob_xfs:
		if lay.height(p.x, p.z) <= RealmLayout.VOID_Y + 1.0:
			continue
		var stele := _catalog_node(catalog, &"sword_stele", 1.0, side)
		_add(group, _slot_node("mg_obelisk", stele, 5.05, 9.0), p, rng.randf() * TAU)
	for i in 4:
		RealmBuilder._light(group, ob_xfs[i * 2] + Vector3.UP * 7.0, Color(0.85, 0.12, 0.3), 1.6, 16.0)

	# Cages hanging from chains under the rims.
	var chain_xfs: Array[Transform3D] = []
	var cage_mesh := _slot_mesh("mg_cage", RealmMeshes.cage(), 5.0)
	var cage_xfs: Array[Transform3D] = []
	for isl in lay.islands:
		var r: float = isl.r
		if r < 30.0:
			continue
		for j in (6 if r > 100.0 else 2):
			var th := rng.randf() * TAU
			var rim := lay.rim_point(isl, th, -1.0)
			var hang := Vector3(rim.x, rim.y - rng.randf_range(14.0, 30.0), rim.z) + Vector3(cos(th), 0, sin(th)) * 3.0
			RealmBuilder._chain_links(chain_xfs, rim + Vector3.DOWN * 3.0, hang, 0.0, 0.8)
			cage_xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), hang))
	RealmBuilder._mesh_scatter(group, "CageChains", catalog.extract_multimesh_array(&"iron_chain"), chain_xfs, null, true, 900.0)
	RealmBuilder._mesh_scatter(group, "Cages", cage_mesh[0], cage_xfs, null if bool(cage_mesh[2]) else RealmBuilder._iron(), true, 900.0)

	# The horned colossus on the ember isle, and beasts guarding the road.
	var ember_isle := lay.island("ember_isle")
	if not ember_isle.is_empty():
		var at := _ground(lay, ember_isle.c as Vector2)
		var statue := RealmModels.scene("mg_statue")
		if statue == null:
			statue = Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = RealmMeshes.compose([[stone, [RealmMeshes.strut(Vector3.ZERO, Vector3(0, 4, 0), 7.5, 6.5, 8)]],
				[bone, [[RealmMeshes.horn(Vector3(-3, 3.5, 0), Vector3(-12, 14, 0), Vector3(-5, 30, -2), 2.6, 14, 8), Transform3D.IDENTITY],
					[RealmMeshes.horn(Vector3(3, 3.5, 0), Vector3(12, 14, 0), Vector3(5, 30, -2), 2.6, 14, 8), Transform3D.IDENTITY]]]])
			statue.add_child(mi)
		_add(group, statue, at, PI)
		RealmBuilder._light(group, at + Vector3.UP * 14.0, Color(1.0, 0.2, 0.1), 3.0, 40.0)
		_pillars.append(at + Vector3.UP * 28.0)
	for spot in [Vector2(-96, 12), Vector2(-92, 36), Vector2(-6, -10), Vector2(-6, 14)]:
		var fallback: Node3D = catalog.viet.make("harpy")
		var beast := _slot_node("mg_beast", fallback, 1.0, 5.0)
		_add(group, beast, _ground(lay, spot), -PI * 0.5)
		_reserved.append(Vector3(spot.x, spot.y, 3.0))

## A gate over the island end of every bridge that lands on a larger island.
static func _landing_gates(group: Node3D, lay: RealmLayout, make: Callable) -> void:
	for span in lay.bridges:
		for end in [span.a, span.b]:
			var e: Vector3 = end
			var other: Vector3 = span.b if end == span.a else span.a
			var isl: Dictionary = {}
			for candidate in lay.islands:
				if lay.edge_distance(candidate, e.x, e.z) > -6.0:
					isl = candidate
					break
			if isl.is_empty() or float(isl.r) < 33.0:
				continue
			var inward := Vector3(e.x - other.x, 0, e.z - other.z).normalized()
			var at := e + inward * 4.0
			var gate := make.call() as Node3D
			if gate == null:
				continue
			_add(group, gate, Vector3(at.x, lay.walkable(at.x, at.z), at.z), atan2(inward.x, inward.z) + PI * 0.5)
			_reserved.append(Vector3(at.x, at.z, 9.0))

# ------------------------------------------------------------------ streams

static func _stream_material(dark: bool, core: Vector3, edge: Vector3, speed: float, strength: float, stretch := 0.25) -> ShaderMaterial:
	var key := "stream_%s_%s_%s_%.2f_%.2f_%.2f" % [dark, core, edge, speed, strength, stretch]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = STREAM_SHADER
	m.set_shader_parameter("dark", 1.0 if dark else 0.0)
	m.set_shader_parameter("core_col", core)
	m.set_shader_parameter("edge_col", edge)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("stretch", stretch)
	_materials[key] = m
	return m

static func _stream(holder: Node3D, name: String, points: PackedVector3Array, width: float, mat: ShaderMaterial, twist := 0.0) -> void:
	if points.size() < 2:
		return
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = RealmMeshes.ribbon(points, width, 6, twist)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 4000.0
	holder.add_child(mi)

static func _helix(centre: Vector3, r0: float, r1: float, y0: float, y1: float, turns: float, phase: float, n := 48) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		var a := phase + turns * TAU * t
		out.append(centre + Vector3(cos(a) * lerpf(r0, r1, t), lerpf(y0, y1, t), sin(a) * lerpf(r0, r1, t)))
	return out

static func _arc(a: Vector3, b: Vector3, lift: float, wobble: float, seed_value: int, n := 18) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var side := (b - a).cross(Vector3.UP).normalized()
	var out := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		var bulge := 4.0 * t * (1.0 - t)
		out.append(a.lerp(b, t) + Vector3.UP * lift * bulge + side * sin(t * TAU * 1.5 + rng.randf()) * wobble * bulge)
	return out

static func _column(base: Vector3, height: float, sway: float, seed_value: int, n := 14) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := PackedVector3Array()
	var ph := rng.randf() * TAU
	for i in n + 1:
		var t := float(i) / n
		out.append(base + Vector3(sin(t * 5.0 + ph) * sway * t, height * t, cos(t * 4.0 + ph) * sway * t))
	return out

## Kim quang: golden light spiralling up round the palace, rivers of light
## from the halo to each isle, pillars over shrines and pagodas, a drift of
## light down the avenue and a great stream into the rift.
static func _kim_quang(holder: Node3D, lay: RealmLayout, offset: Vector3, near: bool) -> void:
	var group := Node3D.new()
	group.name = "KimQuang"
	group.position = offset
	holder.add_child(group)
	var spiral := _stream_material(false, Vector3(1.35, 0.88, 0.26), Vector3(0.85, 0.42, 0.07), 0.4, 0.95)
	var river := _stream_material(false, Vector3(1.25, 0.82, 0.26), Vector3(0.75, 0.38, 0.07), 0.55, 0.75)
	var pillar := _stream_material(false, Vector3(1.3, 0.9, 0.34), Vector3(0.7, 0.4, 0.1), 0.3, 0.65, 0.12)
	# Two slow coils rising above the hall roof, framing it rather than veiling it.
	var hall := Vector3(0, 0, -58)
	for k in 2:
		_stream(group, "Spiral%d" % k, _helix(hall, 44.0, 70.0, 46.0, 150.0, 1.15, TAU * k / 2.0 + 0.6, 56), 3.0, spiral, 0.5)
	var halo := Vector3(0, 78, -66)
	var outer: Array[Dictionary] = []
	for isl in lay.islands:
		if isl.tag != "main" and not String(isl.tag).begins_with("isle_"):
			outer.append(isl)
	outer.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.r) > float(b.r))
	# Rivers of light from the palace out to the four greatest isles, starting
	# from the rim of the halo so they fan out instead of meeting in a knot.
	for i in mini(outer.size(), 4):
		var isl: Dictionary = outer[i]
		var c: Vector2 = isl.c
		var out := Vector3(c.x - halo.x, 0.0, c.y - halo.z).normalized()
		_stream(group, "River_%s" % isl.tag, _arc(halo + out * 40.0, Vector3(c.x, lay.height(c.x, c.y) + 30.0, c.y), 45.0, 8.0, 900 + i, 24), 3.4, river, 0.25)
	_stream(group, "ToRift", _arc(halo + Vector3.UP * 30.0, Vector3(RealmLayout.SEPARATION * 0.5, RealmBuilder.VORTEX_HEIGHT, -80.0), 60.0, 30.0, 977, 30), 7.0,
		_stream_material(false, Vector3(1.4, 0.95, 0.32), Vector3(0.85, 0.4, 0.1), 0.9, 0.85), 0.3)
	if not near:
		return
	for i in mini(_pillars.size(), 6):
		var p: Vector3 = _pillars[i]
		_stream(group, "Pillar", _column(p, 80.0, 2.5, int(p.x * 7.0 + p.z)), 2.0, pillar, 0.0)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 12:
			var z := 112.0 - k * 8.5
			pts.append(Vector3(s * (4.0 + sin(k * 0.9) * 2.5), lay.walkable(0, z) + 5.0 + sin(k * 1.3) * 1.5, z))
		_stream(group, "AvenueDrift", pts, 1.8, _stream_material(false, Vector3(1.2, 0.85, 0.3), Vector3(0.7, 0.4, 0.1), 0.5, 0.55), 0.0)

## Ma khí: miasma coiling round the keep, smoke climbing from every lava pool
## and tower, rivers of it flowing from the outer isles to the keep, a creeping
## fog on the black road and a great stream into the rift.
static func _ma_khi(holder: Node3D, lay: RealmLayout, offset: Vector3, near: bool) -> void:
	var group := Node3D.new()
	group.name = "MaKhi"
	group.position = offset
	holder.add_child(group)
	var coil := _stream_material(true, Vector3(1.2, 0.2, 0.35), Vector3(1.5, 0.2, 0.08), 0.32, 0.8)
	var smoke := _stream_material(true, Vector3(1.0, 0.18, 0.28), Vector3(1.2, 0.2, 0.06), 0.22, 0.55, 0.12)
	var river := _stream_material(true, Vector3(1.1, 0.18, 0.45), Vector3(1.0, 0.1, 0.3), 0.45, 0.6)
	var keep := Vector3(70, 0, 0)
	for k in 2:
		_stream(group, "Coil%d" % k, _helix(keep, 40.0, 62.0, 60.0, 165.0, 1.3, TAU * k / 2.0, 56), 6.0, coil, 0.6)
	for pool in lay.pools:
		var pc: Vector3 = pool.c
		_stream(group, "PoolSmoke", _column(pc + Vector3.UP * 1.0, 75.0, 12.0, int(pc.x + pc.z)), 7.0, smoke, 0.3)
	var crown := Vector3(70, 96, 0)
	var outer: Array[Dictionary] = []
	for isl in lay.islands:
		if isl.tag != "main" and not String(isl.tag).begins_with("isle_"):
			outer.append(isl)
	outer.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.r) > float(b.r))
	for i in mini(outer.size(), 7):
		var isl: Dictionary = outer[i]
		var c: Vector2 = isl.c
		_stream(group, "Flow_%s" % isl.tag, _arc(Vector3(c.x, lay.height(c.x, c.y) + 18.0, c.y), crown, 40.0, 16.0, 700 + i, 24), 5.0, river, 0.35)
	_stream(group, "ToRift", _arc(crown + Vector3.UP * 60.0, Vector3(-RealmLayout.SEPARATION * 0.5, RealmBuilder.VORTEX_HEIGHT, -80.0), 70.0, 34.0, 777, 30), 9.0,
		_stream_material(true, Vector3(1.4, 0.25, 0.5), Vector3(1.4, 0.15, 0.4), 0.8, 0.8), 0.3)
	if not near:
		return
	for i in mini(_pillars.size(), 10):
		var p: Vector3 = _pillars[i]
		_stream(group, "TowerSmoke", _column(p, 55.0, 6.0, int(p.x * 3.0 + p.z)), 5.0, smoke, 0.2)
	var pts := PackedVector3Array()
	for k in 12:
		var t := float(k) / 11.0
		var x := lerpf(-110.0, -10.0, t)
		var z := lerpf(26.0, 2.0, t) + sin(k * 1.1) * 4.0
		pts.append(Vector3(x, lay.walkable(x, z) + 2.4, z))
	_stream(group, "RoadFog", pts, 8.0, _stream_material(true, Vector3(0.8, 0.16, 0.25), Vector3(0.8, 0.12, 0.2), 0.35, 0.45), 0.0)
