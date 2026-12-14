extends RefCounted

const FOLDER := "res://assets/models/cultivators/"
const STYLES := ["kiem_tu", "chuong_tu", "the_tu_thien_loi", "the_tu_co_than",
	"phap_tu", "dan_tran_tu", "khong_gian_tu"]

static func style(dao: String, sect: String) -> String:
	if dao == "the_tu":
		return "the_tu_co_than" if sect == "co_than_nhat_mach" else "the_tu_thien_loi"
	return dao if dao in STYLES else ""

static func appearance(builder: CultivationBuilder) -> String:
	if builder.body_id != "":
		return builder.body_id
	return style(builder.dao_path_id, builder.sect_id)

static func spawn(key: String) -> Node3D:
	if (key not in STYLES and key not in CultivationBuilder.BODIES):
		return null
	var path := FOLDER + key + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if not scene:
		return null
	var model := scene.instantiate() as Node3D
	if compatible(model):
		model.set_meta("outfit", key)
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

# Keep the active skeleton, head, animation state and attachments. Swap both
# halves of a set together so the belt seam always matches.
static func dress(model: Node3D, key: String) -> bool:
	if not is_instance_valid(model) or (key not in STYLES and key not in CultivationBuilder.BODIES):
		return false
	if model.get_meta("outfit", "") == key:
		return true
	var donor := spawn(key)
	if donor == null:
		return false
	var parts := {}
	for part in ["BodyMesh", "HemMesh"]:
		var dst := model.find_child(part, true, false) as MeshInstance3D
		var src := donor.find_child(part, true, false) as MeshInstance3D
		if not dst or not src or not src.mesh or not src.skin:
			donor.free()
			return false
		parts[dst] = src
	for dst in parts:
		dst.mesh = parts[dst].mesh
		dst.skin = parts[dst].skin
	model.set_meta("outfit", key)
	donor.free()
	return true
