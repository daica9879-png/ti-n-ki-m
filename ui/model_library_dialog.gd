extends Node
## Ctrl+O — folders are read in place. No model is overwritten or copied.
signal applied(selection: Dictionary)
const Library := preload("res://world/data/model_library.gd")
const Kit := preload("res://ui/small_magic_theme.gd")
var _picker: FileDialog
var _review: ConfirmationDialog
var _rows: VBoxContainer
var _choices := {}
var _files: Array[String] = []
var _folder := ""
const BLADES := {
	"flying_sword_legend":"Thanh Liên","sword_xich_viem":"Xích Viêm","sword_u_minh":"U Minh",
	"sword_van_moc":"Vạn Mộc","sword_thien_loi":"Thiên Lôi"
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func choose() -> void:
	if not _picker:
		_picker = FileDialog.new()
		_picker.access = FileDialog.ACCESS_FILESYSTEM
		_picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
		_picker.title = "Chọn thư mục model 3D · GLB"
		_picker.dir_selected.connect(_propose)
		_picker.canceled.connect(_close)
		add_child(_picker)
		var downloads := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
		var folder := downloads.path_join("tài nguyên 3D")
		if DirAccess.dir_exists_absolute(folder):
			_picker.current_dir = folder
		elif DirAccess.dir_exists_absolute(downloads):
			_picker.current_dir = downloads
		_review = ConfirmationDialog.new()
		_review.title = "Kho 3D   ·   Chọn model để ghép vào game"
		_review.ok_button_text = "Áp dụng"
		_review.cancel_button_text = "Hủy"
		_review.theme = Kit.make()
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(680,340)
		_rows = VBoxContainer.new()
		scroll.add_child(_rows)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel",Kit.box(Kit.INK,Kit.BRONZE,4,12))
		panel.add_child(scroll)
		_review.add_child(panel)
		_review.add_button("Dùng model dự án",true,"reset")
		_review.custom_action.connect(_reset)
		_review.canceled.connect(_close)
		_review.confirmed.connect(_confirm)
		add_child(_review)
	get_tree().paused = true
	_picker.popup_centered_ratio(0.75)

func _propose(folder: String) -> void:
	var targets := AssetDropRegistry.targets()
	_folder = folder
	var suggestions := Library.suggest(folder,targets,_files)
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_choices.clear()
	var help := Label.new()
	help.text = "%d GLB   ·   %d gợi ý   ·   Áp dụng sẽ thay danh sách liên kết cũ trên máy này." % [_files.size(),suggestions.size()]
	if _files.is_empty():
		help.text = "Chưa thấy tệp GLB trong thư mục này. Hãy giải nén hoặc xuất model sang GLB."
	_rows.add_child(help)
	if not _files.is_empty():
		for target in suggestions:
			_add_row(target,suggestions[target])
		for target in targets:
			if not suggestions.has(target):
				_add_row(target,"")
	_review.get_ok_button().disabled = _files.is_empty()
	_review.popup_centered(Vector2i(765,440))

func _add_row(target: String, suggested: String) -> void:
	var row := HBoxContainer.new()
	_rows.add_child(row)
	var label := Label.new()
	var id := target.get_file().get_basename()
	label.text = "Phi kiếm   ·   "+str(BLADES[id]) if id in BLADES else target.get_basename()
	label.custom_minimum_size.x = 290
	label.add_theme_font_size_override("font_size",14)
	label.add_theme_color_override("font_color",Kit.GOLD if suggested!="" else Kit.DIM)
	row.add_child(label)
	var options := OptionButton.new()
	options.fit_to_longest_item = false
	options.clip_text = true
	options.custom_minimum_size = Vector2(390,35)
	options.add_item("Dùng model dự án")
	options.set_item_metadata(0,"")
	if suggested != "":
		_append_file(options,suggested)
		options.select(1)
	# Keep a large library cheap until the player actually opens this list.
	options.get_popup().about_to_popup.connect(_expand.bind(options,suggested),CONNECT_ONE_SHOT)
	row.add_child(options)
	_choices[target] = options

func _append_file(options: OptionButton, path: String) -> void:
	options.add_item(path.trim_prefix(_folder).trim_prefix("/"))
	options.set_item_metadata(options.item_count-1,path)
	options.get_popup().set_item_tooltip(options.item_count-1,path)

func _expand(options: OptionButton, suggested: String) -> void:
	for path in _files:
		if path!=suggested:
			_append_file(options,path)

func _reset(action: StringName) -> void:
	if action=="reset":
		_review.hide()
		_apply({})

func _selection() -> Dictionary:
	var selection := {}
	for target in _choices:
		var selected: String = _choices[target].get_selected_metadata()
		if selected != "":
			selection[target] = selected
	return selection

func _confirm() -> void:
	_apply(_selection())

func _apply(selection: Dictionary) -> void:
	_close()
	if Library.save_selection(selection):
		applied.emit(selection)
	else:
		Events.notification_pushed.emit("Không lưu được danh sách model trên máy.")

func _close() -> void:
	get_tree().paused = false
