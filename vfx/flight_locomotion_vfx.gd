class_name FlightLocomotionVFX
extends Node3D

const FX := preload("res://vfx/spell_volume.gd")
## 100% SEPARATED Flight Traversal & Locomotion VFX (distinct from Combat Skill Cast VFX!):
## 1. Tier 0-2 (Dẫn Khí -> Kết Linh): 8,280-tri Sculpted Sect Flying Sword under boots + delicate jade wind ribbon.
## 2. Tier 3 (Hóa Anh): HH3D Đạp Không Bộ Hành — translucent Lotus Spatial Ripples under every boot step!
## 3. Tier 4-5 (Thông Huyền / Vấn Đạo): Rotating golden Elder Dao Halo + 3D Spatial Rift Portals!


var _underfoot_sword: Node3D = null
var _sword_mesh_holder: Node3D = null
var _sword_glow_light: OmniLight3D = null
var _wind_trail: GPUParticles3D = null
var _dao_halo: MeshInstance3D = null
var _current_sword_slot: StringName = &""

func _ready() -> void:
	_build_underfoot_flying_sword()
	_build_wind_ribbon_trail()
	_build_elder_dao_halo()
	Events.build_changed.connect(_on_build_changed)

func _on_build_changed(sect_dict: Dictionary, _summary: String) -> void:
	var sid := String(sect_dict.get("id", "thai_thanh_kiem_cac"))
	_swap_underfoot_sword_model(ModelCatalog.weapon_slot_for_sect(sid), sect_dict)

func _build_underfoot_flying_sword() -> void:
	_underfoot_sword = Node3D.new()
	_underfoot_sword.name = "UnderfootFlyingSword"
	add_child(_underfoot_sword)

	_sword_mesh_holder = Node3D.new()
	_underfoot_sword.add_child(_sword_mesh_holder)

	_sword_glow_light = OmniLight3D.new()
	_sword_glow_light.light_color = Color(0.38, 0.96, 1.0)
	_sword_glow_light.light_energy = 1.9
	_sword_glow_light.omni_range = 5.0
	_underfoot_sword.add_child(_sword_glow_light)

	_swap_underfoot_sword_model(&"sword_thanh_lien", {})
	_underfoot_sword.visible = false

func _swap_underfoot_sword_model(slot: StringName, sect_dict: Dictionary) -> void:
	if _sword_mesh_holder == null or slot == _current_sword_slot:
		return
	_current_sword_slot = slot
	for c in _sword_mesh_holder.get_children():
		c.queue_free()

	var path := String(ModelCatalog.SLOT_PATHS.get(slot, "res://assets/models/xianxia/sword_thanh_lien.glb"))
	if ResourceLoader.exists(path):
		var ps := ResourceLoader.load(path) as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			# Sculpted sword is along +Y (handle at -0.5, tip at +1.7); lay flat forward along +Z beneath boots!
			inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			inst.position = Vector3(0.0, -0.05, -0.68)
			inst.scale = Vector3(1.55, 1.65, 1.55)
			_sword_mesh_holder.add_child(inst)

	if _sword_glow_light and not sect_dict.is_empty():
		var ac: Variant = sect_dict.get("outfit", {}).get("aura_col", [0.38, 0.96, 1.0])
		if ac is Array and ac.size() >= 3:
			_sword_glow_light.light_color = Color(float(ac[0]), float(ac[1]), float(ac[2]))

func _build_wind_ribbon_trail() -> void:
	_wind_trail = GPUParticles3D.new()
	_wind_trail.amount = 24
	_wind_trail.lifetime = 0.42
	_wind_trail.emitting = false
	_wind_trail.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 12, 24))
	_wind_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.08, 0.65)
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, 0.25, 0)
	pm.scale_min = 0.05
	pm.scale_max = 0.14
	var grad := Gradient.new()
	grad.set_color(0, Color(0.45, 1.85, 2.0, 0.75))
	grad.set_color(1, Color(0.85, 0.95, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_wind_trail.process_material = pm

	var q := SphereMesh.new()
	q.radius = 0.12
	q.height = 0.24
	q.radial_segments = 6
	q.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wind_trail.draw_pass_1 = q
	_wind_trail.material_override = mat
	add_child(_wind_trail)

func _build_elder_dao_halo() -> void:
	_dao_halo = MeshInstance3D.new()
	_dao_halo.mesh = FX.ring_mesh(1.0,0.035)
	_dao_halo.position = Vector3(0,1.45,-0.45)
	_dao_halo.rotation.x = PI / 2
	_dao_halo.material_override = FX.material(Color("#ffcd62"))
	_dao_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dao_halo.visible = false
	add_child(_dao_halo)

func sync_flight_visuals(is_aerial: bool, flight_mode: String, realm_tier: int, facing_yaw: float) -> void:
	var is_sword_surf := is_aerial and (flight_mode == "sword_surf")
	var is_elder := realm_tier >= 4

	if _underfoot_sword:
		_underfoot_sword.visible = is_sword_surf
		_underfoot_sword.rotation.y = facing_yaw
	if _wind_trail:
		_wind_trail.emitting = is_aerial
	if _dao_halo:
		_dao_halo.visible = is_elder and is_aerial
		_dao_halo.rotation.y = facing_yaw

func spawn_air_step_ripple(foot_world_pos: Vector3, realm_tier: int) -> void:
	var sr := get_tree().current_scene
	if sr == null:
		return
	FX.spawn(sr, foot_world_pos, FX.Shape.SEAL, 1.85 if realm_tier < 5 else 2.45, 0.68, Color("#77dfee"))

func spawn_spatial_rift_pair(entry_pos: Vector3, exit_pos: Vector3, dir_xz: Vector3, realm_tier: int) -> void:
	var sr := get_tree().current_scene
	if sr == null:
		return
	var yaw := atan2(dir_xz.x, dir_xz.z)
	_spawn_one_rift(sr, entry_pos + Vector3(0.0, 1.15, 0.0), yaw, realm_tier, 0.85)
	_spawn_one_rift(sr, exit_pos + Vector3(0.0, 1.15, 0.0), yaw, realm_tier, 1.05)
	spawn_air_step_ripple(exit_pos, realm_tier)

func _spawn_one_rift(sr: Node, pos: Vector3, yaw: float, realm_tier: int, dur: float) -> void:
	var tint := Color("#d496ff") if realm_tier >= 5 else Color("#8472f4")
	var portal := FX.spawn(sr, pos, FX.Shape.RIFT, 3.6, dur, tint)
	portal.rotation.y = yaw
