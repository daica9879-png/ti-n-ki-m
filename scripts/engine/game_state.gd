extends Node
## Autoload: GameState
## Complete port of ma-kiem-luc/src/engine/game.ts (6 Sects, 12 Zones, 12 Realms, Tribulation, Endless Tower, Quests, Forge, Alchemy, Trade, MMO)

signal phase_changed(new_phase: String)
signal hud_tick
signal toast_requested(text: String, color: String)
signal chat_updated
signal quality_changed(quality: String)
signal pixelcore_mode_changed(mode: String)

var phase: String = "title"
var camera_mode: String = "3d_fp" # "3d_fp" = Isometric 45° HD-2D, "3d_iso" = Behind-shoulder 3D
var graphics_quality: String = "medium"
var pixelcore_mode: String = "pixelcore_lit" # "pixelcore_lit" = PixelCore Lit Grade, "pixelcore_hd2d" = PixelCore HD-2D Snap, "off" = Raw ACES
var char_render_mode: String = "25d_8dir" # "25d_8dir" = Codex 8-Dir Banana 2.5D, "3d_banana" = Live 24-bone Banana 3D Cel-Shaded, "25d_puppet" = 10-bone Cutout Puppet
var char_mode_dirty: bool = false
var glow_enabled: bool = true
var cam_orbit_angle: float = 0.42
var cam_pitch: float = 0.24
var cam_zoom: float = 1.0
var mouse_screen_norm: Vector2 = Vector2.ZERO

var zmap: Dictionary = {}
var player: Dictionary = {}
var enemies: Array = []
var fellows: Array = []
var projectiles: Array = []
var telegraphs: Array = []
var slashes: Array = []
var particles: Array = []
var floating_texts: Array = []
var ground_loot: Array = []
var flying_swords: Array = []
var sword_arrays: Array = []
var black_holes: Array = []
var debris: Array = []
var temp_walls: Array = []
var herb_nodes: Array = []
var ground_scars: Array = []
var sky_beams: Array = []
var shockwaves: Array = []
var summons: Array = []

var space_distortion: Dictionary = {
	"active": false, "sky_tint": "#ff2a54", "fog_tint": "#2b050f",
	"ground_pulse_color": "#ff2a54", "intensity": 0.0, "timer": 0.0, "max_timer": 2.0,
	"calligraphy_text": "", "calligraphy_sub": "", "calligraphy_color": "#ffd166",
}

var world_dirty: bool = false
var market_listings: Array = []
var time_of_day: String = "dawn"
var day_cycle_timer: float = 0.0
var tribulation: Dictionary = {"active": false, "strikes_left": 0, "total_strikes": 9, "strike_timer": 0.0, "target_realm_index": 1, "shield_used": false}
var tower: Dictionary = {"active": false, "floor": 1, "best_floor": 0, "cleared_timer": 0.0}

var chat_log: Array = []
var pending_level_choices: Array = []
var boss_active: Variant = null
var active_npc: Variant = null
var near_interactable: Variant = null

var time_elapsed: float = 0.0
var run_time: float = 0.0
var hit_stop_timer: float = 0.0
var shake_time: float = 0.0
var shake_intensity: float = 0.0
var screen_flash: Dictionary = {}
var boss_banner_timer: float = 0.0
var boss_banner_text: String = ""

var cam_x: float = 38.5
var cam_y: float = 44.5
var meta: Dictionary = {}

# Input state managed by main.gd
var input_keys: Dictionary = {}
var mouse_down_left: bool = false
var mouse_world_hit: Variant = null

var _seq_id: int = 1
var _boss_intro_shown: Dictionary = {}
var _intent_tick_timer: float = 0.7
var _pet_attack_timer: float = 1.2
var _hud_sync_accum: float = 0.0
var _save_accum: float = 0.0
var _chat_banter_timer: float = 10.0
var _camp_respawn_timer: float = 6.0
var _meditate_accum: float = 0.0
var _title_time: float = 0.0

func _uid(prefix: String) -> String:
	_seq_id += 1
	return "%s_%d" % [prefix, _seq_id]

static func normalize_angle(a: float) -> float:
	var x := fmod(a + PI, TAU)
	if x < 0.0:
		x += TAU
	return x - PI

func _ready() -> void:
	randomize()
	graphics_quality = SaveManager.load_quality()
	glow_enabled = graphics_quality != "low"
	meta = SaveManager.load_meta()

	MmoClient.status_changed.connect(_on_mmo_status)
	MmoClient.remote_chat.connect(_on_mmo_chat)
	MmoClient.system_notice.connect(_on_mmo_notice)
	MmoClient.pvp_hit_received.connect(_on_mmo_pvp_hit)
	MmoClient.coop_boss_hit.connect(_on_mmo_boss_hit)

	zmap = WorldGenerator.build_world_zone("hang_nhac_son")
	player = _create_initial_player("Vương Lâm", "kiem_ton", XianxiaData.create_default_appearance("kiem_ton"))
	market_listings = LootSystem.generate_market_listings(1)
	cam_x = float(player["x"])
	cam_y = float(player["y"])
	world_dirty = true

func _on_mmo_status(conn: bool, url: String, count: int) -> void:
	if conn:
		push_chat("HE_THONG", "Online", "✦ Đã kết nối Server MMO (%s) — Online: %d đạo hữu!" % [url, count], "#45f0a2")
	else:
		push_chat("HE_THONG", "Online", "Đã ngắt kết nối Server MMO (%s) — Chuyển sang chế độ Đơn/AI." % url, "#94a3b8")
	hud_tick.emit()

func _on_mmo_chat(sender: String, realm_idx: int, text: String) -> void:
	var r: String = XianxiaData.CULTIVATION_REALMS[clampi(realm_idx, 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]["short"]
	push_chat("THE_GIOI", "[ONLINE · %s] %s" % [r, sender], text, "#45f0a2")

func _on_mmo_notice(text: String, color: String) -> void:
	push_chat("HE_THONG", "Máy Chủ", text, color)
	toast_requested.emit(text, color)

func _on_mmo_pvp_hit(_from_id: String, from_name: String, dmg: int, element: String) -> void:
	if not bool(player.get("pvp_enabled", false)):
		return
	damage_player(float(dmg), element)
	add_floating_text(float(player["x"]), float(player["y"]), 1.3, "⚔ %s -%d" % [from_name, dmg], "#ff3864", true)

func _on_mmo_boss_hit(zone_id: String, archetype: String, dmg: int, from_name: String) -> void:
	if zone_id != str(player["zone_id"]):
		return
	for e in enemies:
		if bool(e["is_boss"]) and e["archetype"] == archetype and float(e["hp"]) > 0.0:
			e["hp"] = maxf(0.0, float(e["hp"]) - float(dmg))
			e["hit_flash"] = 0.12
			add_floating_text(float(e["x"]), float(e["y"]), 1.8, "%s -%d" % [from_name, dmg], "#45f0a2", true)
			if float(e["hp"]) <= 0.0:
				_on_enemy_killed(e)
			break

func has_saved_character() -> Variant:
	return SaveManager.load_character()

func save_character(silent: bool = true) -> void:
	meta["best_level"] = maxi(int(meta.get("best_level", 1)), int(player.get("level", 1)))
	meta["highest_realm_index"] = maxi(int(meta.get("highest_realm_index", 0)), int(player.get("realm_index", 0)))
	meta["last_played_iso"] = Time.get_datetime_string_from_system(true)
	SaveManager.save_meta(meta)
	var save_p: Dictionary = player.duplicate(true)
	save_p["ghosts"] = []
	SaveManager.save_character({
		"version": 4,
		"saved_at": Time.get_datetime_string_from_system(true),
		"player": save_p,
		"run_time": run_time,
	})
	if not silent:
		push_chat("HE_THONG", "Ngọc Giản", "Đã lưu tiến trình tu tiên thành công!", "#45f0a2")

func _create_initial_player(pname: String, sect_id: String, appearance: Dictionary) -> Dictionary:
	var starter := LootSystem.create_starter_gear(sect_id)
	var sect: Dictionary = XianxiaData.SECTS.get(sect_id, XianxiaData.SECTS["kiem_ton"])
	var quest_list: Array = []
	for q in XianxiaData.MAIN_QUESTS:
		quest_list.append({"quest_id": q["id"], "current": 0, "completed": false, "claimed": false})
	var dao_stacks := {"van_kiem_ho_than": 1} if sect_id == "kiem_ton" else {}
	var def_av: String = sect["default_avatar"]
	var def_pet: String = sect["default_pet"]
	var def_intent: String = sect["default_intent"]
	var def_art: String = sect["default_movement_art"]
	var unlocked_intents: Array = [def_intent]
	for extra_i in ["sat_luc", "cuc_canh"]:
		if not unlocked_intents.has(extra_i):
			unlocked_intents.append(extra_i)
	var owned_arts: Array = [def_art]
	if not owned_arts.has("suc_dia"):
		owned_arts.append("suc_dia")

	return {
		"name": pname.strip_edges() if pname.strip_edges() != "" else "Vương Lâm",
		"sect": sect_id,
		"appearance": appearance.duplicate(true),
		"zone_id": "hang_nhac_son",
		"x": float(zmap["spawn_x"]),
		"y": float(zmap["spawn_y"]),
		"vx": 0.0, "vy": 0.0, "yaw": -PI * 0.5, "facing_dir": "right",
		"hp": 200.0, "qi": 120.0, "xp": 0, "xp_next": 80, "level": 1, "realm_index": 0,
		"flask_charges": 3, "max_flask_charges": 3,
		"wallet": {"bac": 350, "ha_linh": 160, "trung_linh": 2, "thuong_linh": 0, "soul_shards": 4},
		"sect_contrib": 20, "kills": 0,
		"combo_step": 0, "combo_reset_timer": 0.0, "attack_timer": 0.0, "cast_anim_timer": 0.0,
		"dash_timer": 0.0, "dash_cd": 0.0, "dash_dir_x": 0.0, "dash_dir_y": -1.0,
		"invuln_timer": 0.0, "hit_flash": 0.0,
		"skill_q_cd": 0.0, "skill_e_cd": 0.0, "skill_r_cd": 0.0, "skill_vortex_cd": 0.0, "skill_wall_cd": 0.0,
		"owned_mounts": ["linh_ma"], "selected_mount": "linh_ma", "is_mounted": false, "mount_levels": {"linh_ma": 1},
		"owned_avatars": [def_av], "selected_avatar": def_av, "avatar_levels": {def_av: 1}, "avatar_active_timer": 0.0, "avatar_cd": 0.0,
		"selected_intent": def_intent, "unlocked_intents": unlocked_intents, "intent_active_timer": 0.0, "intent_cd": 0.0,
		"selected_movement_art": def_art, "owned_movement_arts": owned_arts,
		"selected_title": "hang_nhac_de_tu", "unlocked_titles": ["hang_nhac_de_tu"],
		"tian_ni_bead": {"kim": 3, "moc": 3, "thuy": 3, "hoa": 3, "tho": 3, "spring_tier": 1},
		"giant_form_timer": 0.0, "extreme_sense_charge": 0, "air_step_timer": 0.0, "air_step_duration": 0.42,
		"owned_pets": [def_pet], "active_pet": def_pet, "pet_levels": {def_pet: 1},
		"herbs": {"huyet_lien": 2, "bang_tam": 2, "loi_qua": 1, "tuyet_lien": 1},
		"tribulation_pills": 1, "perm_bonus_hp": 0, "perm_bonus_atk": 0,
		"tribulation_pending_realm": -1, "tribulation_cleared_count": 0,
		"pvp_enabled": false, "pvp_kills": 0, "tower_best_floor": 0,
		"active_weapon_index": int(sect["start_weapon_idx"]),
		"weapons": starter["weapons"], "armor": starter["armor"], "talisman": starter["talisman"],
		"inventory": [
			LootSystem.generate_gear_item(1, "weapon", "", "dia"),
			LootSystem.generate_gear_item(1, "talisman", "", "linh"),
		],
		"dao_stacks": dao_stacks,
		"anim_time": 0.0, "meditating": false, "meditate_bonus": 1,
		"auto_battle": false, "auto_aim": true, "ghosts": [],
		"quests": quest_list,
		"unlocked_zones": XianxiaData.ZONE_ORDER.duplicate(),
		"defeated_bosses": [],
	}

func start_new_character(pname: String, sect_id: String, appearance: Dictionary) -> void:
	zmap = WorldGenerator.build_world_zone("hang_nhac_son")
	player = _create_initial_player(pname, sect_id, appearance)
	var st := get_player_stats()
	player["hp"] = float(st["max_hp"])
	player["qi"] = float(st["max_qi"])
	run_time = 0.0
	chat_log.clear()
	market_listings = LootSystem.generate_market_listings(1)
	_populate_zone_entities("hang_nhac_son")
	_sync_flying_swords()
	world_dirty = true
	save_character(true)
	set_phase("playing")

	var sect: Dictionary = XianxiaData.SECTS[sect_id]
	trigger_space_distortion(sect["color"], "#12182b", 0.45, 2.4, sect["name"].to_upper(), "%s · KHAI MỞ TIÊN ĐỒ ĐẠP THIÊN" % player["name"], sect["color"])
	push_chat("HE_THONG", "Thiên Nghịch Châu", "Chào mừng [%s] nhập đạo %s! Bấm [G] bật Ý Cảnh, [Space] Thân Pháp, [T] Ý Cảnh·Danh Hiệu·Thiên Nghịch Châu, [N] 4 Đại Giới Diện (12 Map)!" % [player["name"], sect["name"]], "#ffd166")
	push_chat("THE_GIOI", "Tư Đồ Nam", "Tiểu tử %s! Hãy thử ngay bộ chiêu [Q][E][R][5] & Ý Cảnh [G], rồi sang Đằng Gia Thành huyết chiến Đằng Hóa Nguyên!" % player["name"], "#63e6ff")
	toast_requested.emit("Nhập thế tại Hằng Nhạc Tiên Sơn! Bấm [G] khai Ý Cảnh · [Q][E][R][5] thử chiêu phái!", "#ffd166")

func continue_saved_run() -> bool:
	var blob = has_saved_character()
	if blob == null:
		return false
	player = blob["player"]
	if not XianxiaData.SECTS.has(player.get("sect", "")):
		player["sect"] = "kiem_ton"
	if not XianxiaData.WORLD_ZONES.has(player.get("zone_id", "")):
		player["zone_id"] = "hang_nhac_son"
	player["ghosts"] = []
	player["meditating"] = false
	player["intent_active_timer"] = 0.0
	player["avatar_active_timer"] = 0.0
	player["giant_form_timer"] = 0.0
	player["air_step_timer"] = 0.0
	run_time = float(blob.get("run_time", 0.0))
	zmap = WorldGenerator.build_world_zone(player["zone_id"])
	if not WorldGenerator.is_walkable(zmap, float(player["x"]), float(player["y"]), 0.45):
		player["x"] = float(zmap["spawn_x"])
		player["y"] = float(zmap["spawn_y"])
	chat_log.clear()
	market_listings = LootSystem.generate_market_listings(int(player["level"]))
	_populate_zone_entities(player["zone_id"])
	_sync_flying_swords()
	world_dirty = true
	set_phase("playing")
	push_chat("HE_THONG", "Thiên Đạo", "Chào mừng [%s] quay lại %s!" % [player["name"], zmap["meta"]["name"]], "#45f0a2")
	return true

func travel_to_zone(zone_id: String) -> void:
	if not XianxiaData.WORLD_ZONES.has(zone_id):
		return
	player["zone_id"] = zone_id
	player["meditating"] = false
	zmap = WorldGenerator.build_world_zone(zone_id)
	player["x"] = float(zmap["spawn_x"])
	player["y"] = float(zmap["spawn_y"])
	player["yaw"] = -PI * 0.5
	_populate_zone_entities(zone_id)
	world_dirty = true
	save_character(true)
	AudioSynth.play_level_up()
	screen_flash = {"color": "#4de8ff", "alpha": 0.22}
	push_chat("HE_THONG", "Truyền Tống", "Đã dịch chuyển tới [%s] — %d Bãi Quái hoạt động!" % [zmap["meta"]["name"], zmap["camps"].size()], "#4de8ff")
	toast_requested.emit("Đặt chân tới %s!" % zmap["meta"]["name"], "#4de8ff")
	if phase != "playing":
		set_phase("playing")

func _populate_zone_entities(zone_id: String) -> void:
	enemies.clear()
	fellows.clear()
	projectiles.clear()
	telegraphs.clear()
	slashes.clear()
	particles.clear()
	floating_texts.clear()
	ground_loot.clear()
	sword_arrays.clear()
	black_holes.clear()
	debris.clear()
	temp_walls.clear()
	ground_scars.clear()
	sky_beams.clear()
	shockwaves.clear()
	summons.clear()
	_boss_intro_shown.clear()
	boss_active = null
	cam_x = float(player["x"])
	cam_y = float(player["y"])

	var z_order: int = int(XianxiaData.WORLD_ZONES[zone_id]["order"])
	var fellow_count: int = 6 if zone_id == "hang_nhac_son" else 3
	var picked_names: Array = XianxiaData.RANDOM_XIANXIA_NAMES.duplicate()
	picked_names.shuffle()
	for i in range(fellow_count):
		var fx: float = float(zmap["spawn_x"]) + (randf() - 0.5) * 22.0 if zone_id == "hang_nhac_son" else (18.0 + randf() * 40.0)
		var fy: float = float(zmap["spawn_y"]) + (randf() - 0.5) * 16.0 if zone_id == "hang_nhac_son" else (18.0 + randf() * 40.0)
		if not WorldGenerator.is_walkable(zmap, fx, fy, 0.7):
			fx = float(zmap["spawn_x"]) + float(i - 2) * 2.2
			fy = float(zmap["spawn_y"]) - 3.5
		var sect_id: String = XianxiaData.SECT_ORDER[(i + z_order) % XianxiaData.SECT_ORDER.size()]
		fellows.append({
			"id": _uid("fc"),
			"name": picked_names[i % picked_names.size()],
			"sect": sect_id,
			"realm_index": clampi(z_order - 1 + (i % 3), 0, XianxiaData.CULTIVATION_REALMS.size() - 1),
			"element": XianxiaData.SECTS[sect_id]["element"],
			"mount_id": "linh_ma" if i % 2 == 0 else "none",
			"x": fx, "y": fy, "vx": 0.0, "vy": 0.0, "home_x": fx, "home_y": fy,
			"state": "meditate" if i == 0 else "roam",
			"state_timer": 4.0 + randf() * 6.0, "attack_cd": 0.0, "anim_time": randf() * 5.0,
		})

	_replenish_camps()

	herb_nodes.clear()
	if not bool(zmap["meta"]["is_safe_hub"]):
		var pool: Array = []
		for hid in XianxiaData.HERB_ORDER:
			if zone_id in XianxiaData.HERBS[hid]["zones"]:
				pool.append(hid)
		if pool.is_empty():
			pool = XianxiaData.HERB_ORDER.duplicate()
		for i in range(8):
			var hx: float = 10.0 + randf() * float(int(zmap["width"]) - 20)
			var hy: float = 10.0 + randf() * float(int(zmap["height"]) - 20)
			if WorldGenerator.is_walkable(zmap, hx, hy, 0.8):
				herb_nodes.append({"id": _uid("hb"), "herb_id": pool[i % pool.size()], "x": hx, "y": hy, "respawn_timer": 0.0})

	var boss_arch: String = str(zmap["meta"].get("boss_archetype", ""))
	if boss_arch != "":
		spawn_enemy(boss_arch, float(zmap["altar_x"]), float(zmap["altar_y"]), z_order, false)

func _replenish_camps() -> void:
	for camp in zmap.get("camps", []):
		var alive_count := 0
		var has_elite_alive := false
		for e in enemies:
			if e.get("camp_id", "") == camp["id"] and float(e["hp"]) > 0.0:
				alive_count += 1
				if bool(e["is_elite"]):
					has_elite_alive = true
		var needed: int = int(camp["max_count"]) - alive_count
		if needed <= 0:
			continue
		for _i in range(needed):
			for _attempt in range(12):
				var ang := randf() * TAU
				var dist := 1.5 + randf() * float(camp["radius"])
				var ex: float = float(camp["x"]) + cos(ang) * dist
				var ey: float = float(camp["y"]) + sin(ang) * dist
				if not WorldGenerator.is_walkable(zmap, ex, ey, 0.9):
					continue
				var archs: Array = camp["archetypes"]
				var arch: String = archs[randi() % archs.size()]
				var make_elite: bool = bool(camp["has_elite"]) and not has_elite_alive
				if make_elite:
					has_elite_alive = true
				var mob := spawn_enemy(arch, ex, ey, int(camp["tier"]), make_elite)
				mob["camp_id"] = camp["id"]
				break

func spawn_enemy(archetype: String, x: float, y: float, tier: int, is_elite: bool = false) -> Dictionary:
	var def: Dictionary = XianxiaData.ENEMY_ARCHETYPES.get(archetype, XianxiaData.ENEMY_ARCHETYPES["cuong_thi"])
	var scale: float = 1.0 + float(tier - 1) * 0.28
	var elite_mult: float = 1.85 if (is_elite and not bool(def["is_boss"])) else 1.0
	var max_hp: float = round(float(def["hp"]) * scale * elite_mult)
	var atk: int = int(round(float(def["atk"]) * (1.0 + float(tier - 1) * 0.2) * (1.25 if is_elite else 1.0)))
	var enemy := {
		"id": _uid("en"), "archetype": archetype, "camp_id": "",
		"name": ("★ Tinh Anh %s" % def["name"]) if (is_elite and not bool(def["is_boss"])) else def["name"],
		"boss_title": def["boss_title"], "is_boss": bool(def["is_boss"]), "is_elite": is_elite,
		"element": def["element"], "x": x, "y": y, "vx": 0.0, "vy": 0.0, "home_x": x, "home_y": y,
		"radius": float(def["radius"]), "hp": max_hp, "max_hp": max_hp, "atk": atk,
		"speed": float(def["speed"]) * (1.08 if is_elite else 1.0),
		"attack_range": float(def["range"]), "attack_cd": float(def["attack_cd"]),
		"attack_timer": 0.6 + randf() * 0.8, "windup_timer": 0.0, "windup_duration": float(def["windup"]),
		"state": "idle", "hit_flash": 0.0, "freeze_timer": 0.0, "anim_time": randf() * 5.0,
		"xp_value": int(round(float(def["xp"]) * scale * (2.2 if is_elite else 1.0))),
		"stone_value": int(round(float(def["stones"]) * scale * (2.4 if is_elite else 1.0))),
		"bac_value": int(round(float(def["bac"]) * scale * (2.2 if is_elite else 1.0))),
		"phase": 1, "special_timer": 3.5,
	}
	enemies.append(enemy)
	return enemy

func get_active_weapon() -> Dictionary:
	return player["weapons"][int(player["active_weapon_index"])]

func get_player_stats() -> Dictionary:
	var sect: Dictionary = XianxiaData.SECTS.get(player["sect"], XianxiaData.SECTS["kiem_ton"])
	var realm: Dictionary = XianxiaData.CULTIVATION_REALMS[clampi(int(player["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]
	var weapon := get_active_weapon()
	var w_eff := LootSystem.get_effective_item_stats(weapon)
	var a_eff := LootSystem.get_effective_item_stats(player["armor"])
	var t_eff := LootSystem.get_effective_item_stats(player["talisman"])
	var is_mounted := bool(player["is_mounted"])
	var mount: Dictionary = XianxiaData.MOUNTS.get(player["selected_mount"], XianxiaData.MOUNTS["none"]) if is_mounted else XianxiaData.MOUNTS["none"]
	var mount_lv: int = maxi(1, int(player["mount_levels"].get(player["selected_mount"], 1))) if is_mounted else 1
	var av_active := float(player["avatar_active_timer"]) > 0.0
	var avatar: Dictionary = XianxiaData.DHARMA_AVATARS[player["selected_avatar"]] if av_active else {}
	var av_lv: int = maxi(1, int(player["avatar_levels"].get(player["selected_avatar"], 1)))
	var intent_active := float(player["intent_active_timer"]) > 0.0
	var intent: Dictionary = XianxiaData.INTENTS[player["selected_intent"]] if intent_active else {}
	var title: Dictionary = XianxiaData.TITLES.get(player["selected_title"], XianxiaData.TITLES["hang_nhac_de_tu"])
	var giant_pct: int = 70 if float(player["giant_form_timer"]) > 0.0 else 0

	var active_pet: String = str(player["active_pet"])
	var pet_lv: int = maxi(1, int(player["pet_levels"].get(active_pet, 1))) if active_pet != "none" else 1
	var pet_atk_pct: int = (18 if active_pet == "hoa_phuong_pet" else (14 if active_pet == "co_tinh_pet" else (12 if active_pet == "kiem_linh" else (10 if active_pet == "hon_anh_pet" else 0)))) + ((pet_lv - 1) * 3 if active_pet != "none" else 0)
	var pet_hp: int = (50 if active_pet == "co_tinh_pet" else 0) + ((pet_lv - 1) * 18 if active_pet != "none" else 0)
	var pet_ls: int = (6 + (pet_lv - 1) / 2) if active_pet == "hon_anh_pet" else 0
	var pet_crit: int = (16 if active_pet == "loi_long_pet" else 0) + ((pet_lv - 1) * 2 if active_pet != "none" else 0)
	var bead_bonus: int = (int(player["tian_ni_bead"].get("spring_tier", 1)) - 1) * 14
	var mount_hp: int = (int(mount["hp_bonus"]) + (mount_lv - 1) * 35) if is_mounted else 0
	var mount_atk: int = ((mount_lv - 1) * 5) if is_mounted else 0
	var mount_spd: int = (int(mount["speed_bonus_pct"]) + (mount_lv - 1) * 6) if is_mounted else 0
	var av_atk_pct: int = (int(avatar["atk_bonus_pct"]) + (av_lv - 1) * 10) if av_active else 0

	var lv: int = int(player["level"])
	var max_hp: int = 160 + int(sect["bonus_hp"]) + mount_hp + pet_hp + int(title["bonus_hp"]) + bead_bonus * 3 + int(player["perm_bonus_hp"]) + (lv - 1) * 18 + int(realm["hp_bonus"]) + int(a_eff["hp"]) + int(t_eff["hp"])
	var max_qi: int = 120 + int(sect["bonus_qi"]) + (lv - 1) * 6
	var pct_sum: float = float(int(sect["bonus_atk_pct"]) + pet_atk_pct + giant_pct + av_atk_pct + (int(intent["atk_bonus_pct"]) if intent_active else 0))
	var atk: int = int(round((18.0 + float(mount_atk + int(title["bonus_atk"]) + bead_bonus + int(player["perm_bonus_atk"])) + float(lv - 1) * 4.0 + float(int(realm["atk_bonus"]) + int(w_eff["atk"]) + int(t_eff["atk"]))) * (1.0 + pct_sum / 100.0)))
	var def_val: int = 4 + int(sect["bonus_def"]) + int(a_eff["def"]) + int(t_eff["def"]) + (18 if float(player["giant_form_timer"]) > 0.0 else 0) + ((mount_lv - 1) * 2 if is_mounted else 0)
	var crit_chance: int = 12 + int(sect["bonus_crit"]) + pet_crit + int(title["bonus_crit"]) + (25 if (intent_active and intent["id"] == "cuc_canh") else 0)
	var crit_mult: int = 165
	var lifesteal: int = 2 + int(sect["bonus_lifesteal"]) + pet_ls + (12 if (av_active and avatar["id"] == "tu_la") else 0)
	var attack_speed: int = 100
	var move_speed: float = 9.4 * (1.0 + float(mount_spd) / 100.0)
	var element_bonus: int = 0

	for gear in [weapon, player["armor"], player["talisman"]]:
		for af in gear.get("affixes", []):
			var val: int = int(af["value"])
			match af["stat"]:
				"atk": atk += val
				"crit_chance": crit_chance += val
				"crit_mult": crit_mult += val
				"lifesteal": lifesteal += val
				"attack_speed": attack_speed += val
				"max_hp": max_hp += val
				"max_qi": max_qi += val
				"move_speed": move_speed *= 1.0 + float(val) / 100.0
				"element_dmg": element_bonus += val
				"armor": def_val += val

	var s: Dictionary = player["dao_stacks"]
	var st_pk: int = int(s.get("phan_thien_kiem_y", 0))
	if st_pk > 0:
		atk = int(round(float(atk) * (1.0 + float(st_pk) * 0.22)))
		element_bonus += st_pk * 35
	var st_hb: int = int(s.get("han_bang_linh_giap", 0))
	if st_hb > 0:
		def_val += st_hb * 12
	var st_hm: int = int(s.get("huyet_ma_tam_phap", 0))
	if st_hm > 0:
		lifesteal += st_hm * 7
		max_hp += st_hm * 65
	var st_ll: int = int(s.get("loi_linh_the", 0))
	if st_ll > 0:
		crit_chance += st_ll * 10
	var st_cc: int = int(s.get("cuu_chuyen_kim_than", 0))
	if st_cc > 0:
		max_hp += st_cc * 100
		def_val += st_cc * 12
	var st_tl: int = int(s.get("thai_co_linh_hai", 0))
	if st_tl > 0:
		max_qi += st_tl * 55

	return {
		"max_hp": max_hp, "max_qi": max_qi, "atk": atk, "def": def_val,
		"crit_chance": mini(88, crit_chance), "crit_mult": crit_mult,
		"lifesteal": mini(50, lifesteal), "attack_speed": mini(260, attack_speed),
		"move_speed": minf(22.0, move_speed), "element_bonus": element_bonus,
	}

func set_phase(next: String) -> void:
	phase = next
	phase_changed.emit(next)

func toggle_camera_mode() -> void:
	camera_mode = "3d_iso" if camera_mode == "3d_fp" else "3d_fp"
	toast_requested.emit(
		"Camera Iso 3D Bám Chuột — Tự lia theo trỏ chuột · Đưa mép / kéo chuột phải xoay 360°!" if camera_mode == "3d_fp" else "Camera Sau Vai 360° Bám Chuột — Di chuột tự xoay (giữ [Alt] để hiện trỏ bấm UI)!",
		"#4de8ff"
	)
	hud_tick.emit()

func set_graphics_quality(q: String) -> void:
	graphics_quality = q
	glow_enabled = q != "low"
	SaveManager.save_quality(q)
	quality_changed.emit(q)
	toast_requested.emit("Đồ họa: %s" % ("MƯỢT (Máy Nhẹ)" if q == "low" else ("CÂN BẰNG" if q == "medium" else "CỰC ĐẸP HD-2D Ultra")), "#4de8ff")
	hud_tick.emit()

func set_char_render_mode(mode: String) -> void:
	if not (mode in ["25d_8dir", "3d_banana", "25d_puppet"]):
		return
	char_render_mode = mode
	char_mode_dirty = true
	var labels := {
		"25d_8dir": "2.5D 8-Hướng Codex × Nano Banana (Siêu mượt 8 góc quay!)",
		"3d_banana": "3D Banana Cel-Shaded 24 Xương (Xoay 360° + Viền Mực Anime!)",
		"25d_puppet": "2.5D Ultra Puppet 10 Xương (Cutout Nano Banana Full-Body!)",
	}
	toast_requested.emit("Nhân vật & NPC: %s" % labels[mode], "#45f0a2")
	hud_tick.emit()

func set_pixelcore_mode(mode: String) -> void:
	if not (mode in ["pixelcore_lit", "pixelcore_hd2d", "off"]):
		return
	pixelcore_mode = mode
	pixelcore_mode_changed.emit(mode)
	var labels := {
		"pixelcore_lit": "PixelCore Tiên Cảnh Lit (Tương phản Sáng-Tối + Khí Vận Đậm Nét)",
		"pixelcore_hd2d": "PixelCore HD-2D Retro (Lưới Pixel Nguyên + Bayer4 Palette Snap)",
		"off": "Godot ACES Nguyên Bản (Tắt hậu kỳ PixelCore)",
	}
	toast_requested.emit("🎨 PixelCore Engine [F5]: %s" % labels[mode], "#ffd166")
	hud_tick.emit()

func cycle_pixelcore_mode() -> void:
	var order := ["pixelcore_lit", "pixelcore_hd2d", "off"]
	set_pixelcore_mode(order[(order.find(pixelcore_mode) + 1) % order.size()])

func cycle_time_of_day() -> void:
	var order := ["dawn", "day", "sunset", "night", "blood_moon"]
	var labels := {"dawn": "Bình Minh", "day": "Nhật Trung", "sunset": "Hoàng Hôn", "night": "Nguyệt Dạ", "blood_moon": "☠ HUYẾT NGUYỆT (+50% Rớt Đồ!)"}
	time_of_day = order[(order.find(time_of_day) + 1) % order.size()]
	toast_requested.emit("Thời khắc thiên địa: %s" % labels[time_of_day], "#ff3864" if time_of_day == "blood_moon" else "#ffd166")
	hud_tick.emit()

# =========================================================================
# MOUNTS, PETS, AVATARS, CURRENCY, MARKET, ALCHEMY, DAO, FORGE, INVENTORY
# =========================================================================
func toggle_mount() -> void:
	if player["selected_mount"] == "none" or not player["owned_mounts"].has(player["selected_mount"]):
		set_phase("mounts")
		return
	player["is_mounted"] = not bool(player["is_mounted"])
	player["meditating"] = false
	var m: Dictionary = XianxiaData.MOUNTS[player["selected_mount"]]
	AudioSynth.play_dash()
	spawn_burst_3d(float(player["x"]), float(player["y"]), 0.7, m["color"], 14)
	if bool(player["is_mounted"]):
		advance_quest("use_mount", 1)
		toast_requested.emit("Triệu hồi Tọa Kỵ [%s] (+%d%% Tốc Chạy)!" % [m["name"], int(m["speed_bonus_pct"])], m["color"])
	else:
		toast_requested.emit("Thu hồi Tọa Kỵ [%s]." % m["name"], "#9fb4c7")
	hud_tick.emit()

func select_or_buy_mount(mount_id: String) -> void:
	var m: Dictionary = XianxiaData.MOUNTS.get(mount_id, {})
	if m.is_empty() or mount_id == "none":
		return
	if player["owned_mounts"].has(mount_id):
		player["selected_mount"] = mount_id
		player["is_mounted"] = true
		advance_quest("use_mount", 1)
		AudioSynth.play_weapon_swap()
		toast_requested.emit("Đã cưỡi Tọa Kỵ [%s]!" % m["name"], m["color"])
		save_character(true)
		hud_tick.emit()
		return
	var w: Dictionary = player["wallet"]
	if int(w["ha_linh"]) < int(m["cost_ha_linh"]) or int(w["trung_linh"]) < int(m["cost_trung_linh"]) or int(w["thuong_linh"]) < int(m["cost_thuong_linh"]):
		toast_requested.emit("Không đủ Linh Thạch! Hãy vào Ngân Trang [K] quy đổi!", "#ff5a7a")
		return
	w["ha_linh"] = int(w["ha_linh"]) - int(m["cost_ha_linh"])
	w["trung_linh"] = int(w["trung_linh"]) - int(m["cost_trung_linh"])
	w["thuong_linh"] = int(w["thuong_linh"]) - int(m["cost_thuong_linh"])
	player["owned_mounts"].append(mount_id)
	player["mount_levels"][mount_id] = 1
	player["selected_mount"] = mount_id
	player["is_mounted"] = true
	advance_quest("use_mount", 1)
	AudioSynth.play_level_up()
	push_chat("HE_THONG", "Tọa Kỵ Các", "✦ Đạo hữu [%s] đã thu phục Tọa Kỵ [%s]!" % [player["name"], m["name"]], m["color"])
	toast_requested.emit("Thu phục thành công [%s]!" % m["name"], m["color"])
	save_character(true)
	hud_tick.emit()

func get_mount_upgrade_cost(mount_id: String) -> Dictionary:
	var lv: int = maxi(1, int(player["mount_levels"].get(mount_id, 1)))
	return {"lv": lv, "ha_linh": 65 + lv * 45, "souls": 1 + lv / 2}

func upgrade_mount(mount_id: String) -> void:
	if not player["owned_mounts"].has(mount_id): return
	var c := get_mount_upgrade_cost(mount_id)
	if int(c["lv"]) >= 10:
		toast_requested.emit("Tọa Kỵ đã đạt đỉnh phong Bậc 10!", "#ffd166"); return
	var w: Dictionary = player["wallet"]
	if int(w["ha_linh"]) < int(c["ha_linh"]) or int(w["soul_shards"]) < int(c["souls"]):
		toast_requested.emit("Tiến giai cần ◆%d Hạ Linh & ◈%d Hồn Phách!" % [c["ha_linh"], c["souls"]], "#ff5a7a"); return
	w["ha_linh"] -= int(c["ha_linh"])
	w["soul_shards"] -= int(c["souls"])
	player["mount_levels"][mount_id] = int(c["lv"]) + 1
	player["selected_mount"] = mount_id
	player["is_mounted"] = true
	var m: Dictionary = XianxiaData.MOUNTS[mount_id]
	spawn_sky_beam(float(player["x"]), float(player["y"]), 1.6, 20.0, m["color"], "#ffffff", "pillar", 1.0)
	spawn_shockwave(float(player["x"]), float(player["y"]), 8.0, m["color"], 0.55)
	AudioSynth.play_level_up()
	toast_requested.emit("🐎 Tiến giai [%s] lên Bậc %d!" % [m["name"], int(c["lv"]) + 1], m["color"])
	save_character(true); hud_tick.emit()

func activate_dharma_avatar() -> void:
	if float(player["avatar_active_timer"]) > 0.0: return
	if float(player["avatar_cd"]) > 0.0:
		toast_requested.emit("Pháp Thân đang hồi chiêu (%.1fs)!" % float(player["avatar_cd"]), "#ff7b89"); return
	var av: Dictionary = XianxiaData.DHARMA_AVATARS[player["selected_avatar"]]
	var av_lv: int = maxi(1, int(player["avatar_levels"].get(player["selected_avatar"], 1)))
	var cd_scale: float = maxf(0.5, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.14)
	var dur: float = float(av["duration_sec"]) + float(av_lv - 1) * 1.2
	player["avatar_active_timer"] = dur
	player["avatar_cd"] = float(av["cooldown_sec"]) * cd_scale
	player["meditating"] = false
	player["cast_anim_timer"] = 0.45
	advance_quest("use_avatar", 1)
	AudioSynth.play_boss_roar(); AudioSynth.play_level_up()
	add_shake(0.42, 6.0)
	screen_flash = {"color": av["color"], "alpha": 0.3}
	spawn_sky_beam(float(player["x"]), float(player["y"]), 2.2, 26.0, av["color"], "#ffffff", "pillar", 1.2)
	spawn_shockwave(float(player["x"]), float(player["y"]), 11.0, av["color"], 0.65)
	spawn_burst_3d(float(player["x"]), float(player["y"]), 1.5, av["color"], 22)
	push_chat("CHIEN_BAO", "Pháp Thân", "⚡ [%s] hiển hóa %s (Bậc %d)!" % [player["name"], av["name"], av_lv], av["color"])
	toast_requested.emit("⚡ KHAI MỞ %s BẬC %d (%.0fs)!" % [av["name"].to_upper(), av_lv, dur], av["color"])
	hud_tick.emit()

func select_or_unlock_avatar(avatar_id: String) -> void:
	var av: Dictionary = XianxiaData.DHARMA_AVATARS.get(avatar_id, {})
	if av.is_empty(): return
	if player["owned_avatars"].has(avatar_id):
		player["selected_avatar"] = avatar_id
		AudioSynth.play_weapon_swap()
		toast_requested.emit("Đã chọn Pháp Thân [%s] — Bấm [Y] hiển hóa!" % av["name"], av["color"])
		save_character(true); hud_tick.emit(); return
	var w: Dictionary = player["wallet"]
	if int(w["trung_linh"]) < int(av["unlock_cost_trung_linh"]):
		toast_requested.emit("Cần %d Trung Phẩm Linh Thạch!" % int(av["unlock_cost_trung_linh"]), "#ff5a7a"); return
	w["trung_linh"] -= int(av["unlock_cost_trung_linh"])
	player["owned_avatars"].append(avatar_id)
	player["avatar_levels"][avatar_id] = 1
	player["selected_avatar"] = avatar_id
	AudioSynth.play_level_up()
	toast_requested.emit("Lĩnh ngộ thành công Pháp Thân [%s]!" % av["name"], av["color"])
	save_character(true); hud_tick.emit()

func get_avatar_upgrade_cost(avatar_id: String) -> Dictionary:
	var lv: int = maxi(1, int(player["avatar_levels"].get(avatar_id, 1)))
	return {"lv": lv, "ha_linh": 90 + lv * 60, "souls": 2 + lv / 2}

func upgrade_avatar(avatar_id: String) -> void:
	if not player["owned_avatars"].has(avatar_id): return
	var c := get_avatar_upgrade_cost(avatar_id)
	if int(c["lv"]) >= 10: toast_requested.emit("Pháp Tướng đã đạt Cực Cảnh Bậc 10!", "#ffd166"); return
	var w: Dictionary = player["wallet"]
	if int(w["ha_linh"]) < int(c["ha_linh"]) or int(w["soul_shards"]) < int(c["souls"]):
		toast_requested.emit("Thăng bậc cần ◆%d Hạ Linh & ◈%d Hồn Phách!" % [c["ha_linh"], c["souls"]], "#ff5a7a"); return
	w["ha_linh"] -= int(c["ha_linh"]); w["soul_shards"] -= int(c["souls"])
	player["avatar_levels"][avatar_id] = int(c["lv"]) + 1
	player["selected_avatar"] = avatar_id
	var av: Dictionary = XianxiaData.DHARMA_AVATARS[avatar_id]
	AudioSynth.play_level_up()
	toast_requested.emit("⚡ Luyện thành [%s] Bậc %d!" % [av["name"], int(c["lv"]) + 1], av["color"])
	save_character(true); hud_tick.emit()

func select_or_buy_pet(pet_id: String) -> void:
	var pet: Dictionary = XianxiaData.PETS.get(pet_id, {})
	if pet.is_empty() or pet_id == "none":
		player["active_pet"] = "none"; hud_tick.emit(); return
	if player["owned_pets"].has(pet_id):
		player["active_pet"] = pet_id
		AudioSynth.play_pickup(true)
		toast_requested.emit("Xuất chiến Linh Thú [%s]!" % pet["name"], pet["color"])
		save_character(true); hud_tick.emit(); return
	var w: Dictionary = player["wallet"]
	if int(w["ha_linh"]) < int(pet["cost_ha_linh"]) or int(w["trung_linh"]) < int(pet["cost_trung_linh"]):
		toast_requested.emit("Không đủ Linh Thạch thu phục Linh Thú!", "#ff5a7a"); return
	w["ha_linh"] -= int(pet["cost_ha_linh"]); w["trung_linh"] -= int(pet["cost_trung_linh"])
	player["owned_pets"].append(pet_id)
	player["pet_levels"][pet_id] = 1
	player["active_pet"] = pet_id
	AudioSynth.play_level_up()
	toast_requested.emit("Thu phục Linh Thú [%s] thành công!" % pet["name"], pet["color"])
	save_character(true); hud_tick.emit()

func get_pet_upgrade_cost(pet_id: String) -> Dictionary:
	var lv: int = maxi(1, int(player["pet_levels"].get(pet_id, 1)))
	return {"lv": lv, "ha_linh": 55 + lv * 40, "souls": 1 + lv / 3}

func upgrade_pet(pet_id: String) -> void:
	if not player["owned_pets"].has(pet_id) or pet_id == "none": return
	var c := get_pet_upgrade_cost(pet_id)
	if int(c["lv"]) >= 10: toast_requested.emit("Linh Thú đã đạt Bậc 10!", "#ffd166"); return
	var w: Dictionary = player["wallet"]
	if int(w["ha_linh"]) < int(c["ha_linh"]) or int(w["soul_shards"]) < int(c["souls"]):
		toast_requested.emit("Tiến hóa cần ◆%d Hạ Linh & ◈%d Hồn Phách!" % [c["ha_linh"], c["souls"]], "#ff5a7a"); return
	w["ha_linh"] -= int(c["ha_linh"]); w["soul_shards"] -= int(c["souls"])
	player["pet_levels"][pet_id] = int(c["lv"]) + 1
	player["active_pet"] = pet_id
	AudioSynth.play_level_up()
	toast_requested.emit("🐉 Tiến hóa [%s] lên Bậc %d!" % [XianxiaData.PETS[pet_id]["name"], int(c["lv"]) + 1], XianxiaData.PETS[pet_id]["color"])
	save_character(true); hud_tick.emit()

func exchange_currency(direction: String) -> void:
	var w: Dictionary = player["wallet"]
	match direction:
		"bac_to_ha":
			if int(w["bac"]) < 100: toast_requested.emit("Cần tối thiểu 100 Bạc!", "#ff5a7a"); return
			w["bac"] -= 100; w["ha_linh"] += 10
		"ha_to_bac":
			if int(w["ha_linh"]) < 10: toast_requested.emit("Cần tối thiểu 10 Hạ Linh!", "#ff5a7a"); return
			w["ha_linh"] -= 10; w["bac"] += 100
		"ha_to_trung":
			if int(w["ha_linh"]) < 100: toast_requested.emit("Cần tối thiểu 100 Hạ Linh!", "#ff5a7a"); return
			w["ha_linh"] -= 100; w["trung_linh"] += 1
		"trung_to_ha":
			if int(w["trung_linh"]) < 1: toast_requested.emit("Cần tối thiểu 1 Trung Linh!", "#ff5a7a"); return
			w["trung_linh"] -= 1; w["ha_linh"] += 100
		"trung_to_thuong":
			if int(w["trung_linh"]) < 100: toast_requested.emit("Cần tối thiểu 100 Trung Linh!", "#ff5a7a"); return
			w["trung_linh"] -= 100; w["thuong_linh"] += 1
		"thuong_to_trung":
			if int(w["thuong_linh"]) < 1: toast_requested.emit("Cần tối thiểu 1 Thượng Linh!", "#ff5a7a"); return
			w["thuong_linh"] -= 1; w["trung_linh"] += 100
	AudioSynth.play_pickup(true); save_character(true)
	toast_requested.emit("Quy đổi tiền tệ tại Ngân Trang thành công!", "#45f0a2")
	hud_tick.emit()

func buy_market_listing(listing_id: String) -> void:
	var idx := -1
	for i in range(market_listings.size()):
		if market_listings[i]["id"] == listing_id:
			idx = i; break
	if idx == -1: return
	var listing: Dictionary = market_listings[idx]
	var w: Dictionary = player["wallet"]
	var need_ha: int = int(listing["price_trung_linh"]) * 100 + int(listing["price_ha_linh"])
	var total_ha: int = int(w["ha_linh"]) + int(w["trung_linh"]) * 100 + int(w["thuong_linh"]) * 10000
	if total_ha < need_ha:
		toast_requested.emit("Không đủ Linh Thạch!", "#ff5a7a"); return
	var rem := need_ha
	var t1 := mini(int(w["ha_linh"]), rem); w["ha_linh"] -= t1; rem -= t1
	while rem > 0 and int(w["trung_linh"]) > 0:
		w["trung_linh"] -= 1; w["ha_linh"] += 100
		var t2 := mini(int(w["ha_linh"]), rem); w["ha_linh"] -= t2; rem -= t2
	while rem > 0 and int(w["thuong_linh"]) > 0:
		w["thuong_linh"] -= 1; w["trung_linh"] += 100
		while rem > 0 and int(w["trung_linh"]) > 0:
			w["trung_linh"] -= 1; w["ha_linh"] += 100
			var t3 := mini(int(w["ha_linh"]), rem); w["ha_linh"] -= t3; rem -= t3
	market_listings.remove_at(idx)
	player["inventory"].push_front(listing["item"])
	advance_quest("trade_market", 1)
	AudioSynth.play_level_up()
	var rcol: String = XianxiaData.RARITY_META[listing["item"]["rarity"]]["color"]
	push_chat("GIAO_DICH", "Vạn Bảo Hành", "[%s] đã mua [%s] từ %s!" % [player["name"], listing["item"]["name"], listing["seller_name"]], rcol)
	toast_requested.emit("Giao dịch thành công! Đã nhận [%s]!" % listing["item"]["name"], rcol)
	save_character(true); hud_tick.emit()

func sell_item_to_market(item_id: String) -> void:
	for i in range(player["inventory"].size()):
		if player["inventory"][i]["id"] == item_id:
			var item: Dictionary = player["inventory"][i]
			player["inventory"].remove_at(i)
			var mult: float = float(XianxiaData.RARITY_META[item["rarity"]]["mult"])
			var ha_gain: int = int(round((32.0 + float(item["level"]) * 12.0 + float(item["upgrade_level"]) * 18.0) * mult))
			var bac_gain: int = ha_gain * 3
			player["wallet"]["ha_linh"] += ha_gain
			player["wallet"]["bac"] += bac_gain
			AudioSynth.play_pickup(true)
			toast_requested.emit("Đã bán [%s] → +%d Hạ Linh, +%d Bạc!" % [item["name"], ha_gain, bac_gain], "#ffd166")
			save_character(true); hud_tick.emit()
			return

func refresh_market() -> void:
	if int(player["wallet"]["bac"]) < 50:
		toast_requested.emit("Làm mới Chợ cần 50 Bạc!", "#ff5a7a"); return
	player["wallet"]["bac"] -= 50
	market_listings = LootSystem.generate_market_listings(int(player["level"]))
	AudioSynth.play_pickup(false)
	toast_requested.emit("Đã làm mới danh sách Chợ Cửu Châu!", "#4de8ff")
	hud_tick.emit()

func claim_sect_salary() -> void:
	player["wallet"]["bac"] += 180
	player["wallet"]["ha_linh"] += 35
	player["sect_contrib"] += 30
	AudioSynth.play_pickup(true)
	toast_requested.emit("Nhận bổng lộc Tông Môn: +180 Bạc, +35 Hạ Linh, +30 Cống Hiến!", "#ffd166")
	save_character(true); hud_tick.emit()

func toggle_meditate() -> void:
	player["meditating"] = not bool(player["meditating"])
	if bool(player["meditating"]):
		player["auto_battle"] = false
		player["is_mounted"] = false
		AudioSynth.play_pickup(true)
		toast_requested.emit("Bắt đầu Tọa Thiền Tụ Linh — Hồi phục nhanh & hấp thụ Tu Vi!", "#45f0a2")
	else:
		toast_requested.emit("Thu công kết thúc Tọa Thiền.", "#9fb4c7")
	hud_tick.emit()

func brew_alchemy(recipe_id: String) -> void:
	var rec: Dictionary = {}
	for r in XianxiaData.ALCHEMY_RECIPES:
		if r["id"] == recipe_id:
			rec = r; break
	if rec.is_empty(): return
	if int(player["wallet"]["bac"]) < int(rec["cost_bac"]):
		toast_requested.emit("Cần %d Bạc phí nhóm lò!" % int(rec["cost_bac"]), "#ff5a7a"); return
	for hk in rec["ingredients"].keys():
		if int(player["herbs"].get(hk, 0)) < int(rec["ingredients"][hk]):
			toast_requested.emit("Thiếu %s (cần %d)!" % [XianxiaData.HERBS[hk]["name"], int(rec["ingredients"][hk])], "#ff5a7a"); return
	player["wallet"]["bac"] -= int(rec["cost_bac"])
	for hk in rec["ingredients"].keys():
		player["herbs"][hk] = int(player["herbs"][hk]) - int(rec["ingredients"][hk])
	match rec["effect_kind"]:
		"perm_hp":
			player["perm_bonus_hp"] += int(rec["effect_value"])
			player["hp"] = float(player["hp"]) + float(rec["effect_value"])
		"perm_atk":
			player["perm_bonus_atk"] += int(rec["effect_value"])
		"trib_pill":
			player["tribulation_pills"] += int(rec["effect_value"])
		_:
			grant_xp(int(rec["effect_value"]))
	AudioSynth.play_level_up()
	toast_requested.emit("Luyện thành [%s]!" % rec["name"], rec["color"])
	save_character(true); hud_tick.emit()

func start_tribulation() -> void:
	if bool(tribulation["active"]): return
	var pending: int = int(player["tribulation_pending_realm"])
	var target_idx: int = pending if pending >= 0 else mini(XianxiaData.CULTIVATION_REALMS.size() - 1, int(player["realm_index"]) + 1)
	var use_shield := int(player["tribulation_pills"]) > 0
	if use_shield:
		player["tribulation_pills"] -= 1
	tribulation = {"active": true, "strikes_left": 9, "total_strikes": 9, "strike_timer": 1.1, "target_realm_index": target_idx, "shield_used": use_shield}
	AudioSynth.play_thunder_strike()
	add_shake(0.45, 6.0)
	push_chat("HE_THONG", "Thiên Kiếp", "⚡ [%s] dẫn động Cửu Trọng Thiên Lôi Độ Kiếp (%s)!" % [player["name"], XianxiaData.CULTIVATION_REALMS[target_idx]["name"]], "#e2b6ff")
	toast_requested.emit("⚡ THIÊN KIẾP GIÁNG LÂM! Né tránh 9 đạo Thiên Lôi để Đột Phá!", "#e2b6ff")
	if phase != "playing": set_phase("playing")

func trigger_space_distortion(sky_tint: String, fog_tint: String, intensity: float, duration_sec: float, callig_text: String = "", callig_sub: String = "", callig_col: String = "#ffd166") -> void:
	space_distortion = {
		"active": true, "sky_tint": sky_tint, "fog_tint": fog_tint, "ground_pulse_color": sky_tint,
		"intensity": intensity, "timer": duration_sec, "max_timer": duration_sec,
		"calligraphy_text": callig_text, "calligraphy_sub": callig_sub, "calligraphy_color": callig_col,
	}

func spawn_ground_scar(x: float, y: float, radius: float, kind: String, color: String, duration: float = 6.5) -> void:
	ground_scars.append({"id": _uid("sc"), "x": x, "y": y, "radius": radius, "kind": kind, "color": color, "timer": duration, "max_timer": duration, "rotation": randf() * TAU})
	if ground_scars.size() > 20: ground_scars.pop_front()

func spawn_sky_beam(x: float, y: float, radius: float, height: float, color: String, core_color: String, kind: String, duration: float = 0.85, target_x: float = NAN, target_y: float = NAN) -> void:
	sky_beams.append({"id": _uid("bm"), "x": x, "y": y, "radius": radius, "height": height, "color": color, "core_color": core_color, "kind": kind, "timer": duration, "max_timer": duration, "target_x": target_x, "target_y": target_y})
	if sky_beams.size() > 26: sky_beams.pop_front()

func spawn_shockwave(x: float, y: float, max_radius: float, color: String, duration: float = 0.52) -> void:
	shockwaves.append({"id": _uid("sw"), "x": x, "y": y, "max_radius": max_radius, "color": color, "timer": duration, "max_timer": duration})
	if shockwaves.size() > 18: shockwaves.pop_front()

func activate_dao_intent() -> void:
	if float(player["intent_active_timer"]) > 0.0: return
	if float(player["intent_cd"]) > 0.0:
		toast_requested.emit("Ý Cảnh đang hồi phục (%.1fs)!" % float(player["intent_cd"]), "#ff7b89"); return
	var intent: Dictionary = XianxiaData.INTENTS.get(player["selected_intent"], XianxiaData.INTENTS["sat_luc"])
	var cd_scale: float = maxf(0.5, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.14)
	player["intent_active_timer"] = float(intent["duration_sec"])
	player["intent_cd"] = float(intent["cooldown_sec"]) * cd_scale
	player["cast_anim_timer"] = 0.5
	player["meditating"] = false
	_intent_tick_timer = 0.4
	advance_quest("use_intent", 1)
	trigger_space_distortion(intent["color"], intent["fog_tint"], 0.82, 2.8, intent["calligraphy"], "BẦU TRỜI & KHÔNG GIAN BIẾN SẮC · +%d%% ATK (%.0fs)" % [int(intent["atk_bonus_pct"]), float(intent["duration_sec"])], intent["color"])
	spawn_sky_beam(float(player["x"]), float(player["y"]), 2.6, 26.0, intent["color"], "#ffffff", "pillar", 1.4)
	spawn_shockwave(float(player["x"]), float(player["y"]), 13.0, intent["color"], 0.72)
	spawn_ground_scar(float(player["x"]), float(player["y"]), 9.5, "rune_array", intent["color"], float(intent["duration_sec"]))
	AudioSynth.play_boss_roar(); AudioSynth.play_thunder_strike()
	add_shake(0.45, 7.0)
	screen_flash = {"color": intent["color"], "alpha": 0.34}
	push_chat("CHIEN_BAO", "Ý Cảnh", "✦ [%s] giải phóng 【%s】 — Thiên địa biến sắc!" % [player["name"], intent["name"].to_upper()], intent["color"])
	hud_tick.emit()

func select_intent(intent_id: String) -> void:
	var def: Dictionary = XianxiaData.INTENTS.get(intent_id, {})
	if def.is_empty(): return
	if not player["unlocked_intents"].has(intent_id): player["unlocked_intents"].append(intent_id)
	player["selected_intent"] = intent_id
	AudioSynth.play_weapon_swap()
	toast_requested.emit("Đã chuyển sang 【%s】 — Bấm [G] khai mở!" % def["name"], def["color"])
	save_character(true); hud_tick.emit()

func select_or_buy_movement_art(art_id: String) -> void:
	var def: Dictionary = XianxiaData.MOVEMENT_ARTS.get(art_id, {})
	if def.is_empty(): return
	if player["owned_movement_arts"].has(art_id):
		player["selected_movement_art"] = art_id
		AudioSynth.play_weapon_swap()
		toast_requested.emit("Đổi Thân Pháp [Space] → %s!" % def["name"], def["color"])
		save_character(true); hud_tick.emit(); return
	if int(player["wallet"]["ha_linh"]) < int(def["cost_ha_linh"]):
		toast_requested.emit("Cần %d Hạ Linh để lĩnh ngộ %s!" % [int(def["cost_ha_linh"]), def["name"]], "#ff5a7a"); return
	player["wallet"]["ha_linh"] -= int(def["cost_ha_linh"])
	player["owned_movement_arts"].append(art_id)
	player["selected_movement_art"] = art_id
	AudioSynth.play_level_up()
	toast_requested.emit("Lĩnh ngộ thành công Thân Pháp 【%s】!" % def["name"], def["color"])
	save_character(true); hud_tick.emit()

func select_title(title_id: String) -> void:
	if not player["unlocked_titles"].has(title_id):
		toast_requested.emit("Chưa mở khóa: %s" % XianxiaData.TITLES[title_id]["requirement_text"], "#ff7b89"); return
	player["selected_title"] = title_id
	AudioSynth.play_pickup(true)
	toast_requested.emit("Đã đeo Danh Hiệu « %s »!" % XianxiaData.TITLES[title_id]["name"], XianxiaData.TITLES[title_id]["color"])
	save_character(true); hud_tick.emit()

func upgrade_tian_ni_spring() -> void:
	var b: Dictionary = player["tian_ni_bead"]
	var need: int = 3 + int(b["spring_tier"]) * 2
	for k in ["kim", "moc", "thuy", "hoa", "tho"]:
		if int(b[k]) < need:
			toast_requested.emit("Cần đủ %d tinh hoa mỗi hành (Kim·Mộc·Thủy·Hỏa·Thổ)!" % need, "#ff7b89"); return
	for k in ["kim", "moc", "thuy", "hoa", "tho"]:
		b[k] = int(b[k]) - need
	b["spring_tier"] = int(b["spring_tier"]) + 1
	player["perm_bonus_hp"] += 45
	player["perm_bonus_atk"] += 14
	spawn_sky_beam(float(player["x"]), float(player["y"]), 1.8, 22.0, "#63e6ff", "#ffd166", "pillar", 1.2)
	spawn_shockwave(float(player["x"]), float(player["y"]), 9.0, "#63e6ff", 0.6)
	AudioSynth.play_level_up()
	_check_and_unlock_titles()
	toast_requested.emit("❖ Thiên Nghịch Châu Linh Tuyền thăng Cấp %d! (+%d%% Tu Vi, +14 ATK, +45 HP!)" % [int(b["spring_tier"]), int(b["spring_tier"]) * 20], "#63e6ff")
	save_character(true); hud_tick.emit()

func _check_and_unlock_titles() -> void:
	var checks := [
		[int(player["realm_index"]) >= 1, "truc_co_thien_kieu"],
		[player["defeated_bosses"].has("boss_dang_hoa_nguyen"), "huyet_tay_dang_gia"],
		[int(player["kills"]) >= 80, "cuc_thuc_ma_dau"],
		[player["defeated_bosses"].has("boss_co_than_ma_tuong"), "co_than_truyen_nhan"],
		[int(player["realm_index"]) >= 4, "hoa_than_ngo_dao"],
		[int(player["tribulation_cleared_count"]) >= 1, "do_kiep_nghich_thien"],
		[int(player["tian_ni_bead"]["spring_tier"]) >= 3, "thien_nghich_chi_chu"],
		[int(player["realm_index"]) >= 6 or player["defeated_bosses"].has("boss_la_thien_loi_ton"), "van_dinh_thuong_khung"],
		[player["defeated_bosses"].has("boss_thien_dao_y_chi"), "dap_thien_chi_ton"],
	]
	for pair in checks:
		if bool(pair[0]) and not player["unlocked_titles"].has(pair[1]):
			var tid: String = pair[1]
			player["unlocked_titles"].append(tid)
			player["selected_title"] = tid
			var t: Dictionary = XianxiaData.TITLES[tid]
			push_chat("HE_THONG", "Danh Hiệu", "👑 [%s] thức tỉnh Danh Hiệu: « %s »!" % [player["name"], t["name"]], t["color"])
			toast_requested.emit("👑 MỞ KHÓA DANH HIỆU: « %s »!" % t["name"], t["color"])

func enter_endless_tower() -> void:
	tower = {"active": true, "floor": 1, "best_floor": int(player["tower_best_floor"]), "cleared_timer": 0.0}
	travel_to_zone("loi_tien_gioi")
	enemies.clear()
	_spawn_tower_floor(1)
	toast_requested.emit("🗼 TIẾN NHẬP THÁP TRẤN MA VÔ TẬN — TẦNG 1! Diệt sạch quái để leo tầng!", "#ffd166")

func exit_endless_tower() -> void:
	tower["active"] = false
	travel_to_zone("hang_nhac_son")

func _spawn_tower_floor(fl: int) -> void:
	enemies.clear()
	var cx: float = float(zmap.get("width", 120)) * 0.5 + 0.5
	var cy: float = float(zmap.get("height", 120)) * 0.5 + 0.5
	var pool := ["yeu_lang", "cuong_thi", "hoa_ma", "kiem_khoi", "huyet_tu", "bang_cu_nhan", "hu_khong_ky", "loi_anh"]
	var count := mini(12, 4 + fl)
	for i in range(count):
		var ang := (float(i) / float(count)) * TAU
		spawn_enemy(pool[(fl + i) % pool.size()], cx + cos(ang) * 12.0, cy + sin(ang) * 12.0, fl + 1, i == 0)
	if fl % 3 == 0:
		var bosses := ["boss_dang_hoa_nguyen", "boss_co_than_ma_tuong", "boss_hong_diep", "boss_la_thien_loi_ton", "boss_thai_co_kiem_de"]
		spawn_enemy(bosses[(fl / 3 - 1) % bosses.size()], cx, cy, fl + 1, false)
	player["x"] = cx; player["y"] = cy + 14.0

func toggle_pvp() -> void:
	player["pvp_enabled"] = not bool(player["pvp_enabled"])
	toast_requested.emit("⚔ PvP [BẬT]!" if bool(player["pvp_enabled"]) else "Chế độ PvP [TẮT] — Hòa bình Co-op.", "#ff3864" if bool(player["pvp_enabled"]) else "#45f0a2")
	hud_tick.emit()

func push_chat(channel: String, sender: String, text: String, color: String = "#dde4f0") -> void:
	var dt := Time.get_time_dict_from_system()
	var time_str := "%02d:%02d" % [int(dt["hour"]), int(dt["minute"])]
	_seq_id += 1
	chat_log.append({"id": _seq_id, "channel": channel, "sender": sender, "text": text, "color": color, "time_str": time_str})
	if chat_log.size() > 36: chat_log.pop_front()
	chat_updated.emit()

func send_player_chat(raw: String) -> void:
	var text := raw.strip_edges()
	if text == "": return
	if text.begins_with("/"):
		var parts := text.split(" ", false)
		var cmd := parts[0].to_lower()
		if cmd == "/save": save_character(false); return
		if cmd == "/tp" and parts.size() > 1 and XianxiaData.WORLD_ZONES.has(parts[1]):
			travel_to_zone(parts[1]); return
		push_chat("HE_THONG", "Hệ Thống", "Lệnh: /save · /tp <zone_id> (vd: hang_nhac_son, huyet_hai_dang_gia, dap_thien_chi_kieu)", "#ffd166")
		return
	var realm: String = XianxiaData.CULTIVATION_REALMS[clampi(int(player["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]["short"]
	if MmoClient.connected:
		MmoClient.send_chat(text); return
	push_chat("THE_GIOI", "[%s] %s" % [realm, player["name"]], text, "#fff2c2")

func get_active_quest() -> Variant:
	for q in XianxiaData.MAIN_QUESTS:
		for pr in player["quests"]:
			if pr["quest_id"] == q["id"] and not bool(pr["claimed"]):
				return {"def": q, "prog": pr}
	return null

func advance_quest(kind: String, amount: int = 1, key: String = "") -> void:
	for q in XianxiaData.MAIN_QUESTS:
		if q["objective_kind"] != kind: continue
		if str(q["target_key"]) != "" and str(q["target_key"]) != key: continue
		for pr in player["quests"]:
			if pr["quest_id"] == q["id"] and not bool(pr["completed"]):
				pr["current"] = mini(int(q["target_count"]), int(pr["current"]) + amount)
				if int(pr["current"]) >= int(q["target_count"]):
					pr["completed"] = true
					AudioSynth.play_level_up()
					push_chat("HE_THONG", "Nhiệm Vụ", "✦ Hoàn thành [%s]! Bấm [J] nhận thưởng!" % q["title"], "#45f0a2")
					toast_requested.emit("Hoàn thành Nhiệm Vụ [%s] — Bấm [J] nhận thưởng!" % q["title"], "#45f0a2")

func claim_quest_reward(quest_id: String) -> bool:
	var q: Dictionary = {}
	for item in XianxiaData.MAIN_QUESTS:
		if item["id"] == quest_id: q = item; break
	if q.is_empty(): return false
	for pr in player["quests"]:
		if pr["quest_id"] == quest_id:
			if not bool(pr["completed"]) or bool(pr["claimed"]): return false
			pr["claimed"] = true
			player["wallet"]["bac"] += int(q["reward_bac"])
			player["wallet"]["ha_linh"] += int(q["reward_stones"])
			player["wallet"]["soul_shards"] += int(q["reward_souls"])
			player["sect_contrib"] += 60
			grant_xp(int(q["reward_xp"]))
			var rar: String = str(q.get("reward_gear_rarity", ""))
			if rar != "":
				var g := LootSystem.generate_gear_item(maxi(1, int(XianxiaData.WORLD_ZONES[q["target_zone_hint"]]["order"])), "", "", rar)
				player["inventory"].push_front(g)
				toast_requested.emit("Thưởng: +%d Bạc, +%d Hạ Linh & [%s]!" % [q["reward_bac"], q["reward_stones"], g["name"]], XianxiaData.RARITY_META[g["rarity"]]["color"])
			else:
				toast_requested.emit("Nhận thưởng [%s]: +%d Tu Vi, +%d Hạ Linh!" % [q["title"], q["reward_xp"], q["reward_stones"]], "#ffd166")
			AudioSynth.play_level_up(); save_character(true); hud_tick.emit()
			return true
	return false

func buy_shop_item(kind: String) -> void:
	var w: Dictionary = player["wallet"]
	var st := get_player_stats()
	match kind:
		"heal":
			if int(w["bac"]) < 80: toast_requested.emit("Cần 80 Bạc!", "#ff5a7a"); return
			w["bac"] -= 80; player["hp"] = float(st["max_hp"]); player["qi"] = float(st["max_qi"]); player["flask_charges"] = int(player["max_flask_charges"])
			AudioSynth.play_pickup(true); toast_requested.emit("Hồi đầy 100% Sinh Lực, Linh Lực & Huyết Đan!", "#45f0a2")
		"flask":
			if int(w["ha_linh"]) < 90: toast_requested.emit("Cần 90 Hạ Linh!", "#ff5a7a"); return
			w["ha_linh"] -= 90; player["max_flask_charges"] += 1; player["flask_charges"] = int(player["max_flask_charges"])
			AudioSynth.play_level_up(); toast_requested.emit("Tăng sức chứa Huyết Đan lên %d bình!" % int(player["max_flask_charges"]), "#45f0a2")
		"pill":
			if int(w["ha_linh"]) < 100: toast_requested.emit("Cần 100 Hạ Linh!", "#ff5a7a"); return
			w["ha_linh"] -= 100; grant_xp(160)
			AudioSynth.play_level_up(); toast_requested.emit("Uống Tụ Linh Đan: +160 Tu Vi!", "#56b6ff")
		"souls":
			if int(w["ha_linh"]) < 80: toast_requested.emit("Cần 80 Hạ Linh!", "#ff5a7a"); return
			w["ha_linh"] -= 80; w["soul_shards"] += 4
			AudioSynth.play_pickup(true); toast_requested.emit("Mua thành công +4 Hồn Phách!", "#d28aff")
		"chest_dia", "chest_thien", "chest_tien":
			var need_trung := 5 if kind == "chest_tien" else 0
			var need_ha := 320 if kind == "chest_thien" else (150 if kind == "chest_dia" else 0)
			if int(w["trung_linh"]) < need_trung or int(w["ha_linh"]) < need_ha:
				toast_requested.emit("Không đủ Linh Thạch mở rương!", "#ff5a7a"); return
			w["trung_linh"] -= need_trung; w["ha_linh"] -= need_ha
			var rar := "tien" if kind == "chest_tien" else ("thien" if kind == "chest_thien" else "dia")
			var item := LootSystem.generate_gear_item(maxi(2, int(zmap["meta"]["order"]) + 1), "", "", rar)
			player["inventory"].push_front(item)
			AudioSynth.play_forge_clang()
			toast_requested.emit("Mở Bảo Rương nhận [%s] %s!" % [XianxiaData.RARITY_META[item["rarity"]]["name"], item["name"]], XianxiaData.RARITY_META[item["rarity"]]["color"])
	save_character(true); hud_tick.emit()

func switch_weapon(index: int) -> void:
	if index < 0 or index > 3 or index == int(player["active_weapon_index"]): return
	player["active_weapon_index"] = index
	var w := get_active_weapon()
	AudioSynth.play_weapon_swap()
	spawn_burst_3d(float(player["x"]), float(player["y"]), 0.5, XianxiaData.ELEMENTS[w["element"]]["color"], 8)
	hud_tick.emit()

func cycle_weapon() -> void:
	switch_weapon((int(player["active_weapon_index"]) + 1) % 4)

func toggle_auto_battle() -> void:
	player["auto_battle"] = not bool(player["auto_battle"])
	if bool(player["auto_battle"]): player["meditating"] = false
	toast_requested.emit("Tâm Kiếm Auto Cày [BẬT]!" if bool(player["auto_battle"]) else "Tâm Kiếm Auto [TẮT]", "#45f0a2" if bool(player["auto_battle"]) else "#9aa5b8")
	hud_tick.emit()

func toggle_auto_aim() -> void:
	player["auto_aim"] = not bool(player["auto_aim"])
	toast_requested.emit("Tự Khóa Mục Tiêu [BẬT]" if bool(player["auto_aim"]) else "Nhắm Chuột 3D Thủ Công [BẬT]", "#63e6ff")
	hud_tick.emit()

func select_dao_upgrade(upgrade_id: String) -> void:
	var upg: Dictionary = {}
	for u in XianxiaData.DAO_UPGRADES:
		if u["id"] == upgrade_id: upg = u; break
	if upg.is_empty(): return
	player["dao_stacks"][upgrade_id] = int(player["dao_stacks"].get(upgrade_id, 0)) + 1
	if upgrade_id == "cuu_chuyen_kim_than":
		player["max_flask_charges"] += 1
		player["flask_charges"] = mini(int(player["max_flask_charges"]), int(player["flask_charges"]) + 1)
		var st := get_player_stats()
		player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + round(float(st["max_hp"]) * 0.45))
	elif upgrade_id == "van_kiem_ho_than":
		_sync_flying_swords()
	pending_level_choices.clear()
	AudioSynth.play_level_up(); save_character(true)
	toast_requested.emit("Lĩnh ngộ [%s] Tầng %d!" % [upg["name"], int(player["dao_stacks"][upgrade_id])], upg["color"])
	set_phase("playing")

func _sync_flying_swords() -> void:
	var count: int = 1 + int(player["dao_stacks"].get("van_kiem_ho_than", 0)) * 2
	var el_col: String = XianxiaData.ELEMENTS[get_active_weapon()["element"]]["color"]
	while flying_swords.size() < count:
		var idx := flying_swords.size()
		flying_swords.append({"angle": (float(idx) / float(maxi(1, count))) * TAU, "dist": 2.8, "x": float(player["x"]), "y": float(player["y"]), "z": 0.7, "attack_cd": 0.35 * float(idx), "color": el_col})

func equip_item_from_inventory(item_id: String) -> void:
	var idx := -1
	for i in range(player["inventory"].size()):
		if player["inventory"][i]["id"] == item_id: idx = i; break
	if idx == -1: return
	var item: Dictionary = player["inventory"][idx]
	player["inventory"].remove_at(idx)
	if item["slot"] == "weapon":
		var slot_idx: int = XianxiaData.ELEMENT_ORDER.find(item["element"])
		if slot_idx < 0: slot_idx = 0
		var prev: Dictionary = player["weapons"][slot_idx]
		player["weapons"][slot_idx] = item
		player["inventory"].push_front(prev)
		player["active_weapon_index"] = slot_idx
	elif item["slot"] == "armor":
		var prev: Dictionary = player["armor"]
		player["armor"] = item
		player["inventory"].push_front(prev)
	else:
		var prev: Dictionary = player["talisman"]
		player["talisman"] = item
		player["inventory"].push_front(prev)
	AudioSynth.play_weapon_swap(); save_character(true)
	toast_requested.emit("Đã trang bị [%s]" % item["name"], XianxiaData.RARITY_META[item["rarity"]]["color"])
	hud_tick.emit()

func salvage_item(item_id: String) -> void:
	for i in range(player["inventory"].size()):
		if player["inventory"][i]["id"] == item_id:
			var item: Dictionary = player["inventory"][i]
			player["inventory"].remove_at(i)
			var mult: float = float(XianxiaData.RARITY_META[item["rarity"]]["mult"])
			var stones: int = int(round((20.0 + float(item["level"]) * 9.0 + float(item["upgrade_level"]) * 12.0) * mult))
			var souls: int = 1 if item["rarity"] == "pham" else (2 if item["rarity"] == "linh" else 4)
			player["wallet"]["ha_linh"] += stones
			player["wallet"]["soul_shards"] += souls
			AudioSynth.play_pickup(false); save_character(true)
			toast_requested.emit("Phân giải [%s] → +%d Hạ Linh, +%d Hồn Phách" % [item["name"], stones, souls], "#f8be4c")
			hud_tick.emit(); return

func is_near_forge_discount() -> bool:
	return Vector2(float(player["x"]) - float(zmap["forge_x"]), float(player["y"]) - float(zmap["forge_y"])).length() < 6.0

func forge_upgrade_item(item: Dictionary) -> bool:
	if int(item["upgrade_level"]) >= 15:
		toast_requested.emit("Trang bị đã đạt cực hạn +15 Thần Binh!", "#f8be4c"); return false
	var cost := LootSystem.get_upgrade_cost(item)
	var stones: int = int(round(float(cost["stones"]) * (0.8 if is_near_forge_discount() else 1.0)))
	if int(player["wallet"]["ha_linh"]) < stones or int(player["wallet"]["soul_shards"]) < int(cost["souls"]):
		toast_requested.emit("Cần %d Hạ Linh & %d Hồn Phách!" % [stones, int(cost["souls"])], "#ff5a7a"); return false
	player["wallet"]["ha_linh"] -= stones
	player["wallet"]["soul_shards"] -= int(cost["souls"])
	LootSystem.upgrade_item_in_place(item)
	advance_quest("upgrade_gear", 1)
	AudioSynth.play_forge_clang(); save_character(true)
	toast_requested.emit("Cường hóa thành công: %s +%d!" % [item["name"], int(item["upgrade_level"])], "#45f0a2")
	hud_tick.emit(); return true

func forge_reforge_item(item: Dictionary) -> bool:
	var stones: int = 35 + int(item["level"]) * 10
	if int(player["wallet"]["ha_linh"]) < stones:
		toast_requested.emit("Cần %d Hạ Linh để Tẩy Luyện!" % stones, "#ff5a7a"); return false
	player["wallet"]["ha_linh"] -= stones
	LootSystem.reforge_item_affixes(item)
	AudioSynth.play_forge_clang(); save_character(true)
	toast_requested.emit("Tẩy luyện hoàn tất cho %s!" % item["name"], "#56b6ff")
	hud_tick.emit(); return true

func forge_fuse_items(base_id: String, sac_id: String) -> bool:
	if base_id == sac_id: return false
	var sac_idx := -1
	for i in range(player["inventory"].size()):
		if player["inventory"][i]["id"] == sac_id: sac_idx = i; break
	if sac_idx == -1: return false
	var sacrifice: Dictionary = player["inventory"][sac_idx]
	if int(player["wallet"]["ha_linh"]) < 60 or int(player["wallet"]["soul_shards"]) < 2:
		toast_requested.emit("Dung hợp cần 60 Hạ Linh & 2 Hồn Phách!", "#ff5a7a"); return false
	var base: Dictionary = {}
	for w in player["weapons"]:
		if w["id"] == base_id: base = w
	if base.is_empty() and player["armor"]["id"] == base_id: base = player["armor"]
	if base.is_empty() and player["talisman"]["id"] == base_id: base = player["talisman"]
	if base.is_empty():
		for inv in player["inventory"]:
			if inv["id"] == base_id: base = inv
	if base.is_empty() or base["slot"] != sacrifice["slot"]:
		toast_requested.emit("Chỉ có thể Dung Hợp 2 món cùng loại!", "#ff5a7a"); return false
	player["wallet"]["ha_linh"] -= 60; player["wallet"]["soul_shards"] -= 2
	player["inventory"].remove_at(sac_idx)
	var fused := LootSystem.fuse_two_items(base, sacrifice)
	for i in range(4):
		if player["weapons"][i]["id"] == base_id: player["weapons"][i] = fused
	if player["armor"]["id"] == base_id: player["armor"] = fused
	if player["talisman"]["id"] == base_id: player["talisman"] = fused
	for i in range(player["inventory"].size()):
		if player["inventory"][i]["id"] == base_id: player["inventory"][i] = fused
	AudioSynth.play_forge_clang(); AudioSynth.play_level_up(); save_character(true)
	var rcol: String = XianxiaData.RARITY_META[fused["rarity"]]["color"]
	toast_requested.emit("DUNG HỢP THÀNH CÔNG: %s!" % fused["name"], rcol)
	hud_tick.emit(); return true

func use_flask() -> void:
	var st := get_player_stats()
	if int(player["flask_charges"]) <= 0 or float(player["hp"]) >= float(st["max_hp"]): return
	player["flask_charges"] -= 1
	var heal: float = round(float(st["max_hp"]) * 0.5)
	player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + heal)
	AudioSynth.play_pickup(true)
	spawn_burst_3d(float(player["x"]), float(player["y"]), 0.5, "#45f0a2", 12)
	toast_requested.emit("Uống Huyết Đan hồi +%d Sinh Lực!" % int(heal), "#45f0a2")
	hud_tick.emit()

# =========================================================================
# MOVEMENT ARTS & 6-SECT COMBAT SKILLS (SPACE, LMB, Q, E, R, 5, 6)
# =========================================================================
func _get_move_vector() -> Vector2:
	var mx := 0.0; var my := 0.0
	if camera_mode == "3d_fp":
		var fwd_x := -sin(cam_orbit_angle); var fwd_y := -cos(cam_orbit_angle)
		var right_x := cos(cam_orbit_angle); var right_y := -sin(cam_orbit_angle)
		if input_keys.get("W", false) or input_keys.get("Up", false): mx += fwd_x; my += fwd_y
		if input_keys.get("S", false) or input_keys.get("Down", false): mx -= fwd_x; my -= fwd_y
		if input_keys.get("D", false): mx += right_x; my += right_y
		if input_keys.get("A", false): mx -= right_x; my -= right_y
	else:
		var yaw: float = float(player["yaw"])
		var fwd_x := cos(yaw); var fwd_y := sin(yaw)
		var right_x := -fwd_y; var right_y := fwd_x
		if input_keys.get("W", false) or input_keys.get("Up", false): mx += fwd_x; my += fwd_y
		if input_keys.get("S", false) or input_keys.get("Down", false): mx -= fwd_x; my -= fwd_y
		if input_keys.get("D", false): mx += right_x; my += right_y
		if input_keys.get("A", false): mx -= right_x; my -= right_y
	return Vector2(mx, my)

func trigger_dash() -> void:
	player["meditating"] = false
	if float(player["dash_cd"]) > 0.0 or float(player["dash_timer"]) > 0.0: return
	var mv := _get_move_vector()
	var dir := mv.normalized() if mv.length() > 0.01 else Vector2(cos(float(player["yaw"])), sin(float(player["yaw"])))
	var art: Dictionary = XianxiaData.MOVEMENT_ARTS.get(player["selected_movement_art"], XianxiaData.MOVEMENT_ARTS["suc_dia"])
	var st := get_player_stats()
	var cd_scale: float = maxf(0.42, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.16)
	player["dash_dir_x"] = dir.x; player["dash_dir_y"] = dir.y
	player["dash_cd"] = float(art["cd_sec"]) * cd_scale
	player["invuln_timer"] = maxf(float(player["invuln_timer"]), 0.38)
	AudioSynth.play_dash()
	var px: float = float(player["x"]); var py: float = float(player["y"])
	spawn_burst_3d(px, py, 0.25, art["trail_color"], 10)

	if art["id"] == "suc_dia" or art["id"] == "tinh_khong":
		player["air_step_duration"] = 0.44
		player["air_step_timer"] = 0.44
		player["dash_timer"] = 0.28
		player["ghosts"].append({"x": px, "y": py, "z": 0.9, "life": 0.44, "max_life": 0.44, "color": "#c77dff" if art["id"] == "tinh_khong" else "#7ceeff", "kind": "rift"})
		spawn_ground_scar(px, py, 2.2, "lightning_burn", art["color"], 0.9)
		spawn_shockwave(px, py, 4.4, art["color"], 0.36)
		var step_dists := [2.2, 4.4, 6.6]
		var step_heights := [0.75, 1.55, 0.95]
		for i in range(3):
			player["ghosts"].append({"x": px + dir.x * step_dists[i], "y": py + dir.y * step_dists[i], "z": step_heights[i], "life": 0.36 + i * 0.06, "max_life": 0.36 + i * 0.06, "color": art["trail_color"], "kind": "air_ring"})
		var land_dist := 8.2 if art["id"] == "tinh_khong" else 6.8
		var lx := px + dir.x * land_dist; var ly := py + dir.y * land_dist
		player["ghosts"].append({"x": lx, "y": ly, "z": 1.0, "life": 0.48, "max_life": 0.48, "color": art["color"], "kind": "rift"})
		if art["id"] == "tinh_khong":
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - lx, float(e["y"]) - ly).length() < 6.5:
					damage_enemy(e, float(st["atk"]) * 1.15, "loi", true, 5.5)
	else:
		player["dash_timer"] = 0.2
		if art["id"] == "huyet_don":
			spawn_ground_scar(px, py, 3.2, "crack_blood", "#ff3864", 3.0)
			telegraphs.append({"id": _uid("hd"), "x": px, "y": py, "radius": 4.5, "timer": 0.28, "duration": 0.28, "dmg": int(round(float(st["atk"]) * 1.35)), "element": "huyet", "from_player": true, "color": "#ff3864", "triggered": false})
		elif art["id"] == "loi_don":
			for k in range(1, 4):
				var lx := px + dir.x * float(k) * 2.4; var ly := py + dir.y * float(k) * 2.4
				spawn_sky_beam(lx, ly, 0.9, 18.0, "#d28aff", "#ffffff", "lightning", 0.48)
				for e in enemies:
					if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - lx, float(e["y"]) - ly).length() < 3.0:
						damage_enemy(e, float(st["atk"]) * 0.95, "loi", true, 1.5)
			AudioSynth.play_thunder_strike()
		else:
			spawn_shockwave(px, py, 4.5, "#4de8ff", 0.35)

	var dash_stack: int = int(player["dao_stacks"].get("tan_anh_khinh_cong", 0))
	if dash_stack > 0:
		var el: String = get_active_weapon()["element"]
		telegraphs.append({"id": _uid("cl"), "x": px, "y": py, "radius": 4.2, "timer": 0.3, "duration": 0.3, "dmg": int(round(float(st["atk"]) * (0.95 + float(dash_stack) * 0.35))), "element": el, "from_player": true, "color": XianxiaData.ELEMENTS[el]["color"], "triggered": false})

func cast_skill_q() -> void:
	player["meditating"] = false
	var sect: Dictionary = XianxiaData.SECTS[player["sect"]]
	var sk: Dictionary = sect["skills"]["q"]
	if float(player["skill_q_cd"]) > 0.0 or float(player["qi"]) < float(sk["qi_cost"]): return
	player["qi"] = float(player["qi"]) - float(sk["qi_cost"])
	player["cast_anim_timer"] = 0.32
	var cd_scale: float = maxf(0.42, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.16) * (0.65 if (float(player["intent_active_timer"]) > 0.0 and player["selected_intent"] == "tue_nguyet") else 1.0)
	player["skill_q_cd"] = float(sk["cd"]) * cd_scale
	var st := get_player_stats()
	var dmg: float = round(float(st["atk"]) * 1.42 * (1.0 + float(player["dao_stacks"].get("thai_co_linh_hai", 0)) * 0.25))
	var px: float = float(player["x"]); var py: float = float(player["y"]); var yaw: float = float(player["yaw"])
	var tx := px + cos(yaw) * 6.5; var ty := py + sin(yaw) * 6.5

	match player["sect"]:
		"kiem_ton":
			var cnt: int = 8 + int(player["dao_stacks"].get("van_kiem_ho_than", 0))
			for i in range(cnt):
				var ang := yaw + (float(i) - float(cnt - 1) * 0.5) * 0.16
				projectiles.append({"id": _uid("vk"), "from_player": true, "from_ally": false, "x": px + cos(ang) * 0.9, "y": py + sin(ang) * 0.9, "z": 0.8, "vx": cos(ang) * 24.0, "vy": sin(ang) * 24.0, "radius": 0.9, "dmg": dmg, "element": "hoa", "glyph": "†", "color": sk["color"], "pierce": 3, "hit_ids": {}, "life": 1.4, "max_life": 1.4, "homing": true})
			spawn_sky_beam(tx, ty, 2.2, 16.0, "#63e6ff", "#ffd166", "sword_rain", 0.95)
			spawn_sky_beam(tx + 2.4, ty - 1.2, 1.4, 16.0, "#ffd166", "#ffffff", "giant_sword", 0.82)
			spawn_ground_scar(tx, ty, 5.2, "rune_array", "#63e6ff", 4.0)
		"luyen_hon":
			for i in range(2):
				var sx := px + cos(yaw + (-0.7 if i == 0 else 0.7)) * 2.2
				var sy := py + sin(yaw + (-0.7 if i == 0 else 0.7)) * 2.2
				summons.append({"id": _uid("sg"), "kind": "soul_general", "name": "Kim Sắc Hồn Tướng", "x": sx, "y": sy, "vx": 0.0, "vy": 0.0, "atk": int(round(float(st["atk"]) * 0.82)), "color": "#ffcf54", "element": "huyet", "life": 14.0, "max_life": 14.0, "attack_cd": 0.3, "anim_time": float(i) * 1.5})
				spawn_sky_beam(sx, sy, 1.6, 14.0, "#c77dff", "#ffcf54", "soul_vortex_spire", 0.85)
			while summons.size() > 6: summons.pop_front()
			spawn_shockwave(px, py, 6.8, "#c77dff", 0.5)
		"co_than":
			for _s in range(6):
				var mv := WorldGenerator.move_with_slide(zmap, float(player["x"]), float(player["y"]), cos(yaw) * 0.95, sin(yaw) * 0.95, 0.5)
				player["x"] = mv["x"]; player["y"] = mv["y"]
			px = float(player["x"]); py = float(player["y"])
			spawn_sky_beam(px, py, 2.4, 15.0, "#ff9f1c", "#fff2a6", "ancient_pillar", 0.75)
			spawn_ground_scar(px, py, 5.6, "crack_fire", "#ff9f1c", 6.0)
			spawn_shockwave(px, py, 8.0, "#ffd166", 0.52)
			shatter_destructibles_around(px, py, 3.8)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 7.5:
					damage_enemy(e, dmg * 1.32, "hoa", true, 6.8)
		"chu_tuoc":
			spawn_sky_beam(px, py, 1.8, 8.0, "#ff5400", "#ffe066", "phoenix", 0.98, px + cos(yaw) * 14.5, py + sin(yaw) * 14.5)
			for k in range(1, 5):
				var fx := px + cos(yaw) * float(k) * 3.2; var fy := py + sin(yaw) * float(k) * 3.2
				spawn_ground_scar(fx, fy, 3.4, "crack_fire", "#ff5400", 5.5)
				telegraphs.append({"id": _uid("ph"), "x": fx, "y": fy, "radius": 3.6, "timer": 0.14 * float(k), "duration": 0.14 * float(k), "dmg": int(round(dmg * 1.12)), "element": "hoa", "from_player": true, "color": "#ff5400", "triggered": false})
		"tuyet_vuc":
			spawn_sky_beam(px, py, 6.8, 8.0, "#4de8ff", "#ffffff", "ice_mirror_ring", 0.95)
			spawn_ground_scar(px, py, 9.5, "ice_field", "#4de8ff", 6.5)
			spawn_shockwave(px, py, 10.5, "#7ceeff", 0.55)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 9.8:
					e["freeze_timer"] = maxf(float(e["freeze_timer"]), 1.6 if bool(e["is_boss"]) else 3.0)
					damage_enemy(e, dmg, "bang", true, 1.2)
					add_floating_text(float(e["x"]), float(e["y"]), 1.6, "❄ ĐÓNG BĂNG!", "#7ceeff", true)
		_:
			spawn_sky_beam(tx, ty, 5.2, 8.0, "#ffd166", "#d28aff", "time_clock", 1.25)
			spawn_ground_scar(tx, ty, 7.0, "rune_array", "#ffd166", 5.5)
			spawn_shockwave(tx, ty, 7.5, "#ffd166", 0.52)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - tx, float(e["y"]) - ty).length() < 7.4:
					e["attack_timer"] = float(e["attack_timer"]) + 1.8
					damage_enemy(e, dmg * 1.18, "loi", true, 2.0)

	AudioSynth.play_skill("q"); add_shake(0.2, 3.6)
	add_floating_text(float(player["x"]), float(player["y"]), 1.8, "✦ %s!" % sk["name"], sk["color"], true)

func cast_skill_e() -> void:
	player["meditating"] = false
	var sect: Dictionary = XianxiaData.SECTS[player["sect"]]
	var sk: Dictionary = sect["skills"]["e"]
	if float(player["skill_e_cd"]) > 0.0 or float(player["qi"]) < float(sk["qi_cost"]): return
	player["qi"] = float(player["qi"]) - float(sk["qi_cost"])
	player["cast_anim_timer"] = 0.36
	var cd_scale: float = maxf(0.42, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.16) * (0.65 if (float(player["intent_active_timer"]) > 0.0 and player["selected_intent"] == "tue_nguyet") else 1.0)
	player["skill_e_cd"] = float(sk["cd"]) * cd_scale
	var st := get_player_stats()
	var dmg: float = round(float(st["atk"]) * 2.28 * (1.0 + float(player["dao_stacks"].get("thai_co_linh_hai", 0)) * 0.25))
	var px: float = float(player["x"]); var py: float = float(player["y"]); var yaw: float = float(player["yaw"])

	match player["sect"]:
		"kiem_ton":
			player["extreme_sense_charge"] = 0
			trigger_space_distortion("#ff1744", "#2e0410", 0.58, 1.35, sk["calligraphy"], "CỰC THỨC XÉ KHÔNG GIAN · SÁT LỤC", "#ff2a54")
			spawn_sky_beam(px, py, 2.2, 8.0, "#ff1744", "#ffd166", "crimson_slash_wave", 0.72, px + cos(yaw) * 15.0, py + sin(yaw) * 15.0)
			for k in range(1, 7):
				var bx := px + cos(yaw) * float(k) * 2.4; var by := py + sin(yaw) * float(k) * 2.4
				spawn_sky_beam(bx, by, 1.35, 24.0, "#ff1744", "#ffffff", "lightning", 0.72)
				spawn_ground_scar(bx, by, 2.6, "crack_blood", "#ff2a54", 6.0)
				for e in enemies:
					if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - bx, float(e["y"]) - by).length() < 3.4:
						damage_enemy(e, dmg * 1.15, "huyet", true, 3.0)
			AudioSynth.play_thunder_strike()
		"luyen_hon":
			spawn_sky_beam(px, py, 4.5, 14.0, "#c77dff", "#ff3864", "soul_vortex_spire", 1.15)
			spawn_ground_scar(px, py, 8.8, "soul_vortex", "#c77dff", 5.0)
			spawn_shockwave(px, py, 9.5, "#ff3864", 0.6)
			var heal_total := 0.0
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 9.5:
					var mv := WorldGenerator.move_with_slide(zmap, float(e["x"]), float(e["y"]), (px - float(e["x"])) * 0.45, (py - float(e["y"])) * 0.45, 0.5)
					e["x"] = mv["x"]; e["y"] = mv["y"]
					damage_enemy(e, dmg, "huyet", true, 0.5)
					heal_total += round(float(st["max_hp"]) * 0.08)
			if heal_total > 0.0:
				player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + minf(round(float(st["max_hp"]) * 0.35), heal_total))
		"co_than":
			var tx := px + cos(yaw) * 5.2; var ty := py + sin(yaw) * 5.2
			spawn_sky_beam(tx, ty, 4.2, 16.0, "#ff9f1c", "#ffd166", "giant_palm", 0.95)
			spawn_ground_scar(tx, ty, 6.8, "crack_fire", "#ff9f1c", 7.0)
			spawn_shockwave(tx, ty, 9.5, "#ffd166", 0.65)
			shatter_destructibles_around(tx, ty, 4.5)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - tx, float(e["y"]) - ty).length() < 7.4:
					damage_enemy(e, dmg * 1.25, "hoa", true, 6.5)
					e["attack_timer"] = float(e["attack_timer"]) + 1.5
		"chu_tuoc":
			for i in range(3):
				var ang := yaw + float(i - 1) * 0.45
				var mx := px + cos(ang) * (5.5 + float(i) * 1.6); var my := py + sin(ang) * (5.5 + float(i) * 1.6)
				spawn_sky_beam(mx, my, 2.4, 18.0, "#ff5400", "#ffe066", "meteor", 0.9)
				spawn_ground_scar(mx, my, 4.4, "crack_fire", "#ff5400", 6.5)
				telegraphs.append({"id": _uid("mt"), "x": mx, "y": my, "radius": 4.5, "timer": 0.32 + float(i) * 0.12, "duration": 0.32 + float(i) * 0.12, "dmg": int(round(dmg)), "element": "hoa", "from_player": true, "color": "#ff5400", "triggered": false})
		"tuyet_vuc":
			spawn_sky_beam(px, py, 7.2, 8.0, "#7ceeff", "#ffffff", "ice_mirror_ring", 0.85)
			spawn_shockwave(px, py, 11.5, "#b5f3ff", 0.6)
			spawn_ground_scar(px, py, 8.2, "ice_field", "#4de8ff", 5.0)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 11.2:
					var sh_mult := 2.0 if float(e["freeze_timer"]) > 0.0 else 1.0
					damage_enemy(e, dmg * sh_mult, "bang", true, 3.2)
					if float(e["freeze_timer"]) > 0.0:
						add_floating_text(float(e["x"]), float(e["y"]), 2.0, "❄ BĂNG BẠO x2!", "#ffffff", true)
					spawn_sky_beam(float(e["x"]), float(e["y"]), 1.2, 10.0, "#4de8ff", "#ffffff", "ice_lotus", 0.62)
		_:
			var tx := px + cos(yaw) * 6.0; var ty := py + sin(yaw) * 6.0
			spawn_sky_beam(tx, ty, 5.4, 8.0, "#d28aff", "#ffd166", "time_clock", 1.1)
			spawn_ground_scar(tx, ty, 7.2, "rune_array", "#d28aff", 6.0)
			for i in range(5):
				var a := (float(i) / 5.0) * TAU
				spawn_sky_beam(tx + cos(a) * 3.0, ty + sin(a) * 3.0, 1.1, 22.0, "#d28aff", "#ffd166", "lightning", 0.68)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - tx, float(e["y"]) - ty).length() < 7.8:
					damage_enemy(e, dmg, "loi", true, 1.5)
			AudioSynth.play_thunder_strike()

	AudioSynth.play_skill("e"); add_shake(0.28, 5.2)
	add_floating_text(px, py, 1.9, "⚡ %s!" % sk["name"], sk["color"], true)

func cast_skill_r() -> void:
	player["meditating"] = false
	var sect: Dictionary = XianxiaData.SECTS[player["sect"]]
	var sk: Dictionary = sect["skills"]["r"]
	if float(player["skill_r_cd"]) > 0.0 or float(player["qi"]) < float(sk["qi_cost"]): return
	player["qi"] = float(player["qi"]) - float(sk["qi_cost"])
	player["cast_anim_timer"] = 0.5
	var cd_scale: float = maxf(0.42, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.16) * (0.65 if (float(player["intent_active_timer"]) > 0.0 and player["selected_intent"] == "tue_nguyet") else 1.0)
	player["skill_r_cd"] = float(sk["cd"]) * cd_scale
	var st := get_player_stats()
	var px: float = float(player["x"]); var py: float = float(player["y"]); var yaw: float = float(player["yaw"])
	var cx := px + cos(yaw) * 3.8; var cy := py + sin(yaw) * 3.8

	trigger_space_distortion(sk["color"], "#12081c", 0.78, 2.5, sk["calligraphy"], "%s · ĐẠI TUYỆT KỸ" % sect["name"].to_upper(), sk["color"])
	spawn_shockwave(cx, cy, 14.0, sk["color"], 0.72)
	AudioSynth.play_skill("r"); AudioSynth.play_boss_roar()
	add_shake(0.45, 7.5)
	screen_flash = {"color": sk["color"], "alpha": 0.3}

	match player["sect"]:
		"kiem_ton":
			for i in range(4):
				var a := (float(i) / 4.0) * TAU + 0.4
				spawn_sky_beam(cx + cos(a) * 5.2, cy + sin(a) * 5.2, 1.4, 24.0, "#ffd166", "#ff2a54", "giant_sword", 2.4)
			spawn_ground_scar(cx, cy, 10.5, "rune_array", "#ffd166", 6.5)
			sword_arrays.append({"x": cx, "y": cy, "radius": 10.5, "timer": 5.2, "duration": 5.2, "tick_timer": 0.05, "element": "hoa", "color": "#ffd166"})
		"luyen_hon":
			spawn_sky_beam(cx, cy, 2.2, 24.0, "#b55cff", "#ffd166", "soul_banner", 4.6)
			spawn_ground_scar(cx, cy, 11.2, "soul_vortex", "#b55cff", 6.5)
			sword_arrays.append({"x": cx, "y": cy, "radius": 11.2, "timer": 5.5, "duration": 5.5, "tick_timer": 0.05, "element": "huyet", "color": "#c77dff"})
			for i in range(4):
				var a := (float(i) / 4.0) * TAU
				summons.append({"id": _uid("wr"), "kind": "wraith", "name": "Oan Hồn Chiến Tướng", "x": cx + cos(a) * 3.0, "y": cy + sin(a) * 3.0, "vx": 0.0, "vy": 0.0, "atk": int(round(float(st["atk"]) * 0.85)), "color": "#c77dff", "element": "huyet", "life": 14.0, "max_life": 14.0, "attack_cd": 0.25, "anim_time": float(i)})
		"co_than":
			player["giant_form_timer"] = 12.0
			player["invuln_timer"] = maxf(float(player["invuln_timer"]), 2.4)
			spawn_sky_beam(px, py, 3.6, 26.0, "#ff9f1c", "#fff2a6", "ancient_pillar", 1.85)
			spawn_ground_scar(px, py, 10.5, "crack_fire", "#ff9f1c", 8.0)
			shatter_destructibles_around(px, py, 6.0)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 11.5:
					damage_enemy(e, float(st["atk"]) * 3.1, "hoa", true, 8.5)
		"chu_tuoc":
			player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + round(float(st["max_hp"]) * 0.4))
			spawn_sky_beam(cx, cy, 3.5, 24.0, "#ff5400", "#ffe066", "flame_tornado", 2.0)
			spawn_sky_beam(px, py, 2.0, 8.0, "#ff5400", "#ffe066", "phoenix", 1.15, cx + cos(yaw + 0.45) * 14.0, cy + sin(yaw + 0.45) * 14.0)
			spawn_sky_beam(px, py, 2.0, 8.0, "#ffbe0b", "#ffffff", "phoenix", 1.15, cx + cos(yaw - 0.45) * 14.0, cy + sin(yaw - 0.45) * 14.0)
			spawn_ground_scar(cx, cy, 12.5, "crack_fire", "#ff5400", 7.0)
			sword_arrays.append({"x": cx, "y": cy, "radius": 12.5, "timer": 5.5, "duration": 5.5, "tick_timer": 0.05, "element": "hoa", "color": "#ff5400"})
		"tuyet_vuc":
			spawn_sky_beam(cx, cy, 4.5, 14.0, "#4de8ff", "#ffffff", "ice_lotus", 2.4)
			spawn_ground_scar(cx, cy, 12.5, "ice_field", "#4de8ff", 7.5)
			for i in range(6):
				var a := (float(i) / 6.0) * TAU
				spawn_sky_beam(cx + cos(a) * 5.8, cy + sin(a) * 5.8, 1.4, 22.0, "#4de8ff", "#ffffff", "pillar", 1.5)
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - cx, float(e["y"]) - cy).length() < 13.0:
					e["freeze_timer"] = maxf(float(e["freeze_timer"]), 2.0 if bool(e["is_boss"]) else 4.2)
			sword_arrays.append({"x": cx, "y": cy, "radius": 12.5, "timer": 5.4, "duration": 5.4, "tick_timer": 0.05, "element": "bang", "color": "#4de8ff"})
		_:
			spawn_sky_beam(cx, cy, 8.2, 12.0, "#ffd166", "#d28aff", "time_clock", 2.6)
			spawn_ground_scar(cx, cy, 12.5, "rune_array", "#ffd166", 7.5)
			for i in range(3):
				var a := (float(i) / 3.0) * TAU
				spawn_sky_beam(cx + cos(a) * 4.5, cy + sin(a) * 4.5, 2.0, 26.0, "#ffd166", "#ffffff", "lightning", 1.5)
			sword_arrays.append({"x": cx, "y": cy, "radius": 12.5, "timer": 5.8, "duration": 5.8, "tick_timer": 0.05, "element": "loi", "color": "#ffd166"})

	push_chat("CHIEN_BAO", "Tuyệt Kỹ", "%s thi triển ☯ 【%s】!" % [player["name"], sk["calligraphy"]], sk["color"])

func cast_skill_5() -> void:
	player["meditating"] = false
	var sect: Dictionary = XianxiaData.SECTS[player["sect"]]
	var sk: Dictionary = sect["skills"]["s5"]
	if float(player["skill_vortex_cd"]) > 0.0 or float(player["qi"]) < float(sk["qi_cost"]): return
	player["qi"] = float(player["qi"]) - float(sk["qi_cost"])
	player["cast_anim_timer"] = 0.42
	var cd_scale: float = maxf(0.45, 1.0 - float(player["dao_stacks"].get("tan_anh_khinh_cong", 0)) * 0.14)
	player["skill_vortex_cd"] = float(sk["cd"]) * cd_scale
	var st := get_player_stats()
	var px: float = float(player["x"]); var py: float = float(player["y"]); var yaw: float = float(player["yaw"])
	var tx := px + cos(yaw) * 6.0; var ty := py + sin(yaw) * 6.0
	var dmg: float = round(float(st["atk"]) * 2.15)

	match player["sect"]:
		"kiem_ton":
			for i in range(3):
				var a := (float(i) / 3.0) * TAU
				var rx := tx + cos(a) * 3.2; var ry := ty + sin(a) * 3.2
				spawn_sky_beam(rx, ry, 2.4, 16.0, "#ff7096", "#ffd166", "sword_rain", 1.25 + float(i) * 0.18)
				telegraphs.append({"id": _uid("kv"), "x": rx, "y": ry, "radius": 4.6, "timer": 0.28 + float(i) * 0.18, "duration": 0.28 + float(i) * 0.18, "dmg": int(dmg), "element": "hoa", "from_player": true, "color": "#ff7096", "triggered": false})
			spawn_ground_scar(tx, ty, 7.6, "rune_array", "#ff7096", 4.5)
		"luyen_hon":
			black_holes.append({"id": _uid("bh"), "x": tx, "y": ty, "radius": 8.2, "timer": 3.8, "duration": 3.8, "tick_timer": 0.1})
			spawn_sky_beam(tx, ty, 4.6, 16.0, "#9d4edd", "#ff3864", "soul_vortex_spire", 2.2)
			spawn_ground_scar(tx, ty, 8.0, "soul_vortex", "#9d4edd", 4.5)
			player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + round(float(st["max_hp"]) * 0.3))
			shatter_destructibles_around(tx, ty, 3.6)
		"co_than":
			spawn_sky_beam(tx, ty, 3.4, 22.0, "#ffbe0b", "#ff4d29", "ancient_pillar", 1.65)
			spawn_ground_scar(tx, ty, 8.8, "crack_fire", "#ffbe0b", 6.5)
			for w in range(3):
				spawn_shockwave(tx, ty, 6.5 + float(w) * 3.2, "#ffbe0b" if w % 2 == 0 else "#ff5400", 0.45 + float(w) * 0.16)
				telegraphs.append({"id": _uid("td"), "x": tx, "y": ty, "radius": 7.5 + float(w) * 1.2, "timer": 0.15 + float(w) * 0.22, "duration": 0.15 + float(w) * 0.22, "dmg": int(round(dmg * 0.68)), "element": "hoa", "from_player": true, "color": "#ff9f1c", "triggered": false})
			shatter_destructibles_around(tx, ty, 5.2)
		"chu_tuoc":
			for side in [-1.0, 1.0]:
				var ang: float = yaw + float(side) * 0.45
				var fx := px + cos(ang) * 6.2; var fy := py + sin(ang) * 6.2
				spawn_sky_beam(fx, fy, 3.2, 16.0, "#ff5400", "#ffe066", "flame_tornado", 2.0)
				spawn_ground_scar(fx, fy, 5.2, "crack_fire", "#ff8800", 5.5)
				sword_arrays.append({"x": fx, "y": fy, "radius": 5.2, "timer": 3.4, "duration": 3.4, "tick_timer": 0.1, "element": "hoa", "color": "#ff8800"})
		"tuyet_vuc":
			for i in range(3):
				var a := yaw + float(i - 1) * 0.6
				var lx := px + cos(a) * 6.0; var ly := py + sin(a) * 6.0
				spawn_sky_beam(lx, ly, 3.2, 12.0, "#4de8ff", "#ffffff", "ice_lotus", 1.85)
				spawn_ground_scar(lx, ly, 4.8, "ice_field", "#7ceeff", 5.0)
				for e in enemies:
					if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - lx, float(e["y"]) - ly).length() < 5.5:
						e["freeze_timer"] = maxf(float(e["freeze_timer"]), 1.8 if bool(e["is_boss"]) else 3.4)
						damage_enemy(e, dmg, "bang", true, 1.5)
		_:
			spawn_sky_beam(px, py, 7.6, 12.0, "#ffd166", "#e2b6ff", "time_clock", 2.2)
			spawn_ground_scar(px, py, 10.5, "rune_array", "#e2b6ff", 5.5)
			player["skill_q_cd"] = float(player["skill_q_cd"]) * 0.5
			player["skill_e_cd"] = float(player["skill_e_cd"]) * 0.5
			player["skill_r_cd"] = float(player["skill_r_cd"]) * 0.5
			player["qi"] = minf(float(st["max_qi"]), float(player["qi"]) + round(float(st["max_qi"]) * 0.35))
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - px, float(e["y"]) - py).length() < 11.5:
					e["freeze_timer"] = maxf(float(e["freeze_timer"]), 1.8 if bool(e["is_boss"]) else 3.6)
					damage_enemy(e, dmg * 0.85, "loi", true, 0.5)
					add_floating_text(float(e["x"]), float(e["y"]), 1.8, "⏳ NGƯNG THỜI GIAN!", "#ffd166", true)

	spawn_shockwave(tx, ty, 9.5, sk["color"], 0.55)
	AudioSynth.play_boss_roar(); add_shake(0.3, 4.8)
	add_floating_text(px, py, 2.0, "✦ %s!" % sk["name"], sk["color"], true)
	toast_requested.emit("✦ %s — %s" % [sk["calligraphy"], sk["desc"]], sk["color"])

func cast_stone_wall() -> void:
	player["meditating"] = false
	if float(player["skill_wall_cd"]) > 0.0 or float(player["qi"]) < 18.0: return
	player["qi"] = float(player["qi"]) - 18.0
	player["cast_anim_timer"] = 0.28
	player["skill_wall_cd"] = 7.5
	var yaw: float = float(player["yaw"])
	var fwd_x := cos(yaw); var fwd_y := sin(yaw)
	var perp_x := -fwd_y; var perp_y := fwd_x
	var built := 0
	var tiles: Array = zmap["tiles"]
	for off in range(-2, 3):
		var tx: int = int(floor(float(player["x"]) + fwd_x * 3.0 + perp_x * float(off)))
		var ty: int = int(floor(float(player["y"]) + fwd_y * 3.0 + perp_y * float(off)))
		if tx <= 2 or tx >= int(zmap["width"]) - 3 or ty <= 2 or ty >= int(zmap["height"]) - 3: continue
		var cur: String = tiles[ty][tx]
		if cur in ["floor", "grass", "road", "snow", "swamp"]:
			temp_walls.append({"tx": tx, "ty": ty, "prev_tile": cur, "timer": 7.0})
			tiles[ty][tx] = "wall_stone"
			_spawn_debris_burst(tx + 0.5, ty + 0.5, "#8c96ab", 3)
			built += 1
	if built > 0:
		AudioSynth.play_forge_clang(); add_shake(0.18, 3.0)
		toast_requested.emit("⛰ THỔ ĐỘN THẠCH BÍCH — Dựng tường đá chặn ma vật!", "#ffd166")

func shatter_destructibles_around(wx: float, wy: float, radius: float) -> void:
	var r := int(ceil(radius))
	var cx := int(floor(wx)); var cy := int(floor(wy))
	var broke := false
	var tiles: Array = zmap["tiles"]
	var pal: String = zmap["meta"]["terrain_palette"]
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var tx := cx + dx; var ty := cy + dy
			if tx <= 2 or tx >= int(zmap["width"]) - 3 or ty <= 2 or ty >= int(zmap["height"]) - 3: continue
			if float(dx * dx + dy * dy) > radius * radius: continue
			var t: String = tiles[ty][tx]
			if t in ["wall_bamboo", "pillar", "wall_ice", "wall_crystal"]:
				tiles[ty][tx] = "snow" if pal == "snow" else ("grass" if pal == "jade" else "floor")
				var col := "#38b56b" if t == "wall_bamboo" else ("#7be6ff" if t == "wall_ice" else ("#c77dff" if t == "wall_crystal" else "#7b879e"))
				_spawn_debris_burst(tx + 0.5, ty + 0.5, col, 6)
				broke = true
	if broke:
		world_dirty = true; add_shake(0.16, 3.2)

func _spawn_debris_burst(wx: float, wy: float, color: String, count: int) -> void:
	for _i in range(count):
		var ang := randf() * TAU
		var spd := 2.5 + randf() * 6.5
		debris.append({"x": wx, "y": wy, "z": 0.8 + randf() * 1.4, "vx": cos(ang) * spd, "vy": sin(ang) * spd, "vz": 3.5 + randf() * 4.5, "rot_x": randf() * 6.0, "rot_y": randf() * 6.0, "size": 0.24 + randf() * 0.22, "color": color, "life": 1.8 + randf() * 0.8})

func trigger_interact() -> void:
	if near_interactable == null: return
	var kind: String = near_interactable["kind"]
	if kind == "npc":
		var npc: Dictionary = near_interactable["npc"]
		active_npc = npc
		advance_quest("talk_npc", 1, npc["id"])
		if npc["role"] == "blacksmith": set_phase("forge")
		elif npc["role"] == "auctioneer" or npc["role"] == "banker": set_phase("trade")
		elif npc["role"] == "stable": set_phase("mounts")
		else: set_phase("npc")
	elif kind == "portal":
		travel_to_zone(near_interactable["target_zone"])
	elif kind == "forge":
		set_phase("forge")
	elif kind == "shrine":
		var st := get_player_stats()
		player["hp"] = float(st["max_hp"]); player["qi"] = float(st["max_qi"]); player["flask_charges"] = int(player["max_flask_charges"])
		AudioSynth.play_level_up()
		toast_requested.emit("Linh Đàn thanh tẩy: Hồi đầy Sinh Lực, Linh Lực & Huyết Đan!", "#45f0a2")
	elif kind == "altar":
		var boss_arch: String = str(zmap["meta"].get("boss_archetype", ""))
		if boss_arch != "":
			var alive := false
			for e in enemies:
				if bool(e["is_boss"]) and float(e["hp"]) > 0.0: alive = true; break
			if not alive:
				var b := spawn_enemy(boss_arch, float(zmap["altar_x"]), float(zmap["altar_y"]), int(zmap["meta"]["order"]), false)
				boss_active = b
				boss_banner_timer = 3.2
				boss_banner_text = "☠ WORLD BOSS %s TÁI XUẤT! ☠" % b["name"]
				AudioSynth.play_boss_roar()
				push_chat("HE_THONG", "World Boss", "☠ %s đã tái xuất tại %s!" % [b["name"], zmap["meta"]["name"]], "#ff3864")

# =========================================================================
# MAIN FIXED/FRAME STEP SIMULATION
# =========================================================================
func step(dt: float) -> void:
	var safe_dt := minf(0.05, dt)
	time_elapsed += safe_dt

	if phase == "title":
		_title_time += safe_dt
		cam_orbit_angle = sin(_title_time * 0.22) * 0.95
		return

	if phase != "playing":
		return

	var plane_id: String = zmap["meta"]["plane_id"]
	var mood := "tranquil" if bool(zmap["meta"]["is_safe_hub"]) else ("war" if (plane_id == "thai_co_tien_cuong" or plane_id == "la_thien_tinh_vuc") else "mystic")
	AudioSynth.update_ambient(safe_dt, boss_active != null or bool(tribulation["active"]), mood)

	if hit_stop_timer > 0.0:
		hit_stop_timer -= safe_dt
		return

	run_time += safe_dt
	if shake_time > 0.0: shake_time = maxf(0.0, shake_time - safe_dt)
	if boss_banner_timer > 0.0: boss_banner_timer = maxf(0.0, boss_banner_timer - safe_dt)
	if not screen_flash.is_empty():
		screen_flash["alpha"] = float(screen_flash["alpha"]) - safe_dt * 0.9
		if float(screen_flash["alpha"]) <= 0.0: screen_flash.clear()

	_update_player(safe_dt)
	_update_fellows(safe_dt)
	_update_flying_swords(safe_dt)
	_update_sword_arrays(safe_dt)
	_update_physics_spells(safe_dt)
	_update_v3_systems(safe_dt)
	_update_enemies(safe_dt)
	_update_projectiles(safe_dt)
	_update_telegraphs(safe_dt)
	_update_loot_and_interactables(safe_dt)
	_update_visual_effects(safe_dt)
	_update_mmo_world_events(safe_dt)

	var target_cx: float = float(player["x"])
	var target_cy: float = float(player["y"])
	if camera_mode == "3d_fp" and phase == "playing" and mouse_world_hit is Vector2:
		var lead := Vector2((mouse_world_hit as Vector2).x - target_cx, (mouse_world_hit as Vector2).y - target_cy)
		var lead_len := lead.length()
		if lead_len > 0.5:
			var lead_clamped := lead.normalized() * minf(3.6, lead_len * 0.26)
			target_cx += lead_clamped.x
			target_cy += lead_clamped.y
		# Smooth automatic gentle orbit when cursor approaches far left/right edges!
		if absf(mouse_screen_norm.x) > 0.82 and absf(mouse_screen_norm.y) < 0.72:
			var edge_dir := signf(mouse_screen_norm.x)
			var edge_strength := clampf((absf(mouse_screen_norm.x) - 0.82) / 0.18, 0.0, 1.0)
			cam_orbit_angle -= edge_dir * edge_strength * 1.45 * safe_dt
	cam_x += (target_cx - cam_x) * minf(1.0, safe_dt * 7.5)
	cam_y += (target_cy - cam_y) * minf(1.0, safe_dt * 7.5)

	_hud_sync_accum += safe_dt
	if _hud_sync_accum >= 0.08:
		_hud_sync_accum = 0.0
		hud_tick.emit()

	_save_accum += safe_dt
	if _save_accum >= 15.0:
		_save_accum = 0.0
		save_character(true)

func _update_mmo_world_events(dt: float) -> void:
	_chat_banter_timer -= dt
	if _chat_banter_timer <= 0.0:
		_chat_banter_timer = 17.0 + randf() * 14.0
		var fname: String = XianxiaData.RANDOM_XIANXIA_NAMES[randi() % XianxiaData.RANDOM_XIANXIA_NAMES.size()]
		var realm: String = XianxiaData.CULTIVATION_REALMS[mini(6, randi() % 6 + 1)]["short"]
		var line: String = XianxiaData.WORLD_CHAT_BANTER[randi() % XianxiaData.WORLD_CHAT_BANTER.size()]
		push_chat("THE_GIOI", "[%s] %s" % [realm, fname], line, "#9ec5ff")
	_camp_respawn_timer -= dt
	if _camp_respawn_timer <= 0.0:
		_camp_respawn_timer = 8.0
		if not bool(tower["active"]):
			_replenish_camps()

func _update_player(dt: float) -> void:
	var st := get_player_stats()
	player["anim_time"] = float(player["anim_time"]) + dt
	for k in ["attack_timer", "cast_anim_timer", "dash_cd", "invuln_timer", "hit_flash", "skill_q_cd", "skill_e_cd", "skill_r_cd", "skill_vortex_cd", "skill_wall_cd", "avatar_active_timer", "avatar_cd", "intent_active_timer", "intent_cd", "giant_form_timer", "air_step_timer"]:
		player[k] = maxf(0.0, float(player[k]) - dt)
	var ghosts: Array = player["ghosts"]
	for i in range(ghosts.size() - 1, -1, -1):
		ghosts[i]["life"] = float(ghosts[i]["life"]) - dt
		if float(ghosts[i]["life"]) <= 0.0: ghosts.remove_at(i)
	if float(player["combo_reset_timer"]) > 0.0:
		player["combo_reset_timer"] = float(player["combo_reset_timer"]) - dt
		if float(player["combo_reset_timer"]) <= 0.0: player["combo_step"] = 0

	if camera_mode == "3d_fp":
		if input_keys.get("Left", false): cam_orbit_angle -= 2.1 * dt
		if input_keys.get("Right", false): cam_orbit_angle += 2.1 * dt
	else:
		if input_keys.get("Left", false): player["yaw"] = float(player["yaw"]) - 2.3 * dt
		if input_keys.get("Right", false): player["yaw"] = float(player["yaw"]) + 2.3 * dt

	var mv := _get_move_vector()
	var manual_moving := mv.length() > 0.01
	if manual_moving and bool(player["meditating"]): player["meditating"] = false

	if bool(player["meditating"]):
		var near_shrine := _is_near_tile("shrine", 6) or _is_near_tile("water", 6)
		player["meditate_bonus"] = 3 if near_shrine else 1
		var mb := float(player["meditate_bonus"])
		player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + float(st["max_hp"]) * 0.1 * dt * mb)
		player["qi"] = minf(float(st["max_qi"]), float(player["qi"]) + float(st["max_qi"]) * 0.18 * dt * mb)
		_meditate_accum += dt
		if _meditate_accum >= 1.0:
			_meditate_accum -= 1.0
			grant_xp(int(round((7.0 + float(player["level"]) * 2.0) * mb)))
			advance_quest("meditate_sec", 1)
			spawn_burst_3d(float(player["x"]), float(player["y"]), 0.35, "#ffd166", 4)
		return

	var qi_regen: float = 8.5 + float(player["dao_stacks"].get("thai_co_linh_hai", 0)) * 4.5
	player["qi"] = minf(float(st["max_qi"]), float(player["qi"]) + qi_regen * dt)
	var nearest = _find_nearest_enemy(float(player["x"]), float(player["y"]), 28.0)

	if bool(player["auto_battle"]) and not manual_moving:
		if float(player["hp"]) < float(st["max_hp"]) * 0.45 and int(player["flask_charges"]) > 0:
			use_flask()
		if nearest != null:
			for el_i in range(XianxiaData.ELEMENT_ORDER.size()):
				var el_key: String = XianxiaData.ELEMENT_ORDER[el_i]
				if XianxiaData.ELEMENTS[el_key]["counters"] == nearest["element"] and el_i != int(player["active_weapon_index"]):
					switch_weapon(el_i); break
			var tang := atan2(float(nearest["y"]) - float(player["y"]), float(nearest["x"]) - float(player["x"]))
			player["yaw"] = float(player["yaw"]) + clampf(normalize_angle(tang - float(player["yaw"])), -dt * 7.0, dt * 7.0)
			var dist := Vector2(float(nearest["x"]) - float(player["x"]), float(nearest["y"]) - float(player["y"])).length()
			if dist > float(get_active_weapon()["attack_range"]) * 0.8:
				mv = Vector2(cos(tang), sin(tang))
			if bool(nearest["is_boss"]) and float(player["avatar_cd"]) <= 0.0 and float(player["avatar_active_timer"]) <= 0.0:
				activate_dharma_avatar()
			if dist < 10.0 and float(player["skill_r_cd"]) <= 0.0 and float(player["qi"]) >= 48.0 and (bool(nearest["is_boss"]) or enemies.size() >= 3):
				cast_skill_r()
			elif dist < 11.0 and float(player["skill_e_cd"]) <= 0.0 and float(player["qi"]) >= 28.0:
				cast_skill_e()
			elif dist < 12.0 and float(player["skill_q_cd"]) <= 0.0 and float(player["qi"]) >= 20.0:
				cast_skill_q()
		elif zmap["camps"].size() > 0:
			var camp: Dictionary = zmap["camps"][0]
			var ang := atan2(float(camp["y"]) - float(player["y"]), float(camp["x"]) - float(player["x"]))
			player["yaw"] = ang; mv = Vector2(cos(ang), sin(ang))

	if float(player["dash_timer"]) > 0.0:
		player["dash_timer"] = float(player["dash_timer"]) - dt
		var art: Dictionary = XianxiaData.MOVEMENT_ARTS.get(player["selected_movement_art"], XianxiaData.MOVEMENT_ARTS["suc_dia"])
		var res := WorldGenerator.move_with_slide(zmap, float(player["x"]), float(player["y"]), float(player["dash_dir_x"]) * 26.0 * float(art["speed_mult"]) * dt, float(player["dash_dir_y"]) * 26.0 * float(art["speed_mult"]) * dt, 0.45)
		player["x"] = res["x"]; player["y"] = res["y"]
		if art["id"] != "suc_dia" and art["id"] != "tinh_khong" and randf() < dt * 22.0 and player["ghosts"].size() < 10:
			player["ghosts"].append({"x": float(player["x"]), "y": float(player["y"]), "z": 0.7, "life": 0.24, "max_life": 0.24, "color": art["trail_color"], "kind": "shadow"})
	elif mv.length() > 0.01:
		var n := mv.normalized()
		player["vx"] = n.x * float(st["move_speed"])
		player["vy"] = n.y * float(st["move_speed"])
		var res := WorldGenerator.move_with_slide(zmap, float(player["x"]), float(player["y"]), float(player["vx"]) * dt, float(player["vy"]) * dt, 0.45)
		player["x"] = res["x"]; player["y"] = res["y"]
		player["facing_dir"] = "left" if (n.x * cos(cam_orbit_angle) - n.y * sin(cam_orbit_angle)) < 0.0 else "right"
		if bool(player["is_mounted"]) and randf() < dt * 14.0:
			var mcol: String = XianxiaData.MOUNTS[player["selected_mount"]]["color"]
			particles.append({"x": float(player["x"]) + (randf() - 0.5) * 0.5, "y": float(player["y"]) + (randf() - 0.5) * 0.5, "z": 0.25, "vx": -float(player["vx"]) * 0.15, "vy": -float(player["vy"]) * 0.15, "vz": 0.6, "color": mcol, "life": 0.35, "max_life": 0.35, "drag": 0.92, "size": 0.3})
	else:
		player["vx"] = 0.0; player["vy"] = 0.0

	if camera_mode == "3d_fp" and not bool(player["auto_battle"]):
		if bool(player["auto_aim"]) and nearest != null and Vector2(float(nearest["x"]) - float(player["x"]), float(nearest["y"]) - float(player["y"])).length() < 12.0:
			player["yaw"] = atan2(float(nearest["y"]) - float(player["y"]), float(nearest["x"]) - float(player["x"]))
		elif manual_moving and not mouse_down_left:
			player["yaw"] = atan2(mv.y, mv.x)
		elif mouse_world_hit is Vector2:
			player["yaw"] = atan2(mouse_world_hit.y - float(player["y"]), mouse_world_hit.x - float(player["x"]))

	var wants_atk := mouse_down_left or (bool(player["auto_battle"]) and nearest != null and Vector2(float(nearest["x"]) - float(player["x"]), float(nearest["y"]) - float(player["y"])).length() <= float(get_active_weapon()["attack_range"]) + 2.4)
	if wants_atk and float(player["attack_timer"]) <= 0.0:
		_perform_primary_slash()

func _perform_primary_slash() -> void:
	var w := get_active_weapon()
	var st := get_player_stats()
	var el_col: String = XianxiaData.ELEMENTS[w["element"]]["color"]
	var w_tier := LootSystem.get_weapon_visual_tier(w)
	var av_on := float(player["avatar_active_timer"]) > 0.0
	var px: float = float(player["x"]); var py: float = float(player["y"])

	var slash_angle: float = float(player["yaw"])
	if bool(player["auto_aim"]):
		var near = _find_nearest_enemy(px, py, float(w["attack_range"]) + 3.5)
		if near != null:
			var ang := atan2(float(near["y"]) - py, float(near["x"]) - px)
			if absf(normalize_angle(ang - slash_angle)) < 0.78:
				slash_angle = ang

	var range_val: float = float(w["attack_range"]) * (1.38 if av_on else 1.0) + 1.2
	var step: int = int(player["combo_step"])
	var arc: float = float(w["attack_arc"]) * (1.3 if step == 2 else 1.08)
	player["attack_timer"] = maxf(0.12, float(w["attack_cooldown"]) / (float(st["attack_speed"]) / 100.0))
	player["combo_reset_timer"] = 1.05
	player["combo_step"] = (step + 1) % 3

	var sect: Dictionary = XianxiaData.SECTS[player["sect"]]
	slashes.append({
		"x": px, "y": py, "angle": slash_angle, "arc": arc, "radius": range_val, "timer": 0.2, "duration": 0.2,
		"color": el_col if player["sect"] == "kiem_ton" else sect["color"], "element": w["element"],
		"combo_step": step, "weapon_tier": w_tier, "is_avatar_boosted": av_on, "sect_style": player["sect"],
	})
	AudioSynth.play_slash(step)

	var hit_any := false
	var combo_mult := 1.45 if step == 2 else (1.14 if step == 1 else 1.0)
	for enemy in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var dist := Vector2(float(enemy["x"]) - px, float(enemy["y"]) - py).length()
		if dist > range_val + float(enemy["radius"]): continue
		var ang := atan2(float(enemy["y"]) - py, float(enemy["x"]) - px)
		if absf(normalize_angle(ang - slash_angle)) <= arc * 0.6 or dist < 2.0:
			hit_any = true
			damage_enemy(enemy, float(st["atk"]) * combo_mult, w["element"], true, 3.8 if step == 2 else 1.8)

	if bool(player["pvp_enabled"]) and MmoClient.connected:
		for rp in MmoClient.remote_players.values():
			if rp["zone_id"] != player["zone_id"] or not bool(rp["pvp_enabled"]): continue
			if Vector2(float(rp["x"]) - px, float(rp["y"]) - py).length() <= range_val + 1.2:
				var pvp_dmg := int(round(float(st["atk"]) * combo_mult * 0.45))
				MmoClient.send_pvp_hit(rp["id"], pvp_dmg, w["element"])
				add_floating_text(float(rp["x"]), float(rp["y"]), 1.4, "⚔ PvP -%d" % pvp_dmg, "#ff3864", true)

	if hit_any:
		player["qi"] = minf(float(st["max_qi"]), float(player["qi"]) + (10.0 if step == 2 else 6.0))

	match player["sect"]:
		"kiem_ton":
			player["extreme_sense_charge"] = mini(100, int(player["extreme_sense_charge"]) + 14)
			projectiles.append({"id": _uid("ks"), "from_player": true, "from_ally": false, "x": px + cos(slash_angle) * 1.1, "y": py + sin(slash_angle) * 1.1, "z": 0.7, "vx": cos(slash_angle) * 25.0, "vy": sin(slash_angle) * 25.0, "radius": 0.85, "dmg": round(float(st["atk"]) * 0.72), "element": w["element"], "glyph": "†", "color": "#ff2a54" if step == 2 else "#ffd166", "pierce": 2, "hit_ids": {}, "life": 0.85, "max_life": 0.85, "homing": true})
		"luyen_hon":
			for off in [-0.18, 0.18]:
				var a: float = slash_angle + float(off)
				projectiles.append({"id": _uid("lh"), "from_player": true, "from_ally": false, "x": px + cos(a) * 0.9, "y": py + sin(a) * 0.9, "z": 0.8, "vx": cos(a) * 18.0, "vy": sin(a) * 18.0, "radius": 0.78, "dmg": round(float(st["atk"]) * 0.48), "element": "huyet", "glyph": "魂", "color": "#c77dff", "pierce": 1, "hit_ids": {}, "life": 1.0, "max_life": 1.0, "homing": true})
		"co_than":
			spawn_shockwave(px + cos(slash_angle) * 2.1, py + sin(slash_angle) * 2.1, 5.6 if (step == 2 or float(player["giant_form_timer"]) > 0.0) else 3.2, "#ff9f1c", 0.34)
			if step == 2 or float(player["giant_form_timer"]) > 0.0:
				spawn_ground_scar(px + cos(slash_angle) * 2.4, py + sin(slash_angle) * 2.4, 4.4 if float(player["giant_form_timer"]) > 0.0 else 3.0, "crack_fire", "#ff9f1c", 3.5)
				shatter_destructibles_around(px + cos(slash_angle) * 2.4, py + sin(slash_angle) * 2.4, 2.6)
				projectiles.append({"id": _uid("cth"), "from_player": true, "from_ally": false, "x": px + cos(slash_angle) * 1.3, "y": py + sin(slash_angle) * 1.3, "z": 0.9, "vx": cos(slash_angle) * 20.0, "vy": sin(slash_angle) * 20.0, "radius": 1.0, "dmg": round(float(st["atk"]) * 0.85), "element": "hoa", "glyph": "★", "color": "#ff9f1c", "pierce": 2, "hit_ids": {}, "life": 0.72, "max_life": 0.72, "homing": false})
		"chu_tuoc":
			for off in [-0.22, 0.0, 0.22]:
				var a: float = slash_angle + float(off)
				projectiles.append({"id": _uid("ct"), "from_player": true, "from_ally": false, "x": px + cos(a), "y": py + sin(a), "z": 0.8, "vx": cos(a) * 22.0, "vy": sin(a) * 22.0, "radius": 0.75, "dmg": round(float(st["atk"]) * 0.44), "element": "hoa", "glyph": "炎", "color": "#ff5400", "pierce": 1, "hit_ids": {}, "life": 0.75, "max_life": 0.75, "homing": false})
		"tuyet_vuc":
			projectiles.append({"id": _uid("tv"), "from_player": true, "from_ally": false, "x": px + cos(slash_angle), "y": py + sin(slash_angle), "z": 0.8, "vx": cos(slash_angle) * 26.0, "vy": sin(slash_angle) * 26.0, "radius": 0.85, "dmg": round(float(st["atk"]) * 0.75), "element": "bang", "glyph": "❄", "color": "#4de8ff", "pierce": 3, "hit_ids": {}, "life": 0.82, "max_life": 0.82, "homing": false})
		_:
			projectiles.append({"id": _uid("cc"), "from_player": true, "from_ally": false, "x": px + cos(slash_angle), "y": py + sin(slash_angle), "z": 0.8, "vx": cos(slash_angle) * 21.0, "vy": sin(slash_angle) * 21.0, "radius": 0.95, "dmg": round(float(st["atk"]) * 0.74), "element": sect["element"], "glyph": "禁", "color": "#ffd166", "pierce": 2, "hit_ids": {}, "life": 0.9, "max_life": 0.9, "homing": false})

	if step == 2 or w_tier >= 3 or av_on:
		if step == 2 or av_on:
			shatter_destructibles_around(px + cos(slash_angle) * 2.5, py + sin(slash_angle) * 2.5, 2.2)
		var gmap := {"kiem_ton": "»", "luyen_hon": "魂", "co_than": "★", "chu_tuoc": "炎", "tuyet_vuc": "❄", "cam_che": "禁"}
		projectiles.append({"id": _uid("qi"), "from_player": true, "from_ally": false, "x": px + cos(slash_angle) * 1.1, "y": py + sin(slash_angle) * 1.1, "z": 0.5, "vx": cos(slash_angle) * 22.0, "vy": sin(slash_angle) * 22.0, "radius": 1.25 if av_on else 0.9, "dmg": round(float(st["atk"]) * (0.72 + float(w_tier) * 0.08)), "element": w["element"], "glyph": gmap.get(player["sect"], "»"), "color": el_col if player["sect"] == "kiem_ton" else sect["color"], "pierce": 2 + (3 if av_on else 0), "hit_ids": {}, "life": 0.78, "max_life": 0.78, "homing": false})

func _update_fellows(dt: float) -> void:
	for fc in fellows:
		fc["anim_time"] = float(fc["anim_time"]) + dt
		fc["attack_cd"] = maxf(0.0, float(fc["attack_cd"]) - dt)
		fc["state_timer"] = float(fc["state_timer"]) - dt
		var en = _find_nearest_enemy(float(fc["x"]), float(fc["y"]), 12.0)
		if en != null and player["zone_id"] != "hang_nhac_son":
			fc["state"] = "fight"
			var d := Vector2(float(en["x"]) - float(fc["x"]), float(en["y"]) - float(fc["y"])).length()
			if d > 4.5:
				var mv := WorldGenerator.move_with_slide(zmap, float(fc["x"]), float(fc["y"]), ((float(en["x"]) - float(fc["x"])) / d) * 4.5 * dt, ((float(en["y"]) - float(fc["y"])) / d) * 4.5 * dt, 0.5)
				fc["x"] = mv["x"]; fc["y"] = mv["y"]
			if float(fc["attack_cd"]) <= 0.0:
				fc["attack_cd"] = 1.7
				var ang := atan2(float(en["y"]) - float(fc["y"]), float(en["x"]) - float(fc["x"]))
				projectiles.append({"id": _uid("ally"), "from_player": true, "from_ally": true, "x": float(fc["x"]), "y": float(fc["y"]), "z": 0.5, "vx": cos(ang) * 16.0, "vy": sin(ang) * 16.0, "radius": 0.7, "dmg": float(16 + int(fc["realm_index"]) * 9), "element": fc["element"], "glyph": "†", "color": XianxiaData.ELEMENTS[fc["element"]]["color"], "pierce": 0, "hit_ids": {}, "life": 1.1, "max_life": 1.1, "homing": false})
			continue
		if float(fc["state_timer"]) <= 0.0:
			if randf() < 0.32:
				fc["state"] = "meditate"; fc["state_timer"] = 6.0 + randf() * 6.0; fc["vx"] = 0.0; fc["vy"] = 0.0
			else:
				fc["state"] = "roam"; fc["state_timer"] = 3.5 + randf() * 4.0
				var ang := randf() * TAU; fc["vx"] = cos(ang) * 2.6; fc["vy"] = sin(ang) * 2.6
		if fc["state"] == "roam":
			var mv := WorldGenerator.move_with_slide(zmap, float(fc["x"]), float(fc["y"]), float(fc["vx"]) * dt, float(fc["vy"]) * dt, 0.5)
			fc["x"] = mv["x"]; fc["y"] = mv["y"]
			if bool(mv["collided"]): fc["vx"] = -float(fc["vx"]); fc["vy"] = -float(fc["vy"])

func damage_enemy(enemy: Dictionary, raw_dmg: float, element: String, allow_crit: bool, knockback: float = 1.6) -> void:
	if float(enemy["hp"]) <= 0.0: return
	var st := get_player_stats()
	var el_mult := XianxiaData.get_element_multiplier(element, enemy["element"])
	var is_counter := el_mult > 1.2
	el_mult = (el_mult + float(st["element_bonus"]) / 100.0) if is_counter else (el_mult * (1.0 + float(st["element_bonus"]) / 320.0))
	var is_crit := allow_crit and (randf() * 100.0 < float(st["crit_chance"]))
	var final_dmg: int = maxi(1, int(round(raw_dmg * el_mult * (float(st["crit_mult"]) / 100.0 if is_crit else 1.0) * (0.92 + randf() * 0.16))))
	enemy["hp"] = float(enemy["hp"]) - float(final_dmg)
	enemy["hit_flash"] = 0.12
	if bool(enemy["is_boss"]) and MmoClient.connected and allow_crit:
		MmoClient.send_boss_hit(player["zone_id"], enemy["archetype"], final_dmg)
	if not bool(enemy["is_boss"]) and knockback > 0.0:
		var ang := atan2(float(enemy["y"]) - float(player["y"]), float(enemy["x"]) - float(player["x"]))
		var km := WorldGenerator.move_with_slide(zmap, float(enemy["x"]), float(enemy["y"]), cos(ang) * knockback * 0.22, sin(ang) * knockback * 0.22, float(enemy["radius"]) * 0.5)
		enemy["x"] = km["x"]; enemy["y"] = km["y"]
	if allow_crit and int(st["lifesteal"]) > 0:
		player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + float(maxi(1, int(round(float(final_dmg) * float(st["lifesteal"]) / 100.0)))))
	var tag := ("KHẮC! -%d" % final_dmg) if is_counter else (("BẠO! -%d" % final_dmg) if is_crit else ("-%d" % final_dmg))
	var col: String = "#ffd166" if is_counter else ("#ff52a8" if is_crit else str(XianxiaData.ELEMENTS[element]["color"]))
	add_floating_text(float(enemy["x"]), float(enemy["y"]), 1.1, tag, col, is_crit or is_counter)
	spawn_burst_3d(float(enemy["x"]), float(enemy["y"]), 0.55, XianxiaData.ELEMENTS[element]["color"], 10 if is_crit else 5)
	AudioSynth.play_hit(is_crit, is_counter)
	if is_crit or is_counter:
		hit_stop_timer = maxf(hit_stop_timer, 0.028)
		add_shake(0.1, 3.2 if is_crit else 2.0)
	if float(enemy["hp"]) <= 0.0:
		_on_enemy_killed(enemy)

func _on_enemy_killed(enemy: Dictionary) -> void:
	player["kills"] = int(player["kills"]) + 1
	meta["total_kills"] = int(meta.get("total_kills", 0)) + 1
	advance_quest("kill_any", 1)
	var bkeys := ["kim", "moc", "thuy", "hoa", "tho"]
	var gel: String = bkeys[(int(player["kills"]) + int(zmap["meta"]["order"])) % 5]
	player["tian_ni_bead"][gel] = int(player["tian_ni_bead"][gel]) + (5 if bool(enemy["is_boss"]) else (2 if bool(enemy["is_elite"]) else 1))
	spawn_burst_3d(float(enemy["x"]), float(enemy["y"]), 0.6, XianxiaData.ELEMENTS[enemy["element"]]["color"], 34 if bool(enemy["is_boss"]) else 12)
	if bool(enemy["is_boss"]):
		spawn_shockwave(float(enemy["x"]), float(enemy["y"]), 14.0, "#ffd166", 0.8)
		spawn_sky_beam(float(enemy["x"]), float(enemy["y"]), 2.4, 28.0, "#ffd166", "#ffffff", "pillar", 1.4)

	var bbonus := 1.5 if time_of_day == "blood_moon" else 1.0
	var ex: float = float(enemy["x"]); var ey: float = float(enemy["y"])
	ground_loot.append({"id": _uid("xp"), "x": ex, "y": ey, "kind": "xp", "value": int(round(float(enemy["xp_value"]) * bbonus)), "bob_phase": 0.0})
	ground_loot.append({"id": _uid("bc"), "x": ex + (randf() - 0.5) * 1.1, "y": ey + (randf() - 0.5) * 1.1, "kind": "bac", "value": int(round(float(enemy["bac_value"]) * bbonus)), "bob_phase": 0.5})
	ground_loot.append({"id": _uid("st"), "x": ex + (randf() - 0.5) * 1.2, "y": ey + (randf() - 0.5) * 1.2, "kind": "stone", "value": int(round(float(enemy["stone_value"]) * bbonus)), "bob_phase": 1.0})
	if bool(enemy["is_elite"]) or bool(enemy["is_boss"]) or randf() < 0.28:
		ground_loot.append({"id": _uid("sl"), "x": ex + (randf() - 0.5), "y": ey + (randf() - 0.5), "kind": "soul", "value": 6 if bool(enemy["is_boss"]) else (2 if bool(enemy["is_elite"]) else 1), "bob_phase": 2.0})
	if randf() < (1.0 if bool(enemy["is_boss"]) else (0.65 if bool(enemy["is_elite"]) else 0.18)):
		for _i in range(2 if bool(enemy["is_boss"]) else 1):
			var g := LootSystem.generate_gear_item(int(zmap["meta"]["order"]), "", "", "", bool(enemy["is_boss"]), bool(enemy["is_elite"]))
			ground_loot.append({"id": _uid("gr"), "x": ex + (randf() - 0.5) * 2.0, "y": ey + (randf() - 0.5) * 2.0, "kind": "gear", "value": 1, "item": g, "bob_phase": 0.0})

	if bool(enemy["is_boss"]):
		boss_active = null
		meta["total_bosses_defeated"] = int(meta.get("total_bosses_defeated", 0)) + 1
		var trung_bonus := maxi(1, int(zmap["meta"]["order"]) / 2)
		player["wallet"]["trung_linh"] += trung_bonus
		if not player["defeated_bosses"].has(enemy["archetype"]):
			player["defeated_bosses"].append(enemy["archetype"])
		advance_quest("kill_boss", 1, enemy["archetype"])
		add_shake(0.5, 7.0)
		screen_flash = {"color": "#ffd166", "alpha": 0.28}
		AudioSynth.play_level_up(); save_character(true)
		push_chat("HE_THONG", "Thế Giới Thông Báo", "✦ [%s] trảm diệt ĐẠI NĂNG %s! (+%d Trung Linh)" % [player["name"], enemy["name"], trung_bonus], "#ffd166")
		toast_requested.emit("TRẢM DIỆT ĐẠI NĂNG %s! (+%d Trung Linh)" % [enemy["name"], trung_bonus], "#ffd166")
	_check_and_unlock_titles()

func _update_flying_swords(dt: float) -> void:
	var st := get_player_stats()
	var el: String = get_active_weapon()["element"]
	var el_col: String = XianxiaData.ELEMENTS[el]["color"]
	var gmap := {"kiem_ton": "†", "luyen_hon": "魂", "co_than": "★", "chu_tuoc": "炎", "tuyet_vuc": "❄", "cam_che": "禁"}
	for i in range(flying_swords.size()):
		var sw: Dictionary = flying_swords[i]
		sw["angle"] = float(sw["angle"]) + dt * 3.0
		sw["color"] = el_col
		var off: float = float(sw["angle"]) + (float(i) / float(maxi(1, flying_swords.size()))) * TAU
		sw["x"] = float(player["x"]) + cos(off) * float(sw["dist"])
		sw["y"] = float(player["y"]) + sin(off) * float(sw["dist"])
		sw["z"] = 0.7 + sin(time_elapsed * 4.0 + float(i)) * 0.14
		sw["attack_cd"] = float(sw["attack_cd"]) - dt
		if float(sw["attack_cd"]) <= 0.0:
			var tgt = _find_nearest_enemy(float(sw["x"]), float(sw["y"]), 13.0)
			if tgt != null:
				sw["attack_cd"] = 1.2
				var ang := atan2(float(tgt["y"]) - float(sw["y"]), float(tgt["x"]) - float(sw["x"]))
				projectiles.append({"id": _uid("fs"), "from_player": true, "from_ally": false, "x": float(sw["x"]), "y": float(sw["y"]), "z": float(sw["z"]), "vx": cos(ang) * 20.0, "vy": sin(ang) * 20.0, "radius": 0.75, "dmg": round(float(st["atk"]) * 0.65), "element": el, "glyph": gmap.get(player["sect"], "†"), "color": XianxiaData.SECTS[player["sect"]]["color"], "pierce": 1, "hit_ids": {}, "life": 0.95, "max_life": 0.95, "homing": true})

func _update_sword_arrays(dt: float) -> void:
	var st := get_player_stats()
	var mult := 1.0 + float(player["dao_stacks"].get("thai_co_linh_hai", 0)) * 0.25
	for i in range(sword_arrays.size() - 1, -1, -1):
		var arr: Dictionary = sword_arrays[i]
		arr["timer"] = float(arr["timer"]) - dt
		arr["tick_timer"] = float(arr["tick_timer"]) - dt
		if float(arr["tick_timer"]) <= 0.0:
			arr["tick_timer"] = 0.35
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - float(arr["x"]), float(e["y"]) - float(arr["y"])).length() <= float(arr["radius"]) + float(e["radius"]):
					damage_enemy(e, round(float(st["atk"]) * 0.88 * mult), arr["element"], true, 0.4)
		if float(arr["timer"]) <= 0.0: sword_arrays.remove_at(i)

func _update_enemies(dt: float) -> void:
	boss_active = null
	var px: float = float(player["x"]); var py: float = float(player["y"])
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if float(e["hp"]) <= 0.0: enemies.remove_at(i); continue
		e["anim_time"] = float(e["anim_time"]) + dt
		e["hit_flash"] = maxf(0.0, float(e["hit_flash"]) - dt)
		e["attack_timer"] = maxf(0.0, float(e["attack_timer"]) - dt)
		if float(e["freeze_timer"]) > 0.0:
			e["freeze_timer"] = maxf(0.0, float(e["freeze_timer"]) - dt)
			continue
		var dx := px - float(e["x"]); var dy := py - float(e["y"])
		var dist := Vector2(dx, dy).length()
		if bool(e["is_boss"]) and dist < 24.0:
			boss_active = e
			if not _boss_intro_shown.has(e["id"]):
				_boss_intro_shown[e["id"]] = true
				var col: String = XianxiaData.ELEMENTS[e["element"]]["color"]
				trigger_space_distortion(col, "#120514", 0.72, 2.8, "ĐẠI NĂNG GIÁ LÂM · %s" % e["name"].to_upper(), "%s — UY ÁP TRẤN ÁP THIÊN ĐỊA!" % e["boss_title"], col)
				spawn_sky_beam(float(e["x"]), float(e["y"]), 2.8, 30.0, col, "#ffffff", "pillar", 1.6)
				spawn_shockwave(float(e["x"]), float(e["y"]), 16.0, col, 0.85)
				spawn_ground_scar(float(e["x"]), float(e["y"]), 8.5, "rune_array", col, 10.0)
				AudioSynth.play_boss_roar(); add_shake(0.5, 7.0)

		if float(zmap["safe_radius"]) > 0.0 and Vector2(px - float(zmap["spawn_x"]), py - float(zmap["spawn_y"])).length() < float(zmap["safe_radius"]):
			continue
		if dist > (22.0 if bool(e["is_boss"]) else 14.0): continue
		var intent_slow := 0.42 if (float(player["intent_active_timer"]) > 0.0 and (player["selected_intent"] == "tue_nguyet" or player["selected_intent"] == "sinh_tu")) else 1.0

		if bool(e["is_boss"]) and int(e["phase"]) == 1 and float(e["hp"]) <= float(e["max_hp"]) * 0.5:
			e["phase"] = 2; e["speed"] = float(e["speed"]) * 1.18
			AudioSynth.play_boss_roar()
			toast_requested.emit("☠ %s bước vào GIAI ĐOẠN 2 CUỒNG BẠO!" % e["name"], "#ff3864")
		if bool(e["is_boss"]):
			e["special_timer"] = float(e["special_timer"]) - dt
			if float(e["special_timer"]) <= 0.0:
				_trigger_boss_special(e)
				e["special_timer"] = 3.2 if int(e["phase"]) == 2 else 4.6
		if e["state"] == "windup":
			e["windup_timer"] = float(e["windup_timer"]) - dt
			if float(e["windup_timer"]) <= 0.0:
				_execute_enemy_attack(e, dx, dy, dist)
				e["state"] = "chase"; e["attack_timer"] = float(e["attack_cd"])
			continue
		if dist <= float(e["attack_range"]) and float(e["attack_timer"]) <= 0.0:
			e["state"] = "windup"; e["windup_timer"] = float(e["windup_duration"])
		elif dist > minf(float(e["attack_range"]) * 0.75, 2.2):
			var mv := WorldGenerator.move_with_slide(zmap, float(e["x"]), float(e["y"]), (dx / maxf(0.01, dist)) * float(e["speed"]) * intent_slow * dt, (dy / maxf(0.01, dist)) * float(e["speed"]) * intent_slow * dt, 0.6)
			e["x"] = mv["x"]; e["y"] = mv["y"]

func _execute_enemy_attack(e: Dictionary, dx: float, dy: float, dist: float) -> void:
	if float(e["attack_range"]) > 5.5:
		var base_ang := atan2(dy, dx)
		var count := (5 if int(e["phase"]) == 2 else 3) if bool(e["is_boss"]) else 1
		for i in range(count):
			var ang := base_ang + (0.0 if count == 1 else (float(i) - float(count - 1) * 0.5) * 0.22)
			projectiles.append({"id": _uid("ep"), "from_player": false, "from_ally": false, "x": float(e["x"]) + cos(ang) * 0.8, "y": float(e["y"]) + sin(ang) * 0.8, "z": 0.45, "vx": cos(ang) * 11.0, "vy": sin(ang) * 11.0, "radius": 0.75, "dmg": float(e["atk"]), "element": e["element"], "glyph": "●", "color": XianxiaData.ELEMENTS[e["element"]]["color"], "pierce": 0, "hit_ids": {}, "life": 2.2, "max_life": 2.2, "homing": false})
	elif dist <= float(e["attack_range"]) + 1.3:
		damage_player(float(e["atk"]), e["element"])

func _trigger_boss_special(boss: Dictionary) -> void:
	var col: String = XianxiaData.ELEMENTS[boss["element"]]["color"]
	if randf() < 0.5:
		var cnt := 3 if int(boss["phase"]) == 2 else 2
		for i in range(cnt):
			var tx: float = float(player["x"]) if i == 0 else (float(player["x"]) + (randf() - 0.5) * 10.0)
			var ty: float = float(player["y"]) if i == 0 else (float(player["y"]) + (randf() - 0.5) * 10.0)
			telegraphs.append({"id": _uid("bt"), "x": tx, "y": ty, "radius": 3.3, "timer": 1.15, "duration": 1.15, "dmg": int(round(float(boss["atk"]) * 1.3)), "element": boss["element"], "from_player": false, "color": col, "triggered": false})
	else:
		var bolts := 12 if int(boss["phase"]) == 2 else 8
		for i in range(bolts):
			var ang := time_elapsed + (float(i) / float(bolts)) * TAU
			projectiles.append({"id": _uid("br"), "from_player": false, "from_ally": false, "x": float(boss["x"]), "y": float(boss["y"]), "z": 0.45, "vx": cos(ang) * 9.5, "vy": sin(ang) * 9.5, "radius": 0.75, "dmg": round(float(boss["atk"]) * 0.9), "element": boss["element"], "glyph": "◎", "color": col, "pierce": 0, "hit_ids": {}, "life": 2.6, "max_life": 2.6, "homing": false})
		AudioSynth.play_boss_roar()

func damage_player(raw_dmg: float, element: String) -> void:
	if float(player["invuln_timer"]) > 0.0: return
	player["meditating"] = false
	var st := get_player_stats()
	var av_def: Dictionary = XianxiaData.DHARMA_AVATARS[player["selected_avatar"]]
	var av_lv: int = maxi(1, int(player["avatar_levels"].get(player["selected_avatar"], 1)))
	var av_reduce: float = maxf(0.2, 1.0 - float(int(av_def["dmg_reduce_pct"]) + (av_lv - 1) * 2) / 100.0) if float(player["avatar_active_timer"]) > 0.0 else 1.0
	var mitigated: float = maxf(3.0, round((raw_dmg - float(st["def"]) * 0.55) * av_reduce))
	player["hp"] = maxf(0.0, float(player["hp"]) - mitigated)
	player["invuln_timer"] = 0.45; player["hit_flash"] = 0.25
	add_shake(0.22, 5.0); screen_flash = {"color": "#ff2244", "alpha": 0.24}
	AudioSynth.play_player_hurt()
	spawn_burst_3d(float(player["x"]), float(player["y"]), 0.5, XianxiaData.ELEMENTS[element]["color"], 6)
	if float(player["hp"]) <= 0.0:
		save_character(true); set_phase("gameover")

func revive_at_sect_hub() -> void:
	var st := get_player_stats()
	player["hp"] = float(st["max_hp"]); player["qi"] = float(st["max_qi"]); player["flask_charges"] = int(player["max_flask_charges"])
	tower["active"] = false
	travel_to_zone("hang_nhac_son")
	toast_requested.emit("Nguyên thần hồi phục tại Hằng Nhạc Tiên Sơn!", "#45f0a2")

func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - dt
		if float(pr["life"]) <= 0.0: projectiles.remove_at(i); continue
		if bool(pr["homing"]) and bool(pr["from_player"]):
			var tgt = _find_nearest_enemy(float(pr["x"]), float(pr["y"]), 13.0)
			if tgt != null:
				var des := atan2(float(tgt["y"]) - float(pr["y"]), float(tgt["x"]) - float(pr["x"]))
				var cur := atan2(float(pr["vy"]), float(pr["vx"]))
				var spd := Vector2(float(pr["vx"]), float(pr["vy"])).length()
				var nxt := cur + clampf(normalize_angle(des - cur), -dt * 8.0, dt * 8.0)
				pr["vx"] = cos(nxt) * spd; pr["vy"] = sin(nxt) * spd
		pr["x"] = float(pr["x"]) + float(pr["vx"]) * dt
		pr["y"] = float(pr["y"]) + float(pr["vy"]) * dt
		if not WorldGenerator.is_walkable(zmap, float(pr["x"]), float(pr["y"]), 0.22):
			if bool(pr["from_player"]) and (pr["glyph"] == "»" or pr["glyph"] == ")"):
				shatter_destructibles_around(float(pr["x"]), float(pr["y"]), 1.8)
			spawn_burst_3d(float(pr["x"]), float(pr["y"]), float(pr["z"]), pr["color"], 3)
			projectiles.remove_at(i); continue
		if bool(pr["from_player"]):
			var consumed := false
			for e in enemies:
				if float(e["hp"]) <= 0.0 or pr["hit_ids"].has(e["id"]): continue
				if Vector2(float(e["x"]) - float(pr["x"]), float(e["y"]) - float(pr["y"])).length() <= float(e["radius"]) + float(pr["radius"]):
					pr["hit_ids"][e["id"]] = true
					damage_enemy(e, float(pr["dmg"]), pr["element"], not bool(pr["from_ally"]), 1.1)
					if int(pr["pierce"]) <= 0: consumed = true; break
					pr["pierce"] = int(pr["pierce"]) - 1
			if consumed: projectiles.remove_at(i)
		elif Vector2(float(player["x"]) - float(pr["x"]), float(player["y"]) - float(pr["y"])).length() <= 0.8 + float(pr["radius"]):
			damage_player(float(pr["dmg"]), pr["element"])
			projectiles.remove_at(i)

func _update_telegraphs(dt: float) -> void:
	for i in range(telegraphs.size() - 1, -1, -1):
		var t: Dictionary = telegraphs[i]
		t["timer"] = float(t["timer"]) - dt
		if float(t["timer"]) <= 0.0 and not bool(t["triggered"]):
			t["triggered"] = true
			spawn_burst_3d(float(t["x"]), float(t["y"]), 0.4, t["color"], 14)
			if bool(t["from_player"]):
				for e in enemies:
					if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - float(t["x"]), float(e["y"]) - float(t["y"])).length() <= float(t["radius"]) + float(e["radius"]):
						damage_enemy(e, float(t["dmg"]), t["element"], true, 2.2)
			elif Vector2(float(player["x"]) - float(t["x"]), float(player["y"]) - float(t["y"])).length() <= float(t["radius"]):
				damage_player(float(t["dmg"]), t["element"])
			telegraphs.remove_at(i)

func _update_loot_and_interactables(dt: float) -> void:
	var st := get_player_stats()
	var px: float = float(player["x"]); var py: float = float(player["y"])
	for i in range(ground_loot.size() - 1, -1, -1):
		var lo: Dictionary = ground_loot[i]
		lo["bob_phase"] = float(lo["bob_phase"]) + dt * 4.0
		var dx := px - float(lo["x"]); var dy := py - float(lo["y"])
		var dist := Vector2(dx, dy).length()
		if dist < 8.0 and dist > 0.05:
			lo["x"] = float(lo["x"]) + (dx / dist) * 15.0 * dt
			lo["y"] = float(lo["y"]) + (dy / dist) * 15.0 * dt
		if dist < 1.4:
			match lo["kind"]:
				"xp": grant_xp(int(lo["value"]))
				"bac": player["wallet"]["bac"] += int(lo["value"])
				"stone": player["wallet"]["ha_linh"] += int(lo["value"])
				"soul": player["wallet"]["soul_shards"] += int(lo["value"])
				"hp": player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + float(lo["value"]))
				"gear":
					if lo.has("item"):
						var it: Dictionary = lo["item"]
						player["inventory"].push_front(it)
						if player["inventory"].size() > 32: player["inventory"].pop_back()
						toast_requested.emit("Nhặt [%s] %s — Bấm [I] xem" % [XianxiaData.RARITY_META[it["rarity"]]["name"], it["name"]], XianxiaData.RARITY_META[it["rarity"]]["color"])
			AudioSynth.play_pickup(lo["kind"] == "gear" or lo["kind"] == "soul")
			ground_loot.remove_at(i)

	near_interactable = null
	for npc in zmap.get("npcs", []):
		if Vector2(float(npc["x"]) - px, float(npc["y"]) - py).length() < 3.8:
			near_interactable = {"kind": "npc", "npc": npc, "label": "[X] Đối thoại: %s (%s)" % [npc["name"], npc["title"]]}
			break
	if near_interactable == null:
		for pt in zmap.get("portals", []):
			if Vector2(float(pt["x"]) - px, float(pt["y"]) - py).length() < 3.6:
				near_interactable = {"kind": "portal", "target_zone": pt["target_zone"], "label": "[X] %s" % pt["label"]}
				break
	var tx := int(floor(px)); var ty := int(floor(py))
	var tiles: Array = zmap["tiles"]
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cx := tx + dx; var cy := ty + dy
			if cy < 0 or cy >= int(zmap["height"]) or cx < 0 or cx >= int(zmap["width"]): continue
			var t: String = tiles[cy][cx]
			if t == "chest" and Vector2(cx + 0.5 - px, cy + 0.5 - py).length() < 2.2:
				tiles[cy][cx] = "chest_open"
				AudioSynth.play_pickup(true)
				var g := LootSystem.generate_gear_item(int(zmap["meta"]["order"]), "", "", "", false, true)
				player["inventory"].push_front(g)
				player["wallet"]["ha_linh"] += 40 + int(zmap["meta"]["order"]) * 16
				player["wallet"]["bac"] += 120 + int(zmap["meta"]["order"]) * 40
				toast_requested.emit("Mở Bảo Rương cổ nhận [%s], Bạc & Hạ Linh!" % g["name"], "#ffd166")
			elif near_interactable == null and t == "forge":
				near_interactable = {"kind": "forge", "label": "[X] hoặc [B] Mở Lò Thiên Hỏa (-20% Linh Thạch)"}
			elif near_interactable == null and t == "shrine":
				near_interactable = {"kind": "shrine", "label": "[X] Thanh Tẩy Linh Đàn (Hoặc [P] Tọa Thiền 3x Tu Vi)"}
			elif near_interactable == null and t == "altar" and str(zmap["meta"]["boss_archetype"]) != "":
				var boss_alive := false
				for e in enemies:
					if bool(e["is_boss"]) and float(e["hp"]) > 0.0: boss_alive = true; break
				if not boss_alive:
					near_interactable = {"kind": "altar", "label": "[X] Triệu Hồi World Boss %s" % zmap["meta"]["boss_name"]}

func _is_near_tile(kind: String, radius: int) -> bool:
	var tx := int(floor(float(player["x"]))); var ty := int(floor(float(player["y"])))
	var tiles: Array = zmap["tiles"]
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cx := tx + dx; var cy := ty + dy
			if cy >= 0 and cy < int(zmap["height"]) and cx >= 0 and cx < int(zmap["width"]) and tiles[cy][cx] == kind:
				return true
	return false

func grant_xp(amount: int) -> void:
	var bead_mult := 1.0 + float(int(player["tian_ni_bead"].get("spring_tier", 1)) - 1) * 0.2
	player["xp"] = int(player["xp"]) + int(round(float(amount) * bead_mult))
	if int(player["xp"]) >= int(player["xp_next"]):
		player["xp"] = int(player["xp"]) - int(player["xp_next"])
		player["level"] = int(player["level"]) + 1
		player["xp_next"] = int(round(float(player["xp_next"]) * 1.28 + 35.0))
		var new_realm := XianxiaData.get_realm_for_level(int(player["level"]))
		if new_realm > int(player["realm_index"]):
			player["tribulation_pending_realm"] = new_realm
			var r: Dictionary = XianxiaData.CULTIVATION_REALMS[new_realm]
			push_chat("HE_THONG", "Thiên Kiếp", "⚡ Tu Vi viên mãn! Bấm [F4] để Độ Kiếp đột phá %s!" % r["name"], "#e2b6ff")
			toast_requested.emit("⚡ Đủ điều kiện Độ Kiếp lên %s! Bấm [F4]!" % r["name"], "#e2b6ff")
		var st := get_player_stats()
		player["hp"] = float(st["max_hp"]); player["qi"] = float(st["max_qi"])
		AudioSynth.play_level_up()
		var eligible: Array = []
		for u in XianxiaData.DAO_UPGRADES:
			if int(player["dao_stacks"].get(u["id"], 0)) < int(u["max_stacks"]):
				eligible.append(u)
		eligible.shuffle()
		pending_level_choices = eligible.slice(0, 3)
		if not pending_level_choices.is_empty() and phase == "playing":
			set_phase("levelup")

func _update_visual_effects(dt: float) -> void:
	for i in range(slashes.size() - 1, -1, -1):
		slashes[i]["timer"] = float(slashes[i]["timer"]) - dt
		if float(slashes[i]["timer"]) <= 0.0: slashes.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] = float(pt["life"]) - dt
		pt["x"] = float(pt["x"]) + float(pt["vx"]) * dt
		pt["y"] = float(pt["y"]) + float(pt["vy"]) * dt
		pt["z"] = maxf(0.05, float(pt["z"]) + float(pt["vz"]) * dt)
		pt["vz"] = float(pt["vz"]) - 4.5 * dt
		var d_fac := pow(float(pt["drag"]), dt * 60.0)
		pt["vx"] = float(pt["vx"]) * d_fac; pt["vy"] = float(pt["vy"]) * d_fac
		if float(pt["life"]) <= 0.0: particles.remove_at(i)
	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["life"] = float(ft["life"]) - dt
		ft["z"] = float(ft["z"]) + dt * 0.9
		ft["y"] = float(ft["y"]) + float(ft["vy"]) * dt * 0.25
		if float(ft["life"]) <= 0.0: floating_texts.remove_at(i)

func _update_physics_spells(dt: float) -> void:
	var st := get_player_stats()
	for i in range(black_holes.size() - 1, -1, -1):
		var bh: Dictionary = black_holes[i]
		bh["timer"] = float(bh["timer"]) - dt
		bh["tick_timer"] = float(bh["tick_timer"]) - dt
		for e in enemies:
			if float(e["hp"]) <= 0.0: continue
			var dx := float(bh["x"]) - float(e["x"]); var dy := float(bh["y"]) - float(e["y"])
			var d := Vector2(dx, dy).length()
			if d < float(bh["radius"]) and d > 0.4:
				var pull := (3.2 if bool(e["is_boss"]) else 9.5) * dt
				var mv := WorldGenerator.move_with_slide(zmap, float(e["x"]), float(e["y"]), (dx / d) * pull, (dy / d) * pull, 0.5)
				e["x"] = mv["x"]; e["y"] = mv["y"]
		if float(bh["tick_timer"]) <= 0.0:
			bh["tick_timer"] = 0.42
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - float(bh["x"]), float(e["y"]) - float(bh["y"])).length() < float(bh["radius"]):
					damage_enemy(e, round(float(st["atk"]) * 0.55), "loi", false, 0.0)
		if float(bh["timer"]) <= 0.0:
			spawn_burst_3d(float(bh["x"]), float(bh["y"]), 1.0, "#d28aff", 22)
			add_shake(0.32, 5.5); AudioSynth.play_skill("r")
			for e in enemies:
				if float(e["hp"]) > 0.0 and Vector2(float(e["x"]) - float(bh["x"]), float(e["y"]) - float(bh["y"])).length() < float(bh["radius"]):
					damage_enemy(e, round(float(st["atk"]) * 2.3), "loi", true, 5.0)
			black_holes.remove_at(i)

	for i in range(debris.size() - 1, -1, -1):
		var db: Dictionary = debris[i]
		db["life"] = float(db["life"]) - dt
		db["x"] = float(db["x"]) + float(db["vx"]) * dt
		db["y"] = float(db["y"]) + float(db["vy"]) * dt
		db["z"] = float(db["z"]) + float(db["vz"]) * dt
		db["vz"] = float(db["vz"]) - 14.0 * dt
		if float(db["z"]) < 0.16:
			db["z"] = 0.16; db["vz"] = absf(float(db["vz"])) * 0.42
			db["vx"] = float(db["vx"]) * 0.72; db["vy"] = float(db["vy"]) * 0.72
		db["rot_x"] = float(db["rot_x"]) + dt * 7.0; db["rot_y"] = float(db["rot_y"]) + dt * 5.0
		if float(db["life"]) <= 0.0: debris.remove_at(i)

	for i in range(temp_walls.size() - 1, -1, -1):
		var tw: Dictionary = temp_walls[i]
		tw["timer"] = float(tw["timer"]) - dt
		if float(tw["timer"]) <= 0.0:
			zmap["tiles"][int(tw["ty"])][int(tw["tx"])] = tw["prev_tile"]
			_spawn_debris_burst(int(tw["tx"]) + 0.5, int(tw["ty"]) + 0.5, "#7c879c", 3)
			temp_walls.remove_at(i)

func _update_v3_systems(dt: float) -> void:
	var st := get_player_stats()
	var px: float = float(player["x"]); var py: float = float(player["y"])
	day_cycle_timer += dt
	if day_cycle_timer >= 65.0:
		day_cycle_timer = 0.0; cycle_time_of_day()

	if player["active_pet"] != "none":
		if player["active_pet"] == "bang_ho_pet":
			player["qi"] = minf(float(st["max_qi"]), float(player["qi"]) + 3.5 * dt)
		_pet_attack_timer -= dt
		if _pet_attack_timer <= 0.0:
			var tgt = _find_nearest_enemy(px, py, 13.0)
			if tgt != null:
				_pet_attack_timer = 1.45
				var pet: Dictionary = XianxiaData.PETS[player["active_pet"]]
				var pet_lv: int = maxi(1, int(player["pet_levels"].get(player["active_pet"], 1)))
				var ang := atan2(float(tgt["y"]) - py, float(tgt["x"]) - px)
				projectiles.append({"id": _uid("pet"), "from_player": true, "from_ally": false, "x": px, "y": py, "z": 1.5, "vx": cos(ang) * 20.0, "vy": sin(ang) * 20.0, "radius": 0.75, "dmg": round(float(st["atk"]) * (0.58 + float(pet_lv - 1) * 0.09)), "element": pet["element"], "glyph": "†" if player["active_pet"] == "kiem_linh" else "●", "color": pet["color"], "pierce": 1, "hit_ids": {}, "life": 1.0, "max_life": 1.0, "homing": true})

	for hn in herb_nodes:
		if float(hn["respawn_timer"]) > 0.0:
			hn["respawn_timer"] = maxf(0.0, float(hn["respawn_timer"]) - dt); continue
		if Vector2(float(hn["x"]) - px, float(hn["y"]) - py).length() < 1.8:
			hn["respawn_timer"] = 40.0
			var hid: String = hn["herb_id"]
			player["herbs"][hid] = int(player["herbs"].get(hid, 0)) + 1
			AudioSynth.play_pickup(true)
			spawn_burst_3d(float(hn["x"]), float(hn["y"]), 0.7, XianxiaData.HERBS[hid]["color"], 8)
			add_floating_text(float(hn["x"]), float(hn["y"]), 1.1, "+1 %s" % XianxiaData.HERBS[hid]["name"], XianxiaData.HERBS[hid]["color"], true)

	if bool(tribulation["active"]):
		tribulation["strike_timer"] = float(tribulation["strike_timer"]) - dt
		if float(tribulation["strike_timer"]) <= 0.0:
			tribulation["strike_timer"] = 1.2
			tribulation["strikes_left"] = int(tribulation["strikes_left"]) - 1
			var raw_dmg := int(round(float(st["max_hp"]) * 0.14 * (0.5 if bool(tribulation["shield_used"]) else 1.0)))
			var sx := px + (randf() - 0.5) * 2.6; var sy := py + (randf() - 0.5) * 2.6
			telegraphs.append({"id": _uid("trib"), "x": sx, "y": sy, "radius": 2.8, "timer": 0.65, "duration": 0.65, "dmg": raw_dmg, "element": "loi", "from_player": false, "color": "#e2b6ff", "triggered": false})
			spawn_sky_beam(sx, sy, 1.5, 28.0, "#c77dff", "#ffffff", "lightning", 0.72)
			spawn_ground_scar(sx, sy, 3.2, "lightning_burn", "#d28aff", 5.0)
			spawn_shockwave(sx, sy, 4.8, "#e2b6ff", 0.45)
			AudioSynth.play_thunder_strike(); add_shake(0.28, 5.5)
			screen_flash = {"color": "#e2b6ff", "alpha": 0.26}
			if int(tribulation["strikes_left"]) <= 0:
				tribulation["active"] = false
				player["realm_index"] = int(tribulation["target_realm_index"])
				player["tribulation_pending_realm"] = -1
				player["tribulation_cleared_count"] = int(player["tribulation_cleared_count"]) + 1
				player["perm_bonus_atk"] += 15; player["perm_bonus_hp"] += 75
				var r: Dictionary = XianxiaData.CULTIVATION_REALMS[int(player["realm_index"])]
				var st2 := get_player_stats()
				player["hp"] = float(st2["max_hp"]); player["qi"] = float(st2["max_qi"])
				trigger_space_distortion("#ffd166", "#2b1e08", 0.78, 3.2, "KIM QUANG QUÁN ĐỈNH · %s" % r["name"].to_upper(), "ĐỘ KIẾP THÀNH CÔNG (+15 ATK · +75 HP VĨNH VIỄN!)", "#ffd166")
				spawn_sky_beam(px, py, 3.2, 32.0, "#ffd166", "#ffffff", "pillar", 2.4)
				spawn_shockwave(px, py, 16.0, "#ffd166", 0.9)
				spawn_ground_scar(px, py, 10.0, "rune_array", "#ffd166", 8.0)
				AudioSynth.play_level_up()
				screen_flash = {"color": r["color"], "alpha": 0.42}
				var msg := "⚡ ĐỘ KIẾP THÀNH CÔNG! [%s] chính thức chứng đạo %s (+15 ATK, +75 HP vĩnh viễn)!" % [player["name"], r["name"].to_upper()]
				push_chat("HE_THONG", "Thiên Đạo", msg, r["color"])
				MmoClient.broadcast_event(msg, r["color"])
				toast_requested.emit(msg, r["color"])
				_check_and_unlock_titles(); save_character(true)

	if float(player["intent_active_timer"]) > 0.0:
		_intent_tick_timer -= dt
		if _intent_tick_timer <= 0.0:
			_intent_tick_timer = 0.8
			var intent: Dictionary = XianxiaData.INTENTS.get(player["selected_intent"], XianxiaData.INTENTS["sat_luc"])
			if intent["id"] == "sinh_tu":
				player["hp"] = minf(float(st["max_hp"]), float(player["hp"]) + round(float(st["max_hp"]) * 0.04))
			var near = _find_nearest_enemy(px, py, 13.5)
			if near != null:
				var sdmg: float = roundf(float(st["atk"]) * 0.92)
				if intent["id"] == "cuc_canh" or intent["id"] == "loi_dinh":
					spawn_sky_beam(float(near["x"]), float(near["y"]), 1.0, 22.0, intent["color"], "#ffffff", "lightning", 0.5)
					damage_enemy(near, sdmg, "loi", true, 1.2)
				else:
					spawn_sky_beam(float(near["x"]), float(near["y"]), 0.9, 16.0, intent["color"], "#ffffff", "giant_sword", 0.5)
					damage_enemy(near, sdmg, "huyet", true, 1.2)

	for i in range(summons.size() - 1, -1, -1):
		var sm: Dictionary = summons[i]
		sm["life"] = float(sm["life"]) - dt; sm["anim_time"] = float(sm["anim_time"]) + dt
		sm["attack_cd"] = maxf(0.0, float(sm["attack_cd"]) - dt)
		if float(sm["life"]) <= 0.0: summons.remove_at(i); continue
		var tgt = _find_nearest_enemy(float(sm["x"]), float(sm["y"]), 16.0)
		if tgt != null:
			var dx := float(tgt["x"]) - float(sm["x"]); var dy := float(tgt["y"]) - float(sm["y"])
			var d := Vector2(dx, dy).length()
			if d > 1.8:
				sm["vx"] = (dx / d) * 7.8; sm["vy"] = (dy / d) * 7.8
				var mv := WorldGenerator.move_with_slide(zmap, float(sm["x"]), float(sm["y"]), float(sm["vx"]) * dt, float(sm["vy"]) * dt, 0.4)
				sm["x"] = mv["x"]; sm["y"] = mv["y"]
			elif float(sm["attack_cd"]) <= 0.0:
				sm["attack_cd"] = 0.85
				damage_enemy(tgt, float(sm["atk"]), sm["element"], false, 1.0)
				spawn_burst_3d(float(tgt["x"]), float(tgt["y"]), 0.9, sm["color"], 6)
		else:
			var dx := px - float(sm["x"]); var dy := py - float(sm["y"])
			var d := Vector2(dx, dy).length()
			if d > 4.2:
				sm["vx"] = (dx / d) * 6.5; sm["vy"] = (dy / d) * 6.5
				sm["x"] = float(sm["x"]) + float(sm["vx"]) * dt; sm["y"] = float(sm["y"]) + float(sm["vy"]) * dt

	for arr in [ground_scars, sky_beams, shockwaves]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i]["timer"] = float(arr[i]["timer"]) - dt
			if float(arr[i]["timer"]) <= 0.0: arr.remove_at(i)
	if bool(space_distortion["active"]):
		space_distortion["timer"] = float(space_distortion["timer"]) - dt
		if float(space_distortion["timer"]) <= 0.0: space_distortion["active"] = false

	if bool(tower["active"]):
		var all_dead := true
		for e in enemies:
			if float(e["hp"]) > 0.0: all_dead = false; break
		if all_dead:
			tower["cleared_timer"] = float(tower["cleared_timer"]) + dt
			if float(tower["cleared_timer"]) >= 1.5:
				tower["cleared_timer"] = 0.0
				var cur_fl: int = int(tower["floor"])
				player["tower_best_floor"] = maxi(int(player["tower_best_floor"]), cur_fl)
				player["wallet"]["ha_linh"] += 45 + cur_fl * 15
				if cur_fl % 3 == 0:
					player["wallet"]["trung_linh"] += 1
					var drop := LootSystem.generate_gear_item(cur_fl + 2, "", "", "than" if cur_fl >= 9 else "tien", true)
					player["inventory"].push_front(drop)
					toast_requested.emit("🗼 Vượt Tầng %d! Thưởng +1 Trung Linh & [%s]!" % [cur_fl, drop["name"]], "#ff52a8")
				tower["floor"] = cur_fl + 1
				_spawn_tower_floor(int(tower["floor"]))
				AudioSynth.play_level_up()
				toast_requested.emit("🗼 THÁP TRẤN MA — TẦNG %d!" % int(tower["floor"]), "#ffd166")

	var aw := get_active_weapon()
	MmoClient.tick_send_state(dt, player, float(st["max_hp"]), aw["element"], LootSystem.get_weapon_visual_tier(aw), not slashes.is_empty())

func _find_nearest_enemy(x: float, y: float, max_range: float) -> Variant:
	var best: Variant = null
	var best_d2 := max_range * max_range
	for e in enemies:
		if float(e["hp"]) <= 0.0: continue
		var d2 := (float(e["x"]) - x) * (float(e["x"]) - x) + (float(e["y"]) - y) * (float(e["y"]) - y)
		if d2 < best_d2:
			best_d2 = d2; best = e
	return best

func add_shake(duration: float, intensity: float) -> void:
	shake_time = maxf(shake_time, duration)
	shake_intensity = maxf(shake_intensity, intensity)

func spawn_burst_3d(x: float, y: float, z: float, color: String, count: int) -> void:
	for _i in range(count):
		var ang := randf() * TAU
		var spd := 2.0 + randf() * 8.0
		var life := 0.25 + randf() * 0.35
		particles.append({"x": x, "y": y, "z": z, "vx": cos(ang) * spd, "vy": sin(ang) * spd, "vz": 1.5 + randf() * 3.2, "color": color, "life": life, "max_life": life, "drag": 0.9, "size": 0.28})

func add_floating_text(x: float, y: float, z: float, text: String, color: String, bold: bool = false) -> void:
	floating_texts.append({"x": x, "y": y, "z": z, "vy": -1.4, "text": text, "color": color, "life": 0.85, "max_life": 0.85, "bold": bold})
