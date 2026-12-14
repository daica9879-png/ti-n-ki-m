class_name CultivatorAnimator
extends Node
## Drives the 23-bone 3D rigged character with full Xianxia Donghua aesthetics:
## - 5 Supreme Sect 3D Outfits (Robe colors, flowing 3D robe skirt, Daoist hair & Sect Crowns, Back Relics!)
## - Full 3D Animation Suite: idle, walk, run, attack_swing, palm_double_thrust, palm_taiji_sweep,
##   sword_seal_cast, meditate_lotus, fly_sword_surf, air_stride_idle, air_stride_walk!

signal air_step_planted(foot_world_pos: Vector3)

const ROBE_SHADER := preload("res://shaders/xianxia_robe.gdshader")
const HAIR_GLB := "res://assets/models/xianxia/xianxia_long_hair.glb"
const SKIRT_GLB := "res://assets/models/xianxia/xianxia_robe_skirt.glb"
const GOURD_GLB := "res://assets/models/xianxia/xianxia_gourd_3d.glb"

const ALL_BONES: Array[String] = [
	"Root", "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes",
]

const THIGH_LEN := 0.40
const SHIN_LEN := 0.385
const ANKLE_H := 0.075
const HIPS_REST_Y := 0.90
const HIP_LEG_DY := 0.04
const FPS := 30.0

var skeleton: Skeleton3D = null
var anim_player: AnimationPlayer = null
var foot_placer: FootPlacer = null
var two_bone_ik: SkeletonModifier3D = null
var hand_sword: Node3D = null
var robe_mat: ShaderMaterial = null

var _head_att: BoneAttachment3D = null
var _chest_att: BoneAttachment3D = null
var _hips_att: BoneAttachment3D = null
var _outfit_props_root: Array[Node3D] = []
var _ponytail_node: Node3D = null

var _is_demon: bool = false
var _current_clip: String = ""
var _action_clip: String = ""
var _action_timer: float = 0.0
var _stride_phase: float = 0.0
var _last_step_half: int = -1
var _preserve_outfit := false
var _sway_t: float = 0.0

# Tripo binds its bones in local axes. Convert game-space rotations once
# while baking clips, leaving the original skeleton and mesh untouched.
var _rest_axes := {}
var _hip_origin := Vector3.ZERO

func _bind_axes() -> void:
	_rest_axes.clear()
	if skeleton.find_bone("LeftHandIndex1") < 0:
		return
	_hip_origin = skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin
	for joint in ALL_BONES:
		if joint == "Root":
			continue
		var idx := skeleton.find_bone(joint)
		var parent := skeleton.get_bone_parent(idx)
		var before := Quaternion.IDENTITY if parent < 0 else skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion().inverse()
		var after := skeleton.get_bone_global_rest(idx).basis.get_rotation_quaternion()
		_rest_axes[joint] = [before, after]

func _retarget(pose: Dictionary, clip: String) -> void:
	pose["Hips_pos"] += _hip_origin - Vector3.UP * HIPS_REST_Y
	if clip == "idle":
		pose["Hips_pos"] = _hip_origin
		for side in ["Left", "Right"]:
			for part in ["UpperLeg", "LowerLeg", "Foot"]:
				pose[side+part] = Quaternion.IDENTITY
	# The source arms already spread out in an A pose.
	for side in ["Left", "Right"]:
		var arm: String = side+"UpperArm"
		pose[arm] *= Quaternion(Vector3.BACK, deg_to_rad(-16.0 if side == "Left" else 16.0))
	for joint in _rest_axes:
		var axes: Array = _rest_axes[joint]
		pose[joint] = (axes[0] * pose[joint] * axes[1]).normalized()

func attach_to_rig(char_root: Node3D, is_demon: bool = false, enable_ik: bool = true, preserve_outfit: bool = false) -> bool:
	_preserve_outfit = preserve_outfit
	_is_demon = is_demon
	skeleton = _find_skeleton(char_root)
	if skeleton == null:
		return false

	_bind_axes()
	var skel_rel := String(char_root.get_path_to(skeleton))
	anim_player = AnimationPlayer.new()
	anim_player.name = "CultivatorAnimPlayer"
	char_root.add_child(anim_player)

	var lib := AnimationLibrary.new()
	var clips := [
		"idle", "walk", "run",
		"attack_swing", "palm_double_thrust", "palm_taiji_sweep", "sword_seal_cast", "meditate_lotus",
		"fly_sword_surf", "air_stride_idle", "air_stride_walk"
	]
	for clip_name: String in clips:
		lib.add_animation(clip_name, _bake_clip(clip_name, skel_rel))
	anim_player.add_animation_library(&"", lib)

	if not _preserve_outfit:
		_apply_xianxia_robe_shader(char_root)
	if not is_demon:
		_attach_hand_spirit_sword()
		if not _preserve_outfit:
			_setup_fashion_bone_anchors()
	if enable_ik and _rest_axes.is_empty() and ClassDB.class_exists("TwoBoneIK3D"):
		_setup_foot_ik(char_root)

	_play_clip("idle", 0.0)
	return true

func apply_sect_outfit(sect_dict: Dictionary) -> void:
	if _is_demon or sect_dict.is_empty():
		return
	var outfit: Dictionary = sect_dict.get("outfit", {})
	var c_main := _arr_to_color(outfit.get("robe_main", [0.92, 0.95, 0.95]))
	var c_trim := _arr_to_color(outfit.get("robe_trim", [0.14, 0.50, 0.50]))
	var c_sash := _arr_to_color(outfit.get("sash_accent", [0.90, 0.75, 0.30]))
	var c_boot := _arr_to_color(outfit.get("boot_col", [0.10, 0.14, 0.18]))
	var c_aura := _arr_to_color(outfit.get("aura_col", [0.38, 0.96, 1.0]))

	if robe_mat:
		robe_mat.set_shader_parameter("robe_white", c_main)
		robe_mat.set_shader_parameter("robe_jade", c_trim)
		robe_mat.set_shader_parameter("sash_gold", c_sash)
		robe_mat.set_shader_parameter("boot_ink", c_boot)

	# Swap hand-held sculpted High-Poly Sect Weapon (.glb, 7,300 - 8,280 tris!)
	var sid := String(sect_dict.get("id", "thai_thanh_kiem_cac"))
	_swap_hand_sculpted_weapon(ModelCatalog.weapon_slot_for_sect(sid))

	if _preserve_outfit:
		return
	# Rebuild 3D Fashion Attachments (Hair, Sect Crown, Flowing Robe Panels, Back Relic!)
	for old in _outfit_props_root:
		if is_instance_valid(old):
			old.queue_free()
	_outfit_props_root.clear()
	_ponytail_node = null

	var headwear := String(outfit.get("headwear", "jade_crown"))
	var back_acc := String(outfit.get("back_accessory", "floating_sword_sheath"))
	_build_3d_hair_and_crown(headwear, c_sash, c_aura)
	_build_3d_back_accessory(back_acc, c_main, c_trim, c_sash, c_aura)
	_build_3d_robe_skirt(c_main, c_trim, c_sash)

static func _arr_to_color(a: Variant) -> Color:
	if a is Array and a.size() >= 3:
		return Color(float(a[0]), float(a[1]), float(a[2]))
	return Color.WHITE

func _setup_fashion_bone_anchors() -> void:
	if skeleton == null:
		return
	if skeleton.find_bone("Head") >= 0:
		_head_att = BoneAttachment3D.new()
		_head_att.bone_name = &"Head"
		skeleton.add_child(_head_att)
	if skeleton.find_bone("Chest") >= 0:
		_chest_att = BoneAttachment3D.new()
		_chest_att.bone_name = &"Chest"
		skeleton.add_child(_chest_att)
	if skeleton.find_bone("Hips") >= 0:
		_hips_att = BoneAttachment3D.new()
		_hips_att.bone_name = &"Hips"
		skeleton.add_child(_hips_att)

func _build_3d_hair_and_crown(_headwear: String, _c_gold: Color, _c_aura: Color) -> void:
	if _head_att == null or not ResourceLoader.exists(HAIR_GLB):
		return
	var ps := ResourceLoader.load(HAIR_GLB) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate() as Node3D
	_head_att.add_child(root)
	_outfit_props_root.append(root)
	_ponytail_node = root

func _build_3d_back_accessory(back_acc: String, _c_main: Color, c_trim: Color, c_sash: Color, c_aura: Color) -> void:
	if _chest_att == null:
		return
	var root := Node3D.new()
	_chest_att.add_child(root)
	_outfit_props_root.append(root)

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = c_aura; glow_mat.emission_enabled = true
	glow_mat.emission = c_aura; glow_mat.emission_energy_multiplier = 2.0

	match back_acc:
		"floating_sword_sheath":
			var sp := String(ModelCatalog.SLOT_PATHS.get(&"sword_thanh_lien", ""))
			if ResourceLoader.exists(sp):
				var sw := (ResourceLoader.load(sp) as PackedScene).instantiate() as Node3D
				sw.position = Vector3(0.18, -0.35, -0.26)
				sw.rotation_degrees = Vector3(0.0, 0.0, 26.0)
				sw.scale = Vector3.ONE * 0.72
				root.add_child(sw)
		"golden_silk_ribbon":
			var halo_arc := MeshInstance3D.new()
			var tor := TorusMesh.new(); tor.inner_radius = 0.44; tor.outer_radius = 0.50; tor.rings = 32
			halo_arc.mesh = tor; halo_arc.position = Vector3(0.0, 0.28, -0.28)
			halo_arc.rotation_degrees = Vector3(88.0, 0.0, 0.0)
			halo_arc.material_override = glow_mat
			root.add_child(halo_arc)
		"void_cloak":
			var sp := String(ModelCatalog.SLOT_PATHS.get(&"sword_u_minh", ""))
			if ResourceLoader.exists(sp):
				var sw := (ResourceLoader.load(sp) as PackedScene).instantiate() as Node3D
				sw.position = Vector3(-0.18, -0.35, -0.26)
				sw.rotation_degrees = Vector3(0.0, 0.0, -28.0)
				sw.scale = Vector3.ONE * 0.72
				root.add_child(sw)
		"alchemy_gourd":
			if ResourceLoader.exists(GOURD_GLB):
				var g := (ResourceLoader.load(GOURD_GLB) as PackedScene).instantiate() as Node3D
				g.position = Vector3(-0.18, -0.05, -0.28)
				g.rotation_degrees = Vector3(12.0, 0.0, 24.0)
				g.scale = Vector3.ONE * 1.18
				root.add_child(g)
		"thunder_drums":
			for i in range(4):
				var a := deg_to_rad(float(i) * 55.0 - 82.5)
				var orb := MeshInstance3D.new()
				var so := SphereMesh.new(); so.radius = 0.095; so.height = 0.19
				orb.mesh = so; orb.position = Vector3(sin(a) * 0.56, 0.24 + cos(a) * 0.38, -0.26)
				orb.material_override = glow_mat
				root.add_child(orb)

func _build_3d_robe_skirt(c_main: Color, _c_trim: Color, c_sash: Color) -> void:
	if _hips_att == null or not ResourceLoader.exists(SKIRT_GLB):
		return
	var ps := ResourceLoader.load(SKIRT_GLB) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate() as Node3D
	root.position = Vector3(0.0, -0.02, 0.0)
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if meshes.size() >= 1:
		var m_skirt := StandardMaterial3D.new()
		m_skirt.albedo_color = c_main; m_skirt.roughness = 0.56; m_skirt.cull_mode = BaseMaterial3D.CULL_DISABLED
		(meshes[0] as MeshInstance3D).material_override = m_skirt
	if meshes.size() >= 2:
		var m_rib := StandardMaterial3D.new()
		m_rib.albedo_color = c_sash; m_rib.metallic = 0.72; m_rib.roughness = 0.26
		(meshes[1] as MeshInstance3D).material_override = m_rib
	_hips_att.add_child(root)
	_outfit_props_root.append(root)

func update_pose(horiz_speed: float, is_aerial: bool, flight_mode: String, is_meditating: bool, delta: float) -> void:
	if anim_player == null:
		return
	_sway_t += delta * (4.5 if is_aerial else 2.2)
	if _ponytail_node and is_instance_valid(_ponytail_node):
		var wind_lift := (28.0 if is_aerial else 6.0) + minf(26.0, horiz_speed * 2.0)
		_ponytail_node.rotation_degrees.x = lerpf(_ponytail_node.rotation_degrees.x, wind_lift + sin(_sway_t) * 6.0, delta * 8.0)

	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
		if _action_timer > 0.0:
			_play_clip(_action_clip, 0.05)
			if two_bone_ik:
				two_bone_ik.influence = 0.0
			return

	if is_meditating:
		if hand_sword:
			hand_sword.visible = false
		if two_bone_ik:
			two_bone_ik.influence = 0.0
		_play_clip("meditate_lotus", 0.22)
		anim_player.speed_scale = 1.0
		return

	if is_aerial:
		if two_bone_ik:
			two_bone_ik.influence = lerpf(two_bone_ik.influence, 0.0, delta * 14.0)
		var is_stride := (flight_mode == "air_stride" or flight_mode == "space_stride" or flight_mode == "void_walk")
		if is_stride:
			if hand_sword:
				hand_sword.visible = false
			if horiz_speed > 0.6:
				_play_clip("air_stride_walk", 0.16)
				anim_player.speed_scale = clampf(horiz_speed / 12.0, 0.75, 1.55)
				_tick_air_step_pulses(delta * anim_player.speed_scale)
			else:
				_play_clip("air_stride_idle", 0.22)
				anim_player.speed_scale = 1.0
				_last_step_half = -1
		else:
			if hand_sword:
				hand_sword.visible = false
			_play_clip("fly_sword_surf", 0.14)
			anim_player.speed_scale = 1.0
			_last_step_half = -1
	else:
		var palm_style := (GameState.builder != null and GameState.builder.uses_palm_basic_attacks())
		if hand_sword and not _is_demon:
			hand_sword.visible = not palm_style
		_last_step_half = -1
		if horiz_speed > 4.6:
			_play_clip("run", 0.12)
			anim_player.speed_scale = clampf(horiz_speed / 6.8, 0.8, 1.35)
		elif horiz_speed > 0.35:
			_play_clip("walk", 0.12)
			anim_player.speed_scale = clampf(horiz_speed / 2.8, 0.7, 1.4)
		else:
			_play_clip("idle", 0.16)
			anim_player.speed_scale = 1.0

		if two_bone_ik:
			var want_ik := 0.85 if horiz_speed < 0.35 else (0.35 if horiz_speed < 4.6 else 0.1)
			two_bone_ik.influence = lerpf(two_bone_ik.influence, want_ik, delta * 12.0)

func play_action(clip_name: String, duration: float = 0.44, show_sword: bool = false) -> void:
	if anim_player == null:
		return
	_action_clip = clip_name
	_action_timer = duration
	if hand_sword and not _is_demon:
		hand_sword.visible = show_sword
	_current_clip = ""
	_play_clip(clip_name, 0.05)
	anim_player.speed_scale = 1.15

func play_attack() -> void:
	var palm_style := (not _is_demon and GameState.builder != null and GameState.builder.uses_palm_basic_attacks())
	if palm_style:
		play_action("palm_double_thrust", 0.44, false)
	else:
		play_action("attack_swing", 0.38, not _is_demon)

func set_realm_aura(tier: int) -> void:
	if robe_mat:
		robe_mat.set_shader_parameter("aura_emissive", 0.15 + float(tier) * 0.32)

func _tick_air_step_pulses(step_dt: float) -> void:
	_stride_phase = fposmod(_stride_phase + step_dt / 1.10, 1.0)
	var half := 0 if _stride_phase < 0.5 else 1
	if half != _last_step_half and skeleton != null:
		_last_step_half = half
		var bone_name := "LeftFoot" if half == 0 else "RightFoot"
		var bi := skeleton.find_bone(bone_name)
		if bi >= 0:
			var foot_pos := skeleton.global_transform * skeleton.get_bone_global_pose(bi).origin
			air_step_planted.emit(foot_pos)

func _play_clip(clip_name: String, blend: float) -> void:
	if _current_clip == clip_name:
		return
	_current_clip = clip_name
	anim_player.play(clip_name, blend)

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var f := _find_skeleton(c)
		if f != null:
			return f
	return null

func _apply_xianxia_robe_shader(char_root: Node3D) -> void:
	for n in char_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() < 1:
			continue
		var m0 := mi.get_active_material(0)
		if m0 != null and ("Body" in m0.resource_name):
			var smat := ShaderMaterial.new()
			smat.shader = ROBE_SHADER
			smat.set_shader_parameter("is_demon", 1.0 if _is_demon else 0.0)
			mi.set_surface_override_material(0, smat)
			robe_mat = smat
			break

var _r_hand_att: BoneAttachment3D = null

func _attach_hand_spirit_sword() -> void:
	if skeleton == null or skeleton.find_bone("RightHand") < 0:
		return
	_r_hand_att = BoneAttachment3D.new()
	_r_hand_att.name = "RightHandSpiritSword"
	_r_hand_att.bone_name = &"RightHand"
	skeleton.add_child(_r_hand_att)
	_swap_hand_sculpted_weapon(&"sword_thanh_lien")

func _swap_hand_sculpted_weapon(slot: StringName) -> void:
	if _r_hand_att == null:
		return
	if hand_sword != null and is_instance_valid(hand_sword):
		hand_sword.queue_free()
		hand_sword = null
	hand_sword = preload("res://vfx/relic_aura.gd").sword(slot)
	hand_sword.position = Vector3(0.0, -0.02, 0.04)
	hand_sword.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	hand_sword.scale = Vector3.ONE * 0.72
	if not _rest_axes.is_empty():
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("RightHand"))
		hand_sword.transform = Transform3D(rest.basis.inverse(), Vector3.ZERO) * hand_sword.transform
	_r_hand_att.add_child(hand_sword)

func _setup_foot_ik(char_root: Node3D) -> void:
	if skeleton == null:
		return
	var targets_root := Node3D.new()
	targets_root.name = "IKTargets"
	char_root.add_child(targets_root)
	var target_paths: Array[NodePath] = []
	var poles: Array[Node3D] = []
	var targets: Array[Node3D] = []

	for i in range(2):
		var side := "Left" if i == 0 else "Right"
		var sx := 0.10 if i == 0 else -0.10
		var tgt := Node3D.new()
		tgt.name = side + "FootTarget"
		tgt.position = Vector3(sx, ANKLE_H, 0.0)
		targets_root.add_child(tgt)
		targets.append(tgt)
		target_paths.append(skeleton.get_path_to(tgt))

		var pole := Node3D.new()
		pole.name = side + "KneePole"
		pole.position = Vector3(sx, 0.46, 0.60)
		targets_root.add_child(pole)
		poles.append(pole)

	foot_placer = FootPlacer.new()
	foot_placer.targets = target_paths
	foot_placer.ankle_height = ANKLE_H
	skeleton.add_child(foot_placer)

	two_bone_ik = ClassDB.instantiate("TwoBoneIK3D") as SkeletonModifier3D
	skeleton.add_child(two_bone_ik)
	two_bone_ik.setting_count = 2
	for i in range(2):
		var side := "Left" if i == 0 else "Right"
		two_bone_ik.set_root_bone_name(i, side + "UpperLeg")
		two_bone_ik.set_middle_bone_name(i, side + "LowerLeg")
		two_bone_ik.set_end_bone_name(i, side + "Foot")
		two_bone_ik.set_target_node(i, two_bone_ik.get_path_to(targets[i]))
		two_bone_ik.set_pole_node(i, two_bone_ik.get_path_to(poles[i]))
		two_bone_ik.set_pole_direction(i, ClassDB.class_get_integer_constant("SkeletonModifier3D", "SECONDARY_DIRECTION_PLUS_Z"))

static func _solve_leg(dz: float, dy: float) -> Vector3:
	var d := clampf(sqrt(dz * dz + dy * dy), 0.12, THIGH_LEN + SHIN_LEN - 0.002)
	var phi := atan2(-dz, -dy)
	var alpha := acos(clampf((THIGH_LEN * THIGH_LEN + d * d - SHIN_LEN * SHIN_LEN) / (2.0 * THIGH_LEN * d), -1.0, 1.0))
	var beta := acos(clampf((THIGH_LEN * THIGH_LEN + SHIN_LEN * SHIN_LEN - d * d) / (2.0 * THIGH_LEN * SHIN_LEN), -1.0, 1.0))
	var thigh := phi - alpha
	var knee := PI - beta
	return Vector3(thigh, knee, -(thigh + knee))

func _pose_legs(out: Dictionary, hips_y: float, lz: float, ly: float, rz: float, ry: float) -> void:
	for side: String in ["Left", "Right"]:
		var fz := lz if side == "Left" else rz
		var fy := ly if side == "Left" else ry
		var leg := _solve_leg(fz, fy - (hips_y - HIP_LEG_DY))
		out[side + "UpperLeg"] = Quaternion(Vector3.RIGHT, leg.x)
		out[side + "LowerLeg"] = Quaternion(Vector3.RIGHT, leg.y)
		out[side + "Foot"] = Quaternion(Vector3.RIGHT, leg.z)
		out[side + "Toes"] = Quaternion.IDENTITY

func _pose_arms(out: Dictionary, swing_l: float, swing_r: float, elb_l: float, elb_r: float, out_deg: float = 5.0) -> void:
	out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, -swing_l) * Quaternion(Vector3.BACK, deg_to_rad(out_deg))
	out["RightUpperArm"] = Quaternion(Vector3.RIGHT, -swing_r) * Quaternion(Vector3.BACK, deg_to_rad(-out_deg))
	out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, -deg_to_rad(elb_l))
	out["RightLowerArm"] = Quaternion(Vector3.RIGHT, -deg_to_rad(elb_r))

func _pose_hands_behind_back(out: Dictionary, sway: float) -> void:
	out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(28.0 + sway)) * Quaternion(Vector3.BACK, deg_to_rad(10.0)) * Quaternion(Vector3.UP, deg_to_rad(-24.0))
	out["RightUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(28.0 - sway)) * Quaternion(Vector3.BACK, deg_to_rad(-10.0)) * Quaternion(Vector3.UP, deg_to_rad(24.0))
	out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-42.0)) * Quaternion(Vector3.UP, deg_to_rad(-48.0))
	out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-42.0)) * Quaternion(Vector3.UP, deg_to_rad(48.0))

func _pose_spine(out: Dictionary, lean_deg: float, twist_deg: float, breath_deg: float = 0.0) -> void:
	out["Spine"] = Quaternion(Vector3.RIGHT, deg_to_rad(lean_deg))
	out["Chest"] = Quaternion(Vector3.UP, deg_to_rad(twist_deg)) * Quaternion(Vector3.RIGHT, deg_to_rad(breath_deg))
	out["Head"] = Quaternion(Vector3.RIGHT, deg_to_rad(-lean_deg * 0.55))

func _sample_pose(clip_name: String, t: float) -> Dictionary:
	var out := {}
	for b: String in ALL_BONES:
		if b != "Root":
			out[b] = Quaternion.IDENTITY
	out["Hips_pos"] = Vector3(0.0, HIPS_REST_Y, 0.0)

	match clip_name:
		"idle":
			var ph := TAU * t / 2.2
			var hy := HIPS_REST_Y - 0.015 + 0.008 * sin(ph)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			_pose_legs(out, hy, 0.04, ANKLE_H, -0.03, ANKLE_H)
			_pose_arms(out, 0.06 * sin(ph), 0.14 - 0.04 * sin(ph), 14.0, 22.0, 5.0)
			_pose_spine(out, 1.5, 0.0, 1.8 * sin(ph))
		"walk", "run":
			var is_run := (clip_name == "run")
			var T := 0.58 if is_run else 0.92
			var s_frac := 0.36 if is_run else 0.56
			var stride := 0.92 if is_run else 0.58
			var lift := 0.21 if is_run else 0.10
			var drop := 0.075 if is_run else 0.035
			var p := fposmod(t / T, 1.0)
			var hy := HIPS_REST_Y - drop - (0.022 if is_run else 0.012) * cos(2.0 * TAU * p)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			out["Hips"] = Quaternion(Vector3.UP, deg_to_rad((6.0 if is_run else 3.5) * sin(TAU * p)))
			var fpos: Array[Vector2] = []
			for i in range(2):
				var ph := p if i == 0 else fposmod(p + 0.5, 1.0)
				var fz: float; var fy: float
				if ph < s_frac:
					fz = stride * 0.5 - stride * (ph / s_frac); fy = ANKLE_H
				else:
					var q := (ph - s_frac) / (1.0 - s_frac)
					fz = -stride * 0.5 + stride * (q * q * (3.0 - 2.0 * q))
					fy = ANKLE_H + lift * sin(PI * q)
				fpos.append(Vector2(fz, fy))
			_pose_legs(out, hy, fpos[0].x, fpos[0].y, fpos[1].x, fpos[1].y)
			var arm_amp := deg_to_rad(42.0 if is_run else 22.0)
			_pose_arms(out, -arm_amp * cos(TAU * p), arm_amp * cos(TAU * p), 60.0 if is_run else 22.0, 60.0 if is_run else 22.0, 6.0)
			_pose_spine(out, 10.0 if is_run else 3.0, (7.0 if is_run else 4.0) * cos(TAU * p))
		"fly_sword_surf":
			var ph := TAU * t / 1.4
			var hy := HIPS_REST_Y - 0.11 + 0.015 * sin(ph)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			out["Hips"] = Quaternion(Vector3.UP, deg_to_rad(-28.0))
			_pose_legs(out, hy, 0.20, ANKLE_H + 0.04, -0.22, ANKLE_H + 0.04)
			out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-72.0)) * Quaternion(Vector3.BACK, deg_to_rad(14.0))
			out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-22.0))
			out["RightUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(30.0)) * Quaternion(Vector3.BACK, deg_to_rad(-18.0))
			out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-38.0))
			_pose_spine(out, 14.0, 22.0, 2.0 * sin(ph))
		"air_stride_idle":
			var ph := TAU * t / 2.6
			var hy := HIPS_REST_Y + 0.02 * sin(ph)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			_pose_legs(out, hy, 0.05, ANKLE_H + 0.04, -0.08, ANKLE_H + 0.10)
			_pose_hands_behind_back(out, 1.5 * sin(ph))
			_pose_spine(out, -2.0, 0.0, 1.5 * sin(ph))
		"air_stride_walk":
			var p := fposmod(t / 1.10, 1.0)
			var hy := HIPS_REST_Y - 0.02 + 0.018 * sin(2.0 * TAU * p)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			out["Hips"] = Quaternion(Vector3.UP, deg_to_rad(3.0 * sin(TAU * p)))
			var fpos: Array[Vector2] = []
			for i in range(2):
				var ph := p if i == 0 else fposmod(p + 0.5, 1.0)
				var fz: float; var fy: float
				if ph < 0.52:
					fz = 0.28 - 0.56 * (ph / 0.52); fy = ANKLE_H
				else:
					var q := (ph - 0.52) / 0.48
					fz = -0.28 + 0.56 * (q * q * (3.0 - 2.0 * q))
					fy = ANKLE_H + 0.16 * sin(PI * q)
				fpos.append(Vector2(fz, fy))
			_pose_legs(out, hy, fpos[0].x, fpos[0].y, fpos[1].x, fpos[1].y)
			_pose_hands_behind_back(out, 2.5 * sin(TAU * p))
			_pose_spine(out, 2.5, 2.5 * cos(TAU * p))
		"attack_swing":
			var k := clampf(t / 0.38, 0.0, 1.0)
			var swing_r := lerpf(0.2, 2.25, smoothstep(0.0, 0.35, k)) if k < 0.35 else (lerpf(2.25, 0.25, smoothstep(0.35, 0.68, k)) if k < 0.68 else lerpf(0.25, 0.1, smoothstep(0.68, 1.0, k)))
			var twist := lerpf(0.0, -28.0, smoothstep(0.0, 0.35, k)) if k < 0.35 else (lerpf(-28.0, 32.0, smoothstep(0.35, 0.68, k)) if k < 0.68 else lerpf(32.0, 0.0, smoothstep(0.68, 1.0, k)))
			_pose_legs(out, HIPS_REST_Y - 0.04, 0.12, ANKLE_H, -0.10, ANKLE_H)
			_pose_spine(out, 11.0 * sin(PI * k), twist)
			out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, -0.35 * sin(PI * k)) * Quaternion(Vector3.BACK, deg_to_rad(14.0))
			out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-28.0))
			out["RightUpperArm"] = Quaternion(Vector3.RIGHT, -swing_r) * Quaternion(Vector3.BACK, deg_to_rad(-14.0))
			out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-36.0))
		"palm_double_thrust":
			# Phiên Thiên Kim Chưởng: draw both palms back to waist -> explosive double-palm forward push!
			var k := clampf(t / 0.50, 0.0, 1.0)
			var hy := HIPS_REST_Y - 0.16 * sin(PI * k)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			_pose_legs(out, hy, 0.24, ANKLE_H, -0.22, ANKLE_H)
			if k < 0.36:
				var w := smoothstep(0.0, 0.36, k)
				_pose_arms(out, lerpf(0.0, -0.55, w), lerpf(0.0, -0.55, w), lerpf(20.0, 105.0, w), lerpf(20.0, 105.0, w), 16.0)
				_pose_spine(out, lerpf(0.0, -10.0, w), 0.0)
			else:
				var thrust := smoothstep(0.36, 0.62, k) * (1.0 - smoothstep(0.82, 1.0, k) * 0.45)
				_pose_arms(out, lerpf(-0.55, 1.55, thrust), lerpf(-0.55, 1.55, thrust), lerpf(105.0, 12.0, thrust), lerpf(105.0, 12.0, thrust), 10.0)
				_pose_spine(out, lerpf(-10.0, 18.0, thrust), 0.0)
		"palm_taiji_sweep":
			# Thái Cực Lưỡng Nghi Chưởng: circular Yin-Yang sweeping arms -> dual palm release!
			var k := clampf(t / 0.58, 0.0, 1.0)
			var ang := k * TAU
			var hy := HIPS_REST_Y - 0.12
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			_pose_legs(out, hy, 0.18, ANKLE_H, -0.18, ANKLE_H)
			out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, -deg_to_rad(65.0 + 35.0 * sin(ang))) * Quaternion(Vector3.BACK, deg_to_rad(25.0 + 20.0 * cos(ang)))
			out["RightUpperArm"] = Quaternion(Vector3.RIGHT, -deg_to_rad(65.0 - 35.0 * sin(ang))) * Quaternion(Vector3.BACK, deg_to_rad(-25.0 - 20.0 * cos(ang)))
			out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-42.0))
			out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-42.0))
			_pose_spine(out, 8.0, 32.0 * sin(ang))
		"sword_seal_cast":
			# Kết Ấn Triệu Pháp: right hand raises sword seal to brow then sweeps forward!
			var k := clampf(t / 0.46, 0.0, 1.0)
			var hy := HIPS_REST_Y - 0.04
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			_pose_legs(out, hy, 0.12, ANKLE_H, -0.12, ANKLE_H)
			var cast_p := smoothstep(0.0, 0.45, k)
			out["RightUpperArm"] = Quaternion(Vector3.RIGHT, -deg_to_rad(lerpf(20.0, 115.0, cast_p))) * Quaternion(Vector3.BACK, deg_to_rad(-18.0))
			out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(-30.0, -75.0, cast_p)))
			out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(25.0)) * Quaternion(Vector3.BACK, deg_to_rad(14.0))
			_pose_spine(out, -4.0, 16.0 * sin(PI * k))
		"meditate_lotus":
			# Đả Tọa Tu Luyện: levitating cross-legged lotus meditation hovering gracefully!
			var ph := TAU * t / 2.8
			# Fitted tunics are continuous across the knees. Limit the hip spread
			# and keep the folded legs just above the ground.
			var hy := HIPS_REST_Y + (0.02 if _preserve_outfit else 0.35) + 0.06 * sin(ph)
			out["Hips_pos"] = Vector3(0.0, hy, 0.0)
			for side in ["Left", "Right"]:
				var sign_x := 1.0 if side == "Left" else -1.0
				if _preserve_outfit:
					# Turn the knees out first. Fold each shin across the lap at
					# a slightly different height so the boots don't coincide.
					out[side + "UpperLeg"] = Quaternion(Vector3.UP, deg_to_rad(33.0 * sign_x)) * Quaternion(Vector3.RIGHT, deg_to_rad(-85.0 + 5.0 * sign_x)) * Quaternion(Vector3.UP, deg_to_rad(55.0 * sign_x))
					out[side + "LowerLeg"] = Quaternion(Vector3.RIGHT, deg_to_rad(136.0))
				else:
					out[side + "UpperLeg"] = Quaternion(Vector3.RIGHT, deg_to_rad(-78.0)) * Quaternion(Vector3.UP, deg_to_rad(42.0 * sign_x)) * Quaternion(Vector3.BACK, deg_to_rad(32.0 * sign_x))
					out[side + "LowerLeg"] = Quaternion(Vector3.RIGHT, deg_to_rad(118.0))
			out["LeftUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-28.0)) * Quaternion(Vector3.BACK, deg_to_rad(18.0))
			out["RightUpperArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-28.0)) * Quaternion(Vector3.BACK, deg_to_rad(-18.0))
			out["LeftLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-52.0)) * Quaternion(Vector3.UP, deg_to_rad(35.0))
			out["RightLowerArm"] = Quaternion(Vector3.RIGHT, deg_to_rad(-52.0)) * Quaternion(Vector3.UP, deg_to_rad(-35.0))
			_pose_spine(out, 0.0, 0.0, 2.2 * sin(ph))
	return out

# The waist follows the hips. Each hem lags the upper panel, independent
# of the knee and ankle twists which used to collapse the centre fold.
const PANELS: Array[String] = ["FrontL", "FrontR", "BackL", "BackR"]

func _drape(pose: Dictionary, clip: String, phase: float) -> void:
	var running := clip == "run"
	var airborne := clip.begins_with("air_stride") or clip == "fly_sword_surf"
	var seated := clip == "meditate_lotus"
	for panel in PANELS:
		var front := panel.begins_with("Front")
		var side := 1.0 if panel.ends_with("L") else -1.0
		var leg: Quaternion = pose["LeftUpperLeg" if side > 0.0 else "RightUpperLeg"]
		var angle := leg.get_euler().x
		var swing := minf(angle, 0.0) if front else maxf(angle, 0.0)
		var wind := 0.21 if airborne else (0.13 if running else 0.018)
		var wave := phase + side * 0.7 + (0.0 if front else 1.3)
		var tilt := swing * 0.52 + wind * (0.62 + 0.25 * sin(wave))
		var bend := wind * (0.8 + 0.38 * sin(wave - 0.9))
		var spread := 0.026 + wind * 0.22
		if seated:
			tilt = -1.18 if front else -0.51
			bend = 0.84 if front else 0.38
			spread = 0.26
		pose["Drape"+panel] = Quaternion(Vector3.RIGHT, tilt) * Quaternion(Vector3.BACK, side * spread)
		pose["Hem"+panel] = Quaternion(Vector3.RIGHT, bend)

func _bake_clip(clip_name: String, skel_rel: String) -> Animation:
	var durations := {
		"idle": 2.2, "walk": 0.92, "run": 0.58,
		"attack_swing": 0.38, "palm_double_thrust": 0.50, "palm_taiji_sweep": 0.58,
		"sword_seal_cast": 0.46, "meditate_lotus": 2.8,
		"fly_sword_surf": 1.4, "air_stride_idle": 2.6, "air_stride_walk": 1.10,
	}
	var loops := {"idle": true, "walk": true, "run": true, "meditate_lotus": true, "fly_sword_surf": true, "air_stride_idle": true, "air_stride_walk": true}
	var length: float = float(durations[clip_name])
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loops.get(clip_name, false) else Animation.LOOP_NONE

	var tracks := {}
	tracks["Hips_pos"] = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tracks["Hips_pos"], NodePath(skel_rel + ":Hips"))
	anim.track_set_interpolation_type(tracks["Hips_pos"], Animation.INTERPOLATION_LINEAR)

	var bones := ALL_BONES.duplicate()
	var draped := _preserve_outfit and skeleton.find_bone("DrapeFrontL") >= 0
	if draped:
		for panel in PANELS:
			bones.append("Drape"+panel)
			bones.append("Hem"+panel)
	for b: String in bones:
		if b != "Root":
			tracks[b] = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tracks[b], NodePath(skel_rel + ":" + b))
			anim.track_set_interpolation_type(tracks[b], Animation.INTERPOLATION_LINEAR)

	var steps := maxi(1, int(round(length * FPS)))
	for i in range(steps + 1):
		var t := length * float(i) / float(steps)
		var pose := _sample_pose(clip_name, t)
		if not _rest_axes.is_empty():
			_retarget(pose, clip_name)
		if draped:
			_drape(pose, clip_name, TAU*t/length)
		anim.position_track_insert_key(tracks["Hips_pos"], t, pose["Hips_pos"])
		for b: String in bones:
			if b != "Root":
				anim.rotation_track_insert_key(tracks[b], t, pose[b])
	return anim
