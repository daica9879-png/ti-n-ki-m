class_name Char25DPuppet
extends Node3D
## 2.5D Ultra Skeletal Puppet Engine (Live2D / Spine / Octopath HD-2D style)
## Real 10-bone Skeleton3D + 14x22 sculpted 2.5D relief ArrayMesh with smooth LBS skinning + 9 expressive animations + WeaponTip 3D trail!

const LOOPING_ANIMS := ["Idle", "Walk", "Meditate", "Ride"]

# 10-Bone 2.5D Anatomical Rig (origin Y=0 at feet, top Y=2.45 at crown/halo)
const BONE_DEFS := [
	{"name": "Root",      "parent": -1, "pos": Vector3(0.0,  0.00, 0.0)},  # 0
	{"name": "Pelvis",    "parent":  0, "pos": Vector3(0.0,  1.05, 0.0)},  # 1
	{"name": "Torso",     "parent":  1, "pos": Vector3(0.0,  0.38, 0.0)},  # 2
	{"name": "Head",      "parent":  2, "pos": Vector3(0.0,  0.48, 0.0)},  # 3
	{"name": "HairTop",   "parent":  3, "pos": Vector3(0.0,  0.22, -0.02)},# 4
	{"name": "Arm_L",     "parent":  2, "pos": Vector3(-0.36, 0.24, 0.02)},# 5
	{"name": "Arm_R",     "parent":  2, "pos": Vector3(0.36,  0.24, 0.02)},# 6
	{"name": "WeaponTip", "parent":  6, "pos": Vector3(0.42, -0.18, 0.08)},# 7
	{"name": "Leg_L",     "parent":  1, "pos": Vector3(-0.22, -0.18, 0.0)},# 8
	{"name": "Leg_R",     "parent":  1, "pos": Vector3(0.22,  -0.18, 0.0)},# 9
]

static var _shared_mesh: ArrayMesh = null
static var _shared_skin: Skin = null
static var _shared_shader: Shader = null
static var _shared_anim_lib: AnimationLibrary = null

var char_id: String = ""
var pivot: Node3D = null
var skeleton: Skeleton3D = null
var mesh_inst: MeshInstance3D = null
var anim_player: AnimationPlayer = null
var shader_mat: ShaderMaterial = null
var shadow_disc: MeshInstance3D = null
var weapon_bone_idx: int = 7

var current_anim: String = ""
var _one_shot_timer: float = 0.0
var _facing_sign: float = 1.0
var _target_facing: float = 1.0
var _hit_flash_val: float = 0.0
var _base_height: float = 2.45

# 3D Ribbon Weapon Trail attached to real Skeleton3D WeaponTip bone!
var _trail_mesh_inst: MeshInstance3D = null
var _trail_mesh: ImmediateMesh = null
var _trail_mat: StandardMaterial3D = null
var _trail_points: Array = []
var trail_color: Color = Color("#00d4ff")
var trail_active: bool = false

static func _ensure_shared_resources() -> void:
	if _shared_shader == null:
		_shared_shader = load("res://shaders/char_25d_ultra.gdshader")
	if _shared_mesh == null:
		_build_skinned_25d_mesh_and_skin()
	if _shared_anim_lib == null:
		_shared_anim_lib = _build_all_9_animations()

static func _compute_bone_world_positions() -> Array:
	var wp: Array = []
	for i in range(BONE_DEFS.size()):
		var b: Dictionary = BONE_DEFS[i]
		var par: int = int(b["parent"])
		var lp: Vector3 = b["pos"]
		if par < 0:
			wp.append(lp)
		else:
			wp.append((wp[par] as Vector3) + lp)
	return wp

static func _build_skinned_25d_mesh_and_skin() -> void:
	# 14x22 Subdivided 2.5D Sculpted Relief Mesh (616 tris!) with smooth anatomical bone weights
	var cols := 14
	var rows := 22
	var width := 2.35
	var height := 2.45
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()

	for r in range(rows + 1):
		var v := float(r) / float(rows) # 0 = top (head), 1 = bottom (feet)
		var y := (1.0 - v) * height
		for c in range(cols + 1):
			var u := float(c) / float(cols) # 0 = left, 1 = right
			var x := (u - 0.5) * width
			# Subtle 2.5D convex relief bulge in center (feels volumetric in 3D space, not flat paper!)
			var cx := cos((u - 0.5) * PI)
			var cy := sin(v * PI)
			var z := cx * cy * 0.14
			verts.append(Vector3(x, y, z))
			norms.append(Vector3((u - 0.5) * 0.45, 0.15, 1.0).normalized())
			uvs.append(Vector2(u, v))

			# Anatomical UV-to-Bone smooth LBS weighting (4 bones per vertex)
			var b0 := 1; var w0 := 0.0
			var b1 := 2; var w1 := 0.0
			var b2 := 0; var w2 := 0.0
			var b3 := 0; var w3 := 0.0

			if v < 0.14:
				# Crown / HairTop + Head
				b0 = 4; w0 = clampf((0.14 - v) / 0.14, 0.25, 0.85)
				b1 = 3; w1 = 1.0 - w0
			elif v < 0.28:
				# Head blending smoothly into Torso
				var t := (v - 0.14) / 0.14
				b0 = 3; w0 = 1.0 - t * 0.65
				b1 = 2; w1 = t * 0.65
			elif v < 0.58:
				# Upper Body: Torso core + Arm_L (left) + Arm_R/WeaponTip (right)
				var mid_v := (v - 0.28) / 0.30
				if u < 0.36:
					var arm_w := clampf((0.36 - u) / 0.24, 0.0, 0.88)
					b0 = 5; w0 = arm_w
					b1 = 2; w1 = (1.0 - arm_w) * (1.0 - mid_v * 0.35)
					b2 = 1; w2 = (1.0 - arm_w) * (mid_v * 0.35)
				elif u > 0.64:
					var arm_w := clampf((u - 0.64) / 0.24, 0.0, 0.9)
					var tip_w := clampf((u - 0.78) / 0.22, 0.0, 0.55)
					b0 = 6; w0 = arm_w * (1.0 - tip_w)
					b1 = 7; w1 = arm_w * tip_w
					b2 = 2; w2 = (1.0 - arm_w) * (1.0 - mid_v * 0.35)
					b3 = 1; w3 = (1.0 - arm_w) * (mid_v * 0.35)
				else:
					b0 = 2; w0 = 1.0 - mid_v * 0.55
					b1 = 1; w1 = mid_v * 0.55
			else:
				# Lower Body / Robes / Legs: Pelvis blending into Leg_L (left) & Leg_R (right)
				var leg_t := clampf((v - 0.58) / 0.32, 0.0, 1.0)
				if u < 0.5:
					var side_w := clampf((0.5 - u) / 0.22, 0.25, 1.0)
					b0 = 8; w0 = leg_t * side_w
					b1 = 1; w1 = 1.0 - w0
				else:
					var side_w := clampf((u - 0.5) / 0.22, 0.25, 1.0)
					b0 = 9; w0 = leg_t * side_w
					b1 = 1; w1 = 1.0 - w0

			var wsum := maxf(0.0001, w0 + w1 + w2 + w3)
			bones.append(b0); bones.append(b1); bones.append(b2); bones.append(b3)
			weights.append(w0 / wsum); weights.append(w1 / wsum); weights.append(w2 / wsum); weights.append(w3 / wsum)

	for r in range(rows):
		for c in range(cols):
			var i0 := r * (cols + 1) + c
			var i1 := i0 + 1
			var i2 := i0 + (cols + 1)
			var i3 := i2 + 1
			indices.append(i0); indices.append(i1); indices.append(i3)
			indices.append(i0); indices.append(i3); indices.append(i2)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices

	_shared_mesh = ArrayMesh.new()
	_shared_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var wp := _compute_bone_world_positions()
	_shared_skin = Skin.new()
	for i in range(BONE_DEFS.size()):
		var b: Dictionary = BONE_DEFS[i]
		_shared_skin.add_named_bind(str(b["name"]), Transform3D(Basis.IDENTITY, -(wp[i] as Vector3)))

static func _add_rot_track(anim: Animation, bone_name: String, keys: Array) -> void:
	var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(tr, NodePath("Skeleton3D:" + bone_name))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
	for k in keys:
		var t: float = float(k[0])
		var deg: Vector3 = k[1]
		var q := Quaternion.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))
		anim.rotation_track_insert_key(tr, t, q)

static func _add_pos_track(anim: Animation, bone_name: String, keys: Array) -> void:
	var tr := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tr, NodePath("Skeleton3D:" + bone_name))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
	var base_p := Vector3.ZERO
	for b in BONE_DEFS:
		if str(b["name"]) == bone_name:
			base_p = b["pos"]
			break
	for k in keys:
		anim.position_track_insert_key(tr, float(k[0]), base_p + (k[1] as Vector3))

static func _add_scale_track(anim: Animation, bone_name: String, keys: Array) -> void:
	var tr := anim.add_track(Animation.TYPE_SCALE_3D)
	anim.track_set_path(tr, NodePath("Skeleton3D:" + bone_name))
	for k in keys:
		anim.scale_track_insert_key(tr, float(k[0]), k[1] as Vector3)

static func _build_all_9_animations() -> AnimationLibrary:
	var lib := AnimationLibrary.new()

	# 1. Idle (Living breathing immortal hover & robe sway)
	var a_idle := Animation.new(); a_idle.length = 1.8; a_idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_idle, "Pelvis", [[0.0, Vector3.ZERO], [0.9, Vector3(0, 0.055, 0)], [1.8, Vector3.ZERO]])
	_add_scale_track(a_idle, "Torso", [[0.0, Vector3.ONE], [0.9, Vector3(1.025, 1.03, 1.0)], [1.8, Vector3.ONE]])
	_add_rot_track(a_idle, "Torso", [[0.0, Vector3(0, 0, -1.5)], [0.9, Vector3(0, 0, 1.8)], [1.8, Vector3(0, 0, -1.5)]])
	_add_rot_track(a_idle, "Head", [[0.0, Vector3(0, 0, 2.0)], [0.9, Vector3(0, 0, -2.5)], [1.8, Vector3(0, 0, 2.0)]])
	_add_rot_track(a_idle, "HairTop", [[0.0, Vector3(0, 0, -5.0)], [0.9, Vector3(0, 0, 6.0)], [1.8, Vector3(0, 0, -5.0)]])
	_add_rot_track(a_idle, "Arm_L", [[0.0, Vector3(0, 0, -4.0)], [0.9, Vector3(0, 0, 4.5)], [1.8, Vector3(0, 0, -4.0)]])
	_add_rot_track(a_idle, "Arm_R", [[0.0, Vector3(0, 0, 3.5)], [0.9, Vector3(0, 0, -5.0)], [1.8, Vector3(0, 0, 3.5)]])
	lib.add_animation("Idle", a_idle)

	# 2. Walk (Dynamic anime stride + forward lean + arm swing!)
	var a_walk := Animation.new(); a_walk.length = 0.56; a_walk.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_walk, "Pelvis", [[0.0, Vector3(0, 0.0, 0)], [0.14, Vector3(0, 0.11, 0)], [0.28, Vector3(0, -0.02, 0)], [0.42, Vector3(0, 0.11, 0)], [0.56, Vector3(0, 0.0, 0)]])
	_add_rot_track(a_walk, "Torso", [[0.0, Vector3(0, 0, -8.0)], [0.28, Vector3(0, 0, -12.0)], [0.56, Vector3(0, 0, -8.0)]])
	_add_rot_track(a_walk, "Head", [[0.0, Vector3(0, 0, 6.0)], [0.28, Vector3(0, 0, 9.0)], [0.56, Vector3(0, 0, 6.0)]])
	_add_rot_track(a_walk, "HairTop", [[0.0, Vector3(0, 0, 12.0)], [0.28, Vector3(0, 0, 20.0)], [0.56, Vector3(0, 0, 12.0)]])
	_add_rot_track(a_walk, "Leg_L", [[0.0, Vector3(0, 0, 22.0)], [0.28, Vector3(0, 0, -22.0)], [0.56, Vector3(0, 0, 22.0)]])
	_add_rot_track(a_walk, "Leg_R", [[0.0, Vector3(0, 0, -22.0)], [0.28, Vector3(0, 0, 22.0)], [0.56, Vector3(0, 0, -22.0)]])
	_add_rot_track(a_walk, "Arm_L", [[0.0, Vector3(0, 0, -18.0)], [0.28, Vector3(0, 0, 18.0)], [0.56, Vector3(0, 0, -18.0)]])
	_add_rot_track(a_walk, "Arm_R", [[0.0, Vector3(0, 0, 18.0)], [0.28, Vector3(0, 0, -16.0)], [0.56, Vector3(0, 0, 18.0)]])
	lib.add_animation("Walk", a_walk)

	# 3. Attack1 (Snappy horizontal diagonal cleave!)
	var a_atk1 := Animation.new(); a_atk1.length = 0.34
	_add_pos_track(a_atk1, "Pelvis", [[0.0, Vector3(-0.14, 0.0, 0)], [0.11, Vector3(0.28, 0.08, 0.12)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk1, "Torso", [[0.0, Vector3(0, -18.0, 16.0)], [0.12, Vector3(0, 24.0, -22.0)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk1, "Arm_R", [[0.0, Vector3(0, 0, 48.0)], [0.12, Vector3(0, 0, -58.0)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk1, "WeaponTip", [[0.0, Vector3(0, 0, 35.0)], [0.12, Vector3(0, 0, -50.0)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk1, "Arm_L", [[0.0, Vector3(0, 0, 15.0)], [0.12, Vector3(0, 0, -25.0)], [0.34, Vector3.ZERO]])
	_add_scale_track(a_atk1, "Torso", [[0.0, Vector3(0.95, 1.04, 1.0)], [0.12, Vector3(1.12, 0.94, 1.0)], [0.34, Vector3.ONE]])
	lib.add_animation("Attack1", a_atk1)

	# 4. Attack2 (Reverse rising uppercut slash!)
	var a_atk2 := Animation.new(); a_atk2.length = 0.34
	_add_pos_track(a_atk2, "Pelvis", [[0.0, Vector3(0.18, -0.06, 0)], [0.13, Vector3(0.32, 0.18, 0.14)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk2, "Torso", [[0.0, Vector3(0, 20.0, -20.0)], [0.13, Vector3(0, -22.0, 20.0)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk2, "Arm_R", [[0.0, Vector3(0, 0, -55.0)], [0.13, Vector3(0, 0, 62.0)], [0.34, Vector3.ZERO]])
	_add_rot_track(a_atk2, "Arm_L", [[0.0, Vector3(0, 0, -28.0)], [0.13, Vector3(0, 0, 32.0)], [0.34, Vector3.ZERO]])
	lib.add_animation("Attack2", a_atk2)

	# 5. Attack3 (Explosive leaping X-Cross Finisher slam!)
	var a_atk3 := Animation.new(); a_atk3.length = 0.44
	_add_pos_track(a_atk3, "Pelvis", [[0.0, Vector3(-0.18, 0.32, 0)], [0.18, Vector3(0.38, -0.08, 0.18)], [0.44, Vector3.ZERO]])
	_add_rot_track(a_atk3, "Torso", [[0.0, Vector3(0, 0, 26.0)], [0.18, Vector3(0, 28.0, -32.0)], [0.44, Vector3.ZERO]])
	_add_rot_track(a_atk3, "Arm_R", [[0.0, Vector3(0, 0, 72.0)], [0.18, Vector3(0, 0, -76.0)], [0.44, Vector3.ZERO]])
	_add_rot_track(a_atk3, "Arm_L", [[0.0, Vector3(0, 0, 40.0)], [0.18, Vector3(0, 0, -42.0)], [0.44, Vector3.ZERO]])
	_add_scale_track(a_atk3, "Pelvis", [[0.0, Vector3(0.92, 1.12, 1.0)], [0.18, Vector3(1.16, 0.88, 1.0)], [0.44, Vector3.ONE]])
	lib.add_animation("Attack3", a_atk3)

	# 6. CastSkill (Heroic Xianxia ascension + arms flung wide + spirit surge!)
	var a_cast := Animation.new(); a_cast.length = 0.52
	_add_pos_track(a_cast, "Pelvis", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0.36, 0)], [0.52, Vector3.ZERO]])
	_add_rot_track(a_cast, "Torso", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 14.0)], [0.52, Vector3.ZERO]])
	_add_rot_track(a_cast, "Head", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 16.0)], [0.52, Vector3.ZERO]])
	_add_rot_track(a_cast, "Arm_L", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, -58.0)], [0.52, Vector3.ZERO]])
	_add_rot_track(a_cast, "Arm_R", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 62.0)], [0.52, Vector3.ZERO]])
	_add_scale_track(a_cast, "Torso", [[0.0, Vector3.ONE], [0.2, Vector3(1.12, 1.08, 1.0)], [0.52, Vector3.ONE]])
	lib.add_animation("CastSkill", a_cast)

	# 7. Dash (High-speed anime forward stretch!)
	var a_dash := Animation.new(); a_dash.length = 0.28
	_add_pos_track(a_dash, "Pelvis", [[0.0, Vector3(0.24, 0.14, 0)], [0.28, Vector3.ZERO]])
	_add_rot_track(a_dash, "Torso", [[0.0, Vector3(0, 0, -32.0)], [0.28, Vector3.ZERO]])
	_add_rot_track(a_dash, "HairTop", [[0.0, Vector3(0, 0, 35.0)], [0.28, Vector3.ZERO]])
	_add_rot_track(a_dash, "Leg_L", [[0.0, Vector3(0, 0, 32.0)], [0.28, Vector3.ZERO]])
	_add_rot_track(a_dash, "Leg_R", [[0.0, Vector3(0, 0, 24.0)], [0.28, Vector3.ZERO]])
	_add_scale_track(a_dash, "Pelvis", [[0.0, Vector3(1.18, 0.88, 1.0)], [0.28, Vector3.ONE]])
	lib.add_animation("Dash", a_dash)

	# 8. Meditate (Serene Xianxia lotus levitation hover!)
	var a_med := Animation.new(); a_med.length = 2.2; a_med.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_med, "Pelvis", [[0.0, Vector3(0, 0.32, 0)], [1.1, Vector3(0, 0.56, 0)], [2.2, Vector3(0, 0.32, 0)]])
	_add_rot_track(a_med, "Leg_L", [[0.0, Vector3(0, 0, -24.0)], [2.2, Vector3(0, 0, -24.0)]])
	_add_rot_track(a_med, "Leg_R", [[0.0, Vector3(0, 0, 24.0)], [2.2, Vector3(0, 0, 24.0)]])
	_add_rot_track(a_med, "Arm_L", [[0.0, Vector3(0, 0, 14.0)], [1.1, Vector3(0, 0, 18.0)], [2.2, Vector3(0, 0, 14.0)]])
	_add_rot_track(a_med, "Arm_R", [[0.0, Vector3(0, 0, -14.0)], [1.1, Vector3(0, 0, -18.0)], [2.2, Vector3(0, 0, -14.0)]])
	lib.add_animation("Meditate", a_med)

	# 9. Ride (Mounted hero posture bobbing with mount!)
	var a_ride := Animation.new(); a_ride.length = 0.6; a_ride.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_ride, "Pelvis", [[0.0, Vector3(0, 0.04, 0)], [0.3, Vector3(0, 0.14, 0)], [0.6, Vector3(0, 0.04, 0)]])
	_add_rot_track(a_ride, "Torso", [[0.0, Vector3(0, 0, -6.0)], [0.3, Vector3(0, 0, -10.0)], [0.6, Vector3(0, 0, -6.0)]])
	_add_rot_track(a_ride, "HairTop", [[0.0, Vector3(0, 0, 18.0)], [0.3, Vector3(0, 0, 28.0)], [0.6, Vector3(0, 0, 18.0)]])
	lib.add_animation("Ride", a_ride)

	return lib

func setup_25d(tex: Texture2D, p_char_id: String, rim_col: Color, target_height: float = 2.45, enable_trail: bool = true) -> void:
	_ensure_shared_resources()
	char_id = p_char_id
	_base_height = target_height
	for ch in get_children():
		ch.queue_free()

	pivot = Node3D.new()
	var sc := target_height / 2.45
	pivot.scale = Vector3.ONE * sc
	add_child(pivot)

	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	for i in range(BONE_DEFS.size()):
		var b: Dictionary = BONE_DEFS[i]
		skeleton.add_bone(str(b["name"]))
		var par: int = int(b["parent"])
		if par >= 0:
			skeleton.set_bone_parent(i, par)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, b["pos"] as Vector3))
		skeleton.set_bone_pose_position(i, b["pos"] as Vector3)
	pivot.add_child(skeleton)

	mesh_inst = MeshInstance3D.new()
	mesh_inst.mesh = _shared_mesh
	mesh_inst.skin = _shared_skin
	mesh_inst.skeleton = NodePath("..")
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	shader_mat = ShaderMaterial.new()
	shader_mat.shader = _shared_shader
	if tex != null:
		shader_mat.set_shader_parameter("u_tex", tex)
	shader_mat.set_shader_parameter("u_rim_color", rim_col)
	shader_mat.set_shader_parameter("u_rim_strength", 0.58)
	shader_mat.set_shader_parameter("u_tint_mix", 0.0)
	shader_mat.set_shader_parameter("u_hit_flash", 0.0)
	shader_mat.set_shader_parameter("u_wind_amp", 0.022)
	mesh_inst.material_override = shader_mat
	skeleton.add_child(mesh_inst)

	anim_player = AnimationPlayer.new()
	anim_player.add_animation_library("", _shared_anim_lib)
	pivot.add_child(anim_player)

	# Grounded soft dark contact shadow disc beneath feet (gives authentic 2.5D depth!)
	shadow_disc = MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.72; cm.bottom_radius = 0.72; cm.height = 0.02; cm.radial_segments = 16
	shadow_disc.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.02, 0.02, 0.06, 0.55)
	shadow_disc.material_override = smat
	shadow_disc.position = Vector3(0.0, 0.02, 0.0)
	shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_disc)

	trail_color = rim_col
	if enable_trail:
		_trail_mesh = ImmediateMesh.new()
		_trail_mat = StandardMaterial3D.new()
		_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_trail_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_trail_mat.vertex_color_use_as_albedo = true
		_trail_mesh_inst = MeshInstance3D.new()
		_trail_mesh_inst.mesh = _trail_mesh
		_trail_mesh_inst.material_override = _trail_mat
		_trail_mesh_inst.top_level = true
		_trail_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_trail_mesh_inst)

	play_anim("Idle", true)

func apply_appearance(app: Dictionary) -> void:
	if shader_mat == null or app.is_empty():
		return
	var robe := Color(str(app.get("robe_color", "#ffffff")))
	var scarf := Color(str(app.get("scarf_color", "#00d4ff")))
	shader_mat.set_shader_parameter("u_rim_color", scarf)
	# Subtle robe tint so user appearance swatches visibly customize the 2.5D character without ruining Nano Banana shading!
	shader_mat.set_shader_parameter("u_tint_color", robe)
	shader_mat.set_shader_parameter("u_tint_mix", 0.16)

func is_one_shot_playing() -> bool:
	return _one_shot_timer > 0.0

func set_facing_left(face_left: bool) -> void:
	_target_facing = -1.0 if face_left else 1.0

func play_anim(clip_name: String, force: bool = false) -> void:
	if anim_player == null or not anim_player.has_animation(clip_name):
		return
	if not force and current_anim == clip_name:
		return
	if not force and _one_shot_timer > 0.0 and clip_name in ["Idle", "Walk"]:
		return
	current_anim = clip_name
	if force and anim_player.current_animation == clip_name:
		anim_player.stop()
	anim_player.play(clip_name, 0.07 if force else 0.1)
	if not (clip_name in LOOPING_ANIMS):
		var ares := anim_player.get_animation(clip_name)
		_one_shot_timer = ares.length * 0.88 if ares != null else 0.36
	else:
		_one_shot_timer = 0.0

func face_camera_y(cam: Camera3D, aim_dir_xz: Vector2 = Vector2.ZERO) -> void:
	if cam == null or not is_inside_tree():
		return
	var to_cam := cam.global_position - global_position
	to_cam.y = 0.0
	if to_cam.length_squared() > 0.001:
		rotation.y = atan2(to_cam.x, to_cam.z)
	if aim_dir_xz.length_squared() > 0.01:
		var cam_right := cam.global_transform.basis.x
		var dot_r := aim_dir_xz.x * cam_right.x + aim_dir_xz.y * cam_right.z
		if absf(dot_r) > 0.08:
			_target_facing = -1.0 if dot_r < 0.0 else 1.0

func update_rig(dt: float, hit_flash: bool = false) -> void:
	if _one_shot_timer > 0.0:
		_one_shot_timer = maxf(0.0, _one_shot_timer - dt)
	_facing_sign = lerpf(_facing_sign, _target_facing, minf(1.0, dt * 16.0))
	if absf(_facing_sign) < 0.08:
		_facing_sign = 0.08 if _target_facing >= 0.0 else -0.08
	if pivot != null:
		var sc := _base_height / 2.45
		pivot.scale = Vector3(sc * _facing_sign, sc, sc)
	_hit_flash_val = 1.0 if hit_flash else maxf(0.0, _hit_flash_val - dt * 7.5)
	if shader_mat != null:
		shader_mat.set_shader_parameter("u_hit_flash", _hit_flash_val)
	_update_weapon_trail(dt)

func _update_weapon_trail(dt: float) -> void:
	if _trail_mesh == null or skeleton == null or not is_inside_tree():
		return
	for i in range(_trail_points.size() - 1, -1, -1):
		_trail_points[i]["age"] = float(_trail_points[i]["age"]) + dt
		if float(_trail_points[i]["age"]) > 0.22:
			_trail_points.remove_at(i)

	if trail_active:
		var bone_xf: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(weapon_bone_idx)
		var p_base: Vector3 = bone_xf.origin
		var p_tip: Vector3 = bone_xf.origin + bone_xf.basis.x * (0.85 * signf(_facing_sign)) + bone_xf.basis.y * 0.45
		_trail_points.push_front({"base": p_base, "tip": p_tip, "age": 0.0})
		if _trail_points.size() > 16:
			_trail_points.pop_back()

	_trail_mesh.clear_surfaces()
	if _trail_points.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(_trail_points.size()):
		var pt: Dictionary = _trail_points[i]
		var life_frac := clampf(1.0 - float(pt["age"]) / 0.22, 0.0, 1.0)
		var c_base := Color(trail_color.r * 0.16, trail_color.g * 0.12, trail_color.b * 0.26, life_frac * 0.72)
		var c_tip := Color(trail_color.r, trail_color.g, trail_color.b, life_frac * 0.94)
		_trail_mesh.surface_set_color(c_base)
		_trail_mesh.surface_add_vertex(pt["base"])
		_trail_mesh.surface_set_color(c_tip)
		_trail_mesh.surface_add_vertex(pt["tip"])
	_trail_mesh.surface_end()
