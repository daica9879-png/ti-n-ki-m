class_name ModelCatalog
extends Resource
## Base rigs, props and lazy-loaded packs used across the world.
var viet := preload("res://world/data/viet_collection.gd").new()
var decor := DecorLibrary.new()

const CLOTH_SHADER := preload("res://shaders/cloth_wind.gdshader")

const SLOT_PATHS := {
	&"beast_thanh_long": "res://assets/models/beasts/thanh_long.glb",
	&"beast_bach_ho": "res://assets/models/beasts/bach_ho.glb",
	&"beast_chu_tuoc": "res://assets/models/beasts/chu_tuoc.glb",
	&"beast_huyen_vu": "res://assets/models/beasts/huyen_vu.glb",
	&"beast_cuu_vi": "res://assets/models/beasts/cuu_vi.glb",
	&"beast_ky_lan": "res://assets/models/beasts/ky_lan.glb",
	&"beast_loi_ung": "res://assets/models/beasts/loi_ung.glb",
	&"beast_linh_loc": "res://assets/models/beasts/linh_loc.glb",
	&"beast_nham_nguu": "res://assets/models/beasts/nham_nguu.glb",
	&"beast_cot_long": "res://assets/models/beasts/cot_long.glb",
	&"beast_thao_thiet": "res://assets/models/beasts/thao_thiet.glb",
	&"beast_tien_hac": "res://assets/models/beasts/tien_hac.glb",
	&"beast_cam_ly": "res://assets/models/beasts/cam_ly.glb",
	&"player": "res://assets/models/actors/player.glb",
	&"enemy_walker": "res://assets/models/actors/enemy_walker.glb",
	# 5 High-Poly Sculpted Phi Kiếm / Tiên Khí
	&"sword_thanh_lien": "res://assets/models/xianxia/sword_thanh_lien.glb",
	&"sword_xich_viem": "res://assets/models/xianxia/sword_xich_viem.glb",
	&"sword_u_minh": "res://assets/models/xianxia/sword_u_minh.glb",
	&"sword_van_moc": "res://assets/models/xianxia/sword_van_moc.glb",
	&"sword_thien_loi": "res://assets/models/xianxia/sword_thien_loi.glb",
	# High-Poly Sculpted 3D Phi Yêu
	&"phi_yeu_body": "res://assets/models/xianxia/phi_yeu_body.glb",
	&"phi_yeu_wing_l": "res://assets/models/xianxia/phi_yeu_wing_l.glb",
	&"phi_yeu_wing_r": "res://assets/models/xianxia/phi_yeu_wing_r.glb",
	# Core Landmarks & Architecture
	&"son_mon_co_lau": "res://assets/models/xianxia/son_mon_co_lau.glb",
	&"cliff_pine": "res://assets/models/xianxia/cliff_pine_xianxia.glb",
	&"karst_spire": "res://assets/models/xianxia/karst_spire_peak.glb",
	&"arch_bridge": "res://assets/models/xianxia/stone_arch_bridge.glb",
	&"sword_stele": "res://assets/models/xianxia/sword_stele_monolith.glb",
	&"dan_lo": "res://assets/models/xianxia/alchemy_cauldron_3d.glb",
	# Cultivator Fashion
	&"xianxia_gourd": "res://assets/models/xianxia/xianxia_gourd_3d.glb",
	&"xianxia_skirt": "res://assets/models/xianxia/xianxia_robe_skirt.glb",
	&"xianxia_hair": "res://assets/models/xianxia/xianxia_long_hair.glb",
	# Multi-World Expansion Pack
	&"ancient_house": "res://assets/models/xianxia/ancient_house_courtyard.glb",
	&"hex_pavilion": "res://assets/models/xianxia/hexagonal_pavilion.glb",
	&"wooden_bridge": "res://assets/models/xianxia/wooden_footbridge.glb",
	&"stone_lantern": "res://assets/models/xianxia/stone_lantern_xianxia.glb",
	&"bamboo_cluster": "res://assets/models/xianxia/bamboo_stalk_cluster.glb",
	&"peach_tree": "res://assets/models/xianxia/peach_blossom_tree.glb",
	&"jade_lotus": "res://assets/models/xianxia/giant_jade_lotus.glb",
	&"teleport_array": "res://assets/models/xianxia/ancient_teleport_array.glb",
	&"cosmic_island": "res://assets/models/xianxia/cosmic_asteroid_island.glb",
	&"colossus_sword": "res://assets/models/xianxia/shattered_colossus_sword.glb",
	&"star_void_gate": "res://assets/models/xianxia/star_void_ring_gate.glb",
	# HH3D Overhaul Pack — Card-Canopy Trees, Signature Props & 4 Zone-Specific Enemies!
	&"peach_trunk": "res://assets/models/xianxia/peach_tree_trunk.glb",
	&"peach_canopy": "res://assets/models/xianxia/peach_tree_canopy.glb",
	&"pine_trunk": "res://assets/models/xianxia/cliff_pine_trunk.glb",
	&"pine_canopy": "res://assets/models/xianxia/cliff_pine_canopy.glb",
	&"iron_chain": "res://assets/models/xianxia/iron_chain_segment.glb",
	&"banner_pole": "res://assets/models/xianxia/sect_banner_pole.glb",
	&"lantern_string": "res://assets/models/xianxia/lantern_arch_string.glb",
	&"sampan_boat": "res://assets/models/xianxia/wooden_sampan_boat.glb",
	&"incense_brazier": "res://assets/models/xianxia/incense_brazier_3d.glb",
	&"jade_balustrade": "res://assets/models/xianxia/jade_balustrade_rail.glb",
	&"cosmic_ruin": "res://assets/models/xianxia/cosmic_palace_ruin.glb",
	&"shattered_planet": "res://assets/models/xianxia/shattered_planet_ring.glb",
	&"spirit_vein": "res://assets/models/xianxia/spirit_vein_shrine.glb",
	&"enemy_bamboo_wolf": "res://assets/models/xianxia/enemy_bamboo_wolf.glb",
	&"enemy_blood_sword": "res://assets/models/xianxia/enemy_blood_sword_spirit.glb",
	&"enemy_void_wyrm": "res://assets/models/xianxia/enemy_void_star_wyrm.glb",
	&"enemy_ancient_god": "res://assets/models/xianxia/enemy_ancient_god_colossus.glb",
	# Fused ti-n-ki-m 24-Bone High-Poly Playable Rigs, 7 Hub NPCs, Mount & Mobs!
	&"tk_kiem_ton": "res://assets/tienkiem/chars/char_kiem_ton.glb",
	&"tk_luyen_hon": "res://assets/tienkiem/chars/char_luyen_hon.glb",
	&"tk_co_than": "res://assets/tienkiem/chars/char_co_than.glb",
	&"tk_chu_tuoc": "res://assets/tienkiem/chars/char_chu_tuoc.glb",
	&"tk_tuyet_vuc": "res://assets/tienkiem/chars/char_tuyet_vuc.glb",
	&"tk_cam_che": "res://assets/tienkiem/chars/char_cam_che.glb",
	&"npc_master": "res://assets/tienkiem/chars/char_npc_master.glb",
	&"npc_blacksmith": "res://assets/tienkiem/chars/char_npc_blacksmith.glb",
	&"npc_alchemist": "res://assets/tienkiem/chars/char_npc_alchemist.glb",
	&"npc_auctioneer": "res://assets/tienkiem/chars/char_npc_auctioneer.glb",
	&"npc_banker": "res://assets/tienkiem/chars/char_npc_banker.glb",
	&"npc_stable": "res://assets/tienkiem/chars/char_npc_stable.glb",
	&"npc_merchant": "res://assets/tienkiem/chars/char_npc_merchant.glb",
	&"mount_horse": "res://assets/tienkiem/models/mount_horse.glb",
	&"market_stall": "res://assets/tienkiem/models/prop_market.glb",
	&"prop_bonfire": "res://assets/tienkiem/models/prop_bonfire.glb",
	&"prop_chest": "res://assets/tienkiem/models/prop_chest.glb",
	&"mob_fox": "res://assets/tienkiem/models/mob_fox.glb",
	&"mob_snake": "res://assets/tienkiem/models/mob_snake.glb",
	&"immortal_pagoda": "res://assets/models/xianxia/son_mon_co_lau.glb",
}

const ARCH_PBR_SLOTS := {
	&"ancient_house": "arch",
	&"hex_pavilion": "arch",
	&"son_mon_co_lau": "arch",
	&"wooden_bridge": "arch",
	&"arch_bridge": "arch",
	&"stone_lantern": "arch",
	&"jade_balustrade": "arch",
	&"sword_stele": "arch",
	&"teleport_array": "arch",
	&"banner_pole": "arch",
	&"cosmic_ruin": "cosmic",
	&"cosmic_island": "cosmic",
	&"star_void_gate": "cosmic",
	&"peach_trunk": "bark",
	&"pine_trunk": "bark",
}

var _cache: Dictionary = {}
var _multimesh_cache: Dictionary = {}

func resolve_scene(slot: StringName) -> PackedScene:
	if _cache.has(slot):
		return _cache[slot] as PackedScene
	var path: String = String(SLOT_PATHS.get(slot, ""))
	if path != "" and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is PackedScene:
			_cache[slot] = res
			return res as PackedScene
	return null

func spawn_raw(slot: StringName, scale_mul: float = 1.0) -> Node3D:
	# PRIORITY 1: User's Plug-and-Play AAA Drop-In Model (assets/aaa_drops/... .glb)!
	var aaa_drop := AssetDropRegistry.try_spawn_drop(slot, scale_mul)
	if aaa_drop != null:
		return aaa_drop

	# PRIORITY 2: Route legacy cotton-candy tree slots automatically to HH3D Card-Canopy V2 Trees!
	if slot == &"peach_tree":
		return spawn_hh3d_tree("peach", scale_mul)
	if slot == &"cliff_pine":
		return spawn_hh3d_tree("pine", scale_mul)

	var ps := resolve_scene(slot)
	if ps == null:
		return Node3D.new()
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return Node3D.new()
	ArchFormFixer.repair(inst, slot)
	if not is_equal_approx(scale_mul, 1.0):
		inst.scale = Vector3.ONE * scale_mul
	if ARCH_PBR_SLOTS.has(slot):
		PbrMaterialEnhancer.enhance_node(inst, String(ARCH_PBR_SLOTS[slot]))
	return inst

func spawn_normalized(slot: StringName, scale_mul: float = 1.0) -> Node3D:
	return spawn_raw(slot, scale_mul)

## Spawns an HH3D Xianxia Tree with bark-textured gnarled trunk + wind-swaying translucent foliage cards!
func spawn_hh3d_tree(kind: String, scale_mul: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "HH3DTree_%s" % kind
	var t_slot: StringName = &"peach_trunk" if kind == "peach" else &"pine_trunk"
	var c_slot: StringName = &"peach_canopy" if kind == "peach" else &"pine_canopy"

	var trunk := spawn_raw(t_slot, 1.0)
	root.add_child(trunk)

	var ps_c := resolve_scene(c_slot)
	if ps_c != null:
		var canopy := ps_c.instantiate() as Node3D
		var fmat := PbrMaterialEnhancer.get_foliage_material(kind)
		_apply_shader_recursive(canopy, fmat)
		root.add_child(canopy)

	if not is_equal_approx(scale_mul, 1.0):
		root.scale = Vector3.ONE * scale_mul
	return root

## Spawns a carved lacquer Sect Prayer Banner Pole with a live wind-fluttering silk cloth flag!
func spawn_sect_banner(cloth_col: Color = Color(0.76, 0.14, 0.14), scale_mul: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.add_child(spawn_raw(&"banner_pole", 1.0))

	var flag := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.15, 2.75)
	pm.subdivide_width = 6
	pm.subdivide_depth = 14
	pm.orientation = PlaneMesh.FACE_Z
	flag.mesh = pm
	flag.position = Vector3(0.76, 4.35, 0.0)
	var sm := ShaderMaterial.new()
	sm.shader = CLOTH_SHADER
	sm.set_shader_parameter("cloth_color", cloth_col)
	sm.set_shader_parameter("gold_trim", Color(0.96, 0.80, 0.34))
	flag.material_override = sm
	root.add_child(flag)

	if not is_equal_approx(scale_mul, 1.0):
		root.scale = Vector3.ONE * scale_mul
	return root

func _apply_shader_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_shader_recursive(c, mat)

## Extracts all MeshInstance3D surfaces from a GLB into a single cached multi-surface ArrayMesh
## suitable for GPU-instanced MultiMeshInstance3D (e.g., 600+ Bamboo Clusters, 240+ Ancient Swords!).
func extract_multimesh_array(slot: StringName) -> ArrayMesh:
	if _multimesh_cache.has(slot):
		return _multimesh_cache[slot] as ArrayMesh
	var ps := resolve_scene(slot)
	if ps == null:
		return null
	var root := ps.instantiate() as Node3D
	if root == null:
		return null
	ArchFormFixer.repair(root, slot)
	if ARCH_PBR_SLOTS.has(slot):
		PbrMaterialEnhancer.enhance_node(root, String(ARCH_PBR_SLOTS[slot]))

	var combined := ArrayMesh.new()
	_append_node_meshes(root, Transform3D.IDENTITY, combined)
	root.free()

	if combined.get_surface_count() > 0:
		if slot == &"bamboo_cluster":
			for surface in combined.get_surface_count():
				combined.surface_set_material(surface, PbrMaterialEnhancer.get_foliage_material("bamboo"))
		_multimesh_cache[slot] = combined
		return combined
	return null

func _append_node_meshes(node: Node, parent_xf: Transform3D, out_mesh: ArrayMesh) -> void:
	var local_xf := parent_xf
	if node is Node3D:
		local_xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var sc := mi.mesh.get_surface_count()
			for si in range(sc):
				var arrays := mi.mesh.surface_get_arrays(si)
				if arrays.is_empty():
					continue
				if local_xf != Transform3D.IDENTITY:
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var tverts := PackedVector3Array()
					tverts.resize(verts.size())
					for vi in range(verts.size()):
						tverts[vi] = local_xf * verts[vi]
					arrays[Mesh.ARRAY_VERTEX] = tverts
					if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
						var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
						var nbasis := local_xf.basis.inverse().transposed()
						var tnorms := PackedVector3Array()
						tnorms.resize(norms.size())
						for ni in range(norms.size()):
							tnorms[ni] = (nbasis * norms[ni]).normalized()
						arrays[Mesh.ARRAY_NORMAL] = tnorms
				var surf_idx := out_mesh.get_surface_count()
				out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				var mat := mi.get_active_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat != null:
					out_mesh.surface_set_material(surf_idx, mat)
	for c in node.get_children():
		_append_node_meshes(c, local_xf, out_mesh)

func hot_reload_aaa_drops() -> int:
	_cache.clear()
	_multimesh_cache.clear()
	AssetDropRegistry.clear_cache()
	return AssetDropRegistry.get_active_drop_count()

static func sect_rig_slot(sect_id: String) -> StringName:
	match sect_id:
		"cuu_tieu_chuong_dien": return &"tk_chu_tuoc"
		"u_minh_don_tong": return &"tk_luyen_hon"
		"van_moc_dan_coc": return &"tk_tuyet_vuc"
		"thien_loi_chien_vien": return &"tk_cam_che"
		"co_than_nhat_mach": return &"tk_co_than"
		_: return &"tk_kiem_ton"

static func weapon_slot_for_sect(sect_id: String) -> StringName:
	match sect_id:
		"cuu_tieu_chuong_dien": return &"sword_xich_viem"
		"u_minh_don_tong": return &"sword_u_minh"
		"van_moc_dan_coc": return &"sword_van_moc"
		"thien_loi_chien_vien": return &"sword_thien_loi"
		"co_than_nhat_mach": return &"sword_xich_viem"
		_: return &"sword_thanh_lien"

func mythical(id: String,span: float) -> MythicRig:
	var rig := MythicRig.new()
	rig.setup(spawn_raw(StringName("beast_"+id)),id,span)
	return rig
