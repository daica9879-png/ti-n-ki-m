extends SceneTree
## godot --headless --fixed-fps 15 --script res://test/test_twin_realms.gd
## Thiên Giới and Ma Giới: reachable from Đại Hoang and from each other, every
## portal and camp on solid ground, collision under the spawn, the void rescue,
## and the realm sky and height fog cleared again on the way home.
var checked := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var world: Node = game.world_manager
	var player: CharacterBody3D = game.player
	var spec = game.world_spec

	for id in ["thien_gioi", "ma_gioi"]:
		check(world.zones_by_id.has(id), "registered " + id)
	var gate: Array = world.current_zone_dict.portals.filter(func(p): return p.id == "gate_thien_gioi")
	check(gate.size() == 1 and gate[0].target_zone == "thien_gioi", "Đại Hoang gate to Thiên Giới")
	for id in ["thien_gioi", "ma_gioi"]:
		for portal in world.zones_by_id[id].portals:
			var target: Dictionary = world.zones_by_id.get(portal.target_zone, {})
			var back: Array = target.get("portals", []).filter(func(p): return p.id == portal.target_portal)
			check(back.size() == 1, "portal %s lands on %s" % [portal.id, portal.target_portal])

	for id in ["thien_gioi", "ma_gioi"]:
		check(world.load_zone_immediate(id), "load " + id)
		for i in 6:
			await physics_frame
		var lay: RealmLayout = spec.realm
		check(lay != null and spec.biome == world.zones_by_id[id].biome, id + " layout")
		check(spec.cosmic_islands.size() == lay.islands.size(), id + " rescue points")
		_check_layout(lay, id)
		for portal in world.current_zone_dict.portals:
			check(spec.sample_walkable_height(portal.pos[0], portal.pos[1]) > -10.0, "%s portal %s on land" % [id, portal.id])
		for camp in world.current_zone_dict.camps:
			check(spec.sample_walkable_height(camp.pos[0], camp.pos[1]) > -10.0, "%s camp %s on land" % [id, camp.id])
		check(player.global_position.y > -10.0, id + " spawn above the void")
		check(not lay.peaks.is_empty(), id + " mountains raised")
		for spot in world.current_zone_dict.portals + world.current_zone_dict.camps:
			var x: float = spot.pos[0]
			var z: float = spot.pos[1]
			var h0: float = spec.sample_walkable_height(x, z)
			var steep := 0.0
			for d: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				steep = maxf(steep, absf(spec.sample_walkable_height(x + d.x, z + d.y) - h0))
			check(steep < 3.0, "%s %s on level ground (%.2f)" % [id, spot.id, steep])
		var beasts := game.find_child("RealmBeasts", true, false)
		check(beasts != null and beasts.get_child_count() >= 3, id + " creatures in flight")
		var scenery := game.find_child("Scenery", true, false)
		check(scenery != null and scenery.find_children("*", "MultiMeshInstance3D", true, false).size() > 10, id + " scenery dressed")

		var spawn: Array = world.current_zone_dict.default_spawn
		var ray := PhysicsRayQueryParameters3D.create(Vector3(spawn[0], 200.0, spawn[1]), Vector3(spawn[0], -200.0, spawn[1]))
		ray.exclude = [player.get_rid()]
		var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
		var ground: float = spec.sample_walkable_height(spawn[0], spawn[1])
		check(not hit.is_empty() and absf(hit.position.y - ground) < 1.0, "%s ground collision (%s vs %.2f)" % [id, hit.get("position", "none"), ground])

		var env: Environment = game.get_node("WorldEnvironment").environment if game.has_node("WorldEnvironment") else null
		if env != null:
			check(env.fog_height_density > 0.0 and env.sky.sky_material.shader.resource_path.ends_with("realm_sky.gdshader"), id + " realm sky")

		player.global_position = Vector3(640.0, -30.0, 640.0)
		for i in 4:
			await physics_frame
		check(player.global_position.y > -14.0 and spec.sample_walkable_height(player.global_position.x, player.global_position.z) > -20.0, id + " void rescue")

	check(world.load_zone_immediate("dai_hoang", "gate_thien_gioi"), "home again")
	for i in 3:
		await physics_frame
	var home: Vector2 = Vector2(gate[0].pos[0], gate[0].pos[1])
	check(Vector2(player.global_position.x, player.global_position.z).distance_to(home) < 12.0, "arrive at the Đại Hoang gate")
	if game.has_node("WorldEnvironment"):
		var env: Environment = game.get_node("WorldEnvironment").environment
		check(env.fog_height_density == 0.0 and not env.sky.sky_material.shader.resource_path.ends_with("realm_sky.gdshader"), "mainland sky restored")

	for slot in RealmModels.SLOTS:
		if not RealmModels.has(slot):
			check(RealmModels.scene(slot) == null and RealmModels.mesh(slot) == null, "empty model slot %s falls back" % slot)
	print("twin realms: %d checks, %d failures" % [checked, failures])
	quit(1 if failures else 0)

func _check_layout(lay: RealmLayout, id: String) -> void:
	for i in lay.islands.size():
		for j in range(i + 1, lay.islands.size()):
			var a: Dictionary = lay.islands[i]
			var b: Dictionary = lay.islands[j]
			check((a.c as Vector2).distance_to(b.c) > (float(a.r) + float(b.r)) * 1.3, "%s islands %s/%s apart" % [id, a.tag, b.tag])
	for span in lay.bridges:
		var mid := ((span.a as Vector3) + (span.b as Vector3)) * 0.5
		check(lay.walkable(mid.x, mid.z) > RealmLayout.VOID_Y + 20.0, "%s bridge mid-span walkable" % id)
	for isl in lay.islands:
		var c: Vector2 = isl.c
		check(absf(c.x) + float(isl.r) < 700.0 and absf(c.y) + float(isl.r) < 700.0, "%s %s inside bounds" % [id, isl.tag])
		check(lay.height(c.x, c.y) > -10.0, "%s %s top above the rescue line" % [id, isl.tag])
