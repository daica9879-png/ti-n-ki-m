class_name BiomeGarden
extends GardenBatch
## Authored garden centers in world XZ. The existing height field owns all elevations.
const SITES := {
	"bamboo_courtyard": [Vector2(13,-17),Vector2(22,1),Vector2(36,-8),Vector2(30,-2),Vector2(12,-4),Vector2(-12,6),Vector2(-12,-15),Vector2(8,20)],
	"bamboo_town": [Vector2(-1,15),Vector2(16,27),Vector2(11,-13),Vector2(-5,-23),Vector2(8,-31),Vector2(-6,-47),Vector2(-14,30),Vector2(-13,3)],
	"cloud_peaks": [Vector2(-11,6),Vector2(5,7),Vector2(-9,-7),Vector2(22,4),Vector2(-7,-20),Vector2(-40,-24),Vector2(18,59),Vector2(42,-48)]
}
# Rock, foliage and vertical rock scale.
const PALETTE := {
	"bamboo_courtyard": ["b6b59d","ffffff",.85],
	"bamboo_town": ["aaa79b","b6da75",.72],
	"cloud_peaks": ["b0bcc9","ffc0cf",1.45]
}
var spec: WorldSpec
var reserved: Array[Vector2] = []
var aspect := 1.0

static func populate(parent: Node3D,world: WorldSpec,zone: Dictionary) -> void:
	if not SITES.has(world.biome):
		return
	var garden := BiomeGarden.new()
	parent.add_child(garden)
	garden.name = "BiomeGarden"
	garden.spec = world
	garden.rng.seed = world.zone_id.hash()
	garden.draw_limit = 150
	garden._palette(PALETTE[world.biome])
	garden.reserved.append(Vector2(zone.default_spawn[0],zone.default_spawn[1]))
	for item in zone.get("portals",[]) + zone.get("camps",[]):
		if item.has("pos"):
			garden.reserved.append(Vector2(item.pos[0],item.pos[1]))
	var i := 0
	for site: Vector2 in SITES[world.biome]:
		garden._cluster(site,(i+int(world.biome=="bamboo_courtyard"))%3==0,1.0)
		i += 1
	garden._flush()

func _palette(colors: Array) -> void:
	rock_color = Color(colors[0])
	foliage_tint = Color(colors[1])
	aspect = colors[2]

func _clear(p: Vector2) -> bool:
	if spec.sample_path_weight(p.x,p.y)>.18:
		return false
	for center in reserved:
		if center.distance_squared_to(p)<25:
			return false
	return true

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x,spec.sample_height(p.x,p.y),p.y)

func _cluster(center: Vector2,tree: bool,scale_factor: float) -> void:
	var base := _ground(center)
	if not _clear(center) or base.y < spec.water_level-.08:
		return
	if tree:
		_tree(base,scale_factor*rng.randf_range(.52,.78))
	for i in 46:
		var angle := rng.randf_range(0,TAU)
		var spread := 2.1 if i<6 else 4.4
		var offset := Vector2.from_angle(angle)*rng.randf_range(.35,spread)*scale_factor
		var p := center+offset
		var pos := _ground(p)
		if not _clear(p) or absf(pos.y-base.y)>2.4 or pos.y < spec.water_level-.1:
			continue
		var s := rng.randf_range(.46,1.22)*scale_factor
		if i<6:
			_scatter("schist_"+str(i%3),pos-Vector3.UP*.54*s*aspect,Vector3(s*1.15,s*aspect,s),rng.randf_range(-.2,.2))
		elif i<12:
			_scatter("leaf_spray",pos-Vector3.UP*.15*s,Vector3.ONE*s)
		else:
			_scatter("sedge",pos-Vector3.UP*.05*s,Vector3.ONE*s)

static func blossom(size_factor: float,seed_value: int) -> Node3D:
	var tree := BiomeGarden.new()
	tree.name = "Blossom"
	tree.rng.seed = seed_value
	tree.draw_limit = 145
	tree.foliage_tint = Color("ff9eb5")
	tree._tree(Vector3.ZERO,size_factor*.68)
	tree._flush()
	return tree

func _tree(pos: Vector3,s: float) -> void:
	var trunk := _model("old_pine",pos-Vector3.UP*.48*s)
	trunk.rotation.y = rng.randf_range(0,TAU)
	trunk.scale = Vector3.ONE*s
	for bud: Node3D in trunk.get_children():
		if String(bud.name).begins_with("bud_"):
			var tip := trunk.transform*bud.position
			_scatter("leaf_spray",tip-Vector3.UP*.58*s,Vector3.ONE*s*1.38)
		if bud is MeshInstance3D:
			bud.visibility_range_end = draw_limit
			bud.visibility_range_end_margin = draw_limit*.12
