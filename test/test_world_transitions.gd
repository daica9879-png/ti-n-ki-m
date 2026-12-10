extends Node
## Full Runtime Headless AAA Fusion Verification Suite:
## Verifies all 8 Interconnected Worlds, 6 ti-n-ki-m 24-bone Hero Rigs + 7 Hub NPCs + Mount,
## AssetDropRegistry, Day/Night [F9], Weather [F10], Hybrid Camera [V], Forge/Alchemy/Save!

var _passed: int = 0
var _failed: int = 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)

func _ready() -> void:
	# 1. Validate 8 interconnected zones & portal topology
	var raw := FileAccess.get_file_as_string("res://data/zones.json")
	var data: Variant = JSON.parse_string(raw)
	_assert(data is Dictionary and data.has("zones"), "zones.json parses cleanly")
	var zones: Array = data.get("zones", [])
	_assert(zones.size() == 8, "Exactly 8 interconnected worlds defined (got %d)" % zones.size())

	var by_id: Dictionary = {}
	var portals_by_zone: Dictionary = {}
	for z in zones:
		var zid := String(z["id"])
		by_id[zid] = z
		var pset: Dictionary = {}
		for p in z.get("portals", []):
			pset[String(p["id"])] = p
		portals_by_zone[zid] = pset

	for zid in by_id.keys():
		var pset: Dictionary = portals_by_zone[zid]
		for pid in pset.keys():
			var p: Dictionary = pset[pid]
			var tz := String(p.get("target_zone", ""))
			var tp := String(p.get("target_portal", ""))
			_assert(by_id.has(tz) and portals_by_zone.get(tz, {}).has(tp), "Portal valid: %s.%s -> %s.%s" % [zid, pid, tz, tp])

	# 2. Verify Fused ti-n-ki-m 24-Bone Rigs, 7 Hub NPCs, Mount & AssetDropRegistry!
	var cat := ModelCatalog.new()
	for slot in [
		&"tk_kiem_ton", &"tk_luyen_hon", &"tk_co_than", &"tk_chu_tuoc", &"tk_tuyet_vuc", &"tk_cam_che",
		&"npc_master", &"npc_blacksmith", &"npc_alchemist", &"npc_auctioneer", &"npc_banker", &"npc_stable", &"npc_merchant",
		&"mount_horse", &"market_stall",
	]:
		_assert(cat.resolve_scene(slot) != null, "Fused ti-n-ki-m GLB loads: %s" % String(slot))

	_assert(AssetDropRegistry.DROP_MAP.size() >= 30, "AssetDropRegistry exposes >= 30 AAA drop-in slots (got %d)" % AssetDropRegistry.DROP_MAP.size())

	# 3. Instantiate live MainWorld and cycle ALL 8 WORLDS!
	var main_ps: PackedScene = load("res://world/main_world.tscn")
	var main_inst := main_ps.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var wm: WorldManager = main_inst.get_node("WorldManager") as WorldManager
	var player: CharacterBody3D = main_inst.get_node("Player") as CharacterBody3D
	_assert(wm != null and player != null and wm.atmosphere != null, "WorldManager, Player & AtmosphereDirector active")

	GameState.set_realm_direct(11, 1) # Toái Niết · Đạp Thiên!
	for z in zones:
		var zid := String(z["id"])
		var ok := wm.load_zone_immediate(zid, "")
		await get_tree().process_frame
		_assert(ok and wm.current_zone_id == zid, "Loaded world cleanly: %s" % zid)
		_assert(wm.encounter_director.get_active_enemy_count() >= 6, "World '%s' spawns >= 6 live enemies" % zid)

	# 4. Verify Day/Night [F9], Weather [F10], Camera [V], Mount [H], Forge/Pill, Save/Load, Hot-Reload [O]
	_assert(wm.atmosphere.cycle_time_of_day() != "", "Day/Night cycles cleanly")
	_assert(wm.atmosphere.cycle_weather() != "", "Weather cycles cleanly")
	_assert(player.call("cycle_camera_mode") != "", "Hybrid Camera [V] cycles cleanly")
	player.call("toggle_mount")
	_assert(GameState.is_mounted, "Mount [H] summons cleanly")
	player.call("toggle_mount")
	_assert(not GameState.is_mounted, "Mount [H] dismounts cleanly")

	GameState.spirit_stones = 300
	var forged := GameState.forge_random_gear(80)
	_assert(not forged.is_empty(), "6-Rarity Gear Forge works")
	_assert(GameState.brew_cultivation_pill(50), "Alchemy Cultivation Pill works")
	_assert(SaveManager.save_game("van_tieu_tien_canh"), "SaveManager writes save cleanly")
	var loaded := SaveManager.load_game()
	_assert(String(loaded.get("zone_id", "")) == "van_tieu_tien_canh", "SaveManager restores saved zone cleanly")
	var reloaded := wm.hot_reload_aaa_models()
	_assert(reloaded >= 0, "[O] Hot-Reload AAA Drops executes cleanly")

	main_inst.queue_free()
	await get_tree().process_frame

	print("AAA FUSION 8-WORLD FULL-SYSTEM SELF-TEST: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
