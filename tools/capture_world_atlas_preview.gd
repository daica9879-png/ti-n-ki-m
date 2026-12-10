extends Node3D
## Live Forward+ D3D12 AAA Fusion 6-Scene Showcase Capturer:
## Showcases: (1) Night/Sunset Lantern Town + 5 Rigged NPCs + Mount, (2) Tuyết Vực Hàn Phong,
## (3) Huyết Hải Ma Vực, (4) Thái Cổ Phế Tích, (5) Vân Tiêu 360° Action-RPG Camera,
## and (6) Outer Space 640m + 24-Bone Cổ Thần Hero + Calligraphy Ultimate Flash!

const MAIN_WORLD := preload("res://world/main_world.tscn")
const OUT_DIR := "C:/Users/Admin/.gemini/antigravity/brain/47620a8b-bb2f-429f-b14b-72cceaa4f02f/scratch/fusion_shots"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var mw := MAIN_WORLD.instantiate()
	add_child(mw)
	await get_tree().process_frame
	await get_tree().process_frame

	var wm: WorldManager = mw.get_node("WorldManager") as WorldManager
	var player: CharacterBody3D = mw.get_node("Player") as CharacterBody3D
	var cam: Camera3D = player.call("get_camera") as Camera3D
	var cam_pivot: Node3D = player.get("cam_pivot") as Node3D

	var shots := [
		{
			"zone": "truc_hai_co_tran", "file": "01_sunset_town_npcs.png",
			"realm": 2, "sect": 0, "aerial": false, "mount": true, "tod": 1, "weather": 0,
			"player_pos": Vector3(-23.5, 0.2, 12.0), "cam_dist": 18.0, "cam_pitch": -26.0, "cam_yaw": 12.0,
		},
		{
			"zone": "tuyet_vuc_han_phong", "file": "02_tuyet_vuc.png",
			"realm": 4, "sect": 3, "aerial": true, "mount": false, "tod": 0, "weather": 3,
			"player_pos": Vector3(4.0, 0.2, 8.0), "cam_dist": 26.0, "cam_pitch": -26.0, "cam_yaw": -16.0,
		},
		{
			"zone": "huyet_hai_ma_vuc", "file": "03_huyet_hai.png",
			"realm": 7, "sect": 2, "aerial": true, "mount": false, "tod": 3, "weather": 1,
			"player_pos": Vector3(0.0, 0.2, 14.0), "cam_dist": 27.0, "cam_pitch": -25.0, "cam_yaw": 14.0,
		},
		{
			"zone": "thai_co_phe_tich", "file": "04_thai_co_phe_tich.png",
			"realm": 9, "sect": 5, "aerial": true, "mount": false, "tod": 0, "weather": 0,
			"player_pos": Vector3(0.0, 0.2, 14.0), "cam_dist": 29.0, "cam_pitch": -24.0, "cam_yaw": 12.0,
		},
		{
			"zone": "tinh_khong_co_chien_truong", "file": "05_cosmic_calligraphy.png",
			"realm": 11, "sect": 5, "aerial": true, "mount": false, "tod": 0, "weather": 0,
			"player_pos": Vector3(0.0, 0.4, 7.0), "cam_dist": 28.0, "cam_pitch": -20.0, "cam_yaw": 18.0,
			"calligraphy": true,
		},
	]

	for sc in shots:
		if GameState.is_mounted:
			player.call("toggle_mount")
		GameState.switch_supreme_sect(int(sc["sect"]))
		GameState.set_realm_direct(int(sc["realm"]), 1)
		wm.load_zone_immediate(String(sc["zone"]), "")

		wm.atmosphere.tod_idx = int(sc["tod"])
		wm.atmosphere.weather_idx = int(sc["weather"])
		wm.atmosphere.apply_atmosphere()

		var p: Vector3 = sc["player_pos"] as Vector3
		var gy: float = float(player.call("sample_ground_y", p.x, p.z))
		player.global_position = Vector3(p.x, gy + (3.8 if bool(sc["aerial"]) else 0.15), p.z)
		if bool(sc["mount"]):
			player.call("toggle_mount")
		elif bool(sc["aerial"]):
			player.set("stance", 1)
			var fvfx: Node = player.get("flight_vfx") as Node
			if fvfx:
				fvfx.call("sync_flight_visuals", true, GameState.player_stats.flight_mode, GameState.realm_tier, 0.0)
			Events.stance_changed.emit(true, 3.8)
		else:
			player.set("stance", 0)
			Events.stance_changed.emit(false, 0.0)

		if bool(sc.get("calligraphy", false)):
			Events.calligraphy_ultimate_triggered.emit("CỔ THẦN CHÂN THÂN", "Đạp Thiên Chí Tôn · Tinh Không Cự Nhân 2.15×", Color(1.0, 0.56, 0.18))

		for _f in range(14):
			if cam_pivot:
				cam_pivot.rotation_degrees = Vector3(float(sc["cam_pitch"]), float(sc["cam_yaw"]), 0.0)
			if cam:
				cam.position = Vector3(0.0, 0.0, float(sc["cam_dist"]))
				cam.fov = 46.0
			await get_tree().process_frame

		var img := get_viewport().get_texture().get_image()
		img.save_png(OUT_DIR + "/" + String(sc["file"]))
		print("[FUSION-SHOT] %s | Active Enemies: %d" % [String(sc["zone"]), wm.get_active_enemy_count()])

	get_tree().quit(0)
