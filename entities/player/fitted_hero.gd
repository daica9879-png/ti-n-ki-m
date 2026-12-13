extends RefCounted

const FOLDER := "res://assets/models/cultivators/"
const STYLES := ["kiem_tu", "chuong_tu", "the_tu_thien_loi", "the_tu_co_than",
	"phap_tu", "dan_tran_tu", "khong_gian_tu"]

static func style(dao: String, sect: String) -> String:
	if dao == "the_tu":
		return "the_tu_co_than" if sect == "co_than_nhat_mach" else "the_tu_thien_loi"
	return dao if dao in STYLES else ""

static func spawn(key: String) -> Node3D:
	if key not in STYLES:
		return null
	var path := FOLDER + key + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if not scene:
		return null
	var model := scene.instantiate() as Node3D
	if compatible(model):
		return model
	push_warning("Rig or skin mismatch in " + path)
	model.free()
	return null

static func compatible(model: Node3D) -> bool:
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if rigs.size() != 1:
		return false
	var rig := rigs[0] as Skeleton3D
	var reference := (load("res://assets/models/actors/player.glb") as PackedScene).instantiate()
	var base := reference.find_child("*Skeleton*", true, false) as Skeleton3D
	var valid := base != null and _matches(rig, base)
	reference.free()
	if valid:
		for part in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			if mesh.mesh and mesh.skin and mesh.get_node_or_null(mesh.skeleton) == rig:
				return true
	return false

static func _matches(rig: Skeleton3D, base: Skeleton3D) -> bool:
	# Clip translations and rotations are authored in the template's joint axes.
	for joint in CultivatorAnimator.ALL_BONES:
		var idx := rig.find_bone(joint)
		var src := base.find_bone(joint)
		if idx < 0 or src < 0:
			return false
		var parent := base.get_bone_parent(src)
		var expected := rig.find_bone(base.get_bone_name(parent)) if parent >= 0 else -1
		if rig.get_bone_parent(idx) != expected:
			return false
		var rest := rig.get_bone_rest(idx)
		var target := base.get_bone_rest(src)
		if rest.origin.distance_to(target.origin) > 0.005:
			return false
		for axis in 3:
			if rest.basis[axis].distance_to(target.basis[axis]) > 0.01:
				return false
	return true
