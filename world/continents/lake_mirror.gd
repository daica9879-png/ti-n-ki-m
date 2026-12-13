class_name LakeMirror
extends SubViewport
## One reflection per water plane, excluding the ground underside and the water itself.
var eye := Camera3D.new()
var level := 0.0

static func attach(parent: Node3D,water: MeshInstance3D,material: ShaderMaterial) -> void:
	var view := LakeMirror.new()
	view.level = water.position.y
	parent.add_child(view)
	water.layers = 1 << 17
	for child in parent.get_children():
		if child is MeshInstance3D and child.name == "BiomeTerrainMesh":
			child.layers = water.layers
	material.set_shader_parameter("mirror_map",view.get_texture())
	material.set_shader_parameter("has_mirror",true)

func _init() -> void:
	name = "LakeMirror"
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	size = Vector2i(640,360)
	eye.cull_mask = 1
	add_child(eye)
	eye.current = true
	process_priority = 100

func _process(_delta: float) -> void:
	var cam := get_parent().get_viewport().get_camera_3d()
	if not cam:
		return
	var screen := get_parent().get_viewport().get_visible_rect().size
	var width := clampi(int(screen.x*.6),320,1024)
	var target := Vector2i(width,maxi(1,roundi(width*screen.y/maxf(1,screen.x))))
	if size!=target:
		size = target
	eye.projection = cam.projection
	eye.size = cam.size
	eye.fov = cam.fov
	eye.far = cam.far
	eye.keep_aspect = cam.keep_aspect
	var xf := cam.global_transform
	var flip := Vector3(1,-1,1)
	eye.global_transform = Transform3D(Basis(xf.basis.x*flip,-xf.basis.y*flip,xf.basis.z*flip),xf.origin*flip+Vector3.UP*2.0*level)
