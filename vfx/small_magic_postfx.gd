extends CanvasLayer
## One screen copy while an impact is active. The HUD is on a higher layer.
const SEAL := preload("res://vfx/procedural_sigil_3d.gd")
const FX := preload("res://vfx/spell_volume.gd")
const PAPER := {"blade":"#FFE690","fire":"#FF9A45","ice":"#BAF3FF","wood":"#99FFCB"}
var _mat := ShaderMaterial.new()
var _screen := ColorRect.new()
var _frame: SubViewport
var _mirror: Camera3D
var _elapsed := 0.0
var _domain := 0.0
var _peak := 0.0

func _ready() -> void:
	layer = 1
	_mat.shader = preload("res://shaders/small_magic_postfx.gdshader")
	_screen.material = _mat
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# GLES3 in 4.3 can return black from a canvas screen copy. Render the same
	# World3D directly to a texture during the cut, with the main 3D pass off.
	if RenderingServer.get_rendering_device() == null and DisplayServer.get_name() != "headless":
		_frame = SubViewport.new()
		_frame.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_frame.world_3d = get_viewport().world_3d
		add_child(_frame)
		_mirror = Camera3D.new()
		_frame.add_child(_mirror)
		var gl_shader := Shader.new()
		gl_shader.code = _mat.shader.code.replace("hint_screen_texture, ", "")
		_mat.shader = gl_shader
		_mat.set_shader_parameter("screen_texture",_frame.get_texture())
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clear()
	Events.zone_changed.connect(func(_id,_zone): _clear())
	Events.art_charge.connect(_charge)
	Events.art_impact.connect(_impact)

func _clear() -> void:
	_domain = 0.0
	if _frame:
		_frame.render_target_update_mode = SubViewport.UPDATE_DISABLED
		get_viewport().disable_3d = false
	hide()
	set_process(false)

func _charge(slot: String, school: String, point: Vector3, duration: float) -> void:
	var seal := SEAL.new()
	get_tree().current_scene.add_child(seal)
	var radius := 3.7 if slot == "r" else 2.1
	seal.inscribe(point,radius,Color("#FF5844" if slot == "b" else PAPER[school]),duration)
	Events.surface_struck.emit(point,radius,Color(0,0,0,0.68))
	if slot in ["r","b"]:
		Events.sky_gust.emit(1.0)

func _impact(slot: String, school: String, point: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var center := Vector2(0.5,0.5)
	if not camera.is_position_behind(point):
		center = camera.unproject_position(point) / get_viewport().get_visible_rect().size
	var tint := Color(PAPER[school])
	_mat.set_shader_parameter("center",center.clamp(Vector2(0.15,0.15),Vector2(0.85,0.85)))
	_mat.set_shader_parameter("ink",Vector3.ZERO if school == "fire" else Vector3(0.051,0.071,0.18))
	_mat.set_shader_parameter("paper",Vector3(tint.r,tint.g,tint.b))
	_mat.set_shader_parameter("cleave",float(school == "blade"))
	_mat.set_shader_parameter("u_lens",1.0 if school == "ice" else 0.22)
	_elapsed = 0.0
	_peak = 0.08 if slot == "r" else (0.04 if slot == "q" else 0.06)
	if slot == "r":
		_domain = 1.35
	Events.hitstop_requested.emit(_peak,0.06)
	Events.camera_trauma_requested.emit(0.17 if slot == "q" else 0.3)
	show()
	set_process(true)
	_update_frame()
	_sparks(point,tint)

func _process(delta: float) -> void:
	_elapsed += delta / maxf(Engine.time_scale,0.02)
	_domain = maxf(0.0,_domain - delta)
	_update_frame()
	if _elapsed >= 0.46 and _domain <= 0.0:
		_clear()

func _exit_tree() -> void:
	if _frame:
		get_viewport().disable_3d = false

func _update_frame() -> void:
	if _frame:
		var camera := get_viewport().get_camera_3d()
		if camera:
			_frame.size = Vector2i(get_viewport().get_texture().get_size())
			_mirror.global_transform = camera.global_transform
			_mirror.projection = camera.projection
			_mirror.size = camera.size
			_mirror.fov = camera.fov
			_mirror.far = camera.far
			_mirror.near = camera.near
			_mirror.h_offset = camera.h_offset
			_mirror.v_offset = camera.v_offset
			_frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			get_viewport().disable_3d = true
	_mat.set_shader_parameter("impact",1.0 - smoothstep(_peak * 0.68,_peak + 0.032,_elapsed))
	_mat.set_shader_parameter("phase",minf(_elapsed / 0.46,1.0))
	_mat.set_shader_parameter("domain",smoothstep(0.0,0.72,_domain)*0.93)

func _sparks(point: Vector3,tint: Color) -> void:
	var embers := Node3D.new()
	get_tree().current_scene.add_child(embers)
	embers.global_position = point
	var fade := embers.create_tween().set_parallel()
	for i in 18:
		var d := Vector3(cos(i*2.4),0.0,sin(i*2.4))
		var mote := FX.gem(embers,d * 0.85,Vector3(0.045,0.12,0.045),tint if i%3 else FX.INK)
		var end := d * (1.3 + (i%5)*0.62) + Vector3.UP * (0.6 + (i%7)*0.36)
		fade.tween_property(mote,"position",end,0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fade.tween_property(mote,"scale",Vector3.ONE*0.001,0.61).set_delay(0.24)
	fade.chain().tween_callback(embers.queue_free)
