extends CanvasLayer
const Kit := preload("res://ui/small_magic_theme.gd")
var sect_menu: SectCultivationMenu
var world_atlas: WorldAtlasUI
var mmorpg_hub: MmorpgHubUI
var minimap_radar: MinimapRadar
var _menus: Array[Control]
var _field := Control.new()
var _banner := Control.new()
var _title: Label
var _caption: Label
var _zone: Label
var _prompt: Label
var _tween: Tween
var _priority := false

func _ready() -> void:
	var root := Control.new()
	root.theme = Kit.make()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_field)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var marks := preload("res://ui/field_marks.gd").new()
	_field.add_child(marks)
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(_field,corner,Rect2(-272,14,264,158),Vector2(1,0))
	_zone = Kit.label(corner,"",Rect2(0,0,264,28),16,Kit.PAPER,true,true)
	minimap_radar = MinimapRadar.new()
	Kit.place(corner,minimap_radar,Rect2(80,33,104,104))
	var bottom := Control.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(_field,bottom,Rect2(-302,-53,284,38),Vector2.ONE)
	var mid := Control.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(_field,mid,Rect2(-310,-171,620,28),Vector2(0.5,1))
	_prompt = Kit.label(mid,"",Rect2(0,0,620,28),16,Kit.LIGHT,true)
	sect_menu = SectCultivationMenu.new()
	world_atlas = WorldAtlasUI.new()
	mmorpg_hub = MmorpgHubUI.new()
	_menus = [sect_menu,world_atlas,mmorpg_hub]
	for i in 3:
		var menu := _menus[i]
		root.add_child(menu)
		menu.visibility_changed.connect(_visibility)
		var btn := Kit.button(bottom,["Tab  Bí Tịch","N  Giới Đồ","U  Tiên Phủ"][i],Rect2(i*96,0,92,34),_toggle.bind(menu))
		btn.add_theme_font_size_override("font_size",13)
		btn.add_theme_stylebox_override("normal",Kit.box(Color(Kit.INK,0.45),Color.TRANSPARENT,14))
		btn.modulate.a = 0.76
		btn.mouse_entered.connect(func(): btn.modulate.a = 1.0)
		btn.mouse_exited.connect(func(): btn.modulate.a = 0.76)
	Kit.place(_field,_banner,Rect2(-310,18,620,82),Vector2(0.5,0))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Kit.label(_banner,"",Rect2(0,0,620,40),24,Kit.LIGHT,true,true)
	_caption = Kit.label(_banner,"",Rect2(0,41,620,30),15,Kit.PAPER,true)
	Events.zone_changed.connect(_arrival)
	Events.province_entered.connect(_province)
	Events.world_atlas_toggle_requested.connect(_toggle.bind(world_atlas))
	Events.lobby_toggle_requested.connect(_toggle.bind(mmorpg_hub))
	Events.npc_interaction_requested.connect(func(_id,npc,_role):
		_open(mmorpg_hub)
		mmorpg_hub.welcome(npc)
	)
	Events.portal_prompt_changed.connect(func(active,copy,_portal): _prompt.text = copy if active else "")
	Events.calligraphy_ultimate_triggered.connect(func(title,sub,_tint): _announce(title,sub,true))
	Events.notification_pushed.connect(_notice)

func bind_world_manager(wm: Node, player: Node3D = null) -> void:
	world_atlas.bind_world_manager(wm)
	mmorpg_hub.bind(wm,player)
	minimap_radar.bind(wm,player)

func _province(_index: int, province: Dictionary) -> void:
	_zone.text = "—  %s  —" % province.name
	_announce("✦  %s  ✦" % province.name,"Đại Hoang   ·   [N] Giới Đồ   ·   Giữ Ctrl khi bay để tăng tốc",true)

func _arrival(_id: String, zone: Dictionary) -> void:
	_zone.text = "—  %s  —" % zone.name
	_prompt.text = ""
	_announce("✦  %s  ✦" % zone.name,zone.get("size_label",""),true)
	if world_atlas.visible:
		world_atlas.refresh()

func _notice(copy: String) -> void:
	if _priority or Events.menu_active:
		return
	_announce(copy,"",false)

func _announce(title: String, sub: String, important: bool) -> void:
	if _tween:
		_tween.kill()
	_priority = important
	_title.add_theme_font_size_override("font_size",24 if important else 16)
	_title.text = title
	_caption.text = sub
	_banner.modulate.a = 0
	_tween = create_tween()
	_tween.tween_property(_banner,"modulate:a",1.0,0.24)
	_tween.tween_interval(1.64)
	_tween.tween_property(_banner,"modulate:a",0.0,0.54)
	_tween.tween_callback(func(): _priority = false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB, KEY_K: _toggle(sect_menu)
			KEY_U: _toggle(mmorpg_hub)
			KEY_N: _toggle(world_atlas)
			KEY_ESCAPE:
				if Events.menu_active:
					for menu in _menus:
						menu.hide()
				else:
					_open(sect_menu)
			_: return
		get_viewport().set_input_as_handled()

func _toggle(menu: Control) -> void:
	if menu.visible:
		menu.hide()
	else:
		_open(menu)

func _open(menu: Control) -> void:
	for panel in _menus:
		panel.visible = panel == menu
	menu.call("refresh")

func _visibility() -> void:
	Events.menu_active = _menus.any(func(m): return m.visible)
	_field.visible = not Events.menu_active

func _exit_tree() -> void:
	Events.menu_active = false
