class_name RealmMeshes
extends RefCounted
## Procedural geometry for the twin continents: island shells, falls, bridge
## decks, horns, cranes and small rocks. Godot treats clockwise triangles as
## front faces; every builder here winds that way when seen from outside.

## Island shell on a polar grid: the top follows RealmLayout heights exactly
## (it doubles as the collision surface), then a cliff band and a jagged
## stalactite underside taper to a tip. COLOR.r = depth down the underside,
## COLOR.g = 1 on the walkable top.
## Returns {"mesh": ArrayMesh, "faces": PackedVector3Array (top only)}.
static func island(lay: RealmLayout, isl: Dictionary, ns: int, nr: int, nk: int, offset := Vector3.ZERO) -> Dictionary:
	var c: Vector2 = isl.c
	var ph: PackedFloat32Array = isl.ph
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var radii := PackedFloat32Array()
	for j in ns:
		radii.append(lay.outline(isl, TAU * j / ns))

	verts.append(Vector3(c.x, lay.top_at(isl, c.x, c.y), c.y))
	colors.append(Color(0, 1, 0))
	for i in range(1, nr + 1):
		var u := 1.0 - pow(1.0 - float(i) / nr, 1.35)
		for j in ns:
			var th := TAU * j / ns
			var p := c + Vector2(cos(th), sin(th)) * radii[j] * u
			verts.append(Vector3(p.x, lay.top_at(isl, p.x, p.y), p.y))
			colors.append(Color(0, 1, 0))

	var rim_start := 1 + (nr - 1) * ns
	var depth: float = isl.depth
	var jag: float = isl.jag
	for k in range(1, nk + 1):
		var v := float(k) / nk
		for j in ns:
			var th := TAU * j / ns
			var rim := verts[rim_start + j]
			# Some sectors hang far deeper, so the underside reads as clustered stalactites.
			var spike := pow(0.5 + 0.5 * sin(5.0 * th + ph[0]), 3.0) * 0.45 + pow(0.5 + 0.5 * sin(11.0 * th + ph[3]), 6.0) * (0.25 + jag * 0.25)
			var drop: float
			var shrink: float
			if k == 1:
				drop = 4.0 + depth * 0.02
				shrink = 0.985
			elif k == 2:
				drop = 10.0 + depth * 0.05
				shrink = 0.94
			else:
				var s := (v - 2.0 / nk) / (1.0 - 2.0 / nk)
				drop = 10.0 + depth * (0.05 + 0.95 * pow(s, 1.1) * (0.55 + spike))
				shrink = 0.94 * pow(1.0 - s, 0.8) * (1.0 + 0.22 * s * sin(9.0 * th + ph[2] + s * 4.0)) + 0.02
			var p := c + Vector2(cos(th), sin(th)) * radii[j] * shrink
			var y := rim.y - drop + sin(th * 7.0 + float(k) * 1.7 + ph[1]) * depth * 0.012
			verts.append(Vector3(p.x, y, p.y))
			colors.append(Color(v, 0, 0))
	verts.append(Vector3(c.x, verts[rim_start].y - depth * 1.12, c.y))
	colors.append(Color(1, 0, 0))
	var tip := verts.size() - 1

	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in ns:
		var jn := (j + 1) % ns
		_tri(idx, 0, 1 + j, 1 + jn)
		faces.append_array([verts[0], verts[1 + j], verts[1 + jn]])
	for i in range(1, nr):
		var a := 1 + (i - 1) * ns
		var b := 1 + i * ns
		for j in ns:
			var jn := (j + 1) % ns
			_quad(idx, a + j, b + j, b + jn, a + jn)
			faces.append_array([verts[a + j], verts[b + j], verts[b + jn], verts[a + j], verts[b + jn], verts[a + jn]])
	for k in range(0, nk):
		var a := rim_start + k * ns
		var b := rim_start + (k + 1) * ns
		for j in ns:
			var jn := (j + 1) % ns
			_quad(idx, a + j, b + j, b + jn, a + jn)
	var last := rim_start + nk * ns
	for j in ns:
		_tri(idx, last + j, tip, last + (j + 1) % ns)

	if offset != Vector3.ZERO:
		for i in verts.size():
			verts[i] += offset
	return {"mesh": _commit(verts, idx, colors), "faces": faces}

## A fall pouring off a rim: a curved sheet that leaves the lip, bends outward
## and drops, widening as it goes. UV.y runs lip (0) to base (1).
static func fall_sheet(top: Vector3, out: Vector3, width: float, drop: float, rows := 18) -> ArrayMesh:
	var o := Vector3(out.x, 0.0, out.z).normalized()
	var side := o.cross(Vector3.UP)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in rows + 1:
		var s := float(i) / rows
		var reach := 1.5 + 16.0 * sqrt(s) + 6.0 * s
		var centre := top + o * reach + Vector3.UP * (-drop * s)
		var w := width * (1.0 + 0.9 * s)
		for k in 3:
			var f := float(k) / 2.0 - 0.5
			var bulge := (1.0 - 4.0 * f * f) * (1.2 + 3.0 * s)
			verts.append(centre + side * f * w + o * bulge)
			uvs.append(Vector2(float(k) / 2.0, s))
	for i in rows:
		for k in 2:
			var a := i * 3 + k
			_quad(idx, a, a + 3, a + 4, a + 1)
	return _commit(verts, idx, PackedColorArray(), uvs)

## Bridge deck between two rim points. Celestial decks are stone arches whose
## soffit deepens toward the piers; demon decks are sagging plank walks.
static func deck(lay: RealmLayout, span: Dictionary, stations: int, thick: float, arch_depth: float) -> ArrayMesh:
	var a: Vector3 = span.a
	var b: Vector3 = span.b
	var hw: float = span.half_w
	var dir := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in stations + 1:
		var t := float(i) / stations
		var p := Vector3(lerpf(a.x, b.x, t), lay.deck_y(span, t), lerpf(a.z, b.z, t))
		var under := thick + arch_depth * pow(absf(t - 0.5) * 2.0, 2.2)
		verts.append(p - side * hw)                         # top left
		verts.append(p + side * hw)                         # top right
		verts.append(p + side * hw * 0.92 + Vector3.DOWN * under)
		verts.append(p - side * hw * 0.92 + Vector3.DOWN * under)
	for i in stations:
		var s := i * 4
		var n := s + 4
		_quad(idx, s + 0, n + 0, n + 1, s + 1)   # top
		_quad(idx, s + 1, n + 1, n + 2, s + 2)   # right
		_quad(idx, s + 2, n + 2, n + 3, s + 3)   # soffit
		_quad(idx, s + 3, n + 3, n + 0, s + 0)   # left
	_quad(idx, 0, 1, 2, 3)
	var e := stations * 4
	_quad(idx, e + 3, e + 2, e + 1, e + 0)
	return _commit(verts, idx)

## A horn swept along a quadratic curve from base, bulging toward ctrl, to tip.
static func horn(base: Vector3, ctrl: Vector3, tip: Vector3, radius: float, rings := 12, sides := 7) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in rings + 1:
		var t := float(i) / rings
		var p := base.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t)
		var tangent := (ctrl - base).lerp(tip - ctrl, t).normalized()
		var ref := Vector3.UP if absf(tangent.y) < 0.95 else Vector3.RIGHT
		var u := tangent.cross(ref).normalized()
		var v := tangent.cross(u).normalized()
		var r := radius * pow(1.0 - t, 1.25) + 0.02
		for k in sides:
			var a := TAU * k / sides
			verts.append(p + (u * cos(a) + v * sin(a)) * r)
	for i in rings:
		for k in sides:
			var kn := (k + 1) % sides
			_quad(idx, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + kn, i * sides + kn)
	return _commit(verts, idx)

## Low-poly bird, wings along ±X, flying toward -Z. Body, wing tips and crown
## colours come from the arguments (crane: white, black tips, red crown).
static func bird(body: Color, tips: Color, crown: Color, neck_len := 0.9) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var add := func(p: Vector3, col: Color) -> int:
		verts.append(p)
		cols.append(col)
		return verts.size() - 1
	# Body diamond.
	var nose: int = add.call(Vector3(0, 0.05, -0.55), body)
	var tail: int = add.call(Vector3(0, 0.0, 0.75), body)
	var top: int = add.call(Vector3(0, 0.16, 0.0), body)
	var bot: int = add.call(Vector3(0, -0.14, 0.05), body)
	var l: int = add.call(Vector3(-0.2, 0.0, 0.0), body)
	var r: int = add.call(Vector3(0.2, 0.0, 0.0), body)
	for f in [[nose, l, top], [nose, top, r], [nose, bot, l], [nose, r, bot],
			[tail, top, l], [tail, r, top], [tail, l, bot], [tail, bot, r]]:
		_tri(idx, f[0], f[1], f[2])
	# Neck and head.
	var n0: int = add.call(Vector3(-0.05, 0.05, -0.5), body)
	var n1: int = add.call(Vector3(0.05, 0.05, -0.5), body)
	var hd: int = add.call(Vector3(0, 0.12, -0.5 - neck_len), crown)
	var bk: int = add.call(Vector3(0, 0.08, -0.75 - neck_len), tips)
	_tri(idx, n0, hd, n1)
	_tri(idx, hd, bk, n0)
	# Wings: inner panel in body colour, outer panel in tip colour.
	for s in [-1.0, 1.0]:
		var w0: int = add.call(Vector3(0.18 * s, 0.04, -0.22), body)
		var w1: int = add.call(Vector3(0.18 * s, 0.04, 0.28), body)
		var w2: int = add.call(Vector3(0.95 * s, 0.10, -0.12), body)
		var w3: int = add.call(Vector3(0.95 * s, 0.10, 0.36), body)
		var t0: int = add.call(Vector3(0.95 * s, 0.10, -0.12), tips)
		var t1: int = add.call(Vector3(0.95 * s, 0.10, 0.36), tips)
		var t2: int = add.call(Vector3(1.75 * s, 0.16, 0.22), tips)
		_quad(idx, w0, w2, w3, w1)
		_tri(idx, t0, t2, t1)
	# Legs trailing behind.
	var g0: int = add.call(Vector3(-0.04, -0.08, 0.6), tips)
	var g1: int = add.call(Vector3(0.04, -0.08, 0.6), tips)
	var g2: int = add.call(Vector3(0, -0.06, 1.35), tips)
	_tri(idx, g0, g2, g1)
	return _commit(verts, idx, cols)

## Jittered octahedron sphere for floating debris.
static func rock(seed_value: int, subdiv := 2) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radial_segments = 4 * (subdiv + 1)
	sm.rings = 2 * (subdiv + 1)
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new()
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 1.6
	rng.seed = seed_value
	var squash := Vector3(rng.randf_range(0.8, 1.3), rng.randf_range(0.5, 0.9), rng.randf_range(0.8, 1.3))
	for i in verts.size():
		var p := verts[i]
		verts[i] = p * squash * (1.0 + noise.get_noise_3dv(p * 2.0) * 0.45)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	return _commit(verts, idx)

## Bakes meshes into one ArrayMesh, one surface per group:
## groups = [[material or null, [[mesh, Transform3D], ...]], ...]. Keep each
## group to meshes of one kind (primitives, or meshes built here) so their
## vertex formats match.
static func compose(groups: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for g in groups:
		var parts: Array = g[1]
		if parts.is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in parts:
			var m: Mesh = part[0]
			for si in m.get_surface_count():
				st.append_from(m, si, part[1])
		if g[0] != null:
			st.set_material(g[0])
		st.commit(out)
	return out

## A tapering cylinder or cone (top radius 0) from `from` to `to`.
static func strut(from: Vector3, to: Vector3, r_bottom: float, r_top: float, sides := 6) -> Array:
	var cm := CylinderMesh.new()
	cm.bottom_radius = r_bottom
	cm.top_radius = r_top
	cm.height = from.distance_to(to)
	cm.radial_segments = sides
	cm.rings = 1
	var y := (to - from).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	return [cm, Transform3D(Basis(x, y, z), (from + to) * 0.5)]

static func _sphere(centre: Vector3, size: Vector3, segs := 12) -> Array:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = segs
	sm.rings = maxi(4, segs / 2)
	return [sm, Transform3D(Basis.IDENTITY.scaled(size), centre)]

static func _box(centre: Vector3, size: Vector3, yaw := 0.0) -> Array:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	return [bm, Transform3D(Basis(Vector3.UP, yaw).scaled(size), centre)]

static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)

## Two crossed strips along a Catmull-Rom curve through `points`, so a stream
## of light or smoke reads from every side. UV.x runs along in widths, UV.y
## across (0..1); COLOR.r runs 0..1 over the whole length for the end fades.
static func ribbon(points: PackedVector3Array, width: float, steps := 6, twist := 0.0) -> ArrayMesh:
	var path := PackedVector3Array()
	var n := points.size()
	for i in n - 1:
		for k in steps:
			path.append(_catmull(points[maxi(i - 1, 0)], points[i], points[i + 1], points[mini(i + 2, n - 1)], float(k) / steps))
	path.append(points[n - 1])
	var lens := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lens.append(lens[i - 1] + path[i].distance_to(path[i - 1]))
	var total := maxf(lens[lens.size() - 1], 0.001)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for strip in 2:
		var base := verts.size()
		for i in path.size():
			var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			var ref := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
			var side := tangent.cross(ref).normalized()
			var up := side.cross(tangent).normalized()
			var ang := twist * TAU * lens[i] / total + float(strip) * PI * 0.5
			var across := side * cos(ang) + up * sin(ang)
			for e in 2:
				verts.append(path[i] + across * width * (float(e) - 0.5))
				cols.append(Color(lens[i] / total, 0, 0))
				uvs.append(Vector2(lens[i] / width, float(e)))
		for i in path.size() - 1:
			var a := base + i * 2
			_quad(idx, a, a + 2, a + 3, a + 1)
	return _commit(verts, idx, cols, uvs)

## A small floating islet: a domed top tagged like the island tops
## (COLOR.g = 1) over a rock that tapers to a tip (COLOR.r = depth).
static func islet(seed_value: int, r: float, depth: float, sides := 16) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var radii := PackedFloat32Array()
	for j in sides:
		radii.append(r * rng.randf_range(0.82, 1.14))
	verts.append(Vector3(0, r * 0.14, 0))
	cols.append(Color(0, 1, 0))
	for j in sides:
		var th := TAU * j / sides
		verts.append(Vector3(cos(th) * radii[j] * 0.6, r * 0.09, sin(th) * radii[j] * 0.6))
		cols.append(Color(0, 1, 0))
	for j in sides:
		var th := TAU * j / sides
		verts.append(Vector3(cos(th) * radii[j], rng.randf_range(-0.03, 0.03) * r, sin(th) * radii[j]))
		cols.append(Color(0, 1, 0))
	var rings := 5
	for k in range(1, rings + 1):
		var v := float(k) / rings
		for j in sides:
			var th := TAU * j / sides
			var shrink := pow(1.0 - v * 0.92, 0.85) * rng.randf_range(0.85, 1.12)
			verts.append(Vector3(cos(th) * radii[j] * shrink, -depth * pow(v, 1.15) * rng.randf_range(0.8, 1.2) - 0.6, sin(th) * radii[j] * shrink))
			cols.append(Color(v, 0, 0))
	verts.append(Vector3(rng.randf_range(-0.2, 0.2) * r, -depth * 1.2, rng.randf_range(-0.2, 0.2) * r))
	cols.append(Color(1, 0, 0))
	var tip := verts.size() - 1
	for j in sides:
		_tri(idx, 0, 1 + j, 1 + (j + 1) % sides)
	for ring in rings + 1:
		var a := 1 + ring * sides
		var b := a + sides
		for j in sides:
			var jn := (j + 1) % sides
			_quad(idx, a + j, b + j, b + jn, a + jn)
	var last := 1 + (rings + 1) * sides
	for j in sides:
		_tri(idx, last + j, tip, last + (j + 1) % sides)
	return _commit(verts, idx, cols)

## Flower clump: a few stems topped by five-petal stars in vertex colour.
static func flowers(seed_value: int, palette: Array) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var stem := Color(0.22, 0.42, 0.16)
	for f in 7:
		var base := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var h := rng.randf_range(0.25, 0.65)
		var head := base + Vector3(rng.randf_range(-0.08, 0.08), h, rng.randf_range(-0.08, 0.08))
		var s0 := verts.size()
		verts.append_array([base + Vector3(-0.015, 0, 0), base + Vector3(0.015, 0, 0), head])
		cols.append_array([stem, stem, stem])
		_tri(idx, s0, s0 + 2, s0 + 1)
		var col: Color = palette[rng.randi() % palette.size()]
		var r := rng.randf_range(0.07, 0.13)
		var c0 := verts.size()
		verts.append(head + Vector3(0, 0.01, 0))
		cols.append(col.lightened(0.35))
		for k in 10:
			var a := TAU * k / 10.0 + rng.randf() * 0.2
			var rr := r * (1.0 if k % 2 == 0 else 0.45)
			verts.append(head + Vector3(cos(a) * rr, 0.0, sin(a) * rr))
			cols.append(col)
		for k in 10:
			_tri(idx, c0, c0 + 1 + k, c0 + 1 + (k + 1) % 10)
	return _commit(verts, idx, cols)

## Bare, twisted tree of Ma Giới: a trunk and forked branches swept as horns.
static func dead_tree(seed_value: int, height := 8.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var parts: Array = []
	var top := Vector3(rng.randf_range(-1.0, 1.0), height, rng.randf_range(-1.0, 1.0))
	var mid := Vector3(rng.randf_range(-1.2, 1.2), height * 0.5, rng.randf_range(-1.2, 1.2))
	parts.append([horn(Vector3.ZERO, mid, top, height * 0.075, 10, 7), Transform3D.IDENTITY])
	for b in 6:
		var t := rng.randf_range(0.35, 0.9)
		var base := Vector3.ZERO.lerp(mid, t).lerp(mid.lerp(top, t), t)
		var dir := Vector3(cos(b * 2.4 + rng.randf()), rng.randf_range(0.3, 0.9), sin(b * 2.4 + rng.randf())).normalized()
		var length := height * rng.randf_range(0.25, 0.5) * (1.1 - t * 0.5)
		var tip := base + dir * length + Vector3.DOWN * length * rng.randf_range(0.0, 0.35)
		var ctrl := base + dir * length * 0.5 + Vector3.UP * length * 0.25
		parts.append([horn(base, ctrl, tip, height * 0.03 * (1.2 - t), 8, 5), Transform3D.IDENTITY])
		for k in 2:
			var tw_dir := (dir + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.8, 0.8))).normalized()
			var tw_base := base.lerp(tip, rng.randf_range(0.5, 0.9))
			parts.append([horn(tw_base, tw_base + tw_dir * length * 0.2, tw_base + tw_dir * length * 0.4 + Vector3.UP * 0.2, height * 0.012, 5, 4), Transform3D.IDENTITY])
	# Roots clawing at the rock.
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		parts.append([horn(Vector3.UP * 0.6, out * 1.0 + Vector3.UP * 0.3, out * 2.0 + Vector3.DOWN * 0.4, height * 0.045, 6, 5), Transform3D.IDENTITY])
	return compose([[null, parts]])

## A heap of bones and a few skulls, about 3 m across.
static func bones(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var parts: Array = []
	for b in 11:
		var a := Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(0.05, 0.4), rng.randf_range(-1.3, 1.3))
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 0.4), rng.randf_range(-1, 1)).normalized()
		var length := rng.randf_range(0.5, 1.3)
		var e := a + dir * length
		parts.append(strut(a, e, 0.05, 0.045, 5))
		parts.append(_sphere(a, Vector3.ONE * 0.13, 6))
		parts.append(_sphere(e, Vector3.ONE * 0.13, 6))
	for k in 3:
		var c := Vector3(rng.randf_range(-0.9, 0.9), 0.22, rng.randf_range(-0.9, 0.9))
		parts.append(_sphere(c, Vector3(0.36, 0.34, 0.42), 10))
		parts.append(_sphere(c + Vector3(0, -0.12, -0.16), Vector3(0.24, 0.14, 0.22), 8))
	# Ribs of something large.
	for k in 6:
		var x := -0.9 + k * 0.32
		parts.append(strut(Vector3(x, 0.05, -0.6), Vector3(x + 0.1, 0.9, 0.0), 0.05, 0.03, 4))
		parts.append(strut(Vector3(x + 0.1, 0.9, 0.0), Vector3(x, 0.05, 0.6), 0.03, 0.05, 4))
	return compose([[null, parts]])

## Cluster of pointed crystal shards, about 5 m tall.
static func crystals(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var parts: Array = []
	for k in 7:
		var lean := Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.5, 0.5)).normalized()
		var base := Vector3(rng.randf_range(-0.8, 0.8), -0.4, rng.randf_range(-0.8, 0.8))
		var length := rng.randf_range(1.6, 5.0) * (1.0 if k > 0 else 1.3)
		var r := length * rng.randf_range(0.12, 0.18)
		parts.append(strut(base, base + lean * length * 0.75, r, r * 0.9, 6))
		parts.append(strut(base + lean * length * 0.75, base + lean * length, r * 0.9, 0.0, 6))
	return compose([[null, parts]])

## Ma Giới watchtower about `height` m tall: stacked hexagonal drums, spiked
## collars, ember-lit slits and two horns under a needle spire.
static func demon_tower(height: float, stone: Material, ember: Material) -> ArrayMesh:
	var k := height / 46.0
	var body: Array = []
	var slits: Array = []
	var horns: Array = []
	body.append(strut(Vector3.ZERO, Vector3(0, 10, 0) * k, 7.4 * k, 6.2 * k, 6))
	body.append(strut(Vector3(0, 10, 0) * k, Vector3(0, 24, 0) * k, 5.6 * k, 4.4 * k, 6))
	body.append(strut(Vector3(0, 24, 0) * k, Vector3(0, 34, 0) * k, 4.0 * k, 2.6 * k, 6))
	body.append(strut(Vector3(0, 34, 0) * k, Vector3(0, 47, 0) * k, 2.8 * k, 0.0, 6))
	for ring: float in [10.0, 24.0, 34.0]:
		body.append(strut(Vector3(0, ring - 0.7, 0) * k, Vector3(0, ring + 0.7, 0) * k, (7.6 - ring * 0.13) * k, (7.6 - ring * 0.13) * k, 6))
		for j in 8:
			var a := TAU * j / 8.0
			var out := Vector3(cos(a), 0, sin(a))
			var root := Vector3(0, ring, 0) * k + out * (7.2 - ring * 0.13) * k
			body.append(strut(root, root + (out * 3.2 + Vector3.UP * 1.6) * k, 0.55 * k, 0.0, 4))
	for j in 6:
		var a := TAU * j / 6.0 + TAU / 12.0
		for level: float in [14.0, 19.0, 28.0]:
			var r := (5.6 - (level - 10.0) * 0.086) * k if level < 24.0 else (4.0 - (level - 24.0) * 0.14) * k
			slits.append(_box(Vector3(cos(a), 0, sin(a)) * r + Vector3(0, level, 0) * k, Vector3(0.9, 2.6, 0.9) * k, -a))
	for s: float in [-1.0, 1.0]:
		horns.append([horn(Vector3(s * 2.0, 33.0, 0) * k, Vector3(s * 7.0, 36.0, 0) * k, Vector3(s * 5.0, 45.0, -1.0) * k, 1.1 * k, 10, 6), Transform3D.IDENTITY])
	return compose([[stone, body], [stone, horns], [ember, slits]])

## Hanging iron cage about 5 m tall, its hook at the origin.
static func cage() -> ArrayMesh:
	var parts: Array = []
	for j in 10:
		var a := TAU * j / 10.0
		var o := Vector3(cos(a), 0, sin(a)) * 1.25
		parts.append(strut(o + Vector3.DOWN * 4.6, o + Vector3.DOWN * 1.2, 0.05, 0.05, 4))
	parts.append(strut(Vector3.DOWN * 4.75, Vector3.DOWN * 4.55, 1.35, 1.35, 10))
	parts.append(strut(Vector3.DOWN * 1.25, Vector3.DOWN * 0.3, 1.35, 0.15, 10))
	parts.append(strut(Vector3.DOWN * 0.3, Vector3.ZERO, 0.1, 0.1, 4))
	return compose([[null, parts]])

## Bronze bell, rim at the origin's feet, about 2.6 m tall.
static func bell() -> ArrayMesh:
	var parts: Array = []
	parts.append(strut(Vector3.ZERO, Vector3(0, 2.0, 0), 1.15, 0.72, 18))
	parts.append(_sphere(Vector3(0, 2.0, 0), Vector3(1.44, 0.6, 1.44), 18))
	parts.append(strut(Vector3(0, -0.05, 0), Vector3(0, 0.25, 0), 1.28, 1.2, 18))
	parts.append(strut(Vector3(0, 2.2, 0), Vector3(0, 2.7, 0), 0.18, 0.18, 6))
	return compose([[null, parts]])

## Gate of two great horns curving to meet over a road `span` m wide.
static func horn_gate(span: float, bone: Material, stone: Material) -> ArrayMesh:
	var h := span * 0.95
	var horns: Array = []
	var blocks: Array = []
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * span * 0.5, 0.0, 0.0)
		horns.append([horn(base + Vector3.UP * 2.0, base + Vector3(s * span * 0.18, h * 0.85, 0), Vector3(-s * span * 0.06, h, 0), span * 0.09, 14, 8), Transform3D.IDENTITY])
		horns.append([horn(base + Vector3(0, 1.6, 0.8), base + Vector3(s * span * 0.3, h * 0.45, 1.6), base + Vector3(s * span * 0.42, h * 0.62, -1.2), span * 0.04, 10, 6), Transform3D.IDENTITY])
		blocks.append(_box(base + Vector3(0, 1.2, 0), Vector3(span * 0.2, 2.4, span * 0.2)))
		blocks.append(_box(base + Vector3(0, 2.6, 0), Vector3(span * 0.15, 0.6, span * 0.15), PI * 0.25))
	return compose([[bone, horns], [stone, blocks]])

## Bat with fingered membrane wings along ±X, flying toward -Z.
static func bat(body: Color, membrane: Color) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var add := func(p: Vector3, col: Color) -> int:
		verts.append(p)
		cols.append(col)
		return verts.size() - 1
	var nose: int = add.call(Vector3(0, 0.04, -0.32), body)
	var tail: int = add.call(Vector3(0, 0.0, 0.34), body)
	var top: int = add.call(Vector3(0, 0.1, 0.0), body)
	var bot: int = add.call(Vector3(0, -0.08, 0.0), body)
	var l: int = add.call(Vector3(-0.1, 0.0, 0.0), body)
	var r: int = add.call(Vector3(0.1, 0.0, 0.0), body)
	for f in [[nose, l, top], [nose, top, r], [nose, bot, l], [nose, r, bot], [tail, top, l], [tail, r, top], [tail, l, bot], [tail, bot, r]]:
		_tri(idx, f[0], f[1], f[2])
	for s: float in [-1.0, 1.0]:
		var ear: int = add.call(Vector3(0.05 * s, 0.2, -0.22), body)
		_tri(idx, nose, ear, top)
		var sh: int = add.call(Vector3(0.1 * s, 0.03, -0.08), membrane)
		var wr: int = add.call(Vector3(0.62 * s, 0.14, -0.22), body)
		var f1: int = add.call(Vector3(1.28 * s, 0.04, -0.05), body)
		var m1: int = add.call(Vector3(0.98 * s, 0.03, 0.18), membrane)
		var f2: int = add.call(Vector3(1.1 * s, 0.0, 0.42), body)
		var m2: int = add.call(Vector3(0.72 * s, 0.0, 0.38), membrane)
		var f3: int = add.call(Vector3(0.7 * s, 0.0, 0.62), body)
		var hip: int = add.call(Vector3(0.1 * s, 0.0, 0.26), membrane)
		for f in [[sh, wr, f1], [sh, f1, m1], [sh, m1, f2], [sh, f2, m2], [sh, m2, f3], [sh, f3, hip]]:
			_tri(idx, f[0], f[1], f[2])
	return _commit(verts, idx, cols)

## Head of the realm dragons, facing -Z, sized for a body radius of 1.
## Returns [skull (scales material), horns and barbels, eyes].
static func dragon_head(scales: Material, horn_mat: Material, eye_mat: Material) -> ArrayMesh:
	var skull: Array = [
		_sphere(Vector3(0, 0.15, -0.5), Vector3(2.2, 1.6, 2.6), 14),
		_sphere(Vector3(0, 0.05, -2.1), Vector3(1.4, 0.9, 2.6), 12),
		_sphere(Vector3(0, -0.45, -1.8), Vector3(1.1, 0.45, 2.2), 10),
		_sphere(Vector3(0, 0.55, -1.1), Vector3(1.6, 0.5, 1.4), 10),
	]
	var horns: Array = []
	for s: float in [-1.0, 1.0]:
		horns.append([horn(Vector3(s * 0.45, 0.7, -0.6), Vector3(s * 0.8, 1.6, 0.4), Vector3(s * 0.6, 1.9, 2.2), 0.26, 10, 6), Transform3D.IDENTITY])
		horns.append([horn(Vector3(s * 0.5, -0.05, -3.0), Vector3(s * 1.6, -0.2, -2.8), Vector3(s * 2.8, -1.1, -0.8), 0.07, 10, 4), Transform3D.IDENTITY])
		horns.append([horn(Vector3(s * 0.9, 0.1, -0.2), Vector3(s * 1.5, 0.2, 0.6), Vector3(s * 1.4, -0.2, 1.6), 0.18, 8, 5), Transform3D.IDENTITY])
	horns.append([horn(Vector3(0, 0.85, -0.2), Vector3(0, 1.5, 0.7), Vector3(0, 1.1, 2.0), 0.22, 8, 5), Transform3D.IDENTITY])
	var eyes: Array = [_sphere(Vector3(0.55, 0.42, -1.15), Vector3.ONE * 0.3, 8), _sphere(Vector3(-0.55, 0.42, -1.15), Vector3.ONE * 0.3, 8)]
	return compose([[scales, skull], [horn_mat, horns], [eye_mat, eyes]])

## Dragon foreleg or hindleg hanging from the body side, claws forward.
static func dragon_leg() -> ArrayMesh:
	var parts: Array = []
	parts.append([horn(Vector3.ZERO, Vector3(0.5, -0.9, 0.3), Vector3(0.3, -1.9, -0.4), 0.42, 8, 6), Transform3D.IDENTITY])
	for c in 3:
		var a := (float(c) - 1.0) * 0.45
		var foot := Vector3(0.3, -1.9, -0.4)
		parts.append([horn(foot, foot + Vector3(sin(a) * 0.4, -0.15, -0.5), foot + Vector3(sin(a) * 0.6, -0.45, -0.85), 0.11, 5, 4), Transform3D.IDENTITY])
	return compose([[null, parts]])

static func _tri(idx: PackedInt32Array, a: int, b: int, c: int) -> void:
	idx.append_array([a, b, c])

static func _quad(idx: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	idx.append_array([a, b, c, a, c, d])

static func _commit(verts: PackedVector3Array, idx: PackedInt32Array, colors := PackedColorArray(), uvs := PackedVector2Array()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		if not colors.is_empty():
			st.set_color(colors[i])
		if not uvs.is_empty():
			st.set_uv(uvs[i])
		st.add_vertex(verts[i])
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	return st.commit()
