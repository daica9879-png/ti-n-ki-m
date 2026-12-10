class_name XianxiaWorldStreamer
extends Node3D
## Streams 1-Chunk Vân Tiêu Linh Phong Approval Core (64x64m) OR 3x3 Cloud Archipelago (192x192m),
## ALWAYS surrounded by the rolling Sea of Clouds (Biển Mây) and Floating Zhangjiajie Karst Spires!

signal chunk_layout_changed(active_chunks: int, world_size_m: int)

const CLOUD_SEA_SHADER := preload("res://shaders/sea_of_clouds.gdshader")

@export var spec: WorldSpec
@export var catalog: ModelCatalog
@export var target: Node3D

var active_chunks: Dictionary = {}
var _chunk_lods: Dictionary = {}
var _last_center_chunk := Vector2i(999999, 999999)
var _backdrop_root: Node3D = null

func configure(p_spec: WorldSpec, p_catalog: ModelCatalog, p_target: Node3D) -> void:
	spec = p_spec
	catalog = p_catalog
	target = p_target
	rebuild_all()

func toggle_expanded_world() -> bool:
	if spec == null:
		return false
	spec.chunk_radius = 1 if spec.chunk_radius == 0 else 0
	rebuild_all()
	return spec.chunk_radius > 0

func rebuild_all() -> void:
	for k in active_chunks.keys():
		if is_instance_valid(active_chunks[k]):
			active_chunks[k].queue_free()
	active_chunks.clear()
	_chunk_lods.clear()
	_last_center_chunk = Vector2i(999999, 999999)

	if _backdrop_root != null and is_instance_valid(_backdrop_root):
		_backdrop_root.queue_free()
		_backdrop_root = null

	if spec == null or catalog == null:
		return

	_ensure_cloud_sea_and_horizon_spires()

	if spec.chunk_radius == 0:
		var root := WorldChunkBuilder.build_chunk(0, 0, spec, catalog, 0)
		add_child(root)
		active_chunks[Vector2i.ZERO] = root
		_chunk_lods[Vector2i.ZERO] = 0
		chunk_layout_changed.emit(1, int(spec.chunk_size_m))
		return

	_sync_stream_around_target(true)

func _process(_delta: float) -> void:
	if spec == null or catalog == null or spec.chunk_radius == 0:
		return
	_sync_stream_around_target(false)

func _sync_stream_around_target(immediate: bool) -> void:
	var pos := target.global_position if (target != null and is_instance_valid(target)) else Vector3.ZERO
	var cc := Vector2i(
		floori((pos.x + spec.chunk_size_m * 0.5) / spec.chunk_size_m),
		floori((pos.z + spec.chunk_size_m * 0.5) / spec.chunk_size_m)
	)
	if cc == _last_center_chunk and not immediate:
		return
	_last_center_chunk = cc
	var r := spec.chunk_radius
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var key := Vector2i(cc.x + dx, cc.y + dz)
			var want_lod := mini(1, maxi(absi(dx), absi(dz)))
			if active_chunks.has(key) and int(_chunk_lods.get(key, -1)) == want_lod:
				continue
			if active_chunks.has(key):
				active_chunks[key].queue_free()
			var ch := WorldChunkBuilder.build_chunk(key.x, key.y, spec, catalog, want_lod)
			add_child(ch)
			active_chunks[key] = ch
			_chunk_lods[key] = want_lod

	var side := (r * 2 + 1) * int(spec.chunk_size_m)
	chunk_layout_changed.emit(active_chunks.size(), side)

func _ensure_cloud_sea_and_horizon_spires() -> void:
	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SeaOfCloudsBackdrop"
	add_child(_backdrop_root)

	# 1. Endless Rolling Celestial Sea of Clouds (Biển Mây) spanning 680x680m beneath the 512m Archipelago!
	var cloud := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(680.0, 680.0)
	pm.subdivide_width = 80
	pm.subdivide_depth = 80
	cloud.mesh = pm
	cloud.position = Vector3(0.0, spec.water_level, 0.0)
	var cmat := ShaderMaterial.new()
	cmat.shader = CLOUD_SEA_SHADER
	cloud.material_override = cmat
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop_root.add_child(cloud)

	# 1b. 360° Ink-Wash Horizon Mountain Ranges encircling Vân Tiêu Tiên Cảnh!
	ZoneBuilder.add_ink_horizon_ring(_backdrop_root, {
		"horizon_far": [0.46, 0.56, 0.68],
		"horizon_mid": [0.28, 0.38, 0.52],
		"horizon_near": [0.16, 0.26, 0.38],
		"fog_color": [0.84, 0.78, 0.72],
	}, 310.0, 165.0, -14.0)

	# 2. Ring of 22 Towering Floating Karst Spire Peaks rising out of the Sea of Clouds!
	var rng := RandomNumberGenerator.new()
	rng.seed = 202699
	for i in range(22):
		var ang := (TAU / 22.0) * float(i) + rng.randf_range(-0.14, 0.14)
		var dist := rng.randf_range(58.0, 148.0)
		var spire := catalog.spawn_raw(&"karst_spire", rng.randf_range(1.65, 3.45))
		spire.position = Vector3(cos(ang) * dist, rng.randf_range(-3.0, 9.5), sin(ang) * dist)
		spire.rotation_degrees.y = rng.randf() * 360.0
		_backdrop_root.add_child(spire)
		if i % 2 == 0:
			var pine := catalog.spawn_hh3d_tree("pine", 1.25)
			pine.position = spire.position + Vector3(0.0, 10.2 * spire.scale.y, 0.0)
			pine.rotation_degrees.y = rng.randf() * 360.0
			_backdrop_root.add_child(pine)
