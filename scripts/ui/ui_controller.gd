class_name UIController
extends CanvasLayer
## Complete Godot 4 HUD, Live 3D Rigged Lobby Creator (Turntable + 9 Anim Preview + Nano Banana Portraits) & all 16 Xianxia Modals

const SECT_MESH_STATS := {
	"kiem_ton": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
	"luyen_hon": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
	"co_than": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
	"chu_tuoc": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
	"tuyet_vuc": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
	"cam_che": "2.5D Codex 8-Hướng · Nano Banana 3D · 24 xương · 9 anim",
}

const LOBBY_ANIM_BTNS := [
	["Đứng", "Idle"],
	["Đi", "Walk"],
	["Đòn 1", "Attack1"],
	["Đòn 2", "Attack2"],
	["Đòn 3", "Attack3"],
	["Chiêu", "CastSkill"],
	["Lướt", "Dash"],
	["Thiền", "Meditate"],
	["Cưỡi", "Ride"],
]

var renderer: WorldRenderer3D = null

var _hud_root: Control
var _hero_panel: PanelContainer
var _hero_portrait: TextureRect
var _hero_title_lbl: Label
var _hero_sub_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _qi_bar: ProgressBar
var _qi_lbl: Label
var _xp_bar: ProgressBar
var _xp_lbl: Label
var _wallet_lbl: Label

var _center_zone_lbl: Label
var _center_sub_lbl: Label
var _center_meta_lbl: Label
var _action_bar: HFlowContainer

var _quest_mini_panel: PanelContainer
var _quest_mini_lbl: RichTextLabel

var _chat_panel: PanelContainer
var _chat_log_rtl: RichTextLabel
var _chat_input: LineEdit

var _bottom_dock: VBoxContainer
var _weapon_row: HBoxContainer
var _skill_row: HBoxContainer
var _toast_box: VBoxContainer

var _modal_backdrop: ColorRect
var _modal_center: CenterContainer
var _modal_box: PanelContainer
var _modal_title_lbl: Label
var _modal_body: VBoxContainer
var _file_dialog: FileDialog
var _pending_glb_slot: String = "boss"

# Draft state for Lobby Creator & Forge
var _selected_sect: String = "kiem_ton"
var _draft_name: String = "Vương Lâm"
var _draft_appearance: Dictionary = {}
var _forge_selected_id: String = ""

# Live 2.5D Ultra / 3D Turntable Preview state in Lobby
var _lobby_turntable: Node3D = null
var _lobby_cam: Camera3D = null
var _lobby_rig: RiggedCharController = null
var _lobby_puppet: Char25DPuppet = null
var _lobby_sprite_8dir: Char25DSprite8Dir = null
var _lobby_pedestal_ring: MeshInstance3D = null
var _lobby_anim_lbl: Label = null
var _lobby_anim_name: String = "Idle"
var _lobby_spin_angle: float = 0.25
var _lobby_auto_spin: bool = true
var _lobby_dragging: bool = false
var _lobby_drag_x: float = 0.0

func _ready() -> void:
	layer = 10
	_draft_appearance = XianxiaData.create_default_appearance(_selected_sect)
	_build_static_ui()

	GameState.phase_changed.connect(_on_phase_changed)
	GameState.hud_tick.connect(refresh_hud)
	GameState.toast_requested.connect(show_toast)
	GameState.chat_updated.connect(refresh_chat)

	_on_phase_changed(GameState.phase)

func _process(delta: float) -> void:
	if GameState.phase == "title" and is_instance_valid(_lobby_turntable):
		if _lobby_auto_spin and not _lobby_dragging:
			_lobby_spin_angle += delta * 0.55
		if is_instance_valid(_lobby_pedestal_ring):
			_lobby_pedestal_ring.rotation.z += delta * 0.85
		if is_instance_valid(_lobby_sprite_8dir):
			_lobby_turntable.rotation.y = 0.0
			_lobby_sprite_8dir.sync_camera_and_facing(_lobby_cam, _lobby_spin_angle)
			_lobby_sprite_8dir.update_sprite(delta, false)
			if not (_lobby_anim_name in Char25DSprite8Dir.LOOPING_ANIMS) and not _lobby_sprite_8dir.is_one_shot_playing():
				_lobby_anim_name = "Idle"
				_lobby_sprite_8dir.play_anim("Idle", false)
				if is_instance_valid(_lobby_anim_lbl):
					_lobby_anim_lbl.text = "2.5D 8-Hướng (%s) · Anim: Idle (Kéo chuột xoay 8 hướng)" % Char25DSprite8Dir.DIRECTIONS[_lobby_sprite_8dir.current_dir_idx]
		elif is_instance_valid(_lobby_puppet):
			# Gentle 2.5D parallax sway so artwork stays crisp front-facing unless dragged!
			_lobby_turntable.rotation.y = sin(_lobby_spin_angle) * 0.34 if (_lobby_auto_spin and not _lobby_dragging) else _lobby_spin_angle
			_lobby_puppet.trail_active = _lobby_puppet.is_one_shot_playing()
			_lobby_puppet.update_rig(delta, false)
			if not (_lobby_anim_name in Char25DPuppet.LOOPING_ANIMS) and not _lobby_puppet.is_one_shot_playing():
				_lobby_anim_name = "Idle"
				_lobby_puppet.play_anim("Idle", false)
				if is_instance_valid(_lobby_anim_lbl):
					_lobby_anim_lbl.text = "2.5D Ultra Puppet · Anim: Idle (Kéo chuột nghiêng góc)"
		elif is_instance_valid(_lobby_rig):
			_lobby_turntable.rotation.y = _lobby_spin_angle
			_lobby_rig.trail_active = _lobby_rig.is_one_shot_playing()
			_lobby_rig.update_rig(delta, false)
			if not (_lobby_anim_name in RiggedCharController.LOOPING_ANIMS) and not _lobby_rig.is_one_shot_playing():
				_lobby_anim_name = "Idle"
				_lobby_rig.play_anim("Idle", false)
				if is_instance_valid(_lobby_anim_lbl):
					_lobby_anim_lbl.text = "3D Banana Cel-Shaded · Anim: Idle (Kéo chuột xoay 360°)"

func is_text_input_focused() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit

func _make_panel_style(bg: Color, border: Color, radius: int = 8, bw: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _make_btn(text: String, accent: Color = Color("#4d6285"), cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.11, 0.19, 0.92), accent, 6, 1))
	b.add_theme_stylebox_override("hover", _make_panel_style(Color(0.14, 0.2, 0.32, 0.98), accent.lightened(0.25), 6, 1))
	b.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.05, 0.08, 0.15, 0.98), accent, 6, 1))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

func _make_modal_btn(text: String, accent: Color, cb: Callable) -> Button:
	return _make_btn(text, accent, func():
		if cb.is_valid():
			cb.call()
		_render_modal()
	)

func _make_bar(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(150, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.12, 0.95)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _build_static_ui() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# TOP BAR (Hero Card + Center Zone + Action Pills)
	var top_hbox := HBoxContainer.new()
	top_hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_hbox.offset_left = 10
	top_hbox.offset_top = 10
	top_hbox.offset_right = -10
	top_hbox.offset_bottom = 122
	top_hbox.add_theme_constant_override("separation", 10)
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_hbox)

	# Hero Card
	_hero_panel = PanelContainer.new()
	_hero_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.12, 0.88), Color("#ffd166"), 8, 1))
	_hero_panel.custom_minimum_size = Vector2(360, 110)
	top_hbox.add_child(_hero_panel)

	var h_in := HBoxContainer.new()
	h_in.add_theme_constant_override("separation", 10)
	_hero_panel.add_child(h_in)
	_hero_portrait = TextureRect.new()
	_hero_portrait.custom_minimum_size = Vector2(76, 76)
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	h_in.add_child(_hero_portrait)

	var h_vb := VBoxContainer.new()
	h_vb.add_theme_constant_override("separation", 2)
	h_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_in.add_child(h_vb)
	_hero_title_lbl = Label.new()
	_hero_title_lbl.add_theme_font_size_override("font_size", 12)
	_hero_sub_lbl = Label.new()
	_hero_sub_lbl.add_theme_font_size_override("font_size", 10)
	h_vb.add_child(_hero_title_lbl)
	h_vb.add_child(_hero_sub_lbl)

	var r_hp := HBoxContainer.new()
	_hp_bar = _make_bar(Color("#ff4d6d"))
	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 10)
	r_hp.add_child(_make_tag("HP", Color("#ff4d6d")))
	r_hp.add_child(_hp_bar)
	r_hp.add_child(_hp_lbl)
	h_vb.add_child(r_hp)

	var r_qi := HBoxContainer.new()
	_qi_bar = _make_bar(Color("#4de8ff"))
	_qi_lbl = Label.new()
	_qi_lbl.add_theme_font_size_override("font_size", 10)
	r_qi.add_child(_make_tag("KHÍ", Color("#4de8ff")))
	r_qi.add_child(_qi_bar)
	r_qi.add_child(_qi_lbl)
	h_vb.add_child(r_qi)

	var r_xp := HBoxContainer.new()
	_xp_bar = _make_bar(Color("#a3ff57"))
	_xp_lbl = Label.new()
	_xp_lbl.add_theme_font_size_override("font_size", 10)
	r_xp.add_child(_make_tag("TU", Color("#a3ff57")))
	r_xp.add_child(_xp_bar)
	r_xp.add_child(_xp_lbl)
	h_vb.add_child(r_xp)

	_wallet_lbl = Label.new()
	_wallet_lbl.add_theme_font_size_override("font_size", 10)
	_wallet_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	h_vb.add_child(_wallet_lbl)

	# Center Zone Card
	var center_panel := PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.12, 0.84), Color("#4de8ff"), 8, 1))
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(center_panel)
	var c_vb := VBoxContainer.new()
	c_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_panel.add_child(c_vb)
	_center_zone_lbl = Label.new()
	_center_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_zone_lbl.add_theme_font_size_override("font_size", 15)
	_center_zone_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	_center_sub_lbl = Label.new()
	_center_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_sub_lbl.add_theme_font_size_override("font_size", 11)
	_center_meta_lbl = Label.new()
	_center_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_meta_lbl.add_theme_font_size_override("font_size", 10)
	_center_meta_lbl.add_theme_color_override("font_color", Color("#9eb3c8"))
	c_vb.add_child(_center_zone_lbl)
	c_vb.add_child(_center_sub_lbl)
	c_vb.add_child(_center_meta_lbl)

	# Right Action Buttons
	var act_panel := PanelContainer.new()
	act_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.12, 0.84), Color("#3b4f73"), 8, 1))
	act_panel.custom_minimum_size = Vector2(450, 108)
	top_hbox.add_child(act_panel)
	_action_bar = HFlowContainer.new()
	_action_bar.add_theme_constant_override("h_separation", 4)
	_action_bar.add_theme_constant_override("v_separation", 4)
	act_panel.add_child(_action_bar)
	var pills := [
		["[V] Cam", "#ffd166", GameState.toggle_camera_mode],
		["[N] 12 Map", "#ffd166", GameState.set_phase.bind("worldmap")],
		["[T] Ý Cảnh", "#ff52a8", GameState.set_phase.bind("dao")],
		["[U] Kỵ·Thú", "#4de8ff", GameState.set_phase.bind("mounts")],
		["[C] Luyện Đan", "#45f0a2", GameState.set_phase.bind("alchemy")],
		["[F4] Độ Kiếp", "#d28aff", GameState.start_tribulation],
		["[F6] Online", "#45f0a2", GameState.set_phase.bind("online")],
		["[F2] Đồ Họa", "#9eb3c8", GameState.set_phase.bind("settings")],
		["[F3] ☀/🌙", "#ffd166", GameState.cycle_time_of_day],
		["[K] Chợ", "#ffd166", GameState.set_phase.bind("trade")],
		["[L] Phái", "#56b6ff", GameState.set_phase.bind("sect")],
		["[J] NV", "#45f0a2", GameState.set_phase.bind("quests")],
		["[I] Túi", "#9eb3c8", GameState.set_phase.bind("inventory")],
		["[B] Rèn", "#ff8c42", GameState.set_phase.bind("forge")],
		["[P] Thiền", "#45f0a2", GameState.toggle_meditate],
		["[Z] Auto", "#45f0a2", GameState.toggle_auto_battle],
		["[O] .GLB", "#56b6ff", GameState.set_phase.bind("models")],
		["[M] Loa", "#ffd166", _on_toggle_mute],
		["[H] ?", "#9eb3c8", GameState.set_phase.bind("help")],
	]
	for p_item in pills:
		var pb := _make_btn(p_item[0], Color(p_item[1]), p_item[2])
		pb.add_theme_font_size_override("font_size", 10)
		var st_n := _make_panel_style(Color(0.08, 0.11, 0.19, 0.92), Color(p_item[1]), 5, 1)
		st_n.content_margin_left = 6; st_n.content_margin_right = 6; st_n.content_margin_top = 4; st_n.content_margin_bottom = 4
		pb.add_theme_stylebox_override("normal", st_n)
		_action_bar.add_child(pb)

	# Active Quest Mini-Tracker (top-left under hero card)
	_quest_mini_panel = PanelContainer.new()
	_quest_mini_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.12, 0.84), Color("#ffd166"), 8, 1))
	_quest_mini_panel.position = Vector2(10, 132)
	_quest_mini_panel.custom_minimum_size = Vector2(310, 72)
	_hud_root.add_child(_quest_mini_panel)
	_quest_mini_lbl = RichTextLabel.new()
	_quest_mini_lbl.bbcode_enabled = true
	_quest_mini_lbl.fit_content = true
	_quest_mini_lbl.scroll_active = false
	_quest_mini_lbl.add_theme_font_size_override("normal_font_size", 11)
	_quest_mini_panel.add_child(_quest_mini_lbl)

	# Bottom-Left World Chat Panel
	_chat_panel = PanelContainer.new()
	_chat_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.12, 0.84), Color("#3b4f73"), 8, 1))
	_chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_chat_panel.offset_left = 10
	_chat_panel.offset_bottom = -10
	_chat_panel.offset_right = 370
	_chat_panel.offset_top = -188
	_hud_root.add_child(_chat_panel)
	var ch_vb := VBoxContainer.new()
	_chat_panel.add_child(ch_vb)
	_chat_log_rtl = RichTextLabel.new()
	_chat_log_rtl.bbcode_enabled = true
	_chat_log_rtl.scroll_following = true
	_chat_log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_log_rtl.add_theme_font_size_override("normal_font_size", 11)
	ch_vb.add_child(_chat_log_rtl)
	var ch_in_row := HBoxContainer.new()
	ch_vb.add_child(ch_in_row)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Chat [Thế Giới] hoặc /tp /save..."
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.text_submitted.connect(_on_chat_submit)
	ch_in_row.add_child(_chat_input)
	ch_in_row.add_child(_make_btn("Gửi", Color("#4de8ff"), _on_chat_send_btn))

	# Bottom-Right Weapon + Skill Dock
	_bottom_dock = VBoxContainer.new()
	_bottom_dock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bottom_dock.offset_right = -12
	_bottom_dock.offset_bottom = -10
	_bottom_dock.offset_left = -980
	_bottom_dock.offset_top = -132
	_bottom_dock.alignment = BoxContainer.ALIGNMENT_END
	_bottom_dock.add_theme_constant_override("separation", 6)
	_bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_bottom_dock)
	_weapon_row = HBoxContainer.new()
	_weapon_row.alignment = BoxContainer.ALIGNMENT_END
	_weapon_row.add_theme_constant_override("separation", 6)
	_skill_row = HBoxContainer.new()
	_skill_row.alignment = BoxContainer.ALIGNMENT_END
	_skill_row.add_theme_constant_override("separation", 6)
	_bottom_dock.add_child(_weapon_row)
	_bottom_dock.add_child(_skill_row)

	# Toast Stack (top-center below zone bar, sized cleanly for 1280x720)
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.offset_left = -210
	_toast_box.offset_right = 210
	_toast_box.offset_top = 122
	_toast_box.offset_bottom = 290
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)

	# Modal Backdrop & Shell
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.02, 0.03, 0.07, 0.72)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	_modal_center = CenterContainer.new()
	_modal_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(_modal_center)

	_modal_box = PanelContainer.new()
	_modal_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.13, 0.96), Color("#ffd166"), 12, 2))
	_modal_box.custom_minimum_size = Vector2(1060, 650)
	_modal_center.add_child(_modal_box)

	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 10)
	_modal_box.add_child(m_vb)
	var m_head := HBoxContainer.new()
	m_vb.add_child(m_head)
	_modal_title_lbl = Label.new()
	_modal_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title_lbl.add_theme_font_size_override("font_size", 16)
	_modal_title_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	m_head.add_child(_modal_title_lbl)
	m_head.add_child(_make_btn("[ESC] Đóng", Color("#ff5a7a"), _on_close_modal_btn))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m_vb.add_child(scroll)
	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_modal_body)

	# FileDialog for Custom .GLB Models
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.glb, *.gltf ; 3D GLB/GLTF Model"])
	_file_dialog.file_selected.connect(_on_glb_file_selected)
	add_child(_file_dialog)

func _make_tag(txt: String, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.custom_minimum_size = Vector2(28, 0)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", col)
	return l

# =========================================================================
# BUTTON CALLBACK HELPERS (ZERO INLINE SEMICOLON LAMBDAS)
# =========================================================================
func _on_toggle_mute() -> void:
	AudioSynth.set_muted(not AudioSynth.is_muted())
	show_toast("Âm thanh: %s" % ("TẮT" if AudioSynth.is_muted() else "BẬT"), "#ffd166")

func _on_toggle_mute_modal() -> void:
	AudioSynth.set_muted(not AudioSynth.is_muted())
	_render_modal()

func _on_chat_send_btn() -> void:
	_on_chat_submit(_chat_input.text)

func _on_close_modal_btn() -> void:
	if GameState.phase != "title" and GameState.phase != "gameover":
		GameState.set_phase("playing")

func _on_chat_submit(txt: String) -> void:
	if txt.strip_edges() != "":
		GameState.send_player_chat(txt)
	_chat_input.text = ""
	_chat_input.release_focus()

func _on_lobby_pick_sect(sid: String) -> void:
	_selected_sect = sid
	_draft_appearance = XianxiaData.create_default_appearance(sid)
	_lobby_anim_name = "Idle"
	_render_modal()

func _on_lobby_set_appearance(key: String, val: String) -> void:
	_draft_appearance[key] = val
	if is_instance_valid(_lobby_sprite_8dir):
		_lobby_sprite_8dir.apply_appearance(_draft_appearance)
	if is_instance_valid(_lobby_puppet):
		_lobby_puppet.apply_appearance(_draft_appearance)
	if is_instance_valid(_lobby_rig):
		_lobby_rig.apply_appearance(_draft_appearance)
	_render_modal()

func _on_lobby_play_anim(clip_name: String) -> void:
	_lobby_anim_name = clip_name
	if is_instance_valid(_lobby_sprite_8dir):
		_lobby_sprite_8dir.play_anim(clip_name, true)
	if is_instance_valid(_lobby_puppet):
		_lobby_puppet.play_anim(clip_name, true)
	if is_instance_valid(_lobby_rig):
		_lobby_rig.play_anim(clip_name, true)
	if is_instance_valid(_lobby_anim_lbl):
		_lobby_anim_lbl.text = "Anim: %s (Kéo chuột xoay)" % clip_name

func _on_lobby_set_render_mode(mode: String) -> void:
	GameState.set_char_render_mode(mode)
	_render_modal()

func _on_lobby_toggle_spin() -> void:
	_lobby_auto_spin = not _lobby_auto_spin
	_render_modal()

func _on_lobby_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_lobby_dragging = mb.pressed
			_lobby_drag_x = mb.position.x
	elif event is InputEventMouseMotion and _lobby_dragging:
		var mm := event as InputEventMouseMotion
		var dx := mm.position.x - _lobby_drag_x
		_lobby_drag_x = mm.position.x
		_lobby_spin_angle += dx * 0.014

func _on_lobby_random_name() -> void:
	_draft_name = XianxiaData.RANDOM_XIANXIA_NAMES[randi() % XianxiaData.RANDOM_XIANXIA_NAMES.size()]
	_render_modal()

func _on_lobby_start_new() -> void:
	GameState.start_new_character(_draft_name, _selected_sect, _draft_appearance)

func _on_draft_name_changed(nt: String) -> void:
	_draft_name = nt

func _on_forge_select(item_id: String) -> void:
	_forge_selected_id = item_id
	_render_modal()

func _on_online_connect(url_in: LineEdit) -> void:
	MmoClient.connect_to_server(url_in.text)
	_render_modal()

func _on_online_disconnect() -> void:
	MmoClient.disconnect_from_server(true)
	_render_modal()

func _on_toggle_glow() -> void:
	GameState.glow_enabled = not GameState.glow_enabled
	if renderer != null:
		renderer.apply_quality(GameState.graphics_quality)
	_render_modal()

func _on_open_glb_picker(slot_name: String) -> void:
	_pending_glb_slot = slot_name
	_file_dialog.popup_centered_ratio(0.65)

func _on_glb_file_selected(path: String) -> void:
	if renderer == null:
		return
	var loaded := renderer.load_custom_glb_from_path(path, _pending_glb_slot)
	if loaded != "":
		show_toast("Đã nạp .GLB [%s] vào vị trí [%s]!" % [loaded, _pending_glb_slot.to_upper()], "#45f0a2")
		if GameState.phase == "models":
			_render_modal()
	else:
		show_toast("Lỗi nạp file .GLB!", "#ff4d6d")

func show_toast(text: String, color: String = "#ffd166") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.13, 0.94), Color(color), 6, 1))
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(color))
	p.add_child(l)
	_toast_box.add_child(p)
	while _toast_box.get_child_count() > 4:
		var old := _toast_box.get_child(0)
		_toast_box.remove_child(old)
		old.queue_free()
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)

func _on_phase_changed(ph: String) -> void:
	_hud_root.visible = ph != "title"
	_modal_backdrop.visible = ph != "playing"
	refresh_hud()
	refresh_chat()
	if ph != "playing":
		_render_modal()
	else:
		_clear_modal()

func refresh_chat() -> void:
	if GameState.phase == "title":
		return
	var lines := PackedStringArray()
	var start := maxi(0, GameState.chat_log.size() - 8)
	for i in range(start, GameState.chat_log.size()):
		var m: Dictionary = GameState.chat_log[i]
		lines.append("[color=#65728c]%s[/color] [color=%s][b]%s:[/b][/color] %s" % [m["time_str"], m["color"], m["sender"], m["text"]])
	_chat_log_rtl.text = "\n".join(lines)

func refresh_hud() -> void:
	if GameState.phase == "title" or GameState.player.is_empty():
		return
	var p: Dictionary = GameState.player
	var st := GameState.get_player_stats()
	var realm: Dictionary = XianxiaData.CULTIVATION_REALMS[clampi(int(p["realm_index"]), 0, XianxiaData.CULTIVATION_REALMS.size() - 1)]
	var sect: Dictionary = XianxiaData.SECTS[p["sect"]]
	var tdef: Dictionary = XianxiaData.TITLES.get(p["selected_title"], XianxiaData.TITLES["hang_nhac_de_tu"])

	if renderer != null:
		_hero_portrait.texture = renderer.get_sect_portrait(str(p["sect"]))

	_hero_title_lbl.text = "✦ %s · %s Lv.%d (%s)" % [p["name"], realm["short"], int(p["level"]), sect["name"]]
	_hero_title_lbl.add_theme_color_override("font_color", Color(realm["color"]))
	_hero_sub_lbl.text = "« %s » · Thiên Nghịch Cấp %d" % [tdef["name"], int(p["tian_ni_bead"]["spring_tier"])]
	_hero_sub_lbl.add_theme_color_override("font_color", Color(tdef["color"]))

	_hp_bar.max_value = float(st["max_hp"])
	_hp_bar.value = float(p["hp"])
	_hp_lbl.text = "%d/%d" % [int(ceil(float(p["hp"]))), int(st["max_hp"])]
	_qi_bar.max_value = float(st["max_qi"])
	_qi_bar.value = float(p["qi"])
	_qi_lbl.text = "%d/%d" % [int(floor(float(p["qi"]))), int(st["max_qi"])]
	_xp_bar.max_value = float(p["xp_next"])
	_xp_bar.value = float(p["xp"])
	_xp_lbl.text = "%d/%d" % [int(p["xp"]), int(p["xp_next"])]
	var w: Dictionary = p["wallet"]
	_wallet_lbl.text = "⚪%d  ◆%d  💠%d  👑%d  ◈%d" % [int(w["bac"]), int(w["ha_linh"]), int(w["trung_linh"]), int(w["thuong_linh"]), int(w["soul_shards"])]

	var zone_title := ("🗼 THÁP TRẤN MA · TẦNG %d" % int(GameState.tower["floor"])) if bool(GameState.tower["active"]) else str(GameState.zmap["meta"]["name"])
	_center_zone_lbl.text = "❖ %s ❖" % zone_title
	var tod_map := {"dawn": "🌅 Bình Minh", "day": "☀ Nhật Trung", "sunset": "🌇 Hoàng Hôn", "night": "🌙 Nguyệt Dạ", "blood_moon": "☠ HUYẾT NGUYỆT (+50% Rớt Đồ)"}
	var online_txt := ("🌐 %d Online" % MmoClient.online_count) if MmoClient.connected else ("Đồng Đạo: %d" % (GameState.fellows.size() + 1))
	_center_sub_lbl.text = "%s · %s · %s" % [GameState.zmap["meta"]["category"], tod_map.get(GameState.time_of_day, ""), online_txt]
	var fps_val := renderer.current_fps if renderer != null else 60
	var glb_txt := "%d/%d" % [renderer.glb_ready_count, renderer.glb_total_count] if renderer != null else "0/29"
	_center_meta_lbl.text = "Khắc: HỎA▸BĂNG▸HUYẾT▸LÔI · %d FPS · 3D %s · Godot 4 V5" % [fps_val, glb_txt]

	var aq = GameState.get_active_quest()
	_quest_mini_panel.visible = aq != null
	if aq != null:
		var done := bool(aq["prog"]["completed"])
		_quest_mini_lbl.text = "[color=%s][b]%s[/b][/color]\n%s\n[color=#56b6ff]Tiến độ: %d/%d · %s[/color]" % [
			"#45f0a2" if done else "#ffd166",
			"✦ HOÀN THÀNH — BẤM [J] NHẬN THƯỞNG!" if done else ("📜 " + str(aq["def"]["title"])),
			aq["def"]["description"], int(aq["prog"]["current"]), int(aq["def"]["target_count"]),
			XianxiaData.WORLD_ZONES[aq["def"]["target_zone_hint"]]["name"],
		]

	# Rebuild Weapon & Skill Docks
	for ch in _weapon_row.get_children():
		ch.queue_free()
	for idx in range(4):
		var wp: Dictionary = p["weapons"][idx]
		var el: Dictionary = XianxiaData.ELEMENTS[wp["element"]]
		var sel := idx == int(p["active_weapon_index"])
		var eff := LootSystem.get_effective_item_stats(wp)
		var lbl := "[%d] %s %s\nATK %d%s" % [idx + 1, el["short_name"], wp["name"], int(eff["atk"]), (" +%d" % int(wp["upgrade_level"])) if int(wp["upgrade_level"]) > 0 else ""]
		var btn := _make_btn(lbl, Color(el["color"]) if sel else Color("#3b4f73"), GameState.switch_weapon.bind(idx))
		btn.custom_minimum_size = Vector2(150, 44)
		_weapon_row.add_child(btn)

	for ch in _skill_row.get_children():
		ch.queue_free()
	var art: Dictionary = XianxiaData.MOVEMENT_ARTS.get(p["selected_movement_art"], XianxiaData.MOVEMENT_ARTS["suc_dia"])
	var it: Dictionary = XianxiaData.INTENTS.get(p["selected_intent"], XianxiaData.INTENTS["sat_luc"])
	var skills_spec := [
		["Space", art["short"], float(p["dash_cd"]), 0, art["color"], "", GameState.trigger_dash],
		["Q", sect["skills"]["q"]["short_name"], float(p["skill_q_cd"]), int(sect["skills"]["q"]["qi_cost"]), sect["skills"]["q"]["color"], "", GameState.cast_skill_q],
		["E", sect["skills"]["e"]["short_name"], float(p["skill_e_cd"]), int(sect["skills"]["e"]["qi_cost"]), sect["skills"]["e"]["color"], "", GameState.cast_skill_e],
		["R", sect["skills"]["r"]["short_name"], float(p["skill_r_cd"]), int(sect["skills"]["r"]["qi_cost"]), sect["skills"]["r"]["color"], "", GameState.cast_skill_r],
		["5", sect["skills"]["s5"]["short_name"], float(p["skill_vortex_cd"]), int(sect["skills"]["s5"]["qi_cost"]), sect["skills"]["s5"]["color"], "", GameState.cast_skill_5],
		["G", it["short"], float(p["intent_cd"]), 0, it["color"], ("%.0fs ☯" % float(p["intent_active_timer"])) if float(p["intent_active_timer"]) > 0.0 else "", GameState.activate_dao_intent],
		["Y", "Pháp Tướng", float(p["avatar_cd"]), 0, "#ffd166", ("%.0fs ★" % float(p["avatar_active_timer"])) if float(p["avatar_active_timer"]) > 0.0 else "", GameState.activate_dharma_avatar],
		["U", "Tọa Kỵ", 0.0, 0, "#4de8ff", "Đang Cưỡi" if bool(p["is_mounted"]) else "Triệu Hồi", GameState.toggle_mount],
		["F", "Huyết Đan", 0.0, 0, "#45f0a2", "%d/%d" % [int(p["flask_charges"]), int(p["max_flask_charges"])], GameState.use_flask],
	]
	for sk in skills_spec:
		var cd: float = sk[2]
		var qcost: int = sk[3]
		var active_lbl: String = sk[5]
		var status := active_lbl if active_lbl != "" else (("%.1fs" % cd) if cd > 0.0 else (("%d Khí" % qcost) if qcost > 0 else "Sẵn Sàng"))
		var ready := cd <= 0.0 and float(p["qi"]) >= float(qcost)
		var b := _make_btn("[%s] %s\n%s" % [sk[0], sk[1], status], Color(sk[4]) if (ready or active_lbl != "") else Color("#334155"), sk[6])
		b.custom_minimum_size = Vector2(96, 46)
		_skill_row.add_child(b)

# =========================================================================
# MODAL DISPATCHER (LOBBY + ALL 16 GAMEPLAY MODALS)
# =========================================================================
func _clear_modal() -> void:
	_lobby_turntable = null
	_lobby_rig = null
	_lobby_puppet = null
	_lobby_pedestal_ring = null
	_lobby_anim_lbl = null
	_lobby_dragging = false
	for ch in _modal_body.get_children():
		ch.queue_free()

func _add_section(title: String, border_col: Color = Color("#3b4f73")) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.16, 0.92), border_col, 8, 1))
	_modal_body.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	if title != "":
		var l := Label.new()
		l.text = title
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", border_col.lightened(0.2))
		vb.add_child(l)
	return vb

func _render_modal() -> void:
	_clear_modal()
	match GameState.phase:
		"title": _modal_lobby()
		"worldmap": _modal_worldmap()
		"dao": _modal_dao()
		"mounts": _modal_mounts()
		"alchemy": _modal_alchemy()
		"trade": _modal_trade()
		"sect": _modal_sect()
		"quests": _modal_quests()
		"inventory": _modal_inventory()
		"forge": _modal_forge()
		"npc": _modal_npc()
		"levelup": _modal_levelup()
		"online": _modal_online()
		"settings": _modal_settings()
		"models": _modal_models()
		"help": _modal_help()
		"gameover": _modal_gameover()

func _build_lobby_turntable_3d(sect: Dictionary) -> Control:
	var sect_col := Color(sect["color"])
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.05, 0.10, 0.98), sect_col, 8, 1))

	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(336, 254)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.gui_input.connect(_on_lobby_viewport_gui_input)
	frame.add_child(svc)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = false
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.size = Vector2i(320, 240)
	svc.add_child(sv)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.05, 0.11, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9eb8e6")
	env.ambient_light_energy = 1.05
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#fff2d6")
	key_light.light_energy = 1.65
	key_light.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	sv.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = sect_col.lightened(0.25)
	rim_light.light_energy = 1.35
	rim_light.rotation_degrees = Vector3(-20.0, -145.0, 0.0)
	sv.add_child(rim_light)

	var fill_light := OmniLight3D.new()
	fill_light.light_color = sect_col
	fill_light.light_energy = 1.9
	fill_light.omni_range = 6.5
	fill_light.position = Vector3(-1.2, 1.4, 1.8)
	sv.add_child(fill_light)

	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 40.0
	cam.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.68, 4.95)).looking_at(Vector3(0.0, 1.36, 0.0), Vector3.UP)
	cam.current = true
	sv.add_child(cam)
	_lobby_cam = cam

	# Glowing Jade/Dao Pedestal beneath character
	var ped_mesh := CylinderMesh.new()
	ped_mesh.top_radius = 0.88
	ped_mesh.bottom_radius = 1.02
	ped_mesh.height = 0.12
	ped_mesh.radial_segments = 24
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color("#121a2d")
	ped_mat.metallic = 0.65
	ped_mat.roughness = 0.28
	ped_mat.emission_enabled = true
	ped_mat.emission = sect_col
	ped_mat.emission_energy_multiplier = 0.35
	var ped := MeshInstance3D.new()
	ped.mesh = ped_mesh
	ped.material_override = ped_mat
	ped.position = Vector3(0.0, -0.06, 0.0)
	sv.add_child(ped)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.92
	ring_mesh.outer_radius = 1.02
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = sect_col
	ring_mat.emission_enabled = true
	ring_mat.emission = sect_col
	ring_mat.emission_energy_multiplier = 2.4
	_lobby_pedestal_ring = MeshInstance3D.new()
	_lobby_pedestal_ring.mesh = ring_mesh
	_lobby_pedestal_ring.material_override = ring_mat
	_lobby_pedestal_ring.position = Vector3(0.0, 0.03, 0.0)
	_lobby_pedestal_ring.rotation.x = PI * 0.5
	sv.add_child(_lobby_pedestal_ring)

	_lobby_turntable = Node3D.new()
	_lobby_turntable.rotation.y = _lobby_spin_angle
	sv.add_child(_lobby_turntable)

	_lobby_sprite_8dir = null
	_lobby_puppet = null
	_lobby_rig = null
	if renderer != null:
		var mode := GameState.char_render_mode
		if mode == "25d_puppet":
			var tex_25d := renderer.get_char_25d_texture(_selected_sect)
			if tex_25d != null:
				_lobby_puppet = Char25DPuppet.new()
				_lobby_turntable.add_child(_lobby_puppet)
				_lobby_puppet.setup_25d(tex_25d, _selected_sect, sect_col, 2.75, true)
				_lobby_puppet.apply_appearance(_draft_appearance)
				_lobby_puppet.trail_color = sect_col
				_lobby_puppet.play_anim(_lobby_anim_name, true)
		if _lobby_puppet == null and (mode == "25d_8dir" or mode == "25d_puppet") and Char25DSprite8Dir.has_baked_8dir(_selected_sect):
			_lobby_sprite_8dir = Char25DSprite8Dir.new()
			_lobby_turntable.add_child(_lobby_sprite_8dir)
			_lobby_sprite_8dir.setup_8dir(_selected_sect, 1.06)
			_lobby_sprite_8dir.apply_appearance(_draft_appearance)
			_lobby_sprite_8dir.play_anim(_lobby_anim_name, true)
		if _lobby_puppet == null and _lobby_sprite_8dir == null:
			var sc := renderer.get_char_scene(_selected_sect)
			if sc != null:
				_lobby_rig = RiggedCharController.new()
				_lobby_turntable.add_child(_lobby_rig)
				_lobby_rig.setup(sc, _selected_sect, _draft_appearance, true)
				_lobby_rig.trail_color = sect_col
				_lobby_rig.play_anim(_lobby_anim_name, true)

	return frame

func _modal_lobby() -> void:
	_modal_title_lbl.text = "TIÊN NGHỊCH · ĐẠP THIÊN KỶ V5 — GODOT 4 RIGGED 3D & NANO BANANA EDITION"
	var sect: Dictionary = XianxiaData.SECTS[_selected_sect]
	var saved = GameState.has_saved_character()

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 14)
	_modal_body.add_child(main_row)

	# Left: Live 3D Rigged Turntable + Nano Banana Portrait + Anim Preview + Appearance Customizer
	var left_p := PanelContainer.new()
	left_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.15, 0.95), Color(sect["color"]), 10, 2))
	left_p.custom_minimum_size = Vector2(366, 0)
	main_row.add_child(left_p)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_p.add_child(lvb)

	# Portrait + Name + High-Poly Spec Row
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	lvb.add_child(head_row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(56, 56)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if renderer != null:
		portrait.texture = renderer.get_sect_portrait(_selected_sect)
	head_row.add_child(portrait)

	var head_txt := VBoxContainer.new()
	head_txt.alignment = BoxContainer.ALIGNMENT_CENTER
	head_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(head_txt)
	var nm := Label.new()
	nm.text = "%s — %s" % [_draft_name, sect["name"]]
	nm.add_theme_font_size_override("font_size", 13)
	nm.add_theme_color_override("font_color", Color(sect["color"]))
	head_txt.add_child(nm)
	var poly_lbl := Label.new()
	poly_lbl.text = "🧊 %s" % str(SECT_MESH_STATS.get(_selected_sect, "12k+ tris · 24 xương"))
	poly_lbl.add_theme_font_size_override("font_size", 10)
	poly_lbl.add_theme_color_override("font_color", Color("#9eb3c8"))
	head_txt.add_child(poly_lbl)

	# Live 3D Turntable SubViewport
	lvb.add_child(_build_lobby_turntable_3d(sect))

	_lobby_anim_lbl = Label.new()
	_lobby_anim_lbl.text = "Anim: %s (Kéo chuột xoay 360°)" % _lobby_anim_name
	_lobby_anim_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_anim_lbl.add_theme_font_size_override("font_size", 10)
	_lobby_anim_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	lvb.add_child(_lobby_anim_lbl)

	# 9 Skeletal Animation Preview Buttons + Auto-Spin Toggle
	var anim_flow := HFlowContainer.new()
	anim_flow.add_theme_constant_override("h_separation", 4)
	anim_flow.add_theme_constant_override("v_separation", 4)
	lvb.add_child(anim_flow)
	for ab in LOBBY_ANIM_BTNS:
		var abtn := _make_btn(ab[0], Color(sect["color"]) if _lobby_anim_name == ab[1] else Color("#3b4f73"), _on_lobby_play_anim.bind(ab[1]))
		abtn.add_theme_font_size_override("font_size", 10)
		anim_flow.add_child(abtn)
	var spin_btn := _make_btn("⟳ Xoay: %s" % ("BẬT" if _lobby_auto_spin else "TẮT"), Color("#45f0a2") if _lobby_auto_spin else Color("#4d6285"), _on_lobby_toggle_spin)
	spin_btn.add_theme_font_size_override("font_size", 10)
	anim_flow.add_child(spin_btn)

	# 2.5D / 3D Banana Character Render Mode Selector right in Lobby!
	var rm_row := HBoxContainer.new()
	rm_row.add_theme_constant_override("separation", 4)
	lvb.add_child(rm_row)
	for rmp in [["2.5D 8-Hướng", "25d_8dir"], ["3D Banana", "3d_banana"], ["2.5D Puppet", "25d_puppet"]]:
		var rb := _make_btn(rmp[0], Color("#45f0a2") if GameState.char_render_mode == rmp[1] else Color("#3b4f73"), _on_lobby_set_render_mode.bind(rmp[1]))
		rb.add_theme_font_size_override("font_size", 10)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rm_row.add_child(rb)

	# Gender & Hair Style
	var g_row := HFlowContainer.new()
	g_row.add_theme_constant_override("h_separation", 4)
	g_row.add_theme_constant_override("v_separation", 4)
	lvb.add_child(g_row)
	for pair in [["Nam Tu", "gender", "male"], ["Nữ Tiên", "gender", "female"], ["Búi Đạo", "hair_style", "topknot"], ["Tóc Dài", "hair_style", "flowing"], ["Ma Đạo", "hair_style", "wild"]]:
		var active: bool = str(_draft_appearance[pair[1]]) == str(pair[2])
		var gb := _make_btn(pair[0], Color("#45f0a2") if active else Color("#3b4f73"), _on_lobby_set_appearance.bind(pair[1], pair[2]))
		gb.add_theme_font_size_override("font_size", 10)
		g_row.add_child(gb)

	# Color Swatches (Live PBR Material Tinting!)
	for sw_pair in [["Màu Tóc", "hair_color", "hair_colors"], ["Màu Đạo Bào", "robe_color", "robe_colors"], ["Màu Dải Lụa", "scarf_color", "scarf_colors"]]:
		var sl := Label.new()
		sl.text = sw_pair[0]
		sl.add_theme_font_size_override("font_size", 10)
		lvb.add_child(sl)
		var sr := HBoxContainer.new()
		lvb.add_child(sr)
		for sw in XianxiaData.APPEARANCE_SWATCHES[sw_pair[2]]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(36, 20)
			var is_sel := str(_draft_appearance[sw_pair[1]]) == str(sw["hex"])
			b.add_theme_stylebox_override("normal", _make_panel_style(Color(sw["hex"]), Color("#ffffff") if is_sel else Color("#222"), 4, 2 if is_sel else 1))
			b.pressed.connect(_on_lobby_set_appearance.bind(sw_pair[1], str(sw["hex"])))
			sr.add_child(b)

	# Right: 6 Sects Grid + Skills Preview + Start CTA
	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 8)
	main_row.add_child(rvb)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	rvb.add_child(grid)
	for sid in XianxiaData.SECT_ORDER:
		var s: Dictionary = XianxiaData.SECTS[sid]
		var sel: bool = str(sid) == _selected_sect
		var b := _make_btn("%s (%s)\n✦ %s" % [s["name"], s["faction"], s["playstyle_tag"]], Color(s["color"]) if sel else Color("#3b4f73"), _on_lobby_pick_sect.bind(sid))
		b.custom_minimum_size = Vector2(215, 64)
		grid.add_child(b)

	var sk_box := PanelContainer.new()
	sk_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.15, 0.94), Color(sect["color"]), 8, 1))
	rvb.add_child(sk_box)
	var sk_rtl := RichTextLabel.new()
	sk_rtl.bbcode_enabled = true
	sk_rtl.fit_content = true
	sk_rtl.add_theme_font_size_override("normal_font_size", 12)
	sk_rtl.text = "[color=%s][b]⚔ BỘ CHIÊU ĐỘC QUYỀN %s (VFX HDR SẮC NÉT + RIBBON TRAIL 3D):[/b][/color]\n• [b][Chuột Trái] %s:[/b] %s\n• [b][Q] %s:[/b] %s\n• [b][E] %s:[/b] %s\n• [b][R] %s:[/b] %s\n• [b][5] %s:[/b] %s" % [
		sect["color"], sect["name"].to_upper(),
		sect["skills"]["basic"]["name"], sect["skills"]["basic"]["desc"],
		sect["skills"]["q"]["name"], sect["skills"]["q"]["desc"],
		sect["skills"]["e"]["name"], sect["skills"]["e"]["desc"],
		sect["skills"]["r"]["name"], sect["skills"]["r"]["desc"],
		sect["skills"]["s5"]["name"], sect["skills"]["s5"]["desc"],
	]
	sk_box.add_child(sk_rtl)

	var q_row := HBoxContainer.new()
	rvb.add_child(q_row)
	q_row.add_child(_make_tag("Đồ họa:", Color("#ffd166")))
	for qp in [["⚡ Máy Nhẹ", "low"], ["⚖ Cân Bằng", "medium"], ["✨ Ultra", "high"]]:
		q_row.add_child(_make_modal_btn(qp[0], Color("#45f0a2") if GameState.graphics_quality == qp[1] else Color("#3b4f73"), GameState.set_graphics_quality.bind(qp[1])))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	rvb.add_child(foot)
	var name_in := LineEdit.new()
	name_in.text = _draft_name
	name_in.custom_minimum_size = Vector2(200, 36)
	name_in.text_changed.connect(_on_draft_name_changed)
	foot.add_child(name_in)
	foot.add_child(_make_btn("🎲 Đổi Tên", Color("#56b6ff"), _on_lobby_random_name))
	if saved != null:
		var sp: Dictionary = saved["player"]
		foot.add_child(_make_btn("☯ TIẾP TỤC: %s (Lv.%d)" % [sp["name"], int(sp["level"])], Color("#45f0a2"), GameState.continue_saved_run))
	foot.add_child(_make_btn("⚔ NGHỊCH THIÊN NHẬP ĐẠO · BẮT ĐẦU!", Color("#ffd166"), _on_lobby_start_new))

func _modal_worldmap() -> void:
	_modal_title_lbl.text = "◎ ĐA GIỚI DIỆN TINH ĐỒ — 4 ĐẠI GIỚI DIỆN · 12 BẢN ĐỒ 3D · 11 ĐẠI NĂNG WORLD BOSS"
	var tw_sec := _add_section("🗼 THÁP TRẤN MA VÔ TẬN — Kỷ lục: Tầng %d" % int(GameState.player["tower_best_floor"]), Color("#d28aff"))
	if bool(GameState.tower["active"]):
		tw_sec.add_child(_make_btn("🚪 Rời Tháp Về Hằng Nhạc Sơn", Color("#ff4d6d"), GameState.exit_endless_tower))
	else:
		tw_sec.add_child(_make_btn("⚔ KHIÊU CHIẾN THÁP TRẤN MA (Mỗi 3 tầng rơi Trung Linh & Thần Binh!)", Color("#ffd166"), GameState.enter_endless_tower))

	for pid in XianxiaData.PLANE_ORDER:
		var pl: Dictionary = XianxiaData.PLANES[pid]
		var sec := _add_section("❖ %s  [%s]" % [pl["name"], pl["realm_band"]], Color(pl["color"]))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		sec.add_child(grid)
		for zid in pl["zones"]:
			var z: Dictionary = XianxiaData.WORLD_ZONES[zid]
			var here: bool = str(GameState.player["zone_id"]) == str(zid)
			var boss_txt := ("☠ Boss: %s" % z["boss_name"]) if str(z["boss_name"]) != "" else "🏯 Sơn Môn An Toàn · 7 NPC"
			var b := _make_btn("%d. %s (%s)\n%s\n%s" % [int(z["order"]), z["name"], z["recommended_realm"], boss_txt, "● ĐANG Ở ĐÂY" if here else "◎ Dịch Chuyển"], Color("#45f0a2") if here else Color(z["moon_color"]), GameState.travel_to_zone.bind(zid))
			b.disabled = here
			b.custom_minimum_size = Vector2(325, 74)
			grid.add_child(b)

func _modal_dao() -> void:
	_modal_title_lbl.text = "☯ Ý CẢNH [G] · 5 THÂN PHÁP [Space] · 10 DANH HIỆU · THIÊN NGHỊCH CHÂU"
	var p: Dictionary = GameState.player
	var b: Dictionary = p["tian_ni_bead"]
	var need: int = 3 + int(b["spring_tier"]) * 2
	var bsec := _add_section("❖ THIÊN NGHỊCH CHÂU — Linh Tuyền Cấp %d (+%d%% Tu Vi)" % [int(b["spring_tier"]), int(b["spring_tier"]) * 20], Color("#63e6ff"))
	var bl := Label.new()
	bl.text = "Tinh Hoa Ngũ Hành: Kim %d · Mộc %d · Thủy %d · Hỏa %d · Thổ %d (Cần %d mỗi hành)" % [int(b["kim"]), int(b["moc"]), int(b["thuy"]), int(b["hoa"]), int(b["tho"]), need]
	bsec.add_child(bl)
	bsec.add_child(_make_modal_btn("✦ Nâng Cấp Linh Tuyền (+14 ATK · +45 HP · +20% Tu Vi)", Color("#63e6ff"), GameState.upgrade_tian_ni_spring))

	var isec := _add_section("⚡ 5 ĐẠI Ý CẢNH (BẤM [G] BIẾN ĐỔI BẦU TRỜI & KHÔNG GIAN)", Color("#ff2a54"))
	var ig := GridContainer.new()
	ig.columns = 2
	isec.add_child(ig)
	for iid in XianxiaData.INTENT_ORDER:
		var it: Dictionary = XianxiaData.INTENTS[iid]
		var sel: bool = str(p["selected_intent"]) == str(iid)
		var btn := _make_modal_btn("%s (+%d%% ATK · %.0fs) %s\n%s" % [it["name"], int(it["atk_bonus_pct"]), float(it["duration_sec"]), "[✓ ĐANG DÙNG]" if sel else "", it["description"]], Color(it["color"]), GameState.select_intent.bind(iid))
		btn.custom_minimum_size = Vector2(500, 58)
		ig.add_child(btn)

	var asec := _add_section("≈ 5 DẠNG THÂN PHÁP TU TIÊN (GẮN PHÍM [Space])", Color("#4de8ff"))
	var ag := GridContainer.new()
	ag.columns = 2
	asec.add_child(ag)
	for aid in XianxiaData.MOVEMENT_ART_ORDER:
		var art: Dictionary = XianxiaData.MOVEMENT_ARTS[aid]
		var owned: bool = p["owned_movement_arts"].has(aid)
		var sel: bool = str(p["selected_movement_art"]) == str(aid)
		var tag := "✓ Đang Gắn" if sel else ("Trang Bị" if owned else ("Lĩnh Ngộ (◆%d Hạ)" % int(art["cost_ha_linh"])))
		var btn := _make_modal_btn("%s — %s\n%s" % [art["name"], tag, art["description"]], Color(art["color"]), GameState.select_or_buy_movement_art.bind(aid))
		btn.custom_minimum_size = Vector2(500, 56)
		ag.add_child(btn)

	var tsec := _add_section("👑 10 DANH HIỆU PHÁT SÁNG TRÊN ĐẦU", Color("#ffd166"))
	var tg := GridContainer.new()
	tg.columns = 2
	tsec.add_child(tg)
	for tid in XianxiaData.TITLE_ORDER:
		var ti: Dictionary = XianxiaData.TITLES[tid]
		var unl: bool = p["unlocked_titles"].has(tid)
		var sel: bool = str(p["selected_title"]) == str(tid)
		var btn := _make_modal_btn("« %s » (+%d ATK · +%d HP · +%d%% Crit) %s\nĐiều kiện: %s" % [ti["name"], int(ti["bonus_atk"]), int(ti["bonus_hp"]), int(ti["bonus_crit"]), "✓ ĐANG ĐEO" if sel else ("Mở" if unl else "Khóa"), ti["requirement_text"]], Color(ti["color"]) if unl else Color("#334155"), GameState.select_title.bind(tid))
		btn.custom_minimum_size = Vector2(500, 54)
		tg.add_child(btn)

func _modal_mounts() -> void:
	_modal_title_lbl.text = "🐎 TỌA KỴ [U] · 🐉 LINH THÚ · ⚡ PHÁP TƯỚNG THIÊN ĐỊA [Y] (NÂNG BẬC 1→10)"
	var p: Dictionary = GameState.player

	var msec := _add_section("🐎 6 TỌA KỴ 3D", Color("#45f0a2"))
	var mg := GridContainer.new()
	mg.columns = 2
	msec.add_child(mg)
	for mid in XianxiaData.MOUNT_ORDER:
		var m: Dictionary = XianxiaData.MOUNTS[mid]
		var owned: bool = p["owned_mounts"].has(mid)
		var lv := int(p["mount_levels"].get(mid, 1))
		var row := HBoxContainer.new()
		mg.add_child(row)
		var cost_s := "◆%d Hạ" % int(m["cost_ha_linh"]) if int(m["cost_ha_linh"]) > 0 else ("💠%d Trung" % int(m["cost_trung_linh"]) if int(m["cost_trung_linh"]) > 0 else ("👑%d Thượng" % int(m["cost_thuong_linh"]) if int(m["cost_thuong_linh"]) > 0 else "Miễn Phí"))
		var b := _make_modal_btn("%s (Bậc %d) +%d%% Tốc · +%d HP\n%s" % [m["name"], lv, int(m["speed_bonus_pct"]), int(m["hp_bonus"]), "Cưỡi Ngay" if owned else ("Thu Phục: " + cost_s)], Color(m["color"]), GameState.select_or_buy_mount.bind(mid))
		b.custom_minimum_size = Vector2(380, 52)
		row.add_child(b)
		if owned:
			var uc := GameState.get_mount_upgrade_cost(mid)
			row.add_child(_make_modal_btn("⬆ Bậc %d\n◆%d ◈%d" % [int(uc["lv"]) + 1, int(uc["ha_linh"]), int(uc["souls"])], Color("#ffd166"), GameState.upgrade_mount.bind(mid)))

	var psec := _add_section("🐉 6 LINH THÚ ĐỒNG HÀNH", Color("#4de8ff"))
	var pg := GridContainer.new()
	pg.columns = 2
	psec.add_child(pg)
	for pid in XianxiaData.PET_ORDER:
		var pt: Dictionary = XianxiaData.PETS[pid]
		var owned: bool = p["owned_pets"].has(pid)
		var lv := int(p["pet_levels"].get(pid, 1))
		var row := HBoxContainer.new()
		pg.add_child(row)
		var cost_s := "◆%d Hạ" % int(pt["cost_ha_linh"]) if int(pt["cost_ha_linh"]) > 0 else ("💠%d Trung" % int(pt["cost_trung_linh"]))
		var b := _make_modal_btn("%s (Bậc %d) %s\n%s" % [pt["name"], lv, "✓ Xuất Chiến" if p["active_pet"] == pid else ("" if owned else cost_s), pt["bonus_text"]], Color(pt["color"]), GameState.select_or_buy_pet.bind(pid))
		b.custom_minimum_size = Vector2(380, 52)
		row.add_child(b)
		if owned:
			var uc := GameState.get_pet_upgrade_cost(pid)
			row.add_child(_make_modal_btn("⬆ Bậc %d\n◆%d ◈%d" % [int(uc["lv"]) + 1, int(uc["ha_linh"]), int(uc["souls"])], Color("#ffd166"), GameState.upgrade_pet.bind(pid)))

	var asec := _add_section("⚡ 4 PHÁP TƯỚNG THIÊN ĐỊA (BẤM [Y] HIỂN HÓA)", Color("#ffd166"))
	var ag := GridContainer.new()
	ag.columns = 2
	asec.add_child(ag)
	for aid in XianxiaData.AVATAR_ORDER:
		var av: Dictionary = XianxiaData.DHARMA_AVATARS[aid]
		var owned: bool = p["owned_avatars"].has(aid)
		var lv := int(p["avatar_levels"].get(aid, 1))
		var row := HBoxContainer.new()
		ag.add_child(row)
		var b := _make_modal_btn("%s (Bậc %d) %s\n%s" % [av["name"], lv, "✓ Đã Chọn" if p["selected_avatar"] == aid else ("" if owned else ("💠%d Trung" % int(av["unlock_cost_trung_linh"]))), av["subtitle"]], Color(av["color"]), GameState.select_or_unlock_avatar.bind(aid))
		b.custom_minimum_size = Vector2(380, 52)
		row.add_child(b)
		if owned:
			var uc := GameState.get_avatar_upgrade_cost(aid)
			row.add_child(_make_modal_btn("⬆ Bậc %d\n◆%d ◈%d" % [int(uc["lv"]) + 1, int(uc["ha_linh"]), int(uc["souls"])], Color("#ffd166"), GameState.upgrade_avatar.bind(aid)))

func _modal_alchemy() -> void:
	_modal_title_lbl.text = "🔥 ĐAN ĐỈNH LUYỆN ĐAN [C] — HÁI LINH THẢO & LUYỆN ĐAN VĨNH VIỄN"
	var p: Dictionary = GameState.player
	var hsec := _add_section("🌿 KHO LINH THẢO HIỆN CÓ (Độ Kiếp Đan đang giữ: %d)" % int(p["tribulation_pills"]), Color("#45f0a2"))
	var hparts := PackedStringArray()
	for hid in XianxiaData.HERB_ORDER:
		hparts.append("%s: %d" % [XianxiaData.HERBS[hid]["name"], int(p["herbs"].get(hid, 0))])
	var hl := Label.new()
	hl.text = "   |   ".join(hparts)
	hsec.add_child(hl)

	var rsec := _add_section("⚗ ĐAN PHƯƠNG CỔ TRUYỀN", Color("#ffd166"))
	for rec in XianxiaData.ALCHEMY_RECIPES:
		var ing := PackedStringArray()
		for hk in rec["ingredients"].keys():
			ing.append("%s x%d" % [XianxiaData.HERBS[hk]["name"], int(rec["ingredients"][hk])])
		var b := _make_modal_btn("%s — Phí: %d Bạc · Nguyên liệu: %s\n%s" % [rec["name"], int(rec["cost_bac"]), ", ".join(ing), rec["description"]], Color(rec["color"]), GameState.brew_alchemy.bind(rec["id"]))
		b.custom_minimum_size = Vector2(0, 54)
		rsec.add_child(b)

func _modal_trade() -> void:
	_modal_title_lbl.text = "💰 VẠN BẢO CÁC · CHỢ GIAO DỊCH & CHU TƯỚC NGÂN TRANG [K]"
	var w: Dictionary = GameState.player["wallet"]
	var bsec := _add_section("🏦 NGÂN TRANG QUY ĐỔI LINH THẠCH (%s)" % XianxiaData.format_wallet_compact(w), Color("#ffd166"))
	var brow := HFlowContainer.new()
	bsec.add_child(brow)
	for pair in [["100 Bạc → 10 Hạ", "bac_to_ha"], ["10 Hạ → 100 Bạc", "ha_to_bac"], ["100 Hạ → 1 Trung", "ha_to_trung"], ["1 Trung → 100 Hạ", "trung_to_ha"], ["100 Trung → 1 Thượng", "trung_to_thuong"], ["1 Thượng → 100 Trung", "thuong_to_trung"]]:
		brow.add_child(_make_modal_btn(pair[0], Color("#ffd166"), GameState.exchange_currency.bind(pair[1])))

	var msec := _add_section("🛒 CHỢ GIAO DỊCH ĐỒNG ĐẠO", Color("#56b6ff"))
	msec.add_child(_make_modal_btn("🔄 Làm Mới Chợ (50 Bạc)", Color("#4de8ff"), GameState.refresh_market))
	var mg := GridContainer.new()
	mg.columns = 2
	msec.add_child(mg)
	for l in GameState.market_listings:
		var it: Dictionary = l["item"]
		var price := "%s◆%d Hạ" % [("💠%d Trung + " % int(l["price_trung_linh"])) if int(l["price_trung_linh"]) > 0 else "", int(l["price_ha_linh"])]
		var b := _make_modal_btn("[%s] %s +%d (Power %d)\nNgười bán: %s · Giá: %s" % [XianxiaData.RARITY_META[it["rarity"]]["name"], it["name"], int(it["upgrade_level"]), LootSystem.get_item_power_score(it), l["seller_name"], price], Color(XianxiaData.RARITY_META[it["rarity"]]["color"]), GameState.buy_market_listing.bind(l["id"]))
		b.custom_minimum_size = Vector2(500, 56)
		mg.add_child(b)

	var ssec := _add_section("📦 BÁN TRANG BỊ TỪ HÀNH TRANG", Color("#45f0a2"))
	var sg := HFlowContainer.new()
	ssec.add_child(sg)
	for it in GameState.player["inventory"]:
		sg.add_child(_make_modal_btn("Bán: %s +%d" % [it["name"], int(it["upgrade_level"])], Color(XianxiaData.RARITY_META[it["rarity"]]["color"]), GameState.sell_item_to_market.bind(it["id"])))

func _modal_sect() -> void:
	var sect: Dictionary = XianxiaData.SECTS[GameState.player["sect"]]
	var rank := XianxiaData.get_sect_rank(int(GameState.player["sect_contrib"]))
	_modal_title_lbl.text = "🏯 TÔNG MÔN — %s (%s)" % [sect["name"], sect["faction"]]
	var sec := _add_section("Chức vị: %s · Cống Hiến: %d · %s" % [rank["name"], int(GameState.player["sect_contrib"]), sect["bonus_text"]], Color(sect["color"]))
	var desc := Label.new()
	desc.text = sect["description"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	sec.add_child(desc)
	sec.add_child(_make_modal_btn("🎁 Nhận Bổng Lộc Tông Môn (+180 Bạc · +35 Hạ Linh · +30 Cống Hiến)", Color("#ffd166"), GameState.claim_sect_salary))

func _modal_quests() -> void:
	_modal_title_lbl.text = "📜 10 TIÊN LỆNH CHÍNH TUYẾN ĐA GIỚI DIỆN [J]"
	for q in XianxiaData.MAIN_QUESTS:
		var prog: Dictionary = {"current": 0, "completed": false, "claimed": false}
		for pr in GameState.player["quests"]:
			if pr["quest_id"] == q["id"]:
				prog = pr
				break
		var sec := _add_section("%d. %s  (%d/%d)" % [int(q["order"]), q["title"], int(prog["current"]), int(q["target_count"])], Color("#45f0a2") if bool(prog["claimed"]) else (Color("#ffd166") if bool(prog["completed"]) else Color("#56b6ff")))
		var l := Label.new()
		l.text = "%s\nThưởng: +%d Tu Vi · +%d Bạc · +%d Hạ Linh · +%d Hồn Phách" % [q["description"], int(q["reward_xp"]), int(q["reward_bac"]), int(q["reward_stones"]), int(q["reward_souls"])]
		sec.add_child(l)
		var row := HBoxContainer.new()
		sec.add_child(row)
		if bool(prog["claimed"]):
			row.add_child(_make_tag("✓ Đã Nhận Thưởng", Color("#45f0a2")))
		elif bool(prog["completed"]):
			row.add_child(_make_modal_btn("✦ NHẬN THƯỞNG NGAY!", Color("#45f0a2"), GameState.claim_quest_reward.bind(q["id"])))
		else:
			row.add_child(_make_btn("◎ Tới %s" % XianxiaData.WORLD_ZONES[q["target_zone_hint"]]["name"], Color("#56b6ff"), GameState.travel_to_zone.bind(q["target_zone_hint"])))

func _modal_inventory() -> void:
	_modal_title_lbl.text = "🎒 HÀNH TRANG & CHỈ SỐ NHÂN VẬT [I]"
	var st := GameState.get_player_stats()
	var ssec := _add_section("⚔ CHỈ SỐ CHIẾN ĐẤU TỔNG HỢP", Color("#ffd166"))
	var sl := Label.new()
	sl.text = "HP: %d | KHÍ: %d | ATK: %d | DEF: %d | Crit: %d%% (x%d%%) | Hút Máu: %d%% | Tốc Đánh: %d%% | Tốc Chạy: %.1f" % [int(st["max_hp"]), int(st["max_qi"]), int(st["atk"]), int(st["def"]), int(st["crit_chance"]), int(st["crit_mult"]), int(st["lifesteal"]), int(st["attack_speed"]), float(st["move_speed"])]
	ssec.add_child(sl)

	var isec := _add_section("📦 TÚI ĐỒ (%d/32)" % GameState.player["inventory"].size(), Color("#56b6ff"))
	for it in GameState.player["inventory"]:
		var rcol := Color(XianxiaData.RARITY_META[it["rarity"]]["color"])
		var row := HBoxContainer.new()
		isec.add_child(row)
		var eff := LootSystem.get_effective_item_stats(it)
		var lb := Label.new()
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.text = "[%s] %s +%d (%s · ATK %d DEF %d HP %d · Power %d)" % [XianxiaData.RARITY_META[it["rarity"]]["name"], it["name"], int(it["upgrade_level"]), it["slot"].to_upper(), int(eff["atk"]), int(eff["def"]), int(eff["hp"]), LootSystem.get_item_power_score(it)]
		lb.add_theme_color_override("font_color", rcol)
		row.add_child(lb)
		row.add_child(_make_modal_btn("Trang Bị", Color("#45f0a2"), GameState.equip_item_from_inventory.bind(it["id"])))
		row.add_child(_make_modal_btn("Phân Giải", Color("#ff8c42"), GameState.salvage_item.bind(it["id"])))

func _modal_forge() -> void:
	_modal_title_lbl.text = "🔥 LÒ THIÊN HỎA — CƯỜNG HÓA +15 · TẨY LUYỆN · DUNG HỢP [B]"
	var all_items: Array = []
	for w in GameState.player["weapons"]:
		all_items.append(w)
	all_items.append(GameState.player["armor"])
	all_items.append(GameState.player["talisman"])
	for inv in GameState.player["inventory"]:
		all_items.append(inv)
	if _forge_selected_id == "" and not all_items.is_empty():
		_forge_selected_id = all_items[0]["id"]
	var sel_item: Dictionary = {}
	for it in all_items:
		if it["id"] == _forge_selected_id:
			sel_item = it
			break
	if sel_item.is_empty() and not all_items.is_empty():
		sel_item = all_items[0]
		_forge_selected_id = sel_item["id"]

	var pick_sec := _add_section("1. CHỌN TRANG BỊ RÈN LUYỆN", Color("#ff8c42"))
	var flow := HFlowContainer.new()
	pick_sec.add_child(flow)
	for it in all_items:
		var is_sel: bool = str(it["id"]) == _forge_selected_id
		flow.add_child(_make_btn("%s +%d ★%d" % [it["name"], int(it["upgrade_level"]), int(it["stars"])], Color("#ffd166") if is_sel else Color(XianxiaData.RARITY_META[it["rarity"]]["color"]), _on_forge_select.bind(it["id"])))

	if not sel_item.is_empty():
		var act_sec := _add_section("2. THAO TÁC RÈN: %s +%d (%s)" % [sel_item["name"], int(sel_item["upgrade_level"]), XianxiaData.RARITY_META[sel_item["rarity"]]["name"]], Color("#ffd166"))
		var cost := LootSystem.get_upgrade_cost(sel_item)
		var row := HBoxContainer.new()
		act_sec.add_child(row)
		row.add_child(_make_modal_btn("⚒ Cường Hóa +%d (◆%d Hạ · ◈%d Hồn)" % [int(sel_item["upgrade_level"]) + 1, int(cost["stones"]), int(cost["souls"])], Color("#45f0a2"), GameState.forge_upgrade_item.bind(sel_item)))
		row.add_child(_make_modal_btn("✦ Tẩy Luyện Dòng (◆%d Hạ)" % (35 + int(sel_item["level"]) * 10), Color("#56b6ff"), GameState.forge_reforge_item.bind(sel_item)))

		var fsec := _add_section("3. DUNG HỢP CÙNG LOẠI (Cần 60 Hạ Linh + 2 Hồn Phách + 1 Phôi trong Túi)", Color("#d28aff"))
		var frow := HFlowContainer.new()
		fsec.add_child(frow)
		for inv in GameState.player["inventory"]:
			if inv["id"] != sel_item["id"] and inv["slot"] == sel_item["slot"]:
				frow.add_child(_make_modal_btn("Dung Hợp với %s" % inv["name"], Color("#d28aff"), GameState.forge_fuse_items.bind(sel_item["id"], inv["id"])))

func _modal_npc() -> void:
	var npc: Dictionary = GameState.active_npc if GameState.active_npc != null else {"name": "Thương Nhân Tiên Sơn", "title": "Tiếp Dẫn", "greeting": "Chào đạo hữu!"}
	_modal_title_lbl.text = "💬 %s — %s" % [npc["name"], npc["title"]]
	var sec := _add_section("", Color(npc.get("color", "#ffd166")))
	var gl := Label.new()
	gl.text = npc["greeting"]
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD
	sec.add_child(gl)
	var shop := _add_section("🛒 CỬA HÀNG TIÊN SƠN", Color("#45f0a2"))
	var g := GridContainer.new()
	g.columns = 2
	shop.add_child(g)
	for item in [["💚 Hồi Đầy Máu/Khí/Đan (80 Bạc)", "heal"], ["🧪 +1 Sức Chứa Huyết Đan (90 Hạ Linh)", "flask"], ["⚡ Tụ Linh Đan +160 Tu Vi (100 Hạ Linh)", "pill"], ["◈ Mua +4 Hồn Phách (80 Hạ Linh)", "souls"], ["📦 Rương Cổ Bảo (150 Hạ Linh)", "chest_dia"], ["📦 Rương Tiên Bảo (320 Hạ Linh)", "chest_thien"], ["👑 Rương Thiên Bảo (5 Trung Linh)", "chest_tien"]]:
		g.add_child(_make_modal_btn(item[0], Color("#ffd166"), GameState.buy_shop_item.bind(item[1])))

func _modal_levelup() -> void:
	_modal_title_lbl.text = "✦ ĐỘT PHÁ CẤP %d — CHỌN 1 BÍ KÍP ĐẠO QUẢ ([1] / [2] / [3])" % int(GameState.player["level"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_modal_body.add_child(row)
	for i in range(GameState.pending_level_choices.size()):
		var u: Dictionary = GameState.pending_level_choices[i]
		var st := int(GameState.player["dao_stacks"].get(u["id"], 0))
		var b := _make_btn("[%d] %s (Tầng %d/%d)\n%s\n\n%s" % [i + 1, u["name"], st + 1, int(u["max_stacks"]), u["subtitle"], u["description"]], Color(u["color"]), GameState.select_dao_upgrade.bind(u["id"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(280, 180)
		row.add_child(b)

func _modal_online() -> void:
	_modal_title_lbl.text = "🌐 REAL WEBSOCKET MMORPG SERVER & HOA SƠN LUẬN KIẾM PvP [F6]"
	var sec := _add_section("Trạng thái: %s · Online: %d" % ["ĐÃ KẾT NỐI" if MmoClient.connected else "OFFLINE (Chế độ Đơn/AI)", MmoClient.online_count], Color("#45f0a2") if MmoClient.connected else Color("#94a3b8"))
	var row := HBoxContainer.new()
	sec.add_child(row)
	var url_in := LineEdit.new()
	url_in.text = MmoClient.server_url
	url_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(url_in)
	if MmoClient.connected:
		row.add_child(_make_btn("Ngắt Kết Nối", Color("#ff4d6d"), _on_online_disconnect))
	else:
		row.add_child(_make_btn("Kết Nối Server MMO", Color("#45f0a2"), _on_online_connect.bind(url_in)))
	sec.add_child(_make_modal_btn("⚔ Chế Độ PvP 1v1: %s" % ("ĐANG BẬT" if bool(GameState.player["pvp_enabled"]) else "ĐANG TẮT"), Color("#ff3864") if bool(GameState.player["pvp_enabled"]) else Color("#45f0a2"), GameState.toggle_pvp))
	var hint := Label.new()
	hint.text = "Chạy Launch-MMO-Server.bat (hoặc node ../ma-kiem-luc/server/mmoServer.mjs) trên cổng 5188 — hỗ trợ cross-play cùng bản Electron/Web!"
	sec.add_child(hint)

func _modal_settings() -> void:
	_modal_title_lbl.text = "⚙ CÀI ĐẶT ĐỒ HỌA & HỆ THỐNG GODOT 4 [F2]"
	var sec := _add_section("Chất Lượng Đồ Họa 3D", Color("#4de8ff"))
	var row := HBoxContainer.new()
	sec.add_child(row)
	for qp in [["⚡ Máy Nhẹ", "low"], ["⚖ Cân Bằng", "medium"], ["✨ HD-2D Ultra", "high"]]:
		row.add_child(_make_modal_btn(qp[0], Color("#45f0a2") if GameState.graphics_quality == qp[1] else Color("#3b4f73"), GameState.set_graphics_quality.bind(qp[1])))
	var sec_ch := _add_section("Hiển Thị Nhân Vật & NPC (Codex-to-2D-Sprites × Nano Banana)", Color("#ffd166"))
	var row_ch := HBoxContainer.new()
	sec_ch.add_child(row_ch)
	for rmp in [["✨ 2.5D 8-Hướng Codex (Nhanh nhất)", "25d_8dir"], ["🧊 3D Banana Cel-Shaded (24 xương)", "3d_banana"], ["🎭 2.5D Puppet Cutout (10 xương)", "25d_puppet"]]:
		row_ch.add_child(_make_modal_btn(rmp[0], Color("#45f0a2") if GameState.char_render_mode == rmp[1] else Color("#3b4f73"), GameState.set_char_render_mode.bind(rmp[1])))
	var sec_pc := _add_section("🎨 PixelCore Engine Hậu Kỳ & Ánh Sáng [Phím tắt F5]", Color("#ff9ebc"))
	var row_pc := HBoxContainer.new()
	sec_pc.add_child(row_pc)
	for pcp in [["🌟 PixelCore Tiên Cảnh Lit", "pixelcore_lit"], ["🕹 PixelCore HD-2D Retro (Bayer4)", "pixelcore_hd2d"], ["⚡ Tắt Hậu Kỳ (ACES Gốc)", "off"]]:
		row_pc.add_child(_make_modal_btn(pcp[0], Color("#45f0a2") if GameState.pixelcore_mode == pcp[1] else Color("#3b4f73"), GameState.set_pixelcore_mode.bind(pcp[1])))
	var row2 := HBoxContainer.new()
	sec.add_child(row2)
	row2.add_child(_make_btn("✨ Bloom Glow: %s" % ("BẬT" if GameState.glow_enabled else "TẮT"), Color("#ffd166"), _on_toggle_glow))
	row2.add_child(_make_modal_btn("🎯 Auto-Aim: %s" % ("BẬT" if bool(GameState.player["auto_aim"]) else "TẮT"), Color("#56b6ff"), GameState.toggle_auto_aim))
	row2.add_child(_make_btn("🔊 Âm Thanh: %s" % ("TẮT" if AudioSynth.is_muted() else "BẬT"), Color("#ffd166"), _on_toggle_mute_modal))
	row2.add_child(_make_btn("💾 Lưu Nhân Vật Ngay", Color("#45f0a2"), GameState.save_character.bind(false)))

func _modal_models() -> void:
	_modal_title_lbl.text = "🧊 QUẢN LÝ MÔ HÌNH 3D .GLB / .FBX KHUNG XƯƠNG [O]"
	var cnt := renderer.glb_ready_count if renderer != null else 0
	var tot := renderer.glb_total_count if renderer != null else 29
	var sec := _add_section("Đã nạp thông minh (Lazy-Load) %d/%d mô hình 3D (6 Nhân Vật .GLB Khung Xương + 11 Quái/Tọa Kỵ .GLB + 12 Pack .FBX Tối Ưu GeForce 920M)" % [cnt, tot], Color("#45f0a2"))
	var row := HBoxContainer.new()
	sec.add_child(row)
	for sl in [["Nạp .GLB cho BOSS", "boss"], ["Nạp .GLB cho QUÁI", "monster"], ["Nạp .GLB cho CÔNG TRÌNH", "landmark"]]:
		var cur := str(renderer.custom_glb_names.get(sl[1], "Mặc định")) if renderer != null else "Mặc định"
		row.add_child(_make_btn("%s\n(%s)" % [sl[0], cur], Color("#56b6ff"), _on_open_glb_picker.bind(sl[1])))

	var rsec := _add_section("⚔ 6 MODEL NHÂN VẬT 3D KHUNG XƯƠNG (res://assets/models/chars/)", Color("#ffd166"))
	var rg := GridContainer.new()
	rg.columns = 2
	rsec.add_child(rg)
	for sid in XianxiaData.SECT_ORDER:
		var s: Dictionary = XianxiaData.SECTS[sid]
		var lbl := Label.new()
		lbl.text = "• %s (char_%s.glb): %s" % [s["name"], sid, str(SECT_MESH_STATS.get(sid, ""))]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(s["color"]))
		rg.add_child(lbl)

	var fsec := _add_section("🏔 13 PACK .FBX ĐÃ TÍCH HỢP (res://assets/models/fbx/)", Color("#4de8ff"))
	var fl := Label.new()
	fl.text = "• NatureAssetsUniverse (51 cây/tinh thể/linh thảo/cổng/xương) · StoneSets (tường đá, cột đá, Thổ Độn [6])\n• TallRock 1-3 (sơn phong đảo bay) · Lanterns (đèn lồng Tiên Sơn) · Medieval_Chest (rương cổ bảo)\n• Aegis Sword (Ngự Kiếm, Cự Kiếm VFX, Kiếm Linh, Tế Đàn) · Realistic Deer (Tọa kỵ Tiên Lộc có texture)\n• Black Knight (Pháp Tướng Thiên Địa [Y], Tinh Hà Kiếm Sứ) · GolemHumanoid / Creature_V2 / Monster_001 (Quái & Boss)"
	fl.add_theme_font_size_override("font_size", 11)
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD
	fsec.add_child(fl)

func _modal_help() -> void:
	_modal_title_lbl.text = "📖 HƯỚNG DẪN PHÍM TẮT — TIÊN NGHỊCH · ĐẠP THIÊN KỶ (GODOT 4 V5)"
	var sec := _add_section("Điều Khiển Chiến Đấu & Hệ Thống", Color("#ffd166"))
	var l := Label.new()
	l.text = "• WASD / Mũi Tên: Di chuyển · Cuộn Chuột: Zoom\n• Camera Bám Chuột [V]: Iso 3D tự lia nhìn theo trỏ chuột + tự xoay khi đưa trỏ sát mép (hoặc kéo chuột phải) ↔ Sau Vai 360° tự xoay bám chuột (giữ [Alt] để hiện trỏ bấm UI!)\n• Chuột Trái: Đánh Thường 3 Combo (Animation Khung Xương + Kiếm Khí 3D Anime) · [Space]: Thân Pháp\n• [Q] [E] [R] [5]: 4 Tuyệt Kỹ Độc Quyền Của 6 Môn Phái (VFX Roblox-Anime 3D Đa Tầng) · [6]: Thổ Độn Thạch Bích\n• [G]: Khai Mở Ý Cảnh Biến Đổi Trời Đất · [Y]: Hiển Hóa Pháp Tướng · [U]: Cưỡi/Thu Tọa Kỵ\n• [1]-[4] / [Tab]: Đổi 4 Vũ Khí Ngũ Hành · [F]: Uống Huyết Đan · [X]: Tương Tác NPC/Tinh Môn\n• [P]: Tọa Thiền Tụ Linh · [Z]: Auto Cày Quái · [F2]: Đổi Kiểu 2.5D 8-Hướng / 3D Banana / Đồ Họa\n• [N]: 4 Giới Diện (12 Map) & Tháp Trấn Ma · [T]: Ý Cảnh/Thân Pháp/Danh Hiệu/Thiên Nghịch Châu\n• [I]: Túi Đồ · [B]: Lò Rèn +15 · [C]: Luyện Đan · [K]: Chợ & Ngân Trang · [J]: Nhiệm Vụ · [L]: Tông Môn\n• [F3]: Đổi Thời Khắc · [F4]: Độ Kiếp 9 Thiên Lôi · [F6]: Online MMO/PvP · [O]: Nạp .GLB"
	sec.add_child(l)

func _modal_gameover() -> void:
	_modal_title_lbl.text = "☠ NGUYÊN THẦN TRỌNG THƯƠNG"
	var sec := _add_section("Đạo hữu đã gục ngã giữa chiến trường Tiên Vực!", Color("#ff3864"))
	sec.add_child(_make_btn("✦ HỒI SINH TẠI HẰNG NHẠC TIÊN SƠN ([Enter / Space])", Color("#45f0a2"), GameState.revive_at_sect_hub))
