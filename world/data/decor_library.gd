class_name DecorLibrary
extends RefCounted
## Scenery and creature looks described by data/decor.json.
## Each model is scaled to its size in metres, centred on XZ and seated on
## Y = 0, exactly like the AssetDropRegistry drops.

const DATA_PATH := "res://data/decor.json"

var models: Dictionary = {}
var sets: Dictionary = {}
var wild: Array = []
var ground_cover: Array = []
var creatures: Dictionary = {}

func _init(path := DATA_PATH) -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		push_error("DecorLibrary: cannot parse " + path)
		return
	models = raw.get("models", {})
	sets = raw.get("sets", {})
	wild = raw.get("wild", [])
	ground_cover = raw.get("ground_cover", [])
	creatures = raw.get("creatures", {})

func has(id: String) -> bool:
	return models.has(id)

func block_radius(id: String) -> float:
	return float(models.get(id, {}).get("block", 0.0))

## A new instance sized to `size` metres (0 = the catalogue size), or null.
## Scenery fades out with distance like the Đại Việt pieces; creatures must
## stay visible wherever the enemy is, so they pass cull = false.
func make(id: String, size := 0.0, cull := true) -> Node3D:
	if not models.has(id):
		push_error("DecorLibrary: unknown model " + id)
		return null
	var cfg: Dictionary = models[id]
	var model := AssetDropRegistry._read_glb(String(cfg.file))
	if model == null:
		return null
	var target := size if size > 0.0 else float(cfg.size)
	AssetDropRegistry._normalize_to_spec(model, target, String(cfg.get("axis", "y")))
	var holder := Node3D.new()
	holder.name = "Decor_" + id
	holder.add_child(model)
	if cull:
		var far := clampf(target * 31.0, 48.0, 196.0)
		for geo in holder.find_children("*", "GeometryInstance3D", true, false):
			(geo as GeometryInstance3D).visibility_range_end = far
			(geo as GeometryInstance3D).visibility_range_end_margin = 6.0
	return holder

## The library look for a Đại Việt creature, sized from the enemy's span.
func creature_look(piece: String, span: float) -> Node3D:
	if not creatures.has(piece):
		return null
	var cfg: Dictionary = creatures[piece]
	return make(String(cfg.model), span * float(cfg.get("scale", 1.0)), false)

## Weighted pick among entries whose climates include `climate` (empty = any).
func pick(pool: Array, climate: String, rng: RandomNumberGenerator) -> String:
	var fits: Array = []
	var total := 0.0
	for entry: Dictionary in pool:
		var climates: Array = entry.get("climates", [])
		if climates.is_empty() or climate in climates:
			fits.append(entry)
			total += float(entry.get("weight", 1.0))
	if fits.is_empty():
		return ""
	var roll := rng.randf() * total
	for entry: Dictionary in fits:
		roll -= float(entry.get("weight", 1.0))
		if roll <= 0.0:
			return String(entry.id)
	return String(fits[-1].id)
