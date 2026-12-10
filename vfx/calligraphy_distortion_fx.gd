class_name CalligraphyDistortionFX
extends CanvasLayer
## Dramatic AAA Ultimate [R] Calligraphy Flash & Sky Space-Distortion Overlay (fused from ti-n-ki-m)!
## Unleashes golden calligraphy brush titles + chromatic rim flash whenever the cultivator casts [R]!

var _flash_rect: ColorRect = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _banner_box: VBoxContainer = null
var _tween: Tween = null

func _ready() -> void:
	layer = 75
	_build_ui()
	Events.calligraphy_ultimate_triggered.connect(_on_ultimate)

func _build_ui() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 0.8, 0.3, 0.0)
	add_child(_flash_rect)

	_banner_box = VBoxContainer.new()
	_banner_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_box.offset_left = -460
	_banner_box.offset_right = 460
	_banner_box.offset_top = 86
	_banner_box.offset_bottom = 196
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.modulate.a = 0.0
	add_child(_banner_box)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 42)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 10)
	_banner_box.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 16)
	_sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	_sub_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.92))
	_sub_lbl.add_theme_constant_override("outline_size", 6)
	_banner_box.add_child(_sub_lbl)

func _on_ultimate(title: String, subtitle: String, tint: Color) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_title_lbl.text = "✦ %s ✦" % title.to_upper()
	_title_lbl.add_theme_color_override("font_color", tint.lerp(Color(1.0, 0.92, 0.55), 0.55))
	_sub_lbl.text = subtitle
	_flash_rect.color = Color(tint.r, tint.g, tint.b, 0.24)
	_banner_box.modulate.a = 1.0
	_banner_box.scale = Vector2(1.22, 1.22)

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_flash_rect, "color:a", 0.0, 0.55)
	_tween.tween_property(_banner_box, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(1.35)
	_tween.tween_property(_banner_box, "modulate:a", 0.0, 0.45)
