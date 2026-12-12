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
