extends Sprite3D

const ATLAS := preload("res://assets/vfx/sect_apparitions.webp")
const SKILLS := ["thai_thanh_kiem_vuc", "nhu_lai_thien_giang", "thap_nhi_anh_sat", "co_thu_than_lam", "bat_hoang_loi_long", "co_than_chan_than"]
const DURATION := [2.1, 1.4, 1.6, 2.8, 3.35, 4.6]

static func summon(parent: Node, caster: Node3D, id: String, facing: Vector3) -> void:
	var index := SKILLS.find(id)
	if index < 0 or not parent:
		return
	var spirit := Sprite3D.new()
	spirit.texture = ATLAS
	spirit.hframes = 3
	spirit.vframes = 2
	spirit.frame = index
	spirit.pixel_size = 0.016
	spirit.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spirit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spirit)
	var camera := caster.get_viewport().get_camera_3d()
	var back := Vector3.FORWARD
	var side := Vector3.RIGHT
	if camera:
		back = -Vector3(camera.global_basis.z.x, 0, camera.global_basis.z.z).normalized()
		side = Vector3(camera.global_basis.x.x, 0, camera.global_basis.x.z).normalized()
	var start := caster.global_position
	var tween := spirit.create_tween()
	tween.tween_method(func(t: float):
		var center := caster.global_position if index >= 4 and is_instance_valid(caster) else start
		var offset := back * 2.8 + Vector3.UP * 3.5
		match index:
			0: offset.y += 2.6 - 3.0 * smoothstep(0.17, 0.34, t)
			1: offset = facing * 4.5 + Vector3.UP * (6.2 - 3.4 * smoothstep(0.15, 0.31, t))
			2: offset.y += 0.55 * sin(t * TAU)
			3: offset.y -= 2.3 * (1.0 - smoothstep(0.0, 0.25, t))
			4: offset += side * sin(t * TAU) * 3.6 + Vector3.UP * cos(t * TAU) * 0.9
			5: offset.y -= absf(sin(t * PI * 4.0)) * 0.65
		spirit.global_position = center + offset
		spirit.modulate.a = smoothstep(0, 0.075, t) * (1.0 - smoothstep(0.73, 1.0, t))
		spirit.scale = Vector3.ONE * lerpf(0.68, 1.0, smoothstep(0, 0.19, t))
	, 0.0, 1.0, float(DURATION[index]))
	tween.tween_callback(spirit.queue_free)
