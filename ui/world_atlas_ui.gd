class_name WorldAtlasUI
extends Control

const Kit := preload("res://ui/small_magic_theme.gd")
const SITES := [Vector2(94,338),Vector2(172,236),Vector2(284,151),Vector2(375,279),
	Vector2(515,386),Vector2(203,53),Vector2(546,217),Vector2(502,70)]
const NAMES := ["Thanh Trúc","Cổ Trấn","Vân Tiêu","Kiếm Mộ","Tinh Không","Hàn Phong","Huyết Hải","Phế Tích"]
var _world: Node
var _map: Control
var _zones: Array = []
var _lock: CheckButton
var _here: Label
var _title: Label
var _info: Label
var _desc: Label
var _travel: Button
var _chosen := 0
var _buttons: Array[Button] = []

func _ready() -> void:
	var page := Kit.folio(self,"Giới Đồ","BÁT GIỚI    /    TRUYỀN TỐNG")
	_map = Control.new()
	_map.clip_contents = true
	Kit.place(page,_map,Rect2(40,108,655,446))
	_map.draw.connect(_paint)
	for i in SITES.size():
		var btn := Kit.button(_map,NAMES[i],Rect2(SITES[i]+Vector2(-61,15),Vector2(122,32)),_select.bind(i))
		btn.add_theme_font_size_override("font_size",14)
		_buttons.append(btn)
	_here = Kit.label(page,"",Rect2(720,108,324,32),15,Kit.JADE)
	Kit.line(page,Rect2(720,153,315,1))
	_title = Kit.label(page,"",Rect2(720,168,316,75),23,Kit.LIGHT,false,true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info = Kit.label(page,"",Rect2(720,249,318,57),14,Kit.GOLD)
	_desc = Kit.label(page,"",Rect2(720,310,320,122),15,Kit.PAPER)
	_desc.add_theme_font_size_override("font_size",14)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_lock = CheckButton.new()
	_lock.text = "Khóa theo cảnh giới"
	_lock.toggled.connect(_gate)
	Kit.place(page,_lock,Rect2(720,448,316,40))
	_travel = Kit.button(page,"Truyền tống",Rect2(720,506,316,46),_go)

func bind_world_manager(wm: Node) -> void:
	_world = wm

func refresh() -> void:
	if not _world:
		return
	_zones = _world.get_all_zones()
	_lock.set_pressed_no_signal(_world.enforce_realm_gate)
	for i in _zones.size():
		if _zones[i].id == _world.current_zone_id:
			_here.text = "Đang ở    " + _zones[i].name
			_select(i)
			break

func _select(i: int) -> void:
	_chosen = i
	var zone: Dictionary = _zones[i]
	_title.text = zone.name
	_info.text = "%s\nĐề xuất    %s" % [zone.size_label,zone.recommended_realm_name]
	_desc.text = zone.description
	var locked: bool = _world.enforce_realm_gate and GameState.realm_tier < int(zone.recommended_realm)
	var current: bool = zone.id == _world.current_zone_id
	_travel.disabled = locked or current
	_travel.text = "Đang ở đây" if current else ("Chưa đủ cảnh giới" if locked else "Truyền tống")
	_map.queue_redraw()
	for j in _buttons.size():
		_buttons[j].add_theme_stylebox_override("normal",Kit.box(Kit.BRONZE if i==j else Kit.WASH,Kit.GOLD if i==j else Kit.BRONZE,6,5))
		_buttons[j].tooltip_text = _zones[j].name

func _gate(value: bool) -> void:
	_world.enforce_realm_gate = value
	_select(_chosen)

func _go() -> void:
	if not _travel.disabled:
		hide()
		_world.travel_to_zone(_zones[_chosen].id,"")

func _paint() -> void:
	_map.draw_rect(Rect2(Vector2.ZERO,_map.size),Kit.PAPER)
	# Wash in receding mountain ridges, then draw the actual portal graph.
	for k in 5:
		var points := PackedVector2Array([Vector2(0,446)])
		for x in range(0,656,5):
			var ridge := absf(sin(0.019*x + 1.7*k)) * 77 + 12*sin(x*0.14+k)
			points.append(Vector2(x,93 + k*75 - ridge))
		points.append(Vector2(655,446))
		_map.draw_colored_polygon(points,Color(Kit.LACQUER,0.072))
	var river := PackedVector2Array()
	for j in range(0,447,2):
		river.append(Vector2(335+sin(j*0.016)*81+cos(j*0.053)*22,j))
	_map.draw_polyline(river,Color(Kit.PAPER,0.62),16,true)
	_map.draw_polyline(river,Color(Kit.LACQUER,0.44),9,true)
	var ids := _zones.map(func(zone): return zone.id)
	for i in _zones.size():
		for portal in _zones[i].portals:
			var j := ids.find(portal.target_zone)
			if j > i:
				_map.draw_dashed_line(SITES[i],SITES[j],Kit.BRONZE,2,5)
	for i in _zones.size():
		var pt: Vector2 = SITES[i]
		if i==_chosen:
			Kit.polygon(_map,pt,23,8,Kit.TEXT)
			Kit.polygon(_map,pt,20,4,Kit.BRONZE)
		_map.draw_circle(pt,13,Kit.TEXT)
		var tint := Kit.JADE if _zones[i].id == _world.current_zone_id else Kit.GOLD
		Kit.sigil(_map,pt,i%6,i%4,10,tint)
