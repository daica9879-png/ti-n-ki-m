extends SceneTree
## Run with godot --headless --fixed-fps 60 --script res://test/test_footbridges.gd
var failures := 0
var crossings := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var player: CharacterBody3D = game.player
	var spec: WorldSpec = game.world_spec
	for id in ["truc_hai_co_tran","thanh_truc_dong_phu"]:
		check(game.world_manager.load_zone_immediate(id),id)
		await physics_frame
		await physics_frame
		player.set_physics_process(false)
		var reach := spec.bridge_reach()
		for center in spec.bridge_centers:
			# Catch a shortened visual model even if the invisible collider still spans the river.
			var bridge: Node = game.world_manager._zone_root.find_child("Footbridge_"+str(int(center.y)),false,false)
			var spans_banks := false
			if bridge:
				for part: MeshInstance3D in bridge.find_children("*","MeshInstance3D",true,false):
					var bounds := part.global_transform * part.get_aabb()
					if bounds.size.z > 2.5 and bounds.position.x < center.x-reach+.25 and bounds.end.x > center.x+reach-.25:
						spans_banks = true
			check(spans_banks,"visible span "+str(center))
			for side in [-1.0,1.0]:
				var start: float = center.x+side*(reach+1)
				for edge in [-1.0,1.0]:
					check(spec.sample_height(center.x+side*reach,center.y+edge)>spec.water_level+.2,"dry landing "+str(center))
				# Run the real ground controller on the loaded physics world.
				player.position = Vector3(start,spec.sample_height(start,center.y)+.25,center.y)
				player.velocity = Vector3.ZERO
				for i in 24:
					player.call("_update_locomotion",1.0/60.0,Vector3.ZERO)
				var error := 0.0
				for i in 480:
					player.call("_update_locomotion",1.0/60.0,Vector3(-side,0,0))
					var p := player.position
					error = maxf(error,absf(p.y-spec.sample_walkable_height(p.x,p.z)))
					if (p.x-center.x)*side < -reach-.5:
						break
				print(center," from ",side," end ",player.position," max error ",error)
				check((player.position.x-center.x)*side < -reach-.5,"blocked "+str(center))
				check(error<.12,"deck mismatch "+str(center))
				crossings += 1
	check(crossings==8,"both directions across all four bridges")
	game.queue_free()
	await process_frame
	await process_frame
	print("BRIDGES ",crossings," crossings, ",failures," failures")
	quit(1 if failures else 0)
