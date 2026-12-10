class_name FloatingText3D
extends Label3D

var _vel: Vector3 = Vector3(0.0, 2.2, 0.0)
var _life: float = 0.75
var _elapsed: float = 0.0

static func spawn(parent: Node, pos: Vector3, text_str: String, col: Color, font_px: int = 38) -> FloatingText3D:
	var lb := FloatingText3D.new()
	lb.text = text_str
	lb.font_size = font_px
	lb.outline_size = 8
	lb.outline_modulate = Color(0.05, 0.06, 0.1, 0.95)
	lb.modulate = col
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.pixel_size = 0.0085
	lb._vel = Vector3(randf_range(-0.9, 0.9), randf_range(2.2, 3.1), randf_range(-0.5, 0.5))
	parent.add_child(lb)
	lb.global_position = pos + Vector3(0.0, 1.35, 0.0)
	return lb

func _process(delta: float) -> void:
	_elapsed += delta
	global_position += _vel * delta
	_vel.y -= 3.6 * delta
	var t := clampf(_elapsed / _life, 0.0, 1.0)
	var sc := 1.25 if t < 0.15 else lerpf(1.25, 0.9, (t - 0.15) / 0.85)
	scale = Vector3.ONE * sc
	modulate.a = 1.0 - smoothstep(0.55, 1.0, t)
	if _elapsed >= _life:
		queue_free()
