extends Node

## Captures 4 High-Poly 3D Screenshots on the brand-new Vân Tiêu Linh Phong (Cloud Peaks) map:
## 1. Cloud Peaks Sanctuary + 13,980-tri Sơn Môn Cổ Lâu + 20,816-tri Cliff Pine + 9,472-tri Phi Yêu + 8,280-tri Phi Kiếm!
## 2. Thái Thanh Kiếm Các [E] Vạn Kiếm Quy Trủng (14 sculpted 3D swords erupting + 8.5m Giant Sky-Sword!)
## 3. U Minh Độn Tông [Q] Hư Không Liệt Trảm + [E] Hắc Uyên Thôn Phệ (5 3D Rifts + 3D Black-Hole Singularity!)
## 4. Vạn Mộc Đan Cốc [E] Cửu Chuyển Đan Lô 3D + [R] Cổ Thụ Thần Lâm + [K] 20-Skill Vạn Đạo Menu!

const OUT_DIR := "c:/dev/tutien-25d/.previews"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await get_tree().process_frame
	await get_tree().process_frame

	var world := get_tree().current_scene
	var player := world.find_child("Player", true, false)
	var skills := world.find_child("AerialSkills", true, false) as AerialSkills
	var hud := world.find_child("HUD", true, false)
	if player == null or skills == null:
		printerr("[PREVIEW] Missing Player or AerialSkills")
		get_tree().quit(1)
		return

	# Shot 1: Vân Tiêu Linh Phong (High-Poly Sơn Môn, Cliff Pines, Sea of Clouds, 9,472-tri Phi Yêu, 8,280-tri Phi Kiếm!)
	GameState.switch_supreme_sect(0)
	GameState.set_realm_direct(0, 1)
	player._try_ascend(true)
	await get_tree().create_timer(0.55).timeout
	await _save_shot("01_highpoly_cloud_peaks.png")

	# Shot 2: Thái Thanh Kiếm Các [E] Vạn Kiếm Quy Trủng (14 Giant 3D Swords + 8.5m Colossal Sky-Sword!)
	skills.cooldowns["e"] = 0.0
	skills.cast_slot_e(Vector3(0.75, 0.0, -0.66).normalized())
	await get_tree().create_timer(0.68).timeout
	await _save_shot("02_van_kiem_quy_trung.png")

	# Shot 3: U Minh Độn Tông [Q] Hư Không Liệt Trảm + [E] Hắc Uyên Thôn Phệ (3D Black-Hole + 5 3D Rifts!)
	GameState.switch_supreme_sect(2)
	skills.cooldowns["q"] = 0.0
	skills.cooldowns["e"] = 0.0
	skills.cast_slot_e(Vector3(0.75, 0.0, -0.66).normalized())
	skills.cast_slot_q(Vector3(0.75, 0.0, -0.66).normalized())
	await get_tree().create_timer(0.32).timeout
	await _save_shot("03_void_blackhole_rifts.png")

	# Shot 4: Vạn Mộc Đan Cốc [E] Cửu Chuyển Đan Lô 3D + [R] Cổ Thụ Thần Lâm + [K] 20-Skill Vạn Đạo Menu!
	GameState.switch_supreme_sect(3)
	GameState.spirit_pressure = 100.0
	skills.cooldowns["e"] = 0.0
	skills.cast_slot_e(Vector3(0.85, 0.0, -0.35).normalized())
	skills.cast_slot_r(Vector3(0.75, 0.0, -0.66).normalized())
	if hud and hud.sect_menu:
		hud.sect_menu.visible = true
		hud.sect_menu.refresh_from_state()
	await get_tree().create_timer(0.52).timeout
	await _save_shot("04_wood_cauldron_tree_20skills.png")

	print("[PREVIEW] All 4 High-Poly 3D + 20-Skill shots saved to ", OUT_DIR)
	get_tree().quit(0)

func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(OUT_DIR + "/" + filename)
		print("[PREVIEW] Saved ", filename)
