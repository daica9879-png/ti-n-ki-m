class_name SpiritBladeProjectile
extends Node3D

const TEX_SEAL := preload("res://assets/vfx/vfx_sky_seal_array.png")

var _owner_node: Node3D = null
var _orbit_offset: Vector3 = Vector3.ZERO
var _hover_time: float = 0.25
var _target_pos: Vector3 = Vector3.ZERO
var _target_node: Node3D = null
var _speed: float = 28.0
var _damage_mult: float = 0.34
var _posture_base: float = 4.0
var _element: int = ElementalResonance.Element.LIGHTNING
var _launched: bool = false
var _hit_done: bool = false
var _elapsed: float = 0.0
var _mesh: Node3D = null
var _trail: GPUParticles3D = null

static func spawn(
	parent: Node,
	owner_node: Node3D,
	orbit_offset: Vector3,
	hover_delay: float,
	target_node: Node3D,
	fallback_target: Vector3,
	dmg_mult: float,
	posture_base: float,
	element: int
) -> SpiritBladeProjectile:
	var b := SpiritBladeProjectile.new()
	b._owner_node = owner_node
	b._orbit_offset = orbit_offset
	b._hover_time = hover_delay
	b._target_node = target_node
	b._target_pos = fallback_target
	b._damage_mult = dmg_mult
	b._posture_base = posture_base
	b._element = element

	# Use our real 8,280-tri sculpted Thanh Lien / Sect Phi Kiem 3D model!
	var sid := String(GameState.builder.sect_id) if GameState.builder else "thai_thanh_kiem_cac"
	var spath := String(ModelCatalog.SLOT_PATHS.get(ModelCatalog.weapon_slot_for_sect(sid), "res://assets/models/xianxia/sword_thanh_lien.glb"))
	var blade_holder := Node3D.new()
	if ResourceLoader.exists(spath):
		var sw := (ResourceLoader.load(spath) as PackedScene).instantiate() as Node3D
		sw.rotation_degrees = Vector3(-90.0, 0.0, 0.0) # Point blade tip along -Z (look_at forward)
		sw.scale = Vector3.ONE * 0.92
		blade_holder.add_child(sw)
	b.add_child(blade_holder)
	b._mesh = blade_holder

	# Glowing ribbon-like trail sparks
	var trail := GPUParticles3D.new()
	trail.amount = 18
	trail.lifetime = 0.25
	trail.visibility_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 16, 24))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 15.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.07
	pm.scale_max = 0.16
	var grad := Gradient.new()
	grad.set_color(0, Color(0.8, 2.2, 2.5, 1.0))
	grad.set_color(1, Color(0.2, 0.6, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	trail.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tmat.billboard_keep_scale = true
	tmat.vertex_color_use_as_albedo = true
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail.draw_pass_1 = q
	trail.material_override = tmat
	b.add_child(trail)
	b._trail = trail

	parent.add_child(b)
	if owner_node and is_instance_valid(owner_node):
		b.global_position = owner_node.global_position + orbit_offset
	return b

func _process(delta: float) -> void:
	if _hit_done:
		return
	_elapsed += delta
	if not _launched:
		if _owner_node and is_instance_valid(_owner_node):
			var rot_offset := _orbit_offset.rotated(Vector3.UP, _elapsed * 3.5)
			global_position = _owner_node.global_position + rot_offset
		var aim_pos := _get_live_target_pos()
		if global_position.distance_squared_to(aim_pos) > 0.05:
			look_at(aim_pos, Vector3.UP)
		if _elapsed >= _hover_time:
			_launched = true
			_target_pos = aim_pos
	else:
		var aim_pos := _get_live_target_pos()
		var dir := aim_pos - global_position
		var dist := dir.length()
		var step := _speed * delta
		if dist <= maxf(0.85, step):
			global_position = aim_pos
			_detonate()
		else:
			dir /= dist
			global_position += dir * step
			look_at(global_position + dir, Vector3.UP)

func _get_live_target_pos() -> Vector3:
	if _target_node != null and is_instance_valid(_target_node):
		return _target_node.global_position + Vector3(0.0, 0.7, 0.0)
	return _target_pos

func _detonate() -> void:
	_hit_done = true
	if _mesh:
		_mesh.visible = false
	if _trail:
		_trail.emitting = false

	var scene_root := get_tree().current_scene
	if scene_root:
		FlipbookBurst3D.spawn(
			scene_root,
			global_position,
			TEX_SEAL,
			2.6,
			0.42,
			Color(0.55, 0.98, 1.0),
			2.3,
			true,
			false,
			0.65,
			1.15,
			1,
			false,
			1.4
		)

	# Deal AOE hit in 1.9m impact radius
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and is_instance_valid(node):
			var d := (node as Node3D).global_position.distance_to(global_position)
			if d <= 2.1 and node.has_method("receive_combat_hit"):
				var hit_dir := ((node as Node3D).global_position - global_position).normalized()
				node.receive_combat_hit(
					GameState.player_stats,
					_damage_mult,
					_posture_base,
					DamagePipeline.PLANE_K_AERIAL,
					_element,
					true,
					hit_dir
				)

	await get_tree().create_timer(0.28).timeout
	if is_instance_valid(self):
		queue_free()
