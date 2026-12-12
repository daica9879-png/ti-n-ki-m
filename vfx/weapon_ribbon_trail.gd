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
	# Close four faces around each pair of samples so a side view keeps its width.
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	var previous_color := Color.TRANSPARENT
	for i in range(_samples.size()):
		var sample := _samples[i]
		var fraction := float(i) / (_samples.size() - 1)
		var fade := fraction * (1.0 - float(sample.age) / 0.28)
		var center: Vector3 = sample.pos
		var top: Vector3 = sample.up
		var along: Vector3 = _samples[mini(i + 1, _samples.size() - 1)].pos - _samples[maxi(i - 1, 0)].pos
		var normal := along.cross(top).normalized()
		if normal.is_zero_approx():
			normal = Vector3.RIGHT
		var width := half_width * fraction
		var cross_section := PackedVector3Array([center + top * width, center + normal * width * 0.26,
			center - top * width, center - normal * width * 0.26])
		var color := Color(trail_color, fade * 0.58)
		if i > 0:
			for face in range(4):
				var next := (face + 1) % 4
				_imm.surface_set_color(previous_color)
				_imm.surface_add_vertex(previous[face])
				_imm.surface_add_vertex(previous[next])
				_imm.surface_set_color(color)
				_imm.surface_add_vertex(cross_section[face])
				_imm.surface_add_vertex(cross_section[face])
				_imm.surface_add_vertex(cross_section[next])
				_imm.surface_set_color(previous_color)
				_imm.surface_add_vertex(previous[next])
		previous = cross_section
		previous_color = color
	_imm.surface_end()
