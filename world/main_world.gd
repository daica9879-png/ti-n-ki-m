extends Node3D

@export var world_spec: WorldSpec
@export var model_catalog: ModelCatalog

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var player: CharacterBody3D = $Player
@onready var juice: JuiceController = $JuiceController
@onready var aerial_skills: AerialSkills = $AerialSkills
@onready var beast_tide: Node = $BeastTideManager
@onready var hud: CanvasLayer = $HUD

var world_manager: WorldManager = null
const Library := preload("res://world/data/model_library.gd")
var library_dialog := preload("res://ui/model_library_dialog.gd").new()

func _enter_tree() -> void:
	if world_spec == null:
		world_spec = WorldSpec.new()
	if model_catalog == null:
		model_catalog = ModelCatalog.new()

	AssetDropRegistry.setup_selection(Library.read_selection(),world_spec.frontier.regions)

func _ready() -> void:
	add_child(library_dialog)
	Events.model_library_requested.connect(library_dialog.choose)
	library_dialog.applied.connect(_apply_library)
	if player:
		if player.has_method("setup_3d_rig"):
			player.setup_3d_rig(world_spec, model_catalog, aerial_skills)
		if juice and player.has_method("get_camera"):
			juice.bind_camera(player.get_camera())

	add_child(preload("res://vfx/small_magic_postfx.gd").new())
	var canvas := preload("res://world/world_state_canvas.gd").new()
	add_child(canvas)
	canvas.setup(player)
	var meadow := preload("res://world/meadow.gd").new()
	add_child(meadow)
	meadow.setup(world_spec, player)

	world_manager = WorldManager.new()
	world_manager.name = "WorldManager"
	add_child(world_manager)
	world_manager.setup(world_spec, model_catalog, player, aerial_skills, beast_tide, world_env, sun_light)

	if hud and hud.has_method("bind_world_manager"):
		hud.bind_world_manager(world_manager, player)

	Events.tower_challenge_requested.connect(beast_tide.start_beast_tide)
	world_manager.load_zone_immediate(world_manager.get_default_zone_id(), "")

func _unhandled_input(event: InputEvent) -> void:
	if Events.menu_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_M and world_manager != null:
			world_manager.toggle_cloud_peaks_expansion()
		elif kc == KEY_N:
			Events.world_atlas_toggle_requested.emit()
		elif kc == KEY_F8 and world_manager != null:
			world_manager.toggle_graphics_preset()
		elif kc == KEY_F9 and world_manager != null and world_manager.atmosphere != null:
			world_manager.atmosphere.cycle_time_of_day()
		elif kc == KEY_F10 and world_manager != null and world_manager.atmosphere != null:
			world_manager.atmosphere.cycle_weather()
		elif kc == KEY_F11:
			MmoClient.toggle_connection()
		elif kc == KEY_O and world_manager != null:
			if event.ctrl_pressed:
				library_dialog.choose()
			else:
				world_manager.hot_reload_aaa_models()

func _apply_library(selection: Dictionary) -> void:
	AssetDropRegistry.setup_selection(selection,world_spec.frontier.regions)
	world_manager.hot_reload_aaa_models()

func _exit_tree() -> void:
	AssetDropRegistry.release_cache()
