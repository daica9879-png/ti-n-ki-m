class_name RiverCrossing
extends Node3D
## Named meshes are the sockets for lights and motion on each waterfront.
var moving: Node3D
var rest := Transform3D.IDENTITY
var clock := 0.0
var kind: int
var pigment: Color
var pulse: OmniLight3D
var wick: StandardMaterial3D

func assemble(catalog: ModelCatalog,lay: ExpeditionLayout,tint: Color) -> void:
	name = "RiverCrossing"
	kind = lay.kind
	pigment = tint
	var kit: Dictionary = catalog.decor.crossings[RealmZones.FIELDS[kind]]
	for z in [-20,0,20]:
		for side in [-1,1]:
			var at := Vector3(4.8*side,5.8,z)
			var lamp := _piece(kit.lamp,at)
			var flame := lamp.get_node("wick") as MeshInstance3D
			if not wick:
				wick = flame.get_active_material(0).duplicate() as StandardMaterial3D
				wick.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				wick.emission = pigment
				wick.emission_energy_multiplier = 1.7
			flame.material_override = wick
			_light(at+Vector3.UP*0.8,4.8)
	match kind:
		0:
			_piece(kit.landmark,Vector3(-14,3.5,34))
			moving = _piece(kit.companion,Vector3(-14,-1.9,22)).get_node("wheel")
			pulse = _light(Vector3(-14,5.8,34),6)
		1:
			var forge := _piece(kit.landmark,Vector3(-16,3.94,35))
			moving = forge.get_node("ember")
			var core := moving as MeshInstance3D
			var glow := core.get_active_material(0).duplicate() as StandardMaterial3D
			glow.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			glow.emission = Color("#ff691c")
			glow.emission_energy_multiplier = 1.35
			core.material_override = glow
			_piece(kit.companion,Vector3(-10,4,32))
			pulse = _light(Vector3(-16,10,36),10)
		2:
			_piece(kit.landmark,Vector3(lay.PIER.x,-0.325,lay.PIER.y))
			var deck := BoxShape3D.new()
			deck.size = Vector3(lay.PIER_SIZE.x,0.29,lay.PIER_SIZE.y)
			RealmBuilder._static_body(self,deck,Transform3D(Basis.IDENTITY,Vector3(lay.PIER.x,lay.DECK-0.145,lay.PIER.y)))
			moving = _piece(kit.companion,Vector3(-14,-0.23,16))
			pulse = _light(Vector3(-14,2,16),7)
	rest = moving.transform

func _piece(id: String,at: Vector3) -> Node3D:
	var packed := load("res://assets/models/crossings/"+id+".glb") as PackedScene
	var model := packed.instantiate() as Node3D
	model.name = id
	model.position = at
	for child: Node in model.get_children():
		if child is MeshInstance3D:
			PbrMaterialEnhancer.use_painted_colors(child)
	add_child(model,true)
	return model

func _light(at: Vector3,radius: float) -> OmniLight3D:
	var source := OmniLight3D.new()
	source.position = at
	source.light_color = pigment
	source.light_energy = 1.25
	source.omni_range = radius
	source.distance_fade_enabled = true
	source.distance_fade_begin = 32
	source.distance_fade_length = 14
	add_child(source)
	return source

func _process(delta: float) -> void:
	clock += delta
	pulse.light_energy = 2.4+sin(clock*3.4)*0.42
	var pose := rest
	match kind:
		0: pose.basis = rest.basis.rotated(Vector3.BACK,clock*0.54)
		1:
			pose.basis = rest.basis.rotated(Vector3.UP,clock*1.3)
			pose.origin.y += sin(clock*2)*0.26
		2:
			pose.origin.y += sin(clock*1.57)*0.11
			pose.basis = rest.basis.rotated(Vector3.RIGHT,sin(clock*1.9)*0.045)
	moving.transform = pose
