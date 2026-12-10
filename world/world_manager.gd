class_name WorldManager
extends Node3D
## Orchestrates Expanded 3x–6x Multi-Map Worlds, 3D Teleport Portals,
## Dynamic Spatial Monster Ecology (WorldEncounterDirector),
## Cinematic HH3D Lighting (Volumetric Fog + SSAO + SSIL + ACES + PSSM Shadows),
## and [F8] Graphics Quality Preset Switching!

const ZONES_PATH := "res://data/zones.json"
const COSMIC_SKY_SHADER := preload("res://shaders/cosmic_nebula_sky.gdshader")

var zones_data: Dictionary = {}
var zones_by_id: Dictionary = {}
var current_zone_id: String = ""
var current_zone_dict: Dictionary = {}
var enforce_realm_gate: bool = false
var high_graphics_preset: bool = false # Default Balanced HH3D (fast Intel UHD FPS + Mist Ribbons/God Rays; [F8] toggles Ultra Volumetric+SSAO!)

var world_spec: WorldSpec = null
var model_catalog: ModelCatalog = null
var player: CharacterBody3D = null
var aerial_skills: AerialSkills = null
var beast_tide: Node = null
var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var encounter_director: WorldEncounterDirector = null
var atmosphere: AtmosphereDirector = null

var _zone_root: Node3D = null
var _streamer: XianxiaWorldStreamer = null
var _portals_by_id: Dictionary = {}
var _transition_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _fade_label: Label = null
var _is_transitioning: bool = false

func setup(
	p_spec: WorldSpec,
	p_catalog: ModelCatalog,
	p_player: CharacterBody3D,
	p_skills: AerialSkills,
	p_tide: Node,
	p_env: WorldEnvironment,
	p_sun: DirectionalLight3D
) -> void:
	world_spec = p_spec
	model_catalog = p_catalog
	player = p_player
	aerial_skills = p_skills
	beast_tide = p_tide
	world_env = p_env
	sun_light = p_sun

	_load_zones_json()
	_build_transition_overlay()

	encounter_director = WorldEncounterDirector.new()
	encounter_director.name = "WorldEncounterDirector"
	add_child(encounter_director)
	encounter_director.setup(world_spec, model_catalog, player)

	atmosphere = AtmosphereDirector.new()
	atmosphere.name = "AtmosphereDirector"
	add_child(atmosphere)
	atmosphere.setup(world_env, sun_light, player)

func _load_zones_json() -> void:
	zones_by_id.clear()
	if FileAccess.file_exists(ZONES_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ZONES_PATH))
		if parsed is Dictionary:
			zones_data = parsed
			for z in zones_data.get("zones", []):
				if z is Dictionary and z.has("id"):
					zones_by_id[String(z["id"])] = z

func get_all_zones() -> Array:
	return zones_data.get("zones", [])

func get_default_zone_id() -> String:
	return String(zones_data.get("default_zone", "thanh_truc_dong_phu"))

func get_active_enemy_count() -> int:
	return encounter_director.get_active_enemy_count() if encounter_director != null else 0

func toggle_graphics_preset() -> bool:
	high_graphics_preset = not high_graphics_preset
	if encounter_director != null:
		encounter_director.max_active_enemies = 36 if high_graphics_preset else 24
	if not current_zone_dict.is_empty():
		_apply_environment(current_zone_dict.get("environment", {}))
	Events.graphics_quality_changed.emit(high_graphics_preset)
	Events.notification_pushed.emit("Đồ Họa HH3D: CAO (Volumetric Fog + SSAO + 36 Quái)" if high_graphics_preset else "Đồ Họa: TRUNG BÌNH (Tối ưu FPS Intel UHD · 24 Quái)")
	return high_graphics_preset

func _build_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 90
	add_child(_transition_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.05, 0.11, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_fade_rect)

	_fade_label = Label.new()
	_fade_label.set_anchors_preset(Control.PRESET_CENTER)
	_fade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_label.offset_left = -360
	_fade_label.offset_right = 360
	_fade_label.offset_top = -36
	_fade_label.offset_bottom = 36
	_fade_label.add_theme_font_size_override("font_size", 28)
	_fade_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.62, 0.0))
	_transition_layer.add_child(_fade_label)

func load_zone_immediate(zone_id: String, arrival_portal_id: String = "") -> bool:
	if not zones_by_id.has(zone_id):
		push_error("WorldManager: Unknown zone_id '%s'" % zone_id)
		return false

	var zdict: Dictionary = zones_by_id[zone_id]
	current_zone_id = zone_id
	current_zone_dict = zdict

	_clear_active_zone()

	world_spec.configure_for_zone(zdict)
	if aerial_skills:
		aerial_skills.world_spec = world_spec
	if beast_tide and beast_tide.has_method("bind_world"):
		beast_tide.bind_world(world_spec, model_catalog)

	_apply_environment(zdict.get("environment", {}))

	_zone_root = Node3D.new()
	_zone_root.name = "ActiveZone_%s" % zone_id
	add_child(_zone_root)

	var biome: String = String(zdict.get("biome", "cloud_peaks"))
	if biome == "cloud_peaks":
		_streamer = XianxiaWorldStreamer.new()
		_streamer.name = "XianxiaWorldStreamer"
		_zone_root.add_child(_streamer)
		_streamer.configure(world_spec, model_catalog, player)
	else:
		_streamer = null
		ZoneBuilder.build_zone(_zone_root, zdict, world_spec, model_catalog)

	_spawn_zone_portals(zdict)
	_place_player_for_zone(zdict, arrival_portal_id)

	if encounter_director != null:
		encounter_director.configure_zone(zdict)
	if atmosphere != null:
		atmosphere.on_zone_loaded(zdict)

	Events.portal_prompt_changed.emit(false, "", null)
	Events.zone_changed.emit(zone_id, zdict)
	Events.notification_pushed.emit("✦ %s [%s] — %d Ổ Quái & Linh Mạch ✦" % [
		String(zdict.get("name", zone_id)),
		String(zdict.get("size_label", "")),
		encounter_director.get_camp_count() if encounter_director else 0
	])
	return true

func travel_to_zone(zone_id: String, arrival_portal_id: String = "", min_realm_req: int = 0) -> void:
	if _is_transitioning or not zones_by_id.has(zone_id):
		return
	if enforce_realm_gate and GameState.realm_tier < min_realm_req:
		Events.notification_pushed.emit("Cổng bị phong ấn! Cần đạt Cảnh Giới tầng %d (hoặc tắt Khóa trong [N] Giới Đồ)." % (min_realm_req + 1))
		return

	_is_transitioning = true
	var target_name := String(zones_by_id[zone_id].get("name", zone_id))
	_fade_label.text = "✦ XÉ KHÔNG GIAN → %s ✦" % target_name.to_upper()

	var tw := create_tween().set_parallel(true)
	tw.tween_property(_fade_rect, "color:a", 0.94, 0.22)
	tw.tween_property(_fade_label, "theme_override_colors/font_color:a", 1.0, 0.22)
	await tw.finished

	load_zone_immediate(zone_id, arrival_portal_id)

	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.28)
	tw2.tween_property(_fade_label, "theme_override_colors/font_color:a", 0.0, 0.24)
	await tw2.finished
	_is_transitioning = false

func toggle_cloud_peaks_expansion() -> void:
	if _streamer != null and is_instance_valid(_streamer):
		var expanded := _streamer.toggle_expanded_world()
		Events.notification_pushed.emit("Quần Đảo Vân Tiêu Streaming 3×3 (512m)" if expanded else "Thu gọn lõi Vân Tiêu 1-Chunk")
	else:
		Events.notification_pushed.emit("Bấm [N] mở Giới Đồ Đa Giới để truyền tống giữa 8 thế giới!")

func hot_reload_aaa_models() -> int:
	var n := model_catalog.hot_reload_aaa_drops() if model_catalog else 0
	if player and player.has_method("rebuild_hero_visual"):
		player.call("rebuild_hero_visual")
	if current_zone_id != "":
		load_zone_immediate(current_zone_id, "")
	Events.notification_pushed.emit("🔄 Hot-Reload [O]: Đã nạp %d model .GLB AAA từ assets/aaa_drops/!" % n)
	return n

func _clear_active_zone() -> void:
	_portals_by_id.clear()
	_streamer = null
	if encounter_director != null:
		encounter_director.clear_zone()
	if _zone_root != null and is_instance_valid(_zone_root):
		_zone_root.queue_free()
		_zone_root = null
	var tree := get_tree()
	if tree:
		for n in tree.get_nodes_in_group("enemy"):
			if is_instance_valid(n):
				n.queue_free()

func _spawn_zone_portals(zdict: Dictionary) -> void:
	var portals_node := Node3D.new()
	portals_node.name = "TeleportPortals"
	_zone_root.add_child(portals_node)

	for pcfg in zdict.get("portals", []):
		if not (pcfg is Dictionary):
			continue
		var portal := AncientTeleportPortal.new()
		var pos_arr: Array = pcfg.get("pos", [0.0, 0.0])
		var px := float(pos_arr[0])
		var pz := float(pos_arr[1])
		var py := world_spec.sample_walkable_height(px, pz)
		portal.position = Vector3(px, py, pz)
		portal.rotation_degrees.y = float(pcfg.get("yaw", 0.0))
		portals_node.add_child(portal)
		portal.setup(pcfg, model_catalog)
		portal.portal_activated.connect(_on_portal_activated)
		_portals_by_id[portal.portal_id] = portal

func _on_portal_activated(portal: AncientTeleportPortal) -> void:
	travel_to_zone(portal.target_zone_id, portal.target_portal_id, portal.min_realm)

func _place_player_for_zone(zdict: Dictionary, arrival_portal_id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	var spawn_pos := Vector3.ZERO
	if arrival_portal_id != "" and _portals_by_id.has(arrival_portal_id):
		var p: AncientTeleportPortal = _portals_by_id[arrival_portal_id]
		spawn_pos = p.get_arrival_position()
		spawn_pos.y = world_spec.sample_walkable_height(spawn_pos.x, spawn_pos.z) + 0.25
	else:
		var sp: Array = zdict.get("default_spawn", [0.0, 2.0])
		var sx := float(sp[0])
		var sz := float(sp[1])
		spawn_pos = Vector3(sx, world_spec.sample_walkable_height(sx, sz) + 0.25, sz)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	if player.has_method("apply_zone_rules"):
		player.apply_zone_rules(zdict)

func _apply_environment(ecfg: Dictionary) -> void:
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		var sky := Sky.new()
		var sky_type := String(ecfg.get("sky_type", "procedural"))
		if sky_type == "panorama":
			var smat_cos := ShaderMaterial.new()
			smat_cos.shader = COSMIC_SKY_SHADER
			var tpath := String(ecfg.get("sky_texture", "res://assets/textures/sky_cosmic_nebula.png"))
			if ResourceLoader.exists(tpath):
				smat_cos.set_shader_parameter("nebula_tex", ResourceLoader.load(tpath) as Texture2D)
			smat_cos.set_shader_parameter("energy", 1.55)
			sky.sky_material = smat_cos
		else:
			var smat := ProceduralSkyMaterial.new()
			smat.sky_top_color = _arr_col(ecfg.get("sky_top", [0.15, 0.35, 0.58]))
			smat.sky_horizon_color = _arr_col(ecfg.get("sky_horizon", [0.92, 0.80, 0.64]))
			smat.ground_bottom_color = _arr_col(ecfg.get("ground_bottom", [0.22, 0.36, 0.32]))
			smat.ground_horizon_color = _arr_col(ecfg.get("ground_horizon", [0.82, 0.74, 0.62]))
			smat.sun_angle_max = 28.0
			sky.sky_material = smat

		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = float(ecfg.get("ambient_energy", 0.36))
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = 1.06

		# Cinematic HH3D Color Grading + SSAO + Volumetric Fog (High Preset toggleable via [F8]!)
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.08
		env.adjustment_saturation = 1.14
		env.ssao_enabled = high_graphics_preset
		env.ssao_radius = 1.35
		env.ssao_intensity = 1.65

		var want_vol := bool(ecfg.get("volumetric_fog", false)) and high_graphics_preset
		env.volumetric_fog_enabled = want_vol
		if want_vol:
			env.volumetric_fog_density = float(ecfg.get("volumetric_density", 0.008))
			env.volumetric_fog_albedo = _arr_col(ecfg.get("fog_color", [0.76, 0.82, 0.78]))
			env.volumetric_fog_anisotropy = 0.62
			env.volumetric_fog_length = 128.0

		env.fog_enabled = bool(ecfg.get("fog_enabled", true))
		env.fog_light_color = _arr_col(ecfg.get("fog_color", [0.74, 0.78, 0.76]))
		env.fog_density = float(ecfg.get("fog_density", 0.0028))

		env.glow_enabled = true
		env.glow_intensity = float(ecfg.get("glow_intensity", 0.50))
		env.glow_strength = 0.96
		env.glow_bloom = 0.16
		env.glow_hdr_threshold = 1.16

	if sun_light != null:
		sun_light.light_color = _arr_col(ecfg.get("sun_color", [1.0, 0.88, 0.66]))
		sun_light.light_energy = float(ecfg.get("sun_energy", 1.75))
		sun_light.shadow_enabled = true
		sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high_graphics_preset else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun_light.directional_shadow_max_distance = 150.0 if high_graphics_preset else 90.0
		sun_light.shadow_blur = 1.4
		sun_light.rotation_degrees = Vector3(
			float(ecfg.get("sun_pitch", -28.0)),
			float(ecfg.get("sun_yaw", 42.0)),
			0.0
		)

static func _arr_col(arr: Variant) -> Color:
	if arr is Array and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return Color.WHITE
