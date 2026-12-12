extends SceneTree
## godot --headless --fixed-fps 15 --script res://test/test_visual_flow.gd
## Tests event order, menu switching and hitstop. Pixel output needs a real renderer.
var _pending := {}
var _hits := 0
var _casts := 0
var _stamps := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ", detail)
		_failures += 1

func _charge(slot: String, _kind: String, _pos: Vector3, duration: float) -> void:
	_check(duration > 0 and not _pending.has(slot), "overlapping charge " + slot)
	_pending[slot] = true

func _impact(slot: String, _kind: String, _pos: Vector3) -> void:
	_check(_pending.erase(slot), "impact without charge " + slot)
	_hits += 1

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var state := root.get_node("GameState")
	var bus := root.get_node("Events")
	var hud := game.get_node("HUD")
	var skills := game.get_node("AerialSkills")
	bus.art_charge.connect(_charge)
	bus.art_impact.connect(_impact)
	bus.surface_struck.connect(func(_p,_r,_c): _stamps += 1)
	await process_frame
	for keycode in [KEY_TAB,KEY_N,KEY_U,KEY_ESCAPE]:
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = keycode
		hud._input(key)
		var visible := 0
		for menu: Control in [hud.sect_menu,hud.world_atlas,hud.mmorpg_hub]:
			if menu.visible:
				visible += 1
		_check(visible == (0 if keycode == KEY_ESCAPE else 1), "exclusive menu")
		_check(bus.menu_active == (visible == 1),"input capture")
	for family in 6:
		state.switch_supreme_sect(family)
		for slot in ["dash","q","e","r"]:
			state.restore_flight_qi(500)
			state.add_pressure(100)
			if slot != "r":
				skills.cooldowns[slot] = 0
			var accepted: Variant = skills.call("cast_slot_"+slot,Vector3.LEFT)
			_check(accepted != "" if slot=="dash" else accepted == true,"cast " + slot)
			_casts += 1
			await create_timer(6.0).timeout
			_check(_pending.is_empty(),"missing impact " + slot)
			_check(game.find_children("*","Sprite3D",true,false).is_empty(),"flat combat sprite")
	_check(_hits == 18,"one Q/E/R peak per sect")
	_check(_stamps >= 18,"world response")
	state.set_realm_direct(0,2)
	state.add_qi(state.get_qi_need())
	game.get_node("TribulationSystem").start_tribulation()
	await create_timer(6.75).timeout
	_check(_hits == 22 and _pending.is_empty(),"four lightning strikes")
	_check(is_equal_approx(Engine.time_scale,1.0),"hitstop release")
	print("VISUAL FLOW  casts=%d  impacts=%d  surface events=%d  failures=%d" % [_casts,_hits,_stamps,_failures])
	game.queue_free()
	# Fixed-fps simulation can finish faster than the audio callback on 4.3.
	# Give any last strike time to finish before the mixer is torn down.
	var voices := root.get_node("AudioSynth").get_children()
	var limit := Time.get_ticks_msec() + 1000
	while voices.any(func(v): return v is AudioStreamPlayer and v.playing) and Time.get_ticks_msec()<limit:
		await process_frame
	await process_frame
	await process_frame
	quit(1 if _failures else 0)
