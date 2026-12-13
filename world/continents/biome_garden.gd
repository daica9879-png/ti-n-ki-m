class_name BiomeGarden
extends GardenBatch
## Authored garden centers in world XZ. The existing height field owns all elevations.
const SITES := {
	"van_thu_linh_son": [Vector2(-22,29),Vector2(21,27),Vector2(38,26),Vector2(27,-27),Vector2(-22,-28),Vector2(-38,41),Vector2(21,-71),Vector2(-24,66)],
	"xich_viem_dung_nham": [Vector2(18,31),Vector2(39,28),Vector2(-28,28),Vector2(16,-31),Vector2(-21,-26),Vector2(-33,53),Vector2(-22,-71),Vector2(32,74)],
	"u_minh_hoang_tuyen": [Vector2(-23,28),Vector2(-32,27),Vector2(16,31),Vector2(-19,-31),Vector2(21,-30),Vector2(-24,47),Vector2(18,-68),Vector2(31,63)],
	"celestial_realm": [Vector2(-29,76),Vector2(-47,87),Vector2(29,64),Vector2(53,86),Vector2(22,112),Vector2(-25,104)],
	"demon_realm": [Vector2(-100,38),Vector2(-86,9),Vector2(-57,27),Vector2(-28,-13),Vector2(-125,-12),Vector2(-123,52)],
	"sword_graveyard": [Vector2(-11,36),Vector2(13,42),Vector2(-21,18),Vector2(23,12),Vector2(-16,-26),Vector2(12,-48),Vector2(-29,-73),Vector2(36,63)],
	"snow_peak": [Vector2(21,-7),Vector2(32,2),Vector2(46,-6),Vector2(36,-26),Vector2(-12,23),Vector2(14,34),Vector2(-13,-43),Vector2(16,-51)],
	"blood_sea": [Vector2(-8,15),Vector2(5,36),Vector2(39,-7),Vector2(-41,-10),Vector2(51,46),Vector2(-51,41),Vector2(12,-58),Vector2(-7,-16)],
	"ancient_ruins": [Vector2(13,29),Vector2(-12,35),Vector2(17,7),Vector2(-23,-9),Vector2(20,-31),Vector2(-18,-38),Vector2(16,-67),Vector2(-33,69)],
	"cosmic_battlefield": [Vector2(-8,4),Vector2(7,-6)],
	"bamboo_courtyard": [Vector2(13,-17),Vector2(22,1),Vector2(36,-8),Vector2(30,-2),Vector2(12,-4),Vector2(-12,6),Vector2(-12,-15),Vector2(8,20)],
	"bamboo_town": [Vector2(-1,15),Vector2(16,27),Vector2(11,-13),Vector2(-5,-23),Vector2(8,-31),Vector2(-6,-47),Vector2(-14,30),Vector2(-13,3)],
	"cloud_peaks": [Vector2(-11,6),Vector2(5,7),Vector2(-9,-7),Vector2(22,4),Vector2(-7,-20),Vector2(-40,-24),Vector2(18,59),Vector2(42,-48)]
}
# Rock, foliage and vertical rock scale.
const PALETTE := {
	"van_thu_linh_son": ["879e80","ffffff",.92],
	"xich_viem_dung_nham": ["71443b","ff5823",2.4],
	"u_minh_hoang_tuyen": ["756d99","a766ff",1.16],
	"celestial_realm": ["c2cad6","ffd0af",.86],
	"demon_realm": ["664255","de2e41",2.05],
	"sword_graveyard": ["817f89","dc952e",1.85],
	"snow_peak": ["c0d6ec","d7f7ff",1.16],
	"blood_sea": ["5d4457","ff2846",1.64],
	"ancient_ruins": ["b7a37e","aec554",.96],
	"cosmic_battlefield": ["75628f","9d75ff",1.42],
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
	var sites: Array = SITES[world.biome].duplicate()
	if world.biome == "cosmic_battlefield":
		# Dress each satellite away from its landing pad.
		for island in world.cosmic_islands.slice(1):
			var p: Vector3 = island.pos
			sites.append(Vector2(p.x,p.z)+Vector2.from_angle(sites.size()*2.4)*float(island.radius)*.53)
	if world.realm:
		# Satellites are hundreds of metres apart. Cull them independently.
		for island in world.realm.islands.slice(1):
			var sat := BiomeGarden.new()
			garden.add_child(sat)
			sat.spec = world
			sat.reserved = garden.reserved
			sat.draw_limit = 165
			sat._palette(PALETTE[world.biome])
			sat.rng.seed = hash(island.tag)
			for angle in [.71,3.82]:
				sat._cluster(island.c+Vector2.from_angle(angle)*float(island.r)*.6,false,1.24)
			sat._flush()
		for pool in world.realm.pools:
			var p: Vector3 = pool.c
			if pool.island=="main" and world.realm.side==RealmLayout.DEMON:
				sites.append(Vector2(p.x,p.z).move_toward(Vector2.ZERO,float(pool.r)+4))
	var i := 0
	for site: Vector2 in sites:
		garden._cluster(site,(i+int(world.biome=="bamboo_courtyard"))%3==0,1.0)
		i += 1
	garden._flush()

func _palette(colors: Array) -> void:
	rock_color = Color(colors[0])
	foliage_tint = Color(colors[1])
	aspect = colors[2]

func _clear(p: Vector2) -> bool:
	if spec.realm:
		var h := spec.realm.height(p.x,p.y)
		if h<=RealmLayout.VOID_Y or spec.realm.walkable(p.x,p.y)>h+.1:
			return false
		for pool in spec.realm.pools:
			var c: Vector3 = pool.c
			if p.distance_to(Vector2(c.x,c.z))<float(pool.r):
				return false
	if spec.biome=="cosmic_battlefield" and spec.sample_height(p.x,p.y)<=-27:
		return false
	if spec.on_bridge_approach(p.x,p.y) or spec.sample_path_weight(p.x,p.y)>.18:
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
