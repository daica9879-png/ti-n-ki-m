class_name RealmExpedition
extends RefCounted

static func _put(root: Node3D, item: Node3D, p: Vector3) -> void:
	item.position = p
	root.add_child(item)

static func _mesh(root: Node3D,mesh: Mesh,p: Vector3,mat: Material=null) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	_put(root,item,p)
	return item

static var _karst := {}

## Đại Việt spires carry no material of their own; without the karst shader
## they render as bare white plaster. Each field gets its own moss crown.
static func _spire(catalog: ModelCatalog,id: String,span: float,k: int) -> MeshInstance3D:
	var peak := catalog.viet.make(id,span)
	if not _karst.has(k):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/jade_karst.gdshader")
		mat.set_shader_parameter("stone",WorldChunkBuilder.TEX_CLIFF)
		mat.set_shader_parameter("lichen",WorldChunkBuilder.TEX_GROUND)
		mat.set_shader_parameter("crown",[Color("#467E44"),Color("#A64129"),Color("#4B3F6E")][k])
		_karst[k] = mat
	peak.material_override = _karst[k]
	return peak

static func build(root: Node3D,spec: WorldSpec,catalog: ModelCatalog) -> void:
	var lay := spec.expedition
	var k := lay.kind
	if k!=1:
		RealmBeasts.wildlife(root,catalog,k==0)
	var color: Color = [Color("#77ffc1"),Color("#ff681c"),Color("#9473ff")][k]
	ZoneBuilder._build_terrain_mesh(root,spec,lay.half*2,int(lay.half),load(lay.ground_path()+"_albedo.png"),load(lay.ground_path()+"_normal.png"),RealmBuilder.TEX_CLIFF,RealmBuilder.TEX_STONE,true)
	var ridges: Array = [
		["#306b52","#3d7381","#688aa7","#91b4cc","#9ddaba"],
		["#462032","#672f45","#924054","#ba6772","#ea8956"],
		["#302246","#45347a","#5f5596","#8972aa","#8562b9"]][k]
	ZoneBuilder.add_ink_horizon_ring(root,ridges)
	var flow := ShaderMaterial.new()
	flow.shader = RealmBuilder.LIQUID_SHADER
	flow.set_shader_parameter("lava",1.0 if k==1 else 0.0)
	flow.set_shader_parameter("radius",lay.half*1.5)
	if k==1:
		flow.set_shader_parameter("hot_col",Vector3(2.8,0.56,0.07))
	if k==2:
		flow.set_shader_parameter("deep_col",Color("#242d90"))
		flow.set_shader_parameter("shallow_col",color)
		flow.set_shader_parameter("sky_col",color)
		flow.set_shader_parameter("souls",1.0)
	var river := PlaneMesh.new()
	river.size = Vector2(2*lay.half,60)
	var current := _mesh(root,river,Vector3.ZERO,flow)
	current.name = "Current"
	if k!=1:
		LakeMirror.attach(root,current,flow)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = preload("res://assets/textures/pbr_details/mossy_stone_albedo.png")
	stone.uv1_scale = Vector3(3,5,1)
	stone.albedo_color = Color("#89ac86") if k==0 else Color("#776b89")
	stone.roughness = 0.79
	stone.normal_enabled = true
	stone.normal_texture = preload("res://assets/textures/pbr_details/mossy_stone_normal.png")
	stone.roughness_texture = preload("res://assets/textures/pbr_details/mossy_stone_roughness.png")
	stone.emission_enabled = true
	stone.emission_texture = preload("res://assets/textures/pbr_details/mossy_stone_emissive.png")
	if k==1:
		stone.albedo_texture = preload("res://assets/textures/pbr_details/lava_crust_albedo.png")
		stone.normal_texture = preload("res://assets/textures/pbr_details/lava_crust_normal.png")
		stone.roughness_texture = preload("res://assets/textures/pbr_details/lava_crust_roughness.png")
		stone.emission_enabled = true
		stone.emission_texture = preload("res://assets/textures/pbr_details/lava_crust_emissive.png")
		# Cooled basalt: dark rock so only the cracks carry the heat.
		stone.albedo_color = Color(0.3,0.25,0.24)
		stone.emission_energy_multiplier = 0.9
	var light := RealmBuilder._flat_material("seal_"+spec.biome,color,color,1.6)
	for j in range(-1,2):
		var pos := Vector3(0,3.5,j*lay.SPAN)
		var deck := RealmBuilder._block(root,pos,Vector3(lay.WIDTH,1,lay.SPAN),stone)
		deck.name = "Span%d" % (j+2)
		for side in [-1,1]:
			var edge := Vector3(side*4.8,4,pos.z)
			if k==1:
				ZoneBuilder.spawn_iron_chain_span(root,catalog,edge+Vector3(0,1.5,-10),edge+Vector3(0,1.5,10))
			else:
				RealmBuilder._block(root,edge+Vector3.UP*0.45,Vector3(0.38,0.9,20),stone,0,false)
			RealmBuilder._block(root,edge,Vector3(0.84,3.6,0.84),stone,0,false)
			RealmBuilder._block(root,Vector3(side*4,-0.6,pos.z-10),Vector3(1.2,8.2,1.2),stone,0,false)
	var crossing := RiverCrossing.new()
	root.add_child(crossing)
	crossing.assemble(catalog,lay,color)
	var shrine := Vector3(0,4,-74)
	RealmBuilder._block(root,shrine-Vector3.UP*0.49,Vector3(26,0.98,24),stone)
	if k==0:
		var seal := ShaderMaterial.new()
		seal.shader = preload("res://shaders/procedural_sigil.gdshader")
		seal.set_shader_parameter("u_written",1.0)
		seal.set_shader_parameter("pigment",color)
		var plate := CylinderMesh.new()
		plate.top_radius = 1
		plate.height = 0.01
		var rune := _mesh(root,plate,shrine+Vector3.UP*0.04,seal)
		rune.scale = Vector3(10,1,10)
		for i in 4:
			_put(root,catalog.spawn_raw(&"sword_stele",2.0),shrine+Vector3(10,0,10).rotated(Vector3.UP,i*PI/2))
		for side in [-1,1]:
			_put(root,_spire(catalog,"spire_a",30,k),Vector3(side*68,-7,-10))
			ZoneBuilder.add_waterfall(root,Vector3(side*68,17,1),9,18,0)
			var cave := Vector3(side*41,0,-78)
			cave.y = spec.sample_height(cave.x,cave.z)
			for dx in [-1,1]:
				_put(root,_spire(catalog,"spire_b",17,k),cave+Vector3(dx*8,-3,0))
			var arch := _spire(catalog,"spire_a",23,k)
			arch.scale.y *= 0.27
			_put(root,arch,cave+Vector3.UP*8)
	elif k==1:
		_put(root,catalog.spawn_raw(&"cosmic_ruin",2.1),shrine)
		for side in [-1,1]:
			_mesh(root,RealmMeshes.demon_tower(26+side*7,stone,light),shrine+Vector3(side*11,0,-8))
	else:
		_mesh(root,RealmMeshes.horn_gate(25,RealmBuilder._gold(),stone),shrine)
		_put(root,catalog.spawn_raw(&"star_void_gate",1.4),shrine)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317+k
	for i in 116:
		var x := rng.randf_range(22,lay.half-7)*(-1 if i%2 else 1)
		var z := rng.randf_range(-lay.half+5,lay.half-5)
		if (x<0 and x> -31 and z>10 and z<46) or (absf(z)<28 and k!=1):
			continue
		var at := Vector3(x,spec.sample_height(x,z)-0.7,z)
		if k==1:
			var pillar := CylinderMesh.new()
			pillar.radial_segments = 6
			pillar.height = rng.randf_range(6,32)
			pillar.top_radius = 3
			pillar.bottom_radius = 4
			var column := _mesh(root,pillar,at+Vector3.UP*pillar.height*0.5,stone)
			column.rotation.z = sin(x)*0.135
		elif i%4==0:
			_put(root,_spire(catalog,"spire_c",rng.randf_range(14,38),k),at)
		else:
			_put(root,catalog.spawn_raw(&"cliff_pine" if k==0 else &"peach_tree",rng.randf_range(1.3,2.8)),at)
	for i in 9:
		ZoneBuilder.add_mist_ribbon(root,Vector3(i*34-136,3,-10),56,6,15,color,0.18)
	ZoneBuilder._add_ambient_particles(root,"Ash" if k==1 else "SpiritMotes",480,Vector3(110,12,110),10,color,1.5,Vector3(0.2,1,0),0.3,1.3,Vector3.UP*0.12,Vector2(0.13,0.13),6)
