class_name Overlay2D
extends Control
## Crisp 2D projected overlay for 3D nameplates, HP bars, floating damage, interact prompts & calligraphy banners

var renderer: WorldRenderer3D = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if renderer == null or GameState.phase == "title":
		return
	var font := ThemeDB.fallback_font
	var sz := get_viewport_rect().size
	var p: Dictionary = GameState.player

	# 1. Player glowing title + realm nameplate
	var py_off := 3.9 if bool(p["is_mounted"]) else (5.2 if float(p["giant_form_timer"]) > 0.0 else 2.85)
	var phead := renderer.project_world_to_screen(float(p["x"]), py_off, float(p["y"]))
	if bool(phead["visible"]):
		var pos: Vector2 = phead["pos"]
		var tdef: Dictionary = XianxiaData.TITLES.get(p["selected_title"], XianxiaData.TITLES["hang_nhac_de_tu"])
		var rdef: Dictionary = XianxiaData.CULTIVATION_REALMS[clampi(int(p["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]
		_draw_centered_text(font, pos + Vector2(0, -16), "« %s »" % tdef["name"], 13, Color(tdef["color"]))
		_draw_centered_text(font, pos, "[%s] %s" % [rdef["short"], p["name"]], 12, Color(rdef["color"]))

	# 2. Remote Online Players
	for rp in MmoClient.remote_players.values():
		if rp["zone_id"] != GameState.zmap["id"]: continue
		var pr := renderer.project_world_to_screen(float(rp["x"]), 3.6 if bool(rp["is_mounted"]) else 2.65, float(rp["y"]))
		if not bool(pr["visible"]): continue
		var rshort: String = XianxiaData.CULTIVATION_REALMS[clampi(int(rp["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]["short"]
		var tag := ("⚔ [PvP] " if bool(rp["pvp_enabled"]) else "✦ ") + "[%s] %s" % [rshort, rp["name"]]
		_draw_centered_text(font, pr["pos"], tag, 12, Color("#ff4d6d") if bool(rp["pvp_enabled"]) else Color("#45f0a2"))

	# 3. NPC labels
	for npc in GameState.zmap.get("npcs", []):
		var pr := renderer.project_world_to_screen(float(npc["x"]), 2.55, float(npc["y"]))
		if not bool(pr["visible"]): continue
		var pos: Vector2 = pr["pos"]
		_draw_centered_text(font, pos, npc["name"], 13, Color(npc["color"]))
		_draw_centered_text(font, pos + Vector2(0, 14), "[%s]" % npc["title"], 10, Color("#b9c8e3"))

	# 4. Enemies HP Bars & Boss tags
	for e in GameState.enemies:
		if float(e["hp"]) <= 0.0: continue
		var is_boss := bool(e["is_boss"])
		var pr := renderer.project_world_to_screen(float(e["x"]), 5.1 if is_boss else 2.35, float(e["y"]))
		if not bool(pr["visible"]): continue
		var pos: Vector2 = pr["pos"]
		var bw := 148.0 if is_boss else 58.0
		draw_rect(Rect2(pos.x - bw * 0.5, pos.y, bw, 7.0), Color(0.03, 0.04, 0.08, 0.85))
		var bar_col := Color("#4de8ff") if float(e["freeze_timer"]) > 0.0 else (Color("#ff3864") if is_boss else Color(XianxiaData.ELEMENTS[e["element"]]["color"]))
		var frac := clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
		draw_rect(Rect2(pos.x - bw * 0.5 + 1.0, pos.y + 1.0, (bw - 2.0) * frac, 5.0), bar_col)
		if is_boss or bool(e["is_elite"]):
			var lbl := ("[%s] %s" % [e["boss_title"], e["name"]]) if (is_boss and str(e["boss_title"]) != "") else str(e["name"])
			_draw_centered_text(font, pos + Vector2(0, -6), lbl, 12, Color("#ffd166") if is_boss else Color("#f2f6ff"))

	# 5. Floating Damage Numbers
	for ft in GameState.floating_texts:
		var pr := renderer.project_world_to_screen(float(ft["x"]), float(ft["z"]) + 1.45, float(ft["y"]))
		if not bool(pr["visible"]): continue
		var alpha := clampf(float(ft["life"]) / maxf(0.05, float(ft["max_life"])), 0.0, 1.0)
		var c := Color(ft["color"]); c.a = alpha
		_draw_centered_text(font, pr["pos"], ft["text"], 17 if bool(ft["bold"]) else 13, c)

	# 6. Active World Boss Top Bar
	if GameState.boss_active != null and float(GameState.boss_active["hp"]) > 0.0:
		var b: Dictionary = GameState.boss_active
		var bw := minf(520.0, sz.x * 0.45)
		var bx := (sz.x - bw) * 0.5; var by := 124.0
		draw_rect(Rect2(bx - 6, by - 22, bw + 12, 42), Color(0.04, 0.03, 0.08, 0.82))
		_draw_centered_text(font, Vector2(sz.x * 0.5, by - 5), "☠ %s · %s (%d / %d)" % [b["name"], b["boss_title"], int(ceil(float(b["hp"]))), int(b["max_hp"])], 13, Color("#ffd166"))
		draw_rect(Rect2(bx, by + 2, bw, 12), Color(0.12, 0.04, 0.08, 0.95))
		draw_rect(Rect2(bx + 1, by + 3, (bw - 2) * clampf(float(b["hp"]) / maxf(1.0, float(b["max_hp"])), 0.0, 1.0), 10), Color("#ff3864"))

	# 7. Near Interactable Prompt
	if GameState.near_interactable != null and GameState.phase == "playing":
		var lbl := str(GameState.near_interactable["label"])
		var pw := maxf(280.0, float(lbl.length()) * 8.2 + 32.0)
		var rect := Rect2((sz.x - pw) * 0.5, sz.y - 165.0, pw, 30.0)
		draw_rect(rect, Color(0.04, 0.07, 0.14, 0.86))
		draw_rect(rect, Color("#ffd166"), false, 1.5)
		_draw_centered_text(font, Vector2(sz.x * 0.5, sz.y - 145.0), lbl, 13, Color("#fff4cc"))

	# 8. Roblox-Anime Edge Speed-Lines + Calligraphy Ultimate Banner (center stays 100% clear!)
	var sd: Dictionary = GameState.space_distortion
	if bool(sd["active"]) and float(sd["timer"]) > 0.0:
		var alpha := clampf(float(sd["timer"]) / maxf(0.35, float(sd["max_timer"]) * 0.45), 0.0, 1.0)
		var c := Color(sd["calligraphy_color"])
		var pal := AnimeVfxMeshes.get_palette_for_color(c)
		var center := sz * 0.5
		var max_r := center.length()
		var t_now := GameState.time_elapsed
		for i in range(28):
			var a := (float(i) / 28.0) * TAU + sin(t_now * 9.0 + float(i)) * 0.04
			var inner_r := max_r * (0.64 + 0.12 * sin(float(i) * 3.7 + t_now * 14.0))
			var p1 := center + Vector2(cos(a), sin(a)) * inner_r
			var p2 := center + Vector2(cos(a), sin(a)) * (max_r * 1.05)
			var lc: Color = pal["outer"] if i % 2 == 0 else pal["inner"]
			lc.a = alpha * 0.62
			draw_line(p1, p2, lc, 3.0 if i % 3 == 0 else 1.8)
		if str(sd["calligraphy_text"]) != "":
			draw_rect(Rect2(0, 0, sz.x, 38.0), Color(0.02, 0.02, 0.05, alpha * 0.72))
			draw_rect(Rect2(0, sz.y - 38.0, sz.x, 38.0), Color(0.02, 0.02, 0.05, alpha * 0.72))
			c.a = alpha
			_draw_centered_text(font, Vector2(sz.x * 0.5, sz.y * 0.22), sd["calligraphy_text"], 28, c)
			var sc_col := Color(pal["inner"].r, pal["inner"].g, pal["inner"].b, alpha * 0.95)
			_draw_centered_text(font, Vector2(sz.x * 0.5, sz.y * 0.22 + 26.0), sd["calligraphy_sub"], 13, sc_col)

	# 9. Crisp Subtle Screen Flash (capped at 0.16 alpha so skills NEVER wash out!)
	if not GameState.screen_flash.is_empty():
		var fc := Color(GameState.screen_flash["color"])
		fc.a = clampf(float(GameState.screen_flash["alpha"]) * 0.45, 0.0, 0.16)
		draw_rect(Rect2(Vector2.ZERO, sz), fc)

func _draw_centered_text(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := Vector2(pos.x - w * 0.5, pos.y)
	draw_string(font, p + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.02, 0.03, 0.06, color.a * 0.9))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
