class_name DecorLibrary
extends RefCounted
## Scenery and creature looks described by data/decor.json.
## Each model is scaled to its size in metres, centred on XZ and seated on
## Y = 0, exactly like the AssetDropRegistry drops.

const DATA_PATH := "res://data/decor.json"

var crossings: Dictionary = {}
var micro: Dictionary = {}
var models: Dictionary = {}
var sets: Dictionary = {}
var wild: Array = []
var ground_cover: Array = []
var creatures: Dictionary = {}

func _init(path := DATA_PATH) -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		push_error("DecorLibrary: cannot parse " + path)
		return
	crossings = raw.get("crossings", {})
	micro = raw.get("micro", {})
	models = raw.get("models", {})
	sets = raw.get("sets", {})
	wild = raw.get("wild", [])
	ground_cover = raw.get("ground_cover", [])
	creatures = raw.get("creatures", {})

func has(id: String) -> bool:
	return models.has(id)

func block_radius(id: String) -> float:
	return float(models.get(id, {}).get("block", 0.0))

## A new instance sized to `size` metres (0 = the catalogue size), or null.
## Scenery fades out with distance like the Đại Việt pieces; creatures must
## stay visible wherever the enemy is, so they pass cull = false.
func make(id: String, size := 0.0, cull := true) -> Node3D:
	if not models.has(id):
		push_error("DecorLibrary: unknown model " + id)
		return null
	var cfg: Dictionary = models[id]
	var model := AssetDropRegistry._read_glb(String(cfg.file))
	if model == null:
		return null
	var target := size if size > 0.0 else float(cfg.size)
	AssetDropRegistry._normalize_to_spec(model, target, String(cfg.get("axis", "y")))
	var holder := Node3D.new()
	holder.name = "Decor_" + id
	holder.add_child(model)
	if cull:
		var far := clampf(target * 31.0, 48.0, 196.0)
		for geo in holder.find_children("*", "GeometryInstance3D", true, false):
			(geo as GeometryInstance3D).visibility_range_end = far
			(geo as GeometryInstance3D).visibility_range_end_margin = 6.0
	return holder

## The library look for a Đại Việt creature, sized from the enemy's span.
func creature_look(piece: String, span: float) -> Node3D:
	if not creatures.has(piece):
		return null
	var cfg: Dictionary = creatures[piece]
	return make(String(cfg.model), span * float(cfg.get("scale", 1.0)), false)

## Weighted pick among entries whose climates include `climate` (empty = any).
func pick(pool: Array, climate: String, rng: RandomNumberGenerator) -> String:
	var fits: Array = []
	var total := 0.0
	for entry: Dictionary in pool:
		var climates: Array = entry.get("climates", [])
		if climates.is_empty() or climate in climates:
			fits.append(entry)
			total += float(entry.get("weight", 1.0))
	if fits.is_empty():
		return ""
	var roll := rng.randf() * total
	for entry: Dictionary in fits:
		roll -= float(entry.get("weight", 1.0))
		if roll <= 0.0:
			return String(entry.id)
	return String(fits[-1].id)

func scatter_micro(root: Node3D,spec: WorldSpec,avoid: Array[Vector3] = []) -> void:
	var field := spec.expedition!=null
	var hub := not avoid.is_empty()
	var region := spec.zone_id if field else "legacy"
	var origin := Vector2(root.position.x,root.position.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([spec.seed_value,origin,region])
	var slot := 0
	for id: String in micro:
		var cfg: Dictionary = micro[id]
		if not cfg.zones.is_empty() and region not in cfg.zones:
			continue
		var count := int(cfg.count) if field else mini(int(cfg.count),12 if cfg.placement!="trail" else 2)
		var poses: Array[Transform3D] = []
		for i in count:
			var side := 1.0 if i%2 else -1.0
			var p := Vector2(side*rng.randf_range(5,29),rng.randf_range(-26,26))
			if hub:
				# Frontier hubs: open ground only, never a road, the paved
				# plaza or a footprint the hub has already built on.
				p = _open_spot(origin,side,avoid,rng)
				if not p.is_finite():
					continue
			elif cfg.placement=="trail":
				p = Vector2(side*(5.8+slot%3),(-82 if i>1 else 36)+slot*2.7 if field else -16+slot*3)
			elif field:
				match cfg.placement:
					"pool": p = Vector2(side*rng.randf_range(7,24),rng.randf_range(-15,15))
					"bank": p = Vector2(side*rng.randf_range(6,75),rng.randf_range(30,39)*(1 if i%4<2 else -1))
					_: p = Vector2(side*rng.randf_range(8,104),rng.randf_range(33,112)*(1 if i%4<2 else -1))
			# Reserve the western waterfront for the landmark and its approach.
			if field and p.x>-25 and p.x< -7 and p.y>14 and p.y<40:
				p.x -= 20
			var at := p+origin
			var h := spec.sample_height(at.x,at.y)
			if cfg.placement=="pool":
				h = -0.005
			elif h<spec.water_level:
				continue
			var yaw := rng.randf_range(-PI,PI) if cfg.placement!="trail" or hub else -side*0.48
			var scale_mul := rng.randf_range(0.74,1.3) if cfg.placement!="trail" or hub else 1.0
			if spec.on_bridge_approach(at.x,at.y):
				continue
			var pos := Vector3(p.x,h,p.y)
			poses.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_mul),pos))
			if hub:
				avoid.append(Vector3(p.x,p.y,0.7))
			if id=="censer":
				_smoke(root,pos+Vector3.UP*1.15)
		slot += 1
		if not poses.is_empty():
			_batch(root,id,cfg.file,poses)

const ATLAS := preload("res://world/frontier/atlas.gd")

func _open_spot(origin: Vector2,side: float,avoid: Array[Vector3],rng: RandomNumberGenerator) -> Vector2:
	for attempt in 8:
		var p := Vector2(side*rng.randf_range(5,32),rng.randf_range(-30,30))
		if ATLAS.path_weight(origin.x+p.x,origin.y+p.y)>0.2:
			continue
		var clear := true
		for spot: Vector3 in avoid:
			if Vector2(spot.x,spot.y).distance_to(p)<spot.z+0.9:
				clear = false
				break
		if clear:
			return p
	return Vector2(INF,INF)

func _batch(root: Node3D,id: String,file: String,poses: Array[Transform3D]) -> void:
	var scene := load(file) as PackedScene
	var source := scene.instantiate()
	var part := source.find_child("*",true,false) as MeshInstance3D
	PbrMaterialEnhancer.use_painted_colors(part)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = part.mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i]*part.transform)
	var batch := MultiMeshInstance3D.new()
	batch.name = "Details_"+id
	batch.multimesh = mm
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end = 105
	if id=="banner":
		var cloth := ShaderMaterial.new()
		cloth.shader = preload("res://shaders/realm/embroidered_banner.gdshader")
		var src := part.get_active_material(0) as StandardMaterial3D
		cloth.set_shader_parameter("cloth",src.albedo_texture)
		cloth.set_shader_parameter("thread",src.normal_texture)
		cloth.set_shader_parameter("grain",src.roughness_texture)
		cloth.set_shader_parameter("trim",src.emission_texture)
		batch.material_override = cloth
	root.add_child(batch)
	source.free()

func _smoke(root: Node3D,pos: Vector3) -> void:
	var mist := CPUParticles3D.new()
	mist.amount = 12
	mist.lifetime = 2.6
	mist.direction = Vector3.UP
	mist.spread = 14
	mist.gravity = Vector3(0.07,0.08,0)
	mist.initial_velocity_min = 0.31
	mist.initial_velocity_max = 0.52
	mist.color_ramp = Gradient.new()
	mist.color_ramp.colors = PackedColorArray([Color(0.85,0.88,1,0.23),Color(1,1,1,0)])
	var puff := SphereMesh.new()
	puff.radius = 0.067
	puff.height = 0.18
	var vapor := StandardMaterial3D.new()
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.vertex_color_use_as_albedo = true
	puff.material = vapor
	mist.mesh = puff
	mist.position = pos
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visibility_range_end = 32
	root.add_child(mist)
