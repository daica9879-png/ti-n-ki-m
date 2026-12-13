class_name LotusIsle
extends Node3D
## A self-contained garden, built only when its atlas destination is selected.
const LAKE_LAYER := 1 << 17
const DIR := "res://assets/models/lake/"
const MAPS := "res://assets/textures/pbr_details/"
var rng := RandomNumberGenerator.new()
var batches: Dictionary = {}
var mirror: SubViewport
var eye: Camera3D
var lake: ShaderMaterial
var fauna: Array[MythicRig] = []
var elapsed := 0.0

func build(spec: WorldSpec,catalog: ModelCatalog) -> void:
	name = "LotusGarden"
	rng.seed = 241109
	ZoneBuilder._build_terrain_mesh(self,spec,88,264,load(MAPS+"sanctuary_ground_albedo.png"),
		load(MAPS+"sanctuary_ground_normal.png"),ZoneBuilder.TEX_CLIFF)
	# Keep the submerged terrain underside out of the mirror.
	for child in get_children():
		if child is MeshInstance3D:
			child.layers = LAKE_LAYER
	_pavilion()
	_grove()
	_flush()
	_pool()
	for i in 12:
		var fish := i<9
		var animal := catalog.mythical("cam_ly" if fish else "tien_hac",1.15 if fish else 2.3)
		add_child(animal)
		fauna.append(animal)
	_update_flock()

func _model(id: String,at: Vector3) -> Node3D:
	var source := load(DIR+id+".glb") as PackedScene
	var model := source.instantiate() as Node3D
	model.name = id
	add_child(model,true)
	model.position = at
	for part: Node in model.get_children():
		if part is MeshInstance3D:
			PbrMaterialEnhancer.use_painted_colors(part)
	return model

func _pavilion() -> void:
	_model("plinth",Vector3.UP*4.05)
	_model("vermilion_frame",Vector3.UP*LotusLayout.DECK)
	_model("moon_roof",Vector3.UP*8.07)
	var platform := CylinderShape3D.new()
	platform.radius = 3.21
	platform.height = 0.55
	RealmBuilder._static_body(self,platform,Transform3D(Basis.IDENTITY,Vector3.UP*4.325))
	for i in 6:
		var column := CylinderShape3D.new()
		column.radius = 0.18
		column.height = 3.5
		var p := Vector3(0,6.35,2.62).rotated(Vector3.UP,TAU*(i-0.5)/6)
		RealmBuilder._static_body(self,column,Transform3D(Basis.IDENTITY,p))
	var granite := StandardMaterial3D.new()
	granite.albedo_color = Color("b2aba0")
	granite.albedo_texture = load(MAPS+"lake_granite_albedo.png")
	granite.normal_enabled = true
	granite.normal_texture = load(MAPS+"lake_granite_normal.png")
	granite.roughness_texture = load(MAPS+"lake_granite_roughness.png")
	granite.emission_enabled = true
	granite.emission_texture = load(MAPS+"lake_granite_emissive.png")
	var slope := atan2(LotusLayout.RISE,LotusLayout.RUN)
	for i in LotusLayout.COUNT:
		var z := 3.22+(i+.5)*LotusLayout.RUN
		var y := LotusLayout.DECK-(i+.5)*LotusLayout.RISE
		var p := Vector3(LotusLayout.path_x(z),y,z)
		RealmBuilder._block(self,p-Vector3.UP*.17,Vector3(rng.randf_range(2.38,2.65),.36,.59),granite,rng.randf_range(-.027,.027),false)
		var ramp := BoxShape3D.new()
		ramp.size = Vector3(2.36,.23,Vector2(LotusLayout.RUN,LotusLayout.RISE).length()+.024)
		var basis := Basis(Vector3.RIGHT,slope)
		RealmBuilder._static_body(self,ramp,Transform3D(basis,p-basis.y*.115))

func _scatter(id: String,p: Vector3,s: Vector3,tilt:=0.0) -> void:
	if not batches.has(id):
		batches[id] = []
	var basis := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,tilt)
	batches[id].append(Transform3D(basis * Basis.from_scale(s),p))

func _grove() -> void:
	_pine(4.35,-1.4,.88,-.42)
	_pine(-10.2,2.4,.47,2.43)
	_banks()

func _pine(x: float,z: float,s: float,yaw: float) -> void:
	var trunk := _model("old_pine",Vector3(x,LotusLayout.height(x,z)-.46*s,z))
	trunk.rotation.y = yaw
	trunk.scale = Vector3.ONE*s
	for bud: Node3D in trunk.get_children():
		if not String(bud.name).begins_with("bud_"):
			continue
		var tip := trunk.transform*bud.position
		for j in (6 if s>.5 else 3):
			var offset := Vector3(rng.randf_range(-1,1),rng.randf_range(-.36,.47),rng.randf_range(-1,1))
			_scatter("leaf_spray",tip+s*(offset-Vector3.UP*.42),Vector3.ONE*s*rng.randf_range(.73,1.28),rng.randf_range(-.4,.4))

func _banks() -> void:
	for i in 164:
		var angle := rng.randf_range(0,TAU)
		var r := rng.randf_range(4.45,13.1)
		var x := r*cos(angle)*1.19
		var z := r*sin(angle)
		if z>0 and absf(x-LotusLayout.path_x(z))<2.5:
			continue
		var p := Vector3(x,LotusLayout.height(x,z),z)
		var s := rng.randf_range(.42,1.48)
		if i%3!=0:
			_scatter("schist_"+str(i%3-1 if i%4 else 2),p-Vector3.UP*.72*s,Vector3(s*1.18,s*rng.randf_range(.8,1.51),s),rng.randf_range(-.32,.32))
		if p.y>0.02:
			for j in 3:
				var at := p+Vector3(rng.randf_range(-.47,.47),0,rng.randf_range(-.47,.47))
				at.y = LotusLayout.height(at.x,at.z)
				_scatter("leaf_spray",at-Vector3.UP*.16,Vector3.ONE*rng.randf_range(.48,1.04))
	for i in 1850:
		var x := rng.randf_range(-15,15)
		var z := rng.randf_range(-14,14)
		var y := LotusLayout.height(x,z)
		if y<.04 or Vector2(x,z).length()<3.32 or (z>0 and absf(x-LotusLayout.path_x(z))<1.34):
			continue
		_scatter("sedge",Vector3(x,y-.076,z),Vector3.ONE*rng.randf_range(.54,1.48))
		if i%5==0:
			_scatter("lotus",Vector3(x,y-.05,z),Vector3.ONE*rng.randf_range(.36,.66))
	for i in 11:
		var a := rng.randf_range(0,TAU)
		var bank := Vector3(16.8*cos(a),0,14.1*sin(a))
		for j in 8:
			var p := bank+Vector3(rng.randf_range(-1.35,1.35),-.012,rng.randf_range(-1.35,1.35))
			if LotusLayout.height(p.x,p.z)<-.05:
				_scatter("lotus",p,Vector3.ONE*rng.randf_range(.42,1.03))

func _flush() -> void:
	for id: String in batches:
		var source := _model(id,Vector3.ZERO) if id!="lotus" else (load("res://assets/models/details/lotus.glb") as PackedScene).instantiate() as Node3D
		var part := source.get_child(0) as MeshInstance3D
		PbrMaterialEnhancer.use_painted_colors(part)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part.mesh
		var poses: Array = batches[id]
		mm.instance_count = poses.size()
		for i in poses.size():
			var pose: Transform3D = poses[i]
			mm.set_instance_transform(i,pose*part.transform)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		if id.begins_with("schist"):
			var stone := part.get_active_material(0).duplicate() as StandardMaterial3D
			stone.albedo_color = Color("adae99")
			stone.normal_scale = .48
			batch.material_override = stone
		if id in ["leaf_spray","sedge"]:
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/realm/lotus_leaves.gdshader")
			var src := part.get_active_material(0) as StandardMaterial3D
			mat.set_shader_parameter("pigment",src.albedo_texture)
			mat.set_shader_parameter("relief",src.normal_texture)
			mat.set_shader_parameter("grain",src.roughness_texture)
			mat.set_shader_parameter("light_map",src.emission_texture)
			batch.material_override = mat
		if id in ["sedge","lotus"]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.free()
		batch.name = "Garden_"+id
		add_child(batch)
	batches.clear()

func _pool() -> void:
	mirror = SubViewport.new()
	mirror.name = "LakeMirror"
	mirror.transparent_bg = true
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mirror.size = Vector2i(640,360)
	add_child(mirror)
	eye = Camera3D.new()
	eye.cull_mask = 1
	mirror.add_child(eye)
	eye.current = true
	lake = ShaderMaterial.new()
	lake.shader = preload("res://shaders/realm/lotus_water.gdshader")
	lake.set_shader_parameter("reflection",mirror.get_texture())
	lake.set_shader_parameter("ripples",load(MAPS+"lake_granite_normal.png"))
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*1800
	water.mesh = plane
	water.name = "MirrorLake"
	water.layers = LAKE_LAYER
	water.material_override = lake
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var surface := BoxShape3D.new()
	surface.size = Vector3(90,.2,90)
	RealmBuilder._static_body(self,surface,Transform3D(Basis.IDENTITY,Vector3.DOWN*.1))
	process_priority = 100

func _process(delta: float) -> void:
	elapsed += delta
	_update_flock()
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var size := get_viewport().get_visible_rect().size
	var width := clampi(int(size.x*.6),320,1024)
	var target := Vector2i(width,maxi(1,roundi(width*size.y/maxf(1,size.x))))
	if mirror.size!=target:
		mirror.size = target
	eye.projection = cam.projection
	eye.size = cam.size
	eye.fov = cam.fov
	eye.far = cam.far
	eye.keep_aspect = cam.keep_aspect
	var xf := cam.global_transform
	var flip := Vector3(1,-1,1)
	eye.global_transform = Transform3D(Basis(xf.basis.x*flip,-xf.basis.y*flip,xf.basis.z*flip),xf.origin*flip)

func _update_flock() -> void:
	for i in fauna.size():
		var fish := i<9
		var a := elapsed*(.105 if fish else .145)+i*(2.39 if fish else .16)
		var r := 14.6+float(i%3)*1.33 if fish else 22.0+i%2*1.4
		var y := -.29+.085*sin(3*a) if fish else 8.5+1.3*sin(2*a)
		fauna[i].position = Vector3(1.19*r*cos(a),y,r*sin(a))
		fauna[i].rotation.y = atan2(-1.19*sin(a),cos(a))
		fauna[i].pose(elapsed+i,1,0)
