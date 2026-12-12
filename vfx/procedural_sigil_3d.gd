extends Node3D
## A floor seal in world space with counter-rotating, raised facets.
const FX := preload("res://vfx/spell_volume.gd")
const SEAL := preload("res://shaders/procedural_sigil.gdshader")

func inscribe(point: Vector3, radius: float, tint: Color, duration: float) -> void:
	global_position = point + Vector3.UP * 0.12
	var face := MeshInstance3D.new()
	var plate := CylinderMesh.new()
	plate.height = 0.012
	plate.top_radius = 1
	plate.bottom_radius = 1
	plate.cap_bottom = false
	plate.radial_segments = 80
	face.mesh = plate
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SEAL
	mat.set_shader_parameter("pigment",tint)
	mat.set_shader_parameter("u_written",0.0)
	mat.set_shader_parameter("fade",1.0)
	face.material_override = mat
	add_child(face)
	var crown := Node3D.new()
	add_child(crown)
	for i in 8:
		var p := Vector3(cos(i*TAU/8),0.09,sin(i*TAU/8)) * 0.93
		FX.gem(crown,p,Vector3(0.032,0.15,0.032),tint)
	scale = Vector3.ONE * radius * 0.58
	var tw := create_tween().set_parallel()
	tw.tween_property(mat,"shader_parameter/u_written",1.0,duration)
	tw.tween_property(self,"scale",Vector3.ONE * radius,duration).set_trans(Tween.TRANS_SINE)
	tw.tween_property(face,"rotation:y",1.2,duration+0.34)
	tw.tween_property(crown,"rotation:y",-0.84,duration+0.34)
	tw.tween_property(crown,"position:y",0.64,0.34).set_delay(duration)
	tw.tween_property(crown,"scale",Vector3.ONE * 0.01,0.34).set_delay(duration)
	tw.tween_property(mat,"shader_parameter/fade",0.0,0.34).set_delay(duration)
	tw.chain().tween_callback(queue_free)
	Events.zone_changed.connect(func(_id, _zone): queue_free(), CONNECT_ONE_SHOT)
