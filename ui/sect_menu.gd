class_name SectCultivationMenu
extends Control

const Kit := preload("res://ui/small_magic_theme.gd")
const AXES := ["dao_path","constitution","manual","slot_dash","slot_q","slot_e","slot_r"]
const LISTS := ["dao_paths","constitutions","core_manuals","dash_skills","q_skills","e_skills","r_skills"]
const HEADINGS := ["Đạo lộ","Căn cốt","Tâm pháp","Shift","Q","E","R"]
var _cards: Array[Button] = []
var _options: Array[OptionButton] = []
var _stamps: Array[Control] = []
var _stats: Label
var _body := OptionButton.new()
var _outfit := OptionButton.new()
var _page: Control

func _ready() -> void:
	_page = Kit.folio(self,"Bí Tịch","CÔNG PHÁP    /    LỤC ĐẠI TÔNG MÔN")
	var sects := GameState.builder.get_supreme_sects()
	for i in sects.size():
		_card(i,sects[i])
	Kit.line(_page,Rect2(536,296,1,236))
	Kit.label(_page,"Đạo tu hành",Rect2(42,284,290,38),21,Kit.LIGHT,false,true)
	Kit.label(_page,"Chiêu thức",Rect2(572,284,290,38),21,Kit.LIGHT,false,true)
	for i in AXES.size():
		_selector(i)
	Kit.label(_page,"Dáng",Rect2(44,488,53,40),15,Kit.JADE)
	_body.fit_to_longest_item = false
	_body.add_item("Tự động")
	_body.set_item_metadata(0, "")
	for key in CultivationBuilder.BODIES:
		_body.add_item(CultivationBuilder.BODIES[key])
		_body.set_item_metadata(_body.item_count-1, key)
	_body.item_selected.connect(func(index): GameState.change_body(_body.get_item_metadata(index)))
	Kit.place(_page,_body,Rect2(98,488,126,39))
	Events.body_changed.connect(refresh)
	Kit.label(_page,"Y phục",Rect2(236,488,65,40),15,Kit.JADE)
	_outfit.clip_text = true
	_outfit.fit_to_longest_item = false
	_outfit.add_item("Theo đạo tu")
	_outfit.set_item_metadata(0, "")
	for key in CultivationBuilder.OUTFITS:
		_outfit.add_item(CultivationBuilder.OUTFITS[key])
		_outfit.set_item_metadata(_outfit.item_count-1, key)
	_outfit.item_selected.connect(func(index): GameState.change_outfit(_outfit.get_item_metadata(index)))
	Kit.place(_page,_outfit,Rect2(302,488,201,39))
	Events.outfit_changed.connect(func(_key): refresh())
	Kit.line(_page,Rect2(40,539,998,1))
	_stats = Kit.label(_page,"",Rect2(40,545,998,34),15,Kit.PAPER,true)
	Events.build_changed.connect(func(_sect,_summary): refresh())
	refresh()

func _card(i: int, sect: Dictionary) -> void:
	var btn := Kit.button(_page,"",Rect2(41+i*168,100,156,167),GameState.switch_supreme_sect.bind(i))
	btn.tooltip_text = sect.name
	var art := TextureRect.new()
	art.texture = load("res://assets/tienkiem/portraits/%s.jpg" % Kit.PORTRAITS[i])
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(btn,art,Rect2(4,4,148,123))
	Kit.label(btn,Kit.TITLES[i],Rect2(3,128,150,34),17,Kit.PAPER,true,true)
	var seal := Control.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(btn,seal,Rect2(5,95,32,32))
	seal.draw.connect(func():
		seal.draw_circle(Vector2(16,16),15,Kit.WASH)
		Kit.sigil(seal,Vector2(16,16),i,i%4,13,Kit.ELEMENTS[i])
	)
	_cards.append(btn)

func _selector(i: int) -> void:
	var origin := Vector2(44,332+52*i) if i<3 else Vector2(575,332+(i-3)*50)
	if i>=3:
		var stamp := Control.new()
		Kit.place(_page,stamp,Rect2(origin,Vector2(40,40)))
		stamp.draw.connect(func():
			var skill := GameState.builder.get_skill_dict(AXES[i].trim_prefix("slot_"))
			var family := maxi(0,Kit.SECTS.find(skill.sect))
			Kit.sigil(stamp,Vector2(20,20),family,i-3,17,Kit.ELEMENTS[family])
		)
		_stamps.append(stamp)
	var left := 47 if i>=3 else 0
	Kit.label(_page,HEADINGS[i],Rect2(origin+Vector2(left,0),Vector2(102-left,40)),15,Kit.GOLD)
	var opt := OptionButton.new()
	opt.fit_to_longest_item = false
	opt.clip_text = true
	for item in GameState.builder.techs_data.get(LISTS[i],[]):
		opt.add_item(item.name)
		opt.set_item_metadata(opt.item_count-1,item.id)
		opt.get_popup().set_item_tooltip(opt.item_count-1,item.get("desc",""))
	opt.item_selected.connect(func(index): GameState.customize_build(AXES[i],str(opt.get_item_metadata(index))))
	Kit.place(_page,opt,Rect2(origin+Vector2(104,0),Vector2(355,39)))
	_options.append(opt)

func refresh() -> void:
	var b := GameState.builder
	if b == null:
		return
	for i in _cards.size():
		var selected: bool = b.sect_id == b.get_supreme_sects()[i].id
		_cards[i].add_theme_stylebox_override("normal",Kit.box(Kit.BRONZE if selected else Kit.INK,Kit.LIGHT if selected else Kit.BRONZE))
		_cards[i].modulate = Color.WHITE if selected else Color(0.79,0.82,0.89)
	for i in _options.size():
		var opt := _options[i]
		var id: String = b.get("core_manual_id" if i==2 else AXES[i]+"_id")
		for index in opt.item_count:
			if opt.get_item_metadata(index) == id:
				opt.select(index)
				opt.tooltip_text = opt.get_popup().get_item_tooltip(index)
				break
	for stamp in _stamps:
		stamp.queue_redraw()
	_body.select(CultivationBuilder.BODIES.keys().find(b.body_id)+1)
	_outfit.set_item_text(0, "Theo đạo tu" if b.body_id == "" else "Đồ cơ bản")
	_outfit.disabled = b.body_id != ""
	_outfit.select(0 if _outfit.disabled else CultivationBuilder.OUTFITS.keys().find(b.outfit_id)+1)
	_stats.text = "Sinh mệnh  %d      ·      Công  %d      ·      Giáp  %d      ·      Phá thế  %.0f%%      ·      Lướt  %.1f m      ·      Tu vi  %.0f / %.0f" % [
		GameState.get_max_hp(),GameState.get_atk(),GameState.player_stats.armor,
		GameState.player_stats.posture_pwr*100,GameState.player_stats.blink_range,GameState.current_qi,GameState.get_qi_need()]
