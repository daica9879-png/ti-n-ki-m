class_name FlipbookBurst3D
extends MeshInstance3D

const FLIPBOOK_SHADER := preload("res://shaders/vfx_flipbook_hdr.gdshader")

var _duration: float = 0.65
var _elapsed: float = 0.0
var _loop_count: int = 1
var _current_loop: int = 0
var _start_scale: float = 1.0
var _end_scale: float = 1.25
var _follow_node: Node3D = null
var _follow_offset: Vector3 = Vector3.ZERO
var _mat: ShaderMaterial = null
var _light: OmniLight3D = null
var _light_peak: float = 0.0
var _sparks: GPUParticles3D = null
var _finishing: bool = false

static func spawn(
	parent: Node,
	pos: Vector3,
	tex: Texture2D,
	size: float = 4.0,
	duration: float = 0.65,
	tint: Color = Color(0.75, 0.96, 1.0),
	hdr: float = 2.4,
	billboard: bool = true,
	flat_ground: bool = false,
	start_scale: float = 0.85,
	end_scale: float = 1.25,
	loop_count: int = 1,
	with_sparks: bool = true,
	light_energy: float = 2.5,
	follow: Node3D = null,
	follow_offset: Vector3 = Vector3.ZERO
) -> FlipbookBurst3D:
	var fx := FlipbookBurst3D.new()
	fx._duration = maxf(0.08, duration)
	fx._loop_count = maxi(1, loop_count)
	fx._start_scale = start_scale
	fx._end_scale = end_scale
	fx._follow_node = follow
	fx._follow_offset = follow_offset
	fx._light_peak = minf(light_energy * 0.25, 1.1)

	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	fx.mesh = q
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = FLIPBOOK_SHADER
	mat.set_shader_parameter("flipbook_tex", tex)
	mat.set_shader_parameter("cols", 4)
	mat.set_shader_parameter("rows", 4)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("hdr_intensity", minf(hdr * 0.68, 1.6))
	mat.set_shader_parameter("opacity", 1.0)
	mat.set_shader_parameter("billboard_enabled", 1.0 if (billboard and not flat_ground) else 0.0)
	fx.material_override = mat
	fx._mat = mat

	parent.add_child(fx)
	fx.global_position = pos
	if flat_ground:
		fx.rotation_degrees = Vector3(-90.0, randf_range(0.0, 360.0), 0.0)
	fx.scale = Vector3.ONE * start_scale

	if light_energy > 0.01:
		var light := OmniLight3D.new()
		light.light_color = tint
		light.light_energy = 0.0
		light.omni_range = maxf(5.0, size * 1.6)
		fx.add_child(light)
		fx._light = light

	if with_sparks:
		fx._sparks = _build_sparks(tint, size * 0.45)
		fx.add_child(fx._sparks)
		fx._sparks.restart()

	return fx

static func _build_sparks(tint: Color, radius: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = 26
	p.lifetime = 0.55
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 12, 16))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = maxf(0.3, radius * 0.4)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 165.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 9.5
	pm.gravity = Vector3(0, -6.5, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 0.08
	pm.scale_max = 0.22

	var grad := Gradient.new()
	grad.set_color(0, Color(tint.r * 2.2, tint.g * 2.2, tint.b * 2.2, 1.0))
	grad.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm

	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = false
	p.draw_pass_1 = q
	p.material_override = mat
	return p

func _process(delta: float) -> void:
	if _follow_node != null and is_instance_valid(_follow_node):
		global_position = _follow_node.global_position + _follow_offset

	if _finishing:
		return

	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	if _mat:
		_mat.set_shader_parameter("progress", t)
		var fade_out := 1.0 if _current_loop < _loop_count - 1 else (1.0 - smoothstep(0.82, 1.0, t))
		_mat.set_shader_parameter("opacity", fade_out)

	var s := lerpf(_start_scale, _end_scale, t)
	scale = Vector3.ONE * s

	if _light and is_instance_valid(_light):
		var pulse := sin(t * PI)
		_light.light_energy = _light_peak * pulse

	if _elapsed >= _duration:
		_current_loop += 1
		if _current_loop < _loop_count:
			_elapsed = 0.0
		else:
			_begin_teardown()

func _begin_teardown() -> void:
	_finishing = true
	visible = false
	if _light and is_instance_valid(_light):
		_light.light_energy = 0.0
	if _sparks and is_instance_valid(_sparks):
		_sparks.emitting = false
		await get_tree().create_timer(0.45).timeout
	if is_instance_valid(self):
		queue_free()
