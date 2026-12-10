class_name AssetDropRegistry
extends RefCounted
## Plug-and-Play AAA 3D Model Drop-In Loader for Đạp Thiên Cửu Uyên!
## Scans res://assets/aaa_drops/<category>/<name>.glb; supports BOTH Godot-imported GLBs
## AND brand-new unimported .glb files dropped while playing via GLTFDocument + [O] Hot-Reload!
## Automatically normalizes AABB height (meters), centers XZ, snaps bottom to Y = 0, and preserves PBR!

const DROP_BASE := "res://assets/aaa_drops/"

## Maps ModelCatalog slots -> {path: relative .glb under aaa_drops, target_h: float meters, fit_axis: "y"|"max"}
const DROP_MAP := {
	# P0 Core Characters, Weapons, Architecture & Flora
	&"player": {"file": "chars/hero_male_sword.glb", "target_h": 1.82, "axis": "y"},
	&"player_female": {"file": "chars/hero_female_immortal.glb", "target_h": 1.72, "axis": "y"},
	&"sword_thanh_lien": {"file": "weapons/flying_sword_legend.glb", "target_h": 1.65, "axis": "max"},
	&"son_mon_co_lau": {"file": "arch/son_mon_gate.glb", "target_h": 12.5, "axis": "y"},
	&"ancient_house": {"file": "arch/courtyard_hall.glb", "target_h": 8.5, "axis": "y"},
	&"town_shop": {"file": "arch/town_shop_house.glb", "target_h": 7.5, "axis": "y"},
	&"hex_pavilion": {"file": "arch/hex_pavilion.glb", "target_h": 7.5, "axis": "y"},
	&"immortal_pagoda": {"file": "arch/immortal_pagoda.glb", "target_h": 24.0, "axis": "y"},
	&"arch_bridge": {"file": "arch/arch_bridge.glb", "target_h": 12.0, "axis": "max"},
	&"wooden_bridge": {"file": "arch/arch_bridge.glb", "target_h": 10.2, "axis": "max"},
	&"peach_tree": {"file": "nature/peach_tree_aaa.glb", "target_h": 8.5, "axis": "y"},
	&"cliff_pine": {"file": "nature/cliff_pine_aaa.glb", "target_h": 9.0, "axis": "y"},
	&"bamboo_cluster": {"file": "nature/bamboo_clump_aaa.glb", "target_h": 9.5, "axis": "y"},
	&"karst_spire": {"file": "nature/karst_mountain_peak.glb", "target_h": 35.0, "axis": "y"},
	# P1 Enemies, Bosses, Mounts & Xianxia Ruins
	&"enemy_bamboo_wolf": {"file": "enemies/mob_bamboo_wolf.glb", "target_h": 1.35, "axis": "y"},
	&"phi_yeu_body": {"file": "enemies/mob_sky_crane.glb", "target_h": 2.40, "axis": "max"},
	&"enemy_blood_sword": {"file": "enemies/mob_sword_wraith.glb", "target_h": 2.25, "axis": "y"},
	&"enemy_void_wyrm": {"file": "enemies/mob_cosmic_wyrm.glb", "target_h": 4.50, "axis": "max"},
	&"boss_sword_emperor": {"file": "enemies/boss_sword_emperor.glb", "target_h": 4.20, "axis": "y"},
	&"enemy_ancient_god": {"file": "enemies/boss_ancient_god.glb", "target_h": 6.20, "axis": "y"},
	&"mount_horse": {"file": "mounts/spirit_mount.glb", "target_h": 2.20, "axis": "y"},
	&"teleport_array": {"file": "props/teleport_gate_aaa.glb", "target_h": 6.50, "axis": "y"},
	&"colossus_sword": {"file": "props/colossus_broken_sword.glb", "target_h": 28.0, "axis": "y"},
	&"cosmic_ruin": {"file": "props/cosmic_temple_ruin.glb", "target_h": 15.0, "axis": "y"},
	# P2 Props & NPCs
	&"stone_lantern": {"file": "props/stone_lantern.glb", "target_h": 2.40, "axis": "y"},
	&"incense_brazier": {"file": "props/incense_brazier.glb", "target_h": 2.20, "axis": "y"},
	&"dan_lo": {"file": "props/alchemy_cauldron.glb", "target_h": 2.40, "axis": "y"},
	&"sampan_boat": {"file": "props/sampan_boat.glb", "target_h": 5.50, "axis": "max"},
	&"market_stall": {"file": "props/market_stall.glb", "target_h": 4.20, "axis": "max"},
	&"jade_lotus": {"file": "props/jade_lotus.glb", "target_h": 3.50, "axis": "max"},
	&"spirit_vein": {"file": "props/spirit_vein_crystal.glb", "target_h": 4.00, "axis": "y"},
	&"npc_master": {"file": "npcs/npc_elder_master.glb", "target_h": 1.85, "axis": "y"},
}

static var _runtime_gltf_cache: Dictionary = {} # res_path -> PackedScene or Node3D template
static var _active_overrides: Array[String] = []

static func clear_cache() -> void:
	for v in _runtime_gltf_cache.values():
		if v is Node and is_instance_valid(v):
			(v as Node).free()
	_runtime_gltf_cache.clear()
	scan_available_drops()

static func scan_available_drops() -> Array[String]:
	_active_overrides.clear()
	for slot in DROP_MAP.keys():
		var cfg: Dictionary = DROP_MAP[slot]
		var full_res := DROP_BASE + String(cfg["file"])
		if FileAccess.file_exists(full_res) or ResourceLoader.exists(full_res):
			_active_overrides.append(String(slot))
	return _active_overrides

static func has_drop(slot: StringName) -> bool:
	if not DROP_MAP.has(slot):
		return false
	var full_res := DROP_BASE + String(DROP_MAP[slot]["file"])
	return FileAccess.file_exists(full_res) or ResourceLoader.exists(full_res)

static func get_active_drop_count() -> int:
	return _active_overrides.size()

## Loads and auto-normalizes a dropped AAA .glb model (imported OR unimported live drop!)
static func try_spawn_drop(slot: StringName, scale_mul: float = 1.0) -> Node3D:
	if not has_drop(slot):
		return null
	var cfg: Dictionary = DROP_MAP[slot]
	var res_path := DROP_BASE + String(cfg["file"])
	var raw_node: Node3D = null

	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is PackedScene:
			raw_node = (res as PackedScene).instantiate() as Node3D

	# Live unimported GLB runtime loader (user dropped .glb in Explorer & hit [O]!)
	if raw_node == null and FileAccess.file_exists(res_path):
		raw_node = _load_unimported_glb(res_path)

	if raw_node == null:
		return null

	var holder := Node3D.new()
	holder.name = "AAADrop_%s" % String(slot)
	holder.add_child(raw_node)
	_normalize_to_spec(raw_node, float(cfg.get("target_h", 2.0)), String(cfg.get("axis", "y")))
	if not is_equal_approx(scale_mul, 1.0):
		holder.scale = Vector3.ONE * scale_mul
	return holder

static func _load_unimported_glb(res_path: String) -> Node3D:
	if _runtime_gltf_cache.has(res_path):
		var tmpl: Node = _runtime_gltf_cache[res_path] as Node
		if tmpl != null and is_instance_valid(tmpl):
			return tmpl.duplicate() as Node3D
	var abs_path := ProjectSettings.globalize_path(res_path)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state)
	if err != OK:
		push_warning("AssetDropRegistry: Failed GLTFDocument load for %s (err=%d)" % [res_path, err])
		return null
	var gen := doc.generate_scene(state) as Node3D
	if gen == null:
		return null
	_runtime_gltf_cache[res_path] = gen
	return gen.duplicate() as Node3D

static func _normalize_to_spec(model: Node3D, target_size: float, axis: String) -> void:
	var bounds := _compute_merged_aabb(model, Transform3D.IDENTITY)
	if bounds.size.length_squared() < 0.00001:
		return
	var current_dim := bounds.size.y if axis == "y" else maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if current_dim < 0.001:
		return
	var sf := clampf(target_size / current_dim, 0.002, 200.0)
	model.scale *= sf
	# Recenter XZ on origin and snap exact bottom of model flush with Y = 0!
	var center_x := (bounds.position.x + bounds.size.x * 0.5) * sf
	var center_z := (bounds.position.z + bounds.size.z * 0.5) * sf
	var min_y := bounds.position.y * sf
	model.position = Vector3(-center_x, -min_y, -center_z)

static func _compute_merged_aabb(node: Node, parent_xf: Transform3D) -> AABB:
	var xf := parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	var merged := AABB()
	var has_any := false
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var a := mi.mesh.get_aabb()
			var transformed := _xform_aabb(a, xf)
			merged = transformed
			has_any = true
	for c in node.get_children():
		var ca := _compute_merged_aabb(c, xf)
		if ca.size.length_squared() > 0.000001:
			merged = merged.merge(ca) if has_any else ca
			has_any = true
	return merged

static func _xform_aabb(a: AABB, xf: Transform3D) -> AABB:
	var corners := [
		a.position,
		a.position + Vector3(a.size.x, 0, 0),
		a.position + Vector3(0, a.size.y, 0),
		a.position + Vector3(0, 0, a.size.z),
		a.position + Vector3(a.size.x, a.size.y, 0),
		a.position + Vector3(a.size.x, 0, a.size.z),
		a.position + Vector3(0, a.size.y, a.size.z),
		a.position + a.size,
	]
	var out := AABB(xf * (corners[0] as Vector3), Vector3.ZERO)
	for i in range(1, 8):
		out = out.expand(xf * (corners[i] as Vector3))
	return out
