extends Node

const TEX_PLUNGE := preload("res://assets/vfx/vfx_plunge_shatter.png")

var _active: bool = false
var _strikes_left: int = 0
var _timer: float = 0.0

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("breakthrough") and not _active:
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
	var marker := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.1
	cyl.bottom_radius = 2.1
	cyl.height = 0.05
	marker.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.18, 0.22, 0.52)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.25, 0.25)
	mat.emission_energy_multiplier = 2.2
	marker.material_override = mat

	sr.add_child(marker)
	marker.global_position = target_pos

	await get_tree().create_timer(0.75).timeout
	Events.camera_trauma_requested.emit(0.42)
	FlipbookBurst3D.spawn(sr, target_pos + Vector3(0, 0.08, 0), TEX_PLUNGE, 5.2, 0.55, Color(0.65, 0.85, 1.0), 2.8, false, true, 0.6, 1.25, 1, true, 3.2)

	if is_instance_valid(player):
		var dxz := Vector2(player.global_position.x - target_pos.x, player.global_position.z - target_pos.z).length()
		if dxz <= 2.15 and player.global_position.y < 2.2 and player.has_method("take_damage"):
			player.take_damage(24.0 + GameState.realm_tier * 18.0)
	if is_instance_valid(marker):
		marker.queue_free()
