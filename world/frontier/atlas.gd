extends RefCounted
## One Cartesian coordinate system for terrain, the parchment map, and saves.
## Rows run north to south, starting in the north-west corner.
const ID := "dai_hoang"
const SIDE := 6
const REGION := 2000.0
const HALF := REGION*SIDE*0.5
# Preserve all original province indices, save coordinates and portal locations.
const CELLS := [
	16,17,18,19,20,21,
	22, 0, 1, 2, 3,23,
	24, 4, 5, 6, 7,25,
	26, 8, 9,10,11,27,
	28,12,13,14,15,29,
	30,31,32,33,34,35
]
const START := 9
const TILE := 100
const GRID := 400
const SEA := 0.0
const BOSS_OFFSET := Vector2(0,-200)
const GATE_OFFSET := Vector2(28,0)
const COLORS := {
	"jade":"#549342", "mist":"#588588", "bloom":"#92AA53", "gold":"#C4AC50",
	"snow":"#DAE9F2", "sand":"#DCA552", "ember":"#994A43"
}
var regions: Array
var _pigments: Array[Color] = []
var _noise := FastNoiseLite.new()

func _init() -> void:
	regions = JSON.parse_string(FileAccess.get_file_as_string("res://data/frontier.json"))
	assert(regions.size() == SIDE*SIDE)
	for region in regions:
		_pigments.append(Color(COLORS[region.climate]))
	_noise.seed = 87280
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 3
	_noise.frequency = 0.0046

static func region_at(p: Vector2) -> int:
	var cell := Vector2i(((p + Vector2.ONE*HALF)/REGION).floor())
	return CELLS[clampi(cell.y,0,SIDE-1)*SIDE + clampi(cell.x,0,SIDE-1)]

static func center(province: int) -> Vector2:
	var index := CELLS.find(province)
	return (Vector2(index % SIDE, floori(float(index)/SIDE))+Vector2(0.5,0.5))*REGION - Vector2.ONE*HALF

static func cell_for(p: Vector2) -> Vector2i:
	return Vector2i((p / TILE).round())

static func spawn(index: int) -> Vector2:
	return center(index) + Vector2(0,12)

func index_for(region_id: String) -> int:
	for i in regions.size():
		if regions[i].id == region_id:
			return i
	return -1

func zone() -> Dictionary:
	var point := spawn(START)
	return {"id":ID,"name":"Đại Hoang","biome":"frontier","size_label":"36 châu · 12 × 12 km",
		"half_extent":HALF,"default_spawn":[point.x,point.y],"portals":[],
		"environment":{"fog_density":0.00185,"fog_enabled":true,"volumetric_fog":false}}

# Local coordinates of the nearest roadside settlement. The paths meet at
# the same coordinates on both sides of every chunk and province boundary.
static func local(p: Vector2) -> Vector2:
	return Vector2(fposmod(p.x,GRID),fposmod(p.y,GRID)) - Vector2.ONE*(GRID*0.5)

static func road_distance(d: Vector2) -> float:
	var meander := 11.0 * (1.0-smoothstep(130.0,200.0,maxf(absf(d.x),absf(d.y))))
	return minf(absf(d.x+meander*sin(d.y*TAU/200.0)),absf(d.y+meander*sin(d.x*TAU/200.0)))

static func path_weight(x: float,z: float) -> float:
	var d := local(Vector2(x,z))
	var plaza := 1.0 - smoothstep(10.0,17.0,d.length())
	return maxf(plaza,1.0-smoothstep(2.4,6.8,road_distance(d)))

func height(x: float,z: float) -> float:
	var p := Vector2(x,z)
	var d := local(p)
	var distance := d.length()
	if distance <= 39.0:
		return 4.0
	var road := road_distance(d)
	var valley := _noise.get_noise_2d(x,z)
	var outcrop := _noise.get_noise_2d(x*2.1+173,z*2.1-75)
	# Relief changes only inside the cell. Shared edges sample identical heights.
	var i := region_at(p)
	var edge := (p-center(i)).abs()
	var relief := lerpf(float(regions[i].relief),34.0,smoothstep(840.0,1000.0,maxf(edge.x,edge.y)))
	var hill := smoothstep(-0.26,0.78,valley+outcrop*0.24)
	var hill_y := hill*relief - 4.7*smoothstep(0.03,0.57,-valley)
	var surface := lerpf(valley*3.5,hill_y,smoothstep(6.0,95.0,road))
	# Real, climbable karst shoulders. Keep roads, plazas and seams level.
	if i >= 16:
		var notch := _noise.get_noise_2d(x*5.3,z*5.3)
		var ridge := smoothstep(0.22,0.61,valley+outcrop*0.42+notch*0.19)
		var interior := 1.0-smoothstep(750.0,1000.0,maxf(edge.x,edge.y))
		surface += ridge*interior*smoothstep(25.0,76.0,road)*relief*(0.46+0.16*notch)
	var height_m := 4.0 + surface * smoothstep(39.0,132.0,distance)
	if regions[i].layout == "lake" and maxf(edge.x,edge.y)<145:
		var pond := (p-center(i)-Vector2(-70,-48)).length()
		var bank := lerpf(-0.82,4.0,smoothstep(24.0,45.0,pond))
		return lerpf(bank,height_m,smoothstep(45.0,65.0,pond))
	return height_m

func pigment(p: Vector2, path: float) -> Color:
	var i := region_at(p)
	var d := p-center(i)
	var dx := signi(int(d.x))
	var dz := signi(int(d.y))
	var wx := smoothstep(914.0,1086.0,absf(d.x))
	var wz := smoothstep(914.0,1086.0,absf(d.y))
	if wx <= 0.0 or absf(p.x)>HALF-100.0:
		dx = 0
	if wz <= 0.0 or absf(p.y)>HALF-100.0:
		dz = 0
	var cell := CELLS.find(i)
	var low := _pigments[i].lerp(_pigments[CELLS[cell+dx]],wx)
	var high := _pigments[CELLS[cell+dz*SIDE]].lerp(_pigments[CELLS[cell+dz*SIDE+dx]],wx)
	var rgb := low.lerp(high,wz)
	return Color(path,rgb.r,rgb.g,rgb.b)

func camps() -> Array:
	var result := []
	for i in regions.size():
		var reg: Dictionary = regions[i]
		# Province bestiary order is leader, native, ground guard, sky guard.
		var fauna: Array = reg.fauna
		var boss := center(i) + BOSS_OFFSET
		result.append({"id":reg.id+"_boss","name":reg.short,"pos":[boss.x,boss.y],
			"roles":[reg.boss,reg.mob,reg.mob],"models":[fauna[0],fauna[1],fauna[1]],"vein":true,"respawn":180.0})
		# Scattered guard bands between settlements. Keep the main plaza safe.
		for x in range(-2,3):
			for z in range(-2,3):
				var mark := center(i) + Vector2(x,z)*GRID + Vector2(-65 if (x+z)%2 == 0 else 65,16)
				result.append({"id":"%s_%d_%d" % [reg.id,x,z],"name":reg.short,
					"pos":[mark.x,mark.y],"roles":[reg.mob,"yeu_binh","phi_yeu"],"models":fauna.slice(1),"respawn":65.0})
				if x==1 and z==1 and reg.has("guardian"):
					var patrol: Dictionary = result.back()
					patrol.roles[0] = reg.guardian
					patrol.models[0] = ""
	return result
