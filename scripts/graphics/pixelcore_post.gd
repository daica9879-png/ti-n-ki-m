class_name PixelCorePost
extends CanvasLayer
## PixelCore Engine Post-Process Controller (Layer 2: grades 3D world while leaving 2D Overlay & HUD razor-sharp!)
## Implements xikhar/pixelcore lighting/grade/HD-2D palette-snap principles in Godot 4.3 OpenGL 3.3.

const BIOME_GRADES := {
	"jade":    {"toe": Color(0.020, 0.038, 0.044), "key": Color(1.06, 1.02, 0.92), "shd": Color(0.88, 0.98, 1.04), "sat": 1.24, "con": 1.13, "exp": 1.02},
	"blood":   {"toe": Color(0.046, 0.015, 0.022), "key": Color(1.10, 0.94, 0.88), "shd": Color(0.94, 0.86, 0.96), "sat": 1.25, "con": 1.14, "exp": 1.04},
	"void":    {"toe": Color(0.030, 0.020, 0.054), "key": Color(1.04, 0.96, 1.08), "shd": Color(0.88, 0.88, 1.10), "sat": 1.24, "con": 1.14, "exp": 1.04},
	"desert":  {"toe": Color(0.038, 0.026, 0.016), "key": Color(1.08, 1.00, 0.88), "shd": Color(0.90, 0.92, 1.02), "sat": 1.22, "con": 1.13, "exp": 0.98},
	"snow":    {"toe": Color(0.018, 0.032, 0.054), "key": Color(1.04, 1.02, 0.98), "shd": Color(0.84, 0.95, 1.12), "sat": 1.26, "con": 1.16, "exp": 0.90},
	"lava":    {"toe": Color(0.048, 0.018, 0.014), "key": Color(1.10, 0.95, 0.85), "shd": Color(0.92, 0.84, 0.92), "sat": 1.25, "con": 1.14, "exp": 1.02},
	"thunder": {"toe": Color(0.026, 0.022, 0.054), "key": Color(1.02, 0.99, 1.10), "shd": Color(0.86, 0.90, 1.10), "sat": 1.25, "con": 1.14, "exp": 1.02},
	"swamp":   {"toe": Color(0.018, 0.038, 0.030), "key": Color(1.04, 1.04, 0.92), "shd": Color(0.86, 0.98, 0.96), "sat": 1.24, "con": 1.14, "exp": 1.02},
	"star":    {"toe": Color(0.018, 0.028, 0.056), "key": Color(1.05, 1.01, 1.08), "shd": Color(0.86, 0.92, 1.12), "sat": 1.24, "con": 1.14, "exp": 1.04},
	"gold":    {"toe": Color(0.036, 0.028, 0.016), "key": Color(1.08, 1.02, 0.90), "shd": Color(0.90, 0.93, 1.04), "sat": 1.22, "con": 1.13, "exp": 0.98},
}

var _rect: ColorRect
var _mat: ShaderMaterial
var _last_palette: String = ""

func _ready() -> void:
	layer = 2
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/pixelcore_grade.gdshader")
	_rect.material = _mat
	add_child(_rect)
	GameState.pixelcore_mode_changed.connect(_on_mode_changed)
	_on_mode_changed(GameState.pixelcore_mode)

func _on_mode_changed(mode: String) -> void:
	if _mat == null:
		return
	var is_hd2d := mode == "pixelcore_hd2d"
	_mat.set_shader_parameter("u_hd2d_snap", 1.0 if is_hd2d else 0.0)
	_mat.set_shader_parameter("u_pixel_scale", 2.0)
	_mat.set_shader_parameter("u_dither_width", 0.16 if is_hd2d else 0.0)
	_mat.set_shader_parameter("u_ramp_steps", 14.0)
	_mat.set_shader_parameter("u_clarity", 0.0 if is_hd2d else 0.22)
	_update_visibility()

func _update_visibility() -> void:
	visible = (GameState.phase != "title") and (GameState.pixelcore_mode != "off")

func sync_zone(zmap: Dictionary) -> void:
	_update_visibility()
	if not visible or _mat == null or zmap.is_empty():
		return
	var pal: String = str(zmap.get("meta", {}).get("terrain_palette", "jade"))
	if pal == _last_palette:
		return
	_last_palette = pal
	var g: Dictionary = BIOME_GRADES.get(pal, BIOME_GRADES["jade"])
	var toe: Color = g["toe"]
	var key: Color = g["key"]
	var shd: Color = g["shd"]
	_mat.set_shader_parameter("u_toe_color", Vector3(toe.r, toe.g, toe.b))
	_mat.set_shader_parameter("u_key_tint", Vector3(key.r, key.g, key.b))
	_mat.set_shader_parameter("u_shadow_tint", Vector3(shd.r, shd.g, shd.b))
	_mat.set_shader_parameter("u_saturation", float(g["sat"]))
	_mat.set_shader_parameter("u_contrast", float(g["con"]))
	_mat.set_shader_parameter("u_exposure", float(g["exp"]))
