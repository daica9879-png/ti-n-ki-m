extends Node3D
## Deterministic tiles keep the visible meadow independent of zone size.
const TILE := 10
const GRASS := preload("res://shaders/foliage_grass_wind.gdshader")
var _spec: WorldSpec
var _player: Node3D
var _tiles := {}
var _center := Vector2i(9999, 9999)
var _tuft: ArrayMesh
var _material := ShaderMaterial.new()

func setup(spec: WorldSpec, player: Node3D) -> void:
	_spec = spec
	_player = player
	_material.shader = GRASS
	_tuft = _make_tuft()
	Events.zone_changed.connect(_on_zone)
	Events.province_entered.connect(_province)

func _province(_i: int, province: Dictionary) -> void:
	var palette: Array = {
		"snow":["#3A5269","#D6F2FE"], "sand":["#814C24","#F0C66C"],
		"ember":["#522938","#DE6734"], "gold":["#4C551E","#DEC653"],
		"mist":["#1D4557","#88CBB2"]
	}.get(province.get("climate",""),["#184426","#7EC242"])
	_material.set_shader_parameter("root_tint",Color(palette[0]))
	_material.set_shader_parameter("tip_tint",Color(palette[1]))

func _make_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 6:
		var theta := blade * 2.4
		var direction := Vector3(cos(theta), 0, sin(theta))
		var base := direction * (0.05 + 0.025 * blade)
		for corner in [0,1,2,2,1,3,2,3,4]:
			var h := float(corner >> 1) * 0.5
			var width := (float(corner % 2) - 0.5) * (1.0 - h)
			st.set_uv(Vector2(width, h))
			st.set_normal(Vector3.UP)
			st.add_vertex(base + direction * h * h * 0.15 + Vector3.UP * h * (0.27 + 0.031 * blade))
	return st.commit()

func _on_zone(_id: String, zone: Dictionary) -> void:
	_province(-1,{})
	for tile in _tiles.values():
		tile.queue_free()
	_tiles.clear()
	_center = Vector2i(9999,9999)
	Events.surface_created.emit(_material, _spec.half_extent)
	set_process(zone.biome in ["bamboo_courtyard", "bamboo_town", "cloud_peaks", "ancient_ruins", "frontier"])

func _process(_delta: float) -> void:
	if not is_instance_valid(_player) or not _spec:
		return
	var p := _player.global_position
	var center := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
	if center == _center:
		return
	_center = center
	for key: Vector2i in _tiles.keys():
		if absi(key.x - center.x) > 2 or absi(key.y - center.y) > 2:
			_tiles[key].queue_free()
			_tiles.erase(key)
	for x in range(center.x - 2, center.x + 3):
		for z in range(center.y - 2, center.y + 3):
			var key := Vector2i(x,z)
			if not _tiles.has(key):
				_tiles[key] = _scatter(key)

func _scatter(key: Vector2i) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = _tuft
	batch.instance_count = 320
	var count := 0
	for i in batch.instance_count:
		var x := (key.x + rng.randf()) * TILE
		var z := (key.y + rng.randf()) * TILE
		var y := _spec.sample_height(x, z)
		if y < _spec.water_level + 0.08 or _spec.sample_path_weight(x,z) > rng.randf_range(0.15,0.57):
			continue
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.62,1.24))
		batch.set_instance_transform(count, Transform3D(basis,Vector3(x,y - 0.045,z)))
		batch.set_instance_custom_data(count,Color(rng.randf(),rng.randf(),rng.randf(),1))
		count += 1
	batch.visible_instance_count = count
	var tile := MultiMeshInstance3D.new()
	tile.multimesh = batch
	tile.material_override = _material
	tile.extra_cull_margin = 0.6
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	return tile
