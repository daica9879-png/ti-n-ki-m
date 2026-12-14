extends Node
## Autoload: SaveManager (Fused from ti-n-ki-m)
## Persistent JSON Save/Load for Realm, 6 Sects/Vạn Đạo, 6-Rarity Gear, Spirit Stones, Zone, & Tower Best!

const SAVE_PATH := "user://dap_thien_cuu_uyen_save.json"

func save_game(current_zone_id: String = "thanh_truc_dong_phu", destination: Dictionary = {}) -> bool:
	var payload := {
		"version": 3,
		"destination": destination,
		"realm_tier": GameState.realm_tier,
		"sub_tier": GameState.sub_tier,
		"current_qi": GameState.current_qi,
		"spirit_stones": GameState.spirit_stones,
		"zone_id": current_zone_id,
		"tower_best_floor": GameState.tower_best_floor,
		"equipped_gear": GameState.equipped_gear,
		"inventory": GameState.inventory,
		"sect_id": GameState.builder.sect_id if GameState.builder else "thai_thanh_kiem_cac",
		"body_id": GameState.builder.body_id if GameState.builder else "",
		"outfit_id": GameState.builder.outfit_id if GameState.builder else "",
		"dao_path_id": GameState.builder.dao_path_id if GameState.builder else "kiem_dao",
		"constitution_id": GameState.builder.constitution_id if GameState.builder else "tien_thien_kiem_the",
		"core_manual_id": GameState.builder.core_manual_id if GameState.builder else "thai_thanh_kiem_quyet",
		"method_id": GameState.builder.method_id if GameState.builder else "kiem_tu",
		"slot_dash": GameState.builder.slot_dash_id if GameState.builder else "ngu_kiem_xung_tieu",
		"slot_q": GameState.builder.slot_q_id if GameState.builder else "cuu_tieu_kiem_vu",
		"slot_e": GameState.builder.slot_e_id if GameState.builder else "van_kiem_quy_trung",
		"slot_r": GameState.builder.slot_r_id if GameState.builder else "thai_thanh_kiem_vuc",
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	return true

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	GameState.realm_tier = int(d.get("realm_tier", 0))
	GameState.sub_tier = int(d.get("sub_tier", 0))
	GameState.current_qi = float(d.get("current_qi", 0.0))
	GameState.spirit_stones = int(d.get("spirit_stones", 0))
	GameState.tower_best_floor = int(d.get("tower_best_floor", 0))
	if d.get("equipped_gear") is Dictionary:
		GameState.equipped_gear = d["equipped_gear"]
	if d.get("inventory") is Array:
		GameState.inventory = d["inventory"]
	if GameState.builder != null:
		GameState.builder.sect_id = String(d.get("sect_id", GameState.builder.sect_id))
		GameState.builder.body_id = String(d.get("body_id", ""))
		GameState.builder.outfit_id = String(d.get("outfit_id", ""))
		GameState.builder.dao_path_id = String(d.get("dao_path_id", GameState.builder.dao_path_id))
		GameState.builder.constitution_id = String(d.get("constitution_id", GameState.builder.constitution_id))
		GameState.builder.core_manual_id = String(d.get("core_manual_id", GameState.builder.core_manual_id))
		GameState.builder.method_id = String(d.get("method_id", GameState.builder.method_id))
		GameState.builder.slot_dash_id = String(d.get("slot_dash", GameState.builder.slot_dash_id))
		GameState.builder.slot_q_id = String(d.get("slot_q", GameState.builder.slot_q_id))
		GameState.builder.slot_e_id = String(d.get("slot_e", GameState.builder.slot_e_id))
		GameState.builder.slot_r_id = String(d.get("slot_r", GameState.builder.slot_r_id))
	GameState.rebuild_player_stats(true)
	return d
