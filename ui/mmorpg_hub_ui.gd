class_name MmorpgHubUI
extends Control
const Kit := preload("res://ui/small_magic_theme.gd")
const GEAR := ["weapon","robe","artifact"]
const NAMES := ["Vũ khí","Đạo bào","Pháp bảo"]
var _world: Node
var _player: Node
var _wealth: Label
var _summary: Label
var _gear: Array[Label] = []
var _tower: Label
var _drops: Label
var _status: Label
var _portrait: TextureRect

func _ready() -> void:
	var page := Kit.folio(self,"Tiên Phủ","LÒ RÈN    /    THÔNG THIÊN THÁP")
	Kit.line(page,Rect2(536,112,1,393))
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Kit.place(page,_portrait,Rect2(44,110,111,115))
	_wealth = Kit.label(page,"",Rect2(175,110,330,42),21,Kit.LIGHT,false,true)
	_summary = Kit.label(page,"",Rect2(175,157,339,65),15,Kit.PAPER)
	for i in 3:
		Kit.label(page,NAMES[i],Rect2(44,244+i*44,88,37),14,Kit.GOLD)
		_gear.append(Kit.label(page,"",Rect2(135,244+i*44,372,37),14,Kit.PAPER))
	Kit.button(page,"Rèn pháp bảo    ·    80 linh thạch",Rect2(44,391,455,45),_forge)
	Kit.button(page,"Luyện linh đan    ·    50 linh thạch",Rect2(44,451,455,45),_brew).tooltip_text = "Tăng 42% tu vi và hồi đầy sinh mệnh"
	Kit.label(page,"Thông Thiên Tháp",Rect2(575,108,450,38),22,Kit.LIGHT,false,true)
	_tower = Kit.label(page,"",Rect2(575,153,455,35),15,Kit.PAPER)
	Kit.button(page,"Khiêu chiến tầng tiếp theo",Rect2(575,200,455,45),_challenge)
	Kit.button(page,"Gọi hoặc thu hồi linh mã    [H]",Rect2(575,258,455,45),_mount)
	_drops = Kit.label(page,"",Rect2(575,327,455,32),14,Kit.DIM)
	Kit.button(page,"Chọn kho 3D   [Ctrl+O]",Rect2(575,365,221,45),_choose_models)
	Kit.button(page,"Nạp lại   [O]",Rect2(809,365,221,45),_reload)
	Kit.button(page,"Lưu tiến trình",Rect2(575,451,221,45),_save)
	Kit.button(page,"Nạp bản lưu",Rect2(809,451,221,45),_load_save)
	Kit.line(page,Rect2(40,524,998,1))
	_status = Kit.label(page,"",Rect2(40,536,998,38),16,Kit.JADE,true,true)
	Events.notification_pushed.connect(func(text):
		if visible:
			_status.text = text
	)

func bind(wm: Node, player: Node) -> void:
	_world = wm
	_player = player

func welcome(npc: String) -> void:
	_status.text = "Đàm đạo cùng " + npc

func _forge() -> void:
	GameState.forge_random_gear(80)
	_update()

func _brew() -> void:
	GameState.brew_cultivation_pill(50)
	_update()

func _mount() -> void:
	_player.toggle_mount()
	hide()

func _challenge() -> void:
	GameState.tower_current_floor += 1
	GameState.tower_best_floor = maxi(GameState.tower_best_floor,GameState.tower_current_floor)
	GameState.spirit_stones += 35
	GameState.add_qi(120.0)
	hide()
	Events.tower_challenge_requested.emit()
	Events.notification_pushed.emit("Thông Thiên Tháp    ·    Tầng %d" % GameState.tower_current_floor)

func _save() -> void:
	var saved := SaveManager.save_game(_world.current_zone_id,_world.save_destination())
	_status.text = "Đã lưu tiến trình tu hành" if saved else "Không thể lưu tiến trình"

func _load_save() -> void:
	var data := SaveManager.load_game()
	if data.is_empty():
		_status.text = "Chưa có bản lưu"
		return
	if data.has("zone_id"):
		_world.restore_destination(data)
	_update()
	_status.text = "Đã nạp bản lưu"

func _choose_models() -> void:
	hide()
	Events.model_library_requested.emit()

func _reload() -> void:
	_world.hot_reload_aaa_models()
	_update()

func refresh() -> void:
	_status.text = GameState.builder.get_current_sect().name
	_update()

func _update() -> void:
	var index := maxi(0,Kit.SECTS.find(GameState.builder.sect_id))
	_portrait.texture = load("res://assets/tienkiem/portraits/%s.jpg" % Kit.PORTRAITS[index])
	_wealth.text = "%d  linh thạch" % GameState.spirit_stones
	_summary.text = "%s\nCông %d    ·    Sinh mệnh %d    ·    Giáp %d" % [GameState.get_display_realm_name(),GameState.get_atk(),GameState.get_max_hp(),GameState.player_stats.armor]
	for i in 3:
		var g: Dictionary = GameState.equipped_gear.get(GEAR[i],{})
		var rarity: Dictionary = GameState.RARITIES.get(g.get("rarity","pham"),{})
		_gear[i].text = "%s    ·    +%d công   +%d HP   +%d giáp" % [g.get("name","Trống"),g.get("atk",0),g.get("hp",0),g.get("armor",0)]
		_gear[i].add_theme_color_override("font_color",Color(rarity.get("color",Kit.PAPER.to_html())))
	_tower.text = "Tầng %d     ·     Kỷ lục %d     ·     Thưởng 35 linh thạch" % [GameState.tower_current_floor,GameState.tower_best_floor]
	_drops.text = "Kho mô hình    ·    %d vị trí có GLB" % AssetDropRegistry.scan_available_drops().size()
