class_name FootPlacer
extends SkeletonModifier3D
## Terrain-aware foot raycast placer running BEFORE TwoBoneIK3D on 23-bone Skeleton3D.

@export var feet: Array[StringName] = [&"LeftFoot", &"RightFoot"]
@export var targets: Array[NodePath] = []
@export var hips: StringName = &"Hips"
@export var ankle_height: float = 0.075
@export var ray_up: float = 0.45
@export var ray_down: float = 0.85
@export_flags_3d_physics var mask: int = 1
@export var max_drop: float = 0.28

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_inside_tree():
		return
	var w3d := sk.get_world_3d()
	if w3d == null:
		return
	var space := w3d.direct_space_state
	var xf := sk.global_transform
	var corrections: Array[float] = []

	for i in range(feet.size()):
		var bi := sk.find_bone(feet[i])
		if bi < 0:
			continue
		var animated := xf * sk.get_bone_global_pose(bi).origin
		var q := PhysicsRayQueryParameters3D.create(animated + Vector3.UP * ray_up, animated + Vector3.DOWN * ray_down, mask)
		var hit := space.intersect_ray(q)
		var lift := maxf(0.0, animated.y - xf.origin.y - ankle_height)
		var target := animated
		if not hit.is_empty():
			target = Vector3(animated.x, hit.position.y + ankle_height + lift, animated.z)
		corrections.append(target.y - animated.y)
		if i < targets.size():
			var node := get_node_or_null(targets[i]) as Node3D
			if node != null:
				node.global_position = target

	var drop := 0.0
	for c: float in corrections:
		drop = minf(drop, c)
	drop = maxf(drop, -max_drop)
	var hb := sk.find_bone(hips)
	if hb >= 0 and drop < -0.002:
		var p := sk.get_bone_pose_position(hb)
		sk.set_bone_pose_position(hb, p + (xf.basis.inverse() * Vector3(0.0, drop, 0.0)))
