class_name RealmLayout
extends RefCounted
## Deterministic layout of the twin floating continents, Thiên Giới and Ma Giới.
##
## Both zones share one frame: Thiên Giới's main continent sits at the origin of
## its own zone and Ma Giới lies SEPARATION metres along +X; in the Ma Giới zone
## the roles swap and Thiên Giới lies along -X. Every builder, the collision, the
## portals and the player's ground sampling read heights from here, so what is
## drawn and what is walked on stay the same surface.

const CELESTIAL := 0
const DEMON := 1
const VOID_Y := -60.0
const SEPARATION := 1700.0
const BOUND := 660.0

var side: int
## {c: Vector2, y, r, amp, depth, jag, ph: PackedFloat32Array, tag, plazas: Array}
var islands: Array[Dictionary] = []
## Walkable spans between islands: {a: Vector3, b: Vector3, half_w, arch}
var bridges: Array[Dictionary] = []
## Raised plinths: {c: Vector2, half: Vector2, top}
var terraces: Array[Dictionary] = []
## Stairs up the plinths, walkable like bridges: {a, b, half_w, arch}
var ramps: Array[Dictionary] = []
## Ponds and lava pools: {c: Vector3 (surface centre), r, island}
var pools: Array[Dictionary] = []
## Falls over the rim: {top: Vector3, out: Vector3, width}
var falls: Array[Dictionary] = []
## Mountains raised out of the island tops: {c: Vector2, r, h, ph, kind, island}.
## kind "spire" is a steep crag (karst pillars stand on it), "summit" keeps a
## flat crown for a pavilion or tower, "hill" is a rounded rise.
var peaks: Array[Dictionary] = []

var _noise := FastNoiseLite.new()

static var _shared := {}

static func for_side(s: int) -> RealmLayout:
	if not _shared.has(s):
		_shared[s] = RealmLayout.new(s)
	return _shared[s]

static func other_offset(s: int) -> Vector3:
	return Vector3(SEPARATION if s == CELESTIAL else -SEPARATION, 0.0, 0.0)

func _init(s: int) -> void:
	side = s
	_noise.seed = 4471 + s * 131
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 4
	_noise.frequency = 0.011
	if side == CELESTIAL:
		_plan_celestial()
	else:
		_plan_demon()
	_fill_satellites()
	_link_satellites()
	_raise_peaks()

# ------------------------------------------------------------------ queries

func height(x: float, z: float) -> float:
	for isl in islands:
		var e := edge_distance(isl, x, z)
		if e >= 0.0:
			return _top(isl, x, z, e)
	return VOID_Y

func walkable(x: float, z: float) -> float:
	var h := height(x, z)
	for t in terraces:
		var c: Vector2 = t.c
		var half: Vector2 = t.half
		if absf(x - c.x) <= half.x and absf(z - c.y) <= half.y:
			h = maxf(h, float(t.top))
	for span in bridges:
		h = maxf(h, _deck(span, x, z))
	for span in ramps:
		h = maxf(h, _deck(span, x, z))
	return h

## Distance inside the island's outline (negative outside).
func edge_distance(isl: Dictionary, x: float, z: float) -> float:
	var c: Vector2 = isl.c
	var dx := x - c.x
	var dz := z - c.y
	var reach: float = float(isl.r) * 1.32
	var d2 := dx * dx + dz * dz
	if d2 > reach * reach:
		return -1.0
	return outline(isl, atan2(dz, dx)) - sqrt(d2)

func outline(isl: Dictionary, th: float) -> float:
	var p: PackedFloat32Array = isl.ph
	var k: float = isl.jag
	return float(isl.r) * (1.0 + 0.09 * sin(2.0 * th + p[0]) + 0.07 * sin(3.0 * th + p[1])
		+ 0.045 * sin(5.0 * th + p[2]) + (0.025 + k * 0.03) * sin(8.0 * th + p[3])
		+ (0.012 + k * 0.025) * sin(13.0 * th + p[4]))

func top_at(isl: Dictionary, x: float, z: float) -> float:
	return _top(isl, x, z, maxf(0.0, edge_distance(isl, x, z)))

func rim_point(isl: Dictionary, th: float, inset: float) -> Vector3:
	var c: Vector2 = isl.c
	var p := c + Vector2(cos(th), sin(th)) * (outline(isl, th) - inset)
	return Vector3(p.x, top_at(isl, p.x, p.y), p.y)

func island(tag: String) -> Dictionary:
	for isl in islands:
		if isl.tag == tag:
			return isl
	return {}

## One point per island for the void rescue in WorldSpec.cosmic_islands.
func rescue_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for isl in islands:
		var c: Vector2 = isl.c
		out.append({"pos": Vector3(c.x, walkable(c.x, c.y), c.y), "radius": isl.r, "scale": 1.0, "tag": isl.tag})
	return out

func deck_y(span: Dictionary, t: float) -> float:
	var a: Vector3 = span.a
	var b: Vector3 = span.b
	return lerpf(a.y, b.y, t) + float(span.arch) * 4.0 * t * (1.0 - t)

func _deck(span: Dictionary, x: float, z: float) -> float:
	var a: Vector3 = span.a
	var b: Vector3 = span.b
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var t := clampf(Vector2(x - a.x, z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var closest := Vector2(a.x, a.z) + ab * t
	if Vector2(x, z).distance_to(closest) > float(span.half_w):
		return VOID_Y
	return deck_y(span, t)

func _top(isl: Dictionary, x: float, z: float, e: float) -> float:
	var inland := smoothstep(0.0, 28.0, e)
	var amp: float = isl.amp
	var h: float = float(isl.y) + _noise.get_noise_2d(x, z) * amp * inland
	if side == DEMON:
		var ridge := 1.0 - absf(_noise.get_noise_2d(x * 2.3 + 91.0, z * 2.3 - 37.0))
		h += pow(ridge, 6.0) * amp * 0.7 * inland
	for pk in isl.peaks:
		h += _peak_rise(pk, x, z)
	for p in isl.plazas:
		var d: float
		var ph: float
		if p.has("b"):
			var a: Vector2 = p.a
			var ab: Vector2 = (p.b as Vector2) - a
			var t := clampf((Vector2(x, z) - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			d = Vector2(x, z).distance_to(a + ab * t)
			ph = lerpf(float(p.ha), float(p.hb), t)
		else:
			d = Vector2(x, z).distance_to(p.c as Vector2)
			ph = p.h
		var r: float = p.r
		var fall: float = p.fall
		if d < r + fall:
			h = lerpf(float(isl.y) + ph, h, smoothstep(r, r + fall, d))
	var rim := 1.0 - smoothstep(0.0, 7.0, e)
	return h - rim * rim * 2.4

func _peak_rise(pk: Dictionary, x: float, z: float) -> float:
	var pc: Vector2 = pk.c
	var dx := x - pc.x
	var dz := z - pc.y
	var r: float = pk.r
	var d2 := dx * dx + dz * dz
	if d2 >= r * r * 1.3:
		return 0.0
	var ang := atan2(dz, dx)
	var ph: float = pk.ph
	# Lobed footprint, so each mountain throws out spurs instead of a cone.
	var lobe := 1.0 + 0.16 * sin(3.0 * ang + ph) + 0.09 * sin(5.0 * ang + ph * 2.3)
	var t := clampf(sqrt(d2) / (r * lobe), 0.0, 1.0)
	var f: float
	match String(pk.kind):
		"spire":
			f = pow(1.0 - t, 1.5) * 0.55 + (1.0 - smoothstep(0.08, 0.92, t)) * 0.45
		"summit":
			f = 1.0 - smoothstep(0.26, 1.0, t)
		_:
			f = 1.0 - smoothstep(0.0, 1.0, t)
	var rough := 1.0 + _noise.get_noise_2d(x * 2.6 + ph * 40.0, z * 2.6) * (0.22 if side == DEMON else 0.12) * t
	return float(pk.h) * f * rough

# ------------------------------------------------------------------ planning

func _island(tag: String, c: Vector2, y: float, r: float, amp: float, depth: float) -> Dictionary:
	var h := absi(hash(tag + str(side)))
	var ph := PackedFloat32Array()
	for i in 5:
		ph.append(float((h >> (i * 5)) % 628) * 0.01)
	var isl := {"c": c, "y": y, "r": r, "amp": amp, "depth": depth, "jag": 1.0 if side == DEMON else 0.0,
		"ph": ph, "tag": tag, "plazas": [], "peaks": []}
	islands.append(isl)
	return isl

func _disc(isl: Dictionary, c: Vector2, r: float, fall: float, h: float) -> void:
	isl.plazas.append({"c": c, "r": r, "fall": fall, "h": h})

func _strip(isl: Dictionary, a: Vector2, b: Vector2, w: float, fall: float, ha: float, hb: float) -> void:
	isl.plazas.append({"a": a, "b": b, "r": w, "fall": fall, "ha": ha, "hb": hb})

## A pond (or lava pool) sunk into the island at `at`. Levels are relative to
## the island's base height.
func _pool(isl: Dictionary, at: Vector2, r: float, level: float) -> void:
	_disc(isl, at, r + 4.0, 7.0, level)
	_disc(isl, at, r - 2.5, 4.0, level - 1.6)
	pools.append({"c": Vector3(at.x, float(isl.y) + level - 0.35, at.y), "r": r + 1.0, "island": isl.tag})

## A pool set back from the rim at angle th that spills over the edge as a fall.
func _pond(isl: Dictionary, th: float, inset: float, r: float, level: float, fall_width: float) -> void:
	var c: Vector2 = isl.c
	var dir := Vector2(cos(th), sin(th))
	var at := c + dir * (outline(isl, th) - inset)
	_pool(isl, at, r, level)
	_strip(isl, at, c + dir * (outline(isl, th) + 2.0), fall_width * 0.5, 3.0, level - 0.6, level - 1.2)
	falls.append({"th": th, "island": isl.tag, "width": fall_width})

func _plan_celestial() -> void:
	var main := _island("main", Vector2.ZERO, 6.0, 180.0, 7.0, 230.0)
	_disc(main, Vector2(0, -40), 70.0, 30.0, 4.0)             # palace mound
	_disc(main, Vector2(0, -128), 26.0, 16.0, 7.0)            # rear garden
	_disc(main, Vector2(0, 124), 24.0, 14.0, 0.5)             # arrival plaza
	_strip(main, Vector2(0, 112), Vector2(0, 18), 7.0, 6.0, 0.5, 4.0)  # processional avenue
	_disc(main, Vector2(150, 12), 17.0, 10.0, 2.0)            # east overlook (gate to Ma Giới)
	_pool(main, Vector2(-46, 70), 15.0, 0.4)                  # lotus ponds by the avenue
	_pool(main, Vector2(46, 70), 15.0, 0.4)
	_pond(main, PI * 1.12, 16.0, 13.0, 1.5, 16.0)             # west falls
	_pond(main, PI * 1.62, 16.0, 11.0, 3.0, 14.0)             # north-east falls
	_pond(main, PI * 0.20, 15.0, 10.0, 0.6, 12.0)             # south-east falls

	terraces = [
		{"c": Vector2(0, -40), "half": Vector2(60, 44), "top": 13.2},
		{"c": Vector2(0, -48), "half": Vector2(40, 28), "top": 16.6},
		{"c": Vector2(0, -56), "half": Vector2(24, 16), "top": 20.0},
	]
	ramps = [
		{"a": Vector3(0, 10.0, 17.0), "b": Vector3(0, 13.2, 4.0), "half_w": 6.0, "arch": 0.0},
		{"a": Vector3(0, 13.2, -7.0), "b": Vector3(0, 16.6, -20.0), "half_w": 5.0, "arch": 0.0},
		{"a": Vector3(0, 16.6, -27.0), "b": Vector3(0, 20.0, -40.0), "half_w": 4.0, "arch": 0.0},
	]

	var lotus := _island("lotus_isle", Vector2(-262, 150), 2.0, 46.0, 3.0, 90.0)
	_pond(lotus, PI * 0.85, 18.0, 13.0, 0.3, 12.0)
	_disc(lotus, Vector2(-250, 138), 9.0, 6.0, 1.0)
	var cranes := _island("crane_terrace", Vector2(-300, -150), 20.0, 40.0, 5.0, 110.0)
	_disc(cranes, Vector2(-300, -150), 11.0, 7.0, 2.0)
	var falls_isle := _island("jade_falls", Vector2(40, -340), 26.0, 52.0, 6.0, 140.0)
	_pond(falls_isle, PI * 1.5, 17.0, 14.0, 1.2, 18.0)
	_disc(falls_isle, Vector2(40, -330), 12.0, 8.0, 2.0)
	var garden := _island("sky_garden", Vector2(272, -205), 14.0, 38.0, 4.0, 100.0)
	_disc(garden, Vector2(272, -205), 9.0, 6.0, 1.0)
	var watch := _island("east_watch", Vector2(338, 118), 8.0, 34.0, 3.0, 95.0)
	_disc(watch, Vector2(338, 118), 10.0, 6.0, 1.0)
	var gate := _island("south_gate", Vector2(70, 330), -2.0, 40.0, 3.0, 100.0)
	_disc(gate, Vector2(70, 330), 11.0, 6.0, 0.6)

func _plan_demon() -> void:
	var main := _island("main", Vector2.ZERO, 10.0, 172.0, 9.0, 260.0)
	_disc(main, Vector2(46, 0), 62.0, 26.0, 6.0)              # fortress plateau
	_disc(main, Vector2(-118, 30), 22.0, 14.0, 1.0)           # arrival plaza
	_strip(main, Vector2(-104, 24), Vector2(-14, 2), 7.0, 6.0, 1.0, 6.0)  # black road
	_disc(main, Vector2(-150, -22), 17.0, 10.0, 2.0)          # west overlook (gate to Thiên Giới)
	_pond(main, PI * 0.62, 26.0, 22.0, -1.0, 18.0)            # lava lakes spilling off the rim
	_pond(main, PI * 1.30, 20.0, 15.0, 0.0, 14.0)
	_pond(main, PI * 1.85, 18.0, 12.0, 1.0, 12.0)

	terraces = [
		{"c": Vector2(58, 0), "half": Vector2(40, 46), "top": 21.0},
		{"c": Vector2(70, 0), "half": Vector2(24, 30), "top": 26.0},
	]
	ramps = [
		{"a": Vector3(4.0, 16.0, 0), "b": Vector3(18.0, 21.0, 0), "half_w": 7.0, "arch": 0.0},
		{"a": Vector3(34.0, 21.0, 0), "b": Vector3(46.0, 26.0, 0), "half_w": 5.0, "arch": 0.0},
	]

	var altar := _island("blood_altar", Vector2(-282, 160), 4.0, 42.0, 5.0, 120.0)
	_pond(altar, PI * 0.9, 16.0, 11.0, 0.0, 10.0)
	_disc(altar, Vector2(-282, 160), 10.0, 7.0, 1.5)
	var spire := _island("chain_spire", Vector2(-250, -205), 24.0, 34.0, 6.0, 150.0)
	_disc(spire, Vector2(-250, -205), 9.0, 6.0, 2.0)
	var forge := _island("bone_forge", Vector2(64, 332), 0.0, 48.0, 6.0, 130.0)
	_pond(forge, PI * 0.5, 16.0, 12.0, 0.0, 14.0)
	_disc(forge, Vector2(64, 322), 12.0, 8.0, 1.5)
	var horn := _island("horn_rock", Vector2(300, -152), 30.0, 40.0, 8.0, 160.0)
	_disc(horn, Vector2(300, -152), 10.0, 7.0, 2.0)
	var ember := _island("ember_isle", Vector2(282, 222), 12.0, 36.0, 6.0, 110.0)
	_disc(ember, Vector2(282, 222), 9.0, 6.0, 1.0)
	var gate := _island("south_gate", Vector2(-62, -332), 6.0, 38.0, 4.0, 100.0)
	_disc(gate, Vector2(-62, -332), 11.0, 6.0, 0.6)

func _fits(c: Vector2, r: float) -> bool:
	if absf(c.x) + r * 1.3 > BOUND or absf(c.y) + r * 1.3 > BOUND:
		return false
	for isl in islands:
		if c.distance_to(isl.c as Vector2) < (r + float(isl.r)) * 1.3 + 26.0:
			return false
	return true

func _fill_satellites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301 + side * 911
	var n := 0
	var tries := 0
	while n < 16 and tries < 4000:
		tries += 1
		var ang := rng.randf() * TAU
		var c := Vector2(cos(ang), sin(ang)) * rng.randf_range(250.0, 640.0)
		var r := rng.randf_range(13.0, 30.0)
		if not _fits(c, r):
			continue
		var y := rng.randf_range(-6.0, 40.0)
		var isl := _island("isle_%d" % n, c, y, r, rng.randf_range(2.0, 5.5), r * rng.randf_range(1.4, 2.4))
		_disc(isl, c, r * 0.32, r * 0.25, 0.8)
		n += 1

## Bridges from the main continent to the named islands, then each remaining
## island to its nearest neighbour when the gap is short enough to span.
func _link_satellites() -> void:
	var main := island("main")
	var keyed := ["lotus_isle", "jade_falls", "east_watch", "south_gate", "crane_terrace", "sky_garden"] \
		if side == CELESTIAL else ["blood_altar", "chain_spire", "bone_forge", "south_gate", "horn_rock", "ember_isle"]
	var linked: Array[Dictionary] = [main]
	for tag in keyed.slice(0, 4):
		_span(main, island(tag))
		linked.append(island(tag))
	_span(island(keyed[4]), island(keyed[0]) if side == DEMON else main)
	_span(island(keyed[5]), island(keyed[2]))
	linked.append(island(keyed[4]))
	linked.append(island(keyed[5]))
	for isl in islands:
		if linked.has(isl):
			continue
		var best: Dictionary = {}
		var best_gap := 125.0
		for other in linked:
			var gap := (isl.c as Vector2).distance_to(other.c as Vector2) - float(isl.r) - float(other.r)
			if gap < best_gap:
				best_gap = gap
				best = other
		if not best.is_empty():
			_span(isl, best)
		linked.append(isl)

func _span(from: Dictionary, to: Dictionary) -> void:
	var ca: Vector2 = from.c
	var cb: Vector2 = to.c
	var dir := (cb - ca).normalized()
	var ta := atan2(dir.y, dir.x)
	var tb := atan2(-dir.y, -dir.x)
	var a := rim_point(from, ta, 7.0)
	var b := rim_point(to, tb, 7.0)
	var length := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	var arch := length * (0.05 if side == CELESTIAL else -0.045)
	bridges.append({"a": a + Vector3(0, 0.15, 0), "b": b + Vector3(0, 0.15, 0),
		"half_w": 3.2 if side == CELESTIAL else 2.6, "arch": arch})

## Mountains, placed last so they keep clear of everything already planned:
## plazas, the avenue, pools and falls, terraces, bridge landings, the camps
## near each satellite's centre and each other.
func _raise_peaks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9133 + side * 77
	for isl in islands:
		var r: float = isl.r
		var plan: Array = []
		if isl.tag == "main":
			plan = [["spire", 46.0, 62.0], ["spire", 42.0, 56.0], ["spire", 38.0, 48.0], ["spire", 34.0, 40.0],
				["summit", 30.0, 26.0], ["summit", 28.0, 22.0], ["hill", 30.0, 16.0], ["hill", 26.0, 13.0],
				["hill", 22.0, 11.0], ["spire", 24.0, 30.0], ["hill", 20.0, 9.0], ["spire", 20.0, 24.0]]
		elif r >= 33.0:
			plan = [["spire" if rng.randf() < 0.6 else "summit", r * 0.46, rng.randf_range(16.0, 30.0)],
				["hill", r * 0.3, rng.randf_range(6.0, 11.0)]]
		elif r >= 19.0 and rng.randf() < 0.7:
			plan = [["spire" if rng.randf() < 0.5 else "hill", r * 0.5, rng.randf_range(8.0, 17.0)]]
		for want in plan:
			var pr: float = want[1]
			for attempt in 90:
				var c: Vector2 = (isl.c as Vector2) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r * 0.95
				var pk_r := pr * (1.0 - float(attempt) / 180.0)
				if _peak_clear(isl, c, pk_r):
					var pk := {"c": c, "r": pk_r, "h": float(want[2]) * rng.randf_range(0.85, 1.1), "ph": rng.randf() * TAU,
						"kind": want[0], "island": isl.tag}
					(isl.peaks as Array).append(pk)
					peaks.append(pk)
					break

func _peak_clear(isl: Dictionary, c: Vector2, r: float) -> bool:
	if edge_distance(isl, c.x, c.y) < 3.0:
		return false
	if isl.tag != "main" and c.distance_to(isl.c as Vector2) < r * 1.2 + 22.0:
		return false
	for p in isl.plazas:
		var keep: float = float(p.r) + float(p.fall) + r * 0.85
		if p.has("b"):
			var a: Vector2 = p.a
			var ab: Vector2 = (p.b as Vector2) - a
			var t := clampf((c - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if c.distance_to(a + ab * t) < keep:
				return false
		elif c.distance_to(p.c as Vector2) < keep:
			return false
	for t in terraces:
		var tc: Vector2 = t.c
		var half: Vector2 = t.half
		if absf(c.x - tc.x) < half.x + r + 6.0 and absf(c.y - tc.y) < half.y + r + 6.0:
			return false
	for pool in pools:
		var pc: Vector3 = pool.c
		if c.distance_to(Vector2(pc.x, pc.z)) < float(pool.r) + r + 6.0:
			return false
	for span in bridges:
		for end in [span.a, span.b]:
			var e: Vector3 = end
			if c.distance_to(Vector2(e.x, e.z)) < r + 14.0:
				return false
	for pk in isl.peaks:
		if c.distance_to(pk.c as Vector2) < maxf(r, float(pk.r)) * 0.85:
			return false
	return true
