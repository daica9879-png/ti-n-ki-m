extends SceneTree
## godot --headless --fixed-fps 15 --script res://test/test_frontier.gd
const Atlas := preload("res://world/frontier/atlas.gd")
var checked := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var player: Node3D = game.player
	var world: Node = game.world_manager
	var state := root.get_node("GameState")
	var events := root.get_node("Events")
	var atlas_ui: Control = game.hud.world_atlas
	var stream: Node = world.frontier_stream
	var spec = game.world_spec
	check(spec.biome=="frontier" and spec.half_extent==6000.0,"mainland bounds")
	check(stream.region_index==Atlas.START,"Linh Khe spawn")
	check(world.get_all_zones().size()==8 and world.current_zone_dict.portals.filter(func(p): return str(p.id).begins_with("gate_") and p.id != "gate_thien_gioi").size()==8,"legacy portals")
	for portal in world.current_zone_dict.portals:
		check(world.zones_by_id.has(portal.target_zone),"gate "+portal.id)
	var camps: Array = world.encounter_director.camps
	check(camps.size()==936 and camps.filter(func(c): return c.vein).size()==36,"encounters")
	check(spec.frontier.regions.size()==36,"36 provinces")
	events.world_atlas_toggle_requested.emit()
	check(atlas_ui.visible and atlas_ui._pins.size()==36,"atlas")
	var pins: Array[Rect2] = []
	for pin in atlas_ui._pins:
		var box: Rect2 = pin.get_rect()
		check(Rect2(Vector2.ZERO,atlas_ui._land.size).encloses(box),"atlas bounds")
		for other in pins:
			if other.intersects(box):
				check(false,"map pins overlap")
		pins.append(box)
	for i in 16:
		check(Atlas.center(i)==Vector2((i%4)*2000-3000,floori(i/4.0)*2000-3000),"old coordinates "+str(i))
	var hub: Node = stream.chunks[Atlas.cell_for(Atlas.center(Atlas.START))]
	for cluster in ["Butterflies","Dragonflies","Fireflies","JadeLotus"]:
		var patch := hub.find_child(cluster,false,false) as MultiMeshInstance3D
		check(patch!=null and patch.multimesh.visible_instance_count>0,cluster)
	atlas_ui._page(false)
	check(atlas_ui._buttons.size()==12 and atlas_ui._zones[11].id=="thanh_lien_tien_dao","eight legacy, three expeditions and garden")
	atlas_ui._page(true)
	atlas_ui._gate(true)
	atlas_ui._select(2)
	check(atlas_ui._travel.disabled and not world.jump_to_province(2),"realm lock")
	atlas_ui._gate(false)
	atlas_ui.hide()
	for i in 36:
		var r: Dictionary = spec.frontier.regions[i]
		atlas_ui._select(i)
		check(state.realms_data.enemy_roles.has(r.mob) and state.realms_data.enemy_roles.has(r.boss),"roles "+r.id)
		check(world.jump_to_province(i) and stream.region_index==i,"arrival "+r.id)
		var tile: Node = stream.chunks[Atlas.cell_for(Atlas.center(i))]
		var garden := tile.find_child("BiomeGarden",false,false) as FrontierGarden
		check(garden!=null and garden.find_child("Garden_leaf_spray",false,false)!=null,"foliage "+r.id)
		check(garden!=null and garden.global_position.is_zero_approx(),"tile origin "+r.id)
		check(is_instance_valid(stream._mirror)==(r.layout=="lake"),"mirror lifetime "+r.id)
		if r.layout=="lake" and not AssetDropRegistry.has_drop(&"hex_pavilion"):
			var pond: Node = stream.chunks[Atlas.cell_for(Atlas.center(i))-Vector2i.RIGHT]
			check(pond.find_child("LakesidePavilion",false,false)!=null,"shore pavilion "+r.id)
		var p := Atlas.spawn(i)
		check(Vector2(player.position.x,player.position.z).is_equal_approx(p),"position "+r.id)
		check(stream.chunks.has(Atlas.cell_for(p)) and stream.chunks.size()<=25,"stream "+r.id)
		check(is_equal_approx(spec.sample_height(p.x,p.y),4.0),"safe spawn "+r.id)
		await process_frame
	check(not world.jump_to_province(-1) and not world.jump_to_province(36),"unknown province")
	for pos: Vector2 in [Vector2(-5996,-5996),Vector2(5996,-5996),Vector2(-5996,5996),Vector2(5996,5996)]:
		player.position = Vector3(pos.x,48,pos.y)
		stream.sync()
		check(stream.chunks.has(Atlas.cell_for(pos)),"edge "+str(pos))
		await process_frame
	player.position = Vector3(-1,50,1000)
	stream.sync()
	var old: int = stream.region_index
	player.position.x = 1
	stream.sync()
	check(old+1==stream.region_index and stream==world.frontier_stream,"cross-border streaming")
	check(player.position.y==50 and player.position.x==1,"no warp")
	var left: Node3D = stream.chunks[Vector2i(0,10)]
	var right: Node3D = stream.chunks[Vector2i(1,10)]
	var a: PackedVector3Array = left.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var b: PackedVector3Array = right.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var row: int = stream.DIVISIONS+1
	for j in row:
		check(is_equal_approx(a[(j+1)*row-1].y,b[j*row].y),"terrain seam")
	world.jump_to_province(9)
	await physics_frame
	await physics_frame
	var query := PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*8,player.global_position-Vector3.UP*10,1,[player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	check(hit.has("position") and absf(hit.position.y-4)<0.05,"landing collision")
	var key := Atlas.cell_for(Atlas.center(9))
	var herb: Node3D = stream._herbs[key]
	player.global_position = herb.global_position
	var start: int = state.spirit_stones
	stream._gather_prompt()
	var event := InputEventKey.new()
	event.keycode = KEY_G
	event.pressed = true
	stream._unhandled_input(event)
	stream._unhandled_input(event)
	check(state.spirit_stones == start+12 and not herb.visible,"harvest once")
	var saved: Dictionary = world.save_destination()
	world.hot_reload_aaa_models()
	check(world.save_destination()==saved and not world.frontier_stream._herbs[key].visible,"reload preserves position and timer")
	await process_frame
	check(world.restore_destination({"zone_id":"thanh_truc_dong_phu"}) and world.frontier_stream==null,"legacy save")
	check(world.restore_destination({"zone_id":Atlas.ID,"destination":saved}) and world.save_destination()==saved,"restore")
	await process_frame
	check(world.high_graphics_preset,"ultra preset is the default")
	if not world.high_graphics_preset:
		world.toggle_graphics_preset()
	for i in 44:
		await process_frame
	check(world.frontier_stream.chunks.size()==49,"high streaming cap")
	world.toggle_graphics_preset()
	check(world.frontier_stream.chunks.size()==25,"balanced streaming cap")
	for i in 6:
		state.switch_supreme_sect(i)
		await process_frame
		var auras: Array = player.find_children("RelicAura","Node3D",true,false)
		check(auras.size()==2,"two effect roots for sect "+str(i))
		events.weapon_swing.emit()
		for aura in auras:
			check(aura._surge>0 and not aura._lamp.shadow_enabled,"local pulse")
	game.queue_free()
	await process_frame
	await process_frame
	print("FRONTIER ",checked-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
