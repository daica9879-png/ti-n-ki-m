class_name GardenBatch
extends Node3D
## Mesh and material assembly shared by the island and biome gardens.
const DIR := "res://assets/models/lake/"
const MAPS := "res://assets/textures/pbr_details/"
var rng := RandomNumberGenerator.new()
var rock_color := Color("adae99")
var foliage_tint := Color.WHITE
var draw_limit := 0.0
var batches: Dictionary = {}

func _model(id: String,at: Vector3) -> Node3D:
	var source := load(DIR+id+".glb") as PackedScene
	var model := source.instantiate() as Node3D
	model.name = id
	add_child(model,true)
	model.position = at
	for part: Node in model.get_children():
		if part is MeshInstance3D:
			PbrMaterialEnhancer.use_painted_colors(part)
	return model


func _scatter(id: String,p: Vector3,s: Vector3,tilt:=0.0) -> void:
	if not batches.has(id):
		batches[id] = []
	var basis := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,tilt)
	batches[id].append(Transform3D(basis * Basis.from_scale(s),p))


func _flush() -> void:
	for id: String in batches:
		var source := _model(id,Vector3.ZERO) if id!="lotus" else (load("res://assets/models/details/lotus.glb") as PackedScene).instantiate() as Node3D
		var part := source.get_child(0) as MeshInstance3D
		PbrMaterialEnhancer.use_painted_colors(part)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part.mesh
		var poses: Array = batches[id]
		mm.instance_count = poses.size()
		for i in poses.size():
			var pose: Transform3D = poses[i]
			mm.set_instance_transform(i,pose*part.transform)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		if id.begins_with("schist"):
			var stone := part.get_active_material(0).duplicate() as StandardMaterial3D
			stone.albedo_color = rock_color
			stone.normal_scale = .48
			batch.material_override = stone
		if id in ["leaf_spray","sedge"]:
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/realm/lotus_leaves.gdshader")
			var src := part.get_active_material(0) as StandardMaterial3D
			mat.set_shader_parameter("tint",foliage_tint)
			mat.set_shader_parameter("pigment",src.albedo_texture)
			mat.set_shader_parameter("relief",src.normal_texture)
			mat.set_shader_parameter("grain",src.roughness_texture)
			mat.set_shader_parameter("light_map",src.emission_texture)
			batch.material_override = mat
		if id in ["sedge","lotus"]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.free()
		batch.visibility_range_end = draw_limit
		batch.visibility_range_end_margin = draw_limit*.12
		batch.name = "Garden_"+id
		add_child(batch)
	batches.clear()
