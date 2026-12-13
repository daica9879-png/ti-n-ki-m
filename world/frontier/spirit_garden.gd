extends RefCounted
## One instanced batch per species in each patch. UV.x selects leaves, petals, insects or fireflies.
const MAGIC := preload("res://shaders/spirit_garden.gdshader")
var _meshes: Array[ArrayMesh] = []
var _st := SurfaceTool.new()

func _face(a: Vector3,b: Vector3,c: Vector3,color: Color,kind: int,wing := false) -> void:
	_st.set_uv(Vector2(kind,1 if wing else 0))
	_st.set_normal(Vector3.UP)
	_st.set_color(color)
	for point in [a,b,c]:
		_st.add_vertex(point)

func _flower() -> void:
	for i in 9:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var w := d.cross(Vector3.UP)*0.063
		var mid := d*0.15+Vector3.UP*0.21
		var tip := d*0.34+Vector3.UP*(0.16+i*0.026)
		_face(Vector3.ZERO,mid-w,tip,Color("#187264"),0)
		_face(Vector3.ZERO,tip,mid+w,Color("#4ca953"),0)
	var heart := Vector3.UP*0.49
	for i in 3:
		var side := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3)*0.015
		_face(side,-side,heart,Color("#519E53"),0)
	for i in 10:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10)
		var w := d.cross(Vector3.UP)*0.049
		var tip := heart+d*0.146+Vector3.UP*(0.061+0.046*(i%2))
		var mid := heart.lerp(tip,0.62)
		_face(heart,mid-w,tip,Color("#36C4CA"),1)
		_face(heart,tip,mid+w,Color("#B3F9EC"),1)
		_face(heart,heart+w,heart+Vector3.UP*0.083,Color("#FFD661"),1)

func _insect(dragonfly: bool) -> void:
	var body := Color("#163443")
	var tone := Color("#61DEFA") if dragonfly else Color("#FFA831")
	var length := 0.124 if dragonfly else 0.062
	_face(Vector3.FORWARD*length,Vector3(0.014,0,0.06),Vector3(-0.014,0,0.06),body,2)
	for side in [-1,1]:
		for lobe in [-1,1]:
			var tip := Vector3(0.155*side,0,0.076*lobe)
			var edge := Vector3(0.113*side,0,0.008*lobe)
			var tail := Vector3(0.068*side,0,0.092*lobe)
			if dragonfly:
				tip.z *= 0.56
				tail.z *= 0.56
			_face(Vector3.ZERO,tip,edge,tone,2,true)
			_face(Vector3.ZERO,tail,tip,body,2,true)
			_face(Vector3.ZERO,tail*0.8,tip*0.75,tone,2,true)

func _build() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flower()
	_meshes.append(_st.commit())
	for kind in 3:
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind<2:
			_insect(kind==1)
		else:
			for side in 4:
				var d := Vector3.RIGHT.rotated(Vector3.UP,side*PI/2)*0.024
				for h in [-0.038,0.038]:
					_face(d,d.rotated(Vector3.UP,PI/2),Vector3.UP*h,Color("#E7FF8A"),3)
		_meshes.append(_st.commit())
	var mat := ShaderMaterial.new()
	mat.shader = MAGIC
	for part in _meshes:
		part.surface_set_material(0,mat)

func scatter(root: Node3D,spec: WorldSpec,origin: Vector2,focus: Vector2,rng: RandomNumberGenerator) -> void:
	if _meshes.is_empty():
		_build()
	for kind in 4:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.use_colors = true
		batch.mesh = _meshes[kind]
		batch.instance_count = [66,5,4,32][kind]
		var count := 0
		for i in batch.instance_count:
			var p := focus+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(0.35,5.6)
			var world := origin+p
			var y := spec.sample_height(world.x,world.y)
			if y<0.24 or spec.sample_path_weight(world.x,world.y)>0.4:
				continue
			var lift := -0.07 if kind==0 else rng.randf_range(0.65,1.85)
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.73,1.38))
			batch.set_instance_transform(count,Transform3D(basis,Vector3(p.x,y+lift,p.y)))
			batch.set_instance_color(count,Color.WHITE)
			batch.set_instance_custom_data(count,Color(rng.randf(),rng.randf(),0,1))
			count += 1
		if count==0:
			continue
		batch.visible_instance_count = count
		var node := MultiMeshInstance3D.new()
		node.name = ["JadeLotus","Butterflies","Dragonflies","Fireflies"][kind]
		node.multimesh = batch
		node.extra_cull_margin = 1.8
		node.visibility_range_end = 48
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
