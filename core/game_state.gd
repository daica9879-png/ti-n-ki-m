extends Node

const REALMS_PATH := "res://data/realms.json"
const MAX_PRESSURE := 100.0

var realms_data: Dictionary = {}
var builder: CultivationBuilder = null
var realm_tier: int = 0
var sub_tier: int = 0
var current_qi: float = 0.0
var spirit_stones: int = 250
var tower_best_floor: int = 0
var tower_active: bool = false
var tower_current_floor: int = 1
var is_mounted: bool = false
var use_highpoly_24bone_rig: bool = true

const RARITIES := {
	"pham": {"name": "Phàm Khí", "color": "#9ca8ba", "mult": 1.0},
	"linh": {"name": "Linh Bảo", "color": "#45f0a2", "mult": 1.28},
	"dia": {"name": "Cổ Bảo", "color": "#56b6ff", "mult": 1.62},
	"thien": {"name": "Tiên Bảo", "color": "#ffd166", "mult": 2.08},
	"tien": {"name": "Thiên Bảo", "color": "#ff52a8", "mult": 2.65},
	"than": {"name": "Thái Cổ Thần Binh", "color": "#ff3b3b", "mult": 3.45},
}
const RARITY_ORDER := ["pham", "linh", "dia", "thien", "tien", "than"]

var equipped_gear: Dictionary = {
	"weapon": {"name": "Thanh Liên Kiếm (Phàm)", "rarity": "pham", "atk": 6, "hp": 0, "armor": 0, "tier": 0},
	"robe": {"name": "Vân Tiêu Đạo Bào (Phàm)", "rarity": "pham", "atk": 0, "hp": 25, "armor": 4, "tier": 0},
	"artifact": {"name": "Hộ Tâm Ngọc Bội (Linh)", "rarity": "linh", "atk": 4, "hp": 20, "armor": 3, "tier": 0},
}
var inventory: Array = []

var player_stats: StatSheet = null
var current_hp: float = 140.0
var current_flight_qi: float = 100.0
var flight_exhausted: bool = false
var spirit_pressure: float = 40.0

var ground_element: int = ElementalResonance.Element.ICE
var aerial_element: int = ElementalResonance.Element.LIGHTNING

func _ready() -> void:
	_load_realms_data()
	builder = CultivationBuilder.new()
	builder.load_data()
	# Default showcase preset: Thái Thanh Kiếm Các (can switch to any of 5 Supreme Sects with F1-F5 or Tab!)
	builder.apply_sect_preset(0)
	rebuild_player_stats(true)

func _load_realms_data() -> void:
	if FileAccess.file_exists(REALMS_PATH):
		var raw := FileAccess.get_file_as_string(REALMS_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			realms_data = parsed

func rebuild_player_stats(refill_vitals: bool = false) -> void:
	player_stats = StatSheet.from_realm(realm_tier, sub_tier, realms_data)
	if builder != null:
		builder.apply_build_to_stats(player_stats)
	# Apply 6-Rarity Equipment bonuses!
	for slot_key in equipped_gear.keys():
		var g: Dictionary = equipped_gear[slot_key]
		player_stats.atk += float(g.get("atk", 0))
		player_stats.max_hp += float(g.get("hp", 0))
		player_stats.armor += float(g.get("armor", 0))
	player_stats.clamp_caps()
	if refill_vitals:
		current_hp = player_stats.max_hp
		current_flight_qi = player_stats.max_flight_qi
		flight_exhausted = false
	else:
		current_hp = minf(current_hp, player_stats.max_hp)
		current_flight_qi = minf(current_flight_qi, player_stats.max_flight_qi)
	Events.hp_changed.emit(current_hp, player_stats.max_hp)
	Events.flight_qi_changed.emit(current_flight_qi, player_stats.max_flight_qi, flight_exhausted)
	Events.pressure_changed.emit(spirit_pressure, MAX_PRESSURE)
	Events.qi_changed.emit(current_qi, get_qi_need())
	if builder != null:
		Events.build_changed.emit(builder.get_current_sect(), builder.get_build_summary())

func switch_supreme_sect(index: int) -> void:
	if builder == null:
		return
	var sect := builder.apply_sect_preset(index)
	rebuild_player_stats(true)
	var default_name := "Đồ cơ bản" if builder.body_id != "" else String(sect.get("outfit", {}).get("name", ""))
	var worn := default_name if builder.body_id != "" else String(CultivationBuilder.OUTFITS.get(builder.outfit_id, default_name))
	Events.notification_pushed.emit("Chuyển Thế Lực: %s — %s" % [String(sect.get("name", "")), worn])

func change_body(key: String) -> void:
	if builder != null and key != builder.body_id and (key == "" or key in CultivationBuilder.BODIES):
		builder.body_id = key
		Events.body_changed.emit()

func change_outfit(key: String) -> void:
	if builder != null and builder.body_id == "" and (key == "" or key in CultivationBuilder.OUTFITS):
		builder.outfit_id = key
		Events.outfit_changed.emit(builder.outfit_id)

func customize_build(axis: String, new_id: String) -> void:
	if builder == null:
		return
	match axis:
		"sect": builder.sect_id = new_id
		"dao_path": builder.dao_path_id = new_id
		"constitution": builder.constitution_id = new_id
		"manual": builder.core_manual_id = new_id
		"slot_dash": builder.slot_dash_id = new_id
		"slot_q": builder.slot_q_id = new_id
		"slot_e": builder.slot_e_id = new_id
		"slot_r": builder.slot_r_id = new_id
		"method": builder.method_id = new_id
	rebuild_player_stats(false)
	Events.notification_pushed.emit("Đạo Lộ Mới: " + builder.get_build_summary())

func set_realm_direct(new_tier: int, new_sub: int = 1) -> void:
	var list: Array = realms_data.get("realms", [])
	realm_tier = clampi(new_tier, 0, maxi(0, list.size() - 1))
	sub_tier = clampi(new_sub, 0, 2)
	current_qi = 0.0
	rebuild_player_stats(true)
	var label := get_display_realm_name()
	Events.realm_breakthrough.emit(realm_tier, sub_tier, label)
	Events.notification_pushed.emit("%s — Thân Pháp: %s" % [label, player_stats.flight_title])

func get_realm_dict() -> Dictionary:
	var list: Array = realms_data.get("realms", [])
	if list.is_empty():
		return {"name": "Dẫn Khí", "qi_need": [160.0, 200.0, 240.0]}
	return list[clampi(realm_tier, 0, list.size() - 1)]

func get_display_realm_name() -> String:
	var r := get_realm_dict()
	var subs: Array = realms_data.get("sub_tiers", ["Sơ Kỳ", "Trung Kỳ", "Viên Mãn"])
	return "%s · %s" % [String(r.get("name", "Dẫn Khí")), String(subs[clampi(sub_tier, 0, 2)])]

func get_qi_need() -> float:
	var r := get_realm_dict()
	var needs: Array = r.get("qi_need", [160.0, 200.0, 240.0])
	return float(needs[clampi(sub_tier, 0, needs.size() - 1)])

func get_max_hp() -> float:
	return player_stats.max_hp if player_stats else 140.0

func get_atk() -> float:
	return player_stats.atk if player_stats else 22.0

func add_qi(amount: float) -> void:
	var mult := 1.45 if (builder != null and builder.method_id == "chien_tu") else 1.0
	var need := get_qi_need()
	current_qi = minf(current_qi + amount * mult, need)
	Events.qi_changed.emit(current_qi, need)

func add_meditation_qi(base_amount: float) -> void:
	var mult := builder.get_meditation_qi_mult() if builder != null else 1.0
	var need := get_qi_need()
	current_qi = minf(current_qi + base_amount * mult, need)
	Events.qi_changed.emit(current_qi, need)

func add_pressure(amount: float) -> void:
	spirit_pressure = clampf(spirit_pressure + amount, 0.0, MAX_PRESSURE)
	Events.pressure_changed.emit(spirit_pressure, MAX_PRESSURE)

func consume_all_pressure() -> bool:
	if spirit_pressure < MAX_PRESSURE:
		return false
	spirit_pressure = 0.0
	Events.pressure_changed.emit(spirit_pressure, MAX_PRESSURE)
	return true

func spend_flight_qi(amount: float) -> bool:
	if current_flight_qi < amount:
		return false
	current_flight_qi = maxf(0.0, current_flight_qi - amount)
	Events.flight_qi_changed.emit(current_flight_qi, player_stats.max_flight_qi, flight_exhausted)
	return true

func restore_flight_qi(amount: float) -> void:
	if player_stats == null:
		return
	current_flight_qi = clampf(current_flight_qi + amount, 0.0, player_stats.max_flight_qi)
	Events.flight_qi_changed.emit(current_flight_qi, player_stats.max_flight_qi, flight_exhausted)

func set_flight_exhausted(val: bool) -> void:
	if flight_exhausted == val:
		return
	flight_exhausted = val
	Events.flight_qi_changed.emit(current_flight_qi, player_stats.max_flight_qi, flight_exhausted)

func heal_pct(pct: float) -> void:
	current_hp = clampf(current_hp + get_max_hp() * pct, 0.0, get_max_hp())
	Events.hp_changed.emit(current_hp, get_max_hp())

func can_breakthrough() -> bool:
	var list: Array = realms_data.get("realms", [])
	if realm_tier >= list.size() - 1 and sub_tier >= 2:
		return false
	return current_qi >= get_qi_need()

func is_major_breakthrough() -> bool:
	return sub_tier >= 2

func complete_breakthrough() -> void:
	if not can_breakthrough():
		return
	current_qi = 0.0
	if sub_tier < 2:
		sub_tier += 1
	else:
		sub_tier = 0
		realm_tier += 1
	rebuild_player_stats(true)
	var label := get_display_realm_name()
	Events.realm_breakthrough.emit(realm_tier, sub_tier, label)
	Events.notification_pushed.emit("Đột phá thành công: %s! (%s)" % [label, player_stats.flight_title])

func forge_random_gear(cost_stones: int = 80) -> Dictionary:
	if spirit_stones < cost_stones:
		Events.notification_pushed.emit("Cần %d Linh Thạch để Rèn Khí! (Hiện có %d)" % [cost_stones, spirit_stones])
		return {}
	spirit_stones -= cost_stones
	var r_idx := clampi(int(float(realm_tier) * 0.45) + (1 if randf() < 0.35 else 0), 0, RARITY_ORDER.size() - 1)
	var r_key: String = RARITY_ORDER[r_idx]
	var r_meta: Dictionary = RARITIES[r_key]
	var mult: float = float(r_meta["mult"]) * (1.0 + float(realm_tier) * 0.38)
	var slots := ["weapon", "robe", "artifact"]
	var slot: String = slots[randi() % slots.size()]
	var base_names := {
		"weapon": ["Trảm Long Cổ Kiếm", "Cửu Tiêu Lôi Thương", "Đồ Ti Thần Phủ", "Huyền Thiên Phi Kiếm"],
		"robe": ["Thiên Tàm Bảo Giáp", "Vân Tiêu Tiên Y", "Cổ Thần Chiến Bào", "Thái Cực Đạo Bào"],
		"artifact": ["Thôn Thiên Đan Lô", "Tôn Hồn Bảo Phiên", "Tinh Không La Bàn", "Hỗn Độn Ngọc Ấn"],
	}
	var pool: Array = base_names[slot]
	var item := {
		"slot": slot,
		"name": "%s [%s]" % [String(pool[randi() % pool.size()]), String(r_meta["name"])],
		"rarity": r_key,
		"atk": int(roundf((12.0 if slot == "weapon" else 5.0) * mult)),
		"hp": int(roundf((45.0 if slot == "robe" else 22.0) * mult)),
		"armor": int(roundf((8.0 if slot == "robe" else 4.0) * mult)),
		"tier": realm_tier,
	}
	equipped_gear[slot] = item
	inventory.append(item)
	rebuild_player_stats(false)
	AudioSynth.play_sfx("forge")
	Events.notification_pushed.emit("✦ Rèn Thành Công: %s (+%d ATK · +%d HP · +%d Giáp) ✦" % [item["name"], item["atk"], item["hp"], item["armor"]])
	return item

func brew_cultivation_pill(cost_stones: int = 50) -> bool:
	if spirit_stones < cost_stones:
		Events.notification_pushed.emit("Cần %d Linh Thạch để Luyện Đan!" % cost_stones)
		return false
	spirit_stones -= cost_stones
	var qi_gain := maxf(180.0, get_qi_need() * 0.42)
	add_qi(qi_gain)
	heal_pct(1.0)
	AudioSynth.play_sfx("chime")
	Events.notification_pushed.emit("✦ Luyện Thành Cửu Chuyển Linh Đan! +%d Tu Vi & Hồi Đầy Sinh Mệnh! ✦" % int(qi_gain))
	return true
