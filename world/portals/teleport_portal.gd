class_name AncientTeleportPortal
extends Node3D
## 3D Ancient Teleport Portal (Cổ Truyền Tống Trận / Tinh Không Cổ Môn)
## Connects zones seamlessly via proximity prompt ([G]) OR walking/flying straight into the vortex!

signal portal_activated(portal: AncientTeleportPortal)

const VORTEX_SHADER := preload("res://shaders/portal_vortex_hdr.gdshader")

var portal_id: String = ""
var target_zone_id: String = ""
var target_portal_id: String = ""
var display_label: String = ""
var min_realm: int = 0
var style: String = "ancient_array"
var portal_color: Color = Color(0.35, 0.95, 1.0)

var _vortex_mesh: MeshInstance3D = null
var _spin_ring: Node3D = null
var _label_3d: Label3D = null
var _player_inside: bool = false
var _t: float = 0.0

func setup(cfg: Dictionary, catalog: ModelCatalog) -> void:
	portal_id = String(cfg.get("id", "portal"))
	target_zone_id = String(cfg.get("target_zone", ""))
	target_portal_id = String(cfg.get("target_portal", ""))
	display_label = String(cfg.get("label", target_zone_id))
	min_realm = int(cfg.get("min_realm", 0))
	style = String(cfg.get("style", "ancient_array"))
	var c_arr: Array = cfg.get("color", [0.35, 0.95, 1.0])
	if c_arr.size() >= 3:
		portal_color = Color(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]))

	var is_star := (style == "star_void")
	var frame := catalog.spawn_raw(&"star_void_gate" if is_star else &"teleport_array", 0.92 if is_star else 1.0)
	frame.name = "PortalFrame3D"
	add_child(frame)
	if is_star:
		_spin_ring = frame

	# Swirling HDR Spatial Vortex Disc inside the archway!
	_vortex_mesh = MeshInstance3D.new()
	var qm := SphereMesh.new()
	qm.radius = 4.6 if is_star else 2.025
	qm.height = qm.radius * 2.0
	_vortex_mesh.scale.z = 0.33
	_vortex_mesh.mesh = qm
	_vortex_mesh.position = Vector3(0.0, 6.25 if is_star else 2.85, 0.0)
	var vmat := ShaderMaterial.new()
	vmat.shader = VORTEX_SHADER
	vmat.set_shader_parameter("core_color", portal_color)
	vmat.set_shader_parameter("rim_color", portal_color.lerp(Color(0.82, 0.55, 1.0), 0.45))
	vmat.set_shader_parameter("hdr_strength", 1.48 if is_star else 1.32)
	_vortex_mesh.material_override = vmat
	_vortex_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vortex_mesh)

	# Glowing Point Light illuminating surrounding architecture
	var lgt := OmniLight3D.new()
	lgt.light_color = portal_color
	lgt.light_energy = 4.2 if is_star else 3.0
	lgt.omni_range = 18.0 if is_star else 12.0
	lgt.position = Vector3(0.0, 5.2 if is_star else 2.8, 0.0)
	add_child(lgt)

	# Floating 3D Destination Signpost above the gate
	_label_3d = Label3D.new()
	_label_3d.visibility_range_end = 66.0
	var realm_hint := ""
	if min_realm >= 4:
		realm_hint = "\n★ Đề Xuất: Thông Huyền / Vấn Đạo · [G] Vào ★"
	elif min_realm >= 3:
		realm_hint = "\n◆ Đề Xuất: Hóa Anh+ · [G] Truyền Tống ◆"
	else:
		realm_hint = "\n◈ [G] Hoặc Bước Vào Cổng Truyền Tống ◈"
	_label_3d.text = "❖ %s ❖%s" % [display_label, realm_hint]
	_label_3d.position = Vector3(0.0, 12.4 if is_star else 5.6, 0.0)
	_label_3d.pixel_size = 0.011 if is_star else 0.0085
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.modulate = portal_color.lerp(Color.WHITE, 0.45)
	_label_3d.outline_size = 10
	_label_3d.outline_modulate = Color(0.04, 0.06, 0.12, 0.92)
	add_child(_label_3d)

	# Proximity trigger Area3D
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 # Player is on layer 2 (let's also allow layer 1/2 by using mask 3)
	area.collision_mask = 3
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 6.2 if is_star else 4.2
	cs.shape = sph
	area.position = Vector3(0.0, 3.0, 0.0)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	_t += delta
	if _vortex_mesh:
		_vortex_mesh.position.y = (6.25 if style == "star_void" else 2.85) + sin(_t * 2.2) * 0.10
	if _spin_ring:
		_spin_ring.position.y = sin(_t * 1.4) * 0.25

func _unhandled_input(event: InputEvent) -> void:
	if Events.menu_active:
		return
	if not _player_inside:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_G:
			portal_activated.emit(self)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		Events.portal_prompt_changed.emit(true, "[G] Truyền Tống → %s" % display_label, self)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		Events.portal_prompt_changed.emit(false, "", self)

func get_arrival_position() -> Vector3:
	# Place arriving cultivator cleanly in front of the portal facing away from the vortex!
	var fwd := global_transform.basis.z.normalized()
	return global_position + fwd * (5.2 if style == "star_void" else 4.2) + Vector3(0.0, 0.35, 0.0)
