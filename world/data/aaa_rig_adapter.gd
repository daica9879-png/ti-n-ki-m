class_name AAARigAdapter
extends Node
## Universal Skeletal Animation & Weapon-Socket Adapter for ANY Rigged 3D .glb!
## Seamlessly drives BOTH the 24-bone ti-n-ki-m character rigs AND any Mixamo / Tripo / Meshy /
## Blender AAA .glb dropped into assets/aaa_drops/chars/!

var anim_player: AnimationPlayer = null
var skeleton: Skeleton3D = null
var weapon_bone_idx: int = -1
var _clip_map: Dictionary = {} # logical_name -> actual_anim_name
var _current: String = ""
var _one_shot_timer: float = 0.0

func bind_model(root: Node) -> bool:
	anim_player = _find_node_of_type(root, "AnimationPlayer") as AnimationPlayer
	skeleton = _find_node_of_type(root, "Skeleton3D") as Skeleton3D
	_clip_map.clear()
	_current = ""
	weapon_bone_idx = -1

	if skeleton != null:
		for candidate in ["WeaponSocket", "RightHand", "mixamorig:RightHand", "mixamorig_RightHand", "hand.R", "Hand_R", "R_Hand"]:
			var idx := skeleton.find_bone(candidate)
			if idx >= 0:
				weapon_bone_idx = idx
				break

	if anim_player == null:
		return false

	var anims := anim_player.get_animation_list()
	_map_fuzzy(anims, "idle", ["idle", "stand", "breath"])
	_map_fuzzy(anims, "walk", ["run", "walk", "move", "loco", "sprint"])
	_map_fuzzy(anims, "attack1", ["attack1", "slash", "sword", "attack", "combo"])
	_map_fuzzy(anims, "attack2", ["attack2", "attack3", "heavy", "attack"])
	_map_fuzzy(anims, "cast", ["cast", "skill", "magic", "spell", "palm"])
	_map_fuzzy(anims, "dash", ["dash", "dodge", "roll", "step"])
	_map_fuzzy(anims, "meditate", ["meditate", "sit", "lotus", "idle"])
	_map_fuzzy(anims, "ride", ["ride", "mount", "sit", "idle"])
	_map_fuzzy(anims, "fly", ["fly", "float", "hover", "jump", "idle"])

	# Ensure looping on base locomotion clips
	for k in ["idle", "walk", "meditate", "ride", "fly"]:
		if _clip_map.has(k):
			var anim := anim_player.get_animation(String(_clip_map[k]))
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR

	play_loop("idle")
	return not _clip_map.is_empty()

func has_rig_animations() -> bool:
	return anim_player != null and not _clip_map.is_empty()

func _map_fuzzy(anims: PackedStringArray, key: String, needles: Array) -> void:
	for needle in needles:
		for a in anims:
			if String(a).to_lower().find(String(needle)) >= 0:
				_clip_map[key] = String(a)
				return
	if anims.size() > 0:
		_clip_map[key] = String(anims[0])

func play_loop(logical: String) -> void:
	if anim_player == null or _one_shot_timer > 0.0:
		return
	var clip: String = String(_clip_map.get(logical, _clip_map.get("idle", "")))
	if clip == "" or clip == _current:
		return
	_current = clip
	anim_player.play(clip, 0.16)

func play_oneshot(logical: String, duration: float = 0.45) -> void:
	if anim_player == null:
		return
	var clip: String = String(_clip_map.get(logical, _clip_map.get("attack1", "")))
	if clip == "":
		return
	_one_shot_timer = duration
	_current = clip
	anim_player.play(clip, 0.08)

func update_state(speed: float, is_aerial: bool, is_meditating: bool, is_mounted: bool, delta: float) -> void:
	if _one_shot_timer > 0.0:
		_one_shot_timer = maxf(0.0, _one_shot_timer - delta)
		return
	if is_meditating:
		play_loop("meditate")
	elif is_mounted:
		play_loop("ride")
	elif is_aerial:
		play_loop("fly")
	elif speed > 0.45:
		play_loop("walk")
	else:
		play_loop("idle")

func get_weapon_world_pos(fallback: Vector3) -> Vector3:
	if skeleton != null and weapon_bone_idx >= 0 and is_instance_valid(skeleton):
		return skeleton.global_transform * skeleton.get_bone_global_pose(weapon_bone_idx).origin
	return fallback

static func _find_node_of_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for c in node.get_children():
		var found := _find_node_of_type(c, type_name)
		if found != null:
			return found
	return null
