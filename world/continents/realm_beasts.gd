class_name RealmBeasts
extends Node3D
## The great creatures of the twin realms, in flight.
##
## Thiên Giới: a golden dragon (Kim Long) coiling over the palace with its
## pearl, an azure dragon (Thanh Long) sweeping round the outer isles, a
## phoenix trailing golden fire, and cranes in V-formation between the isles.
## Ma Giới: a black dragon (Hắc Long) with lava seams round the keep, a blood
## dragon (Huyết Long) over the outer isles, and swarms of bats round towers.
##
## Each creature takes its RealmModels slot when the file is supplied
## (tg_dragon, tg_phoenix, tg_crane, mg_dragon, mg_bat): the model then flies
## the same path with its own animation, in place of the procedural stand-in.

const DRAGON_SHADER := preload("res://shaders/realm/realm_dragon.gdshader")
const CRANE_SHADER := preload("res://shaders/realm/realm_crane.gdshader")
const STREAM_SHADER := preload("res://shaders/realm/realm_stream.gdshader")
const SEGMENTS := 44

var side := RealmLayout.CELESTIAL
var _t := 0.0
## Procedural dragons: {curve, length, speed, offset, radius, spacing,
## body: MultiMesh, spikes: MultiMesh, legs: MultiMesh, head: Node3D,
## pearl: Node3D or null, wave}.
var _dragons: Array[Dictionary] = []
## Anything that just follows a path: {node, curve, length, speed, offset, bank}.
var _riders: Array[Dictionary] = []
## Birds and bats: {mm: MultiMesh, paths: Array[Dictionary]} or slot nodes.
var _flocks: Array[Dictionary] = []
var _wildlife: Array[MythicRig] = []

func setup(p_side: int, lay: RealmLayout) -> void:
	side = p_side
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if side == RealmLayout.CELESTIAL:
		_dragon(lay, "KimLong", Vector3(0, 0, -40), 175.0, 150.0, 132.0, 24.0, 70.0, 2.3, 0.055, 11, _celestial_gold(), true)
		_dragon(lay, "ThanhLong", Vector3(0, 0, 0), 360.0, 330.0, 96.0, 30.0, 58.0, 1.9, -0.035, 23, _celestial_azure(), false)
		_phoenix(lay)
		_crane_formations(lay)
	else:
		_dragon(lay, "HacLong", Vector3(70, 0, 0), 185.0, 160.0, 150.0, 26.0, 80.0, 2.8, 0.05, 31, _demon_black(), false)
		_dragon(lay, "HuyetLong", Vector3(0, 0, 0), 370.0, 340.0, 105.0, 34.0, 62.0, 2.2, -0.032, 47, _demon_blood(), false)
		_bat_swarms(lay)
	_process(0.0)

func _process(delta: float) -> void:
	_t += delta
	for i in _wildlife.size():
		_swim_or_fly(_wildlife[i],i)
	for d in _dragons:
		_update_dragon(d)
	for r in _riders:
		_update_rider(r)
	for f in _flocks:
		_update_flock(f)

# ------------------------------------------------------------------ paths

## A closed loop round `centre` at `height`, lifted wherever the islands (or
## the crags on their mountains) rise beneath it.
func _loop(lay: RealmLayout, centre: Vector3, rx: float, rz: float, height: float, rise: float, seed_value: int) -> Curve3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ph := rng.randf() * TAU
	var wx := rng.randf_range(0.12, 0.22)
	var wz := rng.randf_range(0.10, 0.2)
	var curve := Curve3D.new()
	curve.bake_interval = 1.5
	var n := 96
	var first := Vector3.ZERO
	for i in n:
		var u := TAU * float(i) / n
		var x := centre.x + rx * cos(u) + rx * wx * sin(2.0 * u + ph)
		var z := centre.z + rz * sin(u) + rz * wz * cos(3.0 * u + ph)
		var y := height + rise * sin(3.0 * u + ph * 1.7)
		var ground := lay.height(x, z)
		if ground > RealmLayout.VOID_Y + 1.0:
			y = maxf(y, ground + 72.0)
		var p := Vector3(x, y, z)
		if i == 0:
			first = p
		curve.add_point(p)
	curve.add_point(first)
	return curve

static func _frame(curve: Curve3D, length: float, at: float) -> Array:
	var a := fposmod(at, length)
	var p := curve.sample_baked(a, true)
	var ahead := curve.sample_baked(fposmod(a + 2.0, length), true)
	var behind := curve.sample_baked(fposmod(a - 2.0, length), true)
	var dir := (ahead - behind)
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	return [p, dir.normalized()]

# ------------------------------------------------------------------ dragons

func _celestial_gold() -> Dictionary:
	return {"scale": Color(0.95, 0.68, 0.22), "belly": Color(1.0, 0.9, 0.62), "rim": Vector3(1.4, 0.9, 0.3),
		"seam": Vector3.ZERO, "metal": 0.75, "spike": Color(0.78, 0.12, 0.06), "horn": Color(0.93, 0.87, 0.72),
		"eye": Color(1.0, 0.75, 0.2), "eye_glow": 3.0, "pearl": Color(1.0, 0.85, 0.45)}

func _celestial_azure() -> Dictionary:
	return {"scale": Color(0.16, 0.52, 0.50), "belly": Color(0.86, 0.9, 0.72), "rim": Vector3(0.45, 1.25, 1.1),
		"seam": Vector3.ZERO, "metal": 0.6, "spike": Color(0.9, 0.82, 0.55), "horn": Color(0.9, 0.86, 0.74),
		"eye": Color(0.6, 1.0, 0.9), "eye_glow": 2.5}

func _demon_black() -> Dictionary:
	return {"scale": Color(0.09, 0.07, 0.09), "belly": Color(0.3, 0.1, 0.08), "rim": Vector3(1.5, 0.28, 0.08),
		"seam": Vector3(1.8, 0.34, 0.05), "metal": 0.45, "spike": Color(0.82, 0.76, 0.66), "horn": Color(0.8, 0.74, 0.64),
		"eye": Color(1.0, 0.2, 0.05), "eye_glow": 5.0}

func _demon_blood() -> Dictionary:
	return {"scale": Color(0.42, 0.05, 0.05), "belly": Color(0.18, 0.05, 0.06), "rim": Vector3(1.3, 0.2, 0.15),
		"seam": Vector3(1.4, 0.22, 0.04), "metal": 0.5, "spike": Color(0.12, 0.09, 0.1), "horn": Color(0.15, 0.1, 0.1),
		"eye": Color(1.0, 0.55, 0.1), "eye_glow": 5.0}

func _plain(albedo: Color, glow := 0.0, cull_off := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.5
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = albedo
		m.emission_energy_multiplier = glow
	if cull_off:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _dragon(lay: RealmLayout, dragon_name: String, centre: Vector3, rx: float, rz: float, height: float, rise: float,
		length: float, radius: float, speed: float, seed_value: int, look: Dictionary, pearl: bool) -> void:
	var curve := _loop(lay, centre, rx, rz, height, rise, seed_value)
	var path_len := curve.get_baked_length()
	var slot := ("tg" if side == RealmLayout.CELESTIAL else "mg") + "_dragon"
	var supplied := RealmModels.scene(slot)
	if supplied != null:
		supplied.name = dragon_name
		add_child(supplied)
		_riders.append({"node": supplied, "curve": curve, "length": path_len, "speed": speed * path_len, "offset": float(seed_value) * 37.0, "bank": 0.0})
		return
	var hide := ShaderMaterial.new()
	hide.shader = DRAGON_SHADER
	hide.set_shader_parameter("scale_col", look.scale)
	hide.set_shader_parameter("belly_col", look.belly)
	hide.set_shader_parameter("rim_col", look.rim)
	hide.set_shader_parameter("seam_col", look.seam)
	hide.set_shader_parameter("metal", look.metal)
	var holder := Node3D.new()
	holder.name = dragon_name
	add_child(holder)
	var seg := SphereMesh.new()
	seg.radius = 1.0
	seg.height = 2.0
	seg.radial_segments = 14
	seg.rings = 8
	var body := _multimesh(holder, "Body", seg, SEGMENTS, hide)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	var spikes := _multimesh(holder, "Spikes", cone, SEGMENTS - 4, _plain(look.spike))
	var legs := _multimesh(holder, "Legs", RealmMeshes.dragon_leg(), 4, _plain(look.horn, 0.0, true))
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = RealmMeshes.dragon_head(hide, _plain(look.horn), _plain(look.eye, float(look.eye_glow)))
	holder.add_child(head)
	var orb: Node3D = null
	if pearl:
		orb = Node3D.new()
		orb.name = "Pearl"
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius * 0.9
		sm.height = radius * 1.8
		ball.mesh = sm
		var pc: Color = look.pearl
		ball.material_override = _plain(pc, 4.0)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.add_child(ball)
		var light := OmniLight3D.new()
		light.light_color = pc
		light.light_energy = 3.0
		light.omni_range = 40.0
		orb.add_child(light)
		holder.add_child(orb)
	_dragons.append({"curve": curve, "length": path_len, "speed": speed * path_len, "offset": float(seed_value) * 37.0,
		"radius": radius, "spacing": length / SEGMENTS, "body": body, "spikes": spikes, "legs": legs,
		"head": head, "pearl": orb, "wave": float(seed_value % 7)})

func _multimesh(holder: Node3D, node_name: String, mesh: Mesh, count: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-1200, -300, -1200), Vector3(2400, 800, 2400))
	holder.add_child(mmi)
	return mm

static func _look(dir: Vector3, model_front := false) -> Basis:
	var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.FORWARD
	return Basis.looking_at(dir, up, model_front)

## Body radius along the dragon: a neck, a full chest, a long taper to the tail.
static func _girth(f: float) -> float:
	if f < 0.12:
		return lerpf(0.72, 1.0, f / 0.12)
	return lerpf(1.0, 0.18, pow((f - 0.12) / 0.88, 1.15))

func _update_dragon(d: Dictionary) -> void:
	var curve: Curve3D = d.curve
	var path_len: float = d.length
	var head_at: float = float(d.offset) + _t * float(d.speed)
	var spacing: float = d.spacing
	var radius: float = d.radius
	var wave: float = d.wave
	var forward := signf(float(d.speed))
	var pts: Array[Vector3] = []
	for i in SEGMENTS + 1:
		var fr := _frame(curve, path_len, head_at - forward * i * spacing)
		var p: Vector3 = fr[0]
		var dir: Vector3 = fr[1]
		var across := dir.cross(Vector3.UP).normalized()
		var lift := across.cross(dir).normalized()
		var f := float(i) / SEGMENTS
		var w := smoothstep(0.0, 0.25, f) * radius
		p += across * sin(i * 0.36 - _t * 2.1 + wave) * w * 2.6
		p += lift * cos(i * 0.29 - _t * 1.6 + wave) * w * 1.6
		pts.append(p)
	var body: MultiMesh = d.body
	var spikes: MultiMesh = d.spikes
	var legs: MultiMesh = d.legs
	var bases: Array[Basis] = []
	for i in SEGMENTS:
		var dir := (pts[maxi(i - 1, 0)] - pts[i + 1]).normalized()
		var b := _look(dir)
		bases.append(b)
		var r := radius * _girth(float(i) / SEGMENTS)
		body.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(r, r * 0.9, maxf(spacing * 2.6, r * 0.9))), pts[i]))
		if i >= 2 and i < SEGMENTS - 2:
			var lean := b * Basis(Vector3.RIGHT, -0.55)
			spikes.set_instance_transform(i - 2, Transform3D(lean * Basis.from_scale(Vector3(r * 0.42, r * 1.05, r * 0.42)), pts[i] + b.y * r * 0.78))
	var k := 0
	for at: int in [7, 25]:
		var b := bases[at]
		var r := radius * _girth(float(at) / SEGMENTS)
		for s: float in [-1.0, 1.0]:
			var leg := b * Basis.from_scale(Vector3(s * r * 0.55, r * 0.55, r * 0.55))
			legs.set_instance_transform(k, Transform3D(leg, pts[at] + b.x * s * r * 0.72 - b.y * r * 0.35))
			k += 1
	var hb := bases[0]
	var head: Node3D = d.head
	head.global_transform = Transform3D(hb * Basis.from_scale(Vector3.ONE * radius * 1.05), pts[0] - hb.z * radius * 0.5)
	var orb: Node3D = d.pearl
	if orb != null:
		var ahead: Vector3 = _frame(curve, path_len, head_at + forward * spacing * 7.0)[0]
		orb.global_position = ahead + Vector3(sin(_t * 1.3), cos(_t * 1.1), 0.0) * radius * 1.5

func _update_rider(r: Dictionary) -> void:
	var fr := _frame(r.curve, r.length, float(r.offset) + _t * float(r.speed))
	var dir: Vector3 = fr[1] * signf(float(r.speed))
	var b := _look(dir, true)
	var n: Node3D = r.node
	n.global_transform = Transform3D(b.rotated(dir, float(r.bank)), fr[0])

# ------------------------------------------------------------------ phoenix

## A phoenix circling the palace's eastern isles, with a tail of golden fire.
func _phoenix(lay: RealmLayout) -> void:
	var curve := _loop(lay, Vector3(60, 0, -20), 240.0, 200.0, 88.0, 20.0, 71)
	var path_len := curve.get_baked_length()
	var node := RealmModels.scene("tg_phoenix")
	if node == null:
		node = Node3D.new()
		var wings := MeshInstance3D.new()
		wings.mesh = RealmMeshes.bird(Color(1.0, 0.52, 0.12), Color(0.9, 0.14, 0.05), Color(1.0, 0.86, 0.3), 1.0)
		var mat := ShaderMaterial.new()
		mat.shader = CRANE_SHADER
		mat.set_shader_parameter("beat", 2.4)
		mat.set_shader_parameter("sweep", 0.7)
		mat.set_shader_parameter("glow", 0.9)
		wings.material_override = mat
		wings.scale = Vector3.ONE * 4.6
		wings.rotation.y = PI
		node.add_child(wings)
		var fire := ShaderMaterial.new()
		fire.shader = STREAM_SHADER
		fire.set_shader_parameter("core_col", Vector3(2.0, 1.2, 0.35))
		fire.set_shader_parameter("edge_col", Vector3(1.4, 0.35, 0.06))
		fire.set_shader_parameter("speed", -0.9)
		fire.set_shader_parameter("strength", 1.0)
		for k in 3:
			var spread := (float(k) - 1.0) * 1.6
			var pts := PackedVector3Array()
			for j in 9:
				var t := float(j) / 8.0
				pts.append(Vector3(spread * t * 2.0, -t * t * 3.0 + sin(t * 4.0 + k) * 0.8, -3.0 - t * 22.0))
			var tail := MeshInstance3D.new()
			tail.mesh = RealmMeshes.ribbon(pts, 2.2 - absf(spread) * 0.3, 4, 0.2)
			tail.material_override = fire
			tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(tail)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.25)
		light.light_energy = 2.5
		light.omni_range = 36.0
		node.add_child(light)
	node.name = "Phoenix"
	add_child(node)
	_riders.append({"node": node, "curve": curve, "length": path_len, "speed": 0.03 * path_len, "offset": 0.0, "bank": -0.25})

# ------------------------------------------------------------------ flocks

## Cranes in V-formation, each skein circling a different isle.
func _crane_formations(lay: RealmLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8181
	var outer: Array[Dictionary] = []
	for isl in lay.islands:
		if isl.tag != "main" and float(isl.r) > 25.0:
			outer.append(isl)
	var paths: Array[Dictionary] = []
	for f in mini(outer.size(), 5):
		var isl: Dictionary = outer[f]
		var c: Vector2 = isl.c
		var centre := Vector3(c.x, float(isl.y) + rng.randf_range(38.0, 60.0), c.y)
		var radius := float(isl.r) + rng.randf_range(30.0, 60.0)
		var speed := rng.randf_range(0.07, 0.11) * (1.0 if f % 2 == 0 else -1.0)
		var phase := rng.randf() * TAU
		for k in 7:
			var rank := (k + 1) / 2
			var wing := 0.0 if k == 0 else (1.0 if k % 2 == 1 else -1.0)
			paths.append({"centre": centre, "radius": radius + wing * rank * 4.5, "speed": speed,
				"phase": phase - signf(speed) * rank * 0.045, "lift": rank * 0.6, "bob": rng.randf() * TAU, "scale": 2.6, "wobble": 1.5})
	var mat := ShaderMaterial.new()
	mat.shader = CRANE_SHADER
	mat.set_shader_parameter("beat", 3.4)
	mat.set_shader_parameter("sweep", 0.85)
	var mesh := RealmMeshes.bird(Color(0.96, 0.95, 0.92), Color(0.08, 0.08, 0.09), Color(0.85, 0.08, 0.06), 0.95)
	_add_flock("Cranes", "tg_crane", mesh, mat, paths)

## Bats boiling round the towers and the keep.
func _bat_swarms(lay: RealmLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9191
	var centres: Array[Vector3] = [Vector3(70, 120, 0), Vector3(70, 70, 0)]
	for isl in lay.islands:
		if isl.tag != "main" and float(isl.r) > 25.0 and centres.size() < 6:
			var c: Vector2 = isl.c
			centres.append(Vector3(c.x, float(isl.y) + 34.0, c.y))
	var paths: Array[Dictionary] = []
	for centre in centres:
		for k in 14:
			paths.append({"centre": centre + Vector3(rng.randf_range(-8, 8), rng.randf_range(-6, 10), rng.randf_range(-8, 8)),
				"radius": rng.randf_range(10.0, 34.0), "speed": rng.randf_range(0.45, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0),
				"phase": rng.randf() * TAU, "lift": rng.randf_range(-6.0, 8.0), "bob": rng.randf() * TAU, "scale": rng.randf_range(1.4, 2.2), "wobble": 5.0})
	var mat := ShaderMaterial.new()
	mat.shader = CRANE_SHADER
	mat.set_shader_parameter("beat", 13.0)
	mat.set_shader_parameter("sweep", 0.7)
	mat.set_shader_parameter("glow", 0.15)
	_add_flock("Bats", "mg_bat", RealmMeshes.bat(Color(0.12, 0.07, 0.08), Color(0.42, 0.08, 0.07)), mat, paths)

## A flock drawn as one MultiMesh, or, once its slot is supplied, as one
## animated model per bird.
func _add_flock(flock_name: String, slot: String, mesh: Mesh, mat: Material, paths: Array[Dictionary]) -> void:
	var nodes: Array[Node3D] = []
	var mm: MultiMesh = null
	if RealmModels.has(slot):
		var holder := Node3D.new()
		holder.name = flock_name
		add_child(holder)
		for p in paths:
			var n := RealmModels.scene(slot)
			holder.add_child(n)
			nodes.append(n)
	else:
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		# Explicit white instance colours: the Compatibility renderer otherwise
		# feeds the vertex colours an undefined instance tint.
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = paths.size()
		var rng := RandomNumberGenerator.new()
		rng.seed = paths.size() * 13
		for i in paths.size():
			mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
			mm.set_instance_color(i, Color.WHITE)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = flock_name
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-1200, -300, -1200), Vector3(2400, 800, 2400))
		add_child(mmi)
	_flocks.append({"mm": mm, "nodes": nodes, "paths": paths})

func _update_flock(f: Dictionary) -> void:
	var paths: Array[Dictionary] = f.paths
	var mm: MultiMesh = f.mm
	var nodes: Array[Node3D] = f.nodes
	for i in paths.size():
		var p: Dictionary = paths[i]
		var a: float = float(p.phase) + _t * float(p.speed)
		var r: float = p.radius
		var bob: float = p.bob
		var wob: float = p.wobble
		var pos: Vector3 = (p.centre as Vector3) + Vector3(cos(a) * r, float(p.lift) + sin(a * 2.3 + bob) * wob, sin(a) * r)
		var vel := Vector3(-sin(a), 0.0, cos(a)) * signf(float(p.speed))
		var s: float = p.scale
		if mm != null:
			var b := Basis.looking_at(vel, Vector3.UP).rotated(vel, -0.3 * signf(float(p.speed)))
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s), pos))
		else:
			nodes[i].global_transform = Transform3D(Basis.looking_at(vel, Vector3.UP, true), pos)

static func wildlife(root: Node3D,catalog: ModelCatalog,cranes: bool) -> void:
	var flock := RealmBeasts.new()
	root.add_child(flock)
	for i in (12 if cranes else 7):
		var fish := i<7
		var animal := catalog.mythical("cam_ly" if fish else "tien_hac",0.92 if fish else 3.4)
		flock.add_child(animal)
		flock._wildlife.append(animal)
		flock._swim_or_fly(animal,i)

func _swim_or_fly(animal: MythicRig,i: int) -> void:
	var fish := animal.species=="cam_ly"
	var angle := _t*(0.45 if fish else 0.19)+i*(0.82 if fish else 0.14)
	var radius := 3.2+i*0.22 if fish else 28.0+absf(i-9)*3.0
	var y := -0.19+sin(angle*3)*0.09 if fish else 14+sin(angle*2)*2.0
	animal.position = Vector3((11 if fish else 0)+cos(angle)*radius,y,(8 if fish else 35)+sin(angle)*radius)
	animal.rotation.y = -angle
	animal.pose(_t+i,1,0)
