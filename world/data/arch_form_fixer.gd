class_name ArchFormFixer
extends RefCounted
## Repairs the structural form of the procedural xianxia architecture GLBs.
##
## Their generator built every cylinder / prism primitive along +Z instead of
## +Y: pillars lie on their side and poke through walls, hexagonal plinths and
## teleport discs stand on edge half sunk into the ground, lantern caps and
## posts face sideways, the banner pole lies flat. Boxes and hand-modelled
## shells (roofs, rings, rails) are fine.
##
## The fix runs once per model at load time and never touches the assets: each
## connected island of a mesh surface whose vertices all sit on exactly two
## Z planes (a Z-axis prism with more than a box's 8 corners) is turned about
## its own center so that its axis points up. A prism that would then touch
## nothing but does attach to the rest of the model when laid along X instead
## (the banner crossbar) is laid along X. Replacement models supplied through
## AssetDropRegistry are spawned before this runs and are left alone.

const SLOTS := {
	&"ancient_house": true,
	&"hex_pavilion": true,
	&"teleport_array": true,
	&"banner_pole": true,
	&"stone_lantern": true,
	&"incense_brazier": true,
	&"lantern_string": true,
}

const WELD := 0.0005
const PLANE_EPS := 0.002
const CONTACT_PAD := 0.03

## Original mesh instance id -> repaired ArrayMesh (or the original when sound).
static var _repaired: Dictionary = {}

static func repair(root: Node, slot: StringName) -> void:
	if not SLOTS.has(slot) or root == null:
		return
	var instances := _mesh_instances(root)
	var pending := false
	for mi in instances:
		if mi.mesh != null and not _repaired.has(mi.mesh.get_instance_id()):
			pending = true
	if pending:
		_repair_model(root, instances)
	for mi in instances:
		if mi.mesh == null:
			continue
		var fixed: Mesh = _repaired.get(mi.mesh.get_instance_id(), null)
		if fixed != null and fixed != mi.mesh:
			mi.mesh = fixed

static func _mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out

static func _relative_xform(root: Node, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf

## Islands of every surface of every mesh in the model, with candidates marked.
static func _repair_model(root: Node, instances: Array[MeshInstance3D]) -> void:
	var islands: Array[Dictionary] = []
	var surfaces: Dictionary = {}  # mesh id -> Array of surface arrays
	for mi in instances:
		var mesh := mi.mesh
		if mesh == null or surfaces.has(mesh.get_instance_id()):
			continue
		var xf := _relative_xform(root, mi)
		var per_surface: Array = []
		for si in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(si)
			per_surface.append(arrays)
			if mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			for island in _islands(arrays):
				island["mesh"] = mesh.get_instance_id()
				island["surface"] = si
				island["xf"] = xf
				islands.append(island)
		surfaces[mesh.get_instance_id()] = per_surface

	# Pass 1: stand every Z prism upright.
	for island in islands:
		island["box"] = island["xf"] * (island["aabb"] as AABB)
		if island["prism"]:
			island["axis"] = Vector3.AXIS_Y
			island["box"] = island["xf"] * _oriented_box(island["aabb"], Vector3.AXIS_Y)
	# Pass 2: lay a prism along X instead when only that attaches it.
	var changed := false
	for island in islands:
		if not island["prism"]:
			continue
		changed = true
		var up_box: AABB = island["box"]
		if _contacts(island, up_box, islands) > 0:
			continue
		var side_box: AABB = island["xf"] * _oriented_box(island["aabb"], Vector3.AXIS_X)
		if _contacts(island, side_box, islands) > 0:
			island["axis"] = Vector3.AXIS_X
			island["box"] = side_box

	for mi in instances:
		var mesh := mi.mesh
		if mesh == null or _repaired.has(mesh.get_instance_id()):
			continue
		_repaired[mesh.get_instance_id()] = mesh
	if not changed:
		return

	for mi in instances:
		var mesh := mi.mesh
		if mesh == null or _repaired[mesh.get_instance_id()] != mesh:
			continue
		var mine := islands.filter(func(i: Dictionary) -> bool:
			return i["mesh"] == mesh.get_instance_id() and i["prism"])
		if mine.is_empty():
			continue
		var per_surface: Array = surfaces[mesh.get_instance_id()]
		for island in mine:
			var arrays: Array = per_surface[island["surface"]]
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var c: Vector3 = (island["aabb"] as AABB).get_center()
			for vi: int in island["verts"]:
				verts[vi] = c + _turn(verts[vi] - c, island["axis"])
			arrays[Mesh.ARRAY_VERTEX] = verts
		var fixed := ArrayMesh.new()
		fixed.resource_name = mesh.resource_name
		for si in mesh.get_surface_count():
			var arrays: Array = per_surface[si]
			fixed.add_surface_from_arrays(mesh.surface_get_primitive_type(si), arrays)
			fixed.surface_set_material(si, mesh.surface_get_material(si))
			fixed.surface_set_name(si, mesh.surface_get_name(si))
		_repaired[mesh.get_instance_id()] = fixed

## Maps the prism's Z axis onto `axis` (Y: tilt about X, X: turn about Y).
static func _turn(d: Vector3, axis: int) -> Vector3:
	if axis == Vector3.AXIS_X:
		return Vector3(d.z, d.y, -d.x)
	return Vector3(d.x, d.z, -d.y)

static func _oriented_box(box: AABB, axis: int) -> AABB:
	var s := box.size
	var size := Vector3(s.z, s.y, s.x) if axis == Vector3.AXIS_X else Vector3(s.x, s.z, s.y)
	return AABB(box.get_center() - size * 0.5, size)

static func _contacts(island: Dictionary, box: AABB, islands: Array[Dictionary]) -> int:
	var grown := box.grow(CONTACT_PAD)
	var n := 0
	for other in islands:
		if is_same(other, island):
			continue
		if grown.intersects(other["box"]):
			n += 1
	return n

## Connected islands of one triangle surface (vertices welded by position).
static func _islands(arrays: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return out
	var idx: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX] != null:
		idx = arrays[Mesh.ARRAY_INDEX]
	else:
		idx = PackedInt32Array(range(verts.size()))
	var parent := PackedInt32Array()
	parent.resize(verts.size())
	var weld: Dictionary = {}
	for i in verts.size():
		var key := verts[i].snapped(Vector3.ONE * WELD)
		parent[i] = weld.get(key, i)
		if not weld.has(key):
			weld[key] = i
	for t in idx.size() / 3:
		var a := _root(parent, idx[t * 3])
		for j in [1, 2]:
			var b := _root(parent, idx[t * 3 + j])
			if a != b:
				parent[b] = a
	var groups: Dictionary = {}
	for i in verts.size():
		var r := _root(parent, i)
		if not groups.has(r):
			groups[r] = PackedInt32Array()
		var g: PackedInt32Array = groups[r]
		g.append(i)
		groups[r] = g
	for r in groups:
		var members: PackedInt32Array = groups[r]
		var box := AABB(verts[members[0]], Vector3.ZERO)
		var unique: Dictionary = {}
		for vi in members:
			box = box.expand(verts[vi])
			unique[verts[vi].snapped(Vector3.ONE * WELD)] = true
		out.append({
			"verts": members,
			"aabb": box,
			"prism": unique.size() > 8 and _planes(unique, 2) == 2 and _planes(unique, 0) > 2 and _planes(unique, 1) > 2,
		})
	return out

static func _planes(points: Dictionary, axis: int) -> int:
	var values: Dictionary = {}
	for p: Vector3 in points:
		values[snappedf(p[axis], PLANE_EPS)] = true
		if values.size() > 2:
			break
	return values.size()

static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i
