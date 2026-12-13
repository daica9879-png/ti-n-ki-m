extends SceneTree
## The sprite library loads, every preset spawns sprites that clean up after
## themselves, and a realm breakthrough calls down the tribulation.
var failures := 0
var total := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _count(n: Node) -> int:
	var c := 1 if n is SpriteFX else 0
	for ch in n.get_children():
		c += _count(ch)
	return c

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	for sprite: String in SpriteFX.SPRITES:
		var tex := SpriteFX.texture(sprite)
		check(tex != null and tex.get_width() >= 256, "sprite %s loads" % sprite)
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	DaoVFX.blink(stage, Vector3.ZERO, Vector3(3, 0, 1), Color.CYAN)
	check(_count(stage) >= 3, "Thuấn Bộ blink leaves ring, thread and star")
	var before := _count(stage)
	DaoVFX.cloud_kick(stage, Vector3.ZERO, 3)
	check(_count(stage) - before >= 10, "great launch kicks out cloud, pillar and crest")
	before = _count(stage)
	for shape in 11:
		DaoVFX.technique(stage, Vector3(shape * 4, 1, 0), shape, 3.0, 0.5, Color.ORANGE)
	check(_count(stage) - before >= 11, "every technique shape gets a sprite accent")
	var target := Node3D.new()
	stage.add_child(target)
	before = _count(stage)
	DaoVFX.tribulation(target, 9)
	var spawned := _count(stage) - before
	check(spawned >= 30, "tribulation at Khuy Niết: seals, strikes and golden light (%d)" % spawned)
	var bolts := 0
	for n in stage.get_children():
		if n is SpriteFX and not (n as SpriteFX).visible:
			bolts += 1
	check(bolts >= 8, "strikes wait their turn (%d delayed)" % bolts)
	await _frames(5)
	check(_count(stage) > 0, "effects still playing")
	# Everything fades and frees itself.
	await create_timer(6.0).timeout
	check(_count(stage) == 0, "all sprites cleaned up (%d left)" % _count(stage))
	stage.queue_free()
	await _frames(2)

	# A breakthrough in the game world calls the tribulation on the player.
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _frames(30)
	var state := root.get_node("GameState")
	state.call("set_realm_direct", 1, 1)
	await _frames(2)
	before = _count(game)
	state.call("set_realm_direct", 4, 1)
	await _frames(2)
	check(_count(game) - before >= 20, "breaking into Hóa Thần brings the tribulation")
	print("test_dao_vfx: %d checks, %d failures" % [total, failures])
	quit(1 if failures > 0 else 0)
