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
	for key in Fit.STYLES:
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
	check(count == Fit.STYLES.size(), "all seven outfits shipped")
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
	player.free()
