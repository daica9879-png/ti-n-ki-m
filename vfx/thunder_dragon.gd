extends Node3D

const COUNT := 42
const LIFE := 3.6
const JADE := Color("#16cbef")
const INDIGO := Color("#143289")
const GOLD := Color("#ffc34d")
var body := ImmediateMesh.new()
var fins: Array[Node3D] = []
var head := Node3D.new()
var jaw := Node3D.new()
var age := 0.0

func _ready() -> void:
	var skin := MeshInstance3D.new()
	skin.mesh = body
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.material_override = material
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)
	add_child(head)
	head.add_child(jaw)
	_part(head, Vector3.ZERO, Vector3(1.4, 1.22, 1.8), INDIGO)
	_part(head, Vector3(0, 0, -0.96), Vector3(1.04, 0.63, 1.6), JADE)
	_part(jaw, Vector3(0, -0.36, -0.94), Vector3(0.92, 0.26, 1.5), GOLD)
	for sign_x: float in [-1.0, 1.0]:
		_part(head, Vector3(sign_x * 0.46, 0.22, -0.66), Vector3(0.4, 0.28, 0.44), Color.WHITE)
		_part(head, Vector3(sign_x * 0.42, 0.43, -0.52), Vector3(0.76, 0.13, 0.49), GOLD).rotation.z = sign_x * 0.35
		_part(head, Vector3(sign_x * 0.52, 0.86, 0.67), Vector3(0.35, 1.94, 0.4), GOLD, true).rotation = Vector3(0.85, 0, -sign_x * 0.33)
		_part(head, Vector3(sign_x * 0.36, -0.29, -1.46), Vector3(0.15, 0.47, 0.15), Color.WHITE, true).rotation.x = PI
		for i in range(5):
			var fin := _part(head, Vector3(sign_x * 0.60, 0.37 - i * 0.17, 0.35), Vector3(0.46, 1.9 - i * 0.14, 0.42), JADE, true)
			fin.rotation = Vector3(1.04 + i * 0.21, 0.54 * sign_x, 0)
		var last := Vector3(sign_x * 0.36,0,-1.42)
		for i in range(1,9):
			var t := i / 8.0
			var tip := Vector3(sign_x * (0.36 + t * 1.3),sin(t * TAU) * 0.31,-1.42 + t * t * 1.45)
			preload("res://vfx/spell_volume.gd").rod(head,last,tip,0.045 - t * 0.027,GOLD,0.88)
			last = tip
	for i in range(0,COUNT,2):
		var fin := Node3D.new()
		add_child(fin)
		fins.append(fin)
		_part(fin,Vector3(0,0.67,0.18),Vector3(0.28,1.03,0.34),GOLD if i % 6 == 0 else JADE,true).rotation.x = 0.68
	_process(0)

func _part(parent: Node3D, pos: Vector3, dims: Vector3, color: Color, spike := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := preload("res://vfx/spell_volume.gd").material(color)
	if spike:
		var cone := CylinderMesh.new()
		cone.top_radius = 0
		cone.radial_segments = 7
		part.mesh = cone
	else:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 6
		part.mesh = sphere
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = pos
	part.scale = dims
	return part

func _path(t: float) -> Vector3:
	var angle := t * 3.45 - 1.2
	var radius := 4.6 + 0.65 * sin(2.5 * angle)
	var y := 2.9 + sin(angle * 2.0) * 1.28 - sin(angle) * 0.85
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	var strength := smoothstep(0.0, 0.19, age) * (1.0 - smoothstep(3.2, LIFE, age))
	head.position = _path(age)
	head.basis = Basis.looking_at(_path(age + 0.01) - head.position).scaled(Vector3.ONE * maxf(strength, 0.001))
	jaw.rotation.x = -0.13 - 0.31 * pow(absf(cos(age * PI / 0.42)), 6)
	body.clear_surfaces()
	var rings: Array[PackedVector3Array] = []
	for i in range(COUNT + 1):
		var u := float(i) / COUNT
		var t := age - u * 1.35
		var spine := _path(t)
		var frame := Basis.looking_at(_path(t + 0.01) - spine)
		var width := strength * (0.57 - 0.52 * pow(u, 2)) * smoothstep(-0.33, 0.03, t)
		if i < COUNT and i % 2 == 0:
			var fin := fins[i >> 1]
			fin.position = spine
			fin.basis = frame.scaled(Vector3.ONE * maxf(0.001,width * 1.8))
		var ring := PackedVector3Array()
		for j in range(12):
			var a := TAU * j / 12.0
			var crest := 1.95 if j == 0 and i % 2 == 0 else 1.0
			ring.append(spine + frame * Vector3(sin(a), cos(a) * crest, 0) * width)
		rings.append(ring)
	body.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(COUNT):
		for j in range(12):
			var col := INDIGO.lerp(JADE, 0.28 if i % 2 else 0.05)
			if j in [0, 11, 3, 8]:
				col = JADE
			elif j in [5, 6]:
				col = GOLD
			body.surface_set_color(col.darkened(0.32 * absf(sin(j * PI / 6.0))))
			var next := (j + 1) % 12
			body.surface_add_vertex(rings[i][j])
			body.surface_add_vertex(rings[i + 1][j])
			body.surface_add_vertex(rings[i][next])
			body.surface_add_vertex(rings[i][next])
			body.surface_add_vertex(rings[i + 1][j])
			body.surface_add_vertex(rings[i + 1][next])
	body.surface_end()
