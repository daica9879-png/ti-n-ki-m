class_name FrontierGarden
extends BiomeGarden
## Each garden belongs to the streamed tile, so travel releases its meshes with it.
const Atlas := preload("res://world/frontier/atlas.gd")
const CLIMATE := {
	"jade":["9fa88c","ffffff",.88],
	"mist":["8192ac","79d8bb",1.46],
	"bloom":["bba695","ff91bc",.79],
	"gold":["b8a57d","f4ba51",1.12],
	"snow":["bfd4eb","d7f7ff",1.27],
	"sand":["cd9d72","f6a755",1.43],
	"ember":["714658","ff5338",1.93]
}

static func decorate(tile: Node3D,world: WorldSpec,origin: Vector2,region: Dictionary) -> void:
	var offset := origin-Atlas.center(Atlas.region_at(origin))
	if offset == Atlas.BOSS_OFFSET:
		return
	var hub := offset == Vector2.ZERO
	var lake: bool = region.layout=="lake" and offset==Vector2(-Atlas.TILE,0)
	var station := Atlas.local(origin)==Vector2.ZERO
	# Keep distant wilderness cheap. Use one in four road-free cells.
	if not (hub or lake or station) and hash(origin)%4!=0:
		return
	var garden := FrontierGarden.new()
	garden.spec = world
	garden.name = "BiomeGarden"
	garden.rng.seed = hash(origin)^70373
	garden._palette(CLIMATE[region.climate])
	garden.draw_limit = 110 if hub or lake else 76
	tile.add_child(garden)
	# Samples use world coordinates, even at the negative edge of the atlas.
	garden.position = -tile.position
	if hub:
		for side in [-1,1]:
			garden._cluster(origin+Vector2(side*17,26),side==1,.88)
			garden._cluster(origin+Vector2(side*32,-16),false,.78)
	elif lake:
		garden._cluster(origin+Vector2(6,-25),true,1.14)
		garden._cluster(origin+Vector2(-2,-36),false,1.25)
		garden._cluster(origin+Vector2(4,-28),false,.85)
		garden._cluster(origin+Vector2(39,-11),false,.93)
	elif station:
		garden._cluster(origin+Vector2(-22,-20),false,.82)
	else:
		var p := origin+Vector2.from_angle(garden.rng.randf_range(0,TAU))*27
		if world.sample_height(p.x,p.y)>.18:
			garden._cluster(p,false,.73)
	garden._flush()
	if garden.get_child_count()==0:
		garden.free()

static func pavilion(factor: float) -> Node3D:
	var hall := GardenBatch.new()
	hall.name = "MoonPavilion"
	hall.scale = Vector3.ONE*factor
	hall._model("plinth",Vector3.DOWN*.51)
	hall._model("vermilion_frame",Vector3.UP*.04)
	hall._model("moon_roof",Vector3.UP*3.51)
	return hall
