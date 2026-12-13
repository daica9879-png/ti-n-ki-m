extends CharacterBody3D

const FittedHero := preload("res://entities/player/fitted_hero.gd")
const Relic := preload("res://vfx/relic_aura.gd")
const FX := preload("res://vfx/spell_volume.gd")


const AERIAL_CLEARANCE := 3.6
const GROUND_QI_REGEN_PER_SEC := 22.0
const EXHAUST_RECOVERY_SEC := 1.4

enum Stance { GROUND, AERIAL, PLUNGING }

@onready var visual_pivot: Node3D = $VisualPivot
@onready var attack_area: Area3D = $AttackArea
@onready var cam_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var ground_ring: MeshInstance3D = $GroundAnchorRing
@onready var flight_vfx: FlightLocomotionVFX = $FlightLocomotionVFX

var world_spec: WorldSpec = null
var catalog: ModelCatalog = null
var aerial_skills: AerialSkills = null
var animator: CultivatorAnimator = null
var rig_adapter: AAARigAdapter = null
var ribbon_trail: WeaponRibbonTrail = null
var _mount_node: Node3D = null
var stance: int = Stance.GROUND
var is_meditating: bool = false
var is_mounted: bool = false
var camera_mode: int = 0 # 0=2.5D Persp, 1=2.5D Ortho, 2=360 Action-RPG OTS
var cinematic_orbit: bool = false
var _cam_yaw_deg: float = 0.0

var _facing: Vector3 = Vector3(0.75, 0.0, -0.66).normalized()
var _facing_yaw: float = atan2(_facing.x, _facing.z)
var _attack_cd: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector3 = Vector3.RIGHT
var _invulnerable_timer: float = 0.0
var _exhaust_timer: float = 0.0
var _hover_bob_t: float = 0.0
var _meditate_pulse_t: float = 0.0
var _combo_idx: int = 0
var _fitted_style := ""
var _model_root: Node3D = null
var _zone_meditation_mult: float = 1.0
var _zone_cosmic_flight: bool = false
var _zone_gravity_mult: float = 1.0

var _summon_time := 0.0
# Thân pháp: leaps, the air-step chain and Thuấn Bộ (see MovementArts).
var _ascent: SkyAscent = null
var _soar := 0.0
var _leap_count := 0
var _pending_leap := 0.0
var _combo_step := 0
var _combo_timer := 0.0
var _leap_held := 0.0
var _blink_timer := 0.0
var _blink_side := 1
var _seen_tier := -1
var _fall_speed := 0.0
var _focus_time := 0.0
var _focus_point := Vector3.ZERO

func _ready() -> void:
	visual_pivot.rotation.y = _facing_yaw
	Events.skill_focus_requested.connect(func(point: Vector3, duration: float):
		_focus_point = point
		_focus_time = duration
	)
	Events.zone_changed.connect(func(_id,_zone):
		_focus_time = 0.0
		_summon_time = 0.0
		_soar = 0.0
		_combo_step = 0
		if _ascent:
			_ascent.reset_zone(_zone_cosmic_flight)
	)
	_ascent = SkyAscent.new()
	_ascent.name = "SkyAscent"
	add_child(_ascent)
	_ascent.setup(self, camera)
	Events.calligraphy_ultimate_triggered.connect(func(_title: String, _subtitle: String, _color: Color): _summon_time = 3.5)
	add_to_group("player")
	_setup_ground_ring()
	Events.realm_breakthrough.connect(_on_realm_changed)
	Events.build_changed.connect(_on_build_changed)
	GameState.rebuild_player_stats(true)
	_seen_tier = GameState.realm_tier
	Events.stance_changed.emit(false, 0.0)

func setup_3d_rig(p_spec: WorldSpec, p_catalog: ModelCatalog, p_skills: AerialSkills) -> void:
	world_spec = p_spec
	catalog = p_catalog
	aerial_skills = p_skills
	if aerial_skills:
		aerial_skills.bind_player(self)
		aerial_skills.world_spec = world_spec
	if ribbon_trail == null:
		ribbon_trail = WeaponRibbonTrail.new()
		ribbon_trail.name = "WeaponRibbonTrail"
		add_child(ribbon_trail)
	rebuild_hero_visual()

func rebuild_hero_visual() -> void:
	if catalog == null:
		return
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.queue_free()
		_model_root = null
	if animator != null and is_instance_valid(animator):
		animator.queue_free()
		animator = null
	if rig_adapter != null and is_instance_valid(rig_adapter):
		rig_adapter.queue_free()
		rig_adapter = null

	# PRIORITY 1: User's Dropped AAA .glb in assets/aaa_drops/chars/hero_male_sword.glb!
	# Fitted 23-bone outfits take precedence over the bundled rigs.
	_fitted_style = ""
	# PRIORITY 2: High-Poly 24-Bone ti-n-ki-m Sect Rig (12k–16k tris, 9 embedded animations!)
	# PRIORITY 3: Classic Procedural Cultivator Rig
	var used_aaa_or_24bone := false
	var custom_hero := false
	if AssetDropRegistry.has_drop(&"player"):
		_model_root = AssetDropRegistry.try_spawn_drop(&"player", 1.0)
		used_aaa_or_24bone = (_model_root != null)
		custom_hero = used_aaa_or_24bone
	if not custom_hero and GameState.builder != null:
		var key := FittedHero.style(GameState.builder.dao_path_id, GameState.builder.sect_id)
		_model_root = FittedHero.spawn(key)
		if _model_root:
			_fitted_style = key
	if not _model_root and GameState.use_highpoly_24bone_rig and GameState.builder != null:
		var slot := ModelCatalog.sect_rig_slot(GameState.builder.sect_id)
		var ps := catalog.resolve_scene(slot)
		if ps != null:
			_model_root = ps.instantiate() as Node3D
			PbrMaterialEnhancer.dress_cultivator(_model_root)
			used_aaa_or_24bone = (_model_root != null)

	if used_aaa_or_24bone and _model_root != null:
		_model_root.name = "HeroAAARig3D"
		visual_pivot.add_child(_model_root)
		rig_adapter = AAARigAdapter.new()
		rig_adapter.name = "AAARigAdapter"
		add_child(rig_adapter)
		rig_adapter.bind_model(_model_root)
		Relic.bind_hero(_model_root,rig_adapter,GameState.builder.sect_id,not custom_hero)
	else:
		if not _model_root:
			_model_root = catalog.spawn_normalized(&"player", 1.0)
		_model_root.name = "Hero3DRig"
		visual_pivot.add_child(_model_root)
		animator = CultivatorAnimator.new()
		animator.name = "CultivatorAnimator"
		add_child(animator)
		animator.attach_to_rig(_model_root, false, true, not _fitted_style.is_empty())
		animator.air_step_planted.connect(_on_air_step_planted)
		animator.set_realm_aura(GameState.realm_tier)
		if GameState.builder != null:
			animator.apply_sect_outfit(GameState.builder.get_current_sect())

func toggle_mount() -> void:
	if is_aerial():
		_descend_to_ground(false)
	set_meditating(false)
	is_mounted = not is_mounted
	GameState.is_mounted = is_mounted
	if _mount_node != null and is_instance_valid(_mount_node):
		_mount_node.queue_free()
		_mount_node = null
	if is_mounted and catalog != null:
		_mount_node = catalog.spawn_raw(&"mount_horse", 1.0)
		_mount_node.name = "SpiritMount3D"
		visual_pivot.add_child(_mount_node)
		if _model_root:
			_model_root.position.y = 0.92
		AudioSynth.play_sfx("dash")
		Events.notification_pushed.emit("✦ Triệu Hoán Tọa Kỵ Linh Mã (+45%% Tốc Độ Chạy) — [H] Xuống Ngựa ✦")
	else:
		if _model_root:
			_model_root.position.y = 0.0
		Events.notification_pushed.emit("Đã thu hồi Tọa Kỵ.")
	Events.mount_toggled.emit(is_mounted)

func cycle_camera_mode() -> String:
	cinematic_orbit = false
	camera_mode = (camera_mode + 1) % 3
	var names := ["2.5D Perspective", "2.5D Orthographic (HD-2D)", "360° Action-RPG Sau Lưng"]
	var label: String = names[camera_mode]
	Events.camera_mode_changed.emit(label)
	Events.notification_pushed.emit("🎥 Góc Máy [V]: %s" % label)
	return label

func toggle_cinematic_orbit() -> bool:
	cinematic_orbit = not cinematic_orbit
	Events.notification_pushed.emit("🎬 Bật Chế Độ Quay Toàn Cảnh Cinematic [F7]" if cinematic_orbit else "Đã tắt Cinematic Orbit [F7]")
	return cinematic_orbit

func get_camera() -> Camera3D:
	return camera

func is_aerial() -> bool:
	return stance == Stance.AERIAL

func sample_ground_y(wx: float, wz: float) -> float:
	if world_spec == null:
		return 0.0
	return world_spec.sample_walkable_height(wx, wz)

func apply_zone_rules(zdict: Dictionary) -> void:
	_zone_meditation_mult = float(zdict.get("meditation_mult", 1.0))
	_zone_cosmic_flight = bool(zdict.get("cosmic_flight", false))
	_zone_gravity_mult = float(zdict.get("gravity_mult", 1.0))
	if _zone_cosmic_flight:
		# Outer-space battlefield: auto-engage effortless zero-drain Cosmic Flight!
		set_meditating(false)
		GameState.set_flight_exhausted(false)
		GameState.restore_flight_qi(GameState.player_stats.max_flight_qi)
		stance = Stance.AERIAL
		global_position.y += 2.6
		if flight_vfx and GameState.player_stats:
			flight_vfx.sync_flight_visuals(true, GameState.player_stats.flight_mode, GameState.realm_tier, _facing_yaw)
		Events.stance_changed.emit(true, AERIAL_CLEARANCE)
	else:
		if stance == Stance.PLUNGING:
			stance = Stance.GROUND

func _setup_ground_ring() -> void:
	ground_ring.mesh = FX.ring_mesh(0.88, 0.026)
	ground_ring.rotation = Vector3.ZERO
	ground_ring.material_override = FX.material(Color("#63ebeb"))
	ground_ring.visible = false

func _on_air_step_planted(foot_world_pos: Vector3) -> void:
	if is_aerial() and flight_vfx:
		flight_vfx.spawn_air_step_ripple(foot_world_pos, GameState.realm_tier)

func _on_realm_changed(r_tier: int, _sub: int, _label: String) -> void:
	# A new major realm calls down the heavenly tribulation.
	if _seen_tier >= 0 and r_tier > _seen_tier:
		DaoVFX.tribulation(self, r_tier)
		Events.camera_trauma_requested.emit(0.35)
	_seen_tier = r_tier
	if animator:
		animator.set_realm_aura(r_tier)
	if flight_vfx and GameState.player_stats:
		flight_vfx.sync_flight_visuals(is_aerial(), GameState.player_stats.flight_mode, r_tier, _facing_yaw)

func _on_build_changed(sect_dict: Dictionary, _summary: String) -> void:
	if GameState.builder:
		var key := FittedHero.style(GameState.builder.dao_path_id, GameState.builder.sect_id)
		if key != _fitted_style and (_fitted_style != "" or (key != "" and ResourceLoader.exists(FittedHero.FOLDER + key + ".glb"))):
			rebuild_hero_visual()
			return
	if animator:
		animator.apply_sect_outfit(sect_dict)
	elif GameState.use_highpoly_24bone_rig:
		rebuild_hero_visual()

func set_meditating(enable: bool) -> void:
	if is_meditating == enable:
		return
	is_meditating = enable
	if is_meditating:
		if is_aerial():
			_descend_to_ground(false)
		Events.notification_pushed.emit("Đả Tọa Tĩnh Tu — Đang Hấp Thu Linh Khí Thiên Địa...")
		if flight_vfx:
			flight_vfx.spawn_air_step_ripple(global_position + Vector3(0, 0.1, 0), maxi(3, GameState.realm_tier))
	Events.meditation_changed.emit(is_meditating)

func _unhandled_input(event: InputEvent) -> void:
	if Events.menu_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc >= KEY_1 and kc <= KEY_9:
			GameState.set_realm_direct(kc - KEY_1, 1)
		elif kc == KEY_0:
			GameState.set_realm_direct(9, 1)
		elif kc == KEY_MINUS:
			GameState.set_realm_direct(10, 1)
		elif kc == KEY_EQUAL:
			GameState.set_realm_direct(11, 1)
		elif kc >= KEY_F1 and kc <= KEY_F6:
			GameState.switch_supreme_sect(kc - KEY_F1)
		elif kc == KEY_C and stance != Stance.PLUNGING:
			if is_mounted: toggle_mount()
			set_meditating(not is_meditating)
		elif kc == KEY_H and stance != Stance.PLUNGING:
			toggle_mount()
		elif kc == KEY_V:
			cycle_camera_mode()
		elif kc == KEY_F7:
			toggle_cinematic_orbit()
	elif event is InputEventMouseMotion and camera_mode == 2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_cam_yaw_deg -= (event as InputEventMouseMotion).relative.x * 0.25

func _physics_process(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_invulnerable_timer = maxf(0.0, _invulnerable_timer - delta)
	_hover_bob_t += delta * 3.2

	if _exhaust_timer > 0.0:
		_exhaust_timer = maxf(0.0, _exhaust_timer - delta)
		if _exhaust_timer <= 0.0:
			GameState.set_flight_exhausted(false)

	var input_vec := Vector2.ZERO if Events.menu_active else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var cam_basis := cam_pivot.global_transform.basis
	var cam_fwd := Vector3(cam_basis.z.x, 0.0, cam_basis.z.z).normalized()
	var cam_right := Vector3(cam_basis.x.x, 0.0, cam_basis.x.z).normalized()
	var move_dir := (cam_right * input_vec.x + cam_fwd * input_vec.y).normalized()

	if move_dir.length_squared() > 0.01:
		if is_meditating:
			set_meditating(false)
		_facing = move_dir
		_facing_yaw = atan2(_facing.x, _facing.z)
		attack_area.position = _facing * 1.75 + Vector3(0, 1.0, 0)

	# Meditation Qi absorption loop (amplified by Sanctuary / Dong Phu / Cosmic bonus!)
	if is_meditating:
		GameState.add_meditation_qi(18.0 * _zone_meditation_mult * delta)
		GameState.restore_flight_qi(28.0 * delta)
		GameState.heal_pct(0.03 * delta)
		_meditate_pulse_t += delta
		if _meditate_pulse_t >= 1.15:
			_meditate_pulse_t = 0.0
			if flight_vfx:
				flight_vfx.spawn_air_step_ripple(global_position + Vector3(0, 0.12, 0), maxi(3, GameState.realm_tier))

	# Flight Toggle (F)
	if not Events.menu_active and Input.is_action_just_pressed("fly_toggle") and stance != Stance.PLUNGING:
		set_meditating(false)
		if is_aerial():
			_descend_to_ground(false)
		else:
			_try_ascend()

	# Thân pháp (Space): leap, leap again to take off on the clouds, keep
	# stepping to climb; hold to rise. X sinks, and lands when low.
	_update_body_arts(delta)

	# Active Combat Skills (Q / E / R) — All 20 Unique Skills across 5 Supreme Sects!
	if stance != Stance.PLUNGING and aerial_skills != null:
		if not Events.menu_active and Input.is_action_just_pressed("skill_q"):
			set_meditating(false)
			aerial_skills.cast_slot_q(_facing)
		elif not Events.menu_active and Input.is_action_just_pressed("skill_e"):
			set_meditating(false)
			aerial_skills.cast_slot_e(_facing)
		elif not Events.menu_active and Input.is_action_just_pressed("skill_r"):
			set_meditating(false)
			aerial_skills.cast_slot_r(_facing)

	# Traversal / Dash Skill (Shift / Right Click — 5 Unique Sect Dash/Blink Skills!)
	if not Events.menu_active and Input.is_action_just_pressed("dash") and stance != Stance.PLUNGING:
		set_meditating(false)
		var d_dir := move_dir if move_dir.length_squared() > 0.01 else _facing
		var stats := GameState.player_stats
		if is_aerial() and stats and stats.has_spatial_rift() and _dash_cd <= 0.0:
			_perform_spatial_rift_step(d_dir, stats)
		elif aerial_skills != null and aerial_skills.is_ready("dash"):
			var cast_res := aerial_skills.cast_slot_dash(d_dir)
			if cast_res == "spatial_rift" and stats:
				_perform_spatial_rift_step(d_dir, stats)
			elif cast_res != "":
				_dash_timer = 0.25
				_dash_dir = d_dir
				_invulnerable_timer = 0.28
		elif _dash_cd <= 0.0:
			_dash_timer = 0.18
			_dash_cd = 0.65
			_dash_dir = d_dir
			_invulnerable_timer = 0.24

	# Basic Attack (Left Click / J)
	if not Events.menu_active and Input.is_action_just_pressed("attack") and _attack_cd <= 0.0 and stance != Stance.PLUNGING:
		set_meditating(false)
		if animator:
			animator.play_attack()
		if rig_adapter:
			rig_adapter.play_oneshot("attack1" if _combo_idx % 2 == 0 else "attack2", 0.36)
		if ribbon_trail:
			var sc: Color = ElementalResonance.ELEMENT_COLORS[GameState.aerial_element if is_aerial() else GameState.ground_element] as Color
			ribbon_trail.pulse_swing(sc, 0.38, 0.36)
		Events.weapon_swing.emit()
		AudioSynth.play_sfx("slash")
		if is_aerial():
			_perform_aerial_attack()
		else:
			_perform_ground_attack()

	_update_locomotion(delta, move_dir)
	_update_visuals_and_camera(delta)

func _perform_spatial_rift_step(dir_xz: Vector3, stats: StatSheet) -> void:
	if not GameState.spend_flight_qi(stats.blink_cost):
		Events.notification_pushed.emit("Không đủ Khí Dực để xé Không Gian!")
		return
	_dash_cd = 1.15
	_invulnerable_timer = 0.40
	var entry_pos := global_position
	var limit := _get_world_bound_radius()
	var dest_xz := Vector2(entry_pos.x + dir_xz.x * stats.blink_range, entry_pos.z + dir_xz.z * stats.blink_range)
	if world_spec and world_spec.biome == "frontier":
		dest_xz = dest_xz.clamp(-Vector2.ONE*limit,Vector2.ONE*limit)
	elif dest_xz.length() > limit:
		dest_xz = dest_xz.normalized() * limit
	var dest_y := maxf(sample_ground_y(dest_xz.x, dest_xz.y) + AERIAL_CLEARANCE, entry_pos.y)
	var exit_pos := Vector3(dest_xz.x, dest_y, dest_xz.y)

	if flight_vfx:
		flight_vfx.spawn_spatial_rift_pair(entry_pos, exit_pos, dir_xz, GameState.realm_tier)
	global_position = exit_pos
	Events.camera_trauma_requested.emit(0.22)
	var title := "NHẤT BỘ THIÊN LÝ!" if GameState.realm_tier >= 5 else "SÚC ĐỊA THÀNH THỐN!"
	Events.notification_pushed.emit("%s (Xuyên Không %.0fm)" % [title, entry_pos.distance_to(exit_pos)])

func _update_body_arts(delta: float) -> void:
	_combo_timer = maxf(0.0, _combo_timer - delta)
	if _combo_timer <= 0.0:
		_combo_step = 0
	if _ascent:
		_ascent.track(sample_ground_y(global_position.x, global_position.z), delta)
	if Events.menu_active or stance == Stance.PLUNGING:
		_leap_held = 0.0
		return
	if Input.is_action_just_pressed("leap"):
		set_meditating(false)
		if is_aerial():
			_air_step()
		elif is_on_floor() or _leap_count == 0:
			_leap(false)
		elif _leap_count == 1:
			# Second press in the air: kick off a cloud and take to the sky.
			_try_ascend(true)
			if is_aerial():
				_air_step()
			else:
				_leap(true)
	if is_aerial() and Input.is_action_pressed("leap"):
		_leap_held += delta
		if _leap_held > 0.28:
			_soar += MovementArts.hold_rise_rate(GameState.realm_tier) * delta
	else:
		_leap_held = 0.0
	if is_aerial() and Input.is_action_pressed("sink"):
		# Sink quickly from any height: a steady rate plus a share of the height.
		_soar = maxf(0.0, _soar - (MovementArts.hold_rise_rate(GameState.realm_tier) * 2.0 + _soar * 1.3) * delta)
	if is_aerial() and Input.is_action_just_pressed("sink") and _soar <= 1.0:
		_descend_to_ground(false)

func _leap(second: bool) -> void:
	_leap_count = 2 if second else 1
	_pending_leap = MovementArts.leap_velocity(GameState.realm_tier, second) * sqrt(maxf(0.2, _zone_gravity_mult))
	if second:
		DaoVFX.cloud_kick(get_tree().current_scene, global_position, 1)
	if rig_adapter:
		rig_adapter.play_oneshot("fly", 0.42)

## One step of the air-step chain. The third quick step is the great launch.
func _air_step() -> void:
	var stats := GameState.player_stats
	_combo_step = (_combo_step % MovementArts.LAUNCH_STEP) + 1
	_combo_timer = MovementArts.COMBO_WINDOW
	var launch := _combo_step >= MovementArts.LAUNCH_STEP
	var cost := (9.0 if launch else 3.0) if stats and stats.flight_drain > 0.0 else 0.0
	if cost > 0.0 and not GameState.spend_flight_qi(cost):
		Events.notification_pushed.emit("Khí Dực không đủ để đạp vân!")
		_combo_step = 0
		return
	var cap := MovementArts.soar_cap(GameState.realm_tier)
	_soar = minf(cap, _soar + MovementArts.step_gain(GameState.realm_tier, _combo_step))
	_invulnerable_timer = maxf(_invulnerable_timer, 0.18)
	var sr := get_tree().current_scene
	if sr:
		DaoVFX.cloud_kick(sr, global_position, _combo_step)
	if flight_vfx:
		flight_vfx.spawn_air_step_ripple(global_position, GameState.realm_tier)
	if launch:
		Events.camera_trauma_requested.emit(0.2)
		Events.notification_pushed.emit("✦ %s — %.0fm trên mặt đất ✦" % [MovementArts.STEP_NAMES[2], AERIAL_CLEARANCE + _soar])
	elif _combo_step == 2:
		Events.notification_pushed.emit(MovementArts.STEP_NAMES[1])

## Thuấn Bộ: one zig-zag micro-blink, leaving an after-image behind.
func _thuan_bo_step(offset: Vector3) -> void:
	if offset == Vector3.ZERO:
		return
	if test_move(global_transform, offset):
		var straight := Vector3(offset.x, 0.0, offset.z).rotated(Vector3.UP, -MovementArts.ZIGZAG_ANGLE * float(_blink_side)) * 0.8
		if test_move(global_transform, straight):
			return
		offset = straight
	var from := global_position
	var lim := _get_world_bound_radius()
	var to := from + offset
	to.x = clampf(to.x, -lim, lim)
	to.z = clampf(to.z, -lim, lim)
	to.y = maxf(to.y, sample_ground_y(to.x, to.z) + AERIAL_CLEARANCE * 0.6)
	var tint := Color(0.86, 0.68, 1.0) if GameState.realm_tier >= 9 else Color(0.55, 0.86, 1.0)
	var sr := get_tree().current_scene
	if sr:
		BlinkStepVFX.ghost(sr, from, visual_pivot.rotation.y, tint, _model_root)
		DaoVFX.blink(sr, from, to, tint)
	global_position = to
	# Let the camera glide after the body instead of jumping with it.
	cam_pivot.position -= to - from

func _try_ascend(silent: bool = false) -> void:
	if GameState.flight_exhausted:
		if not silent:
			Events.notification_pushed.emit("Đang Hạ Khí — chờ hồi phục!")
		return
	var stats := GameState.player_stats
	if stats.flight_drain > 0.0 and GameState.current_flight_qi < 12.0:
		if not silent:
			Events.notification_pushed.emit("Khí Dực không đủ để cất cánh!")
		return
	stance = Stance.AERIAL
	_invulnerable_timer = maxf(_invulnerable_timer, 0.25)
	if flight_vfx:
		flight_vfx.spawn_air_step_ripple(global_position, GameState.realm_tier)
		flight_vfx.sync_flight_visuals(true, stats.flight_mode, GameState.realm_tier, _facing_yaw)
	Events.stance_changed.emit(true, AERIAL_CLEARANCE)

func _force_aerial_for_skill() -> void:
	stance = Stance.AERIAL
	if flight_vfx and GameState.player_stats:
		flight_vfx.sync_flight_visuals(true, GameState.player_stats.flight_mode, GameState.realm_tier, _facing_yaw)
	Events.stance_changed.emit(true, AERIAL_CLEARANCE)

func _descend_to_ground(exhausted: bool) -> void:
	stance = Stance.GROUND
	_soar = 0.0
	_combo_step = 0
	_leap_count = 1
	if exhausted:
		_exhaust_timer = EXHAUST_RECOVERY_SEC
		GameState.set_flight_exhausted(true)
		Events.notification_pushed.emit("Cạn Khí Dực — Hạ Khí (1.4s)")
	if flight_vfx and GameState.player_stats:
		flight_vfx.sync_flight_visuals(false, GameState.player_stats.flight_mode, GameState.realm_tier, _facing_yaw)
	Events.stance_changed.emit(false, 0.0)

func _on_plunge_landed() -> void:
	stance = Stance.GROUND
	_soar = 0.0
	_combo_step = 0
	if flight_vfx and GameState.player_stats:
		flight_vfx.sync_flight_visuals(false, GameState.player_stats.flight_mode, GameState.realm_tier, _facing_yaw)
	Events.stance_changed.emit(false, 0.0)

func _get_world_bound_radius() -> float:
	if world_spec == null:
		return 28.0
	return world_spec.get_bound_radius()

func _update_locomotion(delta: float, move_dir: Vector3) -> void:
	if stance == Stance.PLUNGING or is_meditating:
		velocity = Vector3.ZERO
		return

	var stats := GameState.player_stats
	var spd_gnd := (stats.speed_ground if stats else 7.2) * (1.45 if is_mounted else 1.0)
	var spd_air := (stats.speed_air if stats else 10.5) * (1.35 if _zone_cosmic_flight else 1.0)
	var drain := 0.0 if _zone_cosmic_flight else (stats.flight_drain if stats else 10.0)
	var cruising: bool = world_spec != null and world_spec.biome=="frontier" and not Events.menu_active and Input.is_key_pressed(KEY_CTRL)
	if cruising:
		spd_air = maxf(spd_air,54.0)
		drain = 0.0

	if is_aerial():
		if drain > 0.001:
			GameState.current_flight_qi = maxf(0.0, GameState.current_flight_qi - drain * delta)
			Events.flight_qi_changed.emit(GameState.current_flight_qi, stats.max_flight_qi, GameState.flight_exhausted)
			if GameState.current_flight_qi <= 0.0:
				_descend_to_ground(true)
				return
		elif GameState.current_flight_qi < stats.max_flight_qi:
			GameState.restore_flight_qi(12.0 * delta)

		var horiz := (_dash_dir * 32.0) if _dash_timer > 0.0 else (move_dir * spd_air)
		var blink_walk := _dash_timer <= 0.0 and not cruising and stats != null and MovementArts.uses_blink_walk(GameState.realm_tier, stats.flight_mode)
		if _dash_timer > 0.0:
			_dash_timer = maxf(0.0, _dash_timer - delta)
		_soar = clampf(_soar, 0.0, MovementArts.soar_cap(GameState.realm_tier))
		var gnd_y := sample_ground_y(global_position.x, global_position.z)
		# Over empty outer-space void between asteroid islands, maintain heroic celestial cruise altitude!
		var base_alt := maxf(gnd_y, 1.8) if (_zone_cosmic_flight and gnd_y < -15.0) else gnd_y
		if cruising:
			var ahead := global_position + move_dir*22.0
			base_alt = maxf(base_alt,sample_ground_y(ahead.x,ahead.z))
		var lift := AERIAL_CLEARANCE + _soar
		var desired_y := base_alt + (maxf(24.0, lift) if cruising else lift) + sin(_hover_bob_t) * 0.16
		var gap := desired_y - global_position.y
		var lim_v := MovementArts.vertical_limits(gap)
		if cruising:
			lim_v = Vector2(minf(lim_v.x, -23.0), maxf(lim_v.y, 55.0))
		var vy := clampf(gap * 7.5, lim_v.x, lim_v.y)
		if blink_walk and move_dir.length_squared() > 0.01:
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				var interval := MovementArts.blink_interval(GameState.realm_tier)
				_blink_timer = maxf(_blink_timer + interval, interval * 0.5)
				_thuan_bo_step(MovementArts.blink_offset(move_dir, spd_air, interval, _blink_side))
				_blink_side = -_blink_side
			horiz = Vector3.ZERO
		else:
			_blink_timer = 0.0
		velocity = Vector3(horiz.x, vy, horiz.z)
		move_and_slide()
	else:
		if GameState.current_flight_qi < stats.max_flight_qi:
			GameState.restore_flight_qi(GROUND_QI_REGEN_PER_SEC * delta)
		var horiz := (_dash_dir * 20.0) if _dash_timer > 0.0 else (move_dir * spd_gnd)
		if _dash_timer > 0.0:
			_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity.x = horiz.x
		velocity.z = horiz.z
		if not is_on_floor():
			velocity.y -= (24.0 * _zone_gravity_mult) * delta
			_fall_speed = maxf(_fall_speed, -velocity.y)
		else:
			if _fall_speed > 14.0:
				DaoVFX.landing(get_tree().current_scene, global_position, clampf(_fall_speed / 20.0, 0.5, 3.0))
			_fall_speed = 0.0
			velocity.y = 0.0
			if _pending_leap <= 0.0:
				_leap_count = 0
		if _pending_leap > 0.0:
			velocity.y = _pending_leap
			_pending_leap = 0.0
		move_and_slide()

	if world_spec and world_spec.biome == "frontier":
		var ground := sample_ground_y(global_position.x,global_position.z)
		if global_position.y < ground-0.6:
			global_position.y = ground+0.1
			velocity.y = maxf(0,velocity.y)

	# Outer-Space Void Safety Rescue: Spatial Rift warps player cleanly back onto nearest asteroid!
	if _zone_cosmic_flight and global_position.y < -14.0 and world_spec != null:
		var old_p := global_position
		var safe_p := world_spec.get_nearest_cosmic_island_pos(global_position) + Vector3(0.0, 2.2, 0.0)
		if flight_vfx:
			flight_vfx.spawn_spatial_rift_pair(old_p, safe_p, Vector3.UP, maxi(4, GameState.realm_tier))
		global_position = safe_p
		velocity = Vector3.ZERO
		_try_ascend(true)
		Events.notification_pushed.emit("✦ Xé Hư Không — Tự Động Đưa Trở Lại Đại Lục Thiên Thạch! ✦")

	var lim := _get_world_bound_radius()
	global_position.x = clampf(global_position.x, -lim, lim)
	global_position.z = clampf(global_position.z, -lim, lim)

func _update_visuals_and_camera(delta: float) -> void:
	visual_pivot.rotation.y = lerp_angle(visual_pivot.rotation.y, _facing_yaw, delta * 12.0)
	var stats := GameState.player_stats
	var fmode := stats.flight_mode if stats else "sword_surf"
	var hspeed := Vector2(velocity.x, velocity.z).length()

	if animator:
		animator.update_pose(hspeed, is_aerial(), fmode, is_meditating, delta)
	if rig_adapter:
		rig_adapter.update_state(hspeed, is_aerial(), is_meditating, is_mounted, delta)
	if ribbon_trail:
		var wp := rig_adapter.get_weapon_world_pos(global_position + _facing * 0.9 + Vector3(0, 1.2, 0)) if rig_adapter else (global_position + _facing * 0.9 + Vector3(0, 1.2, 0))
		ribbon_trail.push_sample(wp, Vector3.UP, delta)
	if flight_vfx:
		flight_vfx.sync_flight_visuals(is_aerial(), fmode, GameState.realm_tier, visual_pivot.rotation.y)

	# 4-Mode AAA Hybrid Camera Controller ([V] Persp / Ortho / 360 OTS + [F7] Cinematic Orbit)!
	_summon_time = maxf(0.0, _summon_time - delta)
	_focus_time = maxf(0.0, _focus_time - delta)
	var focus := smoothstep(0.0,0.55,_focus_time)
	# High above the land, pull back and lift the gaze to the horizon.
	var sky := _ascent.horizon_blend() if _ascent else 0.0
	var framing := maxf(focus,smoothstep(0.0,0.65,_summon_time))
	# Centre the sword tomb between actor and target while keeping the movement basis.
	var target := Vector3.UP * (1.1 + framing * 2.0)
	target += (_focus_point - global_position).limit_length(16.0) * (0.86 * focus)
	cam_pivot.position = cam_pivot.position.lerp(target,1.0 - exp(-delta*7.4))
	if cinematic_orbit and world_spec and world_spec.biome=="lotus_isle":
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam_yaw_deg += delta * 8.0
		cam_pivot.global_position = Vector3(0,3.7,0)
		cam_pivot.rotation_degrees = Vector3(-22,_cam_yaw_deg,0)
		camera.position.z = lerpf(camera.position.z,68.0,1.0-exp(-delta*3.0))
		camera.fov = lerpf(camera.fov,36.0,1.0-exp(-delta*3.0))
	elif cinematic_orbit:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam_yaw_deg += delta * 18.0
		cam_pivot.rotation_degrees.y = _cam_yaw_deg
		cam_pivot.rotation_degrees.x = lerpf(cam_pivot.rotation_degrees.x, -24.0, delta * 4.0)
		camera.position.z = lerpf(camera.position.z, 22.0, delta * 4.0)
		camera.fov = lerpf(camera.fov, 44.0, delta * 4.0)
	elif camera_mode == 1:
		# Hybrid 2.5D Orthographic (Zero-distortion architectural framing!)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = lerpf(camera.size, (23.5 if is_aerial() else 18.5) + 30.0 * sky, delta * 5.0)
		camera.position.z = lerpf(camera.position.z, 34.0, delta * 5.0)
		cam_pivot.rotation_degrees.x = lerpf(cam_pivot.rotation_degrees.x, -36.0, delta * 5.0)
		cam_pivot.rotation_degrees.y = lerpf(cam_pivot.rotation_degrees.y, 0.0, delta * 5.0)
	elif camera_mode == 2:
		# 360° Action-RPG Over-The-Shoulder (Black Myth / Where Winds Meet feel!)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = lerpf(camera.fov, (54.0 if is_aerial() else 48.0) + 8.0 * sky, delta * 5.0)
		camera.position.z = lerpf(camera.position.z, (9.2 if is_aerial() else 6.8) + 7.0 * framing + 8.0 * sky, delta * 5.0)
		cam_pivot.rotation_degrees.x = lerpf(cam_pivot.rotation_degrees.x, lerpf(-11.0, -6.0, sky), delta * 5.0)
		cam_pivot.rotation_degrees.y = lerp_angle(deg_to_rad(cam_pivot.rotation_degrees.y), deg_to_rad(_cam_yaw_deg), delta * 7.0) * (180.0 / PI)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		var target_fov := 45.0 if is_aerial() else (34.0 if is_meditating else 38.0)
		var target_cam_z := 17.5 if is_aerial() else (11.5 if is_meditating else 14.2)
		var target_pitch := -33.0 if is_aerial() else (-28.0 if is_meditating else -38.0)
		camera.fov = lerpf(camera.fov, target_fov + 10.0 * sky, delta * 5.0)
		camera.position.z = lerpf(camera.position.z, target_cam_z + 5.5 * framing + 12.0 * sky, delta * 5.0)
		cam_pivot.rotation_degrees.x = lerpf(cam_pivot.rotation_degrees.x, lerpf(target_pitch, -13.0, sky), delta * 5.0)
		cam_pivot.rotation_degrees.y = lerpf(cam_pivot.rotation_degrees.y, 0.0, delta * 5.0)

	var gnd_y := sample_ground_y(global_position.x, global_position.z)
	var alt := maxf(0.0, global_position.y - gnd_y)
	var over_void := (_zone_cosmic_flight and gnd_y < -15.0)
	ground_ring.visible = (not over_void) and (alt > 0.35 or is_meditating)
	if ground_ring.visible:
		ground_ring.global_position = Vector3(global_position.x, gnd_y + 0.08, global_position.z)
		var ring_s := 1.25 if is_meditating else clampf(1.0 - alt * 0.05, 0.55, 1.05)
		ground_ring.scale = Vector3.ONE * ring_s
		ground_ring.transparency = 0.1 if is_meditating else clampf(0.18 + alt * 0.06, 0.18, 0.7)

func _perform_ground_attack() -> void:
	var spd_m := GameState.player_stats.get_attack_speed_mult()
	_attack_cd = 0.32 / spd_m
	_combo_idx = (_combo_idx + 1) % 3
	var mult := 1.0 if _combo_idx < 2 else 1.35
	var posture := 10.0 if _combo_idx < 2 else 18.0
	var is_palm := (GameState.builder != null and GameState.builder.uses_palm_basic_attacks())

	var sr := get_tree().current_scene
	if sr:

		var vfx_col: Color = Color(1.0, 0.85, 0.35) if is_palm else (ElementalResonance.ELEMENT_COLORS[GameState.ground_element] as Color)
		var strike := FX.spawn(sr, global_position + _facing * 2.1 + Vector3(0, 1.15, 0), FX.Shape.PALM if is_palm else FX.Shape.SLASH, 3.4 if _combo_idx < 2 else 4.2, 0.36, vfx_col)
		strike.rotation.y = atan2(-_facing.x, -_facing.z)

	var hit_any := false
	for body in attack_area.get_overlapping_bodies():
		if body.is_in_group("enemy") and body.has_method("receive_combat_hit"):
			hit_any = true
			var hit_dir := ((body as Node3D).global_position - global_position).normalized()
			body.receive_combat_hit(GameState.player_stats, mult, posture, DamagePipeline.PLANE_K_GROUND, GameState.ground_element, false, hit_dir)
	if hit_any:
		GameState.restore_flight_qi(8.0)
		GameState.add_pressure(6.0)
		Events.camera_trauma_requested.emit(0.14 if _combo_idx < 2 else 0.24)

func _perform_aerial_attack() -> void:
	var spd_m := GameState.player_stats.get_attack_speed_mult()
	_attack_cd = 0.34 / spd_m
	var is_palm := (GameState.builder != null and GameState.builder.uses_palm_basic_attacks())
	var sr := get_tree().current_scene
	if sr:

		var vfx_col: Color = Color(1.0, 0.85, 0.35) if is_palm else (ElementalResonance.ELEMENT_COLORS[GameState.aerial_element] as Color)
		var strike := FX.spawn(sr, global_position + _facing * 2.5 + Vector3(0, 0.95, 0), FX.Shape.PALM if is_palm else FX.Shape.SLASH, 4.0, 0.38, vfx_col)
		strike.rotation.y = atan2(-_facing.x, -_facing.z)

	var hit_any := false
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			var rel := (node as Node3D).global_position - global_position
			var rel_xz := Vector3(rel.x, 0.0, rel.z)
			if rel_xz.length() <= 5.5 and absf(rel.y) <= 5.0:
				var dot_v := rel_xz.normalized().dot(_facing) if rel_xz.length() > 0.2 else 1.0
				if dot_v >= 0.12 and node.has_method("receive_combat_hit"):
					hit_any = true
					node.receive_combat_hit(GameState.player_stats, 1.05, 14.0, DamagePipeline.PLANE_K_AERIAL, GameState.aerial_element, true, _facing)
	if hit_any:
		GameState.add_pressure(8.0)
		Events.camera_trauma_requested.emit(0.16)

func take_damage(raw_amount: float) -> void:
	if _invulnerable_timer > 0.0:
		GameState.restore_flight_qi(25.0)
		GameState.add_pressure(18.0)
		Events.notification_pushed.emit("NÉ HOÀN HẢO! +25 Khí Dực · +18 Linh Áp")
		var sr := get_tree().current_scene
		if sr:
			FloatingText3D.spawn(sr, global_position, "NÉ HOÀN HẢO!", Color(0.45, 1.0, 0.95), 42)
		return

	set_meditating(false)
	var dr := DamagePipeline.calc_damage_reduction(GameState.player_stats.armor, 0.0, GameState.realm_tier)
	var shield_mul := 0.40 if (aerial_skills != null and aerial_skills.has_active_thunder_shield()) else 1.0
	var final_dmg := maxf(1.0, roundf(raw_amount * (1.0 - dr) * shield_mul))
	GameState.current_hp = maxf(0.0, GameState.current_hp - final_dmg)
	Events.hp_changed.emit(GameState.current_hp, GameState.get_max_hp())
	Events.camera_trauma_requested.emit(0.28)
	var sr2 := get_tree().current_scene
	if sr2:
		FloatingText3D.spawn(sr2, global_position, "-%d" % int(final_dmg), Color(1.0, 0.38, 0.38), 36)

	if GameState.current_hp <= 0.0:
		GameState.rebuild_player_stats(true)
		_descend_to_ground(false)
		var home := Vector2(0,2)
		if world_spec and world_spec.biome == "frontier":
			var region: int = world_spec.frontier.region_at(Vector2(global_position.x,global_position.z))
			home = world_spec.frontier.spawn(region)
		global_position = Vector3(home.x,sample_ground_y(home.x,home.y)+0.25,home.y)
		velocity = Vector3.ZERO
		Events.notification_pushed.emit("Trọng thương! Hồi sinh tại Linh Đài.")
