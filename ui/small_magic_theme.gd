extends RefCounted
## Shared pigments and typesetting for the field HUD and the three folios.
const INK := Color("#0C101A")
const WASH := Color(0.047,0.063,0.102,0.78)
const PAPER := Color("#F4ECDC")
const TEXT := Color("#1A1E29")
const GOLD := Color("#D9B872")
const LIGHT := Color("#FFE4A3")
const DIM := Color("#BCC8CC")
const JADE := Color("#59E1BB")
const CINNABAR := Color("#EF5753")
const LACQUER := Color("#273945")
const BRONZE := Color("#77684C")
const ELEMENTS := [Color("#79E8FF"),Color("#FFC564"),Color("#C495FF"),JADE,Color("#95B7FF"),Color("#FF8858")]
const SECTS := ["thai_thanh_kiem_cac","cuu_tieu_chuong_dien","u_minh_don_tong","van_moc_dan_coc","thien_loi_chien_vien","co_than_nhat_mach"]
const TITLES := ["Thái Thanh","Cửu Tiêu","U Minh","Vạn Mộc","Thiên Lôi","Cổ Thần"]
const PORTRAITS := ["kiem_ton","chu_tuoc","luyen_hon","cam_che","tuyet_vuc","co_than"]

static func box(fill: Color, line := Color.TRANSPARENT, radius := 3, pad := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = line
	style.set_border_width_all(1 if line.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	return style

static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 15
	for kind in ["Button","OptionButton","CheckButton","PopupMenu"]:
		theme.set_color("font_color",kind,PAPER)
		theme.set_color("font_hover_color",kind,LIGHT)
		theme.set_color("font_pressed_color",kind,GOLD)
		theme.set_color("font_disabled_color",kind,Color(DIM,0.6))
		theme.set_stylebox("normal",kind,box(Color(LACQUER,0.58),Color(GOLD,0.34),3,7))
		theme.set_stylebox("disabled",kind,box(Color(INK,0.43),Color(BRONZE,0.4),3,7))
		theme.set_stylebox("hover",kind,box(LACQUER,GOLD,3,7))
		theme.set_stylebox("pressed",kind,box(Color(BRONZE,0.65),LIGHT,3,7))
		theme.set_stylebox("focus",kind,box(Color.TRANSPARENT,Color(GOLD,0.58),3))
	theme.set_stylebox("panel","PopupMenu",box(INK,GOLD,4,8))
	theme.set_constant("v_separation","PopupMenu",12)
	theme.set_color("font_color","Label",PAPER)
	theme.set_color("font_shadow_color","Label",Color(INK,0.91))
	theme.set_constant("shadow_offset_y","Label",2)
	theme.set_constant("shadow_offset_x","Label",1)
	theme.set_constant("shadow_outline_size","Label",2)
	return theme

static func place(parent: Node, item: Control, rect: Rect2, anchor := Vector2.ZERO) -> void:
	parent.add_child(item)
	item.set_anchor(SIDE_LEFT,anchor.x)
	item.set_anchor(SIDE_RIGHT,anchor.x)
	item.set_anchor(SIDE_TOP,anchor.y)
	item.set_anchor(SIDE_BOTTOM,anchor.y)
	item.offset_left = rect.position.x
	item.offset_top = rect.position.y
	item.offset_right = rect.end.x
	item.offset_bottom = rect.end.y

static func label(parent: Node, copy: String, rect: Rect2, pixels := 15, tint := PAPER, centered := false, serif := false) -> Label:
	var l := Label.new()
	l.text = copy
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",tint)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if serif:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Noto Serif","DejaVu Serif","Georgia","Times New Roman"])
		l.add_theme_font_override("font",face)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent,l,rect)
	return l

static func button(parent: Node, copy: String, rect: Rect2, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = copy
	btn.pressed.connect(action)
	place(parent,btn,rect)
	return btn

static func line(parent: Node, rect: Rect2, tint := BRONZE) -> void:
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = tint
	place(parent,rule,rect)

static func folio(parent: Control, title: String, chapter: String) -> Control:
	parent.hide()
	parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dimmer := ColorRect.new()
	parent.add_child(dimmer)
	dimmer.color = Color(INK,0.38)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := Panel.new()
	var style := box(WASH,GOLD,6)
	style.shadow_color = Color(INK,0.62)
	style.shadow_size = 18
	page.add_theme_stylebox_override("panel",style)
	place(parent,page,Rect2(-540,-298,1080,596),Vector2(0.5,0.5))
	var inset := Panel.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_theme_stylebox_override("panel",box(Color(INK,0.36),Color(GOLD,0.43),4))
	place(page,inset,Rect2(7,7,1066,582))
	for x in [15,1065]:
		for y in [15,581]:
			var jewel := ColorRect.new()
			jewel.color = GOLD
			jewel.rotation = PI/4.0
			place(page,jewel,Rect2(x,y-4,6,6))
	label(page,title,Rect2(40,21,490,48),31,LIGHT,false,true)
	label(page,chapter,Rect2(537,32,360,28),15,GOLD,true)
	button(page,"Đóng    Esc",Rect2(924,28,114,36),parent.hide)
	line(page,Rect2(40,82,998,1))
	return page

static func polygon(c: CanvasItem,p: Vector2,r: float,n: int,col: Color,angle := 0.0) -> void:
	var points := PackedVector2Array()
	for i in n+1:
		points.append(p+Vector2.UP.rotated(angle+i*TAU/n)*r)
	c.draw_polyline(points,col,1.0,true)

static func sigil(c: CanvasItem, p: Vector2, family: int, slot: int, radius: float, tint: Color) -> void:
	polygon(c,p,radius,6+family%3,Color(tint,0.44),slot*0.37)
	polygon(c,p,radius*0.92,4,Color(tint,0.53),family*0.33)
	var scale_factor := radius/18.0
	var paths := [
		[Vector2(-11,7),Vector2(1,-9),Vector2(12,-12),Vector2(5,-1),Vector2(-7,10),Vector2(0,0)],
		[Vector2(-9,12),Vector2(7,-4),Vector2(10,-12),Vector2(2,-9),Vector2(-4,3),Vector2(-10,1),Vector2(-1,10)],
		[Vector2(0,-13),Vector2(10,0),Vector2(0,13),Vector2(-10,0),Vector2(0,-13),Vector2(0,6)],
		[Vector2(-11,-6),Vector2(-5,8),Vector2(5,8),Vector2(11,-6),Vector2(4,0),Vector2(0,-12),Vector2(-4,0),Vector2(-11,-6)]
	]
	var pts := PackedVector2Array()
	for v: Vector2 in paths[slot]:
		pts.append(p+v*scale_factor)
	c.draw_polyline(pts,tint,2.0,true)
	c.draw_circle(p,1.8,LIGHT)
