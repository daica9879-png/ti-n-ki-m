class_name RealmAmbience
extends Node3D
## Living touches for the twin realms: cranes wheeling over Thiên Giới's
## palace (crows round the Ma Giới keep), lightning in the storm over Ma Giới
## with matching sky flashes, and the slow spin of the halo and the rift debris.

const CRANE_SHADER := preload("res://shaders/realm/realm_crane.gdshader")
const SPIN_RATE := 0.05

var side := RealmLayout.CELESTIAL
var _flock: MultiMesh
## One animated model per bird once the tg_crane / mg_crow slot is supplied.
var _flock_nodes: Array[Node3D] = []
var _paths: Array[Dictionary] = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _bolt: MeshInstance3D
var _bolt_light: OmniLight3D
var _flash := 0.0
var _next_strike := 3.0
var _spinners: Array[Node3D] = []
var _world_env: WorldEnvironment

func setup(p_side: int, lay: RealmLayout) -> void:
	side = p_side
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 6060 + side
	_build_flock(lay)
	_build_lightning()

func _build_flock(lay: RealmLayout) -> void:
	var demon := side == RealmLayout.DEMON
	var mesh := RealmMeshes.bird(
		Color(0.10, 0.08, 0.10) if demon else Color(0.96, 0.95, 0.92),
		Color(0.04, 0.03, 0.04) if demon else Color(0.08, 0.08, 0.09),
		Color(0.65, 0.05, 0.04) if demon else Color(0.85, 0.08, 0.06),
		0.45 if demon else 0.95)
	var mat := ShaderMaterial.new()
	mat.shader = CRANE_SHADER
	mat.set_shader_parameter("beat", 7.5 if demon else 3.6)
	mat.set_shader_parameter("sweep", 0.6 if demon else 0.85)
	_flock = MultiMesh.new()
	_flock.transform_format = MultiMesh.TRANSFORM_3D
	_flock.use_custom_data = true
	_flock.use_colors = true
	_flock.mesh = mesh
	var count := 18 if demon else 14
	_flock.instance_count = count
	var centre := Vector3(74.0, 92.0, 0.0) if demon else Vector3(0.0, 58.0, -30.0)
	for i in count:
		var flock_centre := centre
		if i >= count - 4:
			var isl := lay.islands[_rng.randi_range(1, lay.islands.size() - 1)]
			var c: Vector2 = isl.c
			flock_centre = Vector3(c.x, float(isl.y) + 30.0, c.y)
		_paths.append({
			"centre": flock_centre,
			"radius": _rng.randf_range(35.0, 120.0),
			"speed": _rng.randf_range(0.12, 0.22) * (1.0 if i % 3 else -1.0),
			"phase": _rng.randf() * TAU,
			"lift": _rng.randf_range(-12.0, 18.0),
			"scale": _rng.randf_range(1.6, 2.4) if demon else _rng.randf_range(2.2, 3.0),
		})
		_flock.set_instance_custom_data(i, Color(_rng.randf(), 0, 0, 0))
		_flock.set_instance_color(i, Color.WHITE)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Flock"
	mmi.multimesh = _flock
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	var slot := "mg_crow" if demon else "tg_crane"
	if RealmModels.has(slot):
		mmi.visible = false
		for i in count:
			var n := RealmModels.scene(slot)
			add_child(n)
			_flock_nodes.append(n)
	_update_flock()

func _build_lightning() -> void:
	_bolt = MeshInstance3D.new()
	_bolt.name = "Lightning"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(2.2, 2.0, 3.6)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	_bolt.material_override = mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)
	_bolt_light = OmniLight3D.new()
	_bolt_light.light_color = Color(0.75, 0.7, 1.0)
	_bolt_light.omni_range = 700.0
	_bolt_light.light_energy = 0.0
	add_child(_bolt_light)

func _process(delta: float) -> void:
	_t += delta
	_update_flock()
	if _spinners.is_empty():
		for n in get_tree().get_nodes_in_group("realm_spin"):
			if get_parent().is_ancestor_of(n):
				_spinners.append(n as Node3D)
	for n in _spinners:
		n.rotate_object_local(Vector3.UP, delta * SPIN_RATE)
	if _t >= _next_strike:
		_strike()
		_next_strike = _t + _rng.randf_range(2.5, 7.0)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_bolt.visible = _flash > 0.25
	_bolt_light.light_energy = _flash * 9.0
	var sky := _sky_material()
	if sky != null:
		sky.set_shader_parameter("flash", _flash)

## The realm sky is swapped in by RealmZones.apply_environment; read it
## through the WorldEnvironment each time so a graphics-preset toggle that
## rebuilds it is followed.
func _sky_material() -> ShaderMaterial:
	if _world_env == null or not is_instance_valid(_world_env):
		var envs := get_tree().root.find_children("*", "WorldEnvironment", true, false)
		if envs.is_empty():
			return null
		_world_env = envs[0] as WorldEnvironment
	var env := _world_env.environment
	if env == null or env.sky == null:
		return null
	return env.sky.sky_material as ShaderMaterial

func _update_flock() -> void:
	for i in _paths.size():
		var p: Dictionary = _paths[i]
		var a: float = float(p.phase) + _t * float(p.speed)
		var r: float = p.radius
		var c: Vector3 = p.centre
		var pos := c + Vector3(cos(a) * r, float(p.lift) + sin(a * 2.3) * 6.0, sin(a) * r)
		var vel := Vector3(-sin(a), 0.0, cos(a)) * signf(float(p.speed))
		if not _flock_nodes.is_empty():
			_flock_nodes[i].global_transform = Transform3D(Basis.looking_at(vel, Vector3.UP, true), pos)
			continue
		var basis := Basis.looking_at(vel, Vector3.UP)
		basis = basis.rotated(vel, -0.35 * signf(float(p.speed)))
		_flock.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * float(p.scale)), pos))

## A forked bolt in the Ma Giới storm: over the fortress when standing in Ma
## Giới, around the rift and the far continent when standing in Thiên Giới.
func _strike() -> void:
	var origin: Vector3
	if side == RealmLayout.DEMON:
		origin = Vector3(_rng.randf_range(-250.0, 500.0), 0.0, _rng.randf_range(-450.0, 450.0))
	else:
		origin = Vector3(_rng.randf_range(820.0, 1900.0), 0.0, _rng.randf_range(-500.0, 400.0))
	var top := origin + Vector3(0.0, _rng.randf_range(230.0, 320.0), 0.0)
	var bottom := origin + Vector3(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-40.0, 30.0), _rng.randf_range(-40.0, 40.0))
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var eye := cam.global_position if cam else Vector3.ZERO
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_bolt_path(im, top, bottom, 4.0, 14, eye)
	for k in 2:
		var from := top.lerp(bottom, _rng.randf_range(0.25, 0.6))
		var to := from + Vector3(_rng.randf_range(-90.0, 90.0), -_rng.randf_range(60.0, 140.0), _rng.randf_range(-90.0, 90.0))
		_bolt_path(im, from, to, 2.0, 7, eye)
	im.surface_end()
	_bolt.mesh = im
	_bolt_light.position = top.lerp(bottom, 0.4)
	_flash = 1.0

func _bolt_path(im: ImmediateMesh, a: Vector3, b: Vector3, width: float, segs: int, eye: Vector3) -> void:
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(b, t)
		if i < segs:
			p += Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1.0, 1.0)) * a.distance_to(b) * 0.06
		var along := (p - prev).normalized()
		var side_v := along.cross((eye - prev).normalized()).normalized() * width * (1.0 - t * 0.6)
		im.surface_add_vertex(prev - side_v)
		im.surface_add_vertex(prev + side_v)
		im.surface_add_vertex(p + side_v)
		im.surface_add_vertex(prev - side_v)
		im.surface_add_vertex(p + side_v)
		im.surface_add_vertex(p - side_v)
		prev = p
