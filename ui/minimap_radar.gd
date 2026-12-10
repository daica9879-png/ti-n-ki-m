class_name MinimapRadar
extends Control
## La Bàn Tiên Giới (Circular 2.5D Radar Mini-Map) in top-right corner!
## Plots live Teleport Portals (cyan), Spirit Veins / Bosses (gold), Monster Camps & Active Enemies (red),
## and displays current Sub-Region POI name + Active Enemy Count + [F8] Graphics Preset!

const RADAR_RADIUS := 68.0
const WORLD_SCAN_RANGE := 135.0

var _world_manager: Node = null
var _player: Node3D = null
var _subregion_lbl: Label = null
var _stats_lbl: Label = null
var _high_quality: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(168, 198)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_labels()
	Events.subregion_changed.connect(_on_subregion)
	Events.graphics_quality_changed.connect(func(hq: bool): _high_quality = hq; _refresh_stats())

func bind(wm: Node, p: Node3D) -> void:
	_world_manager = wm
	_player = p

func _build_labels() -> void:
	_subregion_lbl = Label.new()
	_subregion_lbl.position = Vector2(0, 148)
	_subregion_lbl.size = Vector2(168, 22)
	_subregion_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subregion_lbl.add_theme_font_size_override("font_size", 12)
	_subregion_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56))
	_subregion_lbl.text = "◈ Khu Trung Tâm ◈"
	add_child(_subregion_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.position = Vector2(0, 168)
	_stats_lbl.size = Vector2(168, 22)
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 11)
	_stats_lbl.add_theme_color_override("font_color", Color(0.70, 0.88, 0.92))
	_stats_lbl.text = "Quái: 0 | [F8] HH3D Cao"
	add_child(_stats_lbl)

func _on_subregion(poi_name: String) -> void:
	if _subregion_lbl:
		_subregion_lbl.text = "◈ %s ◈" % poi_name

func _process(_delta: float) -> void:
	queue_redraw()
	_refresh_stats()

func _refresh_stats() -> void:
	if _stats_lbl == null:
		return
	var active_n := 0
	if _world_manager != null and _world_manager.has_method("get_active_enemy_count"):
		active_n = int(_world_manager.call("get_active_enemy_count"))
	var q_txt := "HH3D Cao" if _high_quality else "Trung Bình"
	_stats_lbl.text = "Quái gần: %d | [F8] %s" % [active_n, q_txt]

func _draw() -> void:
	var center := Vector2(84.0, 76.0)
	# Deep jade-indigo compass backdrop + ornate golden rim
	draw_circle(center, RADAR_RADIUS + 3.0, Color(0.86, 0.72, 0.34, 0.85))
	draw_circle(center, RADAR_RADIUS, Color(0.04, 0.07, 0.12, 0.84))
	draw_arc(center, RADAR_RADIUS * 0.55, 0.0, TAU, 36, Color(0.32, 0.56, 0.62, 0.28), 1.0)
	draw_line(center - Vector2(RADAR_RADIUS, 0), center + Vector2(RADAR_RADIUS, 0), Color(0.32, 0.56, 0.62, 0.20), 1.0)
	draw_line(center - Vector2(0, RADAR_RADIUS), center + Vector2(0, RADAR_RADIUS), Color(0.32, 0.56, 0.62, 0.20), 1.0)

	if _player == null or not is_instance_valid(_player) or _world_manager == null:
		return
	var ppos := _player.global_position
	var scale_f := (RADAR_RADIUS - 8.0) / WORLD_SCAN_RANGE

	# 1. Draw Monster Camps & Spirit Vein Shrines
	var ed: WorldEncounterDirector = _world_manager.get("encounter_director") as WorldEncounterDirector
	if ed != null:
		for c in ed.camps:
			var cp: Vector3 = c["pos"] as Vector3
			var rel := Vector2(cp.x - ppos.x, cp.z - ppos.z) * scale_f
			if rel.length() > RADAR_RADIUS - 6.0:
				rel = rel.normalized() * (RADAR_RADIUS - 6.0)
			var pt := center + rel
			var is_boss := "boss" in String(c["id"])
			if is_boss:
				draw_circle(pt, 5.2, Color(1.0, 0.78, 0.22, 0.96))
				draw_circle(pt, 2.8, Color(1.0, 0.24, 0.28, 1.0))
			elif bool(c["vein"]):
				draw_circle(pt, 4.0, Color(0.35, 1.0, 0.80, 0.90))
			elif not bool(c["cleared"]):
				draw_circle(pt, 2.8, Color(0.96, 0.36, 0.38, 0.78))

	# 2. Draw Live Active Enemies nearby (crisp red specks!)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and is_instance_valid(e):
			var ep := (e as Node3D).global_position
			var rel := Vector2(ep.x - ppos.x, ep.z - ppos.z) * scale_f
			if rel.length() <= RADAR_RADIUS - 4.0:
				draw_circle(center + rel, 2.0, Color(1.0, 0.32, 0.34, 0.95))

	# 3. Draw 3D Teleport Portals (glowing cyan diamonds!)
	var zdict: Dictionary = _world_manager.get("current_zone_dict") as Dictionary
	for pcfg in zdict.get("portals", []):
		if pcfg is Dictionary:
			var pa: Array = pcfg.get("pos", [0.0, 0.0])
			var rel := Vector2(float(pa[0]) - ppos.x, float(pa[1]) - ppos.z) * scale_f
			if rel.length() > RADAR_RADIUS - 6.0:
				rel = rel.normalized() * (RADAR_RADIUS - 6.0)
			var pt := center + rel
			var col := Color(0.75, 0.48, 1.0) if String(pcfg.get("style", "")) == "star_void" else Color(0.32, 0.98, 1.0)
			draw_colored_polygon(PackedVector2Array([pt + Vector2(0, -5), pt + Vector2(5, 0), pt + Vector2(0, 5), pt + Vector2(-5, 0)]), col)

	# 4. Draw Player Sovereign Arrow at exact compass center!
	draw_circle(center, 4.2, Color(1.0, 0.96, 0.78, 1.0))
	draw_circle(center, 2.2, Color(0.28, 0.92, 1.0, 1.0))
