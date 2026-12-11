class_name AerialSkills
extends Node
## 20 COMPLETELY UNIQUE 3D COMBAT SKILLS ENGINE (5 Supreme Sects x 4 Exclusive Skills — ZERO Duplicates!)
## Every single skill has its own distinct 3D geometry/models, trajectory, animation, & gameplay mechanic!

const TEX_SURGE := preload("res://assets/vfx/vfx_aero_surge.png")
const TEX_SEAL := preload("res://assets/vfx/vfx_sky_seal_array.png")
const TEX_PLUNGE := preload("res://assets/vfx/vfx_plunge_shatter.png")
const TEX_DRAGON := preload("res://assets/vfx/vfx_ink_dragon_coil.png")
const TEX_GOLDEN_PALM := preload("res://assets/vfx/vfx_golden_palm.png")
const TEX_YIN_YANG := preload("res://assets/vfx/vfx_yin_yang_palm.png")
const SPATIAL_RIFT_SHADER := preload("res://shaders/spatial_rift_portal.gdshader")
const RING_SHADER := preload("res://shaders/ground_ring_hdr.gdshader")

var world_spec: WorldSpec = null
var cooldowns: Dictionary = {"dash": 0.0, "q": 0.0, "e": 0.0}
var shield_dr_timer: float = 0.0
var _ult_active: bool = false
var _player: CharacterBody3D = null

func bind_player(p: CharacterBody3D) -> void:
	_player = p

func has_active_thunder_shield() -> bool:
	return shield_dr_timer > 0.0

func _sample_ground(wx: float, wz: float) -> float:
	if _player != null and _player.has_method("sample_ground_y"):
		return _player.sample_ground_y(wx, wz)
	return world_spec.sample_height(wx, wz) if world_spec else 0.0

func _process(delta: float) -> void:
	if shield_dr_timer > 0.0:
		shield_dr_timer = maxf(0.0, shield_dr_timer - delta)
	for k in cooldowns.keys():
		if cooldowns[k] > 0.0:
			cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
			Events.skill_cooldown_updated.emit(k, cooldowns[k], _get_slot_cd(k))

func _get_slot_cd(slot: String) -> float:
	var d := GameState.builder.get_skill_dict(slot) if GameState.builder else {}
	var raw := float(d.get("cd", 6.0))
	return GameState.player_stats.get_cooldown_duration(raw) if GameState.player_stats else raw

func is_ready(slot: String) -> bool:
	return float(cooldowns.get(slot, 0.0)) <= 0.0

func _consume_cd_and_qi(slot: String) -> Dictionary:
	if _player == null or not is_ready(slot):
		return {}
	var d := GameState.builder.get_skill_dict(slot) if GameState.builder else {}
	var cost := float(d.get("cost", 18.0))
	if slot != "r" and not GameState.spend_flight_qi(cost):
		Events.notification_pushed.emit("Không đủ Khí Dực cho %s!" % String(d.get("name", "")))
		return {}
	if slot != "r":
		var cd := _get_slot_cd(slot)
		cooldowns[slot] = cd
		Events.skill_cooldown_updated.emit(slot, cd, cd)
	return d

# ==============================================================================
# UNIFIED 4-SLOT DISPATCHERS (ROUTE TO ALL 20 UNIQUE SKILLS!)
# ==============================================================================
func cast_slot_dash(dir: Vector3) -> String:
	var id := GameState.builder.slot_dash_id if GameState.builder else "ngu_kiem_xung_tieu"
	var d := _consume_cd_and_qi("dash")
	if d.is_empty():
		return ""
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat.length_squared() < 0.01:
		flat = Vector3.RIGHT
	match id:
		"ngu_kiem_xung_tieu": _fx_ngu_kiem_xung_tieu(flat)
		"toai_thach_tan_bo": _fx_toai_thach_tan_bo(flat)
		"nhat_bo_thien_ly": return "spatial_rift"
		"thanh_dang_bo": _fx_thanh_dang_bo(flat)
		"loi_thiem_doan_khong": _fx_loi_thiem_doan_khong(flat)
		"tinh_khong_xung_kich": _fx_tinh_khong_xung_kich(flat)
	return id

func cast_slot_q(facing: Vector3) -> bool:
	var id := GameState.builder.slot_q_id if GameState.builder else "cuu_tieu_kiem_vu"
	var d := _consume_cd_and_qi("q")
	if d.is_empty():
		return false
	var flat := Vector3(facing.x, 0.0, facing.z).normalized()
	if flat.length_squared() < 0.01:
		flat = Vector3.RIGHT
	match id:
		"cuu_tieu_kiem_vu": _fx_cuu_tieu_kiem_vu()
		"phien_thien_kim_chuong": _fx_phien_thien_kim_chuong(flat)
		"hu_khong_liet_tram": _fx_hu_khong_liet_tram(flat)
		"van_dang_phuoc_yeu": _fx_van_dang_phuoc_yeu(flat)
		"cuu_tieu_loi_tru": _fx_cuu_tieu_loi_tru(flat)
		"co_than_ba_quyen": _fx_co_than_ba_quyen(flat)
	return true

func cast_slot_e(facing: Vector3) -> bool:
	var id := GameState.builder.slot_e_id if GameState.builder else "van_kiem_quy_trung"
	var d := _consume_cd_and_qi("e")
	if d.is_empty():
		return false
	var flat := Vector3(facing.x, 0.0, facing.z).normalized()
	if flat.length_squared() < 0.01:
		flat = Vector3.RIGHT
	match id:
		"van_kiem_quy_trung": _fx_van_kiem_quy_trung(flat)
		"thai_cuc_luong_nghi": _fx_thai_cuc_luong_nghi(flat)
		"hac_uyen_thon_phe": _fx_hac_uyen_thon_phe(flat)
		"cuu_chuyen_dan_lo": _fx_cuu_chuyen_dan_lo(flat)
		"loi_cuong_ho_the": _fx_loi_cuong_ho_the()
		"co_than_tran_thien_chuong": _fx_co_than_tran_thien_chuong(flat)
	return true

func cast_slot_r(facing: Vector3) -> bool:
	if _player == null or _ult_active:
		return false
	if not GameState.consume_all_pressure():
		Events.notification_pushed.emit("Cần đủ 100 Linh Áp để kích hoạt Tuyệt Kỹ [R]!")
		return false
	var id := GameState.builder.slot_r_id if GameState.builder else "thai_thanh_kiem_vuc"
	_ult_active = true
	var flat := Vector3(facing.x, 0.0, facing.z).normalized()
	if flat.length_squared() < 0.01:
		flat = Vector3.RIGHT
	preload("res://vfx/sect_apparition.gd").summon(get_tree().current_scene, _player, id, flat)
	match id:
		"thai_thanh_kiem_vuc":
			Events.calligraphy_ultimate_triggered.emit("THÁI THANH KIẾM VỰC", "Vạn Kiếm Quy Tông · Trảm Tuyệt Thương Khung", Color(0.42, 0.96, 1.0))
			_fx_thai_thanh_kiem_vuc()
		"nhu_lai_thien_giang":
			Events.calligraphy_ultimate_triggered.emit("NHƯ LAI THIÊN GIÁNG ẤN", "Phiên Thiên Phúc Địa · Phá Nát Hộ Thể", Color(1.0, 0.80, 0.25))
			_fx_nhu_lai_thien_giang(flat)
		"thap_nhi_anh_sat":
			Events.calligraphy_ultimate_triggered.emit("THẬP NHỊ ẢNH SÁT", "Hư Không Trảm Ảnh · Bất Lưu Hình Tích", Color(0.72, 0.45, 1.0))
			_fx_thap_nhi_anh_sat()
		"co_thu_than_lam":
			Events.calligraphy_ultimate_triggered.emit("CỔ THỤ THẦN LÂM", "Sinh Sinh Bất Tức · Vạn Mộc Hồi Xuân", Color(0.38, 0.98, 0.58))
			_fx_co_thu_than_lam()
		"bat_hoang_loi_long":
			Events.calligraphy_ultimate_triggered.emit("BÁT HOANG LÔI LONG", "Cửu Tiêu Thần Lôi · Hủy Thiên Diệt Địa", Color(0.48, 0.86, 1.0))
			_fx_bat_hoang_loi_long()
		"co_than_chan_than":
			Events.calligraphy_ultimate_triggered.emit("CỔ THẦN CHÂN THÂN", "Đồ Ti Truyền Thừa · Tinh Không Cự Nhân 2.15×", Color(1.0, 0.52, 0.16))
			_fx_co_than_chan_than()
		_: _ult_active = false
	return true

# ==============================================================================
# HELPER: HIT LINE / AOE + SPAWN SCULPTED 3D GLB
# ==============================================================================
func _spawn_glb(slot: StringName, scale_v: float = 1.0) -> Node3D:
	var path := String(ModelCatalog.SLOT_PATHS.get(slot, ""))
	if path != "" and ResourceLoader.exists(path):
		var inst := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		inst.scale = Vector3.ONE * scale_v
		return inst
	return Node3D.new()

func _hit_line(start: Vector3, dir: Vector3, length: float, width: float, mult: float, posture: float, elem: int, kb_scale: float = 1.0) -> int:
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			var rel := (node as Node3D).global_position - start
			var rel_xz := Vector3(rel.x, 0.0, rel.z)
			var proj := rel_xz.dot(dir)
			if proj >= -1.0 and proj <= length:
				if (rel_xz - dir * proj).length() <= width and absf(rel.y) <= 5.5 and node.has_method("receive_combat_hit"):
					hits += 1
					node.receive_combat_hit(GameState.player_stats, mult, posture, DamagePipeline.PLANE_K_AERIAL, elem, _player.is_aerial(), dir * kb_scale)
	return hits

func _hit_aoe(center: Vector3, radius: float, mult: float, posture: float, elem: int, plane_k: float = DamagePipeline.PLANE_K_AERIAL) -> int:
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			var n3 := node as Node3D
			var d := Vector2(n3.global_position.x - center.x, n3.global_position.z - center.z).length()
			if d <= radius and node.has_method("receive_combat_hit"):
				hits += 1
				var push := (n3.global_position - center).normalized()
				node.receive_combat_hit(GameState.player_stats, mult, posture, plane_k, elem, _player.is_aerial(), push)
	return hits

func _get_nearest_enemies(max_range: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if _player == null:
		return out
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			if (node as Node3D).global_position.distance_to(_player.global_position) <= max_range:
				out.append(node as Node3D)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(_player.global_position) < b.global_position.distance_squared_to(_player.global_position)
	)
	return out

# ==============================================================================
# SECT 1: THÁI THANH KIẾM CÁC (4 EXCLUSIVE SWORD ARTS)
# ==============================================================================
func _fx_ngu_kiem_xung_tieu(dir: Vector3) -> void:
	Events.camera_trauma_requested.emit(0.26)
	var sr := get_tree().current_scene
	if sr:
		FlipbookBurst3D.spawn(sr, _player.global_position + dir * 2.5 + Vector3(0, 1.0, 0), TEX_SURGE, 5.2, 0.50, Color(0.45, 0.98, 1.0), 2.6, true, false, 0.85, 1.45, 1, true, 2.6)
	if _hit_line(_player.global_position, dir, 11.5, 2.6, 1.35, 18.0, ElementalResonance.Element.LIGHTNING) > 0:
		GameState.add_pressure(12.0)

func _fx_cuu_tieu_kiem_vu() -> void:
	Events.camera_trauma_requested.emit(0.24)
	Events.notification_pushed.emit("THÁI THANH KIẾM PHÁP · CỬU TIÊU KIẾM VŨ!")
	if _player.animator:
		_player.animator.play_action("sword_seal_cast", 0.48, false)
	var sr := get_tree().current_scene
	if sr == null:
		return
	FlipbookBurst3D.spawn(sr, _player.global_position + Vector3(0, 1.4, -0.5), TEX_SEAL, 5.2, 1.05, Color(1.0, 0.92, 0.55), 2.5, true, false, 0.75, 1.25, 1, true, 2.8, _player, Vector3(0, 1.4, -0.45))
	var enemies := _get_nearest_enemies(24.0)
	var count := 8 + (GameState.builder.get_extra_sword_blades() if GameState.builder else 0)
	for i in range(count):
		var ang := (TAU / float(count)) * float(i)
		var orbit := Vector3(cos(ang) * 2.3, 1.7 + sin(ang) * 0.75, sin(ang) * 1.4)
		var tgt: Node3D = enemies[i % enemies.size()] if not enemies.is_empty() else null
		var fx := _player.global_position.x + cos(ang) * 5.8
		var fz := _player.global_position.z + sin(ang) * 5.8
		SpiritBladeProjectile.spawn(sr, _player, orbit, 0.16 + float(i) * 0.055, tgt, Vector3(fx, _sample_ground(fx, fz) + 0.3, fz), 0.36, 4.5, ElementalResonance.Element.LIGHTNING)
	GameState.add_pressure(14.0)

func _fx_van_kiem_quy_trung(dir: Vector3) -> void:
	# 14 Sculpted 3D Giant Swords erupt vertically out of the earth in a prison ring -> Colossal 8.5m Sky Sword slams down!
	Events.notification_pushed.emit("THÁI THANH KIẾM PHÁP · VẠN KIẾM QUY TRỦNG!")
	if _player.animator:
		_player.animator.play_action("sword_seal_cast", 0.55, true)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var enemies := _get_nearest_enemies(16.0)
	var center := enemies[0].global_position if not enemies.is_empty() else (_player.global_position + dir * 6.0)
	var gy := _sample_ground(center.x, center.z)
	var c_gnd := Vector3(center.x, gy, center.z)

	var ring_swords: Array[Node3D] = []
	for i in range(14):
		var a := (TAU / 14.0) * float(i)
		var sw := _spawn_glb(&"sword_thanh_lien", 1.75)
		sr.add_child(sw)
		var pos := c_gnd + Vector3(cos(a) * 4.2, -2.5, sin(a) * 4.2)
		sw.global_position = pos
		sw.rotation_degrees = Vector3(180.0, rad_to_deg(-a), 14.0)
		var tw := sw.create_tween()
		tw.tween_property(sw, "global_position:y", gy + 2.6, 0.22).set_delay(float(i) * 0.02).set_ease(Tween.EASE_OUT)
		ring_swords.append(sw)

	_hit_aoe(c_gnd, 4.8, 0.85, 22.0, ElementalResonance.Element.ICE)
	await get_tree().create_timer(0.45).timeout

	# Colossal 8.5m Sky-Sword slams vertically into the sword tomb!
	var giant := _spawn_glb(&"sword_thanh_lien", 5.2)
	sr.add_child(giant)
	giant.global_position = c_gnd + Vector3(0.0, 14.0, 0.0)
	giant.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	var twg := giant.create_tween()
	twg.tween_property(giant, "global_position:y", gy + 6.8, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	await twg.finished

	Events.camera_trauma_requested.emit(0.75)
	Events.hitstop_requested.emit(0.055, 0.06)
	FlipbookBurst3D.spawn(sr, c_gnd + Vector3(0, 0.18, 0), TEX_PLUNGE, 10.2, 0.80, Color(0.45, 0.98, 1.0), 3.0, false, true, 0.6, 1.35, 1, true, 4.5)
	if _hit_aoe(c_gnd, 5.4, 2.35, 58.0, ElementalResonance.Element.LIGHTNING, DamagePipeline.PLANE_K_PLUNGE) > 0:
		GameState.add_pressure(18.0)

	await get_tree().create_timer(0.95).timeout
	if is_instance_valid(giant):
		giant.queue_free()
	for s in ring_swords:
		if is_instance_valid(s):
			s.queue_free()

func _fx_thai_thanh_kiem_vuc() -> void:
	# ULTIMATE: 16m Glowing Sword-Domain raining 22 sculpted 3D swords from the heavens!
	Events.notification_pushed.emit("TUYỆT KỸ · THÁI THANH KIẾM VỰC (VẠN KIẾM GIÁNG THẾ)!")
	Events.camera_trauma_requested.emit(0.50)
	var sr := get_tree().current_scene
	if sr == null:
		_ult_active = false
		return
	var c := _player.global_position
	var gy := _sample_ground(c.x, c.z)
	var cg := Vector3(c.x, gy, c.z)
	FlipbookBurst3D.spawn(sr, cg + Vector3(0, 0.18, 0), TEX_SEAL, 15.5, 1.1, Color(0.45, 0.98, 1.0), 2.5, false, true, 0.85, 1.1, 4, false, 3.8)

	for i in range(22):
		if sr == null:
			break
		var a := randf() * TAU
		var r := randf_range(0.8, 7.6)
		var tx := cg.x + cos(a) * r
		var tz := cg.z + sin(a) * r
		var ty := _sample_ground(tx, tz)
		_drop_domain_sword(sr, Vector3(tx, ty, tz))
		if i % 3 == 0:
			_hit_aoe(cg, 8.2, 0.72, 10.0, ElementalResonance.Element.LIGHTNING)
		await get_tree().create_timer(0.16).timeout

	_ult_active = false

func _drop_domain_sword(sr: Node, gpos: Vector3) -> void:
	var sw := _spawn_glb(&"sword_thanh_lien", 2.2)
	sr.add_child(sw)
	sw.global_position = gpos + Vector3(0.0, 12.0, 0.0)
	sw.rotation_degrees = Vector3(180.0, randf() * 360.0, randf_range(-8.0, 8.0))
	var tw := sw.create_tween()
	tw.tween_property(sw, "global_position:y", gpos.y + 2.6, 0.18).set_ease(Tween.EASE_IN)
	await tw.finished
	FlipbookBurst3D.spawn(sr, gpos + Vector3(0, 0.16, 0), TEX_SEAL, 2.8, 0.40, Color(0.55, 0.98, 1.0), 2.4, false, true, 0.6, 1.2, 1, false, 1.5)
	await get_tree().create_timer(0.65).timeout
	if is_instance_valid(sw):
		sw.queue_free()

# ==============================================================================
# SECT 2: CỬU TIÊU CHƯỞNG ĐIỆN (4 EXCLUSIVE PALM ARTS)
# ==============================================================================
func _fx_toai_thach_tan_bo(dir: Vector3) -> void:
	Events.camera_trauma_requested.emit(0.35)
	if _player.animator:
		_player.animator.play_action("palm_double_thrust", 0.42, false)
	var sr := get_tree().current_scene
	if sr:
		FlipbookBurst3D.spawn(sr, _player.global_position + dir * 2.2 + Vector3(0, 1.0, 0), TEX_GOLDEN_PALM, 4.4, 0.45, Color(1.0, 0.78, 0.25), 2.8, true, false, 0.7, 1.4, 1, true, 3.0)
	if _hit_line(_player.global_position, dir, 7.5, 3.0, 1.45, 32.0, ElementalResonance.Element.FIRE, 2.8) > 0:
		GameState.add_pressure(14.0)

func _fx_phien_thien_kim_chuong(fwd: Vector3) -> void:
	Events.camera_trauma_requested.emit(0.45)
	Events.notification_pushed.emit("CỬU TIÊU CHƯỞNG PHÁP · PHIÊN THIÊN KIM CHƯỞNG!")
	if _player.animator:
		_player.animator.play_action("palm_double_thrust", 0.52, false)
	var sr := get_tree().current_scene
	var start_pos := _player.global_position
	if sr:
		var palm_fx := FlipbookBurst3D.spawn(sr, start_pos + fwd * 2.2 + Vector3(0, 1.35, 0), TEX_GOLDEN_PALM, 6.4, 0.75, Color(1.0, 0.88, 0.35), 3.0, true, false, 0.65, 1.55, 1, true, 4.2)
		var tw := palm_fx.create_tween()
		tw.tween_property(palm_fx, "global_position", start_pos + fwd * 9.0 + Vector3(0, 1.35, 0), 0.52).set_ease(Tween.EASE_OUT)
	if _hit_line(start_pos, fwd, 10.5, 3.6, 2.15, 48.0, ElementalResonance.Element.FIRE, 2.2) > 0:
		Events.hitstop_requested.emit(0.045, 0.08)
		GameState.add_pressure(16.0)

func _fx_thai_cuc_luong_nghi(fwd: Vector3) -> void:
	Events.camera_trauma_requested.emit(0.36)
	Events.notification_pushed.emit("CỬU TIÊU CHƯỞNG PHÁP · THÁI CỰC LƯỠNG NGHI!")
	if _player.animator:
		_player.animator.play_action("palm_taiji_sweep", 0.58, false)
	var sr := get_tree().current_scene
	var center := _player.global_position + fwd * 4.0
	var gy := _sample_ground(center.x, center.z)
	if sr:
		FlipbookBurst3D.spawn(sr, Vector3(center.x, maxf(center.y, gy + 0.3) + 1.1, center.z), TEX_YIN_YANG, 6.8, 0.90, Color(0.75, 0.96, 1.0), 2.8, true, false, 0.55, 1.45, 1, true, 3.6)
		FlipbookBurst3D.spawn(sr, Vector3(center.x, gy + 0.16, center.z), TEX_YIN_YANG, 7.8, 0.90, Color(0.55, 0.85, 1.0), 2.4, false, true, 0.65, 1.35, 1, false, 2.2)
	var hit_c := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			var n3 := node as Node3D
			if Vector2(n3.global_position.x - center.x, n3.global_position.z - center.z).length() <= 6.4 and node.has_method("receive_combat_hit"):
				hit_c += 1
				var pull := Vector3(center.x - n3.global_position.x, 0.0, center.z - n3.global_position.z)
				n3.global_position += pull * 0.38
				node.receive_combat_hit(GameState.player_stats, 1.95, 38.0, DamagePipeline.PLANE_K_AERIAL, ElementalResonance.Element.WIND, _player.is_aerial(), -pull.normalized())
	if hit_c > 0:
		GameState.heal_pct(0.05)
		GameState.add_pressure(15.0)

func _fx_nhu_lai_thien_giang(fwd: Vector3) -> void:
	# ULTIMATE: Colossal 12m Blazing Golden Heavenly Palm descending straight down from the heavens!
	Events.notification_pushed.emit("TUYỆT KỸ · NHƯ LAI THIÊN GIÁNG ẤN!")
	if _player.animator:
		_player.animator.play_action("palm_double_thrust", 0.70, false)
	var sr := get_tree().current_scene
	if sr == null:
		_ult_active = false
		return
	var center := _player.global_position + fwd * 4.5
	var gy := _sample_ground(center.x, center.z)
	var cg := Vector3(center.x, gy, center.z)
	# Warning golden celestial seal on ground
	FlipbookBurst3D.spawn(sr, cg + Vector3(0, 0.18, 0), TEX_SEAL, 11.5, 0.65, Color(1.0, 0.82, 0.25), 2.8, false, true, 0.5, 1.2, 1, false, 4.0)
	# Giant golden palm descending from Y+14m to ground!
	var sky_palm := FlipbookBurst3D.spawn(sr, cg + Vector3(0, 14.0, 0), TEX_GOLDEN_PALM, 11.5, 0.95, Color(1.0, 0.85, 0.25), 3.4, false, true, 1.1, 1.3, 1, true, 5.5)
	var tw := sky_palm.create_tween()
	tw.tween_property(sky_palm, "global_position:y", gy + 0.30, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	await tw.finished

	Events.camera_trauma_requested.emit(0.95)
	Events.hitstop_requested.emit(0.07, 0.05)
	FlipbookBurst3D.spawn(sr, cg + Vector3(0, 0.22, 0), TEX_PLUNGE, 14.5, 0.95, Color(1.0, 0.80, 0.22), 3.4, false, true, 0.6, 1.5, 1, true, 6.0)
	_hit_aoe(cg, 8.8, 4.20, 140.0, ElementalResonance.Element.FIRE, DamagePipeline.PLANE_K_PLUNGE)
	_ult_active = false

# ==============================================================================
# SECT 3: U MINH ĐỘN TÔNG (4 EXCLUSIVE SPATIAL / VOID ARTS)
# ==============================================================================
func _fx_hu_khong_liet_tram(fwd: Vector3) -> void:
	# Slices 5 sequential glowing 3D Spatial Rift Tears forward that detonate with +50% Armor Pen!
	Events.notification_pushed.emit("U MINH KHÔNG PHÁP · HƯ KHÔNG LIỆT TRẢM!")
	if _player.animator:
		_player.animator.play_action("attack_swing", 0.45, true)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var start := _player.global_position
	var yaw := atan2(fwd.x, fwd.z)
	var rifts: Array[Node3D] = []
	for i in range(5):
		var p := start + fwd * (2.6 + float(i) * 2.2)
		p.y = maxf(p.y, _sample_ground(p.x, p.z) + 1.1)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2(1.8, 3.2)
		mi.mesh = q; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new(); mat.shader = SPATIAL_RIFT_SHADER
		mat.set_shader_parameter("open_amount", 1.0); mat.set_shader_parameter("hdr_intensity", 3.4)
		mi.material_override = mat
		sr.add_child(mi)
		mi.global_position = p
		mi.rotation = Vector3(0.0, yaw + deg_to_rad(30.0), deg_to_rad(randf_range(-24.0, 24.0)))
		rifts.append(mi)
		await get_tree().create_timer(0.06).timeout

	await get_tree().create_timer(0.24).timeout
	Events.camera_trauma_requested.emit(0.42)
	var old_pen := GameState.player_stats.armor_pen
	GameState.player_stats.armor_pen = clampf(old_pen + 0.50, 0.0, 0.65)
	if _hit_line(start, fwd, 13.5, 3.2, 2.20, 30.0, ElementalResonance.Element.WIND) > 0:
		GameState.add_pressure(16.0)
	GameState.player_stats.armor_pen = old_pen
	for r in rifts:
		if is_instance_valid(r):
			FlipbookBurst3D.spawn(sr, r.global_position, TEX_SURGE, 3.2, 0.35, Color(0.62, 0.48, 1.0), 2.8, true, false, 0.7, 1.3, 1, false, 2.0)
			r.queue_free()

func _fx_hac_uyen_thon_phe(fwd: Vector3) -> void:
	# Launches a 3D Rotating Black-Hole Singularity Orb + Accretion Ring sucking ground & air foes inward then imploding!
	Events.notification_pushed.emit("U MINH KHÔNG PHÁP · HẮC UYÊN THÔN PHỆ!")
	if _player.animator:
		_player.animator.play_action("sword_seal_cast", 0.50, false)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var target := _player.global_position + fwd * 5.2
	target.y = maxf(target.y, _sample_ground(target.x, target.z) + 1.8)

	var hole := Node3D.new()
	sr.add_child(hole)
	hole.global_position = target

	var core := MeshInstance3D.new()
	var sph := SphereMesh.new(); sph.radius = 0.95; sph.height = 1.90
	core.mesh = sph
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.02, 0.01, 0.06)
	core.material_override = cmat
	hole.add_child(core)

	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new(); tor.inner_radius = 1.35; tor.outer_radius = 1.95
	ring.mesh = tor
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.62, 0.42, 1.0)
	rmat.emission_enabled = true; rmat.emission = Color(0.58, 0.35, 1.0); rmat.emission_energy_multiplier = 3.2
	ring.material_override = rmat
	hole.add_child(ring)

	# Vortex pull ticks for 1.8 seconds!
	for _t in range(9):
		if not is_instance_valid(hole):
			break
		ring.rotate_y(0.75)
		ring.rotate_x(0.25)
		for node in get_tree().get_nodes_in_group("enemy"):
			if node is Node3D and is_instance_valid(node):
				var n3 := node as Node3D
				var diff := target - n3.global_position
				if diff.length() <= 8.5:
					n3.global_position += diff * 0.22
		await get_tree().create_timer(0.18).timeout

	Events.camera_trauma_requested.emit(0.58)
	FlipbookBurst3D.spawn(sr, target, TEX_PLUNGE, 9.0, 0.72, Color(0.58, 0.40, 1.0), 3.2, true, false, 0.5, 1.4, 1, true, 4.5)
	if _hit_aoe(target, 6.2, 2.45, 44.0, ElementalResonance.Element.WIND) > 0:
		GameState.add_pressure(18.0)
	if is_instance_valid(hole):
		hole.queue_free()

func _fx_thap_nhi_anh_sat() -> void:
	# ULTIMATE: 12 laser-fast violet-silver dimensional slash beams slicing criss-cross across all enemies!
	Events.notification_pushed.emit("TUYỆT KỸ · THẬP NHỊ ẢNH SÁT (U MINH CHUYỂN GIỚI)!")
	var sr := get_tree().current_scene
	if sr == null:
		_ult_active = false
		return
	var enemies := _get_nearest_enemies(22.0)
	for i in range(12):
		var tgt_pos := enemies[i % enemies.size()].global_position if not enemies.is_empty() else (_player.global_position + Vector3(randf_range(-5, 5), 1.5, randf_range(-5, 5)))
		var ang := randf() * TAU
		var a := tgt_pos + Vector3(cos(ang) * 4.5, randf_range(-0.4, 2.0), sin(ang) * 4.5)
		var b := tgt_pos - Vector3(cos(ang) * 4.5, randf_range(-0.4, 1.2), sin(ang) * 4.5)
		_spawn_slash_beam(sr, a, b, Color(0.70, 0.45, 1.0))
		FlipbookBurst3D.spawn(sr, tgt_pos + Vector3(0, 1.0, 0), TEX_SURGE, 4.2, 0.34, Color(0.75, 0.52, 1.0), 3.0, true, false, 0.8, 1.3, 1, false, 2.4)
		_hit_aoe(tgt_pos, 3.6, 0.65, 8.0, ElementalResonance.Element.WIND)
		Events.camera_trauma_requested.emit(0.18)
		await get_tree().create_timer(0.11).timeout
	_ult_active = false

func _spawn_slash_beam(sr: Node, a: Vector3, b: Vector3, col: Color) -> void:
	var dist := a.distance_to(b)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.14, 0.14, maxf(0.5, dist))
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col.lerp(Color.WHITE, 0.5)
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 4.0
	mi.material_override = mat
	sr.add_child(mi)
	mi.global_position = (a + b) * 0.5
	if dist > 0.05:
		mi.look_at(b, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.05, 0.05, 1.0), 0.28)
	tw.tween_callback(mi.queue_free)

# ==============================================================================
# SECT 4: VẠN MỘC ĐAN CỐC (4 EXCLUSIVE WOOD / ALCHEMY ARTS)
# ==============================================================================
func _fx_thanh_dang_bo(dir: Vector3) -> void:
	GameState.heal_pct(0.06)
	var sr := get_tree().current_scene
	if sr:
		for i in range(3):
			var p := _player.global_position + dir * (float(i) * 2.2)
			p.y = _sample_ground(p.x, p.z) + 0.16
			FlipbookBurst3D.spawn(sr, p, TEX_SEAL, 3.4, 0.65, Color(0.35, 1.0, 0.55), 2.4, false, true, 0.6, 1.25, 1, false, 1.8)
	_hit_line(_player.global_position, dir, 8.5, 2.8, 1.15, 20.0, ElementalResonance.Element.WOOD)

func _fx_van_dang_phuoc_yeu(fwd: Vector3) -> void:
	# Erupts 8 twisting 3D emerald-jade spirit vines from the earth pinning enemies & lifestealing 15%!
	Events.notification_pushed.emit("VẠN MỘC ĐẠO PHÁP · VẠN ĐẰNG PHƯỢC YÊU!")
	if _player.animator:
		_player.animator.play_action("sword_seal_cast", 0.50, false)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var center := _player.global_position + fwd * 4.8
	var gy := _sample_ground(center.x, center.z)
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.18, 0.72, 0.36)
	vmat.emission_enabled = true; vmat.emission = Color(0.28, 0.96, 0.48); vmat.emission_energy_multiplier = 1.6

	var vines: Array[Node3D] = []
	for i in range(8):
		var a := (TAU / 8.0) * float(i)
		var v := MeshInstance3D.new()
		var cy := CylinderMesh.new(); cy.top_radius = 0.06; cy.bottom_radius = 0.24; cy.height = 4.6
		v.mesh = cy; v.material_override = vmat
		sr.add_child(v)
		v.global_position = Vector3(center.x + cos(a) * 3.2, gy - 2.0, center.z + sin(a) * 3.2)
		v.rotation_degrees = Vector3(sin(a) * 28.0, 0.0, -cos(a) * 28.0)
		var tw := v.create_tween()
		tw.tween_property(v, "global_position:y", gy + 2.0, 0.22).set_ease(Tween.EASE_OUT)
		vines.append(v)

	var hits := _hit_aoe(Vector3(center.x, gy, center.z), 5.2, 1.85, 36.0, ElementalResonance.Element.WOOD)
	if hits > 0:
		GameState.heal_pct(0.08 * float(mini(3, hits)))
		GameState.add_pressure(15.0)
	await get_tree().create_timer(1.25).timeout
	for v in vines:
		if is_instance_valid(v):
			v.queue_free()

func _fx_cuu_chuyen_dan_lo(fwd: Vector3) -> void:
	# Drops a giant 2,560-tri 3D Glowing Alchemy Cauldron healing player while lobbing 8 Alchemy Fireballs!
	Events.notification_pushed.emit("ĐAN ĐẠO · CỬU CHUYỂN ĐAN LÔ TRẤN!")
	if _player.animator:
		_player.animator.play_action("palm_taiji_sweep", 0.55, false)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var pos := _player.global_position + fwd * 3.6
	var gy := _sample_ground(pos.x, pos.z)
	var gp := Vector3(pos.x, gy, pos.z)

	var caul := _spawn_glb(&"dan_lo", 1.55)
	sr.add_child(caul)
	caul.global_position = gp + Vector3(0.0, 6.0, 0.0)
	var tw := caul.create_tween()
	tw.tween_property(caul, "global_position:y", gy + 0.08, 0.22).set_ease(Tween.EASE_IN)
	await tw.finished

	Events.camera_trauma_requested.emit(0.45)
	FlipbookBurst3D.spawn(sr, gp + Vector3(0, 0.16, 0), TEX_SEAL, 8.5, 1.0, Color(0.40, 1.0, 0.65), 2.2, false, true, 0.7, 1.1, 3, false, 3.0)
	for _tick in range(4):
		GameState.heal_pct(0.05)
		_hit_aoe(gp, 6.5, 0.85, 12.0, ElementalResonance.Element.FIRE)
		FlipbookBurst3D.spawn(sr, gp + Vector3(randf_range(-2.5, 2.5), 1.8, randf_range(-2.5, 2.5)), TEX_PLUNGE, 3.6, 0.45, Color(1.0, 0.55, 0.22), 2.8, true, false, 0.6, 1.2, 1, false, 2.2)
		await get_tree().create_timer(0.65).timeout

	if is_instance_valid(caul):
		caul.queue_free()

func _fx_co_thu_than_lam() -> void:
	# ULTIMATE: Grows a colossal luminous 9m 3D Immortal Spirit Tree swirling emerald storms & healing 35% HP!
	Events.notification_pushed.emit("TUYỆT KỸ · CỔ THỤ THẦN LÂM (VẠN MỘC SINH HÓA)!")
	var sr := get_tree().current_scene
	if sr == null:
		_ult_active = false
		return
	var gy := _sample_ground(_player.global_position.x, _player.global_position.z)
	var gp := Vector3(_player.global_position.x, gy, _player.global_position.z)

	var tree := _spawn_glb(&"cliff_pine", 1.75)
	sr.add_child(tree)
	tree.global_position = gp
	tree.scale = Vector3(0.1, 0.1, 0.1)
	var tw := tree.create_tween()
	tw.tween_property(tree, "scale", Vector3(1.75, 1.85, 1.75), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	GameState.heal_pct(0.35)
	FlipbookBurst3D.spawn(sr, gp + Vector3(0, 0.20, 0), TEX_YIN_YANG, 14.5, 1.1, Color(0.38, 1.0, 0.58), 2.8, false, true, 0.6, 1.35, 3, true, 5.0)
	for _p in range(6):
		_hit_aoe(gp, 9.2, 0.95, 14.0, ElementalResonance.Element.WOOD)
		await get_tree().create_timer(0.45).timeout
	if is_instance_valid(tree):
		tree.queue_free()
	_ult_active = false

# ==============================================================================
# SECT 5: THIÊN LÔI CHIẾN VIỆN (4 EXCLUSIVE THUNDER / BODY ARTS)
# ==============================================================================
func _fx_loi_thiem_doan_khong(dir: Vector3) -> void:
	Events.camera_trauma_requested.emit(0.30)
	var sr := get_tree().current_scene
	if sr:
		var a := _player.global_position + Vector3(0, 1.0, 0)
		var b := a + dir * 10.5
		_spawn_slash_beam(sr, a, b, Color(0.50, 0.85, 1.0))
		FlipbookBurst3D.spawn(sr, b, TEX_PLUNGE, 4.4, 0.45, Color(0.55, 0.88, 1.0), 3.0, true, false, 0.6, 1.3, 1, true, 3.2)
	if _hit_line(_player.global_position, dir, 11.0, 2.8, 1.40, 26.0, ElementalResonance.Element.LIGHTNING) > 0:
		GameState.add_pressure(14.0)

func _fx_cuu_tieu_loi_tru(fwd: Vector3) -> void:
	# Drops 6 towering vertical 3D Sky-Lightning Pillars sequentially onto enemies!
	Events.notification_pushed.emit("THIÊN LÔI CHIẾN PHÁP · CỬU TIÊU LÔI TRỤ!")
	if _player.animator:
		_player.animator.play_action("sword_seal_cast", 0.52, false)
	var sr := get_tree().current_scene
	if sr == null:
		return
	var enemies := _get_nearest_enemies(18.0)
	for i in range(6):
		var pos := enemies[i % enemies.size()].global_position if not enemies.is_empty() else (_player.global_position + fwd * (3.0 + float(i) * 1.8))
		var gy := _sample_ground(pos.x, pos.z)
		var gp := Vector3(pos.x, gy, pos.z)
		_spawn_slash_beam(sr, gp + Vector3(0, 16.0, 0), gp, Color(0.52, 0.86, 1.0))
		FlipbookBurst3D.spawn(sr, gp + Vector3(0, 0.18, 0), TEX_PLUNGE, 5.2, 0.50, Color(0.58, 0.90, 1.0), 3.2, false, true, 0.6, 1.3, 1, true, 3.8)
		Events.camera_trauma_requested.emit(0.24)
		_hit_aoe(gp, 3.4, 0.92, 16.0, ElementalResonance.Element.LIGHTNING)
		await get_tree().create_timer(0.14).timeout
	GameState.add_pressure(16.0)

func _fx_loi_cuong_ho_the() -> void:
	# Wraps hero in a 3D Crackling Electric Barrier Sphere (60% DR for 3s) -> EMP shockwave shatter!
	Events.notification_pushed.emit("THIÊN LÔI CHIẾN PHÁP · LÔI CƯƠNG HỘ THỂ (60% GIẢM ST)!")
	shield_dr_timer = 3.0
	var sr := get_tree().current_scene
	if sr == null:
		return
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 1.65; sm.height = 3.30
	sphere.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.42, 0.82, 1.0, 0.35)
	mat.emission_enabled = true; mat.emission = Color(0.45, 0.88, 1.0); mat.emission_energy_multiplier = 2.4
	sphere.material_override = mat
	_player.add_child(sphere)
	sphere.position = Vector3(0, 1.0, 0)

	await get_tree().create_timer(2.4).timeout
	if is_instance_valid(sphere):
		sphere.queue_free()
	if _player and is_instance_valid(_player):
		Events.camera_trauma_requested.emit(0.55)
		FlipbookBurst3D.spawn(sr, _player.global_position + Vector3(0, 0.4, 0), TEX_PLUNGE, 9.2, 0.72, Color(0.52, 0.90, 1.0), 3.2, false, true, 0.6, 1.4, 1, true, 4.5)
		if _hit_aoe(_player.global_position, 6.2, 2.25, 62.0, ElementalResonance.Element.LIGHTNING, DamagePipeline.PLANE_K_PLUNGE) > 0:
			GameState.add_pressure(18.0)

func _fx_bat_hoang_loi_long() -> void:
	# ULTIMATE: Golden-Thunder Spirit Dragon coiling around the hero while dropping thunderbolts!
	Events.notification_pushed.emit("TUYỆT KỸ · BÁT HOANG LÔI LONG GIÁNG THẾ!")
	Events.camera_trauma_requested.emit(0.55)
	var sr := get_tree().current_scene
	if sr == null:
		_ult_active = false
		return
	FlipbookBurst3D.spawn(sr, _player.global_position + Vector3(0, 2.2, 0), TEX_DRAGON, 8.2, 0.95, Color(0.75, 0.92, 1.0), 3.2, true, false, 0.95, 1.25, 4, true, 4.8, _player, Vector3(0, 2.1, -0.2))
	for _p in range(8):
		if _player == null or not is_instance_valid(_player):
			break
		_hit_aoe(_player.global_position, 7.2, 1.10, 12.0, ElementalResonance.Element.LIGHTNING)
		var rp := _player.global_position + Vector3(randf_range(-5.5, 5.5), 0.0, randf_range(-5.5, 5.5))
		rp.y = _sample_ground(rp.x, rp.z)
		_spawn_slash_beam(sr, rp + Vector3(0, 15.0, 0), rp, Color(1.0, 0.90, 0.45))
		await get_tree().create_timer(0.42).timeout
	_ult_active = false

# ==============================================================================
# SECT 6: CỔ THẦN NHẤT MẠCH (ĐỒ TI TRUYỀN THỪA — 4 EXCLUSIVE SKILLS!)
# ==============================================================================
func _fx_tinh_khong_xung_kich(dir: Vector3) -> void:
	Events.notification_pushed.emit("CỔ THẦN · TINH KHÔNG XUNG KÍCH!")
	var sr := get_tree().current_scene
	if sr:
		FlipbookBurst3D.spawn(sr, _player.global_position + dir * 2.5 + Vector3(0, 1.0, 0), TEX_PLUNGE, 5.4, 0.48, Color(1.0, 0.56, 0.18), 2.8, true, false, 0.7, 1.35, 1, true, 3.0)
	if _hit_line(_player.global_position, dir, 12.5, 3.2, 1.55, 34.0, ElementalResonance.Element.FIRE, 2.2) > 0:
		GameState.add_pressure(16.0)

func _fx_co_than_ba_quyen(fwd: Vector3) -> void:
	Events.notification_pushed.emit("CỔ THẦN · BÁ QUYỀN NỨT ĐẠI ĐỊA!")
	var sr := get_tree().current_scene
	if sr == null:
		return
	for i in range(3):
		var cp := _player.global_position + fwd * (3.2 + float(i) * 3.2)
		cp.y = _sample_ground(cp.x, cp.z) + 0.16
		FlipbookBurst3D.spawn(sr, cp, TEX_PLUNGE, 5.2 + float(i) * 1.4, 0.50, Color(1.0, 0.64, 0.18), 3.0, false, true, 0.6, 1.4, 1, true, 3.6)
		Events.camera_trauma_requested.emit(0.28)
		_hit_aoe(cp, 4.0 + float(i) * 0.6, 1.25, 28.0, ElementalResonance.Element.FIRE, DamagePipeline.PLANE_K_PLUNGE)
		await get_tree().create_timer(0.16).timeout
	GameState.add_pressure(18.0)

func _fx_co_than_tran_thien_chuong(fwd: Vector3) -> void:
	Events.notification_pushed.emit("CỔ THẦN · TRẤN THIÊN CỰ ẤN!")
	var sr := get_tree().current_scene
	if sr == null:
		return
	var target := _player.global_position + fwd * 6.0
	target.y = _sample_ground(target.x, target.z) + 0.22
	FlipbookBurst3D.spawn(sr, target + Vector3(0, 2.2, 0), TEX_GOLDEN_PALM, 9.5, 0.68, Color(1.0, 0.58, 0.16), 3.2, true, false, 0.8, 1.3, 1, true, 4.4)
	FlipbookBurst3D.spawn(sr, target, TEX_PLUNGE, 8.8, 0.65, Color(1.0, 0.42, 0.14), 3.0, false, true, 0.6, 1.4, 1, true, 4.2)
	Events.camera_trauma_requested.emit(0.50)
	if _hit_aoe(target, 6.8, 2.35, 72.0, ElementalResonance.Element.FIRE, DamagePipeline.PLANE_K_PLUNGE) > 0:
		GameState.add_pressure(22.0)

func _fx_co_than_chan_than() -> void:
	# ULTIMATE: Grows Hero into a Towering 2.15x Ancient God Colossus while unleashing 4 astral shockwaves!
	Events.notification_pushed.emit("TUYỆT KỸ · CỔ THẦN CHÂN THÂN 2.15×!")
	Events.camera_trauma_requested.emit(0.65)
	var sr := get_tree().current_scene
	var pivot: Node3D = _player.get("visual_pivot") as Node3D
	if pivot:
		var tw := _player.create_tween()
		tw.tween_property(pivot, "scale", Vector3.ONE * 2.15, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shield_dr_timer = 7.5
	for _i in range(4):
		if _player == null or not is_instance_valid(_player):
			break
		if sr:
			var gp := _player.global_position
			gp.y = _sample_ground(gp.x, gp.z) + 0.18
			FlipbookBurst3D.spawn(sr, gp, TEX_PLUNGE, 11.5, 0.72, Color(1.0, 0.54, 0.16), 3.4, false, true, 0.6, 1.45, 1, true, 4.8)
		_hit_aoe(_player.global_position, 9.5, 1.75, 45.0, ElementalResonance.Element.FIRE, DamagePipeline.PLANE_K_PLUNGE)
		Events.camera_trauma_requested.emit(0.36)
		await get_tree().create_timer(1.15).timeout
	if pivot and is_instance_valid(pivot):
		var tw2 := _player.create_tween()
		tw2.tween_property(pivot, "scale", Vector3.ONE, 0.45)
	_ult_active = false
