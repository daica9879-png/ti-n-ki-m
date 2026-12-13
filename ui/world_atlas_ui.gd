class_name WorldAtlasUI
extends Control

const Atlas := preload("res://world/frontier/atlas.gd")
const Landmarks := preload("res://world/frontier/landmarks.gd")
const Kit := preload("res://ui/small_magic_theme.gd")
const SITES := [Vector2(94,338),Vector2(172,236),Vector2(284,151),Vector2(375,279),
	Vector2(515,386),Vector2(203,53),Vector2(546,217),Vector2(523,70),Vector2(75,121),Vector2(357,53),Vector2(242,380),Vector2(425,142)]
const NAMES := ["Thanh Trúc","Cổ Trấn","Vân Tiêu","Kiếm Mộ","Tinh Không","Hàn Phong","Huyết Hải","Phế Tích","Vạn Thú","Dung Nham","Hoàng Tuyền","Thanh Liên"]
var _world: Node
var _map: Control
var _land: Control
var _pins: Array[Button] = []
var _tabs: Array[Button] = []
var _mainland := false
var _cursor: Control
var _current_pos: Label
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
	var page := Kit.folio(self,"Giới Đồ","")
	_tabs.append(Kit.button(page,"Đại Hoang  ·  36 châu",Rect2(518,28,196,36),_page.bind(true)))
	_tabs.append(Kit.button(page,"Mười Hai Cảnh",Rect2(725,28,151,36),_page.bind(false)))
	_land = Control.new()
	_land.clip_contents = true
	Kit.place(page,_land,Rect2(40,108,655,446))
	_land.draw.connect(_paint_land)
	for i in Atlas.SIDE*Atlas.SIDE:
		var at := _project(Atlas.center(i))
		var btn := Kit.button(_land,"",Rect2(at+Vector2(-51,3),Vector2(102,29)),_select.bind(i))
		btn.add_theme_font_size_override("font_size",14)
		_pins.append(btn)
	_cursor = Control.new()
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_land.add_child(_cursor)
	_cursor.draw.connect(_draw_pointer)
	_current_pos = Kit.label(page,"",Rect2(720,133,320,20),13,Kit.DIM)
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
	_zones = _world.get_all_zones() + _world.zones_data.expeditions + [_world.zones_data.garden]
	_lock.set_pressed_no_signal(_world.enforce_realm_gate)
	_page(_world.current_zone_id == Atlas.ID)

func _page(mainland: bool) -> void:
	_mainland = mainland
	_land.visible = mainland
	_map.visible = not mainland
	for j in _tabs.size():
		_tabs[j].add_theme_stylebox_override("normal", Kit.box(Kit.BRONZE if (j==0)==mainland else Kit.WASH,Kit.GOLD,4,5))
	var here: Dictionary = _world.current_zone_dict
	_here.text = "Đang ở    " + here.name
	var selected := Atlas.START if mainland else 0
	if _world.frontier_stream:
		var current: int = _world.frontier_stream.region_index
		_here.text = "Đang ở    " + str(_world.world_spec.frontier.regions[current].name)
		if mainland:
			selected = current
	elif not mainland:
		selected = maxi(0,_zones.find(here))
	_current_pos.visible = _world.frontier_stream != null
	_cursor.visible = _current_pos.visible
	_select(selected)

func _project(point: Vector2) -> Vector2:
	return (point/Atlas.HALF + Vector2.ONE)*0.5*_land.size

func _draw_pointer() -> void:
	_cursor.draw_circle(Vector2.ZERO,6,Kit.INK)
	_cursor.draw_circle(Vector2.ZERO,4.5,Kit.JADE)
	_cursor.draw_circle(Vector2.ZERO,1.8,Kit.LIGHT)

func _process(_delta: float) -> void:
	if visible and _world and _world.frontier_stream:
		var pos: Vector3 = _world.player.global_position
		_cursor.position = _project(Vector2(pos.x,pos.z)).clamp(Vector2.ONE*6,_land.size-Vector2.ONE*6)
		_current_pos.text = "X  %d     Z  %d    ·    Cao %d m" % [pos.x,pos.z,pos.y]

func _province(i: int) -> void:
	var regions: Array = _world.world_spec.frontier.regions
	var r: Dictionary = regions[i]
	_title.text = r.name
	var pos := Atlas.center(i)
	var realm: Dictionary = GameState.realms_data.realms[int(r.tier)]
	_info.text = "2 × 2 km    ·    X %d    Z %d\nĐề xuất    %s" % [pos.x,pos.y,realm.name]
	var boss: String = GameState.realms_data.enemy_roles[r.boss].name
	_desc.text = "%s %s\n[G]  %s   ·   Ven đường\n%s   ·   Phía bắc 200 m" % [Landmarks.NPC_NAMES[r.npc],r.short,r.resource,boss]
	if r.has("expedition"):
		_desc.text += "\nCổng nam  →  " + str(_world.zones_by_id[r.expedition].name)
	if _world.zones_by_id.has(r.gate):
		_desc.text += "\nCổng phía đông  →  " + str(_world.zones_by_id[r.gate].name)
	var locked: bool = _world.enforce_realm_gate and GameState.realm_tier < int(r.tier)
	var p: Vector3 = _world.player.global_position
	var near: bool = _world.frontier_stream != null and Vector2(p.x,p.z).distance_to(Atlas.spawn(i))<5
	_travel.disabled = locked or near
	_travel.text = "Đang ở đây" if near else ("Chưa đủ cảnh giới" if locked else "Đến "+str(r.short))
	for j in regions.size():
		_pins[j].text = regions[j].short
		_pins[j].tooltip_text = regions[j].name
		_pins[j].add_theme_stylebox_override("normal",Kit.box(Kit.BRONZE if i==j else Kit.WASH,Kit.GOLD if i==j else Kit.BRONZE,6,5))
	_land.queue_redraw()

func _paint_land() -> void:
	if not _world:
		return
	var regions: Array = _world.world_spec.frontier.regions
	var tile := _land.size/Atlas.SIDE
	_land.draw_rect(Rect2(Vector2.ZERO,_land.size),Kit.PAPER)
	for i in regions.size():
		var pt := _project(Atlas.center(i))
		var corner := pt - tile*0.5
		var wash := Color(regions[i].color)
		_land.draw_rect(Rect2(corner,tile),Color(wash,0.32))
		for layer in 3:
			var ridge := PackedVector2Array([corner+Vector2(0,tile.y)])
			for k in 33:
				var h := absf(sin(k*0.2+layer+i))*0.28 + sin(k*0.97+i)*0.05
				ridge.append(corner+tile*Vector2(k/32.0,0.42+layer*0.21-h))
			ridge.append(corner+tile)
			_land.draw_colored_polygon(ridge,Color(Kit.LACQUER,0.076))
		_land.draw_rect(Rect2(corner,tile),Color(Kit.BRONZE,0.4),false,1)
	for i in regions.size():
		var at := _project(Atlas.center(i))+Vector2(0,-17)
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var j := Atlas.region_at(Atlas.center(i)+axis*Atlas.REGION)
			if j<regions.size() and Atlas.center(i).distance_to(Atlas.center(j))==Atlas.REGION:
				_land.draw_dashed_line(at,_project(Atlas.center(j))+Vector2(0,-17),Kit.BRONZE,1.5,5)
		Kit.polygon(_land,at,20 if _chosen==i else 15,8,Kit.TEXT)
		if _chosen==i:
			Kit.polygon(_land,at,18,8,Kit.BRONZE)
		Kit.sigil(_land,at,i%6,i%4,12,Kit.LIGHT if regions[i].gate else Kit.PAPER)

func _select(i: int) -> void:
	_chosen = i
	if _mainland:
		_province(i)
		return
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
		if _mainland:
			_world.jump_to_province(_chosen)
		else:
			_world.travel_to_zone(_zones[_chosen].id,"",int(_zones[_chosen].recommended_realm))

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
