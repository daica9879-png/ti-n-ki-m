extends SceneTree
## Simulate a local directory using bundled models, without changing the user's selection.
const Library := preload("res://world/data/model_library.gd")
var failures := 0
var total := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var state := root.get_node("GameState")
	var registry = load("res://world/data/asset_drop_registry.gd")
	var folder := OS.get_user_data_dir().path_join("model-fixture-"+str(Time.get_ticks_usec()))
	var nested := folder.path_join("Tài nguyên 3D")
	DirAccess.make_dir_recursive_absolute(nested)
	var fixtures := {
		"Kiếm Ngọc":"sword_thanh_lien","flame_sword":"sword_xich_viem","U Minh":"sword_u_minh",
		"mộc-kiếm":"sword_van_moc","Thiên Lôi":"sword_thien_loi","Linh Khê":"hexagonal_pavilion",
		"not-a-match":"alchemy_cauldron_3d"
	}
	for file in fixtures:
		var path := nested.path_join(file+".glb")
		var src := "res://assets/models/xianxia/"+str(fixtures[file])+".glb"
		var handle := FileAccess.open(path,FileAccess.WRITE)
		handle.store_buffer(FileAccess.get_file_as_bytes(src))
		handle.close()
	var matches := Library.suggest(folder,registry.targets())
	check(matches.size()==6,"expected 5 swords and a landmark "+str(matches))
	check(matches.get("weapons/flying_sword_legend.glb","").ends_with("Kiếm Ngọc.glb"),"Vietnamese name")
	check(matches.has("frontier/linh_khe.glb"),"province")
	var dialog = game.library_dialog
	game.hud.mmorpg_hub._choose_models()
	dialog._picker.hide()
	dialog._propose(folder)
	check(dialog._selection()==matches and paused,"review list")
	var extra: OptionButton = dialog._choices["frontier/kim_sa.glb"]
	extra.get_popup().about_to_popup.emit()
	check(extra.item_count == fixtures.size()+1,"unmatched files available")
	extra.select(1)
	check(dialog._selection().has("frontier/kim_sa.glb"),"manual override")
	dialog._review.hide()
	dialog._close()
	game._apply_library(matches)
	await process_frame
	check(not paused and game.world_manager.frontier_stream.find_child("Landmark_linh_khe",true,false)!=null,"custom landmark")
	for i in 6:
		state.switch_supreme_sect(i)
		await process_frame
		var slot: String = game.player.flight_vfx._current_sword_slot
		var weapon: Node3D = game.player._model_root.find_child("Relic_"+slot,true,false)
		check(is_instance_valid(weapon),"custom hand "+slot)
		check(game.player.flight_vfx.find_child("Relic_"+slot,true,false)!=null,"custom flight "+slot)
		if weapon:
			var model: Node3D = weapon.get_child(0)
			var bounds: AABB = registry.bounds_of(model)
			check(absf(bounds.size.y-2.2)<0.01 and absf(bounds.position.y+0.54)<0.01,"grip "+slot)
			check(weapon.find_child("RelicAura",false,false)!=null,"light "+slot)
	game._apply_library({})
	await process_frame
	check(game.player._model_root.find_child("RelicAura",true,false)!=null,"fallback")
	for file in fixtures:
		DirAccess.remove_absolute(nested.path_join(file+".glb"))
	DirAccess.remove_absolute(nested)
	DirAccess.remove_absolute(folder)
	game.queue_free()
	await process_frame
	await process_frame
	print("MODEL LIBRARY ",total-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
