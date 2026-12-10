class_name WeaponRibbonTrail
extends MeshInstance3D
## 3D Glowing HDR Weapon / Sword-Qi Ribbon Trail (ImmediateMesh, fused from ti-n-ki-m)!
## Leaves a smooth luminous arc behind the hero's weapon socket during attacks, dashes & aerial flight!

const MAX_POINTS := 16

var trail_color: Color = Color(0.42, 0.95, 1.0)
var emitting: bool = true
var half_width: float = 0.24

var _imm: ImmediateMesh = null
var _mat: StandardMaterial3D = null
var _samples: Array[Dictionary] = [] # {pos: Vector3, up: Vector3, age: float}
var _emit_timer: float = 0.0

func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_imm = ImmediateMesh.new()
	mesh = _imm
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	material_override = _mat

func pulse_swing(col: Color, duration: float = 0.42, width: float = 0.34) -> void:
	trail_color = col
	half_width = width
	_emit_timer = maxf(_emit_timer, duration)

func push_sample(world_pos: Vector3, tangent_up: Vector3, delta: float) -> void:
	if _emit_timer > 0.0:
		_emit_timer = maxf(0.0, _emit_timer - delta)

	# Age and prune existing samples
	var next_s: Array[Dictionary] = []
	for s in _samples:
		var age: float = float(s["age"]) + delta
		if age < 0.28:
			s["age"] = age
			next_s.append(s)
	_samples = next_s

	if emitting and _emit_timer > 0.0:
		if _samples.is_empty() or (world_pos - (_samples[-1]["pos"] as Vector3)).length() > 0.12:
			_samples.append({"pos": world_pos, "up": tangent_up.normalized(), "age": 0.0})
			if _samples.size() > MAX_POINTS:
				_samples.pop_front()

	_rebuild_mesh()

func _rebuild_mesh() -> void:
	_imm.clear_surfaces()
	if _samples.size() < 2:
		return
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _samples.size()
	for i in range(n):
		var s: Dictionary = _samples[i]
		var t := float(i) / float(n - 1) # 0 tail -> 1 head
		var fade := t * (1.0 - clampf(float(s["age"]) / 0.28, 0.0, 1.0))
		var w := half_width * t
		var p: Vector3 = s["pos"] as Vector3
		var u: Vector3 = (s["up"] as Vector3) * w
		var c_head := Color(trail_color.r * 1.85, trail_color.g * 1.85, trail_color.b * 1.85, fade * 0.88)
		var c_edge := Color(trail_color.r * 1.2, trail_color.g * 1.2, trail_color.b * 1.2, fade * 0.25)
		_imm.surface_set_color(c_head)
		_imm.surface_add_vertex(p + u)
		_imm.surface_set_color(c_edge)
		_imm.surface_add_vertex(p - u)
	_imm.surface_end()
