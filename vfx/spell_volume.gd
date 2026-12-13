extends Node3D

enum Shape { SLASH, SEAL, IMPACT, PALM, ORBIT, RIFT, TREE, TITAN, EYE, FIST, SWORD }
const GOLD := Color("#ffb435")
const INK := Color("#182048")

const SURFACE := preload("res://shaders/spell_surface.gdshader")

static func material(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("pigment", color)
	return mat

static func ink_blade(root: Node3D) -> void:
	# Preserve the imported geometry and assign the same opaque palette as the summoned sword.
	for part in root.find_children("*","MeshInstance3D",true,false):
		var mesh := part as MeshInstance3D
		var source := mesh.get_active_material(0) as StandardMaterial3D
		if not source:
			continue
		var tint := source.albedo_color
		if source.emission_enabled:
			tint = Color("#36D6E9") if tint.r < 0.81 else Color("#1E6598")
		elif tint.r>tint.b:
			tint = GOLD
		else:
			tint = INK
		mesh.material_override = material(tint)

static func ring_mesh(radius: float, tube: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - tube
	torus.outer_radius = radius + tube
	torus.rings = 48
	torus.ring_segments = 6
	return torus

static func piece(parent: Node3D, mesh: Mesh, pos: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material(tint)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = pos
	return part

static func gem(parent: Node3D, pos: Vector3, dims: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	var node := piece(parent, mesh, pos, tint)
	node.scale = dims
	return node

static func rod(parent: Node3D, start: Vector3, end: Vector3, width: float, tint: Color, taper := 0.2) -> MeshInstance3D:
	var axis := end - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = width * taper
	mesh.bottom_radius = width
	mesh.radial_segments = 6
	mesh.height = axis.length()
	var node := piece(parent, mesh, (start + end) * 0.5, tint)
	node.quaternion = Quaternion(Vector3.UP, axis.normalized())
	return node

static func hand(parent: Node3D, color: Color, fist: bool) -> void:
	var bronze := color.darkened(0.42)
	gem(parent, Vector3.ZERO, Vector3(0.49,0.48,0.24), bronze)
	for i in range(4):
		var x := (i - 1.5) * 0.105
		var length := 0.32 - absf(x + 0.04) * 0.65
		var base := Vector3(x,0.15,0)
		var joint := base + Vector3(x * 0.21, length * 0.55, -0.04)
		var tip := joint + Vector3(x * 0.16, length * 0.45, -0.05)
		if fist:
			joint = base + Vector3(0,0.04,-0.13)
			tip = joint + Vector3(0,-0.20,0)
		rod(parent,base,joint,0.059,color,0.88)
		gem(parent,joint,Vector3.ONE * 0.11,bronze)
		rod(parent,joint,tip,0.05,color,0.74)
		gem(parent,tip,Vector3.ONE * 0.075,color)
	rod(parent,Vector3(-0.14,-0.08,0),Vector3(-0.31,0.09,-0.09),0.075,color,0.6)
	piece(parent,ring_mesh(0.105,0.012),Vector3(0,0,-0.12),GOLD).rotation.x = PI / 2
	gem(parent,Vector3(0,0,-0.13),Vector3.ONE * 0.09,Color.WHITE)
	rod(parent,Vector3(0,-0.19,0),Vector3(0,-0.34,0),0.14,bronze,1.2)
	for y: float in [-0.23,-0.31]:
		piece(parent,ring_mesh(0.16,0.017),Vector3(0,y,0),GOLD)

static func spawn(parent: Node, pos: Vector3, shape: Shape, size: float, duration: float, color: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	# Painted energy from the sprite library over the sculpted volume.
	DaoVFX.technique(parent, pos, shape, size, duration, color)
	var form := Node3D.new()
	root.add_child(form)
	var spin := 0.0
	match shape:
		Shape.SWORD:
			rod(form,Vector3.UP * 0.67,Vector3.ZERO,0.075,color,0.01)
			rod(form,Vector3.UP * 0.67,Vector3.UP * 0.94,0.026,INK,0.9)
			gem(form,Vector3.UP * 0.96,Vector3.ONE * 0.09,GOLD)
			for side: float in [-1,1]:
				rod(form,Vector3.UP * 0.66,Vector3(side * 0.21,0.77,0),0.046,GOLD)
				rod(form,Vector3(side * 0.07,0.65,0),Vector3(side * 0.17,0.48,0),0.021,INK)
				rod(form,Vector3(0,0.64,side * 0.069),Vector3(0,0.09,side * 0.01),0.012,INK)
			piece(form,ring_mesh(0.14,0.009),Vector3.UP * 0.66,GOLD).rotation.x = PI / 2
			spin = 1.6
		Shape.PALM, Shape.FIST:
			hand(form,color,shape == Shape.FIST)
		Shape.RIFT, Shape.EYE:
			gem(form,Vector3.ZERO,Vector3(0.91,0.47,0.37),Color("#190d37"))
			gem(form,Vector3.ZERO,Vector3(0.38,0.43,0.39),color)
			gem(form,Vector3.ZERO,Vector3(0.09,0.40,0.42),INK)
			for i in range(3):
				var band := piece(form,ring_mesh(0.42 + i * 0.05,0.012),Vector3.ZERO,color)
				band.rotation.x = 1.1 + i * 0.37
				band.rotation.z = i * 0.48
				band.create_tween().tween_property(band,"rotation:z",TAU + i * 0.48,duration)
			if shape == Shape.RIFT:
				form.rotation.z = PI / 2
		Shape.TREE:
			rod(form,Vector3.ZERO,Vector3(0,0.58,0),0.085,Color("#674331"))
			for i in range(15):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,i * 2.4)
				var fork := Vector3.UP * (0.20 + i * 0.025)
				var crown := fork + axis * (0.38 - i * 0.018) + Vector3.UP * 0.18
				rod(form,fork,crown,0.038,GOLD)
				var bud := gem(form,crown,Vector3.ONE,Color("#08604e").lerp(color,i / 16.0))
				bud.scale = Vector3.ONE * 0.01
				bud.create_tween().tween_property(bud,"scale",Vector3(0.35,0.19,0.32),0.32).set_delay(i * 0.024)
				rod(form,Vector3.UP * 0.12,axis * 0.35,0.046,Color("#714534"))
		Shape.TITAN:
			gem(form,Vector3.UP * 0.36,Vector3(0.68,0.70,0.39),INK)
			gem(form,Vector3.UP * 0.76,Vector3(0.33,0.37,0.32),Color("#773121"))
			gem(form,Vector3(0,0.46,0.19),Vector3.ONE * 0.18,GOLD)
			for side: float in [-1,1]:
				rod(form,Vector3(0,0.74,0.15),Vector3(side * 0.13,0.78,0.12),0.021,GOLD)
				rod(form,Vector3(side * 0.10,0.8,0),Vector3(side * 0.24,1.02,0),0.062,GOLD)
				gem(form,Vector3(side * 0.34,0.53,0),Vector3.ONE * 0.32,color.darkened(0.45))
				var fist := Node3D.new()
				form.add_child(fist)
				fist.position = Vector3(side * 0.38,0.33,0.19)
				fist.rotation.y = PI
				fist.scale = Vector3.ONE * 0.55
				hand(fist,color,true)
				var punch := fist.create_tween().set_loops(2)
				punch.tween_property(fist,"position:z",0.55,0.21).set_delay(0.1 if side < 0 else 1.25)
				punch.tween_property(fist,"position:z",0.19,0.72)
				punch.tween_interval(1.27 if side < 0 else 0.12)
		Shape.SLASH:
			for i in range(18):
				var a := -1.32 + i * 0.15
				var p := Vector3(sin(a),0,-cos(a)) * 0.5
				rod(form,p,p.rotated(Vector3.UP,-0.15),0.008 + 0.046 * sin(PI * i / 18),color,0.9)
			form.rotation.z = 0.43
			spin = 1.8
		_:
			spin = 1.35
			for i in range(2):
				var ring := piece(form,ring_mesh(0.46 - i * 0.11,0.009),Vector3.ZERO,color)
				if shape == Shape.ORBIT:
					ring.rotation.x = 0.69 if i else -0.69
			for i in range(10):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU * i / 10)
				if shape == Shape.IMPACT:
					rod(form,axis * 0.19,axis * 0.48 + Vector3.UP * (0.12 + 0.16 * absf(sin(i))),0.032,color)
				else:
					rod(form,axis * 0.36,axis * 0.49 + Vector3.UP * 0.055,0.026,GOLD)
	var tween := root.create_tween()
	tween.tween_method(func(t: float):
		var rise := smoothstep(0,0.22,t)
		var fade := 1.0 - smoothstep(0.71,1.0,t)
		var scale_factor := rise * fade
		if shape in [Shape.IMPACT, Shape.SEAL]:
			scale_factor = 0.21 + 0.86 * (1.0 - pow(1.0 - t,3))
			for child in form.get_children():
				child.transparency = 1.0 - fade
		form.scale = Vector3.ONE * maxf(0.001,size * scale_factor)
		form.rotation.y = spin * t
	,0.0,1.0,duration)
	tween.tween_callback(root.queue_free)
	return root
