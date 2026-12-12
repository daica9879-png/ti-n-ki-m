class_name MinimapRadar
extends Control
const Atlas := preload("res://world/frontier/atlas.gd")
const Kit := preload("res://ui/small_magic_theme.gd")
const RADIUS := 48.0
var _player: Node3D
var _world: Node
var _poi := ""
var _quality := ""

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Events.subregion_changed.connect(func(poi): _poi = poi)
	Events.graphics_quality_changed.connect(func(high): _quality = "Cao" if high else "Trung bình")

func bind(wm: Node, player: Node3D) -> void:
	_player = player
	_world = wm

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Events.world_atlas_toggle_requested.emit()
		accept_event()

func _process(_delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_world):
		tooltip_text = "%s   ·   %d địch   ·   %s [F8]" % [_poi,_world.get_active_enemy_count(),_quality]
		queue_redraw()

func _offset(pos: Vector3) -> Vector2:
	var delta := pos - _player.global_position
	return (Vector2(delta.x,delta.z)*0.85).limit_length(RADIUS-7)

func _draw() -> void:
	var c := size*0.5
	draw_circle(c,RADIUS,Color(Kit.INK,0.57))
	draw_arc(c,RADIUS,0,TAU,80,Kit.GOLD,1.3,true)
	draw_arc(c,RADIUS*0.5,0,TAU,56,Color(Kit.DIM,0.26),1.0,true)
	for i in 32:
		var d := Vector2.UP.rotated(i*TAU/32.0)
		draw_line(c+d*(41 if i%8==0 else 45),c+d*48,Kit.GOLD,1.0,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-4,-42),c+Vector2(4,-42),c+Vector2(0,-51)]),Kit.LIGHT)
	if not is_instance_valid(_player) or not is_instance_valid(_world):
		return
	var stream = _world.frontier_stream
	var local_boss := ""
	if stream:
		var index: int = stream.region_index
		local_boss = _world.world_spec.frontier.regions[index].id + "_boss"
		var hub := Atlas.center(index)
		Kit.polygon(self,c+_offset(Vector3(hub.x,0,hub.y)),4,4,Kit.JADE)
		for herb in stream.visible_resources():
			draw_circle(c+_offset(herb),2,Kit.ELEMENTS[2])
	var director := _world.encounter_director as WorldEncounterDirector
	if director:
		for camp in director.camps:
			if stream and camp.id != local_boss and camp.pos.distance_squared_to(_player.global_position)>10000:
				continue
			if stream and camp.cleared:
				continue
			var at := c+_offset(camp.pos)
			if "boss" in str(camp.id):
				Kit.polygon(self,at,4,5,Kit.GOLD)
			elif camp.vein:
				draw_circle(at,3,Kit.JADE)
			elif not camp.cleared:
				draw_circle(at,2,Kit.CINNABAR)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node3D and _player.global_position.distance_to(enemy.global_position)<51:
			draw_circle(c+_offset(enemy.global_position),2.2,Kit.CINNABAR)
	for portal in _world.current_zone_dict.get("portals",[]):
		var pos := Vector3(portal.pos[0],0,portal.pos[1])
		if stream and pos.distance_squared_to(_player.global_position)>14400:
			continue
		var pt := c+_offset(pos)
		Kit.polygon(self,pt,4,4,Kit.ELEMENTS[0])
	draw_circle(c,4,Kit.PAPER)
	draw_circle(c,2,Kit.JADE)
