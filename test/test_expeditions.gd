extends SceneTree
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
	var world: Node = game.world_manager
	var spec: WorldSpec = game.world_spec
	for id: String in RealmZones.FIELDS:
		var zone: Dictionary = world.zones_by_id[id]
		var back: Dictionary = zone.portals[0]
		check(world._portals_by_id.has(back.target_portal),"mainland "+id)
		check(world.load_zone_immediate(id,back.id),"visit "+id)
		await physics_frame
		await physics_frame
		check(world._portals_by_id.has(back.id) and zone.camps.size()>=14,"encounters")
		for z in [-80.0,-74.0,-28.0,-10.0,0.0,10.0,28.0,52.0,68.0]:
			var point := Vector3(1.25,12,z)
			var query := PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*32,1,[game.player.get_rid()])
			var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(query)
			check(hit.has("position") and absf(hit.position.y-spec.sample_walkable_height(point.x,z))<0.015 and is_equal_approx(spec.sample_height(point.x,z),4.0),id+" floor "+str(z))
		check(world.load_zone_immediate("dai_hoang",back.target_portal),"return")
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame
	print("EXPEDITIONS ",total-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
