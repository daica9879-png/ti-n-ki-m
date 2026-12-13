class_name FarLand
extends MeshInstance3D
## A coarse sheet of the real terrain reaching kilometres past the streamed
## tiles, seen only from high up. Heights and province tints come from the
## same atlas as the detailed tiles, so the hills on the horizon are the hills
## the player will fly to. Inside the streamed square it is sunk out of sight.

const STEP := 96.0
const REACH := 6144.0
## Re-centre once the player has travelled this far.
const DRIFT := 900.0

const SHADER := preload("res://shaders/ascent/far_land.gdshader")

var atlas: RefCounted
var _mat: ShaderMaterial
var _center := Vector2(INF, INF)

func _init() -> void:
	name = "FarLand"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material_override = _mat
	visible = false

## `hole` is the half-width of the streamed square around the player.
func follow(p: Vector2, hole: float, show: bool) -> void:
	visible = show
	if not show:
		return
	# The detailed tiles cover the square around the player's cell; keep a
	# cell of margin so the sunk edge always hides under them.
	_mat.set_shader_parameter("hole_center", (p / 100.0).round() * 100.0)
	_mat.set_shader_parameter("hole_half", hole - STEP * 0.5)
	if p.distance_to(_center) < DRIFT:
		return
	_center = (p / STEP).round() * STEP
	_build()

func _build() -> void:
	var n := int(REACH * 2.0 / STEP) + 1
	var origin := _center - Vector2.ONE * REACH
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(n * n)
	cols.resize(n * n)
	for j in n:
		for i in n:
			var p := origin + Vector2(i, j) * STEP
			var h: float = atlas.height(p.x, p.y)
			# pigment() packs (path, r, g, b) for the terrain shader.
			var packed: Color = atlas.pigment(p, 0.0)
			var c := Color(packed.g, packed.b, packed.a).lerp(Color(0.42, 0.64, 0.31), 0.35)
			# Alpha marks open land for the shader's woods and meadows.
			if h < 0.2:
				c = Color(0.36, 0.55, 0.62, 0.0)
			else:
				var snow := clampf((h - 90.0) / 120.0, 0.0, 0.6)
				c = c.lerp(Color(0.86, 0.9, 0.94), snow)
				c.a = 1.0 - snow
			verts[j * n + i] = Vector3(p.x, h, p.y)
			cols[j * n + i] = c
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx[k] = a; idx[k + 1] = a + 1; idx[k + 2] = a + n
			idx[k + 3] = a + 1; idx[k + 4] = a + n + 1; idx[k + 5] = a + n
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	mesh = st.commit()
