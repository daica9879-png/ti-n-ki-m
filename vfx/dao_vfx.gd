class_name DaoVFX
extends RefCounted
## Effects for techniques, body arts and the heavenly tribulation, composed
## from the SpriteFX library.

const M := SpriteFX.Mode
const GOLD := Color(1.0, 0.78, 0.36)
const THUNDER := Color(0.66, 0.6, 1.0)
const CLOUD := Color(0.82, 0.9, 1.0)

static func _scene(node: Node) -> Node:
	return node.get_tree().current_scene if node and node.is_inside_tree() else null

# ------------------------------------------------------------ Thuấn Bộ

## One zig-zag blink: a ring snaps shut where the body left, a thread of
## light runs to where it lands, and a star flares on arrival.
static func blink(parent: Node, from_feet: Vector3, to_feet: Vector3, tint: Color) -> void:
	var r := SpriteFX.spawn(parent, "ring_thin", from_feet + Vector3.UP * 0.06, 2.4, 0.3, tint, M.FLAT, 2.8)
	r.grow = 0.35
	var mid := (from_feet + to_feet) * 0.5 + Vector3.UP * 1.05
	var span := from_feet.distance_to(to_feet)
	if span > 0.3:
		var line := SpriteFX.spawn(parent, "streak_straight", mid, Vector2(1.6, span * 1.3), 0.24, tint, M.AXIAL, 3.6)
		line.grow = 1.0
		line.along(to_feet - from_feet)
	var star := SpriteFX.spawn(parent, "star_cross", to_feet + Vector3.UP * 1.0, 2.0, 0.24, tint, M.FACE, 3.0)
	SpriteFX.spawn(parent, "smoke_wisp", from_feet + Vector3.UP * 0.9, 1.6, 0.35, tint, M.FACE, 0.8).grows(1.5)
	star.grow = 1.5
	star.spin = 3.0

# ------------------------------------------------------------ air steps

## Cloud kicked out under the feet by an air-step; `power` 1..3, where 3 is
## the great launch.
static func cloud_kick(parent: Node, feet: Vector3, power: int) -> void:
	var ripple := SpriteFX.spawn(parent, "ripple_disc", feet, 1.6 + power * 0.6, 0.45, CLOUD, M.FLAT, 0.55)
	ripple.grow = 2.4
	ripple.spin = 1.2
	for i in 3 + power * 2:
		var ang := TAU * float(i) / float(3 + power * 2)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var puff := SpriteFX.spawn(parent, "cloud_puff", feet + out * 0.7 + Vector3.UP * 0.3, 0.9 + 0.2 * power, 0.55, CLOUD, M.FACE, 0.45)
		puff.drift = out * (2.0 + power) + Vector3.DOWN * 0.6
		puff.grow = 2.0
		puff.spin = 0.6 * (1.0 if i % 2 else -1.0)
	if power >= 3:
		var pillar := SpriteFX.spawn(parent, "pillar_burst", feet + Vector3.DOWN * 0.4, Vector2(4.0, 9.0), 0.55, CLOUD, M.AXIAL, 2.6)
		pillar.grow = 1.25
		var wave := SpriteFX.spawn(parent, "ring_thin", feet, 2.4, 0.5, GOLD, M.FLAT, 2.0)
		wave.grow = 4.0
		var crest := SpriteFX.spawn(parent, "star_compass", feet + Vector3.UP * 1.2, 2.6, 0.45, GOLD, M.FACE, 2.4)
		crest.spin = 2.0

## Shockwave when a fall or a dive ends.
static func landing(parent: Node, feet: Vector3, strength: float) -> void:
	var dust := SpriteFX.spawn(parent, "ring_soft", feet + Vector3.UP * 0.05, 2.0 + strength, 0.5, CLOUD, M.FLAT, 1.3)
	dust.grow = 2.6
	var burst := SpriteFX.spawn(parent, "smoke_spark", feet + Vector3.UP * 0.4, 1.6 + strength * 0.5, 0.45, CLOUD, M.FACE, 1.2)
	burst.grow = 1.8

# ------------------------------------------------------------ techniques

## Sprite accent laid over a technique's sculpted volume (SpellVolume.Shape).
static func technique(parent: Node, pos: Vector3, shape: int, size: float, duration: float, color: Color) -> void:
	var life := clampf(duration, 0.25, 1.4)
	match shape:
		0: # SLASH
			var arc := SpriteFX.spawn(parent, "slash_crescent", pos, size * 1.2, life * 0.7, color, M.FACE, 2.6)
			arc.spin = -7.0
			arc.grow = 1.3
		1: # SEAL
			var seal := SpriteFX.spawn(parent, "sigil_five", pos, size * 1.3, life, color, M.FLAT, 2.2)
			seal.spin = 1.4
			seal.grow = 1.15
			SpriteFX.spawn(parent, "glow_disc", pos, size, life * 0.8, color, M.FLAT, 1.2).grows(1.4)
		2, 9: # IMPACT, FIST
			SpriteFX.spawn(parent, "impact_burst", pos, size * 1.1, life * 0.6, color, M.FACE, 2.4).grows(1.7)
			SpriteFX.spawn(parent, "ring_bold", pos, size * 0.7, life * 0.55, color, M.FACE, 2.0).grows(2.6)
		3: # PALM
			SpriteFX.spawn(parent, "star_compass", pos, size * 0.9, life * 0.6, color, M.FACE, 2.2).spins(1.8)
			SpriteFX.spawn(parent, "ring_thin", pos, size * 0.6, life * 0.6, color, M.FACE, 2.0).grows(2.8)
		4: # ORBIT
			SpriteFX.spawn(parent, "swirl_three", pos, size * 1.2, life, color, M.FLAT, 2.0).spins(4.0)
		5: # RIFT
			SpriteFX.spawn(parent, "vortex_soft", pos, size * 0.9, life, color, M.FACE, 2.2).spins(-3.0)
			SpriteFX.spawn(parent, "ring_bold", pos, size * 0.8, life * 0.8, color, M.FACE, 2.4).grows(0.4)
		6: # TREE
			for i in 6:
				var mote := SpriteFX.spawn(parent, "sparkle", pos + Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)) * size * 0.3, 0.6, life, color, M.FACE, 2.4)
				mote.drift = Vector3.UP * randf_range(1.0, 2.4)
				mote.grow = 0.6
		7: # TITAN
			SpriteFX.spawn(parent, "pillar_burst", pos, Vector2(size * 0.8, size * 1.6), life, color, M.AXIAL, 2.2).grows(1.2)
		8: # EYE
			SpriteFX.spawn(parent, "glow_disc", pos, size * 0.9, life, color, M.FACE, 2.0).grows(1.2)
			SpriteFX.spawn(parent, "sigil_eight", pos, size * 1.3, life, color, M.FACE, 1.6).spins(0.8)
		10: # SWORD
			SpriteFX.spawn(parent, "streak_wavy", pos, Vector2(size * 0.35, size * 1.4), life * 0.6, color, M.AXIAL, 2.6).grows(1.0)
			SpriteFX.spawn(parent, "star_cross", pos, size * 0.7, life * 0.4, color, M.FACE, 2.6).spins(2.5)

# ------------------------------------------------------------ Độ Kiếp

## The heavenly tribulation on a breakthrough: a seal opens under the
## cultivator and a vortex above, bolts strike one after another (more of
## them at higher realms), then the body is bathed in golden light.
static func tribulation(target: Node3D, tier: int) -> void:
	var sr := _scene(target)
	if sr == null:
		return
	var feet := target.global_position
	var strikes := 3 + clampi(tier / 2, 0, 6)
	var seal := SpriteFX.spawn(sr, "sigil_eight", feet + Vector3.UP * 0.08, 10.0, 1.2 + strikes * 0.45, THUNDER, M.FLAT, 1.8)
	seal.grow = 1.1
	seal.spin = 0.7
	seal.fade_in = 0.15
	var inner := SpriteFX.spawn(sr, "sigil_five", feet + Vector3.UP * 0.12, 5.5, 1.2 + strikes * 0.45, GOLD, M.FLAT, 2.0)
	inner.spin = -1.3
	inner.fade_in = 0.15
	var eye := SpriteFX.spawn(sr, "swirl_three", feet + Vector3.UP * 34.0, 30.0, 1.4 + strikes * 0.45, THUNDER, M.FLAT, 1.3)
	eye.spin = 1.6
	eye.grow = 1.2
	eye.erode = false
	for i in strikes:
		var at := 0.55 + float(i) * 0.42
		var jitter := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
		_strike(sr, feet + jitter, at, i)
	var end := 0.75 + float(strikes) * 0.42
	SpriteFX.spawn(sr, "pillar_burst", feet + Vector3.DOWN * 0.5, Vector2(6.0, 16.0), 1.1, GOLD, M.AXIAL, 2.6).after(end).grows(1.3)
	SpriteFX.spawn(sr, "star_compass", feet + Vector3.UP * 1.6, 5.0, 0.9, GOLD, M.FACE, 2.6).after(end + 0.05).spins(1.5)
	SpriteFX.spawn(sr, "ring_thin", feet + Vector3.UP * 0.1, 4.0, 1.0, GOLD, M.FLAT, 2.6).after(end).grows(6.0)
	for i in 14:
		var mote := SpriteFX.spawn(sr, "sparkle", feet + Vector3(randf_range(-2, 2), randf_range(0.2, 2.5), randf_range(-2, 2)), randf_range(0.4, 0.9), 1.4, GOLD, M.FACE, 2.8)
		mote.after(end + randf() * 0.4)
		mote.drift = Vector3.UP * randf_range(1.5, 4.0)
		mote.grow = 0.5
	_flash(sr, feet + Vector3.UP * 2.0, GOLD, end, 6.0)

static func _strike(sr: Node, feet: Vector3, at: float, i: int) -> void:
	var bolt := SpriteFX.spawn(sr, "lightning_bolt_a" if i % 2 == 0 else "lightning_bolt_b", feet + Vector3.UP * 17.0, Vector2(7.0, 34.0), 0.32, THUNDER, M.AXIAL, 3.2)
	bolt.after(at)
	bolt.grow = 1.0
	bolt.fade_in = 0.02
	bolt.erode = false
	var web := SpriteFX.spawn(sr, "lightning_web", feet + Vector3.UP * 1.2, 4.5, 0.35, THUNDER, M.FACE, 2.6)
	web.after(at + 0.03)
	web.spin = 2.0
	var hit := SpriteFX.spawn(sr, "impact_burst", feet + Vector3.UP * 0.4, 3.2, 0.4, Color(0.9, 0.88, 1.0), M.FACE, 2.4)
	hit.after(at + 0.03)
	hit.grow = 1.8
	var wave := SpriteFX.spawn(sr, "ring_bold", feet + Vector3.UP * 0.1, 2.5, 0.5, THUNDER, M.FLAT, 2.2)
	wave.after(at + 0.03)
	wave.grow = 3.5
	_flash(sr, feet + Vector3.UP * 3.0, THUNDER, at, 9.0)

## A short burst of real light so the strike lights up the ground around it.
static func _flash(sr: Node, pos: Vector3, color: Color, at: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.0
	light.omni_range = 18.0
	light.shadow_enabled = false
	sr.add_child(light)
	light.global_position = pos
	var tw := light.create_tween()
	tw.tween_interval(at)
	tw.tween_property(light, "light_energy", energy, 0.04)
	tw.tween_property(light, "light_energy", 0.0, 0.35)
	tw.tween_callback(light.queue_free)
