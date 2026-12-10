class_name SectCultivationMenu
extends PanelContainer
## Interactive Combinatorial Cultivation Menu ([K] / [Tab]):
## Freely combine 5 Supreme Sects + 20 COMPLETELY UNIQUE Skills (5 Dash x 5 Q x 5 E x 5 R)
## + 6 Dao Paths + 6 Constitutions + 8 Core Manuals + 4 Methods = 7,920,000+ Playable Paths!

var _vbox: VBoxContainer = null
var _summary_lbl: Label = null
var _sect_row: HBoxContainer = null
var _path_opt: OptionButton = null
var _const_opt: OptionButton = null
var _manual_opt: OptionButton = null
var _dash_opt: OptionButton = null
var _q_opt: OptionButton = null
var _e_opt: OptionButton = null
var _r_opt: OptionButton = null

func _ready() -> void:
	visible = false
	anchors_preset = Control.PRESET_CENTER_RIGHT
	offset_left = -465.0
	offset_top = -310.0
	offset_right = -16.0
	offset_bottom = 300.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.12, 0.92)
	style.border_color = Color(0.92, 0.78, 0.36, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 6)
	add_child(_vbox)

	var title := Label.new()
	title.text = "✦ VẠN ĐẠO QUY NGUYÊN — 5 THẾ LỰC & 20 CHIÊU RIÊNG ([K] Đóng) ✦"
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(title)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 11)
	_summary_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_vbox.add_child(_summary_lbl)

	var sect_lbl := Label.new()
	sect_lbl.text = "1. NGŨ ĐẠI ĐỈNH CẤP THẾ LỰC (Đổi Ngoại Hình 3D + Phi Kiếm + 4 Chiêu Riêng):"
	sect_lbl.add_theme_font_size_override("font_size", 11)
	_vbox.add_child(sect_lbl)

	_sect_row = HBoxContainer.new()
	_sect_row.add_theme_constant_override("separation", 4)
	_vbox.add_child(_sect_row)

	var b := GameState.builder
	if b != null:
		var sects := b.get_supreme_sects()
		for i in range(sects.size()):
			var s: Dictionary = sects[i]
			var btn := Button.new()
			var sp := String(s.get("name", "")).split(" ")
			btn.text = sp[0] + " " + (sp[1] if sp.size() > 1 else "")
			btn.add_theme_font_size_override("font_size", 11)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var idx := i
			btn.pressed.connect(func() -> void:
				GameState.switch_supreme_sect(idx)
				refresh_from_state()
			)
			_sect_row.add_child(btn)

		_path_opt = _add_selector("2. Đạo Lộ Tu Hành:", b.techs_data.get("dao_paths", []), "dao_path")
		_const_opt = _add_selector("3. Linh Mạch & Căn Cốt:", b.techs_data.get("constitutions", []), "constitution")
		_manual_opt = _add_selector("4. Tâm Pháp Chủ Tu:", b.techs_data.get("core_manuals", []), "manual")
		_dash_opt = _add_selector("5. Chiêu Thân Pháp [Shift/RClick] (5 Chiêu Riêng):", b.techs_data.get("dash_skills", []), "slot_dash")
		_q_opt = _add_selector("6. Chiêu Công Kích [Q] (5 Chiêu Riêng):", b.techs_data.get("q_skills", []), "slot_q")
		_e_opt = _add_selector("7. Chiêu Bí Thuật [E] (5 Chiêu Riêng):", b.techs_data.get("e_skills", []), "slot_e")
		_r_opt = _add_selector("8. Tuyệt Kỹ Trấn Phái [R] (5 Chiêu Riêng):", b.techs_data.get("r_skills", []), "slot_r")

	Events.build_changed.connect(func(_s: Dictionary, _sum: String) -> void: refresh_from_state())
	refresh_from_state()

func _add_selector(label_text: String, items: Array, axis: String) -> OptionButton:
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 11)
	_vbox.add_child(l)

	var opt := OptionButton.new()
	for idx in range(items.size()):
		var it: Dictionary = items[idx]
		opt.add_item(String(it.get("name", it.get("id", ""))), idx)
		opt.set_item_metadata(idx, String(it.get("id", "")))
	opt.item_selected.connect(func(sel: int) -> void:
		GameState.customize_build(axis, String(opt.get_item_metadata(sel)))
	)
	_vbox.add_child(opt)
	return opt

func refresh_from_state() -> void:
	var b := GameState.builder
	if b == null:
		return
	var sect := b.get_current_sect()
	_summary_lbl.text = "%s (%s) · %d Chiêu Độc Lập | %d+ Nhánh Phối Ghép\nHP %d · ATK %d · Giáp %d · Phá Thế %.0f%% · Độn %.0fm" % [
		String(sect.get("name", "")),
		String(sect.get("outfit", {}).get("name", "")),
		b.get_total_unique_skills(),
		b.get_total_build_permutations(),
		int(GameState.get_max_hp()),
		int(GameState.get_atk()),
		int(GameState.player_stats.armor),
		GameState.player_stats.posture_pwr * 100.0,
		GameState.player_stats.blink_range
	]
	_select_by_meta(_path_opt, b.dao_path_id)
	_select_by_meta(_const_opt, b.constitution_id)
	_select_by_meta(_manual_opt, b.core_manual_id)
	_select_by_meta(_dash_opt, b.slot_dash_id)
	_select_by_meta(_q_opt, b.slot_q_id)
	_select_by_meta(_e_opt, b.slot_e_id)
	_select_by_meta(_r_opt, b.slot_r_id)

func _select_by_meta(opt: OptionButton, target_id: String) -> void:
	if opt == null:
		return
	for i in range(opt.item_count):
		if String(opt.get_item_metadata(i)) == target_id:
			opt.select(i)
			return
