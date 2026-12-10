class_name WorldRenderer3D
extends Node3D
## Native Godot 4 HD-2D Isometric 3D Renderer
## Upgraded V5: High-Poly Rigged Skeletal 3D Cultivators (12k-16k tris, 24 bones, 9 anims), 3D Weapon Trails,
## GPUParticles3D Auras, Nano Banana HDR Additive VFX Shader & Multi-Layer Sculpted Skill Effects!

const TARGET_GLB_HEIGHTS := {
	"mount_horse": 1.85, "mob_wolf": 1.35, "mob_fox": 1.15, "mob_frog": 1.2, "mob_snake": 1.45,
	"prop_bamboo": 4.8, "prop_chest": 0.92, "prop_cauldron": 1.45, "prop_gazebo": 4.4, "prop_market": 2.85, "prop_bonfire": 1.15,
}

var tex_bank: PixelTextures
var vfx_meshes: AnimeVfxMeshes
var env_kit: XianxiaEnvKit
var camera: Camera3D
var world_env: WorldEnvironment
var env_res: Environment
var sky_mat: ShaderMaterial
var dir_light: DirectionalLight3D
var player_light: OmniLight3D

var zone_root: Node3D
var entity_root: Node3D
var vfx_root: Node3D
var weather_root: Node3D

var _glb_scenes: Dictionary = {}
var _fbx_scenes: Dictionary = {} # key -> PackedScene (13 custom FBX packs!)
var _fbx_submeshes: Dictionary = {} # alias -> {mesh, basis, min_y, center_xz, size}
var _char_scenes: Dictionary = {} # sect_id -> PackedScene (fallback 3D GLB)
var _chars_25d: Dictionary = {}   # id -> Texture2D (Nano Banana 2.5D Ultra full-body PNG cutouts!)
var _hd_vfx_tex: Dictionary = {}  # key -> Texture2D (Nano Banana crisp HDR VFX!)
var _hd_portraits: Dictionary = {} # sect_id -> Texture2D (Nano Banana portraits!)
var _custom_glb_roots: Dictionary = {}
var custom_glb_names: Dictionary = {}
var glb_ready_count: int = 0
var glb_total_count: int = TARGET_GLB_HEIGHTS.size() + 6 + 12
var _fbx_packs_loaded: Dictionary = {}

var _current_zone_id: String = ""
var _water_mat: ShaderMaterial = null
var _grass_mat: ShaderMaterial = null
var _lava_mat: StandardMaterial3D = null
var _animated_landmarks: Array = []
var _chest_nodes: Dictionary = {}
var _vista_clouds: Array = []
var _vista_islands: Array = []
var _weather_particles: Array = []

# Player Rigged 2.5D Ultra Puppet + 3D Fallback Nodes
var _player_root: Node3D
var _player_sprite_8dir: Char25DSprite8Dir
var _player_puppet: Char25DPuppet
var _player_rig: RiggedCharController
var _player_rig_sect: String = ""
var _player_active_mode: String = "" # "25d_8dir", "25d_puppet", "3d_banana"
var _player_app_sig: String = ""
var _player_aura_particles: GPUParticles3D
var _player_realm_ring: MeshInstance3D
var _player_relic_orbit: Node3D
var _player_relic_sect: String = ""
var _player_bagua_disc: MeshInstance3D
var _player_intent_disc: MeshInstance3D
var _player_mount_root: Node3D
var _current_mount_id: String = "none"
var _current_mount_node: Node3D = null
var _player_avatar_root: Node3D
var _current_avatar_id: String = ""
var _player_pet_root: Node3D
var _current_pet_id: String = "none"

# Synced entity maps
var _enemy_nodes: Dictionary = {}
var _npc_nodes: Dictionary = {}
var _fellow_nodes: Dictionary = {}
var _remote_nodes: Dictionary = {}
var _summon_nodes: Dictionary = {}
var _herb_nodes: Dictionary = {}
var _proj_nodes: Dictionary = {}
var _loot_nodes: Dictionary = {}
var _transient_vfx: Array = []

var _water_shader: Shader
var _grass_shader: Shader
var _sky_shader: Shader
var _vfx_add_shader: Shader
var _vfx_anime_shader: Shader

var current_fps: int = 60
var _fps_frames: int = 0
var _fps_accum: float = 0.0

func _ready() -> void:
	tex_bank = PixelTextures.new()
	vfx_meshes = AnimeVfxMeshes.new()
	env_kit = XianxiaEnvKit.new()
	_water_shader = load("res://shaders/water.gdshader")
	_grass_shader = load("res://shaders/wind_grass.gdshader")
	_sky_shader = load("res://shaders/sky_xianxia.gdshader")
	_vfx_add_shader = load("res://shaders/vfx_additive.gdshader")
	_vfx_anime_shader = load("res://shaders/vfx_anime_mesh.gdshader")
	_preload_all_assets()
	_setup_environment_and_lights()
	_setup_scene_roots()
	_setup_player_nodes()
	_setup_weather_nodes()
	apply_quality(GameState.graphics_quality)
	GameState.quality_changed.connect(apply_quality)

func _preload_all_assets() -> void:
	# Ultra-fast boot for GeForce 920M: only load 1 default character + portraits + VFX at startup;
	# lazy-load all other GLB/FBX packs on demand so the Lobby opens in < 1 second!
	glb_ready_count = 0
	for key in TARGET_GLB_HEIGHTS.keys():
		if ResourceLoader.exists("res://assets/models/%s.glb" % key):
			glb_ready_count += 1
	for sid in XianxiaData.SECT_ORDER:
		if ResourceLoader.exists("res://assets/models/chars/char_%s.glb" % sid):
			glb_ready_count += 1
		var ppath := "res://assets/textures/portraits/%s.jpg" % sid
		if ResourceLoader.exists(ppath):
			var ptex = ResourceLoader.load(ppath)
			if ptex is Texture2D:
				_hd_portraits[sid] = ptex
	for fk in ["realistic_deer", "black_knight", "medieval_chest", "tall_rock_1", "tall_rock_2", "tall_rock_3", "golem_humanoid", "creature_v2", "monster_001", "aegis_sword", "stone_sets", "nature_universe"]:
		if ResourceLoader.exists("res://assets/models/fbx/%s.fbx" % fk):
			glb_ready_count += 1

	var vfx_files := {
		"formation": "res://assets/textures/vfx/dao_formation_vfx.jpg",
		"slash_arc": "res://assets/textures/vfx/slash_arc_vfx.jpg",
		"soul_claw": "res://assets/textures/vfx/soul_claw_vfx.jpg",
		"frost_nova": "res://assets/textures/vfx/frost_nova_vfx.jpg",
		"star_burst": "res://assets/textures/vfx/star_burst_vfx.jpg",
	}
	for k in vfx_files.keys():
		if ResourceLoader.exists(vfx_files[k]):
			var tx = ResourceLoader.load(vfx_files[k])
			if tx is Texture2D:
				_hd_vfx_tex[k] = tx

	# Pre-load only the default Lobby sect model for instant startup
	get_char_scene("kiem_ton")

func _ensure_glb_scene(key: String) -> PackedScene:
	if _glb_scenes.has(key):
		return _glb_scenes[key] as PackedScene
	var path := "res://assets/models/%s.glb" % key
	if ResourceLoader.exists(path):
		var sc = ResourceLoader.load(path)
		if sc is PackedScene:
			_glb_scenes[key] = sc
			return sc as PackedScene
	return null

func _ensure_fbx_scene(key: String) -> PackedScene:
	if _fbx_scenes.has(key):
		return _fbx_scenes[key] as PackedScene
	var fpath := "res://assets/models/fbx/%s.fbx" % key
	if ResourceLoader.exists(fpath):
		var fsc = ResourceLoader.load(fpath)
		if fsc is PackedScene:
			_fbx_scenes[key] = fsc
			return fsc as PackedScene
	return null

func _ensure_fbx_pack_loaded(pack_key: String) -> void:
	if _fbx_packs_loaded.has(pack_key):
		return
	_fbx_packs_loaded[pack_key] = true
	var submesh_packs := {
		"golem_humanoid": {"mob_golem": "rg_humanoid"},
		"creature_v2": {"mob_creature": "Body_Lp_002"},
		"monster_001": {"mob_monster": "Monster_001_Mesh"},
		"aegis_sword": {"aegis_sword": "p aegis"},
		"stone_sets": {
			"stone_wall": "B_Set_001", "stone_boulder": "B_Set_002",
			"stone_pillar": "C_Set_001", "stone_monolith": "C_Set_002", "stone_arch": "A_Set",
		},
		"nature_universe": {
			"tree_willow": "WillowTree", "tree_oak": "OakLarge", "tree_puffy": "PuffyTree",
			"tree_snow": "SnowyFirTree", "tree_dead": "DeadTree", "tree_swamp": "SwampDeadTree",
			"tree_alien": "HalucogenTree", "tree_pine": "PineTree01",
			"herb_shroom": "Shroom", "herb_ruby": "RubyTier3", "herb_crystal": "CrystalBlue",
			"herb_amethyst": "AmethistTier3", "crystal_azurite": "AzuriteTier3",
			"portal_ruby": "PortalRuby", "portal_uranium": "PortalUranium",
			"bone_pile": "BonePile", "ghost_stone": "GhostStone", "fireplace": "FirePlace",
			"gold_chest": "GoldChest", "rock_large": "RockLarge", "stalactite": "Stalactite",
		},
	}
	if not submesh_packs.has(pack_key):
		return
	var fpath := "res://assets/models/fbx/%s.fbx" % pack_key
	if ResourceLoader.exists(fpath):
		var fsc = ResourceLoader.load(fpath)
		if fsc is PackedScene:
			_extract_fbx_pack_submeshes(fsc as PackedScene, submesh_packs[pack_key])

func _ensure_submesh(alias_key: String) -> bool:
	if _fbx_submeshes.has(alias_key):
		return true
	if alias_key == "mob_golem": _ensure_fbx_pack_loaded("golem_humanoid")
	elif alias_key == "mob_creature": _ensure_fbx_pack_loaded("creature_v2")
	elif alias_key == "mob_monster": _ensure_fbx_pack_loaded("monster_001")
	elif alias_key == "aegis_sword": _ensure_fbx_pack_loaded("aegis_sword")
	elif alias_key.begins_with("stone_"): _ensure_fbx_pack_loaded("stone_sets")
	else: _ensure_fbx_pack_loaded("nature_universe")
	return _fbx_submeshes.has(alias_key)

func _extract_fbx_pack_submeshes(sc: PackedScene, mapping: Dictionary) -> void:
	var root := sc.instantiate() as Node3D
	if root == null:
		return
	var rev_map: Dictionary = {}
	for alias in mapping.keys():
		rev_map[str(mapping[alias])] = str(alias)
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and rev_map.has(n.name):
			var mi := n as MeshInstance3D
			var aabb: AABB = mi.mesh.get_aabb()
			var rs := Transform3D(xf.basis, Vector3.ZERO)
			var mn := Vector3(1e9, 1e9, 1e9)
			var mx := Vector3(-1e9, -1e9, -1e9)
			for i in range(8):
				var c: Vector3 = rs * aabb.get_endpoint(i)
				mn = mn.min(c)
				mx = mx.max(c)
			var sz := mx - mn
			if sz.y > 0.0001:
				var alias_key: String = rev_map[n.name]
				_fbx_submeshes[alias_key] = {
					"mesh": mi.mesh,
					"basis": xf.basis,
					"min_y": mn.y,
					"center_x": (mn.x + mx.x) * 0.5,
					"center_z": (mn.z + mx.z) * 0.5,
					"size": sz,
				}
		for ch in n.get_children():
			stack.append([ch, xf])
	root.free()

func _spawn_fbx_submesh(alias_key: String, desired_h: float, mat: Material = null, extra_rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if not _ensure_submesh(alias_key):
		return null
	var d: Dictionary = _fbx_submeshes[alias_key]
	var mesh: Mesh = d["mesh"]
	var final_b: Basis = d["basis"]
	var mn := Vector3(float(d["center_x"]) - float((d["size"] as Vector3).x) * 0.5, float(d["min_y"]), float(d["center_z"]) - float((d["size"] as Vector3).z) * 0.5)
	var mx := mn + (d["size"] as Vector3)
	if extra_rot_deg != Vector3.ZERO:
		var rot_b := Basis.from_euler(Vector3(deg_to_rad(extra_rot_deg.x), deg_to_rad(extra_rot_deg.y), deg_to_rad(extra_rot_deg.z)))
		final_b = rot_b * final_b
		var aabb := mesh.get_aabb()
		var rs := Transform3D(final_b, Vector3.ZERO)
		mn = Vector3(1e9, 1e9, 1e9)
		mx = Vector3(-1e9, -1e9, -1e9)
		for i in range(8):
			var c: Vector3 = rs * aabb.get_endpoint(i)
			mn = mn.min(c)
			mx = mx.max(c)
	var sz := mx - mn
	var ref_dim: float = sz.y if extra_rot_deg == Vector3.ZERO else maxf(sz.x, maxf(sz.y, sz.z))
	var s: float = desired_h / maxf(0.01, ref_dim)
	var wrapper := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.transform = Transform3D(final_b.scaled(Vector3.ONE * s), Vector3(-(mn.x + mx.x) * 0.5 * s, -mn.y * s, -(mn.z + mx.z) * 0.5 * s))
	wrapper.add_child(mi)
	return wrapper

func _spawn_fbx_scene(key: String, desired_h: float, mat_override: Material = null, tint: Color = Color.WHITE, extra_rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	var fsc := _ensure_fbx_scene(key)
	if fsc == null:
		return null
	var raw = fsc.instantiate()
	if not (raw is Node3D):
		return null
	var orient_node: Node3D = raw as Node3D
	if extra_rot_deg != Vector3.ZERO:
		var pivot := Node3D.new()
		pivot.rotation_degrees = extra_rot_deg
		pivot.add_child(orient_node)
		orient_node = pivot
	var wrapper := _normalize_node3d_height(orient_node, desired_h)
	if mat_override != null:
		_apply_material_recursive(wrapper, mat_override)
	elif tint != Color.WHITE:
		_tint_meshes_recursive(wrapper, tint)
	return wrapper

func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_apply_material_recursive(ch, mat)

func _add_multimesh_fbx(coords: Array, alias_key: String, desired_h: float, mat: Material, cast_shadow: bool, y_offset: float = 0.0, rand_rot: bool = true) -> bool:
	if coords.is_empty() or not _ensure_submesh(alias_key):
		return false
	var d: Dictionary = _fbx_submeshes[alias_key]
	var sz: Vector3 = d["size"]
	var base_s: float = desired_h / maxf(0.01, sz.y)
	var base_b: Basis = d["basis"]
	var cx: float = float(d["center_x"])
	var min_y: float = float(d["min_y"])
	var cz: float = float(d["center_z"])

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = d["mesh"]
	mm.instance_count = coords.size()
	for i in range(coords.size()):
		var c: Vector2 = coords[i]
		var hval: float = sin(c.x * 12.9898 + c.y * 78.233) * 43758.5453
		var frac: float = hval - floor(hval)
		var sc: float = base_s * (0.86 + frac * 0.28)
		var yaw_rot: float = frac * TAU if rand_rot else 0.0
		var local_xf := Transform3D(base_b.scaled(Vector3.ONE * sc), Vector3(-cx * sc, -min_y * sc, -cz * sc))
		var world_xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rot, 0.0)), Vector3(c.x + 0.5, y_offset, c.y + 0.5))
		mm.set_instance_transform(i, world_xf * local_xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_root.add_child(mmi)
	return true

func get_sect_portrait(sect_id: String) -> Texture2D:
	if _hd_portraits.has(sect_id):
		return _hd_portraits[sect_id]
	return tex_bank.get_sect_default_texture(sect_id, XianxiaData.SECTS[sect_id]["element"], "idle0")

func get_char_25d_texture(id: String) -> Texture2D:
	if _chars_25d.has(id):
		return _chars_25d[id] as Texture2D
	var p := "res://assets/textures/chars_25d/%s.png" % id
	if ResourceLoader.exists(p):
		var tx = ResourceLoader.load(p)
		if tx is Texture2D:
			_chars_25d[id] = tx
			return tx as Texture2D
	return null

func get_char_scene(sect_id: String) -> PackedScene:
	if _char_scenes.has(sect_id):
		return _char_scenes[sect_id] as PackedScene
	var cpath := "res://assets/models/chars/char_%s.glb" % sect_id
	if ResourceLoader.exists(cpath):
		var csc = ResourceLoader.load(cpath)
		if csc is PackedScene:
			_char_scenes[sect_id] = csc
			return csc as PackedScene
	if sect_id != "kiem_ton":
		return get_char_scene("kiem_ton")
	return null

func create_cultivator_visual(char_id: String, accent_col: Color, app: Dictionary, height_scale: float = 1.0, enable_trail: bool = false) -> Node3D:
	var mode := GameState.char_render_mode
	if mode == "25d_puppet":
		var tex_25d := get_char_25d_texture(char_id)
		if tex_25d != null:
			var pup := Char25DPuppet.new()
			pup.setup_25d(tex_25d, char_id, accent_col, 2.55 * height_scale, enable_trail)
			if not app.is_empty():
				pup.apply_appearance(app)
			return pup
	if mode == "25d_8dir" or mode == "25d_puppet":
		if Char25DSprite8Dir.has_baked_8dir(char_id):
			var sp8 := Char25DSprite8Dir.new()
			if sp8.setup_8dir(char_id, height_scale):
				if not app.is_empty():
					sp8.apply_appearance(app)
				return sp8
	# Live 24-Bone Nano Banana 3D Cel-Shaded + Ink-Outlined Rigged Model!
	var rig := RiggedCharController.new()
	var sc := get_char_scene(char_id)
	if sc != null:
		rig.setup(sc, char_id, app, enable_trail)
	rig.scale = Vector3.ONE * height_scale
	return rig

func load_custom_glb_from_path(abs_path: String, slot: String) -> String:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state)
	if err != OK:
		return ""
	var gen_node := doc.generate_scene(state)
	if not (gen_node is Node3D):
		return ""
	var desired_h := 4.4 if slot == "boss" else (5.2 if slot == "landmark" else 2.1)
	var normalized := _normalize_node3d_height(gen_node, desired_h)
	_custom_glb_roots[slot] = normalized
	var fname := abs_path.get_file()
	custom_glb_names[slot] = fname
	for id in _enemy_nodes.keys():
		_enemy_nodes[id]["node"].queue_free()
	_enemy_nodes.clear()
	if slot == "landmark":
		_current_zone_id = ""
	return fname

func _instantiate_glb(key: String, extra_scale: float = 1.0, tint_hex: String = "") -> Node3D:
	var sc := _ensure_glb_scene(key)
	if sc == null:
		return null
	var raw = sc.instantiate()
	if not (raw is Node3D):
		return null
	var desired_h: float = float(TARGET_GLB_HEIGHTS.get(key, 1.5)) * extra_scale
	var wrapper := _normalize_node3d_height(raw, desired_h)
	if tint_hex != "":
		_tint_meshes_recursive(wrapper, Color(tint_hex))
	var ap := _find_animation_player(wrapper)
	if ap != null and ap.get_animation_list().size() > 0:
		var anims := ap.get_animation_list()
		var chosen := anims[0]
		for an in anims:
			var low := an.to_lower()
			if "idle" in low or "walk" in low or "run" in low or "gallop" in low:
				chosen = an; break
		var a_res := ap.get_animation(chosen)
		if a_res: a_res.loop_mode = Animation.LOOP_LINEAR
		ap.play(chosen)
	return wrapper

func _normalize_node3d_height(node: Node3D, desired_h: float) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.add_child(node)
	var aabb := _compute_aabb(node)
	var max_dim := maxf(0.01, maxf(aabb.size.y, maxf(aabb.size.x * 0.7, aabb.size.z * 0.7)))
	var s := desired_h / max_dim
	node.scale = Vector3.ONE * s
	var center := aabb.get_center()
	node.position = Vector3(-center.x * s, -aabb.position.y * s, -center.z * s)
	return wrapper

func _compute_aabb(root_node: Node) -> AABB:
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	var has_any := false
	var stack: Array = [[root_node, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != root_node:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var aabb: AABB = (n as MeshInstance3D).mesh.get_aabb()
			for i in range(8):
				var p: Vector3 = xf * aabb.get_endpoint(i)
				mn = mn.min(p)
				mx = mx.max(p)
			has_any = true
		for ch in n.get_children():
			stack.append([ch, xf])
	if not has_any:
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.5, 1.0))
	return AABB(mn, mx - mn)

func _tint_meshes_recursive(node: Node, tint: Color) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mi := node as MeshInstance3D
		var preserved_tex := false
		for si in range(mi.mesh.get_surface_count()):
			var base_mat := mi.mesh.surface_get_material(si)
			if base_mat is StandardMaterial3D and (base_mat as StandardMaterial3D).albedo_texture != null:
				var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = Color.WHITE.lerp(tint, 0.35)
				dup.emission_enabled = true
				dup.emission = tint * 0.22
				mi.set_surface_override_material(si, dup)
				preserved_tex = true
		if not preserved_tex:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.85, 0.85, 0.85).lerp(tint, 0.52)
			mat.roughness = 0.62
			mi.material_override = mat
	for ch in node.get_children():
		_tint_meshes_recursive(ch, tint)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for ch in node.get_children():
		var found := _find_animation_player(ch)
		if found != null: return found
	return null

func _setup_environment_and_lights() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = _sky_shader
	sky.sky_material = sky_mat
	env_res.sky = sky
	# PixelCore Law #5 (Low Fill, Strong Key) + Crisp Emissive-Only Bloom (fixes washed-out haze!)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 0.24
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.02
	env_res.glow_enabled = true
	env_res.glow_hdr_threshold = 1.24
	env_res.glow_intensity = 0.30
	env_res.glow_bloom = 0.05
	env_res.fog_enabled = true
	env_res.fog_mode = Environment.FOG_MODE_DEPTH
	env_res.fog_depth_begin = 42.0
	env_res.fog_depth_end = 128.0
	env_res.fog_density = 0.64
	env_res.fog_aerial_perspective = 0.0
	world_env.environment = env_res
	add_child(world_env)

	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color("#ffebc0")
	dir_light.light_energy = 1.56
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_max_distance = 82.0
	dir_light.rotation_degrees = Vector3(-46.0, 34.0, 0.0)
	add_child(dir_light)

	player_light = OmniLight3D.new()
	player_light.light_color = Color("#ff9f43")
	player_light.light_energy = 2.6
	player_light.omni_range = 14.0
	add_child(player_light)

	camera = Camera3D.new()
	camera.fov = 36.0
	camera.near = 0.5
	camera.far = 290.0
	camera.current = true
	add_child(camera)

func _setup_scene_roots() -> void:
	zone_root = Node3D.new(); add_child(zone_root)
	entity_root = Node3D.new(); add_child(entity_root)
	vfx_root = Node3D.new(); add_child(vfx_root)
	weather_root = Node3D.new(); add_child(weather_root)

func _setup_player_nodes() -> void:
	_player_root = Node3D.new()
	entity_root.add_child(_player_root)

	_player_sprite_8dir = Char25DSprite8Dir.new()
	_player_sprite_8dir.visible = false
	_player_root.add_child(_player_sprite_8dir)

	_player_puppet = Char25DPuppet.new()
	_player_puppet.visible = false
	_player_root.add_child(_player_puppet)

	_player_rig = RiggedCharController.new()
	_player_rig.visible = false
	_player_root.add_child(_player_rig)

	# Persistent GPUParticles3D Cultivation Spirit Aura rising around player!
	_player_aura_particles = GPUParticles3D.new()
	_player_aura_particles.amount = 32
	_player_aura_particles.lifetime = 1.25
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pmat.emission_ring_radius = 0.95
	pmat.emission_ring_inner_radius = 0.55
	pmat.emission_ring_height = 0.12
	pmat.direction = Vector3(0, 1, 0)
	pmat.spread = 18.0
	pmat.initial_velocity_min = 1.2
	pmat.initial_velocity_max = 2.6
	pmat.gravity = Vector3(0, 0.4, 0)
	pmat.scale_min = 0.06
	pmat.scale_max = 0.14
	_player_aura_particles.process_material = pmat
	var qm := QuadMesh.new(); qm.size = Vector2(0.28, 0.28)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qmat.albedo_texture = tex_bank.orb_textures["hoa"]
	qmat.albedo_color = Color(1.5, 1.25, 0.85, 0.85)
	qm.material = qmat
	_player_aura_particles.draw_pass_1 = qm
	_player_aura_particles.position.y = 0.2
	_player_root.add_child(_player_aura_particles)

	_player_realm_ring = _make_hd_vfx_disc(1.8, "formation", Color("#45f0a2"), 0.72, 1.8, 0.9)
	_player_realm_ring.position.y = 0.05
	_player_root.add_child(_player_realm_ring)

	_player_bagua_disc = _make_hd_vfx_disc(5.4, "formation", Color("#ffd166"), 0.95, 2.6, 1.2)
	_player_bagua_disc.position.y = 0.09
	_player_bagua_disc.visible = false
	_player_root.add_child(_player_bagua_disc)

	_player_intent_disc = _make_hd_vfx_disc(22.0, "formation", Color("#ff2a54"), 0.92, 2.5, -0.65)
	_player_intent_disc.position.y = 0.12
	_player_intent_disc.visible = false
	_player_root.add_child(_player_intent_disc)

	_player_relic_orbit = Node3D.new()
	_player_root.add_child(_player_relic_orbit)
	_player_mount_root = Node3D.new()
	_player_root.add_child(_player_mount_root)
	_player_avatar_root = Node3D.new()
	_player_avatar_root.visible = false
	_player_root.add_child(_player_avatar_root)
	_player_pet_root = Node3D.new()
	entity_root.add_child(_player_pet_root)

func _setup_weather_nodes() -> void:
	for _i in range(42):
		var sp := Sprite3D.new()
		sp.texture = tex_bank.orb_textures["bang"]
		sp.pixel_size = 0.012
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.modulate = Color(1, 1, 1, 0.45)
		weather_root.add_child(sp)
		_weather_particles.append({"node": sp, "ox": (randf() - 0.5) * 34.0, "oz": (randf() - 0.5) * 34.0, "y": randf() * 14.0, "spd": 1.6 + randf() * 2.5})

func apply_quality(q: String) -> void:
	if q == "low":
		dir_light.shadow_enabled = false
		env_res.glow_enabled = false
		env_res.fog_depth_begin = 52.0
		env_res.fog_depth_end = 148.0
		if _player_aura_particles: _player_aura_particles.emitting = false
	elif q == "medium":
		dir_light.shadow_enabled = false
		env_res.glow_enabled = GameState.glow_enabled
		env_res.fog_depth_begin = 48.0
		env_res.fog_depth_end = 138.0
		if _player_aura_particles: _player_aura_particles.emitting = true
	else:
		dir_light.shadow_enabled = true
		env_res.glow_enabled = GameState.glow_enabled
		env_res.fog_depth_begin = 46.0
		env_res.fog_depth_end = 132.0
		if _player_aura_particles: _player_aura_particles.emitting = true
	_current_zone_id = ""

func screen_to_world_ground(screen_pos: Vector2) -> Variant:
	if camera == null: return null
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001: return null
	var t := -origin.y / dir.y
	if t < 0.0: return null
	var hit := origin + dir * t
	return Vector2(hit.x, hit.z)

func project_world_to_screen(wx: float, wy: float, wz: float) -> Dictionary:
	var wp := Vector3(wx, wy, wz)
	if camera == null or camera.is_position_behind(wp):
		return {"visible": false, "pos": Vector2.ZERO}
	return {"visible": true, "pos": camera.unproject_position(wp)}

# Crisp Roblox/Anime Dual-Tone Ink-Outlined Seal & Impact Disc (NEVER blows out to white!)
func _make_hd_vfx_disc(diameter: float, vfx_key: String, col: Color, alpha: float = 0.92, hdr: float = 1.18, spin: float = 0.0, accent_override: Color = Color(-1, 0, 0), ink_override: Color = Color(-1, 0, 0), erode: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(diameter, diameter)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pal := AnimeVfxMeshes.get_palette_for_color(col)
	var c_out: Color = pal["outer"]
	var c_in: Color = accent_override if accent_override.r >= 0.0 else pal["inner"]
	var c_ink: Color = ink_override if ink_override.r >= 0.0 else pal["ink"]
	if _hd_vfx_tex.has(vfx_key) and _vfx_add_shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = _vfx_add_shader
		sm.set_shader_parameter("u_tex", _hd_vfx_tex[vfx_key])
		sm.set_shader_parameter("u_color", c_out)
		sm.set_shader_parameter("u_accent", c_in)
		sm.set_shader_parameter("u_ink", c_ink)
		sm.set_shader_parameter("u_hdr_boost", minf(hdr, 1.28))
		sm.set_shader_parameter("u_alpha", alpha)
		sm.set_shader_parameter("u_threshold", 0.09)
		sm.set_shader_parameter("u_spin_speed", spin)
		sm.set_shader_parameter("u_pulse_amp", 0.08)
		sm.set_shader_parameter("u_erode", erode)
		mi.material_override = sm
	else:
		var fallback_key := "rune_array" if vfx_key == "formation" else ("smear_arc" if vfx_key == "slash_arc" else ("soul_claw" if vfx_key == "soul_claw" else ("frost_nova" if vfx_key == "frost_nova" else "fist_impact")))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.albedo_texture = tex_bank.vfx_textures.get(fallback_key, tex_bank.vfx_textures["rune_array"])
		mat.albedo_color = Color(c_out.r, c_out.g, c_out.b, alpha)
		mi.material_override = mat
	return mi

# Sculpted 3D Roblox-Anime VFX Mesh Instance (Crescent Slashes, Flared Shock Cones, Fresnel Domes, Tornados, Helixes, Spikes!)
func _make_anime_mesh(mesh: Mesh, outer_col: Color, inner_col: Color, ink_col: Color, prog: float = 0.0, alpha: float = 0.94, scroll: Vector2 = Vector2(2.8, -0.5), noise_sc: Vector2 = Vector2(5.5, 3.0), fresnel: float = 0.0, fade_u: float = 0.0, fade_v: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _vfx_anime_shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = _vfx_anime_shader
		sm.set_shader_parameter("u_col_outer", outer_col)
		sm.set_shader_parameter("u_col_inner", inner_col)
		sm.set_shader_parameter("u_col_ink", ink_col)
		sm.set_shader_parameter("u_scroll", scroll)
		sm.set_shader_parameter("u_noise_scale", noise_sc)
		sm.set_shader_parameter("u_progress", clampf(prog, 0.0, 0.95))
		sm.set_shader_parameter("u_alpha", alpha)
		sm.set_shader_parameter("u_fresnel_power", fresnel)
		sm.set_shader_parameter("u_edge_fade_u", fade_u)
		sm.set_shader_parameter("u_edge_fade_v", fade_v)
		sm.set_shader_parameter("u_boost", 1.18)
		mi.material_override = sm
	else:
		mi.material_override = _make_std_mat(outer_col, 0.2, 0.2, inner_col, 0.8)
	return mi

func _add_crater_rock_ring(parent: Node3D, radius: float, count: int, col: Color, rise: float) -> void:
	var rock_mat := _make_std_mat(Color("#1e1a24").lerp(col, 0.22), 0.78, 0.15, col, 0.35)
	for i in range(count):
		var a := (float(i) / float(count)) * TAU + 0.2
		var rx := cos(a) * radius
		var rz := sin(a) * radius
		var sx := 0.36 + float(i % 3) * 0.16
		var sy := (0.65 + float(i % 2) * 0.48) * rise
		var mi := _add_box(parent, Vector3(sx, sy, sx * 0.85), Vector3(rx, sy * 0.32, rz), rock_mat, Vector3(0.42, -a, 0.22 if i % 2 == 0 else -0.22))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_std_mat(col: Color, rough: float = 0.65, metal: float = 0.15, emit_col: Color = Color.BLACK, emit_energy: float = 0.0, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	if tex != null: m.albedo_texture = tex
	if emit_energy > 0.0:
		m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_energy
	return m

# =========================================================================
# ZONE 3D BUILDER (MultiMesh GPU Batching + Rigged 3D Hub NPCs)
# =========================================================================
func _rebuild_zone_3d(zmap: Dictionary) -> void:
	for ch in zone_root.get_children(): ch.queue_free()
	for id in _npc_nodes.keys(): _npc_nodes[id].queue_free()
	_npc_nodes.clear()
	for id in _fellow_nodes.keys(): _fellow_nodes[id].queue_free()
	_fellow_nodes.clear()
	for id in _enemy_nodes.keys(): _enemy_nodes[id]["node"].queue_free()
	_enemy_nodes.clear()
	for id in _herb_nodes.keys(): _herb_nodes[id].queue_free()
	_herb_nodes.clear()
	_animated_landmarks.clear(); _chest_nodes.clear(); _vista_clouds.clear(); _vista_islands.clear()
	_water_mat = null; _grass_mat = null; _lava_mat = null

	var W: int = int(zmap["width"]); var H: int = int(zmap["height"])
	var tiles: Array = zmap["tiles"]
	var meta: Dictionary = zmap["meta"]
	var pal: String = meta["terrain_palette"]
	var theme: Dictionary = env_kit.get_theme(pal)
	var has_env_props: bool = zmap.has("env_props") and not (zmap["env_props"] as Dictionary).is_empty()
	var ground_tints := {"jade": "#3f7356", "blood": "#4a1b24", "void": "#2a1d42", "desert": "#8a6234", "snow": "#c5e2f5", "lava": "#4f2014", "thunder": "#2d1c4a", "swamp": "#244d3c", "star": "#1e2c59", "gold": "#8c7238"}
	var pal_tint := Color(ground_tints.get(pal, "#7a8a9c"))

	var buckets := {
		"floor": [], "grass": [], "snow": [], "swamp": [], "road": [], "bridge": [], "water": [], "lava": [],
		"wall_stone": [], "wall_bamboo": [], "wall_pagoda": [], "wall_obsidian": [], "wall_crimson": [], "wall_crystal": [], "wall_ice": [], "pillar": [],
	}
	var grass_tufts: Array = []

	for y in range(H):
		for x in range(W):
			var t: String = tiles[y][x]
			if t == "void": continue
			if t == "wall_cliff":
				buckets["floor"].append(Vector2(x, y))
				continue
			if t == "bridge":
				if pal in ["lava", "blood", "desert"]:
					buckets["lava"].append(Vector2(x, y))
				else:
					buckets["water"].append(Vector2(x, y))
				if not has_env_props:
					buckets["bridge"].append(Vector2(x, y))
			elif t in ["grass", "snow", "swamp", "road", "water", "lava"]:
				buckets[t].append(Vector2(x, y))
				if not has_env_props and t in ["grass", "swamp", "snow"]:
					var n := sin(float(x) * 0.52 + float(y) * 0.37) * cos(float(x) * 0.29 - float(y) * 0.61)
					if n > 0.24: grass_tufts.append(Vector2(x + 0.5, y + 0.5))
			elif buckets.has(t):
				buckets[t].append(Vector2(x, y)); buckets["grass" if (t == "wall_bamboo" and pal == "jade") else "floor"].append(Vector2(x, y))
			else:
				buckets["floor"].append(Vector2(x, y))

			if t == "lantern":
				var lt := _create_lantern_3d(theme["lantern_col"], GameState.graphics_quality == "high" and (x + y) % 2 == 0)
				lt.position = Vector3(x + 0.5, 0.0, y + 0.5); zone_root.add_child(lt)
			elif t == "forge":
				var caul := _instantiate_glb("prop_cauldron", 1.35)
				var fobj: Node3D = caul if caul != null else _create_forge_3d()
				fobj.position = Vector3(x + 0.5, 0.0, y + 0.5)
				var fl := OmniLight3D.new(); fl.light_color = Color("#ff6b2b"); fl.light_energy = 3.5; fl.omni_range = 13.0; fl.position.y = 2.0
				fobj.add_child(fl); zone_root.add_child(fobj)
			elif t == "shrine":
				var sh := _create_shrine_3d(); sh.position = Vector3(x + 0.5, 0.0, y + 0.5)
				zone_root.add_child(sh); _animated_landmarks.append(sh)
			elif t == "trade_stall":
				var mkt := _instantiate_glb("prop_market", 1.15)
				var st_node: Node3D = mkt if mkt != null else _create_stall_3d(Color(meta["moon_color"]))
				st_node.position = Vector3(x + 0.5, 0.0, y + 0.5); zone_root.add_child(st_node)
			elif t == "chest":
				var ch_node: Node3D = null
				if (x + y) % 2 == 0:
					ch_node = _spawn_fbx_scene("medieval_chest", 0.95, _make_std_mat(Color("#7a4a24"), 0.45, 0.45, Color("#ffd166"), 0.25))
				else:
					ch_node = _spawn_fbx_submesh("gold_chest", 0.92, _make_std_mat(Color("#d9a441"), 0.3, 0.72, Color("#ffd166"), 0.35))
				if ch_node == null:
					ch_node = _instantiate_glb("prop_chest", 1.15)
				if ch_node == null:
					ch_node = _create_chest_3d()
				ch_node.position = Vector3(x + 0.5, 0.0, y + 0.5)
				zone_root.add_child(ch_node); _chest_nodes["%d_%d" % [x, y]] = ch_node
			elif t == "altar":
				var ob := _create_sword_obelisk_3d(); ob.position = Vector3(x + 0.5, 0.0, y + 0.5); zone_root.add_child(ob)

	var flat := PlaneMesh.new(); flat.size = Vector2(1.0, 1.0)
	var splat_tex: ImageTexture = null
	if has_env_props:
		# 1-Draw-Call Continuous Sculpted 3D Terrain with Sunken Riverbeds & Smooth Organic Shorelines (ZERO square grid!)
		splat_tex = env_kit.build_sculpted_terrain(zone_root, zmap, theme, self)
		if not buckets["water"].is_empty():
			_water_mat = ShaderMaterial.new(); _water_mat.shader = _water_shader
			_water_mat.set_shader_parameter("u_splat_map", splat_tex)
			_water_mat.set_shader_parameter("u_map_size", float(W))
			_water_mat.set_shader_parameter("u_shallow", theme["water_shallow"])
			_water_mat.set_shader_parameter("u_deep", theme["water_deep"])
			_water_mat.set_shader_parameter("u_sky_reflect", theme.get("water_sky", Vector3(0.72, 0.86, 0.96)))
			_water_mat.set_shader_parameter("u_horizon_reflect", theme.get("water_horizon", Vector3(1.0, 0.86, 0.68)))
			_water_mat.set_shader_parameter("u_moon", Color(meta["moon_color"]))
			var wplane := PlaneMesh.new()
			wplane.size = Vector2(float(W), float(H))
			wplane.subdivide_width = 36
			wplane.subdivide_depth = 36
			var wmi := MeshInstance3D.new()
			wmi.mesh = wplane
			wmi.material_override = _water_mat
			wmi.position = Vector3(float(W) * 0.5, -0.11, float(H) * 0.5)
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone_root.add_child(wmi)
		if not buckets["lava"].is_empty():
			_lava_mat = _make_std_mat(Color.WHITE, 0.35, 0.05, Color("#ff4212"), 1.35, tex_bank.world_textures["lava"])
			_lava_mat.uv1_scale = Vector3(float(W) * 0.35, float(H) * 0.35, 1.0)
			var lplane := PlaneMesh.new(); lplane.size = Vector2(float(W), float(H))
			var lmi := MeshInstance3D.new(); lmi.mesh = lplane; lmi.material_override = _lava_mat
			lmi.position = Vector3(float(W) * 0.5, -0.14, float(H) * 0.5)
			lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone_root.add_child(lmi)
	else:
		_add_multimesh(buckets["floor"], flat, _make_std_mat(pal_tint, 0.8, 0.08, Color.BLACK, 0.0, tex_bank.world_textures["floor"]), 0.0, false)
		_add_multimesh(buckets["grass"], flat, _make_std_mat(Color("#8f8444") if pal == "gold" else Color.WHITE, 0.85, 0.05, Color.BLACK, 0.0, tex_bank.world_textures["grass"]), 0.01, false)
		_add_multimesh(buckets["snow"], flat, _make_std_mat(Color("#76a4c9"), 0.74, 0.05, Color.BLACK, 0.0, tex_bank.world_textures["snow"]), 0.01, false)
		_add_multimesh(buckets["swamp"], flat, _make_std_mat(Color.WHITE, 0.5, 0.15, Color.BLACK, 0.0, tex_bank.world_textures["swamp"]), 0.01, false)
		_add_multimesh(buckets["road"], flat, _make_std_mat(Color("#cfd8e3"), 0.72, 0.08, Color.BLACK, 0.0, tex_bank.world_textures["road"]), 0.02, false)
		var bridge_box := BoxMesh.new(); bridge_box.size = Vector3(1.0, 0.2, 1.0)
		_add_multimesh(buckets["bridge"], bridge_box, _make_std_mat(Color("#9c7852"), 0.72, 0.08, Color.BLACK, 0.0, tex_bank.world_textures["road"]), 0.05, true)
		if not buckets["water"].is_empty():
			_water_mat = ShaderMaterial.new(); _water_mat.shader = _water_shader
			_water_mat.set_shader_parameter("u_shallow", theme["water_shallow"])
			_water_mat.set_shader_parameter("u_deep", theme["water_deep"])
			_water_mat.set_shader_parameter("u_moon", Color(meta["moon_color"]))
			_add_multimesh(buckets["water"], flat, _water_mat, -0.05, false)
		if not buckets["lava"].is_empty():
			_lava_mat = _make_std_mat(Color.WHITE, 0.35, 0.05, Color("#ff4212"), 1.55, tex_bank.world_textures["lava"])
			_add_multimesh(buckets["lava"], flat, _lava_mat, -0.04, false)

	var max_grass := 120 if GameState.graphics_quality == "low" else (460 if GameState.graphics_quality == "medium" else 880)
	if not has_env_props and not grass_tufts.is_empty():
		var cnt := mini(grass_tufts.size(), max_grass)
		var g_mesh := QuadMesh.new(); g_mesh.size = Vector2(0.45, 0.52)
		_grass_mat = ShaderMaterial.new(); _grass_mat.shader = _grass_shader
		_grass_mat.set_shader_parameter("u_base_color", Color("#588aa8") if pal == "snow" else (Color("#102e22") if pal == "swamp" else (Color("#544519") if pal == "gold" else Color("#12301f"))))
		_grass_mat.set_shader_parameter("u_tip_color", Color("#a7d9f0") if pal == "snow" else (Color("#369c6d") if pal == "swamp" else (Color("#c9a64b") if pal == "gold" else Color("#3d7840"))))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = g_mesh; mm.instance_count = cnt
		for i in range(cnt):
			var gp: Vector2 = grass_tufts[(i * 7) % grass_tufts.size()]
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.0, float(i) * 1.1, 0.0)), Vector3(gp.x, 0.25, gp.y)))
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = _grass_mat; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone_root.add_child(mmi)

	var cast_sh := GameState.graphics_quality == "high"
	var w_stone := BoxMesh.new(); w_stone.size = Vector3(1.0, 2.8, 1.0)
	var w_tall := BoxMesh.new(); w_tall.size = Vector3(1.0, 3.2, 1.0)
	var w_crys := SphereMesh.new(); w_crys.radius = 0.72; w_crys.height = 2.6; w_crys.radial_segments = 4; w_crys.rings = 1
	var w_ice := CylinderMesh.new(); w_ice.top_radius = 0.04; w_ice.bottom_radius = 0.66; w_ice.height = 3.2; w_ice.radial_segments = 6
	var w_pil := CylinderMesh.new(); w_pil.top_radius = 0.36; w_pil.bottom_radius = 0.44; w_pil.height = 3.8; w_pil.radial_segments = 8
	var stone_mat := _make_std_mat(pal_tint.lightened(0.08), 0.78, 0.1, Color.BLACK, 0.0, tex_bank.world_textures["floor"])
	# Keep ~1,100 outer border walls lightweight on low/medium (GeForce 920M friendly); use FBX rocks/crystals on Ultra!
	if not (GameState.graphics_quality == "high" and _add_multimesh_fbx(buckets["wall_stone"], "stone_wall", 2.6, stone_mat, cast_sh)):
		_add_multimesh(buckets["wall_stone"], w_stone, stone_mat, 1.4, cast_sh)
	_add_multimesh(buckets["wall_pagoda"], w_tall, _make_std_mat(Color.WHITE, 0.6, 0.1, Color.BLACK, 0.0, tex_bank.world_textures["pagoda"]), 1.6, cast_sh)
	_add_multimesh(buckets["wall_obsidian"], w_tall, _make_std_mat(Color.WHITE, 0.55, 0.25, Color.BLACK, 0.0, tex_bank.world_textures["obsidian"]), 1.6, cast_sh)
	_add_multimesh(buckets["wall_crimson"], w_tall, _make_std_mat(Color.WHITE, 0.6, 0.12, Color("#590814"), 0.35, tex_bank.world_textures["crimson"]), 1.6, cast_sh)
	var crys_mat := _make_std_mat(Color("#c48aff"), 0.2, 0.45, Color("#7a2eff"), 1.05)
	if not (GameState.graphics_quality == "high" and _add_multimesh_fbx(buckets["wall_crystal"], "herb_amethyst", 2.9, crys_mat, cast_sh)):
		_add_multimesh(buckets["wall_crystal"], w_crys, crys_mat, 1.4, cast_sh)
	var ice_mat := _make_std_mat(Color("#8eeeff"), 0.18, 0.35, Color("#1e8fc4"), 0.6)
	if not (GameState.graphics_quality == "high" and _add_multimesh_fbx(buckets["wall_ice"], "herb_crystal", 3.1, ice_mat, cast_sh)):
		_add_multimesh(buckets["wall_ice"], w_ice, ice_mat, 1.6, cast_sh)
	var pil_mat := _make_std_mat(pal_tint.lightened(0.22), 0.72, 0.14, Color.BLACK, 0.0, tex_bank.world_textures["floor"])
	if not _add_multimesh_fbx(buckets["pillar"], "stone_pillar", 4.1, pil_mat, cast_sh):
		_add_multimesh(buckets["pillar"], w_pil, pil_mat, 1.9, cast_sh)
	if not has_env_props and not buckets["wall_bamboo"].is_empty():
		var tree_key: String = "tree_willow"
		var tree_col: Color = Color("#2e7d4f")
		var tree_emit: Color = Color.BLACK
		var tree_emit_e: float = 0.0
		if pal == "snow":
			tree_key = "tree_snow"; tree_col = Color("#8ed6f2")
		elif pal == "lava" or pal == "blood":
			tree_key = "tree_dead"; tree_col = Color("#542422"); tree_emit = Color("#ff4518"); tree_emit_e = 0.18
		elif pal == "swamp":
			tree_key = "tree_swamp"; tree_col = Color("#2b5944")
		elif pal == "thunder" or pal == "void" or pal == "star":
			tree_key = "tree_alien"; tree_col = Color("#4a3a78"); tree_emit = Color("#8f5cff"); tree_emit_e = 0.25
		elif pal == "gold" or pal == "desert":
			tree_key = "tree_oak"; tree_col = Color("#9e7d34")
		var tree_mat := _make_std_mat(tree_col, 0.78, 0.06, tree_emit, tree_emit_e)
		if not _add_multimesh_fbx(buckets["wall_bamboo"], tree_key, 4.9, tree_mat, cast_sh):
			var b_stem := CylinderMesh.new(); b_stem.top_radius = 0.14; b_stem.bottom_radius = 0.18; b_stem.height = 4.6; b_stem.radial_segments = 6
			var b_top := CylinderMesh.new(); b_top.top_radius = 0.04; b_top.bottom_radius = 0.95; b_top.height = 1.85; b_top.radial_segments = 6
			_add_multimesh(buckets["wall_bamboo"], b_stem, _make_std_mat(Color.WHITE, 0.75, 0.05, Color.BLACK, 0.0, tex_bank.world_textures["bamboo"]), 2.3, cast_sh)
			_add_multimesh(buckets["wall_bamboo"], b_top, _make_std_mat(Color("#9be0ff") if pal == "snow" else Color("#266b41"), 0.85, 0.05), 4.6, false)

	# Reusable XianxiaEnvKit: Sculpted Cliff Perimeter, Balustrades, Riverbanks, Arched Bridges, Multi-Species Hot-Swap Trees/Flora & Pavilions!
	if has_env_props:
		env_kit.decorate_zone_3d(zone_root, zmap, self, _grass_shader)

	# Grand Multi-Tiered Xianxia Mountain Gates & Watchtowers — dynamic per-zone layout from world_generator!
	var env_props: Dictionary = zmap.get("env_props", {})
	var gate_list: Array = env_props.get("gates", [])
	if gate_list.is_empty():
		var gate: Node3D = _custom_glb_roots["landmark"].duplicate() if _custom_glb_roots.has("landmark") else env_kit.build_grand_pagoda_gate(theme, self)
		gate.position = Vector3(float(W) * 0.5 + 0.5, 0.0, float(H) * 0.28)
		zone_root.add_child(gate)
	else:
		for gi in range(gate_list.size()):
			var gd: Dictionary = gate_list[gi]
			var gsc: float = float(gd.get("s", 1.0))
			var gnode: Node3D = (_custom_glb_roots["landmark"].duplicate() if (gi == 0 and _custom_glb_roots.has("landmark")) else env_kit.build_grand_pagoda_gate(theme, self, gsc))
			gnode.position = Vector3(float(gd["x"]), 0.0, float(gd["y"]))
			gnode.rotation.y = float(gd.get("rot", 0.0))
			zone_root.add_child(gnode)

	var wt_list: Array = env_props.get("watchtowers", [])
	for wt in wt_list:
		var tw := env_kit.build_watchtower_pavilion(theme, self)
		tw.position = Vector3(float(wt["x"]), 0.0, float(wt["y"]))
		zone_root.add_child(tw)

	if not bool(meta["is_safe_hub"]):
		for c in zmap.get("camps", []):
			var tot: Node3D = _spawn_fbx_submesh("fireplace", 1.1, _make_std_mat(Color("#5c4438"), 0.8, 0.1, Color("#ff6b2b"), 0.45))
			if tot != null:
				var fl := OmniLight3D.new(); fl.light_color = Color("#ff7b29"); fl.light_energy = 2.4; fl.omni_range = 10.5; fl.position.y = 1.3
				tot.add_child(fl)
				var bp := _spawn_fbx_submesh("bone_pile", 1.0, _make_std_mat(Color("#d8ccb8"), 0.75, 0.05))
				if bp != null:
					bp.position = Vector3(1.8, 0.0, 0.9); tot.add_child(bp)
			else:
				var bf := _instantiate_glb("prop_bonfire", 1.35)
				tot = bf if bf != null else _create_camp_totem_3d(Color(meta["moon_color"]))
			tot.position = Vector3(float(c["x"]), 0.0, float(c["y"])); zone_root.add_child(tot)

	# Monumental Xianxia Star-Gate Portals ("Tinh Môn") facing incoming stone avenues!
	for pt in zmap.get("portals", []):
		var pg := env_kit.build_monumental_portal(Color(pt["color"]), theme, self)
		pg.position = Vector3(float(pt["x"]), 0.0, float(pt["y"]))
		pg.rotation.y = float(pt.get("rot", 0.0))
		zone_root.add_child(pg); _animated_landmarks.append(pg)

	_build_vista_ring(float(W) * 0.5, float(H) * 0.5, Color(meta["cloud_color"]), Color(meta["moon_color"]), float(maxi(W, H)) * 0.5)

	# Hub NPCs: All 7 Unique NPCs rendered with their dedicated Codex 8-Dir Banana 2.5D / Puppet / 3D Cel-Shaded Rigs!
	for npc in zmap.get("npcs", []):
		var role: String = str(npc["role"])
		var npc_id := "npc_" + role
		var nnode: Node3D = create_cultivator_visual(npc_id, Color(npc["color"]), {}, 1.04, false)
		var halo := _make_hd_vfx_disc(2.05, "formation", Color(npc["color"]), 0.78, 1.15, 0.9)
		halo.position.y = 0.05
		nnode.add_child(halo)
		if nnode is RiggedCharController:
			nnode.rotation.y = atan2(float(zmap["spawn_x"]) - float(npc["x"]), float(zmap["spawn_y"]) - float(npc["y"]))
		nnode.position = Vector3(float(npc["x"]), 0.0, float(npc["y"]))
		nnode.set_meta("world_yaw", atan2(float(zmap["spawn_x"]) - float(npc["x"]), float(zmap["spawn_y"]) - float(npc["y"])))
		entity_root.add_child(nnode)
		_npc_nodes[npc["id"]] = nnode

	_current_zone_id = zmap["id"]

func _add_multimesh(coords: Array, mesh: Mesh, mat: Material, y_pos: float, cast_shadow: bool) -> void:
	if coords.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = coords.size()
	for i in range(coords.size()):
		var c: Vector2 = coords[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, y_pos, c.y + 0.5)))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_root.add_child(mmi)

func _build_vista_ring(cx: float, cz: float, cloud_col: Color, moon_col: Color, half_extent: float = 62.0) -> void:
	var isl_cnt := 4 if GameState.graphics_quality == "low" else 8
	var rock_mat := _make_std_mat(Color("#2a354d"), 0.85, 0.08)
	var cap_mat := _make_std_mat(Color("#32664a"), 0.85, 0.05)
	var rock_keys := ["tall_rock_2"] if GameState.graphics_quality == "low" else ["tall_rock_1", "tall_rock_2", "tall_rock_3"]
	for i in range(isl_cnt):
		var a := (float(i) / float(isl_cnt)) * TAU
		var dist := half_extent + 18.0 + float(i % 3) * 14.0
		var base_y := 11.0 + float(i % 4) * 5.0
		var isl := Node3D.new()
		var rkey: String = rock_keys[i % rock_keys.size()]
		var spire := _spawn_fbx_scene(rkey, 12.0, rock_mat)
		if spire != null:
			spire.position.y = -4.0; isl.add_child(spire)
		else:
			_add_cyl(isl, 5.5, 0.4, 12.0, Vector3(0, -6.0, 0), rock_mat, 6)
			_add_cyl(isl, 5.2, 5.6, 1.6, Vector3(0, 0.8, 0), cap_mat, 6)
		isl.position = Vector3(cx + cos(a) * dist, base_y, cz + sin(a) * dist)
		zone_root.add_child(isl)
		_vista_islands.append({"node": isl, "base_y": base_y, "phase": float(i)})

	var cl_cnt := 6 if GameState.graphics_quality == "low" else 14
	var cl_mat := _make_std_mat(cloud_col, 0.9, 0.0, moon_col, 0.15)
	cl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cl_mat.albedo_color.a = 0.35
	for i in range(cl_cnt):
		var a := (float(i) / float(cl_cnt)) * TAU
		var dist := half_extent + 10.0 + float(i % 3) * 12.0
		var cl := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 6.0; sm.height = 2.6; sm.radial_segments = 8; sm.rings = 4
		cl.mesh = sm; cl.material_override = cl_mat
		cl.position = Vector3(cx + cos(a) * dist, -3.5 + float(i % 3) * 2.2, cz + sin(a) * dist)
		zone_root.add_child(cl)
		_vista_clouds.append({"node": cl, "angle": a, "dist": dist, "speed": 0.016 + float(i % 3) * 0.008})

# =========================================================================
# PROCEDURAL 3D MESH BUILDERS
# =========================================================================
func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation = rot
	parent.add_child(mi); return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos
	parent.add_child(mi); return mi

func _create_lantern_3d(col: Color, with_light: bool) -> Node3D:
	var custom := env_kit.instantiate_custom_slot("lantern", 3.3, self) if env_kit != null else null
	if custom != null:
		if with_light:
			var ptc := OmniLight3D.new(); ptc.light_color = col; ptc.light_energy = 1.6; ptc.omni_range = 9.5; ptc.position.y = 2.7
			custom.add_child(ptc)
		return custom
	var g := Node3D.new()
	var stone := _make_std_mat(Color("#66768a"), 0.7)
	var wood := _make_std_mat(Color("#592b1e"), 0.72)
	var roof := _make_std_mat(Color("#1d3557"), 0.48, 0.28)
	var gold := _make_std_mat(Color("#ffd166"), 0.3, 0.75, Color("#ffd166"), 0.3)
	_add_box(g, Vector3(0.46, 0.26, 0.46), Vector3(0, 0.13, 0), stone)
	_add_cyl(g, 0.08, 0.12, 2.55, Vector3(0, 1.48, 0), wood, 6)
	_add_box(g, Vector3(0.48, 0.10, 0.48), Vector3(0, 2.72, 0), gold)
	_add_box(g, Vector3(0.40, 0.56, 0.40), Vector3(0, 3.04, 0), _make_std_mat(col, 0.2, 0.1, col, 2.1))
	_add_cyl(g, 0.05, 0.54, 0.38, Vector3(0, 3.48, 0), roof, 4)
	_add_cyl(g, 0.03, 0.12, 0.24, Vector3(0, 3.74, 0), gold, 6)
	if with_light:
		var pt := OmniLight3D.new(); pt.light_color = col; pt.light_energy = 1.6; pt.omni_range = 9.5; pt.position.y = 3.04
		g.add_child(pt)
	return g

func _create_forge_3d() -> Node3D:
	var g := Node3D.new()
	_add_cyl(g, 0.95, 0.72, 1.35, Vector3(0, 0.68, 0), _make_std_mat(Color("#2e2629"), 0.45, 0.75))
	_add_cyl(g, 0.75, 0.75, 0.22, Vector3(0, 1.36, 0), _make_std_mat(Color("#ff6b2b"), 0.2, 0.1, Color("#ff5400"), 2.4))
	return g

func _create_shrine_3d() -> Node3D:
	var g := Node3D.new()
	var base := _spawn_fbx_submesh("stone_boulder", 0.95, _make_std_mat(Color("#6c7d96"), 0.65, 0.2))
	if base != null: g.add_child(base)
	else: _add_cyl(g, 1.4, 1.8, 0.45, Vector3(0, 0.22, 0), _make_std_mat(Color("#6c7d96"), 0.6, 0.2))
	var cry := _spawn_fbx_submesh("crystal_azurite", 1.55, _make_std_mat(Color("#64eeff"), 0.15, 0.35, Color("#4de8ff"), 1.25))
	if cry != null:
		cry.position = Vector3(0, 1.35, 0); cry.name = "spin_crystal"; g.add_child(cry)
	else:
		var fb := _add_cyl(g, 0.02, 0.45, 1.25, Vector3(0, 1.85, 0), _make_std_mat(Color("#64eeff"), 0.15, 0.3, Color("#4de8ff"), 2.1), 4)
		fb.name = "spin_crystal"
	return g

func _create_stall_3d(accent: Color) -> Node3D:
	var g := Node3D.new()
	_add_box(g, Vector3(2.2, 0.9, 1.2), Vector3(0, 0.45, 0), _make_std_mat(Color("#5c3a24"), 0.8))
	_add_box(g, Vector3(2.6, 0.22, 1.6), Vector3(0, 2.35, 0), _make_std_mat(accent, 0.65, 0.1, accent, 0.3))
	return g

func _create_chest_3d() -> Node3D:
	var g := Node3D.new()
	_add_box(g, Vector3(0.95, 0.62, 0.65), Vector3(0, 0.31, 0), _make_std_mat(Color("#7a4424"), 0.6, 0.35))
	_add_box(g, Vector3(0.99, 0.12, 0.69), Vector3(0, 0.56, 0), _make_std_mat(Color("#ffd166"), 0.3, 0.8, Color("#ffd166"), 0.6))
	return g

func _create_sword_obelisk_3d() -> Node3D:
	var g := Node3D.new()
	_add_cyl(g, 1.8, 2.3, 0.5, Vector3(0, 0.25, 0), _make_std_mat(Color("#38202c"), 0.7))
	var sw := _spawn_fbx_submesh("aegis_sword", 5.6, _make_std_mat(Color("#ffd166"), 0.18, 0.85, Color("#ff3864"), 1.8))
	if sw != null:
		sw.position.y = 0.4; g.add_child(sw)
		var gs := _spawn_fbx_submesh("ghost_stone", 1.7, _make_std_mat(Color("#3b2838"), 0.75, 0.15, Color("#ff2a54"), 0.35))
		if gs != null:
			gs.position = Vector3(-1.8, 0.0, 0.6); g.add_child(gs)
		var bp := _spawn_fbx_submesh("bone_pile", 1.2, _make_std_mat(Color("#d8ccb8"), 0.75, 0.05))
		if bp != null:
			bp.position = Vector3(1.9, 0.0, -0.4); g.add_child(bp)
	else:
		_add_box(g, Vector3(0.62, 5.2, 0.2), Vector3(0, 3.0, 0), _make_std_mat(Color("#ff3864"), 0.2, 0.7, Color("#ff2a54"), 1.6))
		_add_box(g, Vector3(1.9, 0.28, 0.36), Vector3(0, 4.4, 0), _make_std_mat(Color("#ffd166"), 0.25, 0.8))
	return g

func _create_pagoda_gate_3d() -> Node3D:
	var g := Node3D.new()
	var red := _make_std_mat(Color("#8c1c28"), 0.55, 0.2)
	var roof := _make_std_mat(Color("#1f2e4d"), 0.45, 0.35)
	var gold := _make_std_mat(Color("#ffd166"), 0.3, 0.8, Color("#ffd166"), 0.35)
	_add_cyl(g, 0.35, 0.42, 6.2, Vector3(-3.2, 3.1, 0), red)
	_add_cyl(g, 0.35, 0.42, 6.2, Vector3(3.2, 3.1, 0), red)
	_add_box(g, Vector3(8.2, 0.55, 1.2), Vector3(0, 5.4, 0), gold)
	_add_box(g, Vector3(9.4, 0.75, 2.4), Vector3(0, 6.4, 0), roof)
	_add_box(g, Vector3(6.8, 0.65, 1.8), Vector3(0, 7.4, 0), roof)
	return g

func _create_watchtower_3d() -> Node3D:
	var g := Node3D.new()
	_add_box(g, Vector3(2.8, 5.2, 2.8), Vector3(0, 2.6, 0), _make_std_mat(Color("#546078"), 0.75))
	_add_cyl(g, 0.2, 2.9, 2.2, Vector3(0, 6.2, 0), _make_std_mat(Color("#243354"), 0.5, 0.25), 4)
	return g

func _create_camp_totem_3d(col: Color) -> Node3D:
	var g := Node3D.new()
	_add_cyl(g, 0.22, 0.3, 2.6, Vector3(0, 1.3, 0), _make_std_mat(Color("#3b2c2a"), 0.8))
	_add_cyl(g, 0.02, 0.36, 0.8, Vector3(0, 2.95, 0), _make_std_mat(col, 0.2, 0.2, col, 2.0), 4)
	return g

func _create_portal_gate_3d(col: Color) -> Node3D:
	var g := Node3D.new()
	var mat := _make_std_mat(col, 0.2, 0.45, col, 2.2)
	var pmesh := _spawn_fbx_submesh("portal_uranium" if col.b > col.r else "portal_ruby", 3.7, mat)
	if pmesh != null:
		g.add_child(pmesh)
	else:
		_add_cyl(g, 0.22, 0.26, 3.4, Vector3(-1.4, 1.7, 0), mat)
		_add_cyl(g, 0.22, 0.26, 3.4, Vector3(1.4, 1.7, 0), mat)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 1.05; tm.outer_radius = 1.38
	ring.mesh = tm; ring.material_override = mat; ring.position = Vector3(0, 1.85, 0); ring.rotation.x = PI * 0.5
	ring.name = "spin_ring"; g.add_child(ring)
	return g

func _create_mount_3d(mount_id: String) -> Node3D:
	var g := Node3D.new()
	if mount_id == "ngu_kiem":
		var sw := _spawn_fbx_submesh("aegis_sword", 3.6, _make_std_mat(Color("#fff3c4"), 0.18, 0.82, Color("#ffd166"), 1.9), Vector3(90.0, 0.0, 0.0))
		if sw != null:
			sw.position = Vector3(0.0, 0.82, 0.0); g.add_child(sw)
		else:
			_add_box(g, Vector3(0.65, 0.12, 3.6), Vector3(0, 0.85, 0.2), _make_std_mat(Color("#fff3c4"), 0.2, 0.75, Color("#ffae42"), 1.8))
			_add_box(g, Vector3(1.55, 0.22, 0.24), Vector3(0, 0.88, -1.55), _make_std_mat(Color("#d99b26"), 0.3, 0.85))
		var halo := _make_hd_vfx_disc(2.6, "formation", Color("#ffd166"), 0.75, 2.2, 2.0)
		halo.position.y = 0.78; g.add_child(halo)
		return g
	if (mount_id == "bach_ho" or mount_id == "hoa_ky_lan"):
		var deer_col := Color("#4de8ff") if mount_id == "bach_ho" else Color("#ff6b35")
		var deer := _spawn_fbx_scene("realistic_deer", 2.15, null, deer_col)
		if deer != null:
			g.add_child(deer)
			var halo := _make_hd_vfx_disc(2.5, "formation", deer_col, 0.65, 2.0, 1.4)
			halo.position.y = 0.08; g.add_child(halo)
			return g
	if mount_id == "kim_long":
		var gold := _make_std_mat(Color("#ffd166"), 0.25, 0.82, Color("#e69b19"), 1.2)
		for i in range(8):
			var r := 0.52 if i == 0 else maxf(0.18, 0.46 - float(i) * 0.04)
			_add_box(g, Vector3(r * 1.4, r, r * 1.6), Vector3(0, 1.05, 1.2 - float(i) * 0.58), gold)
		return g
	var pals := {"linh_ma": [Color("#e6f0fa"), Color("#5cebff")], "bach_ho": [Color("#d8f3ff"), Color("#4de8ff")], "hoa_ky_lan": [Color("#7d1e17"), Color("#ff6b35")], "cuu_vi_ho": [Color("#f0e6ff"), Color("#d28aff")]}
	var p: Array = pals.get(mount_id, pals["linh_ma"])
	var bmat := _make_std_mat(p[0], 0.55, 0.2); var mmat := _make_std_mat(p[1], 0.35, 0.25, p[1], 1.3)
	_add_box(g, Vector3(0.86, 0.68, 1.85), Vector3(0, 0.85, 0), bmat)
	_add_box(g, Vector3(0.48, 0.48, 0.75), Vector3(0, 1.52, 1.1), bmat)
	_add_box(g, Vector3(0.22, 0.45, 0.85), Vector3(0, 1.42, 0.62), mmat)
	for lp in [Vector3(-0.32, 0.36, 0.65), Vector3(0.32, 0.36, 0.65), Vector3(-0.32, 0.36, -0.65), Vector3(0.32, 0.36, -0.65)]:
		_add_box(g, Vector3(0.2, 0.72, 0.22), lp, bmat)
	return g

func _create_dharma_avatar_3d(avatar_id: String) -> Node3D:
	var g := Node3D.new()
	var col := Color(XianxiaData.DHARMA_AVATARS.get(avatar_id, XianxiaData.DHARMA_AVATARS["kiem_tien"])["color"])
	var mat := _make_std_mat(col, 0.18, 0.55, col, 2.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color.a = 0.62
	var knight := _spawn_fbx_scene("black_knight", 5.5, mat)
	if knight != null:
		knight.position = Vector3(0.0, 0.8, -1.35)
		g.add_child(knight)
	else:
		_add_box(g, Vector3(1.9, 2.8, 1.1), Vector3(0, 3.2, -1.2), mat)
		_add_box(g, Vector3(0.95, 0.95, 0.95), Vector3(0, 5.1, -1.2), mat)
		_add_box(g, Vector3(0.55, 2.2, 0.55), Vector3(-1.45, 3.3, -1.0), mat, Vector3(0, 0, 0.3))
		_add_box(g, Vector3(0.55, 2.2, 0.55), Vector3(1.45, 3.3, -1.0), mat, Vector3(0, 0, -0.3))
	var ring := _make_hd_vfx_disc(5.4, "formation", col, 0.92, 2.8, 1.4)
	ring.position = Vector3(0, 3.8, -1.85); ring.rotation.x = PI * 0.5
	g.add_child(ring)
	return g

func _create_pet_3d(pet_id: String) -> Node3D:
	var g := Node3D.new()
	var col := Color(XianxiaData.PETS.get(pet_id, XianxiaData.PETS["kiem_linh"])["color"])
	var mat := _make_std_mat(col, 0.22, 0.45, col, 2.0)
	if pet_id == "kiem_linh":
		var sw := _spawn_fbx_submesh("aegis_sword", 1.2, mat)
		if sw != null: g.add_child(sw); return g
		_add_box(g, Vector3(0.14, 0.95, 0.06), Vector3.ZERO, mat, Vector3(0, 0, 0.2))
		_add_box(g, Vector3(0.4, 0.08, 0.12), Vector3(0, -0.35, 0), _make_std_mat(Color("#ffd166"), 0.3, 0.8))
	elif pet_id == "bang_ho_pet":
		var fx := _instantiate_glb("mob_fox", 0.65, "#4de8ff")
		if fx != null: g.add_child(fx); return g
	elif pet_id == "loi_long_pet":
		var fr := _instantiate_glb("mob_frog", 0.65, "#d28aff")
		if fr != null: g.add_child(fr); return g
	elif pet_id == "hoa_phuong_pet":
		var dr := _spawn_fbx_scene("realistic_deer", 0.92, null, col)
		if dr != null: g.add_child(dr); return g
	elif pet_id == "co_tinh_pet":
		var cr := _spawn_fbx_submesh("herb_ruby", 0.85, mat)
		if cr != null: g.add_child(cr); return g
	elif pet_id == "hon_anh_pet":
		var cv := _spawn_fbx_submesh("mob_creature", 0.9, mat)
		if cv != null: g.add_child(cv); return g
	_add_box(g, Vector3(0.44, 0.44, 0.48), Vector3.ZERO, mat)
	_add_box(g, Vector3(0.7, 0.12, 0.24), Vector3(0, 0.06, 0), _make_std_mat(Color("#fff8db"), 0.2, 0.2, col, 1.4))
	return g

func _create_enemy_3d(e: Dictionary) -> Node3D:
	var arch: String = e["archetype"]
	var is_boss := bool(e["is_boss"])
	var is_elite := bool(e["is_elite"])
	var el_col := Color(XianxiaData.ELEMENTS[e["element"]]["color"])

	if _custom_glb_roots.has("boss") and is_boss: return _custom_glb_roots["boss"].duplicate()
	if _custom_glb_roots.has("monster") and not is_boss: return _custom_glb_roots["monster"].duplicate()

	var glb_map := {"yeu_lang": ["mob_wolf", 1.12, "#7d2038"], "yeu_ho": ["mob_fox", 1.08, "#d28aff"], "doc_thiem": ["mob_frog", 1.25, "#75f050"], "boss_co_yeu_hoang": ["mob_snake", 2.35, "#45f0a2"]}
	if glb_map.has(arch):
		var m: Array = glb_map[arch]
		var inst := _instantiate_glb(m[0], float(m[1]) * (1.25 if is_elite else 1.0), m[2])
		if inst != null:
			var ring := _make_hd_vfx_disc(float(e["radius"]) * 2.2, "formation", el_col, 0.58, 1.8, 1.1)
			ring.position.y = 0.04; inst.add_child(ring)
			return inst

	# All 12 non-boss monsters & Golem Boss upgraded to sculpted 3D FBX static meshes (920M poly-budgeted: heavy 39k mob_monster reserved for Elites/Bosses/Ultra!)
	var use_heavy_mob := is_elite or is_boss or GameState.graphics_quality == "high"
	var fbx_enemy_map := {
		"kiem_khoi": ["mob_golem", 2.15, Vector3.ZERO],
		"bang_cu_nhan": ["mob_golem", 2.75, Vector3.ZERO],
		"hu_khong_ky": ["mob_golem", 2.4, Vector3.ZERO],
		"hoa_ma": ["mob_creature", 2.05, Vector3.ZERO],
		"hoa_phuong": ["mob_creature", 2.25, Vector3.ZERO],
		"loi_anh": ["mob_creature", 2.0, Vector3.ZERO],
		"cuong_thi": ["mob_monster" if use_heavy_mob else "mob_golem", 2.05, Vector3(-90.0, 0.0, 0.0) if use_heavy_mob else Vector3.ZERO],
		"huyet_tu": ["mob_monster" if use_heavy_mob else "mob_golem", 2.1, Vector3(-90.0, 0.0, 0.0) if use_heavy_mob else Vector3.ZERO],
		"han_linh": ["mob_monster" if use_heavy_mob else "mob_golem", 2.05, Vector3(-90.0, 0.0, 0.0) if use_heavy_mob else Vector3.ZERO],
		"boss_co_than_ma_tuong": ["mob_golem", 4.15, Vector3.ZERO],
	}
	if fbx_enemy_map.has(arch):
		var fm: Array = fbx_enemy_map[arch]
		var fkey: String = str(fm[0])
		var mh: float = float(fm[1]) * (1.28 if is_elite and not is_boss else 1.0)
		var mrot: Vector3 = fm[2]
		var emat := _make_std_mat(Color("#1f1829").lerp(el_col, 0.42), 0.42, 0.45, el_col, 0.85 if is_boss else 0.42)
		var minst := _spawn_fbx_submesh(fkey, mh, emat, mrot)
		if minst != null:
			var ring := _make_hd_vfx_disc(float(e["radius"]) * (2.6 if is_boss else 2.2), "formation", el_col, 0.82 if is_boss else 0.58, 2.4 if is_boss else 1.8, 1.1)
			ring.position.y = 0.05; minst.add_child(ring)
			return minst

	# Humanoid Bosses use colossal 1.85x Codex 8-Dir Banana 2.5D / 3D Cel-Shaded Cultivator visuals!
	if is_boss:
		var boss_sect_map := {
			"boss_dang_hoa_nguyen": "luyen_hon", "boss_du_hon_thong_linh": "luyen_hon",
			"boss_co_than_ma_tuong": "co_than", "boss_hong_diep": "tuyet_vuc",
			"boss_chu_tuoc_thanh_ton": "chu_tuoc", "boss_loi_tien_dien_chu": "cam_che",
			"boss_la_thien_loi_ton": "cam_che", "boss_thai_co_kiem_de": "kiem_ton",
			"boss_hu_khong_thien_su": "tuyet_vuc", "boss_thien_dao_y_chi": "cam_che",
		}
		var bsid: String = boss_sect_map.get(arch, "co_than")
		var bapp := XianxiaData.create_default_appearance(bsid)
		bapp["robe_color"] = "#240c2b"
		bapp["scarf_color"] = XianxiaData.ELEMENTS[e["element"]]["color"]
		bapp["trim_color"] = "#ffd166"
		var bvis := create_cultivator_visual(bsid, el_col, bapp, 1.85, false)
		var bhalo := _make_hd_vfx_disc(3.6, "formation", el_col, 0.88, 1.35, 1.2)
		bhalo.position.y = 0.06; bvis.add_child(bhalo)
		return bvis

	var g := Node3D.new()
	var sc_val := 2.25 if is_boss else (1.3 if is_elite else 1.0)
	var body_mat := _make_std_mat(Color("#241b30").lerp(el_col, 0.38), 0.5, 0.25, el_col, 0.65 if is_boss else 0.28)
	var eye_mat := _make_std_mat(Color("#ffffff"), 0.1, 0.1, el_col, 2.8)
	_add_box(g, Vector3(0.75 * sc_val, 1.15 * sc_val, 0.55 * sc_val), Vector3(0, 0.9 * sc_val, 0), body_mat)
	_add_box(g, Vector3(0.52 * sc_val, 0.52 * sc_val, 0.52 * sc_val), Vector3(0, 1.75 * sc_val, 0), body_mat)
	_add_box(g, Vector3(0.12 * sc_val, 0.08 * sc_val, 0.08 * sc_val), Vector3(-0.12 * sc_val, 1.78 * sc_val, 0.26 * sc_val), eye_mat)
	_add_box(g, Vector3(0.12 * sc_val, 0.08 * sc_val, 0.08 * sc_val), Vector3(0.12 * sc_val, 1.78 * sc_val, 0.26 * sc_val), eye_mat)
	var ring := _make_hd_vfx_disc(float(e["radius"]) * 2.2, "formation", el_col, 0.55, 1.8, 0.8)
	ring.position.y = 0.04; g.add_child(ring)
	return g

# =========================================================================
# PER-FRAME RENDER SYNC
# =========================================================================
func sync_frame(dt: float) -> void:
	_fps_frames += 1; _fps_accum += maxf(0.001, dt)
	if _fps_accum >= 0.5:
		current_fps = mini(144, int(round(float(_fps_frames) / _fps_accum)))
		_fps_frames = 0; _fps_accum = 0.0

	var zmap: Dictionary = GameState.zmap
	if GameState.char_mode_dirty:
		GameState.char_mode_dirty = false
		_player_rig_sect = ""
		_player_active_mode = ""
		for d in [_fellow_nodes, _remote_nodes, _enemy_nodes]:
			for k in d.keys():
				var entry = d[k]
				if entry is Dictionary and entry.has("node"):
					entry["node"].queue_free()
				elif entry is Node:
					entry.queue_free()
			d.clear()
		GameState.world_dirty = true
	if _current_zone_id != str(zmap["id"]) or GameState.world_dirty:
		_rebuild_zone_3d(zmap)
		GameState.world_dirty = false

	var t := GameState.time_elapsed
	var p: Dictionary = GameState.player
	_apply_sky_and_lighting(zmap, p)

	if _water_mat != null:
		_water_mat.set_shader_parameter("u_rain_amp", 1.0 if (bool(GameState.tribulation["active"]) or zmap["meta"]["terrain_palette"] == "thunder") else 0.2)
	if _lava_mat != null:
		_lava_mat.emission_energy_multiplier = 1.35 + sin(t * 3.8) * 0.3
	for cl in _vista_clouds:
		var a := float(cl["angle"]) + t * float(cl["speed"]); var d := float(cl["dist"])
		cl["node"].position.x = float(zmap["width"]) * 0.5 + cos(a) * d
		cl["node"].position.z = float(zmap["height"]) * 0.5 + sin(a) * d
	for isl in _vista_islands:
		isl["node"].position.y = float(isl["base_y"]) + sin(t * 0.8 + float(isl["phase"])) * 0.9
	for lm in _animated_landmarks:
		var cry: Node3D = lm.get_node_or_null("spin_crystal") as Node3D
		if cry != null: cry.rotation.y = t * 1.6; cry.position.y = 1.85 + sin(t * 2.5) * 0.22
		var ring: Node3D = lm.get_node_or_null("spin_ring") as Node3D
		if ring != null: ring.rotation.z = t * 1.9
	for key in _chest_nodes.keys():
		var parts: PackedStringArray = key.split("_")
		_chest_nodes[key].visible = zmap["tiles"][int(parts[1])][int(parts[0])] == "chest"

	var px: float = float(p["x"]); var py: float = float(p["y"])
	var pal: String = zmap["meta"]["terrain_palette"]
	var w_col := Color("#99f3ff") if pal == "snow" else (Color("#ff6b35") if pal == "lava" else (Color("#d28aff") if (pal == "thunder" or bool(GameState.tribulation["active"])) else Color("#ffe9ad")))
	for wp in _weather_particles:
		wp["y"] = float(wp["y"]) - float(wp["spd"]) * dt
		if float(wp["y"]) < 0.2: wp["y"] = 13.5
		var sp: Sprite3D = wp["node"]
		sp.position = Vector3(px + float(wp["ox"]) + sin(t + float(wp["ox"])) * 0.6, float(wp["y"]), py + float(wp["oz"]))
		sp.modulate = Color(w_col.r, w_col.g, w_col.b, 0.45)

	var shake_x := (randf() - 0.5) * 0.24 * GameState.shake_intensity if GameState.shake_time > 0.0 else 0.0
	var shake_y := (randf() - 0.5) * 0.18 * GameState.shake_intensity if GameState.shake_time > 0.0 else 0.0
	if GameState.camera_mode == "3d_fp":
		var dist := 17.5 * GameState.cam_zoom; var height := 15.2 * GameState.cam_zoom
		camera.position = Vector3(GameState.cam_x + sin(GameState.cam_orbit_angle) * dist + shake_x, height + shake_y, GameState.cam_y + cos(GameState.cam_orbit_angle) * dist)
		camera.look_at(Vector3(GameState.cam_x, 1.15, GameState.cam_y), Vector3.UP)
	else:
		# Smooth 360° Over-the-Shoulder Mouse-Follow Camera (with mouse pitch & zoom!)
		var behind := float(p["yaw"]) + PI
		var dist := 9.8 * GameState.cam_zoom
		var pitch := GameState.cam_pitch
		var horiz := cos(pitch) * dist
		var cam_h := clampf(2.4 + sin(pitch) * dist, 1.8, 12.0)
		camera.position = Vector3(GameState.cam_x + cos(behind) * horiz + shake_x, cam_h + shake_y, GameState.cam_y + sin(behind) * horiz)
		camera.look_at(Vector3(GameState.cam_x + cos(float(p["yaw"])) * 5.2, 1.65, GameState.cam_y + sin(float(p["yaw"])) * 5.2), Vector3.UP)

	_sync_player_visuals(p, t, dt)
	_sync_entities(zmap, p, t, dt)
	_sync_vfx(t)

func _apply_sky_and_lighting(zmap: Dictionary, p: Dictionary) -> void:
	var m: Dictionary = zmap["meta"]
	var top_c := Color(float(m["sky_top"][0]) / 255.0, float(m["sky_top"][1]) / 255.0, float(m["sky_top"][2]) / 255.0)
	var hor_c := Color(float(m["sky_horizon"][0]) / 255.0, float(m["sky_horizon"][1]) / 255.0, float(m["sky_horizon"][2]) / 255.0)
	var fog_c := Color(float(m["fog_color"][0]) / 255.0, float(m["fog_color"][1]) / 255.0, float(m["fog_color"][2]) / 255.0)
	var dir_col := Color("#ffe3b8"); var dir_int := 1.48; var amb_int := 0.22

	match GameState.time_of_day:
		"dawn": dir_col = Color("#ffd59e"); dir_int = 1.54; amb_int = 0.23; top_c = top_c.lerp(Color("#1d3b54"), 0.5); hor_c = hor_c.lerp(Color("#e8a468"), 0.52); fog_c = fog_c.lerp(Color("#527b87"), 0.45)
		"day": dir_col = Color("#fff2cc"); dir_int = 1.62; amb_int = 0.26; hor_c = hor_c.lerp(Color("#6ebae8"), 0.35)
		"sunset": dir_col = Color("#ff7e47"); dir_int = 1.46; amb_int = 0.20; hor_c = hor_c.lerp(Color("#cf4034"), 0.50)
		"night": dir_col = Color("#a8c7ff"); dir_int = 1.18; amb_int = 0.15; fog_c = fog_c.lerp(Color("#0c182e"), 0.45)
		"blood_moon": dir_col = Color("#ff3b64"); dir_int = 1.24; amb_int = 0.16; top_c = Color("#24040e"); hor_c = Color("#750f26"); fog_c = Color("#290610")

	var distort_mix := 0.0; var distort_col := Color("#ff2a54")
	if bool(GameState.tribulation["active"]):
		distort_mix = 0.78; distort_col = Color("#7c3aed"); fog_c = fog_c.lerp(Color("#1d0c38"), 0.65)
	elif float(p["intent_active_timer"]) > 0.0:
		var intent: Dictionary = XianxiaData.INTENTS[p["selected_intent"]]
		distort_mix = 0.72; distort_col = Color(intent["color"]); fog_c = fog_c.lerp(Color(intent["fog_tint"]), 0.65)
	elif bool(GameState.space_distortion["active"]) and float(GameState.space_distortion["timer"]) > 0.0:
		var fade := minf(1.0, float(GameState.space_distortion["timer"]) / maxf(0.4, float(GameState.space_distortion["max_timer"]) * 0.4))
		distort_mix = float(GameState.space_distortion["intensity"]) * fade
		distort_col = Color(GameState.space_distortion["sky_tint"])
		fog_c = fog_c.lerp(Color(GameState.space_distortion["fog_tint"]), distort_mix * 0.65)

	sky_mat.set_shader_parameter("u_top_color", top_c)
	sky_mat.set_shader_parameter("u_horizon_color", hor_c)
	sky_mat.set_shader_parameter("u_moon_color", Color(m["moon_color"]))
	sky_mat.set_shader_parameter("u_distort_color", distort_col)
	sky_mat.set_shader_parameter("u_distort_mix", distort_mix)
	if _water_mat != null:
		_water_mat.set_shader_parameter("u_sky_reflect", Vector3(top_c.r, top_c.g, top_c.b).lerp(Vector3(hor_c.r, hor_c.g, hor_c.b), 0.55))
		_water_mat.set_shader_parameter("u_horizon_reflect", Vector3(hor_c.r, hor_c.g, hor_c.b).lerp(Vector3(dir_col.r, dir_col.g, dir_col.b), 0.4))
		_water_mat.set_shader_parameter("u_moon", Color(m["moon_color"]))
	env_res.fog_light_color = fog_c; env_res.ambient_light_energy = amb_int; dir_light.light_color = dir_col; dir_light.light_energy = dir_int

func _sync_player_visuals(p: Dictionary, t: float, dt: float) -> void:
	var sect_id: String = str(p["sect"])
	var app: Dictionary = p["appearance"]
	var app_sig := "%s_%s_%s_%s_%s" % [app.get("robe_color",""), app.get("trim_color",""), app.get("scarf_color",""), app.get("skin_color",""), app.get("hair_color","")]

	var want_mode := GameState.char_render_mode
	if _player_rig_sect != sect_id or _player_active_mode != want_mode:
		_player_sprite_8dir.visible = false
		_player_puppet.visible = false
		_player_rig.visible = false
		var resolved_mode := "3d_banana"
		if want_mode == "25d_puppet":
			var tex_25d := get_char_25d_texture(sect_id)
			if tex_25d != null:
				_player_puppet.setup_25d(tex_25d, sect_id, Color(XianxiaData.SECTS[sect_id]["color"]), 2.65, true)
				_player_puppet.apply_appearance(app)
				_player_puppet.visible = true
				resolved_mode = "25d_puppet"
		if resolved_mode == "3d_banana" and (want_mode == "25d_8dir" or want_mode == "25d_puppet"):
			if Char25DSprite8Dir.has_baked_8dir(sect_id) and _player_sprite_8dir.setup_8dir(sect_id, 1.05):
				_player_sprite_8dir.apply_appearance(app)
				_player_sprite_8dir.visible = true
				resolved_mode = "25d_8dir"
		if resolved_mode == "3d_banana":
			var sc := get_char_scene(sect_id)
			if sc != null:
				_player_rig.setup(sc, sect_id, app, true)
			_player_rig.visible = true
		_player_rig_sect = sect_id
		_player_active_mode = want_mode
		_player_app_sig = app_sig
	elif _player_app_sig != app_sig:
		if _player_sprite_8dir.visible:
			_player_sprite_8dir.apply_appearance(app)
		elif _player_puppet.visible:
			_player_puppet.apply_appearance(app)
		else:
			_player_rig.apply_appearance(app)
		_player_app_sig = app_sig

	var w: Dictionary = GameState.get_active_weapon()
	var w_el: String = w["element"]
	var is_moving := Vector2(float(p["vx"]), float(p["vy"])).length() > 0.35
	var air_t: float = float(p["air_step_timer"]); var air_d: float = maxf(0.01, float(p["air_step_duration"]))
	var air_lift := sin((1.0 - air_t / air_d) * PI) * 1.95 if air_t > 0.0 else 0.0
	var mount_lift := (1.05 if p["selected_mount"] == "ngu_kiem" else 1.15) if bool(p["is_mounted"]) else 0.0
	var giant_sc := 2.15 if float(p["giant_form_timer"]) > 0.0 else 1.0

	# Skeletal Animation State Machine!
	var want_anim := "Idle"
	if air_t > 0.0 or float(p["dash_timer"]) > 0.0:
		want_anim = "Dash"
	elif bool(p["meditating"]):
		want_anim = "Meditate"
	elif not GameState.slashes.is_empty():
		var cstep: int = int(p["combo_step"])
		want_anim = "Attack1" if cstep == 1 else ("Attack2" if cstep == 2 else "Attack3")
	elif float(p["cast_anim_timer"]) > 0.0:
		want_anim = "CastSkill"
	elif bool(p["is_mounted"]):
		want_anim = "Ride"
	elif is_moving:
		want_anim = "Walk"

	var t_active := (not GameState.slashes.is_empty()) or float(p["cast_anim_timer"]) > 0.0 or float(p["dash_timer"]) > 0.0 or air_t > 0.0
	var t_col := Color(XianxiaData.ELEMENTS[w_el]["color"]) if sect_id == "kiem_ton" else Color(XianxiaData.SECTS[sect_id]["color"])
	var world_yaw := atan2(cos(float(p["yaw"])), sin(float(p["yaw"])))
	if _player_sprite_8dir.visible:
		_player_sprite_8dir.play_anim(want_anim)
		_player_sprite_8dir.scale = Vector3.ONE * giant_sc
		_player_sprite_8dir.position.y = mount_lift + air_lift
		_player_sprite_8dir.sync_camera_and_facing(camera, world_yaw)
		_player_sprite_8dir.update_sprite(dt, float(p["hit_flash"]) > 0.0)
	elif _player_puppet.visible:
		_player_puppet.play_anim(want_anim)
		_player_puppet.trail_active = t_active
		_player_puppet.trail_color = t_col
		_player_puppet.scale = Vector3.ONE * giant_sc
		_player_puppet.position.y = mount_lift + air_lift
		_player_puppet.face_camera_y(camera, Vector2(cos(float(p["yaw"])), sin(float(p["yaw"]))))
		_player_puppet.update_rig(dt, float(p["hit_flash"]) > 0.0)
	else:
		_player_rig.play_anim(want_anim)
		_player_rig.trail_active = t_active
		_player_rig.trail_color = t_col
		_player_rig.scale = Vector3.ONE * giant_sc
		_player_rig.position.y = mount_lift + air_lift
		_player_rig.rotation.y = world_yaw
		_player_rig.update_rig(dt, float(p["hit_flash"]) > 0.0)

	# Orbiting Sect Relics
	if _player_relic_sect != sect_id:
		for ch in _player_relic_orbit.get_children(): ch.queue_free()
		var col := Color(XianxiaData.SECTS[sect_id]["color"])
		var cnt := 5 if sect_id == "tuyet_vuc" else 3
		var rmat := _make_std_mat(col, 0.2, 0.55, col, 2.4)
		for _i in range(cnt):
			var rnode: Node3D = null
			if sect_id == "kiem_ton":
				rnode = _spawn_fbx_submesh("aegis_sword", 0.92, rmat)
			elif sect_id == "tuyet_vuc":
				rnode = _spawn_fbx_submesh("herb_crystal", 0.42, rmat)
			if rnode != null:
				_player_relic_orbit.add_child(rnode)
			else:
				var sz := Vector3(0.06, 0.56, 0.03) if sect_id == "kiem_ton" else Vector3(0.16, 0.22, 0.12)
				_add_box(_player_relic_orbit, sz, Vector3.ZERO, rmat)
		_player_relic_sect = sect_id
	_player_relic_orbit.position.y = 1.35 + mount_lift + air_lift
	var relics := _player_relic_orbit.get_children()
	for i in range(relics.size()):
		var a := t * 1.9 + (float(i) / float(maxi(1, relics.size()))) * TAU
		relics[i].position = Vector3(cos(a) * 1.15, sin(t * 3.0 + float(i)) * 0.24, sin(a) * 1.15)
		relics[i].rotation.y = -a

	var realm_col := Color(XianxiaData.CULTIVATION_REALMS[clampi(int(p["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]["color"])
	if _player_realm_ring.material_override is ShaderMaterial:
		(_player_realm_ring.material_override as ShaderMaterial).set_shader_parameter("u_color", realm_col)
	if _player_aura_particles and _player_aura_particles.draw_pass_1 is QuadMesh:
		var qm := _player_aura_particles.draw_pass_1 as QuadMesh
		if qm.material is StandardMaterial3D:
			(qm.material as StandardMaterial3D).albedo_color = Color(realm_col.r * 1.5, realm_col.g * 1.5, realm_col.b * 1.5, 0.85)

	# Mount
	var desired_mount: String = str(p["selected_mount"]) if bool(p["is_mounted"]) else "none"
	if desired_mount != _current_mount_id:
		for ch in _player_mount_root.get_children(): ch.queue_free()
		_current_mount_node = null
		if desired_mount != "none":
			if desired_mount == "linh_ma": _current_mount_node = _instantiate_glb("mount_horse", 1.05)
			elif desired_mount == "cuu_vi_ho": _current_mount_node = _instantiate_glb("mob_fox", 1.45, "#d28aff")
			if _current_mount_node == null: _current_mount_node = _create_mount_3d(desired_mount)
			_player_mount_root.add_child(_current_mount_node)
		_current_mount_id = desired_mount
	if _current_mount_node != null:
		_player_mount_root.rotation.y = atan2(cos(float(p["yaw"])), sin(float(p["yaw"])))
		if desired_mount == "ngu_kiem": _current_mount_node.position.y = sin(t * 4.2) * 0.16

	# Dharma Avatar
	var av_on := float(p["avatar_active_timer"]) > 0.0
	if av_on and _current_avatar_id != str(p["selected_avatar"]):
		for ch in _player_avatar_root.get_children(): ch.queue_free()
		_player_avatar_root.add_child(_create_dharma_avatar_3d(p["selected_avatar"]))
		_current_avatar_id = p["selected_avatar"]
	_player_avatar_root.visible = av_on
	if av_on:
		var av_lv: int = maxi(1, int(p["avatar_levels"].get(p["selected_avatar"], 1)))
		_player_avatar_root.scale = Vector3.ONE * (1.0 + float(av_lv - 1) * 0.075)
		_player_avatar_root.rotation.y = atan2(cos(float(p["yaw"])), sin(float(p["yaw"])))
		_player_avatar_root.position.y = sin(t * 2.4) * 0.18

	# Spirit Pet
	var pet_id: String = str(p["active_pet"])
	if pet_id != _current_pet_id:
		for ch in _player_pet_root.get_children(): ch.queue_free()
		if pet_id != "none": _player_pet_root.add_child(_create_pet_3d(pet_id))
		_current_pet_id = pet_id
	if pet_id != "none":
		_player_pet_root.position = Vector3(float(p["x"]) + cos(t * 2.2) * 1.45, 1.55 + sin(t * 4.2) * 0.25, float(p["y"]) + sin(t * 2.2) * 1.45)
		_player_pet_root.rotation.y = t * 2.4

	_player_root.position = Vector3(float(p["x"]), 0.0, float(p["y"]))
	_player_bagua_disc.visible = bool(p["meditating"])
	_player_intent_disc.visible = float(p["intent_active_timer"]) > 0.0
	if float(p["intent_active_timer"]) > 0.0 and _player_intent_disc.material_override is ShaderMaterial:
		(_player_intent_disc.material_override as ShaderMaterial).set_shader_parameter("u_color", Color(XianxiaData.INTENTS[p["selected_intent"]]["color"]))

	player_light.position = Vector3(float(p["x"]), 2.8, float(p["y"]))
	player_light.light_color = Color(XianxiaData.INTENTS[p["selected_intent"]]["color"]) if float(p["intent_active_timer"]) > 0.0 else Color(XianxiaData.ELEMENTS[w_el]["color"])
	player_light.light_energy = 2.2 if (float(p["intent_active_timer"]) > 0.0 or av_on) else 1.4

func _sync_entities(zmap: Dictionary, p: Dictionary, t: float, dt: float) -> void:
	# Update all 7 Unique Hub NPCs (8-Dir 2.5D Codex / Puppet / Live 3D Banana Rig!)
	for nid in _npc_nodes.keys():
		var nobj: Node3D = _npc_nodes[nid]
		if nobj is Char25DSprite8Dir:
			var nsp := nobj as Char25DSprite8Dir
			nsp.sync_camera_and_facing(camera, float(nobj.get_meta("world_yaw", 0.0)))
			nsp.update_sprite(dt, false)
		elif nobj is Char25DPuppet:
			var npup := nobj as Char25DPuppet
			npup.face_camera_y(camera)
			npup.update_rig(dt, false)
		elif nobj is RiggedCharController:
			(nobj as RiggedCharController).update_rig(dt, false)

	# Fellows: Codex 8-Dir Banana 2.5D / Puppet / 3D Cel-Shaded
	var active_fellows := {}
	for f in GameState.fellows:
		active_fellows[f["id"]] = true
		if not _fellow_nodes.has(f["id"]):
			var fsid: String = str(f["sect"])
			var fnode: Node3D = create_cultivator_visual(fsid, Color(XianxiaData.SECTS[fsid]["color"]), XianxiaData.create_default_appearance(fsid), 0.96, false)
			entity_root.add_child(fnode); _fellow_nodes[f["id"]] = fnode
		var fn: Node3D = _fellow_nodes[f["id"]]
		fn.position = Vector3(float(f["x"]), 0.0, float(f["y"]))
		var fspd := Vector2(float(f["vx"]), float(f["vy"])).length()
		var fanim := "Meditate" if f["state"] == "meditate" else ("Attack1" if f["state"] == "fight" else ("Walk" if fspd > 0.15 else "Idle"))
		var fyaw := atan2(float(f["vx"]), float(f["vy"])) if fspd > 0.15 else float(fn.get_meta("world_yaw", 0.0))
		fn.set_meta("world_yaw", fyaw)
		if fn is Char25DSprite8Dir:
			var fsp := fn as Char25DSprite8Dir
			fsp.sync_camera_and_facing(camera, fyaw)
			fsp.play_anim(fanim)
			fsp.update_sprite(dt, false)
		elif fn is Char25DPuppet:
			var fpup := fn as Char25DPuppet
			fpup.face_camera_y(camera, Vector2(float(f["vx"]), float(f["vy"])))
			fpup.play_anim(fanim)
			fpup.update_rig(dt, false)
		elif fn is RiggedCharController:
			var frig := fn as RiggedCharController
			frig.rotation.y = fyaw
			frig.play_anim(fanim)
			frig.update_rig(dt, false)
	for id in _fellow_nodes.keys():
		if not active_fellows.has(id): _fellow_nodes[id].queue_free(); _fellow_nodes.erase(id)

	# Remote Online Players (Codex 8-Dir Banana 2.5D / Puppet / Live 3D Banana!)
	var active_remotes := {}
	for rp in MmoClient.remote_players.values():
		if rp["zone_id"] != zmap["id"]: continue
		active_remotes[rp["id"]] = true
		if not _remote_nodes.has(rp["id"]):
			var rsid: String = str(rp["sect"])
			var rnode := create_cultivator_visual(rsid, Color(XianxiaData.SECTS.get(rsid, XianxiaData.SECTS["kiem_ton"])["color"]), rp["appearance"], 1.0, true)
			entity_root.add_child(rnode); _remote_nodes[rp["id"]] = rnode
		var rnode: Node3D = _remote_nodes[rp["id"]]
		rnode.position = Vector3(float(rp["x"]), 1.0 if bool(rp["is_mounted"]) else 0.0, float(rp["y"]))
		var ryaw := atan2(cos(float(rp["yaw"])), sin(float(rp["yaw"])))
		var ranim := "Meditate" if bool(rp["meditating"]) else ("Attack1" if bool(rp["slashing"]) else ("Ride" if bool(rp["is_mounted"]) else "Idle"))
		if rnode is Char25DSprite8Dir:
			var rsp := rnode as Char25DSprite8Dir
			rsp.sync_camera_and_facing(camera, ryaw)
			rsp.play_anim(ranim)
			rsp.update_sprite(dt, false)
		elif rnode is Char25DPuppet:
			var rpup := rnode as Char25DPuppet
			rpup.face_camera_y(camera, Vector2(cos(float(rp["yaw"])), sin(float(rp["yaw"]))))
			rpup.play_anim(ranim)
			rpup.trail_active = bool(rp["slashing"])
			rpup.update_rig(dt, false)
		elif rnode is RiggedCharController:
			var rrig := rnode as RiggedCharController
			rrig.rotation.y = ryaw
			rrig.play_anim(ranim)
			rrig.trail_active = bool(rp["slashing"])
			rrig.update_rig(dt, false)
	for id in _remote_nodes.keys():
		if not active_remotes.has(id): _remote_nodes[id].queue_free(); _remote_nodes.erase(id)

	# Summons (Sculpted Golem / Soul Guardian FBX!)
	var active_summons := {}
	for sm in GameState.summons:
		active_summons[sm["id"]] = true
		if not _summon_nodes.has(sm["id"]):
			var col := Color(sm["color"])
			var smat := _make_std_mat(col, 0.25, 0.55, col, 1.9)
			var g: Node3D = _spawn_fbx_submesh("mob_golem", 1.85, smat)
			if g == null:
				g = Node3D.new()
				_add_box(g, Vector3(0.7, 1.35, 0.5), Vector3(0, 1.0, 0), smat)
				_add_box(g, Vector3(0.42, 0.42, 0.42), Vector3(0, 1.9, 0), _make_std_mat(Color("#fff4cc"), 0.2, 0.4, col, 2.2))
			entity_root.add_child(g); _summon_nodes[sm["id"]] = g
		var sn: Node3D = _summon_nodes[sm["id"]]
		sn.position = Vector3(float(sm["x"]), sin(t * 5.0 + float(sm["anim_time"])) * 0.16, float(sm["y"]))
		sn.rotation.y = atan2(float(sm["vx"]), float(sm["vy"]))
	for id in _summon_nodes.keys():
		if not active_summons.has(id): _summon_nodes[id].queue_free(); _summon_nodes.erase(id)

	# Herbs (Sculpted 3D Spirit Crystals & Mushrooms from nature_universe.fbx!)
	var herb_mesh_map := {"huyet_lien": "herb_ruby", "bang_tam": "herb_crystal", "loi_qua": "herb_amethyst", "tuyet_lien": "herb_shroom"}
	var active_herbs := {}
	for hn in GameState.herb_nodes:
		if float(hn["respawn_timer"]) > 0.0: continue
		active_herbs[hn["id"]] = true
		if not _herb_nodes.has(hn["id"]):
			var g := Node3D.new(); var hc := Color(XianxiaData.HERBS[hn["herb_id"]]["color"])
			var hmat := _make_std_mat(hc, 0.18, 0.35, hc, 2.1)
			var hkey: String = str(herb_mesh_map.get(hn["herb_id"], "herb_shroom"))
			var hmesh := _spawn_fbx_submesh(hkey, 0.92, hmat)
			if hmesh != null:
				g.add_child(hmesh)
			else:
				_add_cyl(g, 0.02, 0.34, 0.72, Vector3(0, 0.45, 0), hmat, 5)
			var halo := _make_hd_vfx_disc(1.35, "formation", hc, 0.65, 1.8, 1.2)
			halo.position.y = 0.05; g.add_child(halo)
			entity_root.add_child(g); _herb_nodes[hn["id"]] = g
		var hnode: Node3D = _herb_nodes[hn["id"]]
		hnode.position = Vector3(float(hn["x"]), sin(t * 3.5 + float(hn["x"])) * 0.08, float(hn["y"]))
		hnode.rotation.y = t * 1.8
	for id in _herb_nodes.keys():
		if not active_herbs.has(id): _herb_nodes[id].queue_free(); _herb_nodes.erase(id)

	# Enemies & Rigged 3D World Bosses
	var active_enemies := {}
	for e in GameState.enemies:
		if float(e["hp"]) <= 0.0: continue
		active_enemies[e["id"]] = true
		if not _enemy_nodes.has(e["id"]):
			var enode := _create_enemy_3d(e)
			var ice := _add_cyl(enode, 0.15, float(e["radius"]) * 1.35, 3.4 if bool(e["is_boss"]) else 2.0, Vector3(0, 1.7 if bool(e["is_boss"]) else 1.0, 0), _make_std_mat(Color(0.49, 0.93, 1.0, 0.58), 0.1, 0.2, Color("#22d4ff"), 1.5), 6)
			(ice.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ice.visible = false
			entity_root.add_child(enode)
			_enemy_nodes[e["id"]] = {"node": enode, "ice": ice}
		var entry: Dictionary = _enemy_nodes[e["id"]]
		var n: Node3D = entry["node"]
		n.position = Vector3(float(e["x"]), 0.0, float(e["y"]))
		entry["ice"].visible = float(e["freeze_timer"]) > 0.0
		if float(e["freeze_timer"]) <= 0.0:
			var eyaw := atan2(float(p["x"]) - float(e["x"]), float(p["y"]) - float(e["y"]))
			if n is Char25DSprite8Dir:
				var bsp := n as Char25DSprite8Dir
				bsp.sync_camera_and_facing(camera, eyaw)
				bsp.play_anim("CastSkill" if e["state"] == "windup" else "Walk")
				bsp.update_sprite(dt, float(e["hit_flash"]) > 0.0)
			elif n is Char25DPuppet:
				var bpup := n as Char25DPuppet
				bpup.face_camera_y(camera, Vector2(float(p["x"]) - float(e["x"]), float(p["y"]) - float(e["y"])))
				bpup.play_anim("CastSkill" if e["state"] == "windup" else "Walk")
				bpup.update_rig(dt, float(e["hit_flash"]) > 0.0)
			elif n is RiggedCharController:
				n.rotation.y = eyaw
				var br := n as RiggedCharController
				br.play_anim("CastSkill" if e["state"] == "windup" else "Walk")
				br.update_rig(dt, float(e["hit_flash"]) > 0.0)
			else:
				n.rotation.y = eyaw
				n.position.y = absf(sin(float(e["anim_time"]) * 6.0)) * 0.12
	for id in _enemy_nodes.keys():
		if not active_enemies.has(id):
			_enemy_nodes[id]["node"].queue_free(); _enemy_nodes.erase(id)

# =========================================================================
# ROBLOX-ANIME BATTLEGROUNDS 3D SKILL VFX SYNC (Dual-Tone Ink Outlines, 3D Curved Slashes, Fresnel Domes, Mach Shock Cones, Twisted Tornados & Crater Rings!)
# =========================================================================
func _sync_vfx(t: float) -> void:
	for obj in _transient_vfx: obj.queue_free()
	_transient_vfx.clear()

	# 1. Ground Scars (Crisp Dark-Outlined Dual-Color Formation / Frost Nova / Crater!)
	var scar_limit := 6 if GameState.graphics_quality == "low" else 16
	for i in range(mini(GameState.ground_scars.size(), scar_limit)):
		var sc: Dictionary = GameState.ground_scars[i]
		var life_ratio := clampf(float(sc["timer"]) / maxf(0.2, float(sc["max_timer"])), 0.0, 1.0)
		var alpha := clampf(life_ratio * 2.4, 0.0, 0.9)
		var erode := clampf(1.0 - life_ratio * 2.2, 0.0, 0.85)
		var vk := "frost_nova" if sc["kind"] == "ice_field" else ("formation" if (sc["kind"] == "rune_array" or sc["kind"] == "soul_vortex") else "star_burst")
		var d := _make_hd_vfx_disc(float(sc["radius"]) * 2.2, vk, Color(sc["color"]), alpha, 1.15, 0.55 if vk == "formation" else 0.0, Color(-1, 0, 0), Color(-1, 0, 0), erode)
		d.position = Vector3(float(sc["x"]), 0.07, float(sc["y"])); d.rotation.y = float(sc["rotation"])
		vfx_root.add_child(d); _transient_vfx.append(d)

	# 2. Multi-Layer Roblox-Anime Sky Beams & Ultimates (15 Spectacles, ZERO Whiteout!)
	for bm in GameState.sky_beams:
		var prog := clampf(1.0 - float(bm["timer"]) / maxf(0.05, float(bm["max_timer"])), 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - prog, 3.0)
		var alpha := clampf(1.0 - pow(prog, 2.2) * 0.85, 0.12, 0.96)
		var col := Color(bm["color"])
		var core_raw := Color(bm["core_color"])
		var pal := AnimeVfxMeshes.get_palette_for_color(col)
		var c_out: Color = pal["outer"]
		var c_in: Color = core_raw if core_raw.s > 0.35 else pal["inner"]
		var c_ink: Color = pal["ink"]
		var kind: String = bm["kind"]
		var bx: float = float(bm["x"]); var by: float = float(bm["y"])
		var r: float = float(bm["radius"]); var h: float = float(bm["height"])
		var grp := Node3D.new()
		var mat := _make_std_mat(c_out, 0.25, 0.35, c_out, 0.65)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color.a = alpha * 0.9
		var cmat := _make_std_mat(c_in, 0.2, 0.55, c_in, 0.9)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cmat.albedo_color.a = alpha

		if kind == "lightning":
			# Triple 3D Jagged Anime Lightning Ribbons + Wrapping Plasma Helix + Flared Mach Cone + Fresnel Blast Dome + Radial Spikes!
			grp.position = Vector3(bx, 0.0, by)
			for bi in range(3):
				var bolt := _make_anime_mesh(vfx_meshes.bolt_ribbon, c_out, c_in, c_ink, prog * 0.85, alpha, Vector2(0.0, -7.5), Vector2(3.0, 5.0), 0.0, 0.0, 0.0)
				var b_sc := r * (0.95 if bi == 0 else 0.65)
				bolt.scale = Vector3(b_sc, h, b_sc)
				bolt.rotation.y = t * (4.0 if bi % 2 == 0 else -5.0) + float(bi) * 2.1
				if bi > 0:
					bolt.position = Vector3(cos(float(bi) * 3.1 + t * 8.0) * r * 0.5, 0.0, sin(float(bi) * 3.1 + t * 8.0) * r * 0.5)
				grp.add_child(bolt)
			var hel := _make_anime_mesh(vfx_meshes.spiral_helix, c_in, c_out, c_ink, prog * 0.9, alpha * 0.92, Vector2(4.5, -2.5), Vector2(6.0, 2.0), 0.0, 0.0, 1.0)
			hel.scale = Vector3(r * 1.4, h * 0.72, r * 1.4); hel.rotation.y = t * 6.5; grp.add_child(hel)
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog, alpha, Vector2(3.0, -1.8), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
			cone.scale = Vector3(r * (1.2 + ease_out * 2.6), r * (0.8 + ease_out * 1.2), r * (1.2 + ease_out * 2.6))
			grp.add_child(cone)
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, prog, alpha * 0.82, Vector2(2.2, 1.5), Vector2(5.0, 4.0), 2.1, 0.0, 0.0)
			dome.scale = Vector3.ONE * (r * (0.8 + ease_out * 2.2)); grp.add_child(dome)
			var spk := _make_anime_mesh(vfx_meshes.impact_spikes, c_in, c_out, c_ink, prog * 0.95, alpha, Vector2(5.0, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
			spk.scale = Vector3.ONE * (r * (1.0 + ease_out * 2.8)); spk.position.y = 0.25; spk.rotation.y = bx; grp.add_child(spk)
			var impact := _make_hd_vfx_disc(r * 4.8, "star_burst", c_out, alpha, 1.18, 2.2, c_in, c_ink, prog * 0.7)
			impact.position.y = 0.14; grp.add_child(impact)

		elif kind == "phoenix" or kind == "crimson_slash_wave":
			var tx: float = float(bm["target_x"]) if not is_nan(float(bm["target_x"])) else bx
			var ty: float = float(bm["target_y"]) if not is_nan(float(bm["target_y"])) else by
			grp.position = Vector3(lerpf(bx, tx, ease_out), 1.85 if kind == "phoenix" else 1.25, lerpf(by, ty, ease_out))
			grp.rotation.y = atan2(tx - bx, ty - by)
			if kind == "phoenix":
				_add_box(grp, Vector3(0.95, 0.55, 2.6), Vector3.ZERO, mat)
				var flap := sin(prog * 22.0) * 0.48
				_add_box(grp, Vector3(3.2, 0.14, 1.3), Vector3(-1.7, 0.2, 0), cmat, Vector3(0, 0, flap))
				_add_box(grp, Vector3(3.2, 0.14, 1.3), Vector3(1.7, 0.2, 0), cmat, Vector3(0, 0, -flap))
				var sonic := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog * 0.85, alpha, Vector2(4.0, -2.0), Vector2(7.0, 2.5), 0.0, 0.0, 1.0)
				sonic.rotation_degrees = Vector3(-90.0, 0.0, 0.0); sonic.scale = Vector3(r * 1.4, r * 2.2, r * 1.4); sonic.position.z = -0.6; grp.add_child(sonic)
				var w_arc := _make_anime_mesh(vfx_meshes.crescent_slash, c_out, c_in, c_ink, prog * 0.75, alpha, Vector2(4.5, 0.0), Vector2(6.0, 2.5), 0.0, 1.0, 1.0)
				w_arc.scale = Vector3(r * 2.1, r * 1.4, r * 2.1); w_arc.rotation.y = -PI * 0.5; grp.add_child(w_arc)
			else:
				# Triple Stacked 3D Curved Anime Crescent Waves tearing forward!
				for ci in range(3):
					var arc := _make_anime_mesh(vfx_meshes.crescent_slash, c_out if ci != 1 else c_in, c_in if ci != 1 else c_out, c_ink, prog * 0.85, alpha, Vector2(5.2, -0.8), Vector2(6.5, 2.5), 0.0, 1.0, 1.0)
					var sc_c := r * (1.85 + float(ci) * 0.35)
					arc.scale = Vector3(sc_c, sc_c * 0.85, sc_c)
					arc.rotation = Vector3(0.0, -PI * 0.5, (float(ci) - 1.0) * 0.42)
					arc.position.z = -float(ci) * 0.55
					grp.add_child(arc)
				var sl := _make_hd_vfx_disc(r * 4.4, "slash_arc", c_out, alpha * 0.85, 1.15, 0.0, c_in, c_ink, prog * 0.75)
				grp.add_child(sl)

		elif kind == "giant_sword" or kind == "sword_rain":
			var drop_y := lerpf(h * 0.65, 0.0, minf(1.0, prog * 3.1))
			grp.position = Vector3(bx, drop_y, by)
			var cnt := 5 if kind == "sword_rain" else 1
			for k in range(cnt):
				var ox := (cos(float(k) * 1.4) * r) if cnt > 1 else 0.0
				var oz := (sin(float(k) * 1.4) * r) if cnt > 1 else 0.0
				var sw := _spawn_fbx_submesh("aegis_sword", 5.2 if cnt > 1 else 8.6, cmat, Vector3(180.0, float(k) * 45.0, 0.0))
				if sw != null:
					sw.position = Vector3(ox, 0.0, oz); grp.add_child(sw)
				else:
					_add_cyl(grp, 0.02, 0.42, 7.8, Vector3(ox, 3.9, oz), mat, 4)
					_add_box(grp, Vector3(2.1, 0.28, 0.36), Vector3(ox, 6.4, oz), cmat)
			# Swirling 3D Anime Aura Helix + Ground Impact Mach Cone + Fresnel Dome + Rock Crater Ring!
			var hel := _make_anime_mesh(vfx_meshes.spiral_helix, c_out, c_in, c_ink, prog * 0.85, alpha, Vector2(4.2, -2.0), Vector2(6.0, 2.5), 0.0, 0.0, 1.0)
			hel.scale = Vector3(r * 1.35, 7.5, r * 1.35); hel.rotation.y = t * 5.2; grp.add_child(hel)
			var g_y := maxf(0.08, -drop_y + 0.08)
			if prog > 0.22:
				var imp_p := clampf((prog - 0.22) / 0.78, 0.0, 1.0)
				var imp_e := 1.0 - pow(1.0 - imp_p, 3.0)
				var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, imp_p, alpha, Vector2(3.5, -1.6), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
				cone.position.y = g_y; cone.scale = Vector3(r * (1.2 + imp_e * 2.8), r * (0.9 + imp_e * 1.3), r * (1.2 + imp_e * 2.8)); grp.add_child(cone)
				var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, imp_p, alpha * 0.8, Vector2(2.0, 1.4), Vector2(5.0, 4.0), 2.2, 0.0, 0.0)
				dome.position.y = g_y; dome.scale = Vector3.ONE * (r * (0.9 + imp_e * 2.2)); grp.add_child(dome)
				var spk := _make_anime_mesh(vfx_meshes.impact_spikes, c_in, c_out, c_ink, imp_p, alpha, Vector2(5.0, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
				spk.position.y = g_y + 0.2; spk.scale = Vector3.ONE * (r * (1.1 + imp_e * 2.5)); grp.add_child(spk)
				var crater := Node3D.new(); crater.position.y = g_y
				_add_crater_rock_ring(crater, r * 1.45, 8, c_out, minf(1.0, imp_e * 1.6) * (1.0 - imp_p * 0.5))
				grp.add_child(crater)
			var seal := _make_hd_vfx_disc(r * 4.4, "formation", c_out, alpha, 1.18, 2.4, c_in, c_ink, prog * 0.65)
			seal.position.y = g_y; grp.add_child(seal)

		elif kind == "giant_palm":
			var drop_y := lerpf(14.0, 0.4, minf(1.0, prog * 2.5))
			grp.position = Vector3(bx, drop_y, by)
			_add_box(grp, Vector3(r * 1.45, 0.65, r * 1.35), Vector3.ZERO, mat)
			for f in range(5):
				_add_box(grp, Vector3(r * 0.22, 0.5, r * 0.85), Vector3((float(f) - 2.0) * r * 0.28, 0.0, r * 0.92), cmat)
			var g_y := -drop_y + 0.12
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog, alpha, Vector2(3.6, -2.0), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
			cone.position.y = g_y; cone.scale = Vector3(r * (1.1 + ease_out * 2.8), r * (0.9 + ease_out * 1.2), r * (1.1 + ease_out * 2.8)); grp.add_child(cone)
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, prog, alpha * 0.85, Vector2(2.4, 1.2), Vector2(5.0, 4.0), 2.0, 0.0, 0.0)
			dome.position.y = g_y; dome.scale = Vector3.ONE * (r * (0.8 + ease_out * 2.4)); grp.add_child(dome)
			var spk := _make_anime_mesh(vfx_meshes.impact_spikes, c_in, c_out, c_ink, prog, alpha, Vector2(5.0, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
			spk.position.y = g_y + 0.2; spk.scale = Vector3.ONE * (r * (1.2 + ease_out * 2.6)); grp.add_child(spk)
			var crater := Node3D.new(); crater.position.y = g_y
			_add_crater_rock_ring(crater, r * 1.65, 10, c_out, minf(1.0, ease_out * 1.5))
			grp.add_child(crater)
			var burst := _make_hd_vfx_disc(r * 4.0, "star_burst", c_out, alpha, 1.18, 1.5, c_in, c_ink, prog * 0.7)
			burst.position.y = g_y; grp.add_child(burst)

		elif kind == "meteor":
			var drop_y := lerpf(16.0, 0.5, minf(1.0, prog * 2.3))
			grp.position = Vector3(bx, drop_y, by)
			var sm := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = r * 0.72; sp.height = r * 1.44
			sm.mesh = sp; sm.material_override = _make_std_mat(c_ink.lerp(c_out, 0.45), 0.5, 0.3, c_in, 1.1); grp.add_child(sm)
			var wake := _make_anime_mesh(vfx_meshes.tornado_funnel, c_out, c_in, c_ink, prog * 0.7, alpha, Vector2(4.0, -3.5), Vector2(5.0, 3.0), 0.0, 0.0, 1.0)
			wake.scale = Vector3(r * 1.1, 7.2, r * 1.1); wake.rotation.y = t * 5.0; grp.add_child(wake)
			var g_y := -drop_y + 0.1
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog, alpha, Vector2(3.5, -2.0), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
			cone.position.y = g_y; cone.scale = Vector3(r * (1.2 + ease_out * 3.0), r * 1.5, r * (1.2 + ease_out * 3.0)); grp.add_child(cone)
			var seal := _make_hd_vfx_disc(r * 4.2, "star_burst", c_out, alpha, 1.18, 1.8, c_in, c_ink, prog * 0.6)
			seal.position.y = g_y; grp.add_child(seal)

		elif kind == "time_clock" or kind == "ice_mirror_ring":
			grp.position = Vector3(bx, 1.6, by)
			var disc := _make_hd_vfx_disc(r * 2.8, "formation" if kind == "time_clock" else "frost_nova", c_out, alpha, 1.2, 2.2, c_in, c_ink, prog * 0.6)
			grp.add_child(disc)
			var disc2 := _make_hd_vfx_disc(r * 2.0, "formation", c_in, alpha * 0.85, 1.18, -3.4, c_out, c_ink, prog * 0.6)
			disc2.position.y = 0.35; grp.add_child(disc2)
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, prog, alpha * 0.78, Vector2(2.6, 1.2), Vector2(6.0, 4.0), 2.3, 0.0, 0.0)
			dome.position.y = -1.5; dome.scale = Vector3.ONE * (r * (0.9 + ease_out * 1.8)); grp.add_child(dome)
			var hel := _make_anime_mesh(vfx_meshes.spiral_helix, c_in, c_out, c_ink, prog * 0.85, alpha, Vector2(4.0, -1.8), Vector2(5.0, 2.0), 0.0, 0.0, 1.0)
			hel.position.y = -1.5; hel.scale = Vector3(r * 1.4, 5.2, r * 1.4); hel.rotation.y = t * 4.5; grp.add_child(hel)

		elif kind == "ice_lotus":
			grp.position = Vector3(bx, 0.14, by)
			var sc := 0.35 + minf(1.0, ease_out * 1.35) * 1.05
			for k in range(8):
				var a := (float(k) / 8.0) * TAU + prog * 0.6
				var p_mat := mat if k % 2 == 0 else cmat
				_add_box(grp, Vector3(0.46 * sc, 2.7 * sc, 0.16), Vector3(cos(a) * r * 0.52 * sc, 1.2 * sc, sin(a) * r * 0.52 * sc), p_mat, Vector3(0.48, -a, 0))
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, prog, alpha * 0.82, Vector2(2.2, 1.6), Vector2(6.0, 4.0), 2.1, 0.0, 0.0)
			dome.scale = Vector3.ONE * (r * (0.7 + ease_out * 1.9)); grp.add_child(dome)
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog, alpha, Vector2(3.2, -1.5), Vector2(7.0, 2.5), 0.0, 0.0, 1.0)
			cone.scale = Vector3(r * (1.0 + ease_out * 2.2), r * 1.1, r * (1.0 + ease_out * 2.2)); grp.add_child(cone)
			var fn := _make_hd_vfx_disc(r * 3.8, "frost_nova", c_out, alpha, 1.2, 1.2, c_in, c_ink, prog * 0.65)
			grp.add_child(fn)

		elif kind == "flame_tornado" or kind == "soul_vortex_spire":
			# Dual Counter-Rotating 3D Twisted Anime Vortex Funnels + Wrapping Helix + Flared Ground Shock Cone!
			grp.position = Vector3(bx, 0.0, by)
			var f_out := _make_anime_mesh(vfx_meshes.tornado_funnel, c_out, c_in, c_ink, prog * 0.78, alpha, Vector2(4.2, -3.2), Vector2(5.5, 3.0), 0.0, 0.0, 1.0)
			f_out.scale = Vector3(r * 1.35, h * 0.78, r * 1.35); f_out.rotation.y = t * 5.4; grp.add_child(f_out)
			var f_in := _make_anime_mesh(vfx_meshes.tornado_funnel, c_in, c_out, c_ink, prog * 0.82, alpha * 0.9, Vector2(-5.2, -4.4), Vector2(6.5, 3.5), 0.0, 0.0, 1.0)
			f_in.scale = Vector3(r * 0.82, h * 0.86, r * 0.82); f_in.rotation.y = -t * 7.2; grp.add_child(f_in)
			var hel := _make_anime_mesh(vfx_meshes.spiral_helix, c_in, c_out, c_ink, prog * 0.85, alpha, Vector2(5.0, -3.0), Vector2(6.0, 2.0), 0.0, 0.0, 1.0)
			hel.scale = Vector3(r * 1.65, h * 0.75, r * 1.65); hel.rotation.y = t * 6.0; grp.add_child(hel)
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out, c_in, c_ink, prog, alpha, Vector2(4.0, -2.0), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
			cone.scale = Vector3(r * (1.2 + ease_out * 2.2), r * 1.15, r * (1.2 + ease_out * 2.2)); grp.add_child(cone)
			var base_f := _make_hd_vfx_disc(r * 4.4, "formation" if kind == "soul_vortex_spire" else "star_burst", c_out, alpha, 1.18, 2.8, c_in, c_ink, prog * 0.65)
			base_f.position.y = 0.12; grp.add_child(base_f)

		else:
			# Epic Multi-Layer Anime Sky Pillar: Twisted Inner Vortex + Intertwining Spiral Helix + 2 Flared Shock Cones + Hollow Fresnel Blast Dome + Radial Spikes!
			grp.position = Vector3(bx, 0.0, by)
			var cur_r := r * (1.05 - prog * 0.28)
			var vtx := _make_anime_mesh(vfx_meshes.tornado_funnel, c_out, c_in, c_ink, prog * 0.78, alpha, Vector2(4.0, -4.2), Vector2(6.0, 3.5), 0.0, 0.0, 1.0)
			vtx.scale = Vector3(cur_r * 1.1, h * 0.9, cur_r * 1.1); vtx.rotation.y = t * 4.8; grp.add_child(vtx)
			var hel := _make_anime_mesh(vfx_meshes.spiral_helix, c_in, c_out, c_ink, prog * 0.85, alpha, Vector2(5.0, -3.5), Vector2(6.0, 2.0), 0.0, 0.0, 1.0)
			hel.scale = Vector3(r * 1.55, h * 0.85, r * 1.55); hel.rotation.y = -t * 6.4; grp.add_child(hel)
			for ci in range(2):
				var cone := _make_anime_mesh(vfx_meshes.shock_cone, c_out if ci == 0 else c_in, c_in if ci == 0 else c_out, c_ink, prog, alpha, Vector2(3.8, -2.0), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
				cone.position.y = float(ci) * 2.4
				cone.scale = Vector3(r * (1.2 + ease_out * (2.8 - float(ci) * 0.7)), r * 1.25, r * (1.2 + ease_out * (2.8 - float(ci) * 0.7)))
				grp.add_child(cone)
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, c_out, c_in, c_ink, prog, alpha * 0.82, Vector2(2.4, 1.5), Vector2(5.0, 4.0), 2.1, 0.0, 0.0)
			dome.scale = Vector3.ONE * (r * (0.9 + ease_out * 2.2)); grp.add_child(dome)
			var spk := _make_anime_mesh(vfx_meshes.impact_spikes, c_in, c_out, c_ink, prog * 0.9, alpha, Vector2(5.0, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
			spk.scale = Vector3.ONE * (r * (1.2 + ease_out * 2.5)); spk.position.y = 0.25; grp.add_child(spk)
			var base_f := _make_hd_vfx_disc(r * 4.6, "formation", c_out, alpha, 1.18, 2.4, c_in, c_ink, prog * 0.65)
			base_f.position.y = 0.14; grp.add_child(base_f)

		vfx_root.add_child(grp); _transient_vfx.append(grp)

	# 3. Expanding 3D Anime Shockwaves (Flared Mach Cone + Hollow Fresnel Pulse Dome + Dark-Outlined Floor Ring!)
	for sw in GameState.shockwaves:
		var prog := clampf(1.0 - float(sw["timer"]) / maxf(0.05, float(sw["max_timer"])), 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - prog, 3.0)
		var rad := maxf(0.45, float(sw["max_radius"]) * ease_out)
		var pal := AnimeVfxMeshes.get_palette_for_color(Color(sw["color"]))
		var alpha := clampf(1.0 - prog * 0.82, 0.1, 0.94)
		var grp := Node3D.new()
		grp.position = Vector3(float(sw["x"]), 0.08, float(sw["y"]))
		var cone := _make_anime_mesh(vfx_meshes.shock_cone, pal["outer"], pal["inner"], pal["ink"], prog * 0.92, alpha, Vector2(3.6, -1.8), Vector2(8.0, 2.5), 0.0, 0.0, 1.0)
		cone.scale = Vector3(rad * 1.05, minf(2.2, rad * 0.42), rad * 1.05)
		grp.add_child(cone)
		if float(sw["max_radius"]) >= 3.2:
			var dome := _make_anime_mesh(vfx_meshes.energy_dome, pal["outer"], pal["inner"], pal["ink"], prog, alpha * 0.72, Vector2(2.2, 1.2), Vector2(5.0, 4.0), 2.3, 0.0, 0.0)
			dome.scale = Vector3.ONE * (rad * 0.85)
			grp.add_child(dome)
		var d := _make_hd_vfx_disc(rad * 2.1, "star_burst", pal["outer"], alpha * 0.88, 1.15, 1.6, pal["inner"], pal["ink"], prog * 0.8)
		d.position.y = 0.05; grp.add_child(d)
		vfx_root.add_child(grp); _transient_vfx.append(grp)

	# 4. 6-Sect Roblox-Anime 3D Curved Mesh Slashes (Tilted 3D Crescent Ribbons + Combo 3 X-Cross + Radial Spikes!)
	for sl in GameState.slashes:
		var prog := clampf(1.0 - float(sl["timer"]) / maxf(0.05, float(sl["duration"])), 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - prog, 3.0)
		var st: String = str(sl["sect_style"])
		var cstep: int = int(sl["combo_step"])
		var spal: Dictionary = AnimeVfxMeshes.SECT_PALETTES.get(st, AnimeVfxMeshes.get_palette_for_color(Color(sl["color"])))
		var c_out: Color = spal["outer"]
		var c_in: Color = spal["inner"]
		var c_ink: Color = spal["ink"]
		if cstep == 2:
			c_out = Color("#ff0040") if st == "kiem_ton" else c_in
			c_in = Color("#ffe600") if st == "kiem_ton" else spal["outer"]
		var tier_boost := 1.0 + float(sl["weapon_tier"]) * 0.1 + (0.35 if bool(sl["is_avatar_boosted"]) else 0.0) + (0.24 if cstep == 2 else 0.0)
		var rad := float(sl["radius"]) * tier_boost * (0.82 + ease_out * 0.42)
		var ang := float(sl["angle"])
		var fwd := 1.45 if st in ["co_than", "tuyet_vuc", "cam_che"] else 0.5
		var grp := Node3D.new()
		grp.position = Vector3(float(sl["x"]) + cos(ang) * fwd, 1.18 + float(cstep) * 0.1, float(sl["y"]) + sin(ang) * fwd)
		var sweep_rot := (-0.42 + ease_out * 0.92) if cstep % 2 == 0 else (0.42 - ease_out * 0.92)
		grp.rotation.y = -ang + sweep_rot

		# Primary 3D Curved Crescent Ribbon (vivid dark-inked outer + hot inner!)
		var tilt_z := 0.32 if cstep == 0 else (-0.36 if cstep == 1 else 0.24)
		var arc1 := _make_anime_mesh(vfx_meshes.crescent_slash, c_out, c_in, c_ink, prog * 0.88, 0.95, Vector2(5.5, -0.5), Vector2(6.0, 2.5), 0.0, 1.0, 1.0)
		arc1.scale = Vector3(rad * 1.15, rad * 0.95, rad * 1.15)
		arc1.rotation = Vector3(0.14 if cstep == 0 else -0.14, 0.0, tilt_z)
		grp.add_child(arc1)

		# Secondary Offset Inner Accent Arc for rich Roblox multi-color depth!
		var arc2 := _make_anime_mesh(vfx_meshes.crescent_slash, c_in, c_out, c_ink, prog * 0.94, 0.88, Vector2(7.0, 0.6), Vector2(7.5, 3.0), 0.0, 1.0, 1.0)
		arc2.scale = Vector3(rad * 0.88, rad * 0.72, rad * 0.88)
		arc2.rotation = Vector3(-0.12, 0.18, -tilt_z * 0.65)
		arc2.position.y = 0.12
		grp.add_child(arc2)

		# Combo 3 Finisher: Dramatic X-Cross Slash + Ground Shock Cone + Radial Impact Spikes!
		if cstep == 2:
			var arc3 := _make_anime_mesh(vfx_meshes.crescent_slash, c_in, c_out, c_ink, prog * 0.86, 0.94, Vector2(-6.0, 0.5), Vector2(6.5, 2.5), 0.0, 1.0, 1.0)
			arc3.scale = Vector3(rad * 1.25, rad * 1.05, rad * 1.25)
			arc3.rotation = Vector3(-0.18, 0.0, -0.45)
			grp.add_child(arc3)
			var spk := _make_anime_mesh(vfx_meshes.impact_spikes, c_in, c_out, c_ink, prog, 0.9, Vector2(4.5, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
			spk.scale = Vector3.ONE * (rad * 1.15)
			grp.add_child(spk)

		# Crisp Nano Banana texture overlay (dark-inked, eroded cleanly, ZERO whiteout!)
		var vk := "soul_claw" if st == "luyen_hon" else ("star_burst" if (st == "co_than" or st == "chu_tuoc") else ("frost_nova" if st == "tuyet_vuc" else ("formation" if st == "cam_che" else "slash_arc")))
		var d := _make_hd_vfx_disc(rad * 2.1, vk, c_out, (1.0 - prog * 0.75) * 0.88, 1.15, 0.0, c_in, c_ink, prog * 0.82)
		d.position.y = -0.25
		grp.add_child(d)
		vfx_root.add_child(grp); _transient_vfx.append(grp)

	# 5. Sword Array Domains (Crisp Dual-Tone Floor Seal + Hollow Fresnel Domain Dome!)
	for arr in GameState.sword_arrays:
		var acol := Color(arr.get("color", "#ffd166"))
		var apal := AnimeVfxMeshes.get_palette_for_color(acol)
		var arad := float(arr["radius"])
		var grp := Node3D.new()
		grp.position = Vector3(float(arr["x"]), 0.12, float(arr["y"]))
		var d := _make_hd_vfx_disc(arad * 2.25, "formation", apal["outer"], 0.92, 1.18, 1.8, apal["inner"], apal["ink"], 0.0)
		grp.add_child(d)
		var dome := _make_anime_mesh(vfx_meshes.energy_dome, apal["outer"], apal["inner"], apal["ink"], 0.15, 0.62, Vector2(1.4, 0.8), Vector2(6.0, 4.0), 2.8, 0.0, 0.0)
		dome.scale = Vector3(arad * 1.05, minf(4.8, arad * 0.72), arad * 1.05)
		grp.add_child(dome)
		vfx_root.add_child(grp); _transient_vfx.append(grp)

	# 6. Black Holes (Void Event Horizon + Crossed Tilted Accretion Cones + Counter-Rotating Funnel!)
	for bh in GameState.black_holes:
		var g := Node3D.new(); g.position = Vector3(float(bh["x"]), 1.25, float(bh["y"]))
		var core := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.95; sm.height = 1.9
		core.mesh = sm; core.material_override = _make_std_mat(Color("#030108"), 0.05, 0.0)
		g.add_child(core)
		var r1 := _make_anime_mesh(vfx_meshes.shock_cone, Color("#7b2cbf"), Color("#00f5ff"), Color("#080114"), 0.1, 0.92, Vector2(5.0, -2.0), Vector2(7.0, 2.5), 0.0, 0.0, 1.0)
		r1.scale = Vector3(2.8, 1.2, 2.8); r1.rotation = Vector3(0.45, t * 4.2, 0.25); g.add_child(r1)
		var r2 := _make_anime_mesh(vfx_meshes.shock_cone, Color("#ff006e"), Color("#c77dff"), Color("#080114"), 0.15, 0.85, Vector2(-5.5, 2.0), Vector2(7.0, 2.5), 0.0, 0.0, 1.0)
		r2.scale = Vector3(2.2, 1.0, 2.2); r2.rotation = Vector3(-0.55, -t * 5.0, -0.35); g.add_child(r2)
		var ring := _make_hd_vfx_disc(4.5 + sin(t * 10.0) * 0.35, "formation", Color("#9d4edd"), 0.92, 1.2, 4.5, Color("#00f5ff"), Color("#090218"), 0.0)
		g.add_child(ring); vfx_root.add_child(g); _transient_vfx.append(g)

	# 7. Debris & Temp Stone Walls
	var max_db := 14 if GameState.graphics_quality == "low" else 36
	for i in range(mini(GameState.debris.size(), max_db)):
		var db: Dictionary = GameState.debris[i]; var s := float(db["size"])
		_transient_vfx.append(_add_box(vfx_root, Vector3(s, s, s), Vector3(float(db["x"]), float(db["z"]), float(db["y"])), _make_std_mat(Color(db["color"]), 0.8), Vector3(float(db["rot_x"]), float(db["rot_y"]), 0.0)))
	for tw in GameState.temp_walls:
		var rise := minf(1.0, (7.0 - float(tw["timer"])) * 5.0 + 0.25); var h := 2.6 * rise
		var st_mat := _make_std_mat(Color("#69748c"), 0.82, 0.12, Color("#d4a238"), 0.38)
		var mon := _spawn_fbx_submesh("stone_monolith", h, st_mat)
		if mon != null:
			mon.position = Vector3(int(tw["tx"]) + 0.5, 0.0, int(tw["ty"]) + 0.5)
			vfx_root.add_child(mon); _transient_vfx.append(mon)
		else:
			_transient_vfx.append(_add_box(vfx_root, Vector3(0.96, h, 0.96), Vector3(int(tw["tx"]) + 0.5, h * 0.5, int(tw["ty"]) + 0.5), st_mat))

	# 8. Telegraphs
	for tg in GameState.telegraphs:
		var prog := clampf(1.0 - float(tg["timer"]) / maxf(0.05, float(tg["duration"])), 0.0, 1.0)
		var ring := _make_hd_vfx_disc(float(tg["radius"]) * 2.1, "formation", Color(tg["color"]), 0.88, 1.15, 1.5)
		ring.position = Vector3(float(tg["x"]), 0.11, float(tg["y"]))
		vfx_root.add_child(ring); _transient_vfx.append(ring)
		var fill := _make_hd_vfx_disc(float(tg["radius"]) * 2.0 * maxf(0.1, prog), "star_burst", Color(tg["color"]), 0.55, 1.12, 0.0)
		fill.position = Vector3(float(tg["x"]), 0.1, float(tg["y"]))
		vfx_root.add_child(fill); _transient_vfx.append(fill)

	# 9. Space-Shatter Rifts & Air-Step Rings (3D Mach Cone + Dark-Inked Formation Ring!)
	for gh in GameState.player["ghosts"]:
		var prog := clampf(1.0 - maxf(0.0, float(gh["life"])) / maxf(0.05, float(gh["max_life"])), 0.0, 1.0)
		var alpha := maxf(0.0, 1.0 - prog)
		var gpal := AnimeVfxMeshes.get_palette_for_color(Color(gh["color"]))
		if gh["kind"] == "rift":
			var grp := Node3D.new()
			grp.position = Vector3(float(gh["x"]), float(gh["z"]), float(gh["y"]))
			var spk := _make_anime_mesh(vfx_meshes.impact_spikes, gpal["outer"], gpal["inner"], gpal["ink"], prog, alpha, Vector2(4.0, 0.0), Vector2(4.0, 2.0), 0.0, 0.0, 0.0)
			spk.scale = Vector3.ONE * (1.2 + prog * 1.4)
			grp.add_child(spk)
			var sp := Sprite3D.new()
			sp.texture = tex_bank.vfx_textures["spatial_rift"]; sp.pixel_size = 0.044 * (1.0 + prog * 0.45); sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.modulate = Color(gpal["outer"].r, gpal["outer"].g, gpal["outer"].b, alpha * 0.95)
			grp.add_child(sp); vfx_root.add_child(grp); _transient_vfx.append(grp)
		else:
			var cone := _make_anime_mesh(vfx_meshes.shock_cone, gpal["outer"], gpal["inner"], gpal["ink"], prog, alpha * 0.9, Vector2(4.0, -1.5), Vector2(7.0, 2.0), 0.0, 0.0, 1.0)
			cone.position = Vector3(float(gh["x"]), float(gh["z"]), float(gh["y"]))
			cone.scale = Vector3(0.85 + prog * 1.4, 0.45, 0.85 + prog * 1.4)
			vfx_root.add_child(cone); _transient_vfx.append(cone)

	# 10. Flying Swords / Sect Orbitals
	var w_el: String = GameState.get_active_weapon()["element"]
	var orb_tex: Texture2D = tex_bank.sword_textures[w_el] if GameState.player["sect"] == "kiem_ton" else tex_bank.sect_orbital_textures[GameState.player["sect"]]
	for sw in GameState.flying_swords:
		var sp := Sprite3D.new()
		sp.texture = orb_tex; sp.pixel_size = 0.038; sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.position = Vector3(float(sw["x"]), 1.48 + sin(t * 5.0 + float(sw["angle"])) * 0.2, float(sw["y"]))
		vfx_root.add_child(sp); _transient_vfx.append(sp)

	# 11. Projectiles (Crisp Saturated Colors, NO Whiteout!)
	var active_proj := {}
	for pr in GameState.projectiles:
		active_proj[pr["id"]] = true
		if not _proj_nodes.has(pr["id"]):
			var sp := Sprite3D.new()
			var gl: String = pr["glyph"]
			sp.texture = tex_bank.sword_textures[pr["element"]] if (gl == "†" or gl == "⚔") else tex_bank.orb_textures.get(pr["element"], tex_bank.orb_textures["hoa"])
			sp.pixel_size = 0.058 if gl == "»" else 0.042; sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			var pc := Color(pr["color"]); sp.modulate = Color(pc.r, pc.g, pc.b, 1.0)
			vfx_root.add_child(sp); _proj_nodes[pr["id"]] = sp
		_proj_nodes[pr["id"]].position = Vector3(float(pr["x"]), 1.18, float(pr["y"]))
	for id in _proj_nodes.keys():
		if not active_proj.has(id): _proj_nodes[id].queue_free(); _proj_nodes.erase(id)

	# 12. Ground Loot
	var active_loot := {}
	for lo in GameState.ground_loot:
		active_loot[lo["id"]] = true
		if not _loot_nodes.has(lo["id"]):
			var sp := Sprite3D.new(); var kind: String = lo["kind"]
			sp.texture = tex_bank.sword_textures[lo["item"]["element"]] if (kind == "gear" and lo.has("item")) else tex_bank.orb_textures.get(kind, tex_bank.orb_textures["xp"])
			sp.pixel_size = 0.038 if kind == "gear" else 0.026; sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			vfx_root.add_child(sp); _loot_nodes[lo["id"]] = sp
		_loot_nodes[lo["id"]].position = Vector3(float(lo["x"]), 0.55 + sin(float(lo["bob_phase"])) * 0.16, float(lo["y"]))
	for id in _loot_nodes.keys():
		if not active_loot.has(id): _loot_nodes[id].queue_free(); _loot_nodes.erase(id)

	# 13. Spark Particles (Saturated Colorful Anime Embers!)
	var p_limit := mini(GameState.particles.size(), 28 if GameState.graphics_quality == "low" else 68)
	for i in range(p_limit):
		var pt: Dictionary = GameState.particles[i]
		var sp := Sprite3D.new(); sp.texture = tex_bank.orb_textures["hoa"]; sp.pixel_size = 0.017; sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		var c := Color(pt["color"])
		sp.modulate = Color(c.r, c.g, c.b, clampf(float(pt["life"]) / maxf(0.05, float(pt["max_life"])), 0.0, 0.95))
		sp.position = Vector3(float(pt["x"]), maxf(0.2, float(pt["z"]) + 0.5), float(pt["y"]))
		vfx_root.add_child(sp); _transient_vfx.append(sp)
