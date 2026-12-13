extends SceneTree
## Exercise each registered garden with the actual zone loader and terrain sampler.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var wm: Node = game.world_manager
	var tested := 0
	for zone: Dictionary in wm.zones_by_id.values():
		if not BiomeGarden.SITES.has(zone.biome):
			continue
		check(wm.load_zone_immediate(zone.id),zone.id)
		await process_frame
		var garden := wm._zone_root.find_child("BiomeGarden",true,false) as BiomeGarden
		check(garden != null,zone.id+" garden")
		if not garden:
			continue
		var count := 0
		for child in garden.get_children():
			if String(child.name).begins_with("old_pine"):
				var p: Vector3 = child.position
				check(p.is_finite() and garden._clear(Vector2(p.x,p.z)),zone.id+" tree on path")
			if child is MultiMeshInstance3D:
				var mm: MultiMesh = child.multimesh
				check(mm.mesh!=null and mm.mesh.get_surface_count()>0,zone.id+" batch material")
				count += mm.instance_count
		check(count>50,zone.id+" sparse")
		if zone.biome in ["bamboo_courtyard","bamboo_town"]:
			var mirror := wm._zone_root.find_child("LakeMirror",true,false) as LakeMirror
			check(mirror!=null and is_equal_approx(mirror.level,game.world_spec.water_level),"reflection level")
		print(zone.id," instances ",count)
		tested += 1
	var original: int = wm.atmosphere.tod_idx
	wm.atmosphere.on_zone_loaded(wm.zones_by_id["huyet_hai_ma_vuc"])
	check(wm.atmosphere.tod_idx==3,"blood moon")
	wm.atmosphere.on_zone_loaded(wm.zones_by_id["tuyet_vuc_han_phong"])
	check(wm.atmosphere.tod_idx==original,"restore snow lighting")
	check(tested==BiomeGarden.SITES.size(),"coverage")
	game.queue_free()
	await process_frame
	await process_frame
	print("GARDENS ",tested," zones, ",failures," failures")
	quit(1 if failures else 0)
