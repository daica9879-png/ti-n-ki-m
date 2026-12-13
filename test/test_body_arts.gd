extends SceneTree
## Thân pháp: leap → cloud-step take-off → air-step chain to the high sky,
## the world opening up with altitude, and Thuấn Bộ zig-zag blinks.
var failures := 0
var total := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Press inside a physics frame so is_action_just_pressed sees it.
func _tap(action: String) -> void:
	await physics_frame
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)

func _rules() -> void:
	check(MovementArts.soar_cap(11) > 900.0, "Đạp Thiên soars beyond 900 m")
	check(MovementArts.soar_cap(0) >= 80.0, "even Ngưng Khí climbs high")
	check(MovementArts.step_gain(3, 3) > MovementArts.step_gain(3, 2) * 1.5, "third step is the great launch")
	check(MovementArts.step_gain(3, 2) > MovementArts.step_gain(3, 1), "chain grows")
	check(not MovementArts.uses_blink_walk(3, "air_stride"), "Nguyên Anh still flies")
	check(MovementArts.uses_blink_walk(9, "void_walk"), "Khuy Niết walks by blinks")
	var a := MovementArts.blink_offset(Vector3.FORWARD, 20.0, 0.15, 1)
	var b := MovementArts.blink_offset(Vector3.FORWARD, 20.0, 0.15, -1)
	check(signf(a.x) == -signf(b.x) and absf(a.x) > 0.5, "blinks swing to alternate sides")
	check(is_equal_approx(a.dot(Vector3.FORWARD), 20.0 * 0.15), "forward progress matches cruise speed")
	var lim := MovementArts.vertical_limits(800.0)
	check(lim.y >= 100.0, "long climbs are fast")
	check(MovementArts.stream_ring_bonus(500.0) == 1 and MovementArts.stream_ring_bonus(10.0) == 0, "stream ring widens with height")

func _run() -> void:
	_rules()
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var state := root.get_node("GameState")
	var player: CharacterBody3D = game.get_node("Player") as CharacterBody3D
	await _frames(40)
	state.call("set_realm_direct", 2, 1)
	state.call("restore_flight_qi", 999.0)
	var ascent: SkyAscent = player.get("_ascent")
	var cam: Camera3D = player.get("camera")
	check(ascent != null, "player owns SkyAscent")
	# Settle on the ground.
	for i in 80:
		await physics_frame
		if player.is_on_floor():
			break
	var y0 := player.global_position.y
	check(not player.is_aerial(), "starts on the ground")
	await _tap("leap")
	await _frames(4)
	check(player.global_position.y > y0 + 0.4, "Space leaps (%.2f → %.2f)" % [y0, player.global_position.y])
	await _tap("leap")
	await _frames(2)
	check(player.is_aerial(), "second press takes off on a cloud step")
	await _tap("leap")
	await _tap("leap")
	var soar: float = player.get("_soar")
	check(soar > MovementArts.step_gain(2, 3), "air-step chain launches high (soar %.0f m)" % soar)
	await _frames(150)
	var gy: float = player.call("sample_ground_y", player.global_position.x, player.global_position.z)
	var alt := player.global_position.y - gy
	check(alt > 60.0, "body climbed into the high sky (%.0f m)" % alt)
	check(cam.far > SkyAscent.BASE_FAR + 600.0, "far plane reaches further up high (%.0f)" % cam.far)
	check(ascent.horizon_blend() > 0.1, "camera lifts its gaze to the horizon")
	var deck := ascent.get_child(0) as MeshInstance3D
	check(deck.visible, "a cloud deck drifts below")
	var far := game.find_child("FarLand", true, false) as MeshInstance3D
	if far != null:
		check(far.visible and far.mesh != null, "far terrain reaches the horizon")
		var rings := get_nodes_in_group(&"ink_horizon")
		check(not rings.is_empty() and (rings[0] as Node3D).scale.x > 1.5, "painted ridges spread out with height")
	# Hold Space to keep rising.
	await physics_frame
	Input.action_press("leap")
	await _frames(40)
	Input.action_release("leap")
	check(float(player.get("_soar")) > soar, "holding Space keeps climbing")
	# X brings the body back down, then lands it.
	await physics_frame
	Input.action_press("sink")
	await _frames(120)
	Input.action_release("sink")
	check(float(player.get("_soar")) < 1.0, "holding X sinks back to cruising height")
	await _tap("sink")
	await _frames(240)
	check(not player.is_aerial(), "tapping X near the ground lands")
	gy = player.call("sample_ground_y", player.global_position.x, player.global_position.z)
	check(player.global_position.y - gy < 3.0, "back on the ground")
	await _frames(10)
	check(cam.far < SkyAscent.BASE_FAR + 200.0, "far plane relaxes on the ground")

	# Thuấn Bộ at Khuy Niết.
	state.call("set_realm_direct", 9, 1)
	await _frames(2)
	player.call("_try_ascend", true)
	await _frames(30)
	var ghosts_before := _count_fx(game)
	var trail: Array[Vector3] = []
	await physics_frame
	Input.action_press("move_up")
	for i in 60:
		await physics_frame
		trail.append(player.global_position)
	Input.action_release("move_up")
	var jumps := 0
	var still := 0
	for i in range(1, trail.size()):
		var step := Vector2(trail[i].x - trail[i - 1].x, trail[i].z - trail[i - 1].z).length()
		if step > 1.2:
			jumps += 1
		elif step < 0.05:
			still += 1
	check(jumps >= 5, "Thuấn Bộ moves in discrete blinks (%d)" % jumps)
	check(still >= jumps, "the body holds still between blinks")
	var travel := Vector2(trail[-1].x - trail[0].x, trail[-1].z - trail[0].z).length()
	check(travel > 15.0, "blinks still cover ground (%.0f m)" % travel)
	check(_count_fx(game) > ghosts_before, "after-images are left behind")
	print("test_body_arts: %d checks, %d failures" % [total, failures])
	quit(1 if failures > 0 else 0)

func _count_fx(n: Node) -> int:
	var c := 1 if n is BlinkStepVFX else 0
	for ch in n.get_children():
		c += _count_fx(ch)
	return c
