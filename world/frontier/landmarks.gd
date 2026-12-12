extends RefCounted
## Coordinates are relative to each 100 m tile. Replacing a landmark never
## replaces the road, NPC, encounter or portal associated with its province.
const Atlas := preload("res://world/frontier/atlas.gd")
const NPC_NAMES := {
	"npc_master":"Chưởng môn", "npc_merchant":"Thương nhân", "npc_alchemist":"Đan sư",
	"npc_auctioneer":"Chủ các", "npc_blacksmith":"Luyện khí sư", "npc_banker":"Chưởng quỹ",
	"npc_stable":"Ngự thú sư"
}
const PORTRAITS := {
	"npc_master":"elder", "npc_merchant":"fruit_seller", "npc_alchemist":"healer",
	"npc_auctioneer":"weaver", "npc_blacksmith":"smith", "npc_banker":"brocade_guard",
	"npc_stable":"hunter"
}
const COPSE := {"snow":"#D1E8E9","ember":"#A64129","mist":"#39746A","bloom":"#ED99AD",
	"jade":"#467E44","sand":"#C58733","gold":"#D99B34"}
var _spec: WorldSpec
var _catalog: ModelCatalog
var _meshes := {}

func setup(spec: WorldSpec,catalog: ModelCatalog) -> void:
	_spec = spec
	_catalog = catalog

func _place(root: Node3D,slot: StringName,x: float,z: float,scale := 1.0,yaw := 0.0,lift := 0.0) -> Node3D:
	var model := _catalog.spawn_raw(slot,scale)
	model.position = Vector3(x,_spec.sample_height(root.position.x+x,root.position.z+z)+lift,z)
	model.rotation_degrees.y = yaw
	root.add_child(model)
	return model

func _keep_out(root: Node3D,point: Vector3,radius: float) -> void:
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.height = 4.6
	shape.radius = radius
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	body.position = point+Vector3.UP*2.3
	root.add_child(body)

func decorate(root: Node3D,cell: Vector2i) -> void:
	var origin := Vector2(cell * Atlas.TILE)
	var i := Atlas.region_at(origin)
	var region: Dictionary = _spec.frontier.regions[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell) ^ 2417
	var hub := origin == Atlas.center(i)
	if region.layout == "lake" and origin == Atlas.center(i)-Vector2(Atlas.TILE,0):
		_pond(root)
	if hub:
		_hub(root,region)
	elif Atlas.local(origin) == Vector2.ZERO:
		_waystation(root,region,rng)
	elif origin == Atlas.center(i)+Atlas.BOSS_OFFSET:
		for side in [-1,1]:
			_place(root,&"sword_stele",side*9,0,1.6,side*22)
			_place(root,&"incense_brazier",side*7,6)
	elif rng.randf() < 0.39:
		var slot: StringName = &"karst_spire" if region.climate in ["mist","snow"] else &"sword_stele"
		var at := Vector2(rng.randf_range(-33,33),rng.randf_range(-33,33))
		if Atlas.road_distance(Atlas.local(origin+at))>20:
			_place(root,slot,at.x,at.y,rng.randf_range(0.72,1.8),rng.randf()*360,-0.75)
	_grove(root,region,rng,origin)

func _hub(root: Node3D,region: Dictionary) -> void:
	var plan: Dictionary = region.landmark
	var landmark := AssetDropRegistry.frontier_landmark(plan)
	if landmark == null:
		landmark = _catalog.spawn_raw(StringName(plan.fallback),1.35)
	var at := Vector2(plan.offset[0],plan.offset[1])
	landmark.position = Vector3(at.x,_spec.sample_height(root.position.x+at.x,root.position.z+at.y),at.y)
	landmark.rotation_degrees.y = plan.yaw
	root.add_child(landmark)
	for side in [-1,1]:
		for z in [-8,8]:
			if z == 8 and region.layout in ["town","market"]:
				continue
			_place(root,&"stone_lantern",side*5,z,0.83)
		_place(root,region.tree,side*11,-4,1.1)
		_place(root,region.tree,side*15,16,1.2)
		var flag := _catalog.spawn_sect_banner(Color(region.color),1.05)
		flag.position = Vector3(side*6,4,-13)
		root.add_child(flag)
		match region.layout:
			"town","market","sect":
				for depth in [-24,-12,13,27]:
					var house := _place(root,&"ancient_house",side*23,depth,0.79,-side*90)
					_keep_out(root,house.position,3.6)
				_place(root,&"hex_pavilion",side*12,-25,0.9)
				if region.layout == "sect":
					_place(root,&"sword_stele",side*9,6,1.1,-side*90)
				else:
					_market(root,side)
				_place(root,&"lantern_string",side*12,-14,1.24,90)
			"isle","tower":
				for n in 3:
					var x: int = side*(26+9*n)
					var z := -22-14*n
					var lift := 10.0+7*n
					_place(root,&"cosmic_island",x,z,0.76,0,lift)
					_place(root,&"hex_pavilion",x,z,0.93,0,lift+1)
				_place(root,&"arch_bridge",side*17,-12,1.25,90)
				_piece(root,"pagoda",side*16,12,9.5,-side*28,-0.35)
			"lake":
				_place(root,&"hex_pavilion",side*22,-18,1.2)
				_place(root,&"jade_balustrade",side*9,14,1.2,90)
				_place(root,&"peach_tree",side*15,-16,1.4)
				_piece(root,"willow",side*17,6,8.3,side*38,-0.26)
			"arena","ruin":
				for n in 6:
					var a := (n+0.5)*PI/6
					_place(root,&"sword_stele" if region.layout=="arena" else &"cosmic_ruin",
						side*23*sin(a),23*cos(a),0.82+n*0.09,rad_to_deg(a)*side)
				_place(root,&"incense_brazier",side*7,-7)
			"grotto":
				for n in 4:
					var peak: String = ["spire_a","spire_c","spire_b"][n%3]
					if AssetDropRegistry.has_drop(&"karst_spire"):
						_place(root,&"karst_spire",side*(15+n*7),-32+n*14,0.67+n*0.12,n*65,-4)
					else:
						_piece(root,peak,side*(15+n*7),-32+n*14,11.0+n*3.0,n*65,-1.8)
				_place(root,&"hex_pavilion",side*18,-10,0.94)
				_place(root,&"dan_lo",side*9,7,1.15)
	if region.layout in ["town","market"]:
		_farm(root)
	elif region.layout == "sect":
		_piece(root,"incense",0,-10,1.63)
		_piece(root,"monk",2,-11,1.85,-25)
		_piece(root,"pilgrim",-2,-10.8,1.72,32)
	_piece(root,"archer",4.6,-5.6,1.93,-24)
	_piece(root,"brocade_guard",-4.6,-5.6,1.9,24)
	_piece(root,"direction",4.1,1,2.25,-26)
	_piece(root,"bamboo",-10,1,5.2,70,-0.24)
	var npc := TownNpc3D.new()
	npc.position = Vector3(-4,4,2)
	root.add_child(npc)
	npc.setup(region.id,NPC_NAMES[region.npc]+" "+region.short,"frontier",StringName(region.npc),_catalog,PORTRAITS[region.npc])

# Normalized pieces use their longest dimension in metres, with a base pivot.
func _piece(root: Node3D,id: String,x: float,z: float,span: float,yaw := 0.0,lift := 0.0) -> MeshInstance3D:
	var part := _catalog.viet.make(id,span)
	part.position = Vector3(x,_spec.sample_height(root.position.x+x,root.position.z+z)+lift,z)
	part.rotation_degrees.y = yaw
	part.visibility_range_end = clampf(span*31.0,48.0,196.0)
	part.visibility_range_end_margin = 6.0
	root.add_child(part)
	return part

func _market(root: Node3D,side: int) -> void:
	var stall: Node3D
	if AssetDropRegistry.has_drop(&"market_stall"):
		stall = _place(root,&"market_stall",side*7.2,5.5,1.0,-side*56.0)
	else:
		stall = _piece(root,"stall",side*7.2,5.5,4.2,-side*56.0)
	_keep_out(root,stall.position,1.44)
	_piece(root,"basket",side*5.4,5,0.92,15)
	_piece(root,"jar",side*5.5,6.95,0.95,42)
	_piece(root,"chest",side*6.2,3.4,1.05,-side*38)
	_piece(root,"porter" if side>0 else "weaver",side*4.35,6.4,1.8,-side*50)
	_piece(root,"toro",side*5.4,10,1.42)
	_piece(root,"banana",side*10,8,4.6,side*40,-0.15)
	# Hang each light from the thatch, clear of the merchant's head.
	var lamp := _piece(root,"lantern",side*5.86,6.6,0.95,0,1.58)
	var light := OmniLight3D.new()
	light.light_color = Color("#FF9D51")
	light.light_energy = 1.35
	light.omni_range = 3.65
	light.position.y = 0.42
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20.0
	light.distance_fade_length = 9.0
	lamp.add_child(light)

func _farm(root: Node3D) -> void:
	var home := _piece(root,"stilt_house",-13,26,10.4,118,-0.25)
	_keep_out(root,home.position,2.8)
	_piece(root,"palm",-18,22,7.2,0,-0.21)
	_piece(root,"buffalo",-7,21,2.7,-65)
	_piece(root,"horse",9,19,2.78,147)
	_piece(root,"hunter",6.5,19,1.85,-95)
	_piece(root,"goat",-10,17,1.35,-32)
	_piece(root,"rooster",-6,14,0.72,-65)
	_piece(root,"dog",5.25,15,1.05,92)
	_piece(root,"village_cat",4.6,7.55,0.58,-52)

# This tile is 100 m west of the plaza. The pond's centre is (30,-48).
# Water is at a fixed world level independent of the sloped lake bed.
func _pond(root: Node3D) -> void:
	_piece(root,"willow",18,-16,9.8,-20,-0.32)
	_piece(root,"bamboo",45,-18,5.2,31,-0.3)
	_piece(root,"moss_rock",23,-20,2.6,33,-0.42)
	_piece(root,"fisher",31,-17,1.82,168)
	_piece(root,"turtle",26.2,-19,1.1,-90)
	_piece(root,"kingfisher",25.2,-18,0.51,86)
	_piece(root,"frog",28.1,-19.3,0.69,10)
	for item in [
		["jetty",31,-19.7,4.6,5,-0.82], ["bridge",40,-21,6.2,60,-0.33],
		["goose",28,-22,0.86,-36,-0.14], ["catfish",35,-23,1.14,-85,-0.62],
		["koi",27,-24,1.01,23,-0.61], ["koi",28,-25,0.87,46,-0.58]
	]:
		var part := _piece(root,item[0],item[1],item[2],item[3],item[4])
		part.position.y = Atlas.SEA+item[5]
		if item[0] in ["catfish","koi","goose"]:
			var drift := root.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			var home := part.position
			var travel := 0.11 if item[0]=="goose" else 0.72
			var tip := home + part.transform.basis.x.normalized()*travel + Vector3.UP*0.068
			drift.tween_property(part,"position",tip,2.1+travel)
			drift.tween_property(part,"position",home,2.1+travel)
	for i in 10:
		var flower := _piece(root,"lotus" if i%3 else "buds",20+1.7*i,-25+2.4*sin(i*1.6),1.05,67*i)
		flower.position.y = Atlas.SEA-0.43


func _waystation(root: Node3D,region: Dictionary,rng: RandomNumberGenerator) -> void:
	var site: StringName = [&"sword_stele",&"hex_pavilion",&"ancient_house",&"cosmic_ruin"][rng.randi_range(0,3)]
	_place(root,site,11,-12,1.0,-22)
	_place(root,region.tree,-11,9)
	_place(root,&"stone_lantern",6,-5,0.75)
	if site == &"ancient_house":
		if AssetDropRegistry.has_drop(&"market_stall"):
			_place(root,&"market_stall",-11,-9,0.9,55)
		else:
			_piece(root,"stilt_house",-14,-12,8.4,40,-0.36)
		_piece(root,"woodcutter",-8,-8,1.8,25)
		_piece(root,"dog",-7,-6,0.91,-70)
	else:
		_piece(root,"traveler",6,5,1.78,-40)

# A single low-poly instanced stand fills the distance. The hero trees near
# roads and buildings keep their full models and support GLB substitutions.
func _grove(root: Node3D,reg: Dictionary,rng: RandomNumberGenerator,origin: Vector2) -> void:
	var transforms: Array[Transform3D] = []
	var count := 14 if reg.climate in ["sand","ember"] else 52
	var detailed := 0
	for j in count:
		var point := Vector2(rng.randf_range(-49,49),rng.randf_range(-49,49))
		var p := origin+point
		var d := Atlas.local(p)
		if d.length()<37 or Atlas.road_distance(d)<6.5:
			continue
		var h := _spec.sample_height(p.x,p.y)
		if h<0.6:
			continue
		if detailed<2:
			_place(root,reg.tree,point.x,point.y,rng.randf_range(0.82,1.36),rng.randf()*360)
			detailed += 1
			continue
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.55,1.36))
		transforms.append(Transform3D(basis,Vector3(point.x,h-0.45,point.y)))
	if transforms.is_empty():
		return
	if not _meshes.has(reg.climate):
		_meshes[reg.climate] = _tree(Color(COPSE[reg.climate]),reg.climate=="snow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _meshes[reg.climate]
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = mm
	root.add_child(trees)

func _tree(tint: Color,snow: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_crown(st,Vector3.ZERO,0.32,0.18,5,Color("#594238"))
	for i in 3:
		var center := Vector3(cos(2.4*i),3.7+1.18*i,sin(2.4*i)) if not snow else Vector3.UP*(2.6+1.87*i)
		var radius := 2.4-0.36*i
		var shade := tint.darkened(0.27-0.13*i)
		_crown(st,center,radius*0.45,radius,0.7,shade.darkened(0.19))
		_crown(st,center+Vector3.UP*0.7,radius,0.07 if snow else radius*0.52,2.5 if snow else 1.4,shade)
		if not snow:
			_crown(st,center+Vector3.UP*2.1,radius*0.52,0.02,0.52,shade.lightened(0.14))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

func _crown(st: SurfaceTool,origin: Vector3,base: float,top: float,h: float,col: Color) -> void:
	for i in 7:
		for k in [0,2,1,1,2,3]:
			var angle: float = (i+(k%2))*TAU/7.0
			var radial := Vector3(cos(angle),0,sin(angle))
			st.set_normal((radial+Vector3.UP*0.65).normalized())
			st.set_color(col)
			st.add_vertex(origin+radial*(top if k>=2 else base)+Vector3.UP*(h if k>=2 else 0.0))
