class_name Char25DSprite8Dir
extends Node3D
## 2.5D 8-Direction Codex-to-2D-Sprites Runtime Controller (S, SE, E, NE, N, NW, W, SW)
## Plays pre-baked transparent RGBA sheets rendered from our Nano-Banana-mapped 24-bone 3D humanoids!
## Only 2 triangles per character -> 55-60 FPS on GeForce 920M while showing true 8-direction front/side/back views!

const DIRECTIONS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const LOOPING_ANIMS := ["Idle", "Walk", "Meditate", "Ride"]

static var _shared_shader: Shader = null
static var _shared_quad: QuadMesh = null
static var _manifest_cache: Dictionary = {} # char_id -> Dictionary
static var _sheet_cache: Dictionary = {}    # path -> Texture2D

var char_id: String = ""
var pivot: Node3D = null
var quad_inst: MeshInstance3D = null
var shader_mat: ShaderMaterial = null
var shadow_disc: MeshInstance3D = null
var manifest: Dictionary = {}
var sheet_textures: Dictionary = {} # sheet_name -> Texture2D

var current_anim: String = "Idle"
var current_dir_idx: int = 0 # 0=S .. 7=SW
var _anim_time: float = 0.0
var _one_shot_timer: float = 0.0
var _hit_flash_val: float = 0.0
var _bound_sheet: String = ""

static func has_baked_8dir(id: String) -> bool:
	return FileAccess.file_exists("res://assets/textures/sprites_8dir/%s/manifest.json" % id)

static func _load_manifest(id: String) -> Dictionary:
	if _manifest_cache.has(id):
		return _manifest_cache[id]
	var p := "res://assets/textures/sprites_8dir/%s/manifest.json" % id
	if not FileAccess.file_exists(p):
		return {}
	var txt := FileAccess.get_file_as_string(p)
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		_manifest_cache[id] = parsed
		return parsed
	return {}

static func _load_sheet(path: String) -> Texture2D:
	if _sheet_cache.has(path):
		return _sheet_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tx = ResourceLoader.load(path)
		if tx is Texture2D:
			_sheet_cache[path] = tx
			return tx as Texture2D
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(path)) == OK:
		var itx := ImageTexture.create_from_image(img)
		_sheet_cache[path] = itx
		return itx
	return null

static func _ensure_shared() -> void:
	if _shared_shader == null:
		_shared_shader = load("res://shaders/char_25d_8dir.gdshader")
	if _shared_quad == null:
		_shared_quad = QuadMesh.new()
		_shared_quad.size = Vector2(3.15, 3.15)
		_shared_quad.center_offset = Vector3(0.0, 1.32, 0.0) # Anchor feet firmly at Y=0!

func setup_8dir(id: String, height_scale: float = 1.0) -> bool:
	_ensure_shared()
	char_id = id
	manifest = _load_manifest(id)
	if manifest.is_empty():
		return false
	for ch in get_children():
		ch.queue_free()
	sheet_textures.clear()
	_bound_sheet = ""

	var sheets_meta: Dictionary = manifest.get("sheets", {})
	for sname in sheets_meta.keys():
		var spath := "res://assets/textures/sprites_8dir/%s/%s" % [id, str(sheets_meta[sname]["file"])]
		var tx := _load_sheet(spath)
		if tx != null:
			sheet_textures[sname] = tx
	if sheet_textures.is_empty():
		return false

	pivot = Node3D.new()
	pivot.scale = Vector3.ONE * height_scale
	add_child(pivot)

	shader_mat = ShaderMaterial.new()
	shader_mat.shader = _shared_shader
	shader_mat.set_shader_parameter("u_alpha", 1.0)

	quad_inst = MeshInstance3D.new()
	quad_inst.mesh = _shared_quad
	quad_inst.material_override = shader_mat
	quad_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(quad_inst)

	# Crisp grounded contact shadow disc so 2.5D character feels planted on terrain
	var smesh := CylinderMesh.new()
	smesh.top_radius = 0.68; smesh.bottom_radius = 0.68; smesh.height = 0.02; smesh.radial_segments = 16
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.02, 0.03, 0.07, 0.50)
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shadow_disc = MeshInstance3D.new()
	shadow_disc.mesh = smesh
	shadow_disc.material_override = smat
	shadow_disc.position.y = 0.02
	shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_disc)

	play_anim("Idle", true)
	_apply_frame()
	return true

func apply_appearance(app: Dictionary) -> void:
	if shader_mat == null or app.is_empty():
		return
	var ml := Engine.get_main_loop() as SceneTree
	var xd := ml.root.get_node_or_null("XianxiaData") if (ml != null and ml.root != null) else null
	var def_app: Dictionary = xd.create_default_appearance(char_id) if (xd != null and xd.SECTS.has(char_id)) else {}
	var rhex := str(app.get("robe_color", ""))
	if not def_app.is_empty() and rhex != "" and rhex != str(def_app.get("robe_color", "")):
		shader_mat.set_shader_parameter("u_tint_color", Color(rhex))
		shader_mat.set_shader_parameter("u_tint_mix", 0.28)
	else:
		shader_mat.set_shader_parameter("u_tint_mix", 0.0)

func is_one_shot_playing() -> bool:
	return _one_shot_timer > 0.0

func play_anim(clip_name: String, force: bool = false) -> void:
	var anims: Dictionary = manifest.get("animations", {})
	var target := clip_name if anims.has(clip_name) else "Idle"
	if not anims.has(target):
		return
	if not force and current_anim == target:
		return
	if not force and _one_shot_timer > 0.0 and target in ["Idle", "Walk"]:
		return
	current_anim = target
	_anim_time = 0.0
	if not (target in LOOPING_ANIMS):
		var ameta: Dictionary = anims[target]
		_one_shot_timer = float(ameta.get("duration", 0.42))
	else:
		_one_shot_timer = 0.0
	_apply_frame()

func sync_camera_and_facing(cam: Camera3D, char_world_yaw: float) -> void:
	if cam == null or pivot == null:
		return
	# Billboard cleanly toward camera around Y axis (keeps vertical 2.5D silhouette crisp!)
	var to_cam := cam.global_position - global_position
	to_cam.y = 0.0
	var cam_yaw := atan2(to_cam.x, to_cam.z)
	if to_cam.length_squared() > 0.0001:
		pivot.rotation.y = cam_yaw

	# Compute camera-relative facing angle -> exact 8-direction row [S, SE, E, NE, N, NW, W, SW]
	# When char_world_yaw == cam_yaw, character faces directly toward camera -> Direction 0 ("S")!
	var rel := wrapf(char_world_yaw - cam_yaw, 0.0, TAU)
	current_dir_idx = int(floor((rel + PI / 8.0) / (TAU / 8.0))) % 8

func update_sprite(dt: float, hit_flash: bool = false) -> void:
	if _one_shot_timer > 0.0:
		_one_shot_timer = maxf(0.0, _one_shot_timer - dt)
	_anim_time += dt
	_hit_flash_val = 1.0 if hit_flash else maxf(0.0, _hit_flash_val - dt * 7.5)
	if shader_mat != null:
		shader_mat.set_shader_parameter("u_hit_flash", _hit_flash_val)
		shader_mat.set_shader_parameter("u_breath_amp", 0.015 if current_anim in ["Idle", "Meditate"] else 0.0)
	_apply_frame()

func _apply_frame() -> void:
	if shader_mat == null or manifest.is_empty():
		return
	var anims: Dictionary = manifest.get("animations", {})
	if not anims.has(current_anim):
		return
	var ameta: Dictionary = anims[current_anim]
	var sname: String = str(ameta["sheet"])
	var sheets_meta: Dictionary = manifest.get("sheets", {})
	if not sheets_meta.has(sname) or not sheet_textures.has(sname):
		return
	if _bound_sheet != sname:
		shader_mat.set_shader_parameter("u_sheet", sheet_textures[sname])
		_bound_sheet = sname

	var smeta: Dictionary = sheets_meta[sname]
	var cols: int = maxi(1, int(smeta["cols"]))
	var rows: int = maxi(1, int(smeta["rows"]))
	var start_col: int = int(ameta["start_col"])
	var frame_count: int = maxi(1, int(ameta["frames"]))
	var fps: float = maxf(1.0, float(ameta.get("fps", 10.0)))
	var f_idx: int = int(floor(_anim_time * fps))
	if current_anim in LOOPING_ANIMS:
		f_idx = f_idx % frame_count
	else:
		f_idx = mini(frame_count - 1, f_idx)

	var col: int = start_col + f_idx
	var row: int = clampi(current_dir_idx, 0, rows - 1)
	var du := 1.0 / float(cols)
	var dv := 1.0 / float(rows)
	shader_mat.set_shader_parameter("u_region", Vector4(float(col) * du, float(row) * dv, du, dv))
