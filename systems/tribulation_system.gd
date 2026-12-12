extends Node

const FX := preload("res://vfx/spell_volume.gd")


var _active: bool = false
var _strikes_left: int = 0
var _timer: float = 0.0
var _zone := 0

func _ready() -> void:
	Events.zone_changed.connect(func(_id, _data):
		_zone += 1
		_active = false
	)

func _process(delta: float) -> void:
	if not Events.menu_active and Input.is_action_just_pressed("breakthrough") and not _active:
		start_tribulation()

	if not _active:
		return

	_timer -= delta
	if _timer <= 0.0:
		_spawn_lightning()
		_strikes_left -= 1
		if _strikes_left <= 0:
			_active = false
			GameState.complete_breakthrough()
		else:
			_timer = 1.05

func start_tribulation() -> void:
	if not GameState.can_breakthrough():
		Events.notification_pushed.emit("Tu vi chưa viên mãn để dẫn Thiên Kiếp! (%.0f/%.0f)" % [GameState.current_qi, GameState.get_qi_need()])
		return
	if not GameState.is_major_breakthrough():
		GameState.complete_breakthrough()
		return
	_active = true
	_strikes_left = 4 + GameState.realm_tier
	_timer = 0.4
	Events.notification_pushed.emit("THIÊN KIẾP GIÁNG LÂM! Ngự Không né vòng sét đỏ!")

func _spawn_lightning() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var sr := get_tree().current_scene
	if player == null or sr == null:
		return

	var target_pos := Vector3(
		player.global_position.x + randf_range(-2.2, 2.2),
		0.06,
		player.global_position.z + randf_range(-2.2, 2.2)
	)
	var generation := _zone
	target_pos.y = player.sample_ground_y(target_pos.x,target_pos.z) + 0.06
	Events.art_charge.emit("b","ice",target_pos,0.75)
	await get_tree().create_timer(0.75).timeout
	if generation != _zone or not is_instance_valid(sr):
		return
	Events.art_impact.emit("b","ice",target_pos)
	Events.surface_struck.emit(target_pos,2.2,Color(0,1,0,1))
	var bolt := Node3D.new()
	sr.add_child(bolt)
	bolt.global_position = target_pos
	var a := Vector3.ZERO
	for i in 13:
		var b := Vector3(randf_range(-0.7,0.7),float(i+1)*1.4,randf_range(-0.6,0.6))
		FX.rod(bolt,a,b,0.19,Color("#3258A4"),0.59)
		FX.rod(bolt,a+Vector3.FORWARD*0.10,b+Vector3.FORWARD*0.1,0.105,Color("#C8FAFF"),0.48)
		if i%3 == 1:
			FX.rod(bolt,b,b+Vector3(1.42,-2.6,-0.8),0.084,Color("#86EAFE"))
		a = b
	var flash := bolt.create_tween()
	flash.tween_property(bolt,"scale",Vector3(0.01,1,0.01),0.32)
	flash.tween_callback(bolt.queue_free)
	Events.camera_trauma_requested.emit(0.42)
	FX.spawn(sr, target_pos + Vector3(0, 0.08, 0), FX.Shape.IMPACT, 5.2, 0.55, Color(0.65, 0.85, 1.0))

	if is_instance_valid(player):
		var dxz := Vector2(player.global_position.x - target_pos.x, player.global_position.z - target_pos.z).length()
		if dxz <= 2.15 and player.global_position.y - target_pos.y < 2.2 and player.has_method("take_damage"):
			player.take_damage(24.0 + GameState.realm_tier * 18.0)
