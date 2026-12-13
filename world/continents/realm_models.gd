class_name RealmModels
extends RefCounted
## Slots for the 3D models Thiên Giới and Ma Giới are waiting on.
##
## Drop a file named after its slot into ROOT, for example
## res://assets/models/realm/tg_dragon.glb, and the realm uses it the next
## time it is built, scaled to the slot's size, so the file's own units do not
## matter. Until a file arrives every slot falls back to a stand-in built from
## code or from the existing model library. A model with an AnimationPlayer has
## its first animation looped (flight, wing beat, swaying).
##
## Conventions for supplied files: Y up, the front facing +Z (the glTF
## default), origin anywhere: the slot re-centres it. assets/models/realm/
## README.md lists every slot in Vietnamese for whoever supplies the models.

const ROOT := "res://assets/models/realm/"
const EXTENSIONS := ["glb", "gltf", "fbx", "obj"]

## slot: [fit, metres]. fit "height" scales the model to that height and
## stands it on the ground at its origin; "length" scales its longest
## horizontal side and stands it on the ground; "flying" scales its longest
## side and centres it on its origin (creatures in flight).
const SLOTS := {
	# Thiên Giới
	"tg_dragon": ["flying", 70.0],
	"tg_phoenix": ["flying", 16.0],
	"tg_crane": ["flying", 3.2],
	"tg_peak_a": ["height", 60.0],
	"tg_peak_b": ["height", 46.0],
	"tg_peak_c": ["height", 34.0],
	"tg_pine": ["height", 12.0],
	"tg_peach": ["height", 9.0],
	"tg_willow": ["height", 10.0],
	"tg_bamboo": ["height", 9.0],
	"tg_flowers": ["height", 0.7],
	"tg_gate": ["length", 16.0],
	"tg_pagoda": ["height", 30.0],
	"tg_pavilion": ["height", 10.0],
	"tg_bell_tower": ["height", 16.0],
	"tg_spirit_beast": ["height", 4.0],
	"tg_statue": ["height", 26.0],
	# Ma Giới
	"mg_dragon": ["flying", 80.0],
	"mg_bat": ["flying", 4.0],
	"mg_crow": ["flying", 1.8],
	"mg_peak_a": ["height", 60.0],
	"mg_peak_b": ["height", 46.0],
	"mg_peak_c": ["height", 34.0],
	"mg_dead_tree": ["height", 10.0],
	"mg_bones": ["length", 3.0],
	"mg_crystal": ["height", 5.0],
	"mg_tower": ["height", 40.0],
	"mg_gate": ["length", 16.0],
	"mg_obelisk": ["height", 9.0],
	"mg_cage": ["height", 5.0],
	"mg_statue": ["height", 28.0],
	"mg_beast": ["height", 5.0],
}

static var _meshes := {}

## The supplied file for a slot, or "" while the slot is still empty.
static func path(slot: String) -> String:
	for ext in EXTENSIONS:
		var p := "%s%s.%s" % [ROOT, slot, ext]
		if ResourceLoader.exists(p):
			return p
	return ""

static func has(slot: String) -> bool:
	return path(slot) != ""

## A fresh, fitted instance of the slot's model (its animation playing), or
## null while the slot is empty.
static func scene(slot: String) -> Node3D:
	var raw := _load(slot)
	if raw == null:
		return null
	var holder := Node3D.new()
	holder.name = "Slot_" + slot
	raw.transform = _fit(raw, slot)
	holder.add_child(raw)
	for ap: AnimationPlayer in raw.find_children("*", "AnimationPlayer", true, false):
		var names := ap.get_animation_list()
		if names.is_empty():
			continue
		var anim := ap.get_animation(names[0])
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
		ap.play(names[0])
		break
	return holder

## The slot's model baked into one fitted mesh for MultiMesh scatter, or null
## while the slot is empty. Cached per slot.
static func mesh(slot: String) -> Mesh:
	if _meshes.has(slot):
		return _meshes[slot] as Mesh
	var raw := _load(slot)
	var out: ArrayMesh = null
	if raw != null:
		out = ArrayMesh.new()
		_bake(raw, _fit(raw, slot), out)
		raw.free()
		if out.get_surface_count() == 0:
			out = null
	_meshes[slot] = out
	return out

static func _load(slot: String) -> Node3D:
	var p := path(slot)
	if p == "":
		return null
	var res := load(p)
	if res is PackedScene:
		var n := (res as PackedScene).instantiate()
		if n is Node3D:
			return n as Node3D
		n.free()
		return null
	if res is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = res as Mesh
		return mi
	return null

## Scale and offset that fit the model to its slot.
static func _fit(raw: Node3D, slot: String) -> Transform3D:
	var box := _bounds(raw, Transform3D.IDENTITY)
	var spec: Array = SLOTS.get(slot, ["height", 1.0])
	var fit: String = spec[0]
	var want: float = spec[1]
	var size := box.size
	var have: float
	match fit:
		"height":
			have = size.y
		"length":
			have = maxf(size.x, size.z)
		_:
			have = maxf(size.x, maxf(size.y, size.z))
	var s := want / maxf(have, 0.001)
	var centre := box.get_center()
	var shift := Vector3(-centre.x, -box.position.y if fit != "flying" else -centre.y, -centre.z) * s
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), shift) * raw.transform

static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	var here := xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		box = here * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for child in n.get_children():
		var b := _bounds(child, here)
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	return box

static func _bake(n: Node, xf: Transform3D, out: ArrayMesh) -> void:
	var here := xf
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for si in mi.mesh.get_surface_count():
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.append_from(mi.mesh, si, here)
				var mat := mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat == null:
					mat = mi.material_override
				st.set_material(mat)
				st.commit(out)
	for child in n.get_children():
		if child is Node3D:
			_bake(child, here * (child as Node3D).transform, out)
