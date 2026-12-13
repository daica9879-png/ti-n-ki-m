class_name SkyAscent
extends Node3D
## The world opens up as a cultivator climbs. Above the cruising height the
## camera's far plane reaches further, ground fog thins so the horizon shows,
## and two decks of drifting cloud appear — first below the climber, then
## high overhead, then below again.
##
## Owned by the player; it reads the player's height above ground each
## frame and never changes anything while the player stays low.

const DECK_SHADER := preload("res://shaders/ascent/altitude_cloud_deck.gdshader")
const BASE_FAR := 3600.0
const MAX_FAR := 18000.0
## Heights of the two decks above the reference ground.
const DECKS := [170.0, 560.0]
const DECK_SIZE := 11000.0

var player: Node3D
var camera: Camera3D
var altitude := 0.0
## Smoothed ground height the decks hang from, so cruising over hills does
## not make the clouds bob.
var _ref_ground := 0.0
var _has_ref := false
var _decks: Array[MeshInstance3D] = []
var _env: Environment
var _fog_base := -1.0
var _fog_set := -1.0
var enabled := true

func setup(owner_player: Node3D, cam: Camera3D) -> void:
	player = owner_player
	camera = cam
	top_level = true
	for i in DECKS.size():
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(DECK_SIZE, DECK_SIZE)
		pm.subdivide_width = 0
		pm.subdivide_depth = 0
		mi.mesh = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 50.0
		var mat := ShaderMaterial.new()
		mat.shader = DECK_SHADER
		mat.set_shader_parameter("coverage", 0.53 if i == 0 else 0.58)
		mat.set_shader_parameter("scale", 0.0021 if i == 0 else 0.0012)
		mat.set_shader_parameter("wind", Vector2(6.0, 2.5) if i == 0 else Vector2(-3.5, 4.0))
		mat.set_shader_parameter("radius", DECK_SIZE * 0.48)
		mat.set_shader_parameter("opacity", 0.0)
		mi.material_override = mat
		mi.visible = false
		add_child(mi)
		_decks.append(mi)

func reset_zone(cosmic: bool) -> void:
	enabled = not cosmic
	_has_ref = false
	_env = null
	_fog_base = -1.0
	_fog_set = -1.0

## Called by the player once per physics frame with the ground below it.
func track(ground_y: float, delta: float) -> void:
	if player == null:
		return
	altitude = maxf(0.0, player.global_position.y - ground_y)
	if not _has_ref:
		_ref_ground = ground_y
		_has_ref = true
	elif altitude < 60.0:
		# Low down, follow the land; high up, hold the decks still.
		_ref_ground = lerpf(_ref_ground, ground_y, 1.0 - exp(-delta * 0.6))
	_horizon()
	_far()
	_fog()
	_clouds()

func horizon_blend() -> float:
	return MovementArts.horizon_blend(altitude) if enabled else 0.0

var _spread := 1.0

## Push the painted mountain rings outward; each keeps its ridge heights,
## so from high up they settle to a low line on the horizon.
func _horizon() -> void:
	var spread := MovementArts.horizon_spread(altitude) if enabled else 1.0
	if is_equal_approx(spread, _spread):
		return
	for node in get_tree().get_nodes_in_group(&"ink_horizon"):
		var ring := node as MeshInstance3D
		if ring == null:
			continue
		if not ring.has_meta(&"base_y"):
			ring.set_meta(&"base_y", ring.position.y)
		ring.scale = Vector3(spread, 1.0, spread)
		ring.position.y = float(ring.get_meta(&"base_y"))
	_spread = spread

func _far() -> void:
	if camera == null:
		return
	# Keep the widest horizon ring (2.4 km at rest) inside the view.
	var need := maxf(BASE_FAR + altitude * 22.0, 2400.0 * _spread * 1.15)
	camera.far = clampf(need, BASE_FAR, MAX_FAR * 2.0)
	# Raise the near plane with the far one so depth precision holds.
	camera.near = clampf(0.05 + altitude * 0.002, 0.05, 2.0)

func _environment() -> Environment:
	if _env != null:
		return _env
	var vp := get_viewport()
	if vp == null:
		return null
	var we := vp.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we == null and get_tree().current_scene:
		we = get_tree().current_scene.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we != null:
		_env = we.environment
	return _env

func _fog() -> void:
	var env := _environment()
	if env == null:
		return
	# Whoever else sets the fog (zone changes, the atmosphere director) wins:
	# take their value as the new base whenever it is not the one we wrote.
	if not is_equal_approx(env.fog_density, _fog_set):
		_fog_base = env.fog_density
	var thin := 1.0 / (1.0 + altitude / 110.0) if enabled else 1.0
	_fog_set = _fog_base * thin
	env.fog_density = _fog_set

func _clouds() -> void:
	var cam_pos := camera.global_position if camera else player.global_position
	for i in _decks.size():
		var deck := _decks[i]
		var h: float = _ref_ground + float(DECKS[i])
		# The low deck shows from the cruising height up; the high one only
		# once the climber is closing in on it.
		var show := smoothstep(35.0, 120.0, altitude) if i == 0 else smoothstep(260.0, 420.0, altitude)
		if not enabled:
			show = 0.0
		deck.visible = show > 0.01
		if not deck.visible:
			continue
		deck.global_position = Vector3(cam_pos.x, h, cam_pos.z)
		(deck.material_override as ShaderMaterial).set_shader_parameter("opacity", show)
