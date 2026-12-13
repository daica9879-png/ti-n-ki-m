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
	var catalog: ModelCatalog = world.model_catalog
	check(catalog.decor.micro.size()>=18,"detail library")
	var seen: Dictionary = {}
	for family: String in PbrMaterialEnhancer.DETAIL:
		var src := StandardMaterial3D.new()
		src.emission_enabled = true
		src.emission = Color.CORAL
		var mat := PbrMaterialEnhancer.detail_material(src,family)
		check(mat.normal_texture!=null and mat.roughness_texture!=null and mat.emission==Color.CORAL and src.albedo_texture==null,family)
	for slot: StringName in ModelCatalog.SLOT_PATHS:
		if not String(slot).begins_with("beast_"):
			continue
		var species := String(slot).trim_prefix("beast_")
		var rig := catalog.mythical(species,3)
		var changed := false
		rig.pose(1.2,1.0,0.4)
		for i in rig.joints.size():
			changed = changed or not rig.joints[i].transform.is_equal_approx(rig.rest[i])
		check(changed,"animation "+species)
		var part := rig.joints[0] as MeshInstance3D
		var mat := part.get_active_material(0) as StandardMaterial3D
		check(mat!=null and mat.vertex_color_use_as_albedo and mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and mat.emission_texture!=null,"PBR "+species)
		rig.free()
	for id: String in RealmZones.FIELDS:
		var zone: Dictionary = world.zones_by_id[id]
		var back: Dictionary = zone.portals[0]
		check(world._portals_by_id.has(back.target_portal),"mainland "+id)
		check(world.load_zone_immediate(id,back.id),"visit "+id)
		await physics_frame
		await physics_frame
		check(world._portals_by_id.has(back.id) and zone.camps.size()>=14,"encounters")
		for item: Node in world._zone_root.find_children("Details_*","MultiMeshInstance3D",true,false):
			var batch := item as MultiMeshInstance3D
			var mm := batch.multimesh
			var mat := mm.mesh.surface_get_material(0) as StandardMaterial3D
			check(mm.instance_count>0 and batch.cast_shadow==0 and mat.vertex_color_use_as_albedo and mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and mat.emission_texture!=null,"batch "+item.name)
			seen[String(item.name).trim_prefix("Details_")] = true
		var crossing: Node = world._zone_root.find_child("RiverCrossing",false,false)
		var kit: Dictionary = catalog.decor.crossings[id]
		check(crossing.get_node_or_null(NodePath(kit.landmark))!=null and crossing.get_node_or_null(NodePath(kit.companion))!=null,"landmark and companion "+id)
		check(crossing.find_children("wick","MeshInstance3D",true,false).size()==6,"six lights "+id)
		for node: Node in crossing.find_children("*","MeshInstance3D",true,false):
			var part := node as MeshInstance3D
			var mat := part.get_active_material(0) as StandardMaterial3D
			check(mat!=null and mat.vertex_color_use_as_albedo and mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null and mat.roughness_texture!=null and mat.emission_enabled and mat.emission_texture!=null,"PBR "+str(part.get_path()))
		var before: Transform3D = crossing.moving.transform
		crossing._process(0.3)
		check(not crossing.moving.transform.is_equal_approx(before),"movement "+id)
		if id=="u_minh_hoang_tuyen":
			for z: float in [20.0,25.0,29.0]:
				var start := Vector3(-14,10,z)
				var ray := PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*16,1)
				var surface: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(ray)
				check(surface.has("position") and absf(surface.position.y-spec.sample_walkable_height(start.x,z))<0.015,"pier "+str(z))
		var mob: Node = load("res://entities/enemy/enemy.tscn").instantiate()
		game.add_child(mob)
		mob.setup_3d_enemy(zone.camps[0].roles[0],spec,catalog)
		check(mob._creature is MythicRig and mob.is_in_group("grass_boss"),"guardian "+id)
		mob.queue_free()
		for z in [-80.0,-74.0,-28.0,-10.0,0.0,10.0,28.0,52.0,68.0]:
			var point := Vector3(1.25,12,z)
			var query := PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*32,1,[game.player.get_rid()])
			var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(query)
			check(hit.has("position") and absf(hit.position.y-spec.sample_walkable_height(point.x,z))<0.015 and is_equal_approx(spec.sample_height(point.x,z),4.0),id+" floor "+str(z))
		check(world.load_zone_immediate("dai_hoang",back.target_portal),"return")
		await process_frame
	for id: String in catalog.decor.micro:
		check(seen.has(id),"missing batch "+id)
	game.queue_free()
	await process_frame
	await process_frame
	print("EXPEDITIONS ",total-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
