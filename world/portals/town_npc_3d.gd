class_name TownNpc3D
extends Node3D
## Interactive NPC. Local substitutions take priority over provincial portraits.
## Press [G] near any of the 7 Hub NPCs to open their Forge / Alchemy / Tower / Mount / Trade tab!

var npc_id: String = "npc_master"
var npc_name: String = "Chưởng Môn Trưởng Lão"
var npc_role: String = "tower"
var _sign: Label3D
var _player_near: bool = false
var _adapter: AAARigAdapter = null

func setup(id: String, display_name: String, role: String, slot: StringName, catalog: ModelCatalog, portrait := "") -> void:
	npc_id = id
	npc_name = display_name
	npc_role = role

	var rig: Node3D
	if not portrait.is_empty() and not AssetDropRegistry.has_drop(slot):
		rig = catalog.viet.make(portrait,1.87)
	if rig:
		rig.rotation_degrees.y = 25.0
		add_child(rig)
	else:
		rig = catalog.spawn_raw(slot, 1.0)
		rig.name = "NpcModel3D"
		add_child(rig)
		_adapter = AAARigAdapter.new()
		add_child(_adapter)
		_adapter.bind_model(rig)

	var lbl := Label3D.new()
	_sign = lbl
	lbl.text = npc_name
	lbl.visible = false
	lbl.position = Vector3(0.0, 2.35, 0.0)
	lbl.pixel_size = 0.0068
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1.0, 0.90, 0.52)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.05, 0.06, 0.10, 0.92)
	add_child(lbl)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 3
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new(); sph.radius = 3.6
	cs.shape = sph
	area.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(_on_exit)

func _unhandled_input(event: InputEvent) -> void:
	if Events.menu_active or not _player_near:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_G:
			Events.npc_interaction_requested.emit(npc_id, npc_name, npc_role)

func _on_enter(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_sign.show()
		Events.portal_prompt_changed.emit(true, "[G] Gặp %s" % npc_name, self)

func _on_exit(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_sign.hide()
		Events.portal_prompt_changed.emit(false, "", self)
