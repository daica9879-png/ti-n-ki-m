class_name DamagePipeline
extends RefCounted

const STAGGER_DMG_MULT := 1.65
const PLANE_K_GROUND := 1.0
const PLANE_K_AERIAL := 1.4
const PLANE_K_PLUNGE := 2.0

static func calc_damage_reduction(armor: float, armor_pen: float, realm_tier: int) -> float:
	var eff_armor := maxf(0.0, armor * (1.0 - clampf(armor_pen, 0.0, 0.65)))
	var denom := eff_armor + 100.0 + 25.0 * float(maxi(0, realm_tier))
	if denom <= 0.0:
		return 0.0
	return clampf(eff_armor / denom, 0.0, 0.85)

static func compute_hit(
	attacker: StatSheet,
	defender: StatSheet,
	skill_mult: float,
	base_posture: float = 0.0,
	plane_k: float = PLANE_K_GROUND,
	is_staggered: bool = false,
	resonance_mult: float = 1.0,
	extra_armor_pen: float = 0.0,
	forced_crit_roll: float = -1.0
) -> Dictionary:
	var total_pen := clampf(attacker.armor_pen + extra_armor_pen, 0.0, 0.65)
	var dr := calc_damage_reduction(defender.armor, total_pen, defender.realm_tier)
	var roll := forced_crit_roll if forced_crit_roll >= 0.0 else randf()
	var is_crit := roll < attacker.crit_rate
	var crit_m := attacker.crit_mult if is_crit else 1.0
	var stagger_m := STAGGER_DMG_MULT if is_staggered else 1.0
	var raw_dmg := attacker.atk * skill_mult * (1.0 - dr) * crit_m * stagger_m * maxf(1.0, resonance_mult)
	var final_dmg := maxf(1.0, roundf(raw_dmg * 10.0) / 10.0)
	var posture_dmg := base_posture * attacker.posture_pwr * plane_k
	return {
		"damage": final_dmg,
		"posture_damage": roundf(posture_dmg * 10.0) / 10.0,
		"is_crit": is_crit,
		"dr": dr,
		"stagger_applied": is_staggered,
	}

static func expected_hit_damage(attacker: StatSheet, defender: StatSheet, skill_mult: float, is_staggered: bool = false) -> float:
	var dr := calc_damage_reduction(defender.armor, attacker.armor_pen, defender.realm_tier)
	var expected_crit := 1.0 + attacker.crit_rate * (attacker.crit_mult - 1.0)
	var stagger_m := STAGGER_DMG_MULT if is_staggered else 1.0
	return attacker.atk * skill_mult * (1.0 - dr) * expected_crit * stagger_m
