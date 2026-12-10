class_name LootSystem
extends RefCounted
## Complete loot, gear generation, upgrade, reforge, fusion and market system

static var _item_seq: int = 1

const WEAPON_PREFIXES: Dictionary = {
	"hoa": ["Phần Thiên", "Xích Viêm", "Hỏa Long", "Liệt Dương", "Chước Nhật", "Thái Dương"],
	"bang": ["Hàn Sương", "Băng Phách", "Cực Hàn", "U Minh", "Tuyết Ảnh", "Băng Hoàng"],
	"loi": ["Tử Tiêu", "Cửu Thiên", "Lôi Đình", "Kinh Chập", "Thiên Kiếp", "Thần Lôi"],
	"huyet": ["Huyết Sát", "Tu La", "Thực Hồn", "U Huyết", "Ma Ngục", "Hỗn Độn"],
}

const WEAPON_NOUNS: Dictionary = {
	"kiem": {"noun": "Ma Kiếm", "range": 4.5, "arc": 1.85, "cd": 0.34, "flavor": "Trường kiếm khắc cổ trận, vung lên lửa cháy tận xương."},
	"thuong": {"noun": "Hàn Thương", "range": 5.8, "arc": 1.25, "cd": 0.39, "flavor": "Tầm đâm xa vạn trượng, băng phong máu huyết yêu ma."},
	"dao": {"noun": "Lôi Đao", "range": 4.3, "arc": 2.15, "cd": 0.31, "flavor": "Đao pháp bá đạo cuồng lôi, chém toạc giáp trụ hồn ma."},
	"songdao": {"noun": "Song Đao", "range": 3.9, "arc": 2.35, "cd": 0.25, "flavor": "Tốc đánh như quỷ mị, hút tinh huyết đối thủ mỗi nhát chém."},
}

const ARMOR_NAMES: Dictionary = {
	"hoa": ["Xích Lân Chiến Bào", "Hỏa Phượng Huyền Giáp"],
	"bang": ["Hàn Ngọc Đạo Bào", "Băng Tằm Hộ Tâm Giáp"],
	"loi": ["Tử Lôi Pháp Y", "Thiên Cang Hắc Giáp"],
	"huyet": ["Tu La Huyết Khải", "Ma Cốt Hộ Thân Bào"],
}

const TALISMAN_NAMES: Dictionary = {
	"hoa": ["Phần Ma Lệnh Phù", "Chu Tước Hỏa Ấn"],
	"bang": ["Trấn Hồn Băng Phù", "Huyền Vũ Ngọc Bội"],
	"loi": ["Cửu Thiên Lôi Phù", "Tử Tiêu Pháp Ấn"],
	"huyet": ["Huyết Sát Ma Ngọc", "Thôn Thiên Yêu Ấn"],
}

const AFFIX_POOL: Array = [
	{"stat": "atk", "label": "Công Kích", "min": 5.0, "max": 16.0, "is_percent": false},
	{"stat": "crit_chance", "label": "Bạo Kích", "min": 4.0, "max": 14.0, "is_percent": true},
	{"stat": "crit_mult", "label": "Sát Thương Bạo", "min": 14.0, "max": 35.0, "is_percent": true},
	{"stat": "lifesteal", "label": "Hút Máu", "min": 2.0, "max": 7.0, "is_percent": true},
	{"stat": "attack_speed", "label": "Tốc Đánh", "min": 5.0, "max": 18.0, "is_percent": true},
	{"stat": "max_hp", "label": "Sinh Lực", "min": 22.0, "max": 75.0, "is_percent": false},
	{"stat": "max_qi", "label": "Linh Lực", "min": 14.0, "max": 42.0, "is_percent": false},
	{"stat": "move_speed", "label": "Khinh Công", "min": 4.0, "max": 14.0, "is_percent": true},
	{"stat": "element_dmg", "label": "Nguyên Tố", "min": 8.0, "max": 25.0, "is_percent": true},
	{"stat": "armor", "label": "Hộ Giáp", "min": 3.0, "max": 12.0, "is_percent": false},
]

const SECT_STARTER_WEAPONS: Dictionary = {
	"kiem_ton": [
		["hoa", "Xích Viêm Kiếm", "Phi kiếm Hằng Nhạc khắc cổ trận, vung lên rực lửa Cực Thức."],
		["bang", "Thanh Sương Kiếm", "Linh kiếm hàn ngọc chém ra kiếm khí đóng băng yêu ma."],
		["loi", "Tử Tiêu Lôi Kiếm", "Lôi kiếm dẫn thiên lôi, phá giáp cực mạnh."],
		["huyet", "Huyết Ảnh Song Kiếm", "Song kiếm sát lục tốc độ cực nhanh, hút tinh huyết địch."],
	],
	"luyen_hon": [
		["hoa", "Xích Hồn Phiên", "Cờ luyện hồn rực quỷ hỏa, triệu hồi oan hồn thiêu đốt."],
		["bang", "U Minh Cốt Trượng", "Cốt trượng chiến trường cổ, phun hàn khí phệ hồn."],
		["loi", "Tử Lôi Liêm Đao", "Lưỡi hái lôi hồn cắt đứt sinh cơ yêu ma."],
		["huyet", "Vạn Hồn Ma Trảo", "Song trảo luyện hồn cào nát linh hồn và hút máu liên tục."],
	],
	"co_than": [
		["hoa", "Tinh Thần Quyền Sáo", "Quyền sáo Cổ Thần rực hỏa tinh, đấm nứt vỡ đại địa!"],
		["bang", "Hàn Thiết Trọng Chùy", "Chiến chùy ngàn cân giáng xuống chấn động cả chiến trường."],
		["loi", "Thái Cổ Lôi Phủ", "Chiến phủ khắc Cổ Thần Tinh Văn, bổ sấm chẻ đôi yêu vương."],
		["huyet", "Huyết Lực Phá Thiên Ấn", "Song ấn huyết kim tăng sức đập cận chiến & hút sinh lực."],
	],
	"chu_tuoc": [
		["hoa", "Chu Tước Hỏa Ấn", "Thánh ấn Chu Tước phun bão lửa Phượng Hoàng đốt rụi bãi quái."],
		["bang", "Băng Hỏa Linh Phiến", "Bảo phiến âm dương quạt ra sóng hỏa-băng giao thoa."],
		["loi", "Lôi Viêm Đan Lô", "Tiểu đan lô phóng cầu thiên hỏa kèm sấm nổ lan rộng."],
		["huyet", "Huyết Phượng Linh Vũ", "Lông vũ Phượng Hoàng sắc như dao, bắn liên hoàn hút sinh cơ."],
	],
	"tuyet_vuc": [
		["hoa", "Băng Hỏa Huyền Kính", "Tấm gương cổ phản xạ hàn diễm thiêu lạnh thấu xương."],
		["bang", "Cực Hàn Băng Trượng", "Pháp trượng Tuyết Vực triệu hồi bão tuyết đóng băng ngàn dặm."],
		["loi", "Lôi Tuyết Bảo Luân", "Vòng băng tinh dẫn lôi điện xuyên thấu mọi phòng ngự."],
		["huyet", "Sương Nguyệt Băng Châm", "Hàn châm băng huyết phóng cực nhanh kèm hiệu ứng phệ hồn."],
	],
	"cam_che": [
		["hoa", "Viêm Cấm Ngọc Bút", "Bút khắc Cổ Cấm Văn rực lửa, vạch một nét nổ tung hư không."],
		["bang", "Hàn Thời Sa Lậu", "Đồng hồ cát băng giá làm chậm thời gian mọi yêu ma xung quanh."],
		["loi", "Thiên Đạo Bát Quái Bàn", "La bàn Bát Quái triệu hồi Cửu Tiêu Lôi Đình chuẩn xác."],
		["huyet", "Sát Lục Cấm Phù", "Đạo phù cấm chế đỏ thẫm đoạt sinh cơ & hút linh lực địch."],
	],
}

static func _next_item_id() -> String:
	_item_seq += 1
	return "item_%d_%d" % [Time.get_ticks_msec(), _item_seq]

static func roll_rarity(floor_lv: int, is_boss: bool = false, is_elite: bool = false) -> String:
	var r: float = randf() * 100.0 + float(floor_lv) * 4.5 + (40.0 if is_boss else (18.0 if is_elite else 0.0))
	if r >= 136.0: return "than"
	if r >= 114.0: return "tien"
	if r >= 86.0: return "thien"
	if r >= 58.0: return "dia"
	if r >= 30.0: return "linh"
	return "pham"

static func generate_affixes(count: int, level: int, rarity_mult: float) -> Array:
	var chosen: Array = []
	var used: Dictionary = {}
	var scale: float = (1.0 + float(level - 1) * 0.14) * (0.85 + rarity_mult * 0.25)
	for i in range(count):
		var candidates: Array = []
		for a in AFFIX_POOL:
			if not used.has(a["stat"]):
				candidates.append(a)
		if candidates.is_empty():
			break
		var pick: Dictionary = candidates[randi() % candidates.size()]
		used[pick["stat"]] = true
		var raw: float = float(pick["min"]) + randf() * (float(pick["max"]) - float(pick["min"]))
		var mult: float = minf(1.65, 0.8 + rarity_mult * 0.22) if bool(pick["is_percent"]) else scale
		var val: int = maxi(1, int(round(raw * mult)))
		chosen.append({
			"id": "%s_%d" % [pick["stat"], i],
			"label": pick["label"],
			"stat": pick["stat"],
			"value": val,
			"is_percent": pick["is_percent"],
		})
	return chosen

static func generate_gear_item(floor_lv: int, slot: String = "", element: String = "", rarity: String = "", is_boss: bool = false, is_elite: bool = false) -> Dictionary:
	var level: int = maxi(1, floor_lv)
	var rar: String = rarity if rarity != "" else roll_rarity(level, is_boss, is_elite)
	var r_meta: Dictionary = XianxiaData.RARITY_META.get(rar, XianxiaData.RARITY_META["pham"])
	var el: String = element if element != "" else XianxiaData.ELEMENT_ORDER[randi() % XianxiaData.ELEMENT_ORDER.size()]
	var sl: String = slot
	if sl == "":
		var r := randf()
		sl = "weapon" if r < 0.56 else ("armor" if r < 0.80 else "talisman")

	var level_scale: float = 1.0 + float(level - 1) * 0.24
	var affixes: Array = generate_affixes(int(r_meta["affix_count"]), level, float(r_meta["mult"]))

	if sl == "weapon":
		var style: String = XianxiaData.ELEMENTS[el]["weapon_style"]
		var spec: Dictionary = WEAPON_NOUNS[style]
		var prefixes: Array = WEAPON_PREFIXES[el]
		var prefix: String = prefixes[randi() % prefixes.size()]
		var base_atk: int = int(round((19.0 + randf() * 6.0) * level_scale * float(r_meta["mult"])))
		return {
			"id": _next_item_id(),
			"name": "%s %s" % [prefix, spec["noun"]],
			"slot": "weapon", "rarity": rar, "element": el, "weapon_style": style,
			"level": level, "upgrade_level": 0,
			"stars": 3 if rar == "than" else (2 if rar == "tien" else 1),
			"base_atk": base_atk, "base_def": 0, "base_hp": 0,
			"attack_range": float(spec["range"]), "attack_arc": float(spec["arc"]), "attack_cooldown": float(spec["cd"]),
			"affixes": affixes, "flavor": spec["flavor"],
		}
	elif sl == "armor":
		var names: Array = ARMOR_NAMES[el]
		return {
			"id": _next_item_id(),
			"name": names[randi() % names.size()],
			"slot": "armor", "rarity": rar, "element": el, "weapon_style": "",
			"level": level, "upgrade_level": 0, "stars": 3 if rar == "than" else 1,
			"base_atk": 0,
			"base_def": int(round((7.0 + randf() * 3.0) * level_scale * float(r_meta["mult"]))),
			"base_hp": int(round((50.0 + randf() * 18.0) * level_scale * float(r_meta["mult"]))),
			"attack_range": 0.0, "attack_arc": 0.0, "attack_cooldown": 0.0,
			"affixes": affixes, "flavor": "Rèn từ tinh thạch cổ mộ, chống chịu sát khí vạn ma.",
		}
	else:
		var tnames: Array = TALISMAN_NAMES[el]
		return {
			"id": _next_item_id(),
			"name": tnames[randi() % tnames.size()],
			"slot": "talisman", "rarity": rar, "element": el, "weapon_style": "",
			"level": level, "upgrade_level": 0, "stars": 3 if rar == "than" else 1,
			"base_atk": int(round((8.0 + randf() * 4.0) * level_scale * float(r_meta["mult"]))),
			"base_def": int(round((3.0 + randf() * 2.0) * level_scale * float(r_meta["mult"]))),
			"base_hp": int(round((24.0 + randf() * 10.0) * level_scale * float(r_meta["mult"]))),
			"attack_range": 0.0, "attack_arc": 0.0, "attack_cooldown": 0.0,
			"affixes": affixes, "flavor": "Bùa chú khắc bằng máu yêu vương, khuếch đại linh lực tiên thiên.",
		}

static func _make_starter_weapon(el: String, wname: String, flavor: String) -> Dictionary:
	var style: String = XianxiaData.ELEMENTS[el]["weapon_style"]
	var spec: Dictionary = WEAPON_NOUNS[style]
	var affix: Dictionary
	if el == "huyet":
		affix = {"id": "ls_0", "label": "Hút Máu", "stat": "lifesteal", "value": 5, "is_percent": true}
	elif el == "loi":
		affix = {"id": "cr_0", "label": "Bạo Kích", "stat": "crit_chance", "value": 8, "is_percent": true}
	elif el == "bang":
		affix = {"id": "el_0", "label": "Nguyên Tố", "stat": "element_dmg", "value": 12, "is_percent": true}
	else:
		affix = {"id": "at_0", "label": "Công Kích", "stat": "atk", "value": 6, "is_percent": false}
	return {
		"id": _next_item_id(), "name": wname, "slot": "weapon", "rarity": "linh",
		"element": el, "weapon_style": style, "level": 1, "upgrade_level": 0, "stars": 1,
		"base_atk": 21 if style == "songdao" else (25 if style == "thuong" else 24),
		"base_def": 0, "base_hp": 0,
		"attack_range": float(spec["range"]), "attack_arc": float(spec["arc"]), "attack_cooldown": float(spec["cd"]),
		"affixes": [affix], "flavor": flavor,
	}

static func create_starter_gear(sect_id: String = "kiem_ton") -> Dictionary:
	var wkit: Array = SECT_STARTER_WEAPONS.get(sect_id, SECT_STARTER_WEAPONS["kiem_ton"])
	var weapons: Array = []
	for entry in wkit:
		weapons.append(_make_starter_weapon(entry[0], entry[1], entry[2]))
	return {
		"weapons": weapons,
		"armor": {
			"id": _next_item_id(), "name": "Huyền Thiết Đạo Bào", "slot": "armor", "rarity": "linh",
			"element": "hoa", "weapon_style": "", "level": 1, "upgrade_level": 0, "stars": 1,
			"base_atk": 0, "base_def": 7, "base_hp": 55,
			"attack_range": 0.0, "attack_arc": 0.0, "attack_cooldown": 0.0,
			"affixes": [{"id": "hp_0", "label": "Sinh Lực", "stat": "max_hp", "value": 25, "is_percent": false}],
			"flavor": "Áo bào đệ tử nội môn lưu giữ hộ thể chân khí.",
		},
		"talisman": {
			"id": _next_item_id(), "name": "Cổ Kiếm Trấn Phù", "slot": "talisman", "rarity": "linh",
			"element": "loi", "weapon_style": "", "level": 1, "upgrade_level": 0, "stars": 1,
			"base_atk": 7, "base_def": 2, "base_hp": 20,
			"attack_range": 0.0, "attack_arc": 0.0, "attack_cooldown": 0.0,
			"affixes": [{"id": "qi_0", "label": "Linh Lực", "stat": "max_qi", "value": 18, "is_percent": false}],
			"flavor": "Ngọc phù tổ truyền giúp tụ khí nhanh hơn trong Tiên Vực.",
		},
	}

static func get_weapon_visual_tier(item: Dictionary) -> int:
	var rarity_tier: int = int(XianxiaData.RARITY_META.get(item.get("rarity", "pham"), XianxiaData.RARITY_META["pham"])["visual_tier"])
	var upg_bonus: int = int(item.get("upgrade_level", 0)) / 3
	return mini(5, maxi(rarity_tier, upg_bonus))

static func get_effective_item_stats(item: Dictionary) -> Dictionary:
	var upg: int = int(item.get("upgrade_level", 0))
	var stars: int = int(item.get("stars", 1))
	var mult: float = 1.0 + float(upg) * 0.16 + float(stars - 1) * 0.24
	return {
		"atk": int(round(float(item.get("base_atk", 0)) * mult)),
		"def": int(round(float(item.get("base_def", 0)) * mult)),
		"hp": int(round(float(item.get("base_hp", 0)) * mult)),
	}

static func get_item_power_score(item: Dictionary) -> int:
	var eff := get_effective_item_stats(item)
	var affix_score: float = 0.0
	for a in item.get("affixes", []):
		affix_score += float(a["value"]) * (2.4 if bool(a["is_percent"]) else 1.1)
	return int(round(eff["atk"] * 3.2 + eff["def"] * 2.5 + eff["hp"] * 0.65 + affix_score + float(item.get("stars", 1)) * 20.0))

static func get_upgrade_cost(item: Dictionary) -> Dictionary:
	var lvl: int = int(item.get("upgrade_level", 0)) + 1
	return {
		"stones": int(round(28.0 * float(lvl) * (1.0 + float(lvl) * 0.18))),
		"souls": maxi(1, lvl / 2),
	}

static func upgrade_item_in_place(item: Dictionary) -> bool:
	if int(item.get("upgrade_level", 0)) >= 15:
		return false
	item["upgrade_level"] = int(item.get("upgrade_level", 0)) + 1
	return true

static func reforge_item_affixes(item: Dictionary) -> void:
	var meta: Dictionary = XianxiaData.RARITY_META.get(item.get("rarity", "pham"), XianxiaData.RARITY_META["pham"])
	var cnt: int = maxi(int(meta["affix_count"]), item.get("affixes", []).size())
	item["affixes"] = generate_affixes(cnt, int(item.get("level", 1)), float(meta["mult"]))

static func fuse_two_items(base: Dictionary, sacrifice: Dictionary) -> Dictionary:
	var next_stars: int = mini(5, maxi(int(base["stars"]), int(sacrifice["stars"])) + 1)
	var cur_idx: int = XianxiaData.RARITY_STEPS.find(base["rarity"])
	var sac_idx: int = XianxiaData.RARITY_STEPS.find(sacrifice["rarity"])
	var next_rarity: String = base["rarity"]
	if sac_idx >= cur_idx and cur_idx < XianxiaData.RARITY_STEPS.size() - 1:
		next_rarity = XianxiaData.RARITY_STEPS[cur_idx + 1]

	var merged: Array = base["affixes"].duplicate(true)
	for a in sacrifice["affixes"]:
		if merged.size() >= 6:
			break
		var exists := false
		for m in merged:
			if m["stat"] == a["stat"]:
				exists = true
				break
		if not exists:
			var cp: Dictionary = a.duplicate(true)
			cp["id"] = "fused_%s_%d" % [a["stat"], Time.get_ticks_msec()]
			merged.append(cp)

	var out: Dictionary = base.duplicate(true)
	out["id"] = _next_item_id()
	out["rarity"] = next_rarity
	out["stars"] = next_stars
	out["upgrade_level"] = mini(15, maxi(int(base["upgrade_level"]), int(sacrifice["upgrade_level"])))
	out["base_atk"] = int(round(float(base["base_atk"]) * 1.16))
	out["base_def"] = int(round(float(base["base_def"]) * 1.16))
	out["base_hp"] = int(round(float(base["base_hp"]) * 1.16))
	out["affixes"] = merged
	return out

static func generate_market_listings(player_level: int) -> Array:
	var tier: int = maxi(1, int(ceil(float(player_level) / 2.0)))
	var rarities: Array = ["dia", "dia", "thien", "thien", "tien", "than"]
	var times: Array = ["2 phút trước", "5 phút trước", "11 phút trước", "18 phút trước", "27 phút trước", "Vừa đăng"]
	var list: Array = []
	for idx in range(rarities.size()):
		var rar: String = rarities[idx]
		var item := generate_gear_item(tier + idx / 2, "", "", rar)
		item["upgrade_level"] = mini(9, idx + 1) if idx >= 2 else 0
		var score := get_item_power_score(item)
		var mult: float = 5.2 if rar == "than" else (3.2 if rar == "tien" else 1.7)
		var total_ha: int = int(round(float(score) * mult))
		var price_trung: int = total_ha / 100 if total_ha >= 250 else 0
		var price_ha: int = total_ha % 100 if price_trung > 0 else total_ha
		list.append({
			"id": "mkt_%d_%d" % [Time.get_ticks_msec(), idx],
			"seller_name": XianxiaData.RANDOM_XIANXIA_NAMES[(idx * 3 + player_level) % XianxiaData.RANDOM_XIANXIA_NAMES.size()],
			"item": item,
			"price_ha_linh": price_ha,
			"price_trung_linh": price_trung,
			"posted_ago": times[idx % times.size()],
		})
	return list
