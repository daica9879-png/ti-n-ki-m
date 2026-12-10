class_name ElementalResonance
extends RefCounted

enum Element { NONE, ICE, FIRE, WOOD, LIGHTNING, WIND }

const MARK_DURATION := 6.0

const ELEMENT_COLORS := {
	Element.NONE: Color(0.8, 0.95, 1.0),
	Element.ICE: Color(0.45, 0.9, 1.0),
	Element.FIRE: Color(1.0, 0.45, 0.18),
	Element.WOOD: Color(0.45, 0.95, 0.55),
	Element.LIGHTNING: Color(0.65, 0.72, 1.0),
	Element.WIND: Color(0.4, 1.0, 0.82),
}

static func check_dual_plane_reaction(ground_mark: int, aerial_element: int) -> Dictionary:
	if ground_mark == Element.ICE and aerial_element == Element.LIGHTNING:
		return {
			"id": "bang_loi_pha_gioi",
			"name": "Băng Lôi Phá Giới",
			"bonus_atk_mult": 0.90,
			"posture_pct_burst": 0.25,
			"resonance_mult": 1.30,
			"color": Color(0.55, 0.85, 1.0),
		}
	if ground_mark == Element.FIRE and aerial_element == Element.WIND:
		return {
			"id": "hoa_long_quyen",
			"name": "Hỏa Long Quyển",
			"bonus_atk_mult": 0.45,
			"pull_radius": 4.5,
			"burn_dps_mult": 0.45,
			"burn_duration": 3.0,
			"resonance_mult": 1.25,
			"color": Color(1.0, 0.55, 0.2),
		}
	if ground_mark == Element.WOOD and aerial_element == Element.FIRE:
		return {
			"id": "phan_moc_hoi_sinh",
			"name": "Phần Mộc Hồi Sinh",
			"bonus_atk_mult": 1.10,
			"aoe_radius": 4.0,
			"heal_max_hp_pct": 0.06,
			"resonance_mult": 1.25,
			"color": Color(0.55, 1.0, 0.45),
		}
	if ground_mark == Element.LIGHTNING and aerial_element == Element.WIND:
		return {
			"id": "loi_van_tan_xa",
			"name": "Lôi Vân Tán Xạ",
			"bonus_atk_mult": 0.65,
			"chain_targets": 4,
			"flight_qi_restore": 12.0,
			"resonance_mult": 1.20,
			"color": Color(0.55, 1.0, 0.95),
		}
	return {}
