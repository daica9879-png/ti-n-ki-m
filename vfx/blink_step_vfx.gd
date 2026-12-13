class_name BlinkStepVFX
extends Node3D
## Short-lived traces of the cultivator's body arts: the after-image left at
## each Thuấn Bộ blink, the thread of light joining two blinks, and the burst
## of cloud under the feet when an air-step kicks off.

const GHOST_SHADER := preload("res://shaders/ascent/blink_ghost.gdshader")

static var _ghost_mesh: CapsuleMesh
static var _streak_mesh: BoxMesh
static var _puff_mesh: SphereMesh

var _life := 0.3
var _age := 0.0
var _mat: ShaderMaterial
var _drift := Vector3.ZERO
var _swell := Vector3.ZERO

static func _meshes() -> void:
	if _ghost_mesh != null:
		return
	_ghost_mesh = CapsuleMesh.new()
	_ghost_mesh.radius = 0.34
	_ghost_mesh.height = 1.8
	_ghost_mesh.radial_segments = 14
	_ghost_mesh.rings = 6
	_streak_mesh = BoxMesh.new()
	_streak_mesh.size = Vector3(0.05, 0.05, 1.0)
	_puff_mesh = SphereMesh.new()
	_puff_mesh.radius = 0.5
	_puff_mesh.height = 0.5
	_puff_mesh.radial_segments = 12
	_puff_mesh.rings = 5

static func _spawn(parent: Node, mesh: Mesh, tint: Color, energy: float, life: float) -> BlinkStepVFX:
	var fx := BlinkStepVFX.new()
	fx._life = life
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("life", 1.0)
	mi.material_override = mat
	fx._mat = mat
	fx.add_child(mi)
	parent.add_child(fx)
	return fx

## Freeze the current pose without duplicating animations, scripts or textures.
static func _freeze_rig(source: Skeleton3D, fx: BlinkStepVFX) -> Skeleton3D:
	var frozen := Skeleton3D.new()
	for i in source.get_bone_count():
		frozen.add_bone(source.get_bone_name(i))
	for i in source.get_bone_count():
		frozen.set_bone_parent(i, source.get_bone_parent(i))
		frozen.set_bone_rest(i, source.get_bone_rest(i))
		frozen.set_bone_pose_position(i, source.get_bone_pose_position(i))
		frozen.set_bone_pose_rotation(i, source.get_bone_pose_rotation(i))
		frozen.set_bone_pose_scale(i, source.get_bone_pose_scale(i))
	fx.add_child(frozen)
	frozen.global_transform = source.global_transform
	return frozen

static func ghost(parent: Node, feet: Vector3, yaw: float, tint: Color, model: Node3D = null) -> void:
	_meshes()
	var fx := _spawn(parent, _ghost_mesh, tint, 2.2, 0.34)
	fx.global_position = feet + Vector3(0.0, 0.95, 0.0)
	fx.rotation.y = yaw
	var fallback := fx.get_child(0) as MeshInstance3D
	if is_instance_valid(model):
		var rigs := {}
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			parts.append(model)
		for part in parts:
			var src := part as MeshInstance3D
			if not src.is_visible_in_tree() or not src.mesh is ArrayMesh:
				continue
			var copy := MeshInstance3D.new()
			copy.mesh = src.mesh
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copy.material_override = fx._mat
			var rig := src.get_node_or_null(src.skeleton) as Skeleton3D
			if rig != null and src.skin != null:
				if not rigs.has(rig):
					rigs[rig] = _freeze_rig(rig, fx)
				copy.skin = src.skin
				copy.skeleton = NodePath("..")
				rigs[rig].add_child(copy)
			else:
				fx.add_child(copy)
			copy.global_transform = src.global_transform
			fallback.visible = false
	if fallback.visible:
		fx._swell = Vector3(0.4, 0.1, 0.4)
	else:
		fallback.free()
		fx._mat.set_shader_parameter("body_origin", feet.y)
		fx._mat.set_shader_parameter("snapshot", true)

## Thread of light from one blink to the next, at chest height.
static func streak(parent: Node, from_feet: Vector3, to_feet: Vector3, tint: Color) -> void:
	_meshes()
	var a := from_feet + Vector3(0.0, 1.1, 0.0)
	var b := to_feet + Vector3(0.0, 1.1, 0.0)
	var span := a.distance_to(b)
	if span < 0.2:
		return
	var fx := _spawn(parent, _streak_mesh, tint, 3.2, 0.22)
	fx.global_position = (a + b) * 0.5
	fx.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	fx.scale = Vector3(1.0, 1.0, span)
	fx._swell = Vector3(-1.2, -1.2, 0.0)

## Ring of cloud kicked out under the feet by an air-step; `power` 1..3.
static func cloud_kick(parent: Node, feet: Vector3, power: int) -> void:
	_meshes()
	var count := 6 + power * 3
	var reach := 0.9 + float(power) * 0.55
	for i in count:
		var ang := TAU * float(i) / float(count)
		var fx := _spawn(parent, _puff_mesh, Color(0.86, 0.93, 1.0), 0.9, 0.45 + 0.08 * float(power))
		fx.global_position = feet + Vector3(cos(ang) * reach * 0.4, -0.1, sin(ang) * reach * 0.4)
		fx.scale = Vector3.ONE * (0.6 + 0.2 * float(power))
		fx._drift = Vector3(cos(ang) * reach, -0.25, sin(ang) * reach) * 1.6
		fx._swell = Vector3.ONE * 0.9

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / _life, 0.0, 1.0)
	if _mat:
		_mat.set_shader_parameter("life", 1.0 - k)
	global_position += _drift * delta
	scale = (scale + _swell * delta).max(Vector3.ONE * 0.04)
	if _age >= _life:
		queue_free()
