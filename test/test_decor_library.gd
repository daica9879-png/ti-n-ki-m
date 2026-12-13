extends SceneTree
## data/decor.json must describe real files, real sizes and places that exist.
var failures := 0
var total := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _run() -> void:
	var lib := DecorLibrary.new()
	check(lib.models.size() == 43, "43 library models, got %d" % lib.models.size())
	for id in lib.models:
		var cfg: Dictionary = lib.models[id]
		check(String(cfg.file) == "res://assets/models/decor/%s.glb" % id, "file name matches id " + id)
		check(FileAccess.file_exists(String(cfg.file)), "file exists " + id)
		check(float(cfg.size) > 0.05 and float(cfg.size) < 12.0, "sane size " + id)
		check(String(cfg.get("axis", "y")) in ["y", "max"], "axis " + id)
		var model := lib.make(id)
		check(model != null, "loads " + id)
		if model == null:
			continue
		var box := AssetDropRegistry.bounds_of(model)
		var measured := box.size.y if String(cfg.get("axis", "y")) == "y" else maxf(box.size.x, maxf(box.size.y, box.size.z))
		check(absf(measured - float(cfg.size)) < 0.02, "%s normalised to %.2f m, got %.2f" % [id, float(cfg.size), measured])
		check(absf(box.position.y) < 0.02, "%s sits on the ground" % id)
		model.free()

	var used := {}
	for set_name in lib.sets:
		for item: Dictionary in lib.sets[set_name]:
			check(lib.has(String(item.id)), "%s uses known model %s" % [set_name, item.id])
			check(absf(float(item.x)) <= 50.0 and absf(float(item.z)) <= 50.0, "%s item inside its tile" % set_name)
			used[String(item.id)] = true
	var layouts := ["sect", "lake", "tower", "grotto", "isle", "arena", "town", "market", "ruin"]
	for set_name in lib.sets:
		if set_name.begins_with("hub_") and set_name != "hub_common":
			check(set_name.trim_prefix("hub_") in layouts, "hub set matches a layout " + set_name)

	var rng := RandomNumberGenerator.new()
	for pool_name in ["wild", "ground_cover"]:
		var pool: Array = lib.get(pool_name)
		for entry: Dictionary in pool:
			check(lib.has(String(entry.id)), "%s uses known model %s" % [pool_name, entry.id])
			used[String(entry.id)] = true
		for climate in ["snow", "ember", "mist", "bloom", "jade", "sand", "gold"]:
			rng.seed = hash(climate)
			check(lib.pick(pool, climate, rng) != "", "%s has a pick for %s" % [pool_name, climate])

	# Loaded here, not preloaded: enemy.gd needs the GameState autoload to compile.
	var bestiary: Dictionary = load("res://entities/enemy/enemy.gd").CREATURE_NAMES
	for piece in lib.creatures:
		check(bestiary.has(piece), "creature %s exists in the bestiary" % piece)
		var look := lib.creature_look(piece, 1.84)
		check(look != null, "creature look for " + piece)
		if look:
			used[String(lib.creatures[piece].model)] = true
			look.free()

	for id in lib.models:
		var wearable := bool(lib.models[id].get("wearable", false))
		if wearable:
			check(not used.has(id), "wearable %s is not scattered as scenery" % id)
		else:
			check(used.has(id), "model %s is placed somewhere" % id)

	print("DECOR LIBRARY %d passed, %d failed" % [total - failures, failures])
	AssetDropRegistry.release_cache()
	quit(1 if failures else 0)
