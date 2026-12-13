extends Node3D
## One moving window across all provinces. Navigation and combat use world
## coordinates, so crossing a border never recreates the player or the zone.
const Atlas := preload("res://world/frontier/atlas.gd")
const Landmarks := preload("res://world/frontier/landmarks.gd")
const DIVISIONS := 24
const GATHER_SECONDS := 90
var chunks := {}
var pending: Array[Vector2i] = []
var region_index := -1
var _center := Vector2i(999,999)
var _radius := 2
var _ring_bonus := 0
var _far_land := FarLand.new()
var _player: CharacterBody3D
var _spec: WorldSpec
var _catalog: ModelCatalog
var _terrain: ShaderMaterial
var _water: ShaderMaterial
var _mirror: LakeMirror
var _props := Landmarks.new()
var _horizon := Node3D.new()
var _herbs := {}
var _harvested: Dictionary
var _nearest: Node3D

func setup(spec: WorldSpec,catalog: ModelCatalog,player: CharacterBody3D,harvested: Dictionary,high: bool) -> void:
	_spec = spec
	_player = player
	_catalog = catalog
	_harvested = harvested
	_radius = 3 if high else 2
	_props.setup(spec,catalog)
	_terrain = WorldChunkBuilder.ground_material(spec)
	_water = ShaderMaterial.new()
	_water.shader = ZoneBuilder.WATER_SHADER
	Events.surface_created.emit(_water,spec.half_extent)
	add_child(_horizon)
	_far_land.atlas = _spec.frontier
	add_child(_far_land)
	ZoneBuilder.add_ink_horizon_ring(_horizon,["#416f68","#537d91","#6d91ad","#96adc7","#badeef"])
	Events.graphics_quality_changed.connect(_quality)
	sync()

func _quality(high: bool) -> void:
	_radius = 3 if high else 2
	_center = Vector2i(999,999)
	sync()

func _process(_delta: float) -> void:
	if is_queued_for_deletion() or not is_instance_valid(_player):
		return
	# Widen the streamed ring while the player is high enough to see further.
	var p := _player.global_position
	var altitude := p.y-_spec.frontier.height(p.x,p.z)
	var bonus := MovementArts.stream_ring_bonus(altitude)
	if bonus != _ring_bonus:
		_ring_bonus = bonus
		_center = Vector2i(999,999)
	sync()
	# Beyond the streamed tiles, a coarse sheet of the same land to the horizon.
	_far_land.follow(Vector2(p.x,p.z),(_radius+_ring_bonus+0.5)*Atlas.TILE,altitude>28.0)
	if not pending.is_empty():
		_build(pending.pop_front())
	_gather_prompt()

func sync() -> void:
	var point := Vector2(_player.global_position.x,_player.global_position.z)
	_horizon.position = Vector3(point.x,0,point.y)
	var next := Atlas.region_at(point)
	if next != region_index:
		region_index = next
		Events.province_entered.emit(region_index,_spec.frontier.regions[region_index])
	var cell := Atlas.cell_for(point)
	if cell == _center:
		return
	_center = cell
	# Only reflect the five lake districts, with one shared view for all water tiles.
	var pond := Atlas.center(next)+Vector2(-70,-48)
	var near_lake: bool = _spec.frontier.regions[next].layout=="lake" and Vector2(cell*Atlas.TILE).distance_to(pond)<185
	if near_lake and not _mirror:
		_mirror = LakeMirror.new()
		_mirror.level = Atlas.SEA
		add_child(_mirror)
		_water.set_shader_parameter("mirror_map",_mirror.get_texture())
		_water.set_shader_parameter("has_mirror",true)
	elif not near_lake and _mirror:
		_water.set_shader_parameter("has_mirror",false)
		_water.set_shader_parameter("mirror_map",null)
		_mirror.queue_free()
		_mirror = null
	pending.clear()
	var radius := _radius+_ring_bonus
	for key: Vector2i in chunks.keys():
		if _distance(key)>radius:
			_herbs.erase(key)
			chunks[key].queue_free()
			chunks.erase(key)
	for x in range(cell.x-radius,cell.x+radius+1):
		for z in range(cell.y-radius,cell.y+radius+1):
			var key := Vector2i(x,z)
			if chunks.has(key):
				continue
			# Keep the landing surface resident even immediately after fast travel.
			if _distance(key)<=1:
				_build(key)
			else:
				pending.append(key)
	pending.sort_custom(func(a,b): return a.distance_squared_to(cell)<b.distance_squared_to(cell))

func _distance(key: Vector2i) -> int:
	return maxi(absi(key.x-_center.x),absi(key.y-_center.y))

func _build(key: Vector2i) -> void:
	var root := WorldChunkBuilder.terrain(key.x,key.y,_spec,Atlas.TILE,DIVISIONS,_terrain)
	chunks[key] = root
	if (abs(key.x)*Atlas.TILE <= Atlas.HALF and abs(key.y)*Atlas.TILE <= Atlas.HALF):
		_props.decorate(root,key)
		_resource(root,key)
	if float(root.get_meta("min_height"))<Atlas.SEA+0.08:
		var surface := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE*Atlas.TILE
		plane.subdivide_width = 31
		plane.subdivide_depth = 31
		surface.mesh = plane
		surface.layers = 1 << 17
		for child in root.get_children():
			if child is MeshInstance3D and child.name=="JadeCliffMesh":
				child.layers = surface.layers
		surface.material_override = _water
		surface.position.y = Atlas.SEA
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(surface)
	add_child(root)

func _resource(root: Node3D,key: Vector2i) -> void:
	var origin := Vector2(key*Atlas.TILE)
	var local := Atlas.local(origin)
	if local.x!=0 and local.y!=0:
		return
	var offset := Vector2(7,14) if local.x==0 else Vector2(14,7)
	var p := origin+offset
	if absf(p.x)>Atlas.HALF-6 or absf(p.y)>Atlas.HALF-6:
		return
	var region: Dictionary = _spec.frontier.regions[Atlas.region_at(p)]
	var node := _catalog.spawn_raw(&"frontier_crystal" if AssetDropRegistry.has_drop(&"frontier_crystal") else &"spirit_vein",0.48)
	node.name = "Gatherable"
	node.position = Vector3(offset.x,_spec.sample_height(p.x,p.y),offset.y)
	node.set_meta("item",region.resource)
	node.set_meta("key",key)
	node.visible = _available(key)
	root.add_child(node)
	_herbs[key] = node

func _available(key: Vector2i) -> bool:
	return int(_harvested.get(key,0)) <= Time.get_ticks_msec()

func _gather_prompt() -> void:
	var nearest: Node3D
	for key: Vector2i in _herbs:
		var herb: Node3D = _herbs[key]
		if not herb.visible and _available(key):
			herb.show()
			_harvested.erase(key)
		if herb.visible and herb.global_position.distance_squared_to(_player.global_position)<16.0:
			nearest = herb
	if nearest == _nearest:
		return
	_nearest = nearest
	if nearest:
		Events.portal_prompt_changed.emit(true,"[G] Thu thập "+str(nearest.get_meta("item")),self)
	else:
		Events.portal_prompt_changed.emit(false,"",self)

func _unhandled_input(event: InputEvent) -> void:
	if Events.menu_active or not is_instance_valid(_nearest) or not _nearest.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_G:
		var key: Vector2i = _nearest.get_meta("key")
		_harvested[key] = Time.get_ticks_msec()+GATHER_SECONDS*1000
		_nearest.hide()
		GameState.spirit_stones += 12
		GameState.add_qi(35)
		Events.notification_pushed.emit("%s   ·   +12 linh thạch   ·   +35 tu vi" % _nearest.get_meta("item"))
		_gather_prompt()
		get_viewport().set_input_as_handled()

func visible_resources() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for herb in _herbs.values():
		if herb.visible and herb.global_position.distance_squared_to(_player.global_position)<3600.0:
			points.append(herb.global_position)
	return points
