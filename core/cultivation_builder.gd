class_name CultivationBuilder
extends RefCounted
## Combinatorial 6-Axis Cultivation Engine ("Vạn Đạo Quy Nguyên"):
## 5 Supreme Sects x 4 EXCLUSIVE Unique Skills Each = 20 Completely Distinct Skills!
## Freely mix-and-match ANY of the 20 skills across Dash / Q / E / R + 6 Dao Paths + 6 Constitutions + 8 Manuals!

const SECTS_PATH := "res://data/sects.json"
const TECHS_PATH := "res://data/techniques.json"

var sects_data: Dictionary = {}
var techs_data: Dictionary = {}

# Active 6-Axis Player Build
const OUTFITS := {
	"kiem_tu": "Thanh Vân Bạch Bào",
	"chuong_tu": "Huyền Kim Chiến Bào",
	"the_tu_thien_loi": "Lôi Cương Huyền Giáp",
	"the_tu_co_than": "Đồ Ti Cổ Thần Giáp",
	"phap_tu": "Ngũ Hành Tinh Bào",
	"dan_tran_tu": "Thúy Ngọc Linh Y",
	"khong_gian_tu": "Mặc Tử Tinh Y",
}
const BODIES := {"base_nam": "Nam", "base_nu": "Nữ"}
var body_id := "":
	set(value):
		body_id = value if BODIES.has(value) else ""

var outfit_id := "":
	set(value):
		outfit_id = value if OUTFITS.has(value) else ""

var sect_id: String = "thai_thanh_kiem_cac"
var dao_path_id: String = "kiem_tu"
var constitution_id: String = "thai_am_bang_cot"
var core_manual_id: String = "van_kiem_quy_tong_luc"
var slot_dash_id: String = "ngu_kiem_xung_tieu"
var slot_q_id: String = "cuu_tieu_kiem_vu"
var slot_e_id: String = "van_kiem_quy_trung"
var slot_r_id: String = "thai_thanh_kiem_vuc"
var method_id: String = "chien_tu"

func load_data() -> void:
	if FileAccess.file_exists(SECTS_PATH):
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(SECTS_PATH))
		if p is Dictionary:
			sects_data = p
	if FileAccess.file_exists(TECHS_PATH):
		var p2: Variant = JSON.parse_string(FileAccess.get_file_as_string(TECHS_PATH))
		if p2 is Dictionary:
			techs_data = p2

func get_supreme_sects() -> Array:
	return sects_data.get("supreme_sects", [])

func get_current_sect() -> Dictionary:
	for s in get_supreme_sects():
		if String(s.get("id", "")) == sect_id:
			return s
	var list := get_supreme_sects()
	return list[0] if not list.is_empty() else {}

func get_item_by_id(section: String, item_id: String) -> Dictionary:
	for item in techs_data.get(section, []):
		if String(item.get("id", "")) == item_id:
			return item
	var list: Array = techs_data.get(section, [])
	return list[0] if not list.is_empty() else {}

func get_skill_dict(slot: String) -> Dictionary:
	match slot:
		"dash": return get_item_by_id("dash_skills", slot_dash_id)
		"q": return get_item_by_id("q_skills", slot_q_id)
		"e": return get_item_by_id("e_skills", slot_e_id)
		"r": return get_item_by_id("r_skills", slot_r_id)
	return {}

func get_total_unique_skills() -> int:
	return (
		techs_data.get("dash_skills", []).size()
		+ techs_data.get("q_skills", []).size()
		+ techs_data.get("e_skills", []).size()
		+ techs_data.get("r_skills", []).size()
	)

func get_current_dao_path() -> Dictionary:
	return get_item_by_id("dao_paths", dao_path_id)

func get_current_constitution() -> Dictionary:
	return get_item_by_id("constitutions", constitution_id)

func get_current_manual() -> Dictionary:
	return get_item_by_id("core_manuals", core_manual_id)

func get_current_method() -> Dictionary:
	return get_item_by_id("cultivation_methods", method_id)

func uses_palm_basic_attacks() -> bool:
	var manual := get_current_manual()
	if bool(manual.get("unlocks_palm_basic", false)):
		return true
	return dao_path_id == "chuong_tu"

func get_extra_sword_blades() -> int:
	return int(get_current_manual().get("extra_blades", 0))

func get_meditation_qi_mult() -> float:
	var m := float(get_current_manual().get("meditate_mul", 1.0))
	if method_id == "tinh_tu":
		m *= 2.0
	return m

func apply_sect_preset(sect_index: int) -> Dictionary:
	var list := get_supreme_sects()
	if list.is_empty():
		return {}
	var s: Dictionary = list[clampi(sect_index, 0, list.size() - 1)]
	sect_id = String(s.get("id", "thai_thanh_kiem_cac"))
	dao_path_id = String(s.get("archetype", "kiem_tu"))

	# Assign each Supreme Sect its 4 COMPLETELY EXCLUSIVE, NON-DUPLICATE skills!
	match sect_id:
		"thai_thanh_kiem_cac":
			core_manual_id = "van_kiem_quy_tong_luc"
			slot_dash_id = "ngu_kiem_xung_tieu"
			slot_q_id = "cuu_tieu_kiem_vu"
			slot_e_id = "van_kiem_quy_trung"
			slot_r_id = "thai_thanh_kiem_vuc"
		"cuu_tieu_chuong_dien":
			core_manual_id = "vo_tuong_kim_chuong_kinh"
			slot_dash_id = "toai_thach_tan_bo"
			slot_q_id = "phien_thien_kim_chuong"
			slot_e_id = "thai_cuc_luong_nghi"
			slot_r_id = "nhu_lai_thien_giang"
		"u_minh_don_tong":
			core_manual_id = "hu_khong_don_phap"
			slot_dash_id = "nhat_bo_thien_ly"
			slot_q_id = "hu_khong_liet_tram"
			slot_e_id = "hac_uyen_thon_phe"
			slot_r_id = "thap_nhi_anh_sat"
		"van_moc_dan_coc":
			core_manual_id = "thanh_de_truong_sinh_quyet"
			slot_dash_id = "thanh_dang_bo"
			slot_q_id = "van_dang_phuoc_yeu"
			slot_e_id = "cuu_chuyen_dan_lo"
			slot_r_id = "co_thu_than_lam"
		"thien_loi_chien_vien":
			core_manual_id = "cuu_chuyen_kim_than"
			slot_dash_id = "loi_thiem_doan_khong"
			slot_q_id = "cuu_tieu_loi_tru"
			slot_e_id = "loi_cuong_ho_the"
			slot_r_id = "bat_hoang_loi_long"
		"co_than_nhat_mach":
			core_manual_id = "cuu_chuyen_kim_than"
			slot_dash_id = "tinh_khong_xung_kich"
			slot_q_id = "co_than_ba_quyen"
			slot_e_id = "co_than_tran_thien_chuong"
			slot_r_id = "co_than_chan_than"
	return s

func apply_build_to_stats(sheet: StatSheet) -> void:
	var sources: Array[Dictionary] = [
		get_current_sect().get("bonuses", {}),
		get_current_dao_path(),
		get_current_constitution(),
		get_current_manual(),
	]
	var hp_pct := 0.0; var atk_pct := 0.0; var armor_pct := 0.0; var spd_air_pct := 0.0; var drain_mul := 1.0
	for src in sources:
		hp_pct += float(src.get("hp_pct", 0.0))
		atk_pct += float(src.get("atk_pct", 0.0))
		armor_pct += float(src.get("armor_pct", 0.0))
		spd_air_pct += float(src.get("speed_air_pct", 0.0))
		sheet.crit_rate += float(src.get("crit_rate", 0.0))
		sheet.crit_mult += float(src.get("crit_mult", 0.0))
		sheet.haste += float(src.get("haste", 0.0))
		sheet.posture_pwr += float(src.get("posture_pwr", 0.0))
		sheet.max_flight_qi += float(src.get("flight_qi_bonus", 0.0))
		sheet.blink_range += float(src.get("blink_range_bonus", 0.0))
		if src.has("flight_drain_mul"):
			drain_mul *= float(src.get("flight_drain_mul", 1.0))

	sheet.max_hp = roundf(sheet.max_hp * (1.0 + hp_pct))
	sheet.atk = roundf(sheet.atk * (1.0 + atk_pct))
	sheet.armor = roundf(sheet.armor * (1.0 + armor_pct))
	sheet.speed_air = sheet.speed_air * (1.0 + spd_air_pct)
	sheet.flight_drain = sheet.flight_drain * drain_mul
	if sheet.blink_range >= 10.0 and sheet.blink_cost <= 0.0:
		sheet.blink_cost = 16.0
	sheet.clamp_caps()

func get_total_build_permutations() -> int:
	var n_sects := maxi(1, get_supreme_sects().size() + sects_data.get("minor_sects_pool", []).size())
	var n_paths := maxi(1, techs_data.get("dao_paths", []).size())
	var n_const := maxi(1, techs_data.get("constitutions", []).size())
	var n_manuals := maxi(1, techs_data.get("core_manuals", []).size())
	var n_methods := maxi(1, techs_data.get("cultivation_methods", []).size())
	var n_skills := (
		maxi(1, techs_data.get("dash_skills", []).size())
		* maxi(1, techs_data.get("q_skills", []).size())
		* maxi(1, techs_data.get("e_skills", []).size())
		* maxi(1, techs_data.get("r_skills", []).size())
	)
	return n_sects * n_paths * n_const * n_manuals * n_methods * n_skills

func get_build_summary() -> String:
	return "%s · %s · %s" % [
		String(get_current_sect().get("name", "")),
		String(get_current_dao_path().get("name", "")),
		String(get_current_manual().get("name", ""))
	]
