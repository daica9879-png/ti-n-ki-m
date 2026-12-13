class_name AtmosphereDirector
extends Node3D
## Fused Living Atmosphere Engine from ti-n-ki-m + tutien-25d:
##   - [F3] 5 Time-of-Day Cycles: Day -> Sunset (lanterns auto-ignite!) -> Night (moon/fireflies) -> Blood Moon -> Dawn
##   - [F4] 5 Dynamic Weather Modes: Clear -> Spirit Mist -> Tribulation Storm -> Snowfall -> Blossom Petals!

const TOD_ORDER := ["day", "sunset", "night", "blood_moon", "dawn"]
const TOD_NAMES := {
	"day": "Ban Ngày · Nắng Vàng",
	"sunset": "Hoàng Hôn · Phố Lên Đèn",
	"night": "Ban Đêm · Trăng Sáng Đom Đóm",
	"blood_moon": "Huyết Nguyệt · Ma Khí Nổi",
	"dawn": "Bình Minh · Sương Sớm",
}
const WEATHER_ORDER := ["clear", "spirit_mist", "storm", "snow", "petals"]
const WEATHER_NAMES := {
	"clear": "Trời Quang Mây Tạnh",
	"spirit_mist": "Sương Linh Khí Dày",
	"storm": "Lôi Bão Thiên Kiếp",
	"snow": "Tuyết Vực Phiêu Lạc",
	"petals": "Mưa Hoa Đào Tiên",
}

## Zones with their own sky, which the time-of-day cycle must leave alone.
const FIXED_SKY_BIOMES := ["van_thu_linh_son","xich_viem_dung_nham","u_minh_hoang_tuyen","cosmic_battlefield", "celestial_realm", "demon_realm"]

var _gust: Tween

func _open_clouds(strength: float) -> void:
	var sky := _world_env.environment.sky
	if current_biome in FIXED_SKY_BIOMES or sky == null:
		return
	var material := sky.sky_material as ShaderMaterial
	if material == null:
		return
	if _gust and _gust.is_valid():
		_gust.kill()
	_gust = create_tween()
	_gust.tween_property(material, "shader_parameter/u_cloud_blow", strength, 0.32)
	_gust.tween_property(material, "shader_parameter/u_cloud_blow", 0.0, 2.4)

var tod_idx: int = 0
var weather_idx: int = 0
var current_biome: String = "bamboo_courtyard"

var _world_env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _player: Node3D = null
var _weather_particles: GPUParticles3D = null
var _fireflies: GPUParticles3D = null
var _before_blood_moon := -1
var _base_env_cfg: Dictionary = {}

func setup(p_env: WorldEnvironment, p_sun: DirectionalLight3D, p_player: Node3D) -> void:
	_world_env = p_env
	_sun = p_sun
	_player = p_player
	_build_weather_nodes()
	Events.province_entered.connect(_province)
	Events.sky_gust.connect(_open_clouds)

func _province(_index: int, region: Dictionary) -> void:
	weather_idx = {"snow":3,"bloom":4,"mist":1}.get(region.climate,0)
	apply_atmosphere()

func on_zone_loaded(zdict: Dictionary) -> void:
	if _before_blood_moon >= 0:
		tod_idx = _before_blood_moon
		_before_blood_moon = -1
	current_biome = String(zdict.get("biome", "bamboo_courtyard"))
	_base_env_cfg = zdict.get("environment", {})
	# Auto-set signature weather per exotic biome while keeping [F4] manual override!
	if current_biome == "snow_peak":
		weather_idx = 3 # snow
	elif current_biome == "blood_sea":
		_before_blood_moon = tod_idx
		tod_idx = 3 # blood_moon
		weather_idx = 1
	elif current_biome == "sword_graveyard":
		weather_idx = 2 # storm rain
	elif current_biome == "cloud_peaks" or current_biome == "celestial_realm":
		weather_idx = 4 # petals
	else:
		weather_idx = 0
	apply_atmosphere()

func cycle_time_of_day() -> String:
	_before_blood_moon = -1
	tod_idx = (tod_idx + 1) % TOD_ORDER.size()
	apply_atmosphere()
	var tid: String = TOD_ORDER[tod_idx]
	var label: String = String(TOD_NAMES[tid])
	Events.time_of_day_changed.emit(tid, label)
	Events.notification_pushed.emit("☀ Thời Gian [F3]: %s" % label)
	return tid

func cycle_weather() -> String:
	weather_idx = (weather_idx + 1) % WEATHER_ORDER.size()
	apply_atmosphere()
	var wid: String = WEATHER_ORDER[weather_idx]
	var label: String = String(WEATHER_NAMES[wid])
	Events.weather_changed.emit(wid, label)
	Events.notification_pushed.emit("☁ Thời Tiết [F4]: %s" % label)
	return wid

func _process(_delta: float) -> void:
	if _player != null and is_instance_valid(_player):
		var anchor := Vector3(_player.global_position.x, _player.global_position.y + 14.0, _player.global_position.z)
		if _weather_particles:
			_weather_particles.global_position = anchor
		if _fireflies:
			_fireflies.global_position = Vector3(_player.global_position.x, _player.global_position.y + 3.0, _player.global_position.z)

func _build_weather_nodes() -> void:
	_weather_particles = GPUParticles3D.new()
	_weather_particles.name = "GlobalWeatherParticles"
	_weather_particles.amount = 180
	_weather_particles.lifetime = 3.2
	_weather_particles.visibility_aabb = AABB(Vector3(-42, -24, -42), Vector3(84, 48, 84))
	_weather_particles.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(32.0, 6.0, 32.0)
	_weather_particles.process_material = pm
	var qm := SphereMesh.new()
	qm.radial_segments = 6
	qm.rings = 3
	qm.radius = 0.14 * 0.5
	qm.height = 0.14
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = sm
	_weather_particles.draw_pass_1 = qm
	add_child(_weather_particles)

	_fireflies = GPUParticles3D.new()
	_fireflies.name = "NocturnalFireflies"
	_fireflies.amount = 85
	_fireflies.lifetime = 4.5
	_fireflies.visibility_aabb = AABB(Vector3(-34, -10, -34), Vector3(68, 22, 68))
	_fireflies.emitting = false
	var fpm := ParticleProcessMaterial.new()
	fpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fpm.emission_box_extents = Vector3(26.0, 4.0, 26.0)
	fpm.direction = Vector3(0.0, 0.4, 0.0)
	fpm.spread = 180.0
	fpm.initial_velocity_min = 0.25
	fpm.initial_velocity_max = 0.85
	fpm.gravity = Vector3.ZERO
	fpm.color = Color(0.85, 1.0, 0.42, 0.92)
	_fireflies.process_material = fpm
	var fqm := SphereMesh.new()
	fqm.radial_segments = 6
	fqm.rings = 3
	fqm.radius = 0.18 * 0.5
	fqm.height = 0.18
	var fsm := StandardMaterial3D.new()
	fsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fsm.vertex_color_use_as_albedo = true
	fsm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fsm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fsm.albedo_color = Color(1.6, 1.9, 0.75, 0.95)
	fqm.material = fsm
	_fireflies.draw_pass_1 = fqm
	add_child(_fireflies)

func apply_atmosphere() -> void:
	if _world_env == null or _world_env.environment == null or _sun == null:
		return
	var tod: String = TOD_ORDER[tod_idx]
	var weather: String = WEATHER_ORDER[weather_idx]
	var env := _world_env.environment
	var is_space: bool = current_biome in FIXED_SKY_BIOMES

	# 1. Apply Time-of-Day sky & sun curves (preserve 360° Cosmic Nebula sky in Outer Space!)
	var lantern_boost := 1.0
	if not is_space and env.sky and env.sky.sky_material is ShaderMaterial:
		var smat := env.sky.sky_material as ShaderMaterial
		var tops := ["#1E5AA8", "#463975", "#071531", "#280e32", "#486d9d"]
		var rims := ["#BCE6F2", "#ffaf73", "#274473", "#922942", "#fbd0ad"]
		var rays := ["#FFF0D4", "#ffa85d", "#8ebaff", "#ff6c78", "#ffe0c0"]
		smat.set_shader_parameter("zenith", Color(tops[tod_idx]))
		smat.set_shader_parameter("horizon", Color(rims[tod_idx]))
		smat.set_shader_parameter("daylight", [1.0,0.58,0.035,0.12,0.73][tod_idx])
		_sun.light_color = Color(rays[tod_idx])
		_sun.light_energy = [1.22,1.05,0.49,0.76,1.10][tod_idx]
		_sun.rotation_degrees = Vector3([-35,-16,-26,-22,-20][tod_idx], [42,22,-24,14,52][tod_idx], 0)
		env.ambient_light_energy = [0.44,0.40,0.32,0.29,0.42][tod_idx]
		var mainland := current_biome == "frontier"
		env.fog_light_color = Color(rims[tod_idx]).lerp(Color(tops[tod_idx]), 0.46 if mainland else 0.16)
		env.fog_light_energy = 0.68 if mainland else 1.0
		env.fog_density = minf(0.0035, float(_base_env_cfg.get("fog_density", 0.0028)))
		lantern_boost = [0.12,0.74,1.05,0.90,0.42][tod_idx]

	# Boost town lanterns dynamically at Sunset/Night!
	if get_tree():
		for lgt in get_tree().get_nodes_in_group("world_lantern"):
			if lgt is OmniLight3D and is_instance_valid(lgt):
				(lgt as OmniLight3D).light_energy = 2.6 * lantern_boost

	if _fireflies:
		_fireflies.emitting = (not is_space) and (tod in ["night", "sunset"])

	# 2. Apply Dynamic Weather Particles & Fog Shift
	if _weather_particles != null:
		var pm := _weather_particles.process_material as ParticleProcessMaterial
		var qm := _weather_particles.draw_pass_1 as SphereMesh
		var sm := qm.material as StandardMaterial3D
		match weather:
			"clear":
				_weather_particles.emitting = false
			"spirit_mist":
				_weather_particles.emitting = true
				pm.direction = Vector3(0.4, 0.35, 0.2).normalized()
				pm.initial_velocity_min = 0.5; pm.initial_velocity_max = 1.4
				pm.gravity = Vector3.ZERO
				pm.color = Color(0.58, 0.98, 0.92, 0.72)
				qm.radius = 0.24 * 0.5
				qm.height = 0.24
				sm.albedo_color = Color(0.85, 1.5, 1.4, 0.75)
				if not is_space: env.fog_density = maxf(env.fog_density, 0.0068)
			"storm":
				_weather_particles.emitting = true
				pm.direction = Vector3(-0.18, -1.0, 0.1).normalized()
				pm.initial_velocity_min = 20.0; pm.initial_velocity_max = 28.0
				pm.gravity = Vector3(0.0, -8.0, 0.0)
				pm.color = Color(0.72, 0.84, 0.96, 0.55)
				qm.radius = 0.05 * 0.5
				qm.height = 1.25
				sm.albedo_color = Color(0.9, 1.0, 1.2, 0.55)
			"snow":
				_weather_particles.emitting = true
				pm.direction = Vector3(0.22, -1.0, 0.14).normalized()
				pm.initial_velocity_min = 2.2; pm.initial_velocity_max = 4.6
				pm.gravity = Vector3(0.0, -0.8, 0.0)
				pm.color = Color(0.94, 0.98, 1.0, 0.92)
				qm.radius = 0.20 * 0.5
				qm.height = 0.20
				sm.albedo_color = Color(1.2, 1.3, 1.4, 0.92)
			"petals":
				_weather_particles.emitting = true
				pm.direction = Vector3(0.85, -0.35, 0.25).normalized()
				pm.initial_velocity_min = 1.6; pm.initial_velocity_max = 3.2
				pm.gravity = Vector3(0.0, -0.35, 0.0)
				pm.color = Color(1.0, 0.70, 0.82, 0.95)
				qm.radius = 0.22 * 0.5
				qm.height = 0.16
				sm.albedo_color = Color(1.3, 0.88, 1.05, 0.95)
