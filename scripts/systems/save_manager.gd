extends Node
## Autoload: SaveManager
## JSON persistence under user:// for character progress, meta stats and graphics settings

const SAVE_META_PATH := "user://ma_kiem_luc_meta_v4.json"
const SAVE_CHAR_PATH := "user://ma_kiem_luc_char_v4.json"
const SAVE_PREFS_PATH := "user://ma_kiem_luc_prefs_v4.json"

func load_meta() -> Dictionary:
	var data: Variant = _read_json(SAVE_META_PATH)
	if data is Dictionary and data.has("best_level"):
		return data
	return {
		"best_level": 1,
		"total_kills": 0,
		"total_bosses_defeated": 0,
		"highest_realm_index": 0,
		"last_played_iso": Time.get_datetime_string_from_system(true),
	}

func save_meta(meta: Dictionary) -> void:
	_write_json(SAVE_META_PATH, meta)

func load_character() -> Variant:
	var data: Variant = _read_json(SAVE_CHAR_PATH)
	if data is Dictionary and data.has("player"):
		var p = data["player"]
		if p is Dictionary and p.has("name") and p.has("wallet") and p.has("appearance"):
			return data
	return null

func save_character(blob: Dictionary) -> void:
	_write_json(SAVE_CHAR_PATH, blob)

func load_quality() -> String:
	var prefs: Variant = _read_json(SAVE_PREFS_PATH)
	if prefs is Dictionary and prefs.has("quality"):
		var q := str(prefs["quality"])
		if q in ["low", "medium", "high"]:
			return q
	return "low"

func save_quality(q: String) -> void:
	_write_json(SAVE_PREFS_PATH, {"quality": q})

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	return parsed

func _write_json(path: String, data: Variant) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
