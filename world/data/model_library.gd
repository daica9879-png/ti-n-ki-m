extends RefCounted
## Read-only catalogue of external GLBs. Only explicit selections are remembered.
const SETTINGS := "user://local_models.json"
const ALIASES := {
	"weapons/flying_sword_legend.glb":["thanh lien","jade sword","lotus sword","flying sword","kiem ngoc"],
	"weapons/sword_xich_viem.glb":["xich viem","fire sword","flame sword","kiem lua","inferno blade"],
	"weapons/sword_u_minh.glb":["u minh","shadow sword","void sword","dark blade","ma kiem"],
	"weapons/sword_van_moc.glb":["van moc","nature sword","forest blade","moc kiem"],
	"weapons/sword_thien_loi.glb":["thien loi","lightning sword","thunder sword","loi kiem"],
	"arch/son_mon_gate.glb":["son mon","temple gate","torii gate"],
	"arch/courtyard_hall.glb":["ancient house","co lau","courtyard house"],
	"arch/hex_pavilion.glb":["pavilion","gazebo","luong dinh"],
	"arch/arch_bridge.glb":["stone bridge","cau da"],
	"nature/peach_tree_aaa.glb":["peach tree","cherry blossom tree","cay dao"],
	"nature/bamboo_clump_aaa.glb":["bamboo cluster","bamboo grove","khom truc"],
	"nature/cliff_pine_aaa.glb":["pine tree","cay tung","cay thong"],
	"props/stone_lantern.glb":["stone lantern","den da"],
	"props/alchemy_cauldron.glb":["alchemy cauldron","lo dan"],
	"props/market_stall.glb":["market stall","quay hang"],
	"props/jade_lotus.glb":["jade lotus","hoa sen"],
	"frontier/crystal.glb":["linh thach","magic crystal","spirit crystal"],
	"mounts/spirit_mount.glb":["spirit horse","white horse","bach ma"]
}
const DIACRITICS := {
	"a":"àáảãạăằắẳẵặâầấẩẫậ","e":"èéẻẽẹêềếểễệ","o":"òóỏõọôồốổỗộơờớởỡợ",
	"d":"đ","i":"ìíỉĩị","u":"ùúủũụưừứửữự","y":"ỳýỷỹỵ"
}

static func _plain(value: String) -> String:
	var result := ""
	for c in value.to_lower():
		for latin in DIACRITICS:
			if c in DIACRITICS[latin]:
				c = latin
				break
		if c == "_" or (not c.is_valid_identifier() and not c.is_valid_int()):
			c = " "
		result += c
	return " ".join(result.split(" ",false))

static func _collect(folder: String, paths: Array[String]) -> void:
	var dir := DirAccess.open(folder)
	if not dir:
		return
	for file in dir.get_files():
		if file.get_extension().to_lower()=="glb" and not dir.is_link(file):
			paths.append(folder.path_join(file))
	for nested in dir.get_directories():
		if not nested.begins_with(".") and not dir.is_link(nested):
			_collect(folder.path_join(nested),paths)

static func suggest(folder: String, targets: Array[String], paths: Array[String] = []) -> Dictionary:
	paths.clear()
	_collect(folder,paths)
	paths.sort()
	var exact := {}
	for target in targets:
		exact[_plain(target.get_file().get_basename())] = target
	var proposed := {}
	var named := {}
	var swords: Array[String] = []
	for path in paths:
		var title := _plain(path.get_file().get_basename())
		# Exact file IDs (u_minh.glb) are landmarks. A display name such as
		# "U Minh.glb" can also name a blade in the weapons collection.
		if title == "u minh" and path.get_file().get_basename().to_lower() != "u_minh" and "weapons/sword_u_minh.glb" in targets:
			named["weapons/sword_u_minh.glb"] = path
			continue
		if title in exact:
			var slot: String = exact[title]
			if slot not in proposed:
				proposed[slot] = path
			continue
		var match_slot := ""
		var padded := " "+title+" "
		for target in ALIASES:
			if target not in targets:
				continue
			for keyword in ALIASES[target]:
				if " "+keyword+" " in padded:
					match_slot = target
					break
			if match_slot != "":
				break
		if match_slot != "":
			if match_slot not in named:
				named[match_slot] = path
		elif (" sword " in padded or " kiem " in padded) and not (" pack " in padded or " broken " in padded or " character " in padded):
			swords.append(path)
	proposed.merge(named)
	for target in targets:
		if target.begins_with("weapons/") and target not in proposed and not swords.is_empty():
			proposed[target] = swords.pop_front()
	return proposed

static func read_selection() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
	return parsed if parsed is Dictionary else {}

static func save_selection(selection: Dictionary) -> bool:
	var file := FileAccess.open(SETTINGS,FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(selection,"  "))
	file.close()
	return true
