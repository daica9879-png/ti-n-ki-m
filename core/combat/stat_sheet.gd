class_name StatSheet
extends RefCounted

const MAX_CRIT_RATE := 0.65
const MAX_CRIT_MULT := 2.80
const MAX_HASTE := 0.40
const MAX_FLIGHT_QI := 220.0
const MAX_POSTURE_PWR := 2.20
const MAX_SPD_GND := 10.0
const MAX_SPD_AIR := 24.0

var realm_tier: int = 0
var sub_tier: int = 0
var max_hp: float = 140.0
var max_flight_qi: float = 100.0
var flight_drain: float = 10.0
var flight_mode: String = "sword_surf"
var flight_title: String = "Sơ Ngự Kiếm"
var blink_range: float = 0.0
var blink_cost: float = 0.0
var atk: float = 22.0
var armor: float = 12.0
var posture_pwr: float = 1.0
var crit_rate: float = 0.08
var crit_mult: float = 1.60
var haste: float = 0.0
var speed_ground: float = 7.2
var speed_air: float = 10.5
var armor_pen: float = 0.0
var max_posture: float = 0.0

func clamp_caps() -> void:
	crit_rate = clampf(crit_rate, 0.0, MAX_CRIT_RATE)
	crit_mult = clampf(crit_mult, 1.0, MAX_CRIT_MULT)
	haste = clampf(haste, 0.0, MAX_HASTE)
	max_flight_qi = clampf(max_flight_qi, 50.0, MAX_FLIGHT_QI)
	flight_drain = maxf(0.0, flight_drain)
	posture_pwr = clampf(posture_pwr, 0.5, MAX_POSTURE_PWR)
	speed_ground = clampf(speed_ground, 2.0, MAX_SPD_GND)
	speed_air = clampf(speed_air, 3.0, MAX_SPD_AIR)
	armor_pen = clampf(armor_pen, 0.0, 0.65)

func get_attack_speed_mult() -> float:
	return 1.0 + 0.5 * haste

func get_cooldown_duration(base_cd: float) -> float:
	return base_cd / (1.0 + haste)

func get_flight_duration_sec() -> float:
	if flight_drain <= 0.001:
		return INF
	return max_flight_qi / flight_drain

func is_air_stride_realm() -> bool:
	return flight_mode == "air_stride" or flight_mode == "space_stride" or flight_mode == "void_walk"

func has_spatial_rift() -> bool:
	return blink_range >= 10.0

static func from_realm(r_tier: int, s_tier: int, realms_data: Dictionary) -> StatSheet:
	var sheet := StatSheet.new()
	var list: Array = realms_data.get("realms", [])
	if list.is_empty():
		return sheet
	var clamped_r := clampi(r_tier, 0, list.size() - 1)
	var clamped_s := clampi(s_tier, 0, 2)
	var r: Dictionary = list[clamped_r]
	sheet.realm_tier = clamped_r
	sheet.sub_tier = clamped_s
	sheet.max_hp = float(r["hp"][clamped_s])
	sheet.atk = float(r["atk"][clamped_s])
	sheet.armor = float(r["armor"][clamped_s])
	sheet.max_flight_qi = float(r.get("flight_qi", 100.0))
	sheet.flight_drain = float(r.get("flight_drain", 10.0))
	sheet.speed_air = float(r.get("speed_air", 10.5))
	sheet.flight_mode = String(r.get("flight_mode", "sword_surf"))
	sheet.flight_title = String(r.get("flight_title", "Sơ Ngự Kiếm"))
	sheet.blink_range = float(r.get("blink_range", 0.0))
	sheet.blink_cost = float(r.get("blink_cost", 0.0))
	sheet.clamp_caps()
	return sheet

static func for_enemy_role(r_tier: int, s_tier: int, role_id: String, realms_data: Dictionary) -> StatSheet:
	var base := StatSheet.from_realm(r_tier, s_tier, realms_data)
	var roles: Dictionary = realms_data.get("enemy_roles", {})
	var role: Dictionary = roles.get(role_id, roles.get("yeu_binh", {}))
	var sheet := StatSheet.new()
	sheet.realm_tier = base.realm_tier
	sheet.sub_tier = base.sub_tier
	sheet.max_hp = roundf(base.max_hp * float(role.get("hp_mul", 0.55)))
	sheet.atk = roundf(base.atk * float(role.get("atk_mul", 0.38)))
	sheet.armor = roundf(base.armor * float(role.get("armor_mul", 0.50)))
	sheet.max_posture = float(role.get("posture", 0.0)) * (1.0 + 0.15 * float(base.realm_tier))
	sheet.crit_rate = 0.05
	sheet.crit_mult = 1.45
	sheet.clamp_caps()
	return sheet
