extends Node
## Main scene controller wiring Input, GameState, WorldRenderer3D, Overlay2D and UIController

@onready var world_renderer: WorldRenderer3D = $WorldRenderer3D
@onready var pixelcore_post: PixelCorePost = $PixelCorePost
@onready var overlay_2d: Overlay2D = $OverlayLayer/Overlay2D
@onready var ui: UIController = $UIController

var _mouse_right_down: bool = false
var _last_mouse_x: float = 0.0
var _alt_held: bool = false

func _ready() -> void:
	overlay_2d.renderer = world_renderer
	ui.renderer = world_renderer
	ui._on_phase_changed(GameState.phase)
	get_window().files_dropped.connect(_on_files_dropped)

func _on_files_dropped(files: PackedStringArray) -> void:
	if files.is_empty(): return
	var f := files[0]
	var low := f.to_lower()
	if low.ends_with(".glb") or low.ends_with(".gltf"):
		var loaded := world_renderer.load_custom_glb_from_path(f, "boss")
		if loaded != "":
			ui.show_toast("Đã nạp .GLB kéo-thả [%s] cho Boss!" % loaded, "#45f0a2")

func _process(delta: float) -> void:
	var in_lobby := GameState.phase == "title"
	world_renderer.visible = not in_lobby
	if in_lobby:
		if pixelcore_post != null:
			pixelcore_post.visible = false
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return

	# Auto Mouse-Capture for Over-the-Shoulder 360° Mouse-Follow Cam ([V]), auto-release on modals or [Alt]!
	var want_capture := (GameState.phase == "playing") and (GameState.camera_mode != "3d_fp") and (not _alt_held) and (not ui.is_text_input_focused())
	var desired_mode := Input.MOUSE_MODE_CAPTURED if want_capture else Input.MOUSE_MODE_VISIBLE
	if Input.get_mouse_mode() != desired_mode:
		Input.set_mouse_mode(desired_mode)

	if GameState.phase == "playing":
		var vp := get_viewport()
		var mpos := vp.get_mouse_position()
		var vsz := vp.get_visible_rect().size
		if vsz.x > 1.0 and vsz.y > 1.0:
			GameState.mouse_screen_norm = Vector2((mpos.x / vsz.x) * 2.0 - 1.0, (mpos.y / vsz.y) * 2.0 - 1.0)
		GameState.mouse_world_hit = world_renderer.screen_to_world_ground(mpos)
	GameState.step(delta)
	world_renderer.sync_frame(delta)
	if pixelcore_post != null:
		pixelcore_post.sync_zone(GameState.zmap)

func _unhandled_input(event: InputEvent) -> void:
	if ui.is_text_input_focused():
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and GameState.phase == "playing":
			GameState.cam_zoom = clampf(GameState.cam_zoom - 0.08, 0.58, 1.55)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and GameState.phase == "playing":
			GameState.cam_zoom = clampf(GameState.cam_zoom + 0.08, 0.58, 1.55)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			GameState.mouse_down_left = mb.pressed and GameState.phase == "playing"
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_right_down = mb.pressed and GameState.phase == "playing"
			_last_mouse_x = mb.position.x

	elif event is InputEventMouseMotion and GameState.phase == "playing":
		var mm := event as InputEventMouseMotion
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			# True 360° Roblox/Genshin Mouse-Follow Camera without holding any button!
			GameState.player["yaw"] = float(GameState.player["yaw"]) + mm.relative.x * 0.0046
			GameState.cam_pitch = clampf(GameState.cam_pitch + mm.relative.y * 0.0032, -0.05, 0.58)
		elif _mouse_right_down:
			var dx := mm.position.x - _last_mouse_x
			_last_mouse_x = mm.position.x
			if GameState.camera_mode == "3d_fp":
				GameState.cam_orbit_angle -= dx * 0.0068
			else:
				GameState.player["yaw"] = float(GameState.player["yaw"]) + dx * 0.0062

	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_ALT:
			_alt_held = k.pressed
		var key_map := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_UP: "Up", KEY_DOWN: "Down", KEY_LEFT: "Left", KEY_RIGHT: "Right"}
		if key_map.has(k.keycode):
			GameState.input_keys[key_map[k.keycode]] = k.pressed

		if not k.pressed or k.echo:
			return

		if GameState.phase == "gameover":
			if k.keycode == KEY_ENTER or k.keycode == KEY_SPACE:
				GameState.revive_at_sect_hub()
			return
		if GameState.phase == "title":
			return
		if GameState.phase == "levelup":
			if k.keycode == KEY_1 and GameState.pending_level_choices.size() > 0: GameState.select_dao_upgrade(GameState.pending_level_choices[0]["id"])
			elif k.keycode == KEY_2 and GameState.pending_level_choices.size() > 1: GameState.select_dao_upgrade(GameState.pending_level_choices[1]["id"])
			elif k.keycode == KEY_3 and GameState.pending_level_choices.size() > 2: GameState.select_dao_upgrade(GameState.pending_level_choices[2]["id"])
			return

		if k.keycode == KEY_ESCAPE:
			GameState.set_phase("playing" if GameState.phase != "playing" else "help")
			return

		var modal_keys := {
			KEY_I: "inventory", KEY_B: "forge", KEY_N: "worldmap", KEY_T: "dao",
			KEY_J: "quests", KEY_K: "trade", KEY_L: "sect", KEY_C: "alchemy",
			KEY_O: "models", KEY_H: "help", KEY_F2: "settings", KEY_F6: "online",
		}
		if modal_keys.has(k.keycode):
			var tgt: String = modal_keys[k.keycode]
			GameState.set_phase("playing" if GameState.phase == tgt else tgt)
			return

		if k.keycode == KEY_F3: GameState.cycle_time_of_day(); return
		if k.keycode == KEY_F4: GameState.start_tribulation(); return
		if k.keycode == KEY_F5: GameState.cycle_pixelcore_mode(); return
		if k.keycode == KEY_M:
			AudioSynth.set_muted(not AudioSynth.is_muted())
			ui.show_toast("Âm thanh Cổ Phong: %s" % ("TẮT" if AudioSynth.is_muted() else "BẬT"), "#ffd166")
			return

		if GameState.phase != "playing":
			return

		match k.keycode:
			KEY_V: GameState.toggle_camera_mode()
			KEY_P: GameState.toggle_meditate()
			KEY_Z: GameState.toggle_auto_battle()
			KEY_U: GameState.toggle_mount()
			KEY_Y: GameState.activate_dharma_avatar()
			KEY_G: GameState.activate_dao_intent()
			KEY_SPACE: GameState.trigger_dash()
			KEY_TAB: GameState.cycle_weapon()
			KEY_1: GameState.switch_weapon(0)
			KEY_2: GameState.switch_weapon(1)
			KEY_3: GameState.switch_weapon(2)
			KEY_4: GameState.switch_weapon(3)
			KEY_5: GameState.cast_skill_5()
			KEY_6: GameState.cast_stone_wall()
			KEY_Q: GameState.cast_skill_q()
			KEY_E: GameState.cast_skill_e()
			KEY_R: GameState.cast_skill_r()
			KEY_F: GameState.use_flask()
			KEY_X: GameState.trigger_interact()
			KEY_Z: GameState.toggle_auto_battle()
