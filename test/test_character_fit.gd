extends Node

const Fit := preload("res://entities/player/fitted_hero.gd")
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _run() -> void:
	check(Fit.style("the_tu", "co_than_nhat_mach") == "the_tu_co_than", "ancient")
	check(Fit.style("the_tu", "thien_loi_chien_vien") == "the_tu_thien_loi", "thunder")
	check(Fit.style("phap_tu", "co_than_nhat_mach") == "phap_tu", "mage")
	var world := Node3D.new()
	add_child(world)
	var count := 0
	for key in Fit.STYLES + CultivationBuilder.BODIES.keys():
		if ResourceLoader.exists(Fit.FOLDER + key + ".glb"):
			var fitted := Fit.spawn(key)
			check(fitted != null, key)
			if fitted:
				count += 1
				var body := fitted.find_child("BodyMesh", true, false) as MeshInstance3D
				check(body != null, key + " body")
				if body:
					var mat := body.get_active_material(0) as BaseMaterial3D
					check(mat != null and mat.albedo_texture != null, key + " color")
					check(mat != null and mat.normal_texture != null, key + " normals")
					check(mat != null and mat.roughness_texture != null, key + " roughness")
				_probe(world, fitted)
	check(count == Fit.STYLES.size()+2, "seven outfits and two base bodies")
	_check_wardrobe()
	_check_switches(world)
	for path in OS.get_cmdline_user_args():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path, state) != OK:
			check(false, path)
			continue
		var external := doc.generate_scene(state) as Node3D
		if external and Fit.compatible(external):
			count += 1
			_probe(world, external)
		else:
			check(false, "external " + path)
			if external:
				external.free()
	var template := load("res://assets/models/actors/player.glb").instantiate() as Node3D
	check(Fit.compatible(template), "template")
	_probe(world, template)
	var bundled := load("res://assets/tienkiem/chars/char_kiem_ton.glb").instantiate() as Node3D
	world.add_child(bundled)
	BlinkStepVFX.ghost(world, Vector3.ZERO, 0.0, Color.WHITE, bundled)
	var trace := world.get_child(-1)
	check(not trace.find_children("*", "Skeleton3D", true, false).is_empty(), "bundled rig silhouette")
	print("Character fit: template + %d fitted, %d failures" % [count, failures])
	world.free()
	get_tree().quit(1 if failures else 0)

func _probe(world: Node3D, model: Node3D) -> void:
	world.add_child(model)
	var driver := CultivatorAnimator.new()
	world.add_child(driver)
	check(driver.attach_to_rig(model, false, false, true), "attach")
	check(driver.robe_mat == null, "authored materials")
	driver.anim_player.play("run")
	driver.anim_player.advance(0.18)
	var rig := driver.skeleton
	if rig.find_bone("LeftHandIndex1") >= 0:
		var hip := rig.find_bone("Hips")
		check(rig.get_bone_pose_position(hip).y > 0.92, "retain native hip height")
		var neck := rig.find_bone("Neck")
		check(rig.get_bone_pose_rotation(neck).is_equal_approx(rig.get_bone_rest(neck).basis.get_rotation_quaternion()), "native neck axis")
	if rig.find_bone("HemFrontL") >= 0:
		var hem := rig.find_bone("HemFrontL")
		var rotation := rig.get_bone_pose_rotation(hem)
		driver.anim_player.advance(0.14)
		check(not rotation.is_equal_approx(rig.get_bone_pose_rotation(hem)), "hem motion")
	var hand := rig.find_bone("RightHand")
	var pose := rig.get_bone_global_pose(hand)
	BlinkStepVFX.ghost(world, model.global_position, 0.0, Color.WHITE, model)
	var fx := world.get_child(-1) as BlinkStepVFX
	var frozen := fx.find_children("*", "Skeleton3D", true, false)
	check(not frozen.is_empty(), "skinned silhouette")
	if not frozen.is_empty():
		driver.anim_player.advance(0.25)
		check(frozen[0].get_bone_global_pose(hand).is_equal_approx(pose), "frozen hand")
	rig.set_bone_rest(hand, Transform3D.IDENTITY)
	check(not Fit.compatible(model), "bad rest rejected")
	fx.free()
	model.free()
	driver.free()

func _check_switches(world: Node3D) -> void:
	var player := load("res://entities/player/player.tscn").instantiate() as CharacterBody3D
	world.add_child(player)
	player.set_physics_process(false)
	player.call("setup_3d_rig", null, ModelCatalog.new(), null)
	var keys := ["kiem_tu", "chuong_tu", "khong_gian_tu", "dan_tran_tu",
		"the_tu_thien_loi", "the_tu_co_than"]
	for i in keys.size():
		GameState.switch_supreme_sect(i)
		check(player.get("_fitted_style") == keys[i], "sect " + keys[i])
	GameState.customize_build("dao_path", "phap_tu")
	check(player.get("_fitted_style") == "phap_tu", "independent mage")
	var model := player.get("_model_root") as Node3D
	var hp := GameState.current_hp
	var stats := GameState.player_stats
	GameState.change_outfit("dan_tran_tu")
	check(model.get_meta("outfit") == "dan_tran_tu", "outfit event")
	check(GameState.current_hp == hp and GameState.player_stats == stats, "cosmetic only")
	GameState.change_outfit("unknown")
	check(GameState.builder.outfit_id == "dan_tran_tu", "invalid selection ignored")
	GameState.switch_supreme_sect(0)
	model = player.get("_model_root") as Node3D
	check(model.get_meta("outfit") == "dan_tran_tu", "choice survives class change")
	GameState.change_outfit("")
	check(model.get_meta("outfit") == "kiem_tu", "restore class default")
	for key in CultivationBuilder.BODIES:
		GameState.change_body(key)
		model = player.get("_model_root") as Node3D
		check(player.get("_fitted_style") == key, "base " + key)
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		var body := model.find_child("BodyMesh", true, false) as MeshInstance3D
		var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		check(body != null and rig.get_bone_count() == 65, key + " original skeleton")
		check(not model.find_child("HeadMesh", true, false), key + " intact neck")
		for part in parts:
			if part.skin:
				check(part == body, key + " single skinned body")
		var mesh := body.mesh
		for outfit in Fit.STYLES:
			GameState.change_outfit(outfit)
			check(not Fit.dress(model, outfit), key + " blocks " + outfit)
			check(model.get_meta("outfit") == key and body.mesh == mesh, key + " intact")
		GameState.switch_supreme_sect(1)
		check(player.get("_model_root") == model, "base survives sect change")
		GameState.change_outfit("")
		check(model.get_meta("outfit") == key, "restore " + key)
	GameState.change_body("missing")
	check(GameState.builder.body_id == "base_nu", "reject unknown body")
	GameState.change_body("")
	check(player.get("_fitted_style") == "chuong_tu", "restore automatic body")
	player.free()

func _check_wardrobe() -> void:
	var models := {}
	# Only legacy split outfits can exchange meshes.
	var keys := Fit.STYLES
	var sources: Array[PackedScene] = []
	for key in keys:
		sources.append(load(Fit.FOLDER + key + ".glb") as PackedScene)
		var actor := Fit.spawn(key)
		if actor == null:
			continue
		models[key] = actor
	for key in models:
		var actor: Node3D = models[key]
		var head := actor.find_child("HeadMesh", true, false) as MeshInstance3D
		var rig := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		check(head != null and rig.get_bone_count() == 31, key + " detachable head and garment rig")
		if not head:
			continue
		var face := head.mesh
		for outfit in models:
			check(Fit.dress(actor, outfit), key + " wearing " + outfit)
			check(head.mesh == face and head.get_node(head.skeleton) == rig, "same head and rig")
			for part in ["BodyMesh", "HemMesh"]:
				var worn := actor.find_child(part, true, false) as MeshInstance3D
				var original := sources[keys.find(outfit)].instantiate()
				var source := original.find_child(part, true, false) as MeshInstance3D
				check(worn.mesh == source.mesh and worn.get_node(worn.skeleton) == rig, part)
				original.free()
				var surface := worn.get_active_material(0)
				check(surface.resource_name == outfit, "matching " + part + " " + outfit)
	for actor in models.values():
		actor.free()
