extends Node3D
## Socket-local effects. Never change a shared mesh or its original PBR materials.
const SILK := preload("res://shaders/relic_light.gdshader")
const EDGE := preload("res://shaders/relic_edge.gdshader")
const BLADE := preload("res://shaders/legend_blade.gdshader")
static var _weapons := preload("res://world/data/viet_collection.gd").new()
const PALETTE := {
	&"sword_thanh_lien":Color("#27EBFF"), &"sword_xich_viem":Color("#FF601A"),
	&"sword_u_minh":Color("#B36AFF"), &"sword_van_moc":Color("#27EF8C"),
	&"sword_thien_loi":Color("#678FFF")
}
var _lamp := OmniLight3D.new()
var _thread := ShaderMaterial.new()
var _edge := ShaderMaterial.new()
var _surge := 0.0
var _time := 0.0
const BASE_ENERGY := 0.54

static func _strip_socket_geometry(hero: Node3D, bone: int) -> void:
	# Only the six bundled, rigidly weighted rigs. Swords share surfaces with
	# clothing and ornaments, so omit only triangles belonging to WeaponSocket.
	for mi: MeshInstance3D in hero.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh:
			continue
		var revised := ArrayMesh.new()
		var materials: Array[Material] = []
		var changed := false
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			if arrays[Mesh.ARRAY_BONES] != null and arrays[Mesh.ARRAY_INDEX] != null:
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var kept := PackedInt32Array()
				for n in range(0,indices.size(),3):
					if bones[4*indices[n]] == bone and bones[4*indices[n+1]] == bone and bones[4*indices[n+2]] == bone:
						changed = true
						continue
					kept.append(indices[n])
					kept.append(indices[n+1])
					kept.append(indices[n+2])
				if kept.is_empty():
					continue
				arrays[Mesh.ARRAY_INDEX] = kept
			revised.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			materials.append(mi.get_active_material(surface))
		if changed:
			mi.mesh = revised
			for i in materials.size():
				mi.set_surface_override_material(i,materials[i])

static func _legend(slot: StringName, held := false) -> Node3D:
	var mesh := _weapons.make(String(slot))
	if not mesh:
		return null
	var surface := ShaderMaterial.new()
	surface.shader = BLADE
	surface.set_shader_parameter("tint",PALETTE[slot])
	mesh.material_override = surface
	# Show the inlay broadside in hand, and face it upwards in flight.
	mesh.rotation_degrees.y = 68.0 if held else 0.0
	var pivot := Node3D.new()
	pivot.name = "Legend_"+String(slot)
	pivot.add_child(mesh)
	return pivot

static func bind_hero(hero: Node3D, rig: AAARigAdapter, sect: String, bundled: bool) -> void:
	if not rig.skeleton or rig.weapon_bone_idx < 0:
		return
	var slot := ModelCatalog.weapon_slot_for_sect(sect)
	var drop := AssetDropRegistry.weapon(slot)
	var use_legend := not drop and bundled
	if use_legend:
		drop = _legend(slot,true)
	if drop and bundled:
		_strip_socket_geometry(hero,rig.weapon_bone_idx)
	var anchor := BoneAttachment3D.new()
	anchor.name = "RelicSocket"
	anchor.bone_name = rig.skeleton.get_bone_name(rig.weapon_bone_idx)
	rig.skeleton.add_child(anchor)
	if drop:
		drop.rotation_degrees.x = 90.0
		drop.position.z = 0.0 if use_legend else 0.13
		drop.scale = Vector3.ONE*0.82
		anchor.add_child(drop)
		imbue(drop,slot,1.66)
		return
	# Default rig weapons are embedded, including the two short palm foci.
	var reach := 1.45
	var radius := 0.107
	if bundled and slot in [&"sword_van_moc",&"sword_thien_loi",&"sword_u_minh"]:
		reach = 1.56 if slot==&"sword_u_minh" else 1.34
		radius = 0.164
	elif bundled and slot==&"sword_xich_viem":
		reach = 0.40
		radius = 0.18
	var pivot := Node3D.new()
	anchor.add_child(pivot)
	if not bundled or slot in [&"sword_thanh_lien",&"sword_xich_viem"]:
		pivot.rotation_degrees.x = 90.0
		pivot.position.z = 0.12 if slot==&"sword_thanh_lien" else 0.0
	if bundled and slot == &"sword_u_minh":
		pivot.rotation_degrees.z = 16
	imbue(pivot,slot,reach,radius,false)

static func sword(slot: StringName) -> Node3D:
	var model := AssetDropRegistry.weapon(slot)
	var reach := 1.66
	if not model:
		model = _legend(slot)
	if not model:
		var scene := load(ModelCatalog.SLOT_PATHS[slot]) as PackedScene
		model = scene.instantiate() as Node3D
		reach = AssetDropRegistry.bounds_of(model).end.y
	imbue(model,slot,reach)
	return model

static func imbue(model: Node3D, slot: StringName, reach: float, radius := 0.14, overlay := true) -> void:
	var aura := new()
	aura.name = "RelicAura"
	var tint: Color = PALETTE[slot]
	aura._thread.shader = SILK
	aura._edge.shader = EDGE
	aura._thread.set_shader_parameter("tint",tint)
	aura._thread.set_shader_parameter("reach",reach)
	aura._thread.set_shader_parameter("width",radius)
	aura._thread.set_shader_parameter("twist",-1.0 if slot==&"sword_u_minh" else 1.0)
	aura._edge.set_shader_parameter("tint",tint)
	if overlay:
		for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			mi.material_overlay = aura._edge
	var filaments := MeshInstance3D.new()
	filaments.mesh = _weave()
	filaments.material_override = aura._thread
	filaments.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	filaments.custom_aabb = AABB(Vector3(-1,-1,-1),Vector3(2,reach+2,2))
	aura.add_child(filaments)
	aura._lamp.light_color = tint
	aura._lamp.position.y = reach*0.48
	aura._lamp.omni_range = 2.65
	aura._lamp.shadow_enabled = false
	aura._lamp.light_specular = 0.2
	aura.add_child(aura._lamp)
	model.add_child(aura)

static func _weave() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip in 17:
		var segments := 48 if strip<2 else 1
		for j in segments:
			for corner: int in [0,1,2,2,1,3]:
				var uv := Vector2(corner%2,(j+(corner>>1))/float(segments))
				st.set_uv(uv)
				st.set_uv2(Vector2(strip,0))
				st.add_vertex(Vector3(uv.x*2-1,uv.y*2-1,0))
	return st.commit()

func _ready() -> void:
	Events.art_charge.connect(func(_slot,_school,_point,_duration): _surge = 0.81)
	Events.art_impact.connect(func(_slot,_school,_point): _surge = 1.0)
	Events.weapon_swing.connect(func(): _surge = 0.73)

func _process(delta: float) -> void:
	_time += delta
	_surge = move_toward(_surge,0.0,delta*1.65)
	if not is_visible_in_tree():
		return
	_lamp.light_energy = BASE_ENERGY + sin(_time*3.3)*0.085 + _surge*1.5
	_thread.set_shader_parameter("surge",_surge)
	_edge.set_shader_parameter("surge",_surge)
