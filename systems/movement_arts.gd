class_name MovementArts
extends RefCounted
## Thân pháp: the numbers behind leaping, the air-step chain that climbs into
## the high sky, and Thuấn Bộ — the zig-zag micro-blink that replaces flight
## once a cultivator reaches the space-treading realms.
##
## Kept free of nodes so the rules can be tested without a scene.

## Realm tier from which flight gives way to Thuấn Bộ.
const BLINK_WALK_TIER := 6
## Seconds a combo stays open between two presses.
const COMBO_WINDOW := 0.62
## The third press of an air-step chain is the big launch.
const LAUNCH_STEP := 3

const STEP_NAMES := ["Đạp Vân", "Thê Vân Tung", "Cửu Tiêu Thăng Long"]

## How far above the cruising clearance a cultivator may soar.
## Ngưng Khí reaches ~90 m; Đạp Thiên more than a kilometre.
static func soar_cap(tier: int) -> float:
	return 90.0 + float(maxi(tier, 0)) * 85.0

## Vertical speed of a grounded leap.
static func leap_velocity(tier: int, second: bool) -> float:
	var v := 10.5 + float(maxi(tier, 0)) * 0.35
	return v * (1.22 if second else 1.0)

## Altitude added by one air-step. `step` counts from 1 within the chain.
static func step_gain(tier: int, step: int) -> float:
	var t := float(maxi(tier, 0))
	if step >= LAUNCH_STEP:
		return 46.0 + t * 14.0
	return (9.0 + t * 1.6) * (1.0 + 0.55 * float(step - 1))

## Metres per second gained while the leap key is held in the air.
static func hold_rise_rate(tier: int) -> float:
	return 12.0 + float(maxi(tier, 0)) * 2.6

## Vertical speed limits towards a target height: long gaps are crossed fast
## so a kilometre climb or dive takes seconds, not minutes.
static func vertical_limits(gap: float) -> Vector2:
	var up := 14.0 + maxf(gap, 0.0) * 0.9
	var down := 14.0 + maxf(-gap, 0.0) * 0.9
	return Vector2(-minf(down, 140.0), minf(up, 120.0))

static func uses_blink_walk(tier: int, flight_mode: String) -> bool:
	return tier >= BLINK_WALK_TIER or flight_mode == "space_stride" or flight_mode == "void_walk"

## Seconds between two Thuấn Bộ blinks; quicker at higher realms.
static func blink_interval(tier: int) -> float:
	return clampf(0.17 - float(tier - BLINK_WALK_TIER) * 0.012, 0.1, 0.17)

## Zig-zag swing either side of the travel direction, in radians.
const ZIGZAG_ANGLE := 0.52

## One Thuấn Bộ blink. `side` alternates +1/-1. The step is lengthened so
## the forward progress over a zig-zag still matches the cruising speed.
static func blink_offset(dir_xz: Vector3, speed: float, interval: float, side: int) -> Vector3:
	var d := Vector3(dir_xz.x, 0.0, dir_xz.z)
	if d.length_squared() < 0.0001:
		return Vector3.ZERO
	d = d.normalized().rotated(Vector3.UP, ZIGZAG_ANGLE * float(signi(side)))
	return d * (speed * interval / cos(ZIGZAG_ANGLE))

## 0 on the ground, 1 once high enough to frame the horizon.
static func horizon_blend(altitude: float) -> float:
	return smoothstep(18.0, 260.0, altitude)

## Extra chunk rings the world streams in as the view widens with height.
static func stream_ring_bonus(altitude: float) -> int:
	# One ring only: higher up the cloud deck hides the far ground anyway.
	if altitude > 150.0:
		return 1
	return 0

## How far the painted horizon ring spreads out at this height. Its ridge
## heights stay put, so the mountains sink toward the eye line as it widens.
static func horizon_spread(altitude: float) -> float:
	# Capped so the nearest ring stays inside the far terrain sheet (~6 km).
	return minf(1.0 + maxf(altitude - 20.0, 0.0) / 70.0, 10.0)
