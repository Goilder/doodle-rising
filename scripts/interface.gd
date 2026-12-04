class_name FlightUI
extends RefCounted

const THEME := preload("res://ui/theme.tres")
const SOFT := &"MutedLabel"
const CREAM := &"Label"
const MINT := &"AccentLabel"
const PEACH := &"WarmLabel"

static var appearances: Dictionary = {}


static func appearance_theme() -> Theme:
	var daylight := GameState.is_light_theme()
	if not appearances.has(daylight):
		appearances[daylight] = _make_theme(daylight)
	return appearances[daylight]


static func layer(parent: Node, name: String = "Overlay") -> Control:
	var canvas := CanvasLayer.new()
	canvas.name = name
	canvas.layer = 5
	parent.add_child(canvas)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = appearance_theme()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return root


static func layout(parent: Control, dims: Vector2, separation: int = 16) -> VBoxContainer:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = dims
	column.add_theme_constant_override("separation", separation)
	center.add_child(column)
	return column


static func label(copy: String, size: int = 26, tone: StringName = CREAM, heavy: bool = false) -> Label:
	var component := Label.new()
	component.text = copy
	component.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	component.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tone != CREAM:
		component.theme_type_variation = tone
	component.add_theme_font_size_override("font_size", size)
	if heavy:
		var font := FontVariation.new()
		font.base_font = THEME.get_font("font", "Label")
		font.variation_embolden = 0.75
		component.add_theme_font_override("font", font)
	return component


static func button(copy: String, action: Callable, primary: bool = false, height: int = 76) -> Button:
	var component := Button.new()
	component.text = copy
	component.custom_minimum_size.y = height
	component.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	component.pressed.connect(action)
	if primary:
		component.theme_type_variation = &"PrimaryButton"
	return component


static func panel(parent: Control, style: StringName = &"PanelContainer") -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if style != &"PanelContainer":
		frame.theme_type_variation = style
	parent.add_child(frame)
	return frame


static func space(parent: Control, height: int) -> void:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = height
	parent.add_child(spacer)


static func _make_theme(daylight: bool) -> Theme:
	var theme := THEME.duplicate() as Theme
	var text := Color("#212e40") if daylight else Color("#fff5e8")
	var muted := Color("#435269") if daylight else Color("#becbdb")
	var accent := Color("#1b6056") if daylight else Color("#c1ead6")
	var warm := Color("#7d4438") if daylight else Color("#f6c6ab")
	var glass := Color(0.98, 0.98, 1.0, 0.91) if daylight else Color(0.15, 0.18, 0.25, 0.90)
	var bevel := Color(1.0, 1.0, 1.0, 0.90) if daylight else Color(0.86, 0.93, 1.0, 0.31)
	var shadow := Color(0.25, 0.30, 0.40, 0.16) if daylight else Color(0.03, 0.05, 0.10, 0.28)
	var action := Color("#24695e") if daylight else Color("#c5ebd7")
	var action_text := Color("#ffffff") if daylight else Color("#1b3832")

	theme.set_color("font_color", CREAM, text)
	for tone in [SOFT, MINT, PEACH]:
		theme.set_type_variation(tone, "Label")
	theme.set_color("font_color", SOFT, muted)
	theme.set_color("font_color", MINT, accent)
	theme.set_color("font_color", PEACH, warm)

	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_type_variation("MenuPlay", "PrimaryButton")
	theme.set_type_variation("MenuIcon", "Button")
	_paint_button(theme, "Button", glass, text, muted, accent, bevel, shadow, false)
	_paint_button(theme, "PrimaryButton", action, action_text, muted, accent, bevel, shadow, true)
	_paint_button(theme, "MenuPlay", action, action_text, muted, accent, Color.TRANSPARENT, shadow, true)
	theme.set_stylebox("normal", "MenuIcon", StyleBoxEmpty.new())
	theme.set_stylebox("hover", "MenuIcon", _surface(Color(glass, 0.22), Color.TRANSPARENT, Color.TRANSPARENT, 38, Vector2.ZERO))
	theme.set_stylebox("pressed", "MenuIcon", _surface(Color(glass, 0.44), Color.TRANSPARENT, Color.TRANSPARENT, 38, Vector2.ZERO))
	_paint_button(theme, "OptionButton", glass, text, muted, accent, bevel, shadow, false)

	theme.set_stylebox("panel", "PanelContainer", _surface(glass, bevel, shadow, 36, Vector2(26, 22)))
	theme.set_type_variation("DockSurface", "PanelContainer")
	theme.set_stylebox("panel", "DockSurface", _surface(glass, bevel, shadow, 42, Vector2(16, 15)))
	theme.set_type_variation("MetricSurface", "PanelContainer")
	theme.set_stylebox("panel", "MetricSurface", _surface(glass, bevel, shadow, 32, Vector2(17, 12)))

	var popup := Color("#f5f7fb") if daylight else Color("#252e3d")
	theme.set_stylebox("panel", "PopupMenu", _surface(popup, bevel, shadow, 24, Vector2(14, 12)))
	theme.set_stylebox("hover", "PopupMenu", _surface(popup.lightened(0.10), Color.TRANSPARENT, Color.TRANSPARENT, 15, Vector2(10, 5)))
	theme.set_color("font_color", "PopupMenu", text)
	theme.set_color("font_hover_color", "PopupMenu", text)
	theme.set_color("font_accelerator_color", "PopupMenu", muted)
	theme.set_stylebox("slider", "HSlider", _surface(Color(muted, 0.36), Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	theme.set_stylebox("grabber_area", "HSlider", _surface(accent, Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _surface(accent, Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	return theme


static func _paint_button(theme: Theme, type: StringName, fill: Color, text: Color, muted: Color,
		focus: Color, bevel: Color, shadow: Color, primary: bool) -> void:
	var radius := 38
	match type:
		&"OptionButton":
			radius = 29
		&"MenuPlay":
			radius = 52
	var padding := Vector2(21, 12)
	var button_shadow := Color(shadow, shadow.a * 0.60)
	theme.set_stylebox("normal", type, _surface(fill, bevel, button_shadow, radius, padding))
	theme.set_stylebox("hover", type, _surface(fill.lightened(0.08), bevel, button_shadow, radius, padding))
	theme.set_stylebox("pressed", type, _surface(fill.darkened(0.09), bevel, Color.TRANSPARENT, radius, padding))
	var inactive := appearance_inactive() if primary else fill
	theme.set_stylebox("disabled", type, _surface(inactive, bevel, Color.TRANSPARENT, radius, padding))
	var ring := _surface(Color.TRANSPARENT, focus, Color.TRANSPARENT, radius, padding)
	ring.set_border_width_all(2)
	theme.set_stylebox("focus", type, ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, type, text)
	theme.set_color("font_disabled_color", type, muted)
	if type == &"OptionButton":
		theme.set_constant("modulate_arrow", type, 1)
		theme.set_constant("arrow_margin", type, 16)


static func appearance_inactive() -> Color:
	return Color("#dae2e7") if GameState.is_light_theme() else Color("#303949")


static func _surface(fill: Color, bevel: Color, shadow: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.corner_detail = 12
	style.set_corner_radius_all(radius)
	style.border_color = bevel
	style.set_border_width_all(1 if bevel.a > 0 else 0)
	style.border_width_top = 2 if bevel.a > 0 else 0
	style.shadow_color = shadow
	style.shadow_size = 6 if shadow.a > 0 else 0
	style.shadow_offset = Vector2(0, 3)
	style.set_content_margin(SIDE_LEFT, margin.x)
	style.set_content_margin(SIDE_RIGHT, margin.x)
	style.set_content_margin(SIDE_TOP, margin.y)
	style.set_content_margin(SIDE_BOTTOM, margin.y)
	return style
