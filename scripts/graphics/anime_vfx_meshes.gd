class_name AnimeVfxMeshes
extends RefCounted
## Procedural Roblox-Battlegrounds / Anime 3D VFX Mesh Bank + 3-Tone Vibrant Color Palettes
## Builds 7 lightweight sculpted ArrayMeshes once at startup (~100-280 tris each, GeForce 920M 60 FPS friendly!)

const SECT_PALETTES := {
	"kiem_ton":  {"outer": Color("#00b4ff"), "inner": Color("#ffbe0b"), "ink": Color("#070d2e")},
	"luyen_hon": {"outer": Color("#9d4edd"), "inner": Color("#00f5a0"), "ink": Color("#0f021f")},
	"co_than":   {"outer": Color("#ff0040"), "inner": Color("#ffbe0b"), "ink": Color("#1f0602")},
	"chu_tuoc":  {"outer": Color("#ff006e"), "inner": Color("#ffe600"), "ink": Color("#26030a")},
	"tuyet_vuc": {"outer": Color("#008cff"), "inner": Color("#80ffea"), "ink": Color("#031530")},
	"cam_che":   {"outer": Color("#ff2a85"), "inner": Color("#ffd166"), "ink": Color("#0a0424")},
}

const ELEMENT_PALETTES := {
	"hoa":   {"outer": Color("#ff1e00"), "inner": Color("#ffe600"), "ink": Color("#260402")},
	"bang":  {"outer": Color("#0095ff"), "inner": Color("#9bf6ff"), "ink": Color("#031836")},
	"huyet": {"outer": Color("#d90429"), "inner": Color("#ff4da6"), "ink": Color("#1c020c")},
	"loi":   {"outer": Color("#8338ec"), "inner": Color("#00f5ff"), "ink": Color("#0e0326")},
}

var crescent_slash: ArrayMesh
var shock_cone: ArrayMesh
var energy_dome: ArrayMesh
var tornado_funnel: ArrayMesh
var spiral_helix: ArrayMesh
var impact_spikes: ArrayMesh
var bolt_ribbon: ArrayMesh

func _init() -> void:
	crescent_slash = _build_crescent_slash()
	shock_cone = _build_shock_cone()
	energy_dome = _build_energy_dome()
	tornado_funnel = _build_tornado_funnel()
	spiral_helix = _build_spiral_helix()
	impact_spikes = _build_impact_spikes()
	bolt_ribbon = _build_bolt_ribbon()

static func get_palette_for_color(col: Color) -> Dictionary:
	# Derive a vivid Roblox-style 3-tone anime palette (Dark Ink + Saturated Outer + Complementary Hot Accent)
	var h := col.h
	var outer := Color.from_hsv(h, minf(1.0, maxf(0.78, col.s)), minf(1.0, maxf(0.85, col.v)))
	var inner_h := fmod(h + 0.11, 1.0)
	if h > 0.72 or h < 0.08:
		inner_h = 0.12 # Crimson/Magenta -> Molten Gold accent!
	elif h >= 0.45 and h <= 0.68:
		inner_h = 0.48 # Blue/Cyan -> Electric Mint-Cyan / Gold accent!
	var inner := Color.from_hsv(inner_h, 0.85, 1.0)
	var ink := Color.from_hsv(fmod(h + 0.94, 1.0), 0.9, 0.14)
	return {"outer": outer, "inner": inner, "ink": ink}

static func _build_crescent_slash() -> ArrayMesh:
	# 3D Tapered 230-degree Sweeping Anime Sword Arc (thick sweeping blade ribbon with subtle vertical camber!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 24
	var start_a := -PI * 0.64
	var end_a := PI * 0.64
	var prev_in := Vector3.ZERO
	var prev_out := Vector3.ZERO
	var prev_u := 0.0
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var ang := lerpf(start_a, end_a, u)
		# Taper width to razor points at leading & trailing tips
		var tip := sin(u * PI)
		var width := 0.12 + 0.56 * pow(tip, 0.75)
		var r_out := 1.05 + 0.12 * tip
		var r_in := maxf(0.28, r_out - width)
		var y_camber := sin(u * PI) * 0.18
		var p_in := Vector3(cos(ang) * r_in, -y_camber * 0.4, sin(ang) * r_in)
		var p_out := Vector3(cos(ang) * r_out, y_camber, sin(ang) * r_out)
		if i > 0:
			var n := Vector3.UP
			st.set_normal(n); st.set_uv(Vector2(prev_u, 0.0)); st.add_vertex(prev_in)
			st.set_normal(n); st.set_uv(Vector2(prev_u, 1.0)); st.add_vertex(prev_out)
			st.set_normal(n); st.set_uv(Vector2(u, 1.0));      st.add_vertex(p_out)
			st.set_normal(n); st.set_uv(Vector2(prev_u, 0.0)); st.add_vertex(prev_in)
			st.set_normal(n); st.set_uv(Vector2(u, 1.0));      st.add_vertex(p_out)
			st.set_normal(n); st.set_uv(Vector2(u, 0.0));      st.add_vertex(p_in)
		prev_in = p_in
		prev_out = p_out
		prev_u = u
	return st.commit()

static func _build_shock_cone() -> ArrayMesh:
	# Flared 3D Mach Shockwave Ring Skirt (expands explosively off ground on impact!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 24
	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var p00 := Vector3(cos(a0) * 0.58, 0.02, sin(a0) * 0.58)
		var p10 := Vector3(cos(a1) * 0.58, 0.02, sin(a1) * 0.58)
		var p01 := Vector3(cos(a0) * 1.18, 0.42, sin(a0) * 1.18)
		var p11 := Vector3(cos(a1) * 1.18, 0.42, sin(a1) * 1.18)
		var n0 := Vector3(cos(a0), 0.7, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.7, sin(a1)).normalized()
		st.set_normal(n0); st.set_uv(Vector2(u0 * 3.0, 0.0)); st.add_vertex(p00)
		st.set_normal(n1); st.set_uv(Vector2(u1 * 3.0, 0.0)); st.add_vertex(p10)
		st.set_normal(n1); st.set_uv(Vector2(u1 * 3.0, 1.0)); st.add_vertex(p11)
		st.set_normal(n0); st.set_uv(Vector2(u0 * 3.0, 0.0)); st.add_vertex(p00)
		st.set_normal(n1); st.set_uv(Vector2(u1 * 3.0, 1.0)); st.add_vertex(p11)
		st.set_normal(n0); st.set_uv(Vector2(u0 * 3.0, 1.0)); st.add_vertex(p01)
	return st.commit()

static func _build_energy_dome() -> ArrayMesh:
	# Smooth 3D Anime Explosion / Domain Hemisphere (18x8 = 288 tris, clean outward normals for Fresnel rim!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var rings := 8
	for r in range(rings):
		var v0 := float(r) / float(rings)
		var v1 := float(r + 1) / float(rings)
		var phi0 := v0 * PI * 0.52
		var phi1 := v1 * PI * 0.52
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var th0 := u0 * TAU
			var th1 := u1 * TAU
			var p00 := Vector3(cos(th0) * cos(phi0), sin(phi0), sin(th0) * cos(phi0))
			var p10 := Vector3(cos(th1) * cos(phi0), sin(phi0), sin(th1) * cos(phi0))
			var p01 := Vector3(cos(th0) * cos(phi1), sin(phi1), sin(th0) * cos(phi1))
			var p11 := Vector3(cos(th1) * cos(phi1), sin(phi1), sin(th1) * cos(phi1))
			st.set_normal(p00); st.set_uv(Vector2(u0 * 3.0, v0)); st.add_vertex(p00)
			st.set_normal(p10); st.set_uv(Vector2(u1 * 3.0, v0)); st.add_vertex(p10)
			st.set_normal(p11); st.set_uv(Vector2(u1 * 3.0, v1)); st.add_vertex(p11)
			st.set_normal(p00); st.set_uv(Vector2(u0 * 3.0, v0)); st.add_vertex(p00)
			st.set_normal(p11); st.set_uv(Vector2(u1 * 3.0, v1)); st.add_vertex(p11)
			st.set_normal(p01); st.set_uv(Vector2(u0 * 3.0, v1)); st.add_vertex(p01)
	return st.commit()

static func _build_tornado_funnel() -> ArrayMesh:
	# Twisted Flared Anime Vortex Funnel (spiraling fluted surface!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var rings := 10
	for r in range(rings):
		var v0 := float(r) / float(rings)
		var v1 := float(r + 1) / float(rings)
		var rad0 := lerpf(0.32, 1.25, pow(v0, 0.85))
		var rad1 := lerpf(0.32, 1.25, pow(v1, 0.85))
		var tw0 := v0 * 4.2
		var tw1 := v1 * 4.2
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var rib0 := 1.0 + sin(a0 * 5.0) * 0.12
			var rib1 := 1.0 + sin(a1 * 5.0) * 0.12
			var p00 := Vector3(cos(a0 + tw0) * rad0 * rib0, v0, sin(a0 + tw0) * rad0 * rib0)
			var p10 := Vector3(cos(a1 + tw0) * rad0 * rib1, v0, sin(a1 + tw0) * rad0 * rib1)
			var p01 := Vector3(cos(a0 + tw1) * rad1 * rib0, v1, sin(a0 + tw1) * rad1 * rib0)
			var p11 := Vector3(cos(a1 + tw1) * rad1 * rib1, v1, sin(a1 + tw1) * rad1 * rib1)
			var n0 := Vector3(cos(a0 + tw0), 0.15, sin(a0 + tw0)).normalized()
			var n1 := Vector3(cos(a1 + tw0), 0.15, sin(a1 + tw0)).normalized()
			st.set_normal(n0); st.set_uv(Vector2(u0 * 2.0, v0 * 2.0)); st.add_vertex(p00)
			st.set_normal(n1); st.set_uv(Vector2(u1 * 2.0, v0 * 2.0)); st.add_vertex(p10)
			st.set_normal(n1); st.set_uv(Vector2(u1 * 2.0, v1 * 2.0)); st.add_vertex(p11)
			st.set_normal(n0); st.set_uv(Vector2(u0 * 2.0, v0 * 2.0)); st.add_vertex(p00)
			st.set_normal(n1); st.set_uv(Vector2(u1 * 2.0, v1 * 2.0)); st.add_vertex(p11)
			st.set_normal(n0); st.set_uv(Vector2(u0 * 2.0, v1 * 2.0)); st.add_vertex(p01)
	return st.commit()

static func _build_spiral_helix() -> ArrayMesh:
	# 2 Intertwining 3D Spiral Energy Ribbons whipping upward around Sky Beams & Pillars!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 28
	for strand in range(2):
		var phase_off := float(strand) * PI
		var prev_a := Vector3.ZERO
		var prev_b := Vector3.ZERO
		var prev_u := 0.0
		for i in range(steps + 1):
			var u := float(i) / float(steps)
			var ang := phase_off + u * TAU * 2.2
			var rad := lerpf(1.15, 0.72, u)
			var half_w := 0.18 * sin(u * PI) + 0.03
			var cx := cos(ang) * rad
			var cz := sin(ang) * rad
			var pa := Vector3(cx, maxf(0.0, u - half_w * 0.45), cz)
			var pb := Vector3(cx * 1.16, minf(1.0, u + half_w * 0.45), cz * 1.16)
			if i > 0:
				var n := Vector3(cos(ang), 0.2, sin(ang)).normalized()
				st.set_normal(n); st.set_uv(Vector2(prev_u * 3.0, 0.0)); st.add_vertex(prev_a)
				st.set_normal(n); st.set_uv(Vector2(prev_u * 3.0, 1.0)); st.add_vertex(prev_b)
				st.set_normal(n); st.set_uv(Vector2(u * 3.0, 1.0));      st.add_vertex(pb)
				st.set_normal(n); st.set_uv(Vector2(prev_u * 3.0, 0.0)); st.add_vertex(prev_a)
				st.set_normal(n); st.set_uv(Vector2(u * 3.0, 1.0));      st.add_vertex(pb)
				st.set_normal(n); st.set_uv(Vector2(u * 3.0, 0.0));      st.add_vertex(pa)
			prev_a = pa
			prev_b = pb
			prev_u = u
	return st.commit()

static func _build_impact_spikes() -> ArrayMesh:
	# 10 Radial 3D Anime Diamond Needles exploding outward in a dramatic crown!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 10
	for i in range(count):
		var a := (float(i) / float(count)) * TAU
		var elev := 0.22 + (0.32 if i % 2 == 0 else 0.05)
		var dir := Vector3(cos(a) * cos(elev), sin(elev), sin(a) * cos(elev)).normalized()
		var side := Vector3(-sin(a), 0.0, cos(a)) * 0.14
		var p_base := dir * 0.18
		var p_mid_l := dir * 0.48 - side
		var p_mid_r := dir * 0.48 + side
		var p_tip := dir * (1.28 if i % 2 == 0 else 0.96)
		var n := Vector3.UP
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p_base)
		st.set_normal(n); st.set_uv(Vector2(0.4, 0.0)); st.add_vertex(p_mid_l)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p_tip)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p_base)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p_tip)
		st.set_normal(n); st.set_uv(Vector2(0.4, 1.0)); st.add_vertex(p_mid_r)
	return st.commit()

static func _build_bolt_ribbon() -> ArrayMesh:
	# Crossed 3D Jagged Anime Lightning Ribbon (height 0..1, sharp zigs!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var pts: Array = []
	for i in range(segs + 1):
		var v := float(i) / float(segs)
		var zig := 0.0 if (i == 0 or i == segs) else (0.34 if i % 2 == 1 else -0.34)
		var zag := 0.0 if (i == 0 or i == segs) else (0.22 if i % 3 == 0 else -0.18)
		pts.append(Vector3(zig, v, zag))
	for plane_i in range(2):
		var off_vec := Vector3(0.18, 0.0, 0.0) if plane_i == 0 else Vector3(0.0, 0.0, 0.18)
		var n := Vector3(0, 0, 1) if plane_i == 0 else Vector3(1, 0, 0)
		for i in range(segs):
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			var v0 := float(i) / float(segs)
			var v1 := float(i + 1) / float(segs)
			st.set_normal(n); st.set_uv(Vector2(0.0, v0)); st.add_vertex(p0 - off_vec)
			st.set_normal(n); st.set_uv(Vector2(1.0, v0)); st.add_vertex(p0 + off_vec)
			st.set_normal(n); st.set_uv(Vector2(1.0, v1)); st.add_vertex(p1 + off_vec)
			st.set_normal(n); st.set_uv(Vector2(0.0, v0)); st.add_vertex(p0 - off_vec)
			st.set_normal(n); st.set_uv(Vector2(1.0, v1)); st.add_vertex(p1 + off_vec)
			st.set_normal(n); st.set_uv(Vector2(0.0, v1)); st.add_vertex(p1 - off_vec)
	return st.commit()
