class_name MythicRig
extends Node3D

var joints: Array[Node3D] = []
var rest: Array[Transform3D] = []
var species: String
var aura: OmniLight3D
var rate: float

func setup(model: Node3D,id: String,span: float) -> void:
	species = id
	name = "Spirit_"+id
	AssetDropRegistry._normalize_to_spec(model,span,"max")
	add_child(model)
	for part: Node in model.find_children("*","MeshInstance3D",true,false):
		var joint := part as MeshInstance3D
		PbrMaterialEnhancer.use_painted_colors(joint)
		joints.append(joint)
		rest.append(joint.transform)
	rate = 3.6 + float(id.hash()%17)*0.14
	if id in ["tien_hac","cam_ly"]:
		return
	aura = OmniLight3D.new()
	add_child(aura)
	aura.position.y = span*0.24
	aura.omni_range = span*0.81
	aura.distance_fade_enabled = true
	aura.distance_fade_begin = 18
	aura.distance_fade_length = 8
	match id:
		"ky_lan","chu_tuoc","thao_thiet": aura.light_color = Color("#ff5216")
		"cot_long","cuu_vi": aura.light_color = Color("#ba64ff")
		"bach_ho","nham_nguu": aura.light_color = Color("#ffc752")
		"thanh_long": aura.light_color = Color("#38ffaf")
		_: aura.light_color = Color("#58caff")

func pose(time: float,stride: float,strike: float) -> void:
	var phase := time*rate
	if aura:
		aura.light_energy = 0.48+sin(phase)*0.18+strike*2.6
	for i in joints.size():
		var part := joints[i]
		var key := String(part.name)
		var xf := rest[i]
		if key.begins_with("coil_"):
			var index := key.get_slice("_",1).to_int()
			var wave := phase-index*0.46
			xf.origin += Vector3(sin(wave),cos(wave)*0.5,0)*index*0.028
			xf.basis = xf.basis.rotated(Vector3.UP,cos(wave)*index*0.026)
		elif key.begins_with("wing_"):
			var flap := 0.24 if species=="cam_ly" else 0.71
			xf.basis = xf.basis.rotated(Vector3.BACK,(1 if key=="wing_r" else -1)*flap*(sin(phase)+strike))
		elif key.begins_with("leg_"):
			var side := signf(xf.origin.x*xf.origin.z)
			xf.basis = xf.basis.rotated(Vector3.RIGHT,side*sin(phase*2)*stride*0.54-strike*0.32)
		elif key.begins_with("tail_"):
			var fan := phase+key.get_slice("_",1).to_int()*0.58
			xf.basis = xf.basis.rotated(Vector3.UP,sin(fan)*(0.46 if species=="cam_ly" else 0.18))
		elif key=="head":
			xf.basis = xf.basis.rotated(Vector3.RIGHT,sin(phase)*0.07+strike*0.38)
		part.transform = xf
