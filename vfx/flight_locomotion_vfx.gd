class_name FlightLocomotionVFX
extends Node3D
## 100% SEPARATED Flight Traversal & Locomotion VFX (distinct from Combat Skill Cast VFX!):
## 1. Tier 0-2 (Dẫn Khí -> Kết Linh): 8,280-tri Sculpted Sect Flying Sword under boots + delicate jade wind ribbon.
## 2. Tier 3 (Hóa Anh): HH3D Đạp Không Bộ Hành — translucent Lotus Spatial Ripples under every boot step!
## 3. Tier 4-5 (Thông Huyền / Vấn Đạo): Rotating golden Elder Dao Halo + 3D Spatial Rift Portals!

const AIR_STEP_SHADER := preload("res://shaders/air_step_ripple.gdshader")
const DAO_HALO_SHADER := preload("res://shaders/dao_halo_ring.gdshader")
const SPATIAL_RIFT_SHADER := preload("res://shaders/spatial_rift_portal.gdshader")

var _underfoot_sword: Node3D = null
var _sword_mesh_holder: Node3D = null
var _sword_glow_light: OmniLight3D = null
var _wind_trail: GPUParticles3D = null
var _dao_halo: MeshInstance3D = null
var _active_ripples: Array[Dictionary] = []
var _active_rifts: Array[Dictionary] = []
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

	var q := QuadMesh.new(); q.size = Vector2(0.20, 0.20)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wind_trail.draw_pass_1 = q
	_wind_trail.material_override = mat
	add_child(_wind_trail)

func _build_elder_dao_halo() -> void:
	_dao_halo = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4)
	_dao_halo.mesh = q
	_dao_halo.position = Vector3(0.0, 1.45, -0.45)
	var mat := ShaderMaterial.new()
	mat.shader = DAO_HALO_SHADER
	_dao_halo.material_override = mat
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
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	var sz := 1.85 if realm_tier < 5 else 2.45
	q.size = Vector2(sz, sz)
	mi.mesh = q
	mi.rotation_degrees = Vector3(-90.0, randf_range(0.0, 360.0), 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = AIR_STEP_SHADER
	if realm_tier >= 5:
		mat.set_shader_parameter("primary_col", Color(0.65, 0.85, 1.0))
		mat.set_shader_parameter("gold_col", Color(1.0, 0.88, 0.35))
		mat.set_shader_parameter("hdr_intensity", 2.6)
	elif realm_tier >= 4:
		mat.set_shader_parameter("primary_col", Color(0.45, 0.96, 1.0))
		mat.set_shader_parameter("gold_col", Color(1.0, 0.90, 0.50))
		mat.set_shader_parameter("hdr_intensity", 2.3)
	mi.material_override = mat
	sr.add_child(mi)
	mi.global_position = foot_world_pos - Vector3(0.0, 0.05, 0.0)
	_active_ripples.append({"node": mi, "mat": mat, "t": 0.0, "dur": 0.92})

func spawn_spatial_rift_pair(entry_pos: Vector3, exit_pos: Vector3, dir_xz: Vector3, realm_tier: int) -> void:
	var sr := get_tree().current_scene
	if sr == null:
		return
	var yaw := atan2(dir_xz.x, dir_xz.z)
	_spawn_one_rift(sr, entry_pos + Vector3(0.0, 1.15, 0.0), yaw, realm_tier, 0.85)
	_spawn_one_rift(sr, exit_pos + Vector3(0.0, 1.15, 0.0), yaw, realm_tier, 1.05)
	spawn_air_step_ripple(exit_pos, realm_tier)

func _spawn_one_rift(sr: Node, pos: Vector3, yaw: float, realm_tier: int, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	var h := 3.6 if realm_tier >= 5 else 2.9
	q.size = Vector2(h * 0.72, h)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = SPATIAL_RIFT_SHADER
	mat.set_shader_parameter("open_amount", 0.05)
	mat.set_shader_parameter("hdr_intensity", 3.4 if realm_tier >= 5 else 2.8)
	mi.material_override = mat
	sr.add_child(mi)
	mi.global_position = pos
	mi.rotation.y = yaw + deg_to_rad(28.0)

	var light := OmniLight3D.new()
	light.light_color = Color(0.55, 0.75, 1.0)
	light.light_energy = 3.5
	light.omni_range = 8.0
	mi.add_child(light)
	_active_rifts.append({"node": mi, "mat": mat, "light": light, "t": 0.0, "dur": dur})

func _process(delta: float) -> void:
	for i in range(_active_ripples.size() - 1, -1, -1):
		var r: Dictionary = _active_ripples[i]
		r["t"] = float(r["t"]) + delta
		var p := clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var node: Node3D = r["node"]
		if not is_instance_valid(node) or p >= 1.0:
			if is_instance_valid(node):
				node.queue_free()
			_active_ripples.remove_at(i)
		else:
			(r["mat"] as ShaderMaterial).set_shader_parameter("progress", p)

	for i in range(_active_rifts.size() - 1, -1, -1):
		var rf: Dictionary = _active_rifts[i]
		rf["t"] = float(rf["t"]) + delta
		var p := clampf(float(rf["t"]) / float(rf["dur"]), 0.0, 1.0)
		var node: Node3D = rf["node"]
		if not is_instance_valid(node) or p >= 1.0:
			if is_instance_valid(node):
				node.queue_free()
			_active_rifts.remove_at(i)
		else:
			var open_val: float = smoothstep(0.0, 0.20, p) if p < 0.20 else (1.0 if p < 0.65 else 1.0 - smoothstep(0.65, 1.0, p))
			(rf["mat"] as ShaderMaterial).set_shader_parameter("open_amount", open_val)
			var l: OmniLight3D = rf["light"]
			if is_instance_valid(l):
				l.light_energy = 3.5 * open_val
