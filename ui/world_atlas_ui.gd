class_name WorldAtlasUI
extends Control
## Giới Đồ Đa Giới ([N]) — Interactive 4-Tier World Map & Fast Teleport Atlas!
## Shows all 5 Small/Medium/Large zones with Size badges, Recommended Realms, 1-click Teleport,
## and a Sandbox Preview toggle for the Cosmic Gate realm lock.

var _world_manager: Node = null
var _list_box: VBoxContainer = null
var _lock_btn: CheckButton = null
var _current_zone_lbl: Label = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func bind_world_manager(wm: Node) -> void:
	_world_manager = wm
	refresh()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -430
	panel.offset_right = 430
	panel.offset_top = -275
	panel.offset_bottom = 275
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.96)
	sb.border_color = Color(0.84, 0.68, 0.30, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	# Header Row
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := Label.new()
	title.text = "✦ CỬU UYÊN TINH HẢI ĐỒ — GIỚI ĐỒ TRUYỀN TỐNG [N] ✦"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = " Đóng [N] "
	close_btn.pressed.connect(func(): visible = false)
	hdr.add_child(close_btn)

	# Subheader + Realm Lock Toggle (Section 6 Q1 approved!)
	var sub_row := HBoxContainer.new()
	root_v.add_child(sub_row)
	_current_zone_lbl = Label.new()
	_current_zone_lbl.text = "Đang ở: ..."
	_current_zone_lbl.add_theme_font_size_override("font_size", 14)
	_current_zone_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.88))
	_current_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(_current_zone_lbl)

	_lock_btn = CheckButton.new()
	_lock_btn.text = "Khóa Cảnh Giới Cổng Vũ Trụ"
	_lock_btn.button_pressed = false
	_lock_btn.toggled.connect(_on_lock_toggled)
	sub_row.add_child(_lock_btn)

	var sep := HSeparator.new()
	root_v.add_child(sep)

	# Scrollable 5-Zone Cards
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)

func _on_lock_toggled(pressed: bool) -> void:
	if _world_manager != null and "enforce_realm_gate" in _world_manager:
		_world_manager.enforce_realm_gate = pressed
		Events.notification_pushed.emit("Đã BẬT khóa cảnh giới Cổng Truyền Tống" if pressed else "Chế Độ Tự Do Duyệt Map: Mở khóa mọi Cổng & Vũ Trụ!")
		refresh()

func refresh() -> void:
	if _list_box == null or _world_manager == null:
		return
	for c in _list_box.get_children():
		c.queue_free()

	var cur_id: String = String(_world_manager.current_zone_id)
	var zones: Array = _world_manager.get_all_zones()
	var locked_mode: bool = bool(_world_manager.enforce_realm_gate)
	if _lock_btn:
		_lock_btn.set_pressed_no_signal(locked_mode)

	for z in zones:
		var zid: String = String(z.get("id", ""))
		var zname: String = String(z.get("name", zid))
		if zid == cur_id:
			_current_zone_lbl.text = "Vị trí hiện tại: %s  (%s)" % [zname, String(z.get("size_label", ""))]

		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.10, 0.16, 0.22, 0.94) if zid == cur_id else Color(0.07, 0.09, 0.14, 0.92)
		csb.border_color = Color(0.36, 0.96, 0.84) if zid == cur_id else Color(0.30, 0.36, 0.46, 0.65)
		csb.set_border_width_all(2 if zid == cur_id else 1)
		csb.set_corner_radius_all(6)
		csb.content_margin_left = 14
		csb.content_margin_right = 14
		csb.content_margin_top = 8
		csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = "%s  —  [%s]  ·  %s" % [zname, String(z.get("size_label", "")), String(z.get("tier_label", ""))]
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56) if String(z.get("biome", "")) == "cosmic_battlefield" else Color(0.90, 0.96, 1.0))
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = "Đề xuất: %s  |  %s" % [String(z.get("recommended_realm_name", "")), String(z.get("description", ""))]
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.85))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, 38)
		var req_tier := int(z.get("recommended_realm", 0))
		if zid == cur_id:
			btn.text = "ĐANG Ở ĐÂY"
			btn.disabled = true
		elif locked_mode and GameState.realm_tier < req_tier:
			btn.text = "Cần Cảnh %d" % (req_tier + 1)
			btn.disabled = true
		else:
			btn.text = "✦ Truyền Tống"
			btn.pressed.connect(func():
				visible = false
				_world_manager.travel_to_zone(zid, "")
			)
		row.add_child(btn)
