class_name LotusLayout
extends RefCounted

const DECK := 4.6
const RUN := 0.54
const RISE := 0.22
const COUNT := 17

static func path_x(z: float) -> float:
	return sin(clampf((z-3)/9,0,1)*PI)*.74

static func height(x: float,z: float) -> float:
	var r := Vector2(x*0.82,z).length()
	var hill := 4.15-5.3*smoothstep(2.8,14.2,r+sin(x*0.58)*cos(z*0.7)*1.28)
	var trail := clampf(DECK-(z-3.22)*RISE/RUN,0.44,DECK)
	if z>2.6:
		hill = lerpf(hill,trail-0.18*(1.0-smoothstep(11.2,12.1,z)),(1.0-smoothstep(1.25,2.3,absf(x-path_x(z))))*(1.0-smoothstep(12,14,z)))
	return minf(4.07,hill)

static func walkable(x: float,z: float) -> float:
	# The stair collision is a ramp so CharacterBody3D can climb the treads.
	var h := height(x,z)
	if Vector2(x,z).length()<=3.21:
		return DECK
	if z>=2.8 and z<3.22+COUNT*RUN and absf(x-path_x(z))<1.18:
		return minf(DECK,DECK-(z-3.22)*RISE/RUN)
	return maxf(0.0,h)
