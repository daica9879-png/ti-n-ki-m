class_name RiggedCharController
extends Node3D
## Manages a high-poly rigged 3D cultivator/NPC .glb (24-bone Skeleton3D + 9 animations)
## Upgraded with Nano Banana 2.5D Face & Robe UV Projection Shader + 3-Band Anime Cel-Shading + Crisp Black Ink Contour Outline!

const LOOPING_ANIMS := ["Idle", "Walk", "Meditate", "Ride"]

# Calibrated Nano Banana 3 artwork mapping for all 6 Playable Sects + 7 Unique Hub NPCs!
# face_rect = Rect2(u, v, w, h) covering the anime face/eyes/forehead mark; robe_rect = embroidered robes/chestplate!
const BANANA_PROFILES := {
	"kiem_ton": {
		"tex": "res://assets/textures/portraits/kiem_ton.jpg",
		"face_rect": Rect2(0.35, 0.20, 0.28, 0.28),
		"robe_rect": Rect2(0.18, 0.48, 0.64, 0.50),
		"ink": Color("#141b30"), "rim": Color("#63e6ff"), "shadow": Color("#3c4a70"),
		"robe_mix": 0.92, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"luyen_hon": {
		"tex": "res://assets/textures/portraits/luyen_hon.jpg",
		"face_rect": Rect2(0.36, 0.22, 0.26, 0.27),
		"robe_rect": Rect2(0.16, 0.50, 0.68, 0.48),
		"ink": Color("#12091f"), "rim": Color("#c77dff"), "shadow": Color("#381f59"),
		"robe_mix": 0.94, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"co_than": {
		"tex": "res://assets/textures/portraits/co_than.jpg",
		"face_rect": Rect2(0.36, 0.23, 0.28, 0.30),
		"robe_rect": Rect2(0.14, 0.54, 0.72, 0.44),
		"ink": Color("#1f0f08"), "rim": Color("#ffb703"), "shadow": Color("#542d1a"),
		"robe_mix": 0.94, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"chu_tuoc": {
		"tex": "res://assets/textures/portraits/chu_tuoc.jpg",
		"face_rect": Rect2(0.37, 0.27, 0.26, 0.28),
		"robe_rect": Rect2(0.16, 0.55, 0.68, 0.44),
		"ink": Color("#24080e"), "rim": Color("#ff6d00"), "shadow": Color("#5e1c24"),
		"robe_mix": 0.94, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"tuyet_vuc": {
		"tex": "res://assets/textures/portraits/tuyet_vuc.jpg",
		"face_rect": Rect2(0.35, 0.17, 0.24, 0.22),
		"robe_rect": Rect2(0.20, 0.40, 0.60, 0.56),
		"ink": Color("#0e223d"), "rim": Color("#7ceeff"), "shadow": Color("#3d668f"),
		"robe_mix": 0.94, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"cam_che": {
		"tex": "res://assets/textures/portraits/cam_che.jpg",
		"face_rect": Rect2(0.35, 0.21, 0.25, 0.26),
		"robe_rect": Rect2(0.18, 0.48, 0.64, 0.50),
		"ink": Color("#110f26"), "rim": Color("#ffd166"), "shadow": Color("#342e61"),
		"robe_mix": 0.94, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	# 7 Unique Hub NPCs mapped cleanly with Nano Banana textures + distinct signature palettes!
	"npc_master": {
		"tex": "res://assets/textures/portraits/cam_che.jpg",
		"face_rect": Rect2(0.35, 0.21, 0.25, 0.26),
		"robe_rect": Rect2(0.18, 0.48, 0.64, 0.50),
		"ink": Color("#160b2b"), "rim": Color("#d28aff"), "shadow": Color("#3d2266"),
		"robe_mix": 0.88, "tint_override": Color("#c89eff"), "tint_str": 0.28,
	},
	"npc_blacksmith": {
		"tex": "res://assets/textures/portraits/co_than.jpg",
		"face_rect": Rect2(0.36, 0.23, 0.28, 0.30),
		"robe_rect": Rect2(0.14, 0.54, 0.72, 0.44),
		"ink": Color("#210c07"), "rim": Color("#ff6b2b"), "shadow": Color("#542116"),
		"robe_mix": 0.88, "tint_override": Color("#ff9d66"), "tint_str": 0.24,
	},
	"npc_alchemist": {
		"tex": "res://assets/textures/chars_25d/npc_alchemist.png",
		"face_rect": Rect2(0.41, 0.12, 0.16, 0.14),
		"robe_rect": Rect2(0.28, 0.26, 0.44, 0.54),
		"ink": Color("#0e261f"), "rim": Color("#45f0a2"), "shadow": Color("#265947"),
		"robe_mix": 0.92, "tint_override": Color("#ffffff"), "tint_str": 0.0,
	},
	"npc_auctioneer": {
		"tex": "res://assets/textures/portraits/kiem_ton.jpg",
		"face_rect": Rect2(0.35, 0.20, 0.28, 0.28),
		"robe_rect": Rect2(0.18, 0.48, 0.64, 0.50),
		"ink": Color("#142419"), "rim": Color("#ffd166"), "shadow": Color("#2f4a36"),
		"robe_mix": 0.86, "tint_override": Color("#ffe28a"), "tint_str": 0.34,
	},
	"npc_banker": {
		"tex": "res://assets/textures/portraits/chu_tuoc.jpg",
		"face_rect": Rect2(0.37, 0.27, 0.26, 0.28),
		"robe_rect": Rect2(0.16, 0.55, 0.68, 0.44),
		"ink": Color("#240911"), "rim": Color("#ffbe0b"), "shadow": Color("#591d2b"),
		"robe_mix": 0.88, "tint_override": Color("#ffd670"), "tint_str": 0.22,
	},
	"npc_stable": {
		"tex": "res://assets/textures/portraits/co_than.jpg",
		"face_rect": Rect2(0.36, 0.23, 0.28, 0.30),
		"robe_rect": Rect2(0.14, 0.54, 0.72, 0.44),
		"ink": Color("#0e2415"), "rim": Color("#52f29c"), "shadow": Color("#224a30"),
		"robe_mix": 0.84, "tint_override": Color("#7cf0a8"), "tint_str": 0.34,
	},
	"npc_merchant": {
		"tex": "res://assets/textures/portraits/luyen_hon.jpg",
		"face_rect": Rect2(0.36, 0.22, 0.26, 0.27),
		"robe_rect": Rect2(0.16, 0.50, 0.68, 0.48),
		"ink": Color("#0b0a1a"), "rim": Color("#4de8ff"), "shadow": Color("#212247"),
		"robe_mix": 0.88, "tint_override": Color("#8ce4ff"), "tint_str": 0.24,
	},
}

static var _banana_shader: Shader = null
static var _outline_shader: Shader = null
static var _tex_cache: Dictionary = {}

var sect_id: String = ""
var model_root: Node3D = null
var anim_player: AnimationPlayer = null
var skeleton: Skeleton3D = null
var weapon_bone_idx: int = -1
var current_anim: String = ""
var _one_shot_timer: float = 0.0
var _cel_materials: Dictionary = {} # mat_name -> Array[ShaderMaterial]
var _all_cel_mats: Array[ShaderMaterial] = []
var _hit_flash_val: float = 0.0

# 3D Ribbon Weapon Trail
var _trail_mesh_inst: MeshInstance3D = null
var _trail_mesh: ImmediateMesh = null
var _trail_mat: StandardMaterial3D = null
var _trail_points: Array = [] # Array of {base: Vector3, tip: Vector3, age: float}
var trail_color: Color = Color("#ffd166")
var trail_active: bool = false

static func _ensure_shaders() -> void:
	if _banana_shader == null:
		_banana_shader = load("res://shaders/char_banana_25d_3d.gdshader")
	if _outline_shader == null:
		_outline_shader = load("res://shaders/char_ink_outline.gdshader")

static func _get_banana_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var t = ResourceLoader.load(path)
		if t is Texture2D:
			_tex_cache[path] = t
			return t as Texture2D
	return null

func setup(scene: PackedScene, p_sect_id: String, appearance: Dictionary, enable_trail: bool = true) -> void:
	_ensure_shaders()
	sect_id = p_sect_id
	_cel_materials.clear()
	_all_cel_mats.clear()
	for ch in get_children():
		ch.queue_free()
	model_root = scene.instantiate() as Node3D
	if model_root == null:
		return
	add_child(model_root)
	anim_player = _find_anim_player(model_root)
	skeleton = _find_skeleton(model_root)
	if skeleton != null:
		weapon_bone_idx = skeleton.find_bone("WeaponSocket")
	if anim_player != null:
		for an in anim_player.get_animation_list():
			if an in LOOPING_ANIMS:
				var res := anim_player.get_animation(an)
				if res != null:
					res.loop_mode = Animation.LOOP_LINEAR

	_install_banana_25d_materials(model_root)
	apply_appearance(appearance)
	play_anim("Idle", true)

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

func _install_banana_25d_materials(node: Node) -> void:
	var prof: Dictionary = BANANA_PROFILES.get(sect_id, BANANA_PROFILES["kiem_ton"])
	var btex: Texture2D = _get_banana_tex(str(prof["tex"]))
	var ink_col: Color = prof["ink"]
	var rim_col: Color = prof["rim"]
	var sh_col: Color = prof["shadow"]
	var f_rect: Rect2 = prof["face_rect"]
	var r_rect: Rect2 = prof["robe_rect"]

	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = _outline_shader
	outline_mat.set_shader_parameter("u_outline_color", ink_col)
	outline_mat.set_shader_parameter("u_outline_width", 0.011)

	_convert_meshes_recursive(node, btex, prof, outline_mat, rim_col, sh_col, f_rect, r_rect)

func _convert_meshes_recursive(node: Node, btex: Texture2D, prof: Dictionary, outline_mat: ShaderMaterial, rim_col: Color, sh_col: Color, f_rect: Rect2, r_rect: Rect2) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var m_inst := node as MeshInstance3D
		for surf_i in range(m_inst.mesh.get_surface_count()):
			var base_mat := m_inst.mesh.surface_get_material(surf_i)
			var mname := base_mat.resource_name if base_mat != null else ""
			var base_col := Color.WHITE
			if base_mat is StandardMaterial3D:
				base_col = (base_mat as StandardMaterial3D).albedo_color
			var sm := ShaderMaterial.new()
			sm.shader = _banana_shader
			sm.set_shader_parameter("u_base_color", base_col)
			sm.set_shader_parameter("u_shadow_tint", sh_col)
			sm.set_shader_parameter("u_rim_color", rim_col)
			sm.set_shader_parameter("u_tint_color", prof["tint_override"])
			sm.set_shader_parameter("u_tint_mix", float(prof["tint_str"]))
			sm.set_shader_parameter("u_rim_strength", 0.48)
			sm.set_shader_parameter("u_emission_strength", 0.0)
			sm.set_shader_parameter("u_metallic", 0.06)
			sm.set_shader_parameter("u_is_face", 0.0)
			sm.set_shader_parameter("u_tex_mix", 0.0)
			if btex != null:
				sm.set_shader_parameter("u_banana_tex", btex)

			var add_outline := true
			match mname:
				"BananaFace":
					sm.set_shader_parameter("u_uv_rect", Vector4(f_rect.position.x, f_rect.position.y, f_rect.size.x, f_rect.size.y))
					sm.set_shader_parameter("u_tex_mix", 1.0 if btex != null else 0.0)
					sm.set_shader_parameter("u_is_face", 1.0)
					sm.set_shader_parameter("u_tint_mix", 0.0) # Keep anime face skin/eyes pure!
					sm.set_shader_parameter("u_rim_strength", 0.22)
					sm.set_shader_parameter("u_emission_strength", 0.14)
					add_outline = false # Head sphere underneath already casts the clean outline!
				"RobeSilk":
					sm.set_shader_parameter("u_uv_rect", Vector4(r_rect.position.x, r_rect.position.y, r_rect.size.x, r_rect.size.y))
					sm.set_shader_parameter("u_tex_mix", float(prof["robe_mix"]) if btex != null else 0.0)
					sm.set_shader_parameter("u_rim_strength", 0.52)
					sm.set_shader_parameter("u_emission_strength", 0.06)
				"InnerRobe":
					sm.set_shader_parameter("u_uv_rect", Vector4(r_rect.position.x, r_rect.position.y, r_rect.size.x, r_rect.size.y))
					sm.set_shader_parameter("u_tex_mix", 0.55 if btex != null else 0.0)
				"GoldTrim":
					sm.set_shader_parameter("u_metallic", 0.85)
					sm.set_shader_parameter("u_emission_strength", 0.22)
					sm.set_shader_parameter("u_rim_strength", 0.75)
				"SteelBlade":
					sm.set_shader_parameter("u_metallic", 0.92)
					sm.set_shader_parameter("u_emission_strength", 0.18)
				"ScarfRibbon":
					sm.set_shader_parameter("u_emission_strength", 0.26)
					sm.set_shader_parameter("u_rim_strength", 0.72)
				"GlowPrimary", "GlowSecond":
					sm.set_shader_parameter("u_emission_strength", 1.15)
					sm.set_shader_parameter("u_rim_strength", 0.95)
					add_outline = false
				"Skin":
					sm.set_shader_parameter("u_tint_mix", 0.0)
					sm.set_shader_parameter("u_rim_strength", 0.25)
				"Hair":
					sm.set_shader_parameter("u_metallic", 0.28)
					sm.set_shader_parameter("u_rim_strength", 0.62)

			if add_outline:
				sm.next_pass = outline_mat
			m_inst.set_surface_override_material(surf_i, sm)
			if not _cel_materials.has(mname):
				_cel_materials[mname] = []
			(_cel_materials[mname] as Array).append(sm)
			_all_cel_mats.append(sm)
	for ch in node.get_children():
		_convert_meshes_recursive(ch, btex, prof, outline_mat, rim_col, sh_col, f_rect, r_rect)

func apply_appearance(app: Dictionary) -> void:
	if model_root == null or app.is_empty():
		return
	var ml := Engine.get_main_loop() as SceneTree
	var xd := ml.root.get_node_or_null("XianxiaData") if (ml != null and ml.root != null) else null
	var def_app: Dictionary = xd.create_default_appearance(sect_id) if (xd != null and xd.SECTS.has(sect_id)) else {}
	var robe_hex := str(app.get("robe_color", ""))
	var def_robe := str(def_app.get("robe_color", ""))
	if _cel_materials.has("RobeSilk") and robe_hex != "":
		var custom_robe := (def_robe != "" and robe_hex != def_robe)
		for sm in _cel_materials["RobeSilk"]:
			if custom_robe:
				(sm as ShaderMaterial).set_shader_parameter("u_tint_color", Color(robe_hex))
				(sm as ShaderMaterial).set_shader_parameter("u_tint_mix", 0.42)
	var direct_map := {
		"GoldTrim": str(app.get("trim_color", "")),
		"ScarfRibbon": str(app.get("scarf_color", "")),
		"Skin": str(app.get("skin_color", "")),
		"Hair": str(app.get("hair_color", "")),
	}
	for mname in direct_map.keys():
		var hx: String = direct_map[mname]
		if hx != "" and _cel_materials.has(mname):
			for sm in _cel_materials[mname]:
				(sm as ShaderMaterial).set_shader_parameter("u_base_color", Color(hx))

func is_one_shot_playing() -> bool:
	return _one_shot_timer > 0.0

func play_anim(clip_name: String, force: bool = false) -> void:
	if anim_player == null:
		return
	if not anim_player.has_animation(clip_name):
		return
	if not force and current_anim == clip_name:
		return
	if not force and _one_shot_timer > 0.0 and clip_name in ["Idle", "Walk"]:
		return
	current_anim = clip_name
	if force and anim_player.current_animation == clip_name:
		anim_player.stop()
	anim_player.play(clip_name, 0.08 if force else 0.1)
	if not (clip_name in LOOPING_ANIMS):
		var ares := anim_player.get_animation(clip_name)
		_one_shot_timer = ares.length * 0.85 if ares != null else 0.38
	else:
		_one_shot_timer = 0.0

func update_rig(dt: float, hit_flash: bool = false) -> void:
	if _one_shot_timer > 0.0:
		_one_shot_timer = maxf(0.0, _one_shot_timer - dt)
	_hit_flash_val = 1.0 if hit_flash else maxf(0.0, _hit_flash_val - dt * 7.5)
	for sm in _all_cel_mats:
		sm.set_shader_parameter("u_hit_flash", _hit_flash_val)
	if model_root != null and hit_flash:
		model_root.scale = Vector3(1.06, 0.96, 1.06)
	elif model_root != null:
		model_root.scale = model_root.scale.lerp(Vector3.ONE, minf(1.0, dt * 14.0))
	_update_weapon_trail(dt)

func _update_weapon_trail(dt: float) -> void:
	if _trail_mesh == null or skeleton == null or weapon_bone_idx < 0:
		return
	for i in range(_trail_points.size() - 1, -1, -1):
		_trail_points[i]["age"] = float(_trail_points[i]["age"]) + dt
		if float(_trail_points[i]["age"]) > 0.24:
			_trail_points.remove_at(i)

	if trail_active:
		var bone_xf: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(weapon_bone_idx)
		var p_base: Vector3 = bone_xf.origin
		var p_tip: Vector3 = bone_xf.origin + bone_xf.basis.z * 1.35 + bone_xf.basis.y * 0.25
		_trail_points.push_front({"base": p_base, "tip": p_tip, "age": 0.0})
		if _trail_points.size() > 18:
			_trail_points.pop_back()

	_trail_mesh.clear_surfaces()
	if _trail_points.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(_trail_points.size()):
		var pt: Dictionary = _trail_points[i]
		var life_frac := clampf(1.0 - float(pt["age"]) / 0.24, 0.0, 1.0)
		var c_base := Color(trail_color.r * 0.18, trail_color.g * 0.14, trail_color.b * 0.28, life_frac * 0.72)
		var c_tip := Color(trail_color.r, trail_color.g, trail_color.b, life_frac * 0.94)
		_trail_mesh.surface_set_color(c_base)
		_trail_mesh.surface_add_vertex(pt["base"])
		_trail_mesh.surface_set_color(c_tip)
		_trail_mesh.surface_add_vertex(pt["tip"])
	_trail_mesh.surface_end()

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for ch in node.get_children():
		var f := _find_anim_player(ch)
		if f != null: return f
	return null

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	for ch in node.get_children():
		var f := _find_skeleton(ch)
		if f != null: return f
	return null
