extends SceneTree
## Run on a fresh profile so local asset substitutions don't mask the bundled art.
const Viet := preload("res://world/data/viet_collection.gd")
const Atlas := preload("res://world/frontier/atlas.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _run() -> void:
	var game: Node = load("res://world/main_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var wm: Node = game.world_manager
	var director: Node = wm.encounter_director
	var stream: Node = wm.frontier_stream
	var state := root.get_node("GameState")
	var collection = director.catalog.viet
	var all := {}
	for pack in Viet.PACKS:
		for piece in Viet.PACKS[pack]:
			var part: MeshInstance3D = collection.make(piece)
			check(part != null and part.mesh != null and not all.has(piece),piece)
			if not part:
				continue
			all[piece] = true
			var box := part.get_aabb()
			if pack == "blades":
				check(box.position.y < 0.0 and absf(box.end.y-1.7)<0.01,"grip "+piece)
			else:
				check(absf(box.position.y)<0.003 and absf(box.size[box.size.max_axis_index()]-1.0)<0.003,"scale "+piece)
			if pack not in ["blades","ridge"]:
				var mat := part.get_active_material(0) as StandardMaterial3D
				check(mat != null and mat.albedo_texture != null and mat.normal_texture != null,"textures "+piece)
			part.free()
	check(all.size()==65 and Viet.PACKS.size()==13,"complete collection")

	var spawned := {}
	for i in 36:
		wm.jump_to_province(i)
		await process_frame
		var plaza: Node = stream.chunks[Atlas.cell_for(Atlas.center(i))]
		check(plaza.find_child("Viet_archer",true,false)!=null,"guard "+str(i))
		check(plaza.find_child("NpcModel3D",true,false)!=null,"interactive NPC "+str(i))
		if i == 10:
			check(stream.find_child("Viet_lotus",true,false)!=null,"lotus pond")
		if i == 9:
			check(plaza.find_child("Viet_stall",true,false)!=null,"market")
		# Visit both the nearest patrol and the vein so every skin is equipped
		# on a live combat actor, including the region's leader.
		for destination in [Atlas.spawn(i),Atlas.center(i)+Atlas.BOSS_OFFSET]:
			game.player.position = Vector3(destination.x,4.1,destination.y)
			director._update_spatial_camps(0.0)
			for camp in director.camps:
				if not camp.active:
					continue
				for j in camp.members.size():
					var mob: Node = camp.members[j]
					var expected: String = camp.models[j]
					# data/decor.json may give a creature a sculpted library look instead.
					var looks: Dictionary = director.catalog.decor.creatures
					var look := "Decor_"+str(looks[expected].model) if looks.has(expected) else "Viet_"+expected
					# A model dropped into assets/aaa_drops for this role wins over the province look.
					if mob._local_enemy():
						check(mob.role_id == camp.roles[j] and mob._creature == null,"local drop "+camp.id)
						spawned[expected] = true
						continue
					check(mob.role_id == camp.roles[j] and mob._creature != null and mob._creature.name == look,"role %s: %s, expected %s" % [camp.id, mob._creature.name if mob._creature else "none", look])
					spawned[expected] = true
	check(spawned.size()==24,"all province monsters spawned")
	var equipped := {}
	for i in 6:
		state.switch_supreme_sect(i)
		await process_frame
		var flight: Node = game.player.flight_vfx
		var slot := String(flight._current_sword_slot)
		equipped[slot] = true
		for holder: Node in [game.player._model_root,flight]:
			var sword := holder.find_child("Viet_"+slot,true,false) as MeshInstance3D
			check(sword != null and sword.material_override is ShaderMaterial,"inlay "+slot)
			if sword:
				var aura := sword.get_parent().find_child("RelicAura",false,false)
				check(aura != null and aura._lamp is OmniLight3D,"light "+slot)
	check(equipped.size()==5,"five blades for six sects")
	game.queue_free()
	await process_frame
	await process_frame
	print("VIET COLLECTION ",checks-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
