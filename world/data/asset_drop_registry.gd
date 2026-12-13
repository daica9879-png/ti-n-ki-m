class_name AssetDropRegistry
extends RefCounted
## Plug-and-Play AAA 3D Model Drop-In Loader for Đạp Thiên Cửu Uyên!
## Scans res://assets/aaa_drops/<category>/<name>.glb; supports BOTH Godot-imported GLBs
## AND brand-new unimported .glb files dropped while playing via GLTFDocument + [O] Hot-Reload!
## Automatically normalizes AABB height (meters), centers XZ, snaps bottom to Y = 0, and preserves PBR!

const DROP_BASE := "res://assets/aaa_drops/"

## Maps ModelCatalog slots -> {path: relative .glb under aaa_drops, target_h: float meters, fit_axis: "y"|"max"}
const DROP_MAP := {
	&"beast_thanh_long": {"file":"beasts/thanh_long.glb","target_h":3.0,"axis":"max"},
	&"beast_bach_ho": {"file":"beasts/bach_ho.glb","target_h":3.0,"axis":"max"},
	&"beast_chu_tuoc": {"file":"beasts/chu_tuoc.glb","target_h":3.0,"axis":"max"},
	&"beast_huyen_vu": {"file":"beasts/huyen_vu.glb","target_h":3.0,"axis":"max"},
	&"beast_cuu_vi": {"file":"beasts/cuu_vi.glb","target_h":3.0,"axis":"max"},
	&"beast_ky_lan": {"file":"beasts/ky_lan.glb","target_h":3.0,"axis":"max"},
	&"beast_loi_ung": {"file":"beasts/loi_ung.glb","target_h":3.0,"axis":"max"},
	&"beast_linh_loc": {"file":"beasts/linh_loc.glb","target_h":3.0,"axis":"max"},
	&"beast_nham_nguu": {"file":"beasts/nham_nguu.glb","target_h":3.0,"axis":"max"},
	&"beast_cot_long": {"file":"beasts/cot_long.glb","target_h":3.0,"axis":"max"},
	&"beast_thao_thiet": {"file":"beasts/thao_thiet.glb","target_h":3.0,"axis":"max"},
	&"beast_tien_hac": {"file":"beasts/tien_hac.glb","target_h":3.0,"axis":"max"},
	&"beast_cam_ly": {"file":"beasts/cam_ly.glb","target_h":3.0,"axis":"max"},
	&"frontier_crystal": {"file":"frontier/crystal.glb","target_h":3.0,"axis":"y"},
	&"npc_blacksmith": {"file":"npcs/npc_blacksmith.glb","target_h":1.88,"axis":"y"},
	&"npc_alchemist": {"file":"npcs/npc_alchemist.glb","target_h":1.78,"axis":"y"},
	&"npc_auctioneer": {"file":"npcs/npc_auctioneer.glb","target_h":1.78,"axis":"y"},
	&"npc_banker": {"file":"npcs/npc_banker.glb","target_h":1.78,"axis":"y"},
	&"npc_stable": {"file":"npcs/npc_stable.glb","target_h":1.85,"axis":"y"},
	&"npc_merchant": {"file":"npcs/npc_merchant.glb","target_h":1.78,"axis":"y"},
	# P0 Core Characters, Weapons, Architecture & Flora
	&"player": {"file": "chars/hero_male_sword.glb", "target_h": 1.82, "axis": "y"},
	&"player_female": {"file": "chars/hero_female_immortal.glb", "target_h": 1.72, "axis": "y"},
	&"sword_thanh_lien": {"file":"weapons/flying_sword_legend.glb","target_h":2.2,"axis":"max"},
	&"sword_xich_viem": {"file":"weapons/sword_xich_viem.glb","target_h":2.2,"axis":"max"},
	&"sword_u_minh": {"file":"weapons/sword_u_minh.glb","target_h":2.2,"axis":"max"},
	&"sword_van_moc": {"file":"weapons/sword_van_moc.glb","target_h":2.2,"axis":"max"},
	&"sword_thien_loi": {"file":"weapons/sword_thien_loi.glb","target_h":2.2,"axis":"max"},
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
static var _invalid := {}
static var _selection: Dictionary = {}
static var _landmarks: Array[String] = []

static func setup_selection(selection: Dictionary, regions: Array) -> void:
	_selection = selection
	_landmarks.clear()
	for r in regions:
		_landmarks.append("frontier/" + str(r.landmark.file))
	clear_cache()

static func targets() -> Array[String]:
	var paths: Array[String] = []
	for cfg in DROP_MAP.values():
		if cfg.file not in paths:
			paths.append(cfg.file)
	paths.append_array(_landmarks)
	return paths

static func _path(file: String) -> String:
	var external := str(_selection.get(file,""))
	if external.is_absolute_path() and external.get_extension().to_lower()=="glb" and FileAccess.file_exists(external):
		return external
	return DROP_BASE + file

static func _exists(path: String) -> bool:
	return FileAccess.file_exists(path) or (path.begins_with("res://") and ResourceLoader.exists(path))

static func release_cache() -> void:
	for v in _runtime_gltf_cache.values():
		if v is Node and is_instance_valid(v):
			(v as Node).free()
	_runtime_gltf_cache.clear()
	_invalid.clear()
	_mip_rebuilt.clear()
	_mip_ready.clear()

static func clear_cache() -> void:
	release_cache()
	scan_available_drops()

static func scan_available_drops() -> Array[String]:
	_active_overrides.clear()
	for slot in DROP_MAP.keys():
		var cfg: Dictionary = DROP_MAP[slot]
		if _exists(_path(cfg.file)):
			_active_overrides.append(String(slot))
	for landmark in _landmarks:
		if _exists(_path(landmark)):
			_active_overrides.append(landmark)
	return _active_overrides

static func has_drop(slot: StringName) -> bool:
	if not DROP_MAP.has(slot):
		return false
	return _exists(_path(DROP_MAP[slot].file))

static func get_active_drop_count() -> int:
	return _active_overrides.size()

## Loads and auto-normalizes a dropped AAA .glb model (imported OR unimported live drop!)
static func try_spawn_drop(slot: StringName, scale_mul: float = 1.0) -> Node3D:
	if not has_drop(slot):
		return null
	var cfg: Dictionary = DROP_MAP[slot]
	var raw_node := _read_glb(_path(cfg.file))
	if raw_node == null:
		return null

	var holder := Node3D.new()
	holder.name = "AAADrop_%s" % String(slot)
	holder.add_child(raw_node)
	_normalize_to_spec(raw_node, float(cfg.get("target_h", 2.0)), String(cfg.get("axis", "y")))
	if not is_equal_approx(scale_mul, 1.0):
		holder.scale = Vector3.ONE * scale_mul
	return holder

static func bounds_of(model: Node3D) -> AABB:
	return _compute_merged_aabb(model,Transform3D.IDENTITY)

static func weapon(slot: StringName) -> Node3D:
	var model := try_spawn_drop(slot)
	if model == null:
		return null
	# The source can have its longest axis along positive X, Y or Z.
	var bounds := bounds_of(model)
	if bounds.size.length_squared() < 0.0001:
		model.free()
		return null
	match bounds.size.max_axis_index():
		Vector3.AXIS_X: model.rotation.z = PI*0.5
		Vector3.AXIS_Z: model.rotation.x = -PI*0.5
	bounds = bounds_of(model)
	var grip := Node3D.new()
	grip.name = "Relic_" + String(slot)
	model.position -= Vector3(bounds.get_center().x,bounds.position.y+0.54,bounds.get_center().z)
	grip.add_child(model)
	return grip

## Per-province landmark. Prefer the actual file on disk for editor hot reload,
## even if an older imported scene of the same name still exists.
static func frontier_landmark(entry: Dictionary) -> Node3D:
	var file := str(entry.get("file",""))
	if file != file.get_file() or file.get_extension().to_lower() != "glb":
		return null
	var model := _read_glb(_path("frontier/" + file))
	if not model:
		return null
	var root := Node3D.new()
	root.name = "Landmark_" + file.get_basename()
	root.add_child(model)
	_normalize_to_spec(model,clampf(float(entry.height),0.5,120.0),"y")
	return root

static func _read_glb(path: String) -> Node3D:
	if not path.begins_with("res://") or (OS.has_feature("editor") and FileAccess.file_exists(path)):
		return _load_unimported_glb(path)
	if ResourceLoader.exists(path):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene:
			var node := scene.instantiate() as Node3D
			if node:
				_add_texture_mipmaps(node)
			return node
	return _load_unimported_glb(path) if FileAccess.file_exists(path) else null

static func _load_unimported_glb(res_path: String) -> Node3D:
	if _invalid.has(res_path):
		return null
	if _runtime_gltf_cache.has(res_path):
		var tmpl: Node = _runtime_gltf_cache[res_path] as Node
		if tmpl != null and is_instance_valid(tmpl):
			return tmpl.duplicate() as Node3D
	var abs_path := ProjectSettings.globalize_path(res_path) if res_path.begins_with("res://") else res_path
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state)
	if err != OK:
		_invalid[res_path] = true
		push_warning("AssetDropRegistry: Failed GLTFDocument load for %s (err=%d)" % [res_path, err])
		return null
	var gen := doc.generate_scene(state) as Node3D
	if gen == null or bounds_of(gen).size.length_squared() < 0.00001:
		if gen:
			gen.free()
		_invalid[res_path] = true
		return null
	# Art drops should never switch the game camera or import a studio lighting rig.
	for child in gen.find_children("*","Camera3D",true,false) + gen.find_children("*","Light3D",true,false):
		if is_instance_valid(child):
			child.free()
	_add_texture_mipmaps(gen)
	_runtime_gltf_cache[res_path] = gen
	return gen.duplicate() as Node3D

## GLTFDocument and glTF scenes imported with embedded textures carry them
## without mipmaps, so distant surfaces shimmer and anisotropic filtering has
## nothing to sample. Rebuild each texture once with a full mip chain; later
## instances share the materials and find their textures already rebuilt.
static var _mip_rebuilt := {}  # source ImageTexture -> mipmapped ImageTexture
static var _mip_ready := {}  # textures known to carry mipmaps

static func _add_texture_mipmaps(root: Node) -> void:
	var rebuilt := _mip_rebuilt
	for node in root.find_children("*","MeshInstance3D",true,false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for index in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(index) as BaseMaterial3D
			if mat == null:
				continue
			for slot in BaseMaterial3D.TEXTURE_MAX:
				var tex := mat.get_texture(slot) as ImageTexture
				if tex == null or _mip_ready.has(tex):
					continue
				if not rebuilt.has(tex):
					rebuilt[tex] = _mipmapped(tex, slot == BaseMaterial3D.TEXTURE_NORMAL)
					_mip_ready[rebuilt[tex]] = true
				mat.set_texture(slot, rebuilt[tex])

static func _mipmapped(tex: ImageTexture, is_normal: bool) -> ImageTexture:
	var img := tex.get_image()
	if img == null or img.has_mipmaps() or img.is_compressed():
		return tex
	img.generate_mipmaps(is_normal)
	return ImageTexture.create_from_image(img)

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
	model.position = model.position*sf - Vector3(center_x,min_y,center_z)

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
