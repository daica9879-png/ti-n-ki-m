extends Node

const ENEMY_SCENE := preload("res://entities/enemy/enemy.tscn")

var world_spec: WorldSpec = null
var catalog: ModelCatalog = null
var _tide_active: bool = false
var _wave: int = 0

func bind_world(p_spec: WorldSpec, p_catalog: ModelCatalog) -> void:
	world_spec = p_spec
	catalog = p_catalog

func _process(_delta: float) -> void:
	if not Events.menu_active and Input.is_action_just_pressed("trigger_beast_tide") and not _tide_active:
		start_beast_tide()

func start_beast_tide() -> void:
	if _tide_active:
		return
	_tide_active = true
	_wave += 1
	Events.beast_tide_started.emit(_wave)
	Events.notification_pushed.emit("SỰ KIỆN: VẠN YÊU CÔNG ĐÀI — Đợt %d (Yêu Binh + Phi Yêu)!" % _wave)

	var total := 5 + _wave * 2
	for i in range(total):
		var role := "phi_yeu" if (i % 3 == 1) else "yeu_binh"
		if i == total - 1:
			role = "yeu_soai"
		_spawn_enemy_at_ring(role, 16.0 + randf_range(0.0, 5.0))
		await get_tree().create_timer(0.45).timeout

	_tide_active = false
	Events.beast_tide_ended.emit(true)

func _spawn_enemy_at_ring(role: String, radius: float) -> void:
	var sr := get_tree().current_scene
	if sr == null or catalog == null:
		return
	var angle := randf() * TAU
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not player:
		return
	var px := player.global_position.x + cos(angle)*radius
	var pz := player.global_position.z + sin(angle)*radius
	var gy := world_spec.sample_height(px, pz) if world_spec else 0.0
	var enemy := ENEMY_SCENE.instantiate()
	sr.add_child(enemy)
	enemy.global_position = Vector3(px, gy + 0.1, pz)
	enemy.setup_3d_enemy(role, world_spec, catalog)
