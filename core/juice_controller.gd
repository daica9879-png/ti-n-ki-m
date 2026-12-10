class_name JuiceController
extends Node

var _trauma: float = 0.0
var _decay: float = 1.9
var _max_offset: Vector2 = Vector2(0.32, 0.24)
var _time: float = 0.0
var _hitstop_tokens: int = 0
var _camera: Camera3D = null

func _ready() -> void:
	Events.camera_trauma_requested.connect(add_trauma)
	Events.hitstop_requested.connect(trigger_hitstop)

func bind_camera(cam: Camera3D) -> void:
	_camera = cam

func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)

func trigger_hitstop(duration: float, scale_val: float = 0.06) -> void:
	_hitstop_tokens += 1
	Engine.time_scale = clampf(scale_val, 0.02, 1.0)
	var timer := get_tree().create_timer(duration, true, false, true)
	await timer.timeout
	_hitstop_tokens = maxi(0, _hitstop_tokens - 1)
	if _hitstop_tokens == 0:
		Engine.time_scale = 1.0

func _process(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	_time += delta * 28.0
	if _trauma > 0.0:
		var shake := _trauma * _trauma
		_camera.h_offset = sin(_time * 1.7) * _max_offset.x * shake
		_camera.v_offset = cos(_time * 2.3) * _max_offset.y * shake
		_trauma = maxf(0.0, _trauma - _decay * delta)
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0
