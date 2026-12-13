extends CharacterBody3D

const FX := preload("res://vfx/spell_volume.gd")

const CREATURE_NAMES := {
	"river_wraith":"Hà Bá", "jade_toad":"Bích Thiềm", "night_snake":"Dạ Mãng",
	"winged_fiend":"Dực Ma", "cave_imp":"Sơn Tinh", "frost_wolf":"Sương Lang",
	"boar":"Dã Trư", "tree_spirit":"Mộc Tinh", "willow_ghost":"Liễu Yêu",
	"tiger":"Hổ Vương", "spider":"Độc Chu", "cobra":"Xà Yêu",
	"carp":"Linh Lý", "nine_tails":"Cửu Vĩ Hồ", "old_ent":"Thụ Vương",
	"green_serpent":"Thanh Xà", "ogre":"Sơn Quỷ", "rock_guard":"Thạch Vệ",
	"river_dragon":"Giao Long", "white_ghost":"Bạch Ảnh", "shade":"U Vương",
	"crab":"Thiết Giáp Giải", "hydra":"Bách Túc", "harpy":"Linh Điểu"
}
var _creature: Node3D
var _pounce := 0.0
var _creature_name := ""

signal enemy_defeated(enemy: Node, camp_id: String)


@export var role_id: String = "yeu_binh"
@export var qi_reward: float = 38.0
var camp_id: String = ""
var home_pos: Vector3 = Vector3.ZERO
var aggro_radius: float = 22.0
var leash_radius: float = 36.0

@onready var visual_pivot: Node3D = $VisualPivot
@onready var ground_ring: MeshInstance3D = $GroundAnchorRing
@onready var status_label: Label3D = $StatusLabel

var world_spec: WorldSpec = null
var catalog: ModelCatalog = null
var stats: StatSheet = null
var posture: PostureComponent = null
var animator: CultivatorAnimator = null
var current_hp: float = 80.0
var is_flying: bool = false

var _hover_clearance: float = 3.5
var _grounded_crash_timer: float = 0.0
var _atk_cd: float = 0.0
var _knockback: Vector3 = Vector3.ZERO
var _player: Node3D = null
var _ground_mark: int = ElementalResonance.Element.NONE
var _ground_mark_timer: float = 0.0
var _bob_t: float = 0.0
var _wing_l: Node3D = null
var _wing_r: Node3D = null
var _spin_node: Node3D = null
var _patrol_angle: float = 0.0

func _ready() -> void:
	add_to_group("enemy")
	_bob_t = randf() * TAU
	posture = PostureComponent.new()
	add_child(posture)
	posture.posture_broken.connect(_on_posture_broken)
	posture.posture_recovered.connect(_on_posture_recovered)
	_player = get_tree().get_first_node_in_group("player") as Node3D

func setup_3d_enemy(new_role: String, p_spec: WorldSpec, p_catalog: ModelCatalog, piece := "") -> void:
	role_id = new_role
	if role_id.ends_with("_boss") or role_id in ["truc_vuong", "yeu_soai"]:
		add_to_group("grass_boss")
	world_spec = p_spec
	catalog = p_catalog

	stats = StatSheet.for_enemy_role(GameState.realm_tier, GameState.sub_tier, role_id, GameState.realms_data)
	current_hp = stats.max_hp
	posture.setup(stats.max_posture)

	var roles: Dictionary = GameState.realms_data.get("enemy_roles", {})
	var rdict: Dictionary = roles.get(role_id, {})
	is_flying = bool(rdict.get("flying", false))

	for c in visual_pivot.get_children():
		c.queue_free()
	_wing_l = null
	_wing_r = null
	_spin_node = null
	if home_pos == Vector3.ZERO:
		home_pos = global_position
	_patrol_angle = randf() * TAU

	_creature = null
	_creature_name = ""
	var species := role_id.trim_suffix("_boss")
	if ModelCatalog.SLOT_PATHS.has("beast_"+species):
		var span := 5.3 if role_id.ends_with("_boss") else 2.9
		_creature = catalog.mythical(species,span)
		visual_pivot.add_child(_creature)
		ground_ring.visible = false
		status_label.position.y = AssetDropRegistry.bounds_of(_creature).size.y+0.6
		_hover_clearance = 2.8 if is_flying else 0.05
		if is_flying:
			_setup_enemy_ring()
		global_position.y = _sample_ground(global_position.x,global_position.z)+_hover_clearance
		_refresh_overhead_label()
		return
	if not piece.is_empty() and not _local_enemy() and _build_creature(piece):
		_refresh_overhead_label()
		return

	# Legacy zones keep their original rigs.
	match role_id:
		"truc_yeu_lang", "truc_vuong":
			var wscale := 1.75 if role_id == "truc_vuong" else 1.15
			visual_pivot.add_child(catalog.spawn_raw(&"enemy_bamboo_wolf", wscale))
			ground_ring.visible = false
			global_position.y = _sample_ground(global_position.x, global_position.z) + 0.05
		"huyet_kiem_linh", "kiem_ma_boss":
			var sscale := 1.75 if role_id == "kiem_ma_boss" else 1.10
			var sw := catalog.spawn_raw(&"enemy_blood_sword", sscale)
			visual_pivot.add_child(sw)
			_spin_node = sw
			_hover_clearance = 2.6 if role_id == "kiem_ma_boss" else 2.1
			_setup_enemy_ring()
			global_position.y = _sample_ground(global_position.x, global_position.z) + _hover_clearance
		"tinh_mang":
			var wyrm := catalog.spawn_raw(&"enemy_void_wyrm", 1.25)
			visual_pivot.add_child(wyrm)
			_hover_clearance = 4.2
			_setup_enemy_ring()
			global_position.y = _sample_ground(global_position.x, global_position.z) + _hover_clearance
		"co_than_anh", "tinh_hoang_boss":
			var gscale := 1.85 if role_id == "tinh_hoang_boss" else 1.20
			var god := catalog.spawn_raw(&"enemy_ancient_god", gscale)
			visual_pivot.add_child(god)
			_hover_clearance = 4.0 if role_id == "tinh_hoang_boss" else 3.2
			_setup_enemy_ring()
			global_position.y = _sample_ground(global_position.x, global_position.z) + _hover_clearance
		_:
			if is_flying:
				_build_3d_phi_yeu_mesh()
				_setup_enemy_ring()
				var gh := _sample_ground(global_position.x, global_position.z)
				global_position.y = gh + _hover_clearance
			else:
				var scale_m := 1.32 if (role_id == "yeu_soai" or role_id == "tran_gioi_boss") else 1.0
				var rig := catalog.spawn_normalized(&"enemy_walker", scale_m)
				visual_pivot.add_child(rig)
				animator = CultivatorAnimator.new()
				add_child(animator)
				animator.attach_to_rig(rig, true, false)
				ground_ring.visible = false
				global_position.y = _sample_ground(global_position.x, global_position.z) + 0.05

	_refresh_overhead_label()

# Keep locally assigned enemy models ahead of the province defaults.
func _local_enemy() -> bool:
	match role_id:
		"truc_yeu_lang", "truc_vuong":
			return AssetDropRegistry.has_drop(&"enemy_bamboo_wolf")
		"huyet_kiem_linh", "kiem_ma_boss":
			return AssetDropRegistry.has_drop(&"enemy_blood_sword")
		"tinh_mang":
			return AssetDropRegistry.has_drop(&"enemy_void_wyrm")
		"co_than_anh", "tinh_hoang_boss":
			return AssetDropRegistry.has_drop(&"enemy_ancient_god")
	return is_flying and AssetDropRegistry.has_drop(&"phi_yeu_body")

func _build_creature(piece: String) -> bool:
	var span := 3.15 if is_in_group("grass_boss") else 1.84
	# data/decor.json can give a creature a sculpted library look.
	_creature = catalog.decor.creature_look(piece,span)
	if not _creature:
		_creature = catalog.viet.make(piece,span)
	if not _creature:
		return false
	_creature_name = CREATURE_NAMES[piece]
	# Some of the atlas meshes are authored in profile.
	match piece:
		"carp","boar","river_dragon","nine_tails","harpy":
			_creature.rotation_degrees.y = -60.0
		"green_serpent","hydra":
			_creature.rotation_degrees.y = 68.0
	visual_pivot.add_child(_creature)
	status_label.position.y = AssetDropRegistry.bounds_of(_creature).size.y+0.6
	if is_flying:
		_hover_clearance = 2.6 if role_id == "kiem_ma_boss" else 3.1
		_setup_enemy_ring()
	else:
		ground_ring.visible = false
	global_position.y = _sample_ground(global_position.x,global_position.z) + (_hover_clearance if is_flying else 0.05)
	return true

# The library sculpts have no skeleton. Animate only the presentation pivot.
func _move_creature() -> void:
	var stride := minf(Vector2(velocity.x,velocity.z).length()/3.2,1.0)
	var cycle := sin(_bob_t*2.0)
	var strike := smoothstep(1.02,1.29,_atk_cd)
	visual_pivot.position.y = 0.0 if is_flying else absf(cycle)*0.095*stride
	if _creature is MythicRig:
		var leap := clampf((_pounce-3.3)*2.5,0.0,1.0)
		(_creature as MythicRig).pose(_bob_t/4.8,stride,maxf(leap,strike))
		if not is_flying:
			visual_pivot.position.y += sin(leap*PI)*0.52
	visual_pivot.position.z = strike*0.31
	visual_pivot.rotation.x = sin(_bob_t)*0.019+cycle*0.046*stride+strike*0.16
	visual_pivot.rotation.z = cos(_bob_t)*0.045*stride


func _build_3d_phi_yeu_mesh() -> void:
	# High-Poly 9,472-tri Sculpted 3D Abyssal Spirit-Crane Demon (body + multi-feather articulated wings!)
	var body := catalog.spawn_raw(&"phi_yeu_body", 1.15)
	body.position = Vector3(0.0, 0.55, 0.0)
	visual_pivot.add_child(body)

	var lw_pivot := Node3D.new()
	lw_pivot.position = Vector3(-0.24, 0.92, 0.08)
	visual_pivot.add_child(lw_pivot)
	lw_pivot.add_child(catalog.spawn_raw(&"phi_yeu_wing_l", 1.15))
	_wing_l = lw_pivot

	var rw_pivot := Node3D.new()
	rw_pivot.position = Vector3(0.24, 0.92, 0.08)
	visual_pivot.add_child(rw_pivot)
	rw_pivot.add_child(catalog.spawn_raw(&"phi_yeu_wing_r", 1.15))
	_wing_r = rw_pivot

func _setup_enemy_ring() -> void:
	ground_ring.mesh = FX.ring_mesh(0.88, 0.026)
	ground_ring.rotation = Vector3.ZERO
	ground_ring.material_override = FX.material(Color("#fb4868"))
	ground_ring.visible = true

func _sample_ground(wx: float, wz: float) -> float:
	if world_spec == null:
		return 0.0
	var h := world_spec.sample_walkable_height(wx, wz)
	if is_flying and world_spec.has_void() and h < -15.0:
		return 1.5 # Hover freely across outer space between shattered islands!
	return h

func _physics_process(delta: float) -> void:
	_bob_t += delta * 4.8
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_knockback = _knockback.move_toward(Vector3.ZERO, 24.0 * delta)

	if _creature:
		_move_creature()
	if _wing_l and _wing_r:
		var flap := sin(_bob_t * 2.2) * 32.0
		_wing_l.rotation_degrees.z = -flap
		_wing_r.rotation_degrees.z = flap
	if _spin_node:
		_spin_node.rotate_y(delta * 2.4)

	if _ground_mark_timer > 0.0:
		_ground_mark_timer -= delta
		if _ground_mark_timer <= 0.0:
			_ground_mark = ElementalResonance.Element.NONE
			_refresh_overhead_label()

	if _grounded_crash_timer > 0.0:
		_grounded_crash_timer = maxf(0.0, _grounded_crash_timer - delta)

	if posture.is_broken:
		velocity = _knockback
		if not is_on_floor():
			velocity.y -= 26.0 * delta
		move_and_slide()
		_update_ground_ring()
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return

	var to_player := _player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist_xz := flat.length()
	var dist_home := Vector2(global_position.x - home_pos.x, global_position.z - home_pos.z).length()

	# Territorial patrol when player is outside aggro range (keeps camps alive across huge maps!)
	var target_move := flat
	var chasing := dist_xz <= aggro_radius and dist_home <= leash_radius
	_pounce = maxf(0,_pounce-delta)
	if _creature is MythicRig and chasing and _pounce<=0 and dist_xz>4.0 and dist_xz<8.0:
		_pounce = 3.7
	var rush := 2.6 if chasing and _pounce>3.3 else 1.0
	if not chasing:
		_patrol_angle += delta * (0.55 if is_flying else 0.35)
		var patrol_pt := home_pos + Vector3(cos(_patrol_angle) * 4.5, 0.0, sin(_patrol_angle) * 4.5)
		target_move = Vector3(patrol_pt.x - global_position.x, 0.0, patrol_pt.z - global_position.z)
	var t_len := target_move.length()

	if t_len > 0.25:
		var target_yaw := atan2(target_move.x, target_move.z)
		visual_pivot.rotation.y = lerp_angle(visual_pivot.rotation.y, target_yaw, delta * 8.0)

	if is_flying and _grounded_crash_timer <= 0.0:
		var gnd_y := _sample_ground(global_position.x, global_position.z)
		var desired_y := gnd_y + _hover_clearance + sin(_bob_t) * 0.32
		var vy := clampf((desired_y - global_position.y) * 5.0, -8.0, 8.0)
		var spd := 5.6*rush if chasing else 2.4
		if (chasing and dist_xz > 2.6) or (not chasing and t_len > 0.8):
			var dir := target_move.normalized()
			velocity = Vector3(dir.x * spd + _knockback.x, vy, dir.z * spd + _knockback.z)
		else:
			velocity = Vector3(_knockback.x, vy, _knockback.z)
			if chasing and _atk_cd <= 0.0 and absf(to_player.y) <= 4.2 and _player.has_method("take_damage"):
				_atk_cd = 1.4
				_player.take_damage(stats.atk)
	else:
		var base_spd := 4.8 if role_id == "truc_yeu_lang" else (3.6 if role_id == "yeu_binh" else 3.2)
		var spd := base_spd*rush if chasing else 1.8
		if (chasing and dist_xz > 1.85) or (not chasing and t_len > 0.8):
			var dir := target_move.normalized()
			velocity.x = dir.x * spd + _knockback.x
			velocity.z = dir.z * spd + _knockback.z
		else:
			velocity.x = _knockback.x
			velocity.z = _knockback.z
			if chasing and _atk_cd <= 0.0 and absf(to_player.y) <= 2.2 and _player.has_method("take_damage"):
				_atk_cd = 1.3
				if animator:
					animator.play_attack()
				_player.take_damage(stats.atk)
		if not is_on_floor():
			velocity.y -= 24.0 * delta
		else:
			velocity.y = 0.0
		if animator:
			animator.update_pose(Vector2(velocity.x, velocity.z).length(), false, "ground", false, delta)

	move_and_slide()
	_update_ground_ring()

func _update_ground_ring() -> void:
	if is_flying and ground_ring.visible:
		var raw_h := world_spec.sample_walkable_height(global_position.x, global_position.z) if world_spec else 0.0
		if world_spec != null and world_spec.has_void() and raw_h < -15.0:
			ground_ring.visible = false
			return
		ground_ring.global_position = Vector3(global_position.x, raw_h + 0.08, global_position.z)

func receive_combat_hit(
	attacker_stats: StatSheet,
	skill_mult: float,
	base_posture: float,
	plane_k: float,
	hit_element: int,
	is_aerial_hit: bool,
	hit_dir: Vector3
) -> void:
	var resonance_mult := 1.0
	var reaction: Dictionary = {}

	if not is_aerial_hit and hit_element != ElementalResonance.Element.NONE:
		_ground_mark = hit_element
		_ground_mark_timer = ElementalResonance.MARK_DURATION
	elif is_aerial_hit and _ground_mark != ElementalResonance.Element.NONE:
		reaction = ElementalResonance.check_dual_plane_reaction(_ground_mark, hit_element)
		if not reaction.is_empty():
			resonance_mult = float(reaction.get("resonance_mult", 1.25))
			_ground_mark = ElementalResonance.Element.NONE
			_ground_mark_timer = 0.0

	var res := DamagePipeline.compute_hit(attacker_stats, stats, skill_mult, base_posture, plane_k, posture.is_broken, resonance_mult)
	var total_dmg: float = float(res["damage"])
	if not reaction.is_empty():
		total_dmg += roundf(attacker_stats.atk * float(reaction.get("bonus_atk_mult", 0.0)))

	current_hp -= total_dmg
	_knockback = Vector3(hit_dir.x, 0.0, hit_dir.z) * (4.2 if not posture.has_posture_bar() else 1.8)

	var sr := get_tree().current_scene
	if sr:
		var num_col := Color(1.0, 0.85, 0.25) if bool(res["is_crit"]) else (Color(1.0, 0.65, 0.25) if posture.is_broken else Color.WHITE)
		var txt := "%d!" % int(total_dmg) if bool(res["is_crit"]) else "%d" % int(total_dmg)
		FloatingText3D.spawn(sr, global_position, txt, num_col, 44 if bool(res["is_crit"]) else 34)

	if posture.has_posture_bar():
		posture.apply_posture_damage(float(res["posture_damage"]))

	if not reaction.is_empty():
		var rname := String(reaction.get("name", "Cộng Hưởng"))
		Events.dual_resonance_triggered.emit(String(reaction["id"]), rname, global_position)
		if sr:
			FloatingText3D.spawn(sr, global_position + Vector3(0, 0.6, 0), rname, reaction.get("color", Color.CYAN), 38)
		if reaction.has("posture_pct_burst") and posture.has_posture_bar():
			posture.apply_posture_pct_burst(float(reaction["posture_pct_burst"]))
		if reaction.has("heal_max_hp_pct"):
			GameState.heal_pct(float(reaction["heal_max_hp_pct"]))
		if reaction.has("flight_qi_restore"):
			GameState.restore_flight_qi(float(reaction["flight_qi_restore"]))

	_refresh_overhead_label()

	if current_hp <= 0.0:
		var mult_qi := 1.0 if role_id in ["yeu_binh", "truc_yeu_lang"] else (1.5 if is_flying else 3.0)
		GameState.add_qi(qi_reward * mult_qi)
		GameState.spirit_stones += int(10 * mult_qi)
		GameState.add_pressure(10.0)
		enemy_defeated.emit(self, camp_id)
		queue_free()

func _on_posture_broken() -> void:
	Events.enemy_posture_broken.emit(self, global_position)
	Events.camera_trauma_requested.emit(0.45)
	Events.hitstop_requested.emit(0.05, 0.08)
	GameState.add_pressure(20.0)
	var sr := get_tree().current_scene
	if sr:
		FloatingText3D.spawn(sr, global_position + Vector3(0, 0.85, 0), "PHÁ THẾ!", Color(1.0, 0.78, 0.2), 48)

	if is_flying:
		_grounded_crash_timer = PostureComponent.STAGGER_DURATION
		current_hp -= roundf(stats.max_hp * 0.22)
		var gnd_y := _sample_ground(global_position.x, global_position.z)
		var tw := create_tween()
		tw.tween_property(self, "global_position:y", gnd_y + 0.15, 0.22).set_ease(Tween.EASE_IN)
		if sr:
			FX.spawn(sr, Vector3(global_position.x, gnd_y + 0.12, global_position.z), FX.Shape.IMPACT, 4.2, 0.45, Color(1.0, 0.55, 0.25))

	_refresh_overhead_label()

func _on_posture_recovered() -> void:
	_refresh_overhead_label()

func _refresh_overhead_label() -> void:
	if status_label == null or stats == null:
		return
	var roles: Dictionary = GameState.realms_data.get("enemy_roles", {})
	var title := String(roles.get(role_id, {}).get("name", role_id))
	if not _creature_name.is_empty():
		title = ("Thủ lĩnh · " if is_in_group("grass_boss") else "")+_creature_name
	var mark_str := " [Băng Ấn]" if _ground_mark == ElementalResonance.Element.ICE else ""
	if posture.has_posture_bar():
		var p_str := "PHÁ THẾ!" if posture.is_broken else "Hộ Thể %d/%d" % [int(posture.current_posture), int(posture.max_posture)]
		status_label.text = "%s%s\nHP %d/%d | %s" % [title, mark_str, maxi(0, int(current_hp)), int(stats.max_hp), p_str]
		status_label.modulate = Color(1.0, 0.78, 0.25) if posture.is_broken else (Color(0.85, 0.65, 1.0) if is_flying else Color(1.0, 0.88, 0.75))
	else:
		status_label.text = "%s%s\nHP %d/%d" % [title, mark_str, maxi(0, int(current_hp)), int(stats.max_hp)]
		status_label.modulate = Color(0.95, 0.95, 0.95)
