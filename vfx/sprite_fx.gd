class_name SpriteFX
extends MeshInstance3D
## One short-lived sprite from the energy library in assets/vfx_sprites:
## it swells, spins, drifts and burns away. DaoVFX builds the techniques'
## effects out of these.

const SHADER := preload("res://shaders/sprite_fx/sprite_fx.gdshader")
const DIR := "res://assets/vfx_sprites/%s.png"

enum Mode { FACE, FLAT, AXIAL }

## Every sprite in the library; the test checks each one loads.
const SPRITES := [
	"cloud_puff", "flame_curl", "flame_drop", "flame_flicker", "flame_tongue",
	"glow_disc", "impact_burst", "lightning_arc_h", "lightning_bolt_a",
	"lightning_bolt_b", "lightning_web", "orb_soft", "pillar_burst", "ring_bold",
	"ring_soft", "ring_thin", "ripple_disc", "sigil_eight", "sigil_five",
	"slash_crescent", "slash_crescent_thin", "smoke_spark", "smoke_wisp",
	"sparkle", "star_compass", "star_cross", "streak_straight", "streak_wavy",
	"swirl_three", "swirl_two", "vortex_soft",
]

static var _quad: QuadMesh
static var _textures := {}

var life := 0.4
var grow := 1.6
var spin := 0.0
var drift := Vector3.ZERO
var erode := true
var fade_in := 0.08
var _age := 0.0
var _delay := 0.0
var _base := Vector3.ONE
var _angle := 0.0
var _mat: ShaderMaterial

static func texture(sprite: String) -> Texture2D:
	if not _textures.has(sprite):
		_textures[sprite] = load(DIR % sprite) as Texture2D
	return _textures[sprite]

## Spawn one sprite. `size` is metres across (Vector2 for width × height).
static func spawn(parent: Node, sprite: String, pos: Vector3, size: Variant, life_s: float, tint: Color, mode: int = Mode.FACE, energy := 2.2) -> SpriteFX:
	if parent == null:
		return null
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	var fx := SpriteFX.new()
	fx.mesh = _quad
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.life = maxf(life_s, 0.05)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask", texture(sprite))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("mode", int(mode))
	mat.set_shader_parameter("fade", 0.0)
	fx.material_override = mat
	fx._mat = mat
	var wh: Vector2 = size if size is Vector2 else Vector2.ONE * float(size)
	fx._base = Vector3(wh.x, wh.y, 1.0)
	fx.scale = fx._base
	parent.add_child(fx)
	fx.global_position = pos
	if mode == Mode.FLAT:
		fx.rotation.x = -PI * 0.5
	return fx

## Start later without a timer node; hidden until then.
func after(seconds: float) -> SpriteFX:
	_delay = seconds
	visible = false
	return self

func grows(v: float) -> SpriteFX:
	grow = v
	return self

func spins(v: float) -> SpriteFX:
	spin = v
	return self

## Point the sprite's long axis (local Y) along `dir`.
func along(dir: Vector3) -> SpriteFX:
	var d := dir.normalized()
	if d.length_squared() < 0.5:
		return self
	var ref := Vector3.FORWARD if absf(d.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x := ref.cross(d).normalized()
	var z := x.cross(d).normalized()
	global_basis = Basis(x * _base.x, d * _base.y, z * _base.z)
	_base = Vector3.ONE * -1.0
	return self

func _process(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		if _delay > 0.0:
			return
		visible = true
	_age += delta
	var t := clampf(_age / life, 0.0, 1.0)
	var k := 1.0 - pow(1.0 - t, 2.4)
	var s := lerpf(1.0, grow, k)
	if _base.x > 0.0:
		scale = _base * Vector3(s, s, 1.0)
	_angle += spin * delta
	global_position += drift * delta
	var f := smoothstep(0.0, fade_in, t) * (1.0 - smoothstep(0.45, 1.0, t))
	_mat.set_shader_parameter("fade", f)
	_mat.set_shader_parameter("uv_angle", _angle)
	if erode:
		_mat.set_shader_parameter("erode", smoothstep(0.35, 1.0, t) * 0.6)
	if _age >= life:
		queue_free()
