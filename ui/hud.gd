extends CanvasLayer

@onready var realm_label: Label = $TopLeftPanel/VBox/RealmLabel
@onready var flight_mode_label: Label = $TopLeftPanel/VBox/FlightModeLabel
@onready var hp_bar: ProgressBar = $TopLeftPanel/VBox/HPBar
@onready var flight_bar: ProgressBar = $TopLeftPanel/VBox/FlightBar
@onready var pressure_bar: ProgressBar = $TopLeftPanel/VBox/PressureBar
@onready var qi_bar: ProgressBar = $TopLeftPanel/VBox/QiBar
@onready var stance_label: Label = $BottomBar/VBox/StanceLabel
@onready var slot_dash: Label = $BottomBar/VBox/SkillsRow/SlotDash
@onready var slot_q: Label = $BottomBar/VBox/SkillsRow/SlotQ
@onready var slot_e: Label = $BottomBar/VBox/SkillsRow/SlotE
@onready var slot_r: Label = $BottomBar/VBox/SkillsRow/SlotR
@onready var notify_label: Label = $NotifyLabel

var sect_menu: SectCultivationMenu = null
var world_atlas: WorldAtlasUI = null
var mmorpg_hub: MmorpgHubUI = null
var minimap_radar: MinimapRadar = null
var _zone_badge: Label = null
var _portal_prompt: Label = null
var _is_aerial: bool = false
var _is_meditating: bool = false
var _zone_name: String = "Thanh Trúc Động Phủ"
var _zone_size: String = "Nhỏ (40×40m)"

func _ready() -> void:
	sect_menu = SectCultivationMenu.new()
	sect_menu.name = "SectCultivationMenu"
	add_child(sect_menu)

	world_atlas = WorldAtlasUI.new()
	world_atlas.name = "WorldAtlasUI"
	add_child(world_atlas)

	mmorpg_hub = MmorpgHubUI.new()
	mmorpg_hub.name = "MmorpgHubUI"
	add_child(mmorpg_hub)

	_build_world_overlays()

	Events.hp_changed.connect(_on_hp_changed)
	Events.flight_qi_changed.connect(_on_flight_qi_changed)
	Events.pressure_changed.connect(_on_pressure_changed)
	Events.qi_changed.connect(_on_qi_changed)
	Events.realm_breakthrough.connect(_on_realm_changed)
	Events.build_changed.connect(_on_build_changed)
	Events.stance_changed.connect(_on_stance_changed)
	Events.meditation_changed.connect(_on_meditation_changed)
	Events.skill_cooldown_updated.connect(_on_skill_cd)
	Events.notification_pushed.connect(_on_notify)
	Events.zone_changed.connect(_on_zone_changed)
	Events.portal_prompt_changed.connect(_on_portal_prompt)
	Events.world_atlas_toggle_requested.connect(_toggle_world_atlas)

	_refresh_realm()
	_on_hp_changed(GameState.current_hp, GameState.get_max_hp())
	_on_flight_qi_changed(GameState.current_flight_qi, GameState.player_stats.max_flight_qi, GameState.flight_exhausted)
	_on_pressure_changed(GameState.spirit_pressure, GameState.MAX_PRESSURE)
	_on_qi_changed(GameState.current_qi, GameState.get_qi_need())
	_on_stance_changed(false, 0.0)

func bind_world_manager(wm: Node, p_player: Node3D = null) -> void:
	if world_atlas:
		world_atlas.bind_world_manager(wm)
	if mmorpg_hub:
		mmorpg_hub.bind(wm, p_player)
	if minimap_radar:
		minimap_radar.bind(wm, p_player)

func _build_world_overlays() -> void:
	# Top-right compact Zone & Atlas badge
	var badge_panel := PanelContainer.new()
	badge_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge_panel.offset_left = -355
	badge_panel.offset_right = -14
	badge_panel.offset_top = 12
	badge_panel.offset_bottom = 66
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.08, 0.13, 0.82)
	bsb.border_color = Color(0.86, 0.72, 0.34, 0.75)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(6)
	bsb.content_margin_left = 12
	bsb.content_margin_right = 12
	bsb.content_margin_top = 6
	bsb.content_margin_bottom = 6
	badge_panel.add_theme_stylebox_override("panel", bsb)
	add_child(badge_panel)

	_zone_badge = Label.new()
	_zone_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_zone_badge.add_theme_font_size_override("font_size", 13)
	_zone_badge.add_theme_color_override("font_color", Color(0.95, 0.92, 0.74))
	_zone_badge.text = "✦ Thanh Trúc Động Phủ · 128×128m\n[N] Giới Đồ · [G] Cổng · [F8] Đồ Họa"
	badge_panel.add_child(_zone_badge)

	# Circular Xianxia Compass Mini-Map Radar right beneath Zone Badge!
	minimap_radar = MinimapRadar.new()
	minimap_radar.name = "MinimapRadar"
	minimap_radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap_radar.offset_left = -182
	minimap_radar.offset_right = -14
	minimap_radar.offset_top = 72
	minimap_radar.offset_bottom = 270
	add_child(minimap_radar)

	# Centered Portal Interaction Pill above bottom bar
	_portal_prompt = Label.new()
	_portal_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_portal_prompt.offset_left = -260
	_portal_prompt.offset_right = 260
	_portal_prompt.offset_top = -158
	_portal_prompt.offset_bottom = -124
	_portal_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_prompt.add_theme_font_size_override("font_size", 18)
	_portal_prompt.add_theme_color_override("font_color", Color(0.55, 1.0, 0.92))
	_portal_prompt.visible = false
	add_child(_portal_prompt)

func _toggle_world_atlas() -> void:
	if world_atlas == null:
		return
	world_atlas.visible = not world_atlas.visible
	if world_atlas.visible:
		world_atlas.refresh()

func _on_zone_changed(_zid: String, zdict: Dictionary) -> void:
	_zone_name = String(zdict.get("name", _zid))
	_zone_size = String(zdict.get("size_label", ""))
	if _zone_badge:
		_zone_badge.text = "✦ %s · %s\n[N] 8 Thế Giới · [U] Tiên Phủ · [O] Reload AAA" % [_zone_name, _zone_size]
	if world_atlas and world_atlas.visible:
		world_atlas.refresh()

func _on_portal_prompt(show_p: bool, label: String, _portal: Node) -> void:
	if _portal_prompt:
		_portal_prompt.visible = show_p
		_portal_prompt.text = "❖ %s ❖" % label

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if (kc == KEY_K or kc == KEY_TAB) and sect_menu != null:
			sect_menu.visible = not sect_menu.visible
			if sect_menu.visible:
				sect_menu.refresh_from_state()
		elif kc == KEY_U and mmorpg_hub != null:
			mmorpg_hub.visible = not mmorpg_hub.visible
			if mmorpg_hub.visible:
				mmorpg_hub.refresh()

func _refresh_realm() -> void:
	var st := GameState.player_stats
	var sect_name := String(GameState.builder.get_current_sect().get("name", "Tán Tu")) if GameState.builder else "Tán Tu"
	realm_label.text = "%s · %s  |  ATK %d · Giáp %d" % [
		GameState.get_display_realm_name(),
		sect_name,
		int(st.atk),
		int(st.armor)
	]
	flight_mode_label.text = "Bay: %s | [N] 8 Map · [U] Tiên Phủ · [V] Cam · [F9/F10] Ngày/Thời Tiết · [H] Ngựa · [O] AAA" % st.flight_title
	_update_dash_slot_label(0.0)
	_refresh_qe_labels()

func _refresh_qe_labels() -> void:
	if GameState.builder == null:
		return
	var dq := GameState.builder.get_skill_dict("q")
	var de := GameState.builder.get_skill_dict("e")
	var dr := GameState.builder.get_skill_dict("r")
	slot_q.text = "[Q]\n" + String(dq.get("name", "Chiêu Q"))
	slot_q.modulate = Color(0.82, 0.98, 1.0)
	slot_e.text = "[E]\n" + String(de.get("name", "Chiêu E"))
	slot_e.modulate = Color(1.0, 0.90, 0.55)
	var ready_r := GameState.spirit_pressure >= GameState.MAX_PRESSURE
	slot_r.text = "[R] %s\n%s" % [String(dr.get("name", "Tuyệt Kỹ")), ("SẴN SÀNG!" if ready_r else "Linh Áp %d%%" % int(GameState.spirit_pressure))]
	slot_r.modulate = Color(1.0, 0.90, 0.35) if ready_r else Color(0.65, 0.65, 0.72)

func _on_hp_changed(cur: float, mx: float) -> void:
	hp_bar.max_value = mx
	hp_bar.value = cur

func _on_flight_qi_changed(cur: float, mx: float, exhausted: bool) -> void:
	flight_bar.max_value = mx
	flight_bar.value = cur
	flight_bar.modulate = Color(1.0, 0.58, 0.25) if exhausted else Color(0.45, 0.96, 1.0)

func _on_pressure_changed(cur: float, mx: float) -> void:
	pressure_bar.max_value = mx
	pressure_bar.value = cur
	var ready := cur >= mx
	pressure_bar.modulate = Color(1.0, 0.88, 0.3) if ready else Color(0.85, 0.72, 0.35)
	_refresh_qe_labels()

func _on_qi_changed(cur: float, mx: float) -> void:
	qi_bar.max_value = mx
	qi_bar.value = cur

func _on_realm_changed(_r: int, _s: int, _label: String) -> void:
	_refresh_realm()
	_on_stance_changed(_is_aerial, 0.0)

func _on_build_changed(_sect: Dictionary, _summary: String) -> void:
	_refresh_realm()

func _on_meditation_changed(med: bool) -> void:
	_is_meditating = med
	_on_stance_changed(_is_aerial, 0.0)

func _on_stance_changed(aerial: bool, _alt: float) -> void:
	_is_aerial = aerial
	var st := GameState.player_stats
	if _is_meditating:
		stance_label.text = "❖ ĐẢ TỌA TĨNH TU — Đang Hấp Thu Linh Khí ([C] Dừng) ❖"
		stance_label.modulate = Color(0.52, 1.0, 0.78)
	elif aerial:
		stance_label.text = "✦ %s (NGỰ KHÔNG) — [Space/F] Hạ Cánh ✦" % st.flight_title.to_upper()
		stance_label.modulate = Color(1.0, 0.90, 0.45) if GameState.realm_tier >= 4 else Color(0.48, 0.98, 1.0)
	else:
		stance_label.text = "◈ ĐỊA BỘ — [Space] Bay | [K] Vạn Đạo Công Pháp | [F1-F5] 5 Thế Lực ◈"
		stance_label.modulate = Color(0.88, 0.94, 0.96)
	_update_dash_slot_label(0.0)

func _update_dash_slot_label(remaining: float) -> void:
	var ready := remaining <= 0.05
	var st := GameState.player_stats
	if not ready:
		slot_dash.text = "[Shift/RClick]\nHồi %.1fs" % remaining
		slot_dash.modulate = Color(0.55, 0.58, 0.65)
		return
	var dd := GameState.builder.get_skill_dict("dash") if GameState.builder else {}
	var d_name := String(dd.get("name", "Ngự Kiếm Xung Tiêu"))
	if _is_aerial and st and st.has_spatial_rift():
		slot_dash.text = "[Shift/RClick · ĐỘN]\n%s (%.0fm)" % [d_name, st.blink_range]
		slot_dash.modulate = Color(0.72, 0.86, 1.0)
	else:
		slot_dash.text = "[Shift/RClick]\n" + d_name
		slot_dash.modulate = Color.WHITE

func _on_skill_cd(slot: String, remaining: float, _duration: float) -> void:
	var ready := remaining <= 0.05
	match slot:
		"dash":
			_update_dash_slot_label(remaining)
		"q":
			if ready:
				_refresh_qe_labels()
			else:
				slot_q.text = "[Q]\nHồi %.1fs" % remaining
				slot_q.modulate = Color(0.55, 0.58, 0.65)
		"e":
			if ready:
				_refresh_qe_labels()
			else:
				slot_e.text = "[E]\nHồi %.1fs" % remaining
				slot_e.modulate = Color(0.55, 0.58, 0.65)

func _on_notify(text: String) -> void:
	notify_label.text = text
	notify_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(notify_label, "modulate:a", 0.0, 0.55)
