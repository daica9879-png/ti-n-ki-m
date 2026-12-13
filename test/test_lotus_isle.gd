extends SceneTree
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,what: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var wm: Node = game.world_manager
	var player: CharacterBody3D = game.player
	check(wm.load_zone_immediate("thanh_lien_tien_dao"),"load island")
	await physics_frame
	await physics_frame
	var garden: Node = wm._zone_root.find_child("LotusGarden",true,false)
	check(garden!=null,"island")
	check(garden.fauna.size()==12,"carp and cranes")
	check(garden.eye.cull_mask & garden.find_child("MirrorLake",true,false).layers == 0,"no recursive reflection")
	for id: String in ["moon_roof","vermilion_frame","old_pine","Garden_sedge","Garden_leaf_spray","Garden_lotus"]:
		check(garden.find_child(id,true,false)!=null,id)
	for i in LotusLayout.COUNT:
		var z := 3.22+LotusLayout.RUN*(i+.5)
		var p := Vector3(LotusLayout.path_x(z),8,z)
		var ray := PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*12,1,[player.get_rid()])
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
		check(hit.has("position") and absf(hit.position.y-game.world_spec.sample_walkable_height(p.x,z))<.035,"ramp "+str(i))
	for i in 18:
		await physics_frame
	Input.action_press("move_up")
	for i in 190:
		await physics_frame
		if player.position.z<2:
			break
	Input.action_release("move_up")
	check(player.position.z<2 and player.position.y>4.5,"walk to pavilion "+str(player.position))
	check(wm.load_zone_immediate("thanh_truc_dong_phu"),"exit")
	await process_frame
	await process_frame
	check(not is_instance_valid(garden),"release reflection")
	game.queue_free()
	await process_frame
	await process_frame
	print("LOTUS ",checks-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
