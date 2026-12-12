extends Control
## Crest and independent radial timers. Local coordinates stay in canvas units.
const Kit := preload("res://ui/small_magic_theme.gd")
const KEYS := ["Shift","Q","E","R"]
const SLOTS := ["dash","q","e","r"]
const WIDTHS := [188.0,162.0,137.0]
var bars := Vector3.ONE
var flight := false
var breathing := false
var _cd := {}
var _phase := 0.0
var _hover := -1
var _names: Label
var _realm: Label
var _families: Array[int] = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_realm = Kit.label(self,"",Rect2(84,18,245,27),17,Kit.PAPER,false,true)
	var hover := Control.new()
	hover.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.place(self,hover,Rect2(-210,-133,420,32),Vector2(0.5,1.0))
	_names = Kit.label(hover,"",Rect2(0,0,420,32),16,Kit.LIGHT,true,true)
	for i in 4:
		var cap := Control.new()
		cap.mouse_filter = MOUSE_FILTER_IGNORE
		Kit.place(self,cap,Rect2((i-1.5)*78-35,-39,70,25),Vector2(0.5,1.0))
		Kit.label(cap,KEYS[i],Rect2(0,0,70,25),14,Kit.PAPER,true)
	Events.skill_cooldown_updated.connect(func(slot,remaining,duration):
		_cd[slot] = Vector2(remaining,duration)
	)
	Events.hp_changed.connect(func(v,m): bars.x = v/maxf(m,1))
	Events.flight_qi_changed.connect(func(v,m,_empty): bars.y = v/maxf(m,1))
	Events.pressure_changed.connect(func(v,m): bars.z = v/maxf(m,1))
	Events.stance_changed.connect(func(is_flying,_height): flight = is_flying)
	Events.meditation_changed.connect(func(active): breathing = active)
	Events.realm_breakthrough.connect(func(_a,_b,_t): refresh())
	Events.build_changed.connect(func(_s,_text): refresh())
	refresh()

func refresh() -> void:
	_realm.text = GameState.get_display_realm_name()
	bars = Vector3(GameState.current_hp/GameState.get_max_hp(),GameState.current_flight_qi/GameState.player_stats.max_flight_qi,GameState.spirit_pressure/GameState.MAX_PRESSURE)
	_families.clear()
	for slot in SLOTS:
		var skill := GameState.builder.get_skill_dict(slot)
		_families.append(maxi(0,Kit.SECTS.find(skill.get("sect",""))))
	_hover = -1
	_names.text = ""

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_phase += delta
	var index := -1
	for i in 4:
		if get_local_mouse_position().distance_to(_point(i)) < 32:
			index = i
	if index != _hover:
		_hover = index
		_names.text = GameState.builder.get_skill_dict(SLOTS[index]).get("name","") if index >= 0 else ""
	queue_redraw()

func _point(index: int) -> Vector2:
	return Vector2(size.x*0.5 + (index-1.5)*78,size.y-70)

func _draw() -> void:
	var crest := Vector2(51,52)
	draw_circle(crest,26,Kit.WASH)
	draw_arc(crest,24,0,TAU,64,Kit.GOLD,1.2,true)
	Kit.sigil(self,crest,GameState.realm_tier%6,3,20,Kit.JADE if breathing else Kit.LIGHT)
	var palette := [Kit.CINNABAR,Kit.JADE,Kit.GOLD]
	for i in 3:
		var p := Vector2(85,50+12*i)
		var end: Vector2 = p+Vector2.RIGHT*WIDTHS[i]
		draw_line(p,end,Kit.WASH,8,true)
		if i==2 and bars.z>=1.0:
			draw_line(p,end,Color(Kit.LIGHT,0.23+sin(_phase*4)*0.1),12,true)
		draw_line(p,p.lerp(end,clampf(bars[i],0,1)),palette[i],5.5,true)
		draw_line(p+Vector2.UP*2,p.lerp(end,clampf(bars[i],0,1))+Vector2.UP*2,Color(Kit.PAPER,0.44),1,true)
	var wing := Vector2(260,62)
	for side in [-1,1]:
		draw_polyline(PackedVector2Array([wing,wing+Vector2(side*8,-5 if flight else 2),wing+Vector2(side*4,3)]),Kit.JADE if flight else Kit.PAPER,1.7,true)
	for i in 4:
		_slot(i)

func _slot(i: int) -> void:
	var c := _point(i)
	var cd: Vector2 = _cd.get(SLOTS[i],Vector2.ZERO)
	var left := clampf(cd.x/maxf(cd.y,0.01),0,1)
	if i==3:
		left = 1.0 - clampf(bars.z,0.0,1.0)
	var family := _families[i]
	var color: Color = Kit.ELEMENTS[family]
	if i==3 and left<=0:
		draw_circle(c,34,Color(Kit.LIGHT,0.2+0.09*sin(_phase*5)))
	draw_circle(c,29,Kit.WASH)
	draw_arc(c,28,0,TAU,64,Kit.LIGHT if _hover==i else Kit.GOLD,1.3,true)
	draw_arc(c,24,-PI/2.0,TAU*(1.0-left)-PI/2.0,72,color,2.2,true)
	Kit.sigil(self,c,family,i,21,color)
	if left>0.0:
		var arc := PackedVector2Array([c])
		for k in 49:
			arc.append(c+Vector2.UP.rotated(-TAU*left*k/48.0)*25)
		draw_colored_polygon(arc,Color(Kit.INK,0.67))
		var txt := str(ceili(cd.x)) if i!=3 else "%d%%" % roundi(bars.z*100)
		draw_string(get_theme_default_font(),c+Vector2(-25,6),txt,HORIZONTAL_ALIGNMENT_CENTER,50,15,Kit.PAPER)
