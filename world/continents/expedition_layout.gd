class_name ExpeditionLayout
extends RefCounted
## Terrain vertices are two metres apart. Query the same diagonal used by ZoneBuilder.
const DECK := 4.0
const SPAN := 20.0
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

func floor_at(x: float,z: float) -> float:
	var d := absf(z)
	var river := lerpf(-5.0,DECK,smoothstep(16.0,30.0,d))
	var trail := smoothstep(15.0,58.0,absf(x))*smoothstep(31.0,72.0,d)
	var n := noise.get_noise_2d(x,z)
	var wall := smoothstep(0.64,1.0,maxf(absf(x),d)/half)
	return river+trail*(n*7.0+smoothstep(0.1,0.76,n)*17.0)+wall*(42.0+30.0*n)*smoothstep(25,48,d)

func surface(x: float,z: float) -> float:
	if absf(x)<=WIDTH*0.5 and absf(z)<=SPAN*1.5:
		return DECK
	var a := floorf(x/2)*2
	var b := floorf(z/2)*2
	var u := (x-a)*0.5
	var v := (z-b)*0.5
	if u+v>1:
		return floor_at(a+2,b+2)*(u+v-1)+floor_at(a+2,b)*(1-v)+floor_at(a,b+2)*(1-u)
	return floor_at(a,b)*(1-u-v)+floor_at(a+2,b)*u+floor_at(a,b+2)*v
