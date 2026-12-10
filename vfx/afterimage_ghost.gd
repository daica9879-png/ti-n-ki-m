class_name AfterimageGhost
extends MeshInstance3D

const GHOST_SHADER := preload("res://shaders/afterimage_ghost.gdshader")

var _duration: float = 0.28
var _elapsed: float = 0.0
var _mat: ShaderMaterial = null

static func spawn(
	parent: Node,
	pos: Vector3,
	tex: Texture2D,
	world_size: float = 2.0,
	flip_h: bool = false,
	color: Color = Color(0.35, 0.95, 1.0),
	duration: float = 0.28
) -> AfterimageGhost:
	var g := AfterimageGhost.new()
	g._duration = maxf(0.08, duration)
	var q := QuadMesh.new()
	q.size = Vector2(world_size, world_size)
	g.mesh = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("sprite_tex", tex)
	mat.set_shader_parameter("ghost_color", color)
	mat.set_shader_parameter("hdr_intensity", 2.0)
	mat.set_shader_parameter("fade", 0.78)
	mat.set_shader_parameter("flip_x", 1.0 if flip_h else 0.0)
	g.material_override = mat
	g._mat = mat

	parent.add_child(g)
	g.global_position = pos
	return g

func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	if _mat:
		_mat.set_shader_parameter("fade", (1.0 - t) * 0.78)
	scale = Vector3.ONE * lerpf(1.0, 1.12, t)
	if _elapsed >= _duration:
		queue_free()
