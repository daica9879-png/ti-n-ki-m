class_name MmorpgHubUI
extends Control
## Unified AAA MMORPG Sanctuary Hub ([U] or interacting [G] with any of the 7 Town NPCs!):
##   1. Rèn Khí 6 Phẩm (Phàm -> Thái Cổ Thần Binh) & Trang Bị
##   2. Luyện Đan Dược & Triệu Hoán Tọa Kỵ [H]
##   3. Thông Thiên Tháp (Endless Tower Wave Challenge)
##   4. Kho Model 3D AAA (assets/aaa_drops/) + Hot-Reload [O] + Lưu/Nạp Game!

var _world_manager: Node = null
var _player: Node = null
var _stones_lbl: Label = null
var _gear_box: VBoxContainer = null
var _tower_lbl: Label = null
var _drops_lbl: Label = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	Events.npc_interaction_requested.connect(_on_npc_interact)

func bind(wm: Node, p: Node) -> void:
	_world_manager = wm
	_player = p
	refresh()

func _on_npc_interact(_id: String, npc_name: String, _role: String) -> void:
	visible = true
	refresh()
	Events.notification_pushed.emit("Đang hội thoại cùng %s..." % npc_name)

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.74)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -460
	panel.offset_right = 460
	panel.offset_top = -285
	panel.offset_bottom = 285
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.96)
	sb.border_color = Color(0.92, 0.76, 0.34, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 20; sb.content_margin_right = 20
	sb.content_margin_top = 16; sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := Label.new()
	title.text = "✦ ĐẠP THIÊN TIÊN PHỦ — RÈN KHÍ · LUYỆN ĐAN · THÔNG THIÊN THÁP · AAA DROPS [U] ✦"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = " Đóng [U] "
	close_btn.pressed.connect(func(): visible = false)
	hdr.add_child(close_btn)

	_stones_lbl = Label.new()
	_stones_lbl.add_theme_font_size_override("font_size", 14)
	_stones_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.86))
	root_v.add_child(_stones_lbl)

	root_v.add_child(HSeparator.new())

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root_v.add_child(cols)

	# LEFT COLUMN: 6-Rarity Equipment, Forge & Alchemy
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	cols.add_child(left_v)

	var l_hdr := Label.new()
	l_hdr.text = "◈ TRANG BỊ 6 PHẨM · RÈN KHÍ & LUYỆN ĐAN"
	l_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48))
	left_v.add_child(l_hdr)

	_gear_box = VBoxContainer.new()
	_gear_box.add_theme_constant_override("separation", 6)
	left_v.add_child(_gear_box)

	var btn_forge := Button.new()
	btn_forge.text = "⚒ Rèn Pháp Bảo Ngẫu Nhiên 6 Phẩm (80 Linh Thạch)"
	btn_forge.custom_minimum_size = Vector2(0, 38)
	btn_forge.pressed.connect(func(): GameState.forge_random_gear(80); refresh())
	left_v.add_child(btn_forge)

	var btn_pill := Button.new()
	btn_pill.text = "⚗ Luyện Cửu Chuyển Linh Đan (+42% Tu Vi & Full HP · 50 Đá)"
	btn_pill.custom_minimum_size = Vector2(0, 38)
	btn_pill.pressed.connect(func(): GameState.brew_cultivation_pill(50); refresh())
	left_v.add_child(btn_pill)

	var btn_mount := Button.new()
	btn_mount.text = "🐎 Triệu Hoán / Thu Hồi Tọa Kỵ Linh Mã [H]"
	btn_mount.custom_minimum_size = Vector2(0, 36)
	btn_mount.pressed.connect(func():
		if _player and _player.has_method("toggle_mount"):
			_player.call("toggle_mount")
		visible = false
	)
	left_v.add_child(btn_mount)

	# RIGHT COLUMN: Endless Tower + AAA 3D Asset Drop Hot-Reload + Save/Load!
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	cols.add_child(right_v)

	var r_hdr := Label.new()
	r_hdr.text = "◈ THÔNG THIÊN THÁP · KHO MODEL AAA & LƯU GAME"
	r_hdr.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
	right_v.add_child(r_hdr)

	_tower_lbl = Label.new()
	_tower_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tower_lbl.add_theme_font_size_override("font_size", 13)
	right_v.add_child(_tower_lbl)

	var btn_tower := Button.new()
	btn_tower.text = "🗼 Khiêu Chiến Thông Thiên Tháp (Triệu Hồi Đợt Quái Tầng Mới!)"
	btn_tower.custom_minimum_size = Vector2(0, 38)
	btn_tower.pressed.connect(_start_tower_floor)
	right_v.add_child(btn_tower)

	right_v.add_child(HSeparator.new())

	_drops_lbl = Label.new()
	_drops_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drops_lbl.add_theme_font_size_override("font_size", 12)
	_drops_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.96))
	right_v.add_child(_drops_lbl)

	var btn_reload := Button.new()
	btn_reload.text = "🔄 Quét & Hot-Reload Model .GLB AAA Ngay [O]"
	btn_reload.custom_minimum_size = Vector2(0, 36)
	btn_reload.pressed.connect(func():
		if _world_manager and _world_manager.has_method("hot_reload_aaa_models"):
			_world_manager.call("hot_reload_aaa_models")
		refresh()
	)
	right_v.add_child(btn_reload)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	right_v.add_child(save_row)

	var btn_save := Button.new()
	btn_save.text = "💾 Lưu Tiến Trình"
	btn_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_save.custom_minimum_size = Vector2(0, 36)
	btn_save.pressed.connect(func():
		var zid := String(_world_manager.current_zone_id) if _world_manager else "thanh_truc_dong_phu"
		SaveManager.save_game(zid)
		Events.notification_pushed.emit("✦ Đã lưu toàn bộ Cảnh Giới, Trang Bị & Đạo Lộ! ✦")
	)
	save_row.add_child(btn_save)

	var btn_load := Button.new()
	btn_load.text = "📂 Nạp Bản Lưu"
	btn_load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_load.custom_minimum_size = Vector2(0, 36)
	btn_load.pressed.connect(func():
		var d := SaveManager.load_game()
		if not d.is_empty():
			if _world_manager and d.has("zone_id"):
				_world_manager.call("load_zone_immediate", String(d["zone_id"]), "")
			Events.notification_pushed.emit("✦ Đã nạp bản lưu Tu Tiên thành công! ✦")
			refresh()
		else:
			Events.notification_pushed.emit("Chưa có file lưu game!")
	)
	save_row.add_child(btn_load)

func _start_tower_floor() -> void:
	GameState.tower_current_floor += 1
	GameState.tower_best_floor = maxi(GameState.tower_best_floor, GameState.tower_current_floor)
	GameState.spirit_stones += 35
	GameState.add_qi(120.0)
	visible = false
	var bt := get_tree().current_scene.get_node_or_null("BeastTideManager")
	if bt and bt.has_method("start_beast_tide"):
		bt.call("start_beast_tide")
	Events.notification_pushed.emit("🗼 THÔNG THIÊN THÁP TẦNG %d — Diệt Quái Nhận +35 Linh Thạch & Tu Vi!" % GameState.tower_current_floor)

func refresh() -> void:
	if _stones_lbl:
		_stones_lbl.text = "Cảnh Giới: %s  |  Linh Thạch: %d  |  ATK: %d · HP: %d · Giáp: %d" % [
			GameState.get_display_realm_name(), GameState.spirit_stones,
			int(GameState.get_atk()), int(GameState.get_max_hp()), int(GameState.player_stats.armor)
		]
	if _gear_box:
		for c in _gear_box.get_children():
			c.queue_free()
		for k in ["weapon", "robe", "artifact"]:
			var g: Dictionary = GameState.equipped_gear.get(k, {})
			var rk := String(g.get("rarity", "pham"))
			var col_hex := String(GameState.RARITIES.get(rk, {}).get("color", "#ffffff"))
			var lbl := Label.new()
			lbl.text = "• [%s] %s  (+%d ATK / +%d HP / +%d Giáp)" % [
				k.to_upper(), String(g.get("name", "Trống")), int(g.get("atk", 0)), int(g.get("hp", 0)), int(g.get("armor", 0))
			]
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", Color(col_hex))
			_gear_box.add_child(lbl)
	if _tower_lbl:
		_tower_lbl.text = "Tầng Thông Thiên Tháp hiện tại: %d  (Kỷ lục cao nhất: Tầng %d)" % [GameState.tower_current_floor, GameState.tower_best_floor]
	if _drops_lbl:
		var found := AssetDropRegistry.scan_available_drops()
		_drops_lbl.text = "Thư mục thả model AAA: c:/dev/tutien-25d/assets/aaa_drops/\nĐã nạp tự động: %d / %d slot AAA (.glb)\n%s" % [
			found.size(), AssetDropRegistry.DROP_MAP.size(),
			("Đang dùng model AAA: " + ", ".join(found)) if not found.is_empty() else "(Chưa thả file mới — đang chạy trọn bộ 24-xương & 45 model PBR tích hợp sẵn!)"
		]
