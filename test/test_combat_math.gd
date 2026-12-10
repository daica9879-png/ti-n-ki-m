extends SceneTree
## Headless Combat Math, 12-Realm Tiên Nghịch & 6-Sect 24-Skill Verification Suite

var _passed: int = 0
var _failed: int = 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)

func _init() -> void:
	var raw := FileAccess.get_file_as_string("res://data/realms.json")
	var data: Dictionary = JSON.parse_string(raw)
	_assert(data.has("realms") and data["realms"].size() == 12, "realms.json has 12 Tiên Nghịch major realms")

	# 1. Verify ALL 24 unique skills across 6 Supreme Sects with ZERO duplicate IDs!
	var b := CultivationBuilder.new()
	b.load_data()
	_assert(b.get_supreme_sects().size() == 6, "6 Supreme Sects loaded")
	_assert(b.get_total_unique_skills() == 24, "Exactly 24 unique active skills loaded (got %d)" % b.get_total_unique_skills())
	var seen_skills: Dictionary = {}
	for si in range(6):
		b.apply_sect_preset(si)
		for sid in [b.slot_dash_id, b.slot_q_id, b.slot_e_id, b.slot_r_id]:
			_assert(not seen_skills.has(sid), "Skill '%s' is 100%% exclusive to sect %d" % [sid, si])
			seen_skills[sid] = true
	_assert(seen_skills.size() == 24, "All 6 sects cover 24 completely distinct skills")
	var perms := b.get_total_build_permutations()
	_assert(perms >= 10000000, "Combinatorial Vạn Đạo paths >= 10,000,000 (got %d)" % perms)

	# 2. Verify 12-Realm Flight Duration Scaling (Ngưng Khí 10s -> Vấn Đỉnh..Đạp Thiên INF + 48m Rift!)
	var prev_dur := 0.0
	for tier in range(12):
		var st := StatSheet.from_realm(tier, 1, data)
		var dur := st.get_flight_duration_sec()
		_assert(dur >= prev_dur, "Realm %d flight duration scales up" % tier)
		prev_dur = dur
		if tier >= 6:
			_assert(is_inf(dur) and st.has_spatial_rift(), "Tier %d Elder infinite flight + Spatial Rift" % tier)

	# 3. Verify Combat Math & TTK across ALL 12 realms
	_assert(is_equal_approx(DamagePipeline.calc_damage_reduction(100.0, 0.0, 0), 0.50), "DR 50%% check")
	for tier in range(12):
		var player := StatSheet.from_realm(tier, 1, data)
		var mob := StatSheet.for_enemy_role(tier, 1, "yeu_binh", data)
		var boss := StatSheet.for_enemy_role(tier, 1, "tran_gioi_boss", data)
		var ttk_mob := mob.max_hp / DamagePipeline.expected_hit_damage(player, mob, 1.35, false)
		var ttk_boss := boss.max_hp / (DamagePipeline.expected_hit_damage(player, boss, 1.55, false) * 1.15)
		_assert(ttk_mob >= 1.8 and ttk_mob <= 4.6, "Tier %d mob TTK ok (%.2f)" % [tier, ttk_mob])
		_assert(ttk_boss >= 28.0 and ttk_boss <= 92.0, "Tier %d boss TTK ok (%.2f)" % [tier, ttk_boss])

	print("AAA FUSION 12-REALM & 24-SKILL SELF-TEST: %d passed, %d failed (%d build paths)" % [_passed, _failed, perms])
	quit(0 if _failed == 0 else 1)
