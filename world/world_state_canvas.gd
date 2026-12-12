extends Node
## World-space paint. Unfiltered bytes keep the alpha channel independent of RGB.
const RESOLUTION := 256
const PUSH_NAMES := [&"u_push_0", &"u_push_1", &"u_push_2", &"u_push_3"]
var _image := Image.create(RESOLUTION, RESOLUTION, false, Image.FORMAT_RGBA8)
var _texture: ImageTexture
var _extent := 64.0
var _origin := Vector2.ZERO
var _mobile := false
var _active := {}
var _clock := 0.0
var _player: Node3D
var _boss: Node3D
var _pushes := [Vector4.ZERO, Vector4.ZERO]

func setup(player: Node3D) -> void:
	_player = player
	_image.fill(Color(0, 0, 0, 0))
	_texture = ImageTexture.create_from_image(_image)
	Events.surface_created.connect(_bind)
	Events.surface_struck.connect(_paint)
	Events.zone_changed.connect(_clear)

func _bind(mat: ShaderMaterial, extent: float) -> void:
	_extent = minf(extent, 128.0) if extent > 512.0 else extent
	mat.set_shader_parameter("tState", _texture)
	mat.set_shader_parameter("state_extent", _extent)

func _clear(_id: String, zone: Dictionary) -> void:
	_mobile = zone.get("biome") == "frontier"
	_extent = 128.0 if _mobile else float(zone.get("half_extent", 64.0))
	_origin = Vector2.ZERO
	RenderingServer.global_shader_parameter_set("surface_origin",_origin)
	_image.fill(Color(0, 0, 0, 0))
	_texture.update(_image)
	_active.clear()
	_pushes.fill(Vector4.ZERO)
	_boss = null

## Shift in whole texels, retaining active marks at their world positions.
func recenter() -> void:
	if not _mobile:
		return
	var p := Vector2(_player.global_position.x,_player.global_position.z)
	if p.distance_squared_to(_origin) < 48.0*48.0:
		return
	var next := p.snapped(Vector2(32,32))
	var shift := Vector2i(_origin-next)
	_origin = next
	RenderingServer.global_shader_parameter_set("surface_origin",next)
	if _active.is_empty():
		return
	var kept := {}
	_image.fill(Color(0,0,0,0))
	for key: Vector2i in _active:
		var dest := key + shift
		if Rect2i(0,0,RESOLUTION,RESOLUTION).has_point(dest):
			kept[dest] = _active[key]
			_image.set_pixelv(dest,kept[dest])
	_active = kept
	_texture.update(_image)

func _paint(pos: Vector3, radius: float, channels: Color) -> void:
	recenter()
	var scale_px := RESOLUTION / (2.0 * _extent)
	var center := (Vector2(pos.x, pos.z) - _origin) * scale_px + Vector2.ONE * RESOLUTION * 0.5
	var reach := maxf(1.5, radius * scale_px)
	var bounds := Rect2i(Rect2(center - Vector2.ONE * reach, Vector2.ONE * (reach * 2 + 2)))
	bounds = bounds.intersection(Rect2i(0, 0, RESOLUTION, RESOLUTION))
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var distance := Vector2(x + 0.5, y + 0.5).distance_to(center)
			var amount := 1.0 - smoothstep(reach * 0.56, reach, distance)
			if amount <= 0.0:
				continue
			var old := _image.get_pixel(x, y)
			var next := old.lerp(channels, amount) if channels.r + channels.g + channels.b > 0.0 else old
			next.a = maxf(old.a, amount * channels.a)
			_image.set_pixel(x, y, next)
			_active[Vector2i(x,y)] = next
	_texture.update(_image)
	_pushes[1] = _pushes[0]
	_pushes[0] = Vector4(pos.x, pos.z, radius * 1.25, 1.0)

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	recenter()
	_clock += delta
	if _clock >= 0.09:
		var dirty := not _active.is_empty()
		for point: Vector2i in _active.keys():
			var value: Color = _active[point]
			value = (value - Color(0.077, 0.11, 0.085, 0.64) * _clock).clamp()
			_image.set_pixelv(point, value)
			if value == Color(0, 0, 0, 0):
				_active.erase(point)
			else:
				_active[point] = value
		if dirty:
			_texture.update(_image)
		if not is_instance_valid(_boss):
			_boss = get_tree().get_first_node_in_group("grass_boss") as Node3D
		_clock = 0.0
	var p := _player.global_position
	RenderingServer.global_shader_parameter_set(PUSH_NAMES[0], Vector4(p.x, p.z, 1.25, 0.92))
	var boss := Vector4.ZERO
	if is_instance_valid(_boss):
		var b := _boss.global_position
		boss = Vector4(b.x, b.z, 2.6, 1.0)
	RenderingServer.global_shader_parameter_set(PUSH_NAMES[1], boss)
	for i in 2:
		_pushes[i].w = maxf(0.0, _pushes[i].w - delta * 1.4)
		RenderingServer.global_shader_parameter_set(PUSH_NAMES[i + 2], _pushes[i])

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("surface_origin",Vector2.ZERO)
	for key in PUSH_NAMES:
		RenderingServer.global_shader_parameter_set(key, Vector4.ZERO)
