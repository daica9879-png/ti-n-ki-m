class_name ExpeditionLayout
extends RefCounted
## Terrain vertices are two metres apart. Query the same diagonal used by ZoneBuilder.
const DECK := 4.0
const SPAN := 20.0
const PIER := Vector2(-14,25)
const PIER_SIZE := Vector2(4,10.58)
const WIDTH := 10.0
const SHRINE := Vector2(0,-74)
var half: float
var kind: int
var noise := FastNoiseLite.new()

func _init(id: String,extent: float) -> void:
	kind = RealmZones.FIELDS.find(id)
	half = extent
	noise.seed = 771+kind
	noise.frequency = 0.017
	noise.fractal_octaves = 3

func ground_path() -> String:
	return "res://assets/textures/pbr_details/"+String(["sanctuary_ground","caldera_ground","ferry_ground"][kind])

func floor_at(x: float,z: float) -> float:
	if absf(x)<=12 and absf(z+74)<=10:
		return DECK-0.2
	var d := absf(z)
	var river := lerpf(-5.0,DECK,smoothstep(16.0,30.0,d))
	var trail := smoothstep(15.0,58.0,absf(x))*smoothstep(31.0,72.0,d)
	var n := noise.get_noise_2d(x,z)
	var wall := smoothstep(0.64,1.0,maxf(absf(x),d)/half)
	return river+trail*(n*7.0+smoothstep(0.1,0.76,n)*17.0)+wall*(42.0+30.0*n)*smoothstep(25,48,d)

func surface(x: float,z: float) -> float:
	if kind==2 and Rect2(PIER-PIER_SIZE*0.5,PIER_SIZE).has_point(Vector2(x,z)):
		return DECK
	if absf(x)<=13 and absf(z+74)<=12:
		return DECK
	if absf(x)<=WIDTH*0.5 and absf(z)<=SPAN*1.5:
		return DECK
	var a := floorf(x/2)*2
	var b := floorf(z/2)*2
	var u := (x-a)*0.5
	var v := (z-b)*0.5
	if u+v>1:
		return floor_at(a+2,b+2)*(u+v-1)+floor_at(a+2,b)*(1-v)+floor_at(a,b+2)*(1-u)
	return floor_at(a,b)*(1-u-v)+floor_at(a+2,b)*u+floor_at(a,b+2)*v
