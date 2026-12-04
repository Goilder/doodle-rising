class_name FlightUI
extends RefCounted

const THEME := preload("res://ui/theme.tres")
const SOFT := &"MutedLabel"
const CREAM := &"Label"
const MINT := &"AccentLabel"
const PEACH := &"WarmLabel"
const BOLD := &"StrongLabel"
const CARD := &"PanelContainer"
const INSET := &"DockSurface"
const BADGE := &"MetricSurface"
const GAP := 16
const SMALL_GAP := 8
const BUTTON_RADIUS := 25
const CARD_RADIUS := 32
const BADGE_RADIUS := 21

enum Text { BODY, CAPTION, SECTION, TITLE, SCORE, STAT, WORDMARK }

const TEXT_SIZES: Array[int] = [23, 21, 33, 54, 68, 36, 104]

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
	var root := root_control()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return root


static func root_control() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.theme = appearance_theme()
	return root


static func layout(parent: Control, dims := Vector2(510, 0), separation := GAP) -> VBoxContainer:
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


static func label(copy: String, role := Text.BODY, tone: StringName = CREAM, emphasis := false) -> Label:
	var component := Label.new()
	component.text = copy
	component.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	component.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tone != CREAM:
		component.theme_type_variation = tone
	component.add_theme_font_size_override("font_size", TEXT_SIZES[role])
	if emphasis or role >= Text.SECTION:
		component.add_theme_font_override("font", THEME.get_font(&"font", BOLD))
	return component


static func button(copy: String, action: Callable, primary := false, height := 72) -> Button:
	var component := Button.new()
	component.text = copy
	component.custom_minimum_size.y = height
	component.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	component.pressed.connect(action)
	if primary:
		component.theme_type_variation = &"PrimaryButton"
	return component


static func panel(parent: Control, style := CARD) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if style != CARD:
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
	var text := Color("#253444") if daylight else Color("#fff4e3")
	var muted := Color("#44566a") if daylight else Color("#c3cdda")
	var accent := Color("#216356") if daylight else Color("#bfe9d2")
	var warm := Color("#844937") if daylight else Color("#f5c5a5")
	var paper := Color("#fbf5ebed") if daylight else Color("#242d3bec")
	var inset := Color("#eadfd3ea") if daylight else Color("#323a49ea")
	var bevel := Color("#fffcf5d6") if daylight else Color("#e3e1ee38")
	var shadow := Color("#23304129") if daylight else Color("#0d101949")
	var action := Color("#256859") if daylight else Color("#bfe8cf")
	var action_text := Color("#fffaf3") if daylight else Color("#233c34")

	theme.set_color("font_color", CREAM, text)
	for tone in [SOFT, MINT, PEACH]:
		theme.set_type_variation(tone, "Label")
	theme.set_color("font_color", SOFT, muted)
	theme.set_color("font_color", MINT, accent)
	theme.set_color("font_color", PEACH, warm)

	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_type_variation("MenuPlay", "PrimaryButton")
	theme.set_type_variation("MenuIcon", "Button")
	theme.set_type_variation("CompactButton", "Button")
	_paint_button(theme, "Button", paper, text, muted, accent, bevel, shadow)
	_paint_button(theme, "PrimaryButton", action, action_text, muted, accent, Color.TRANSPARENT, shadow)
	_paint_button(theme, "MenuPlay", action, action_text, muted, accent, Color.TRANSPARENT, shadow, 48)
	_paint_button(theme, "OptionButton", inset, text, muted, accent, Color.TRANSPARENT, Color.TRANSPARENT)
	theme.set_font_size("font_size", "CompactButton", TEXT_SIZES[Text.CAPTION])
	_paint_button(theme, "CompactButton", inset, text, muted, accent, Color.TRANSPARENT, Color.TRANSPARENT, BADGE_RADIUS, Vector2(13, 9))
	theme.set_stylebox("normal", "MenuIcon", StyleBoxEmpty.new())
	theme.set_stylebox("hover", "MenuIcon", _surface(Color(paper, 0.34), Color.TRANSPARENT, Color.TRANSPARENT, BUTTON_RADIUS, Vector2.ZERO))
	theme.set_stylebox("pressed", "MenuIcon", _surface(Color(paper, 0.56), Color.TRANSPARENT, Color.TRANSPARENT, BUTTON_RADIUS, Vector2.ZERO))

	theme.set_stylebox("panel", CARD, _surface(paper, bevel, shadow, CARD_RADIUS, Vector2(24, 21)))
	theme.set_type_variation(INSET, CARD)
	theme.set_stylebox("panel", INSET, _surface(paper, bevel, shadow, CARD_RADIUS, Vector2(16, 14)))
	theme.set_type_variation(BADGE, CARD)
	theme.set_stylebox("panel", BADGE, _surface(paper, bevel, shadow, BADGE_RADIUS, Vector2(17, 11)))

	var popup := Color(paper, 1.0)
	theme.set_stylebox("panel", "TooltipPanel", _surface(popup, bevel, shadow, 14, Vector2(12, 8)))
	theme.set_color("font_color", "TooltipLabel", text)
	theme.set_font_size("font_size", "TooltipLabel", 21)
	theme.set_stylebox("panel", "PopupMenu", _surface(popup, bevel, shadow, BUTTON_RADIUS, Vector2(14, 12)))
	theme.set_stylebox("hover", "PopupMenu", _surface(inset, Color.TRANSPARENT, Color.TRANSPARENT, 14, Vector2(10, 5)))
	theme.set_color("font_color", "PopupMenu", text)
	theme.set_color("font_hover_color", "PopupMenu", text)
	theme.set_color("font_accelerator_color", "PopupMenu", muted)
	theme.set_stylebox("slider", "HSlider", _surface(Color(muted, 0.36), Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	theme.set_stylebox("grabber_area", "HSlider", _surface(accent, Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _surface(accent, Color.TRANSPARENT, Color.TRANSPARENT, 8, Vector2(5, 4)))
	theme.set_icon("grabber", "HSlider", _knob(popup, accent))
	theme.set_icon("grabber_highlight", "HSlider", _knob(action_text, action))
	return theme


static func _paint_button(theme: Theme, type: StringName, fill: Color, text: Color, muted: Color,
		focus: Color, bevel: Color, shadow: Color, radius := BUTTON_RADIUS, padding := Vector2(21, 12)) -> void:
	var button_shadow := Color(shadow, shadow.a * 0.60)
	theme.set_stylebox("normal", type, _surface(fill, bevel, button_shadow, radius, padding))
	theme.set_stylebox("hover", type, _surface(fill.lightened(0.08), bevel, button_shadow, radius, padding))
	theme.set_stylebox("pressed", type, _surface(fill.darkened(0.09), bevel, Color.TRANSPARENT, radius, padding))
	theme.set_stylebox("disabled", type, _surface(appearance_inactive(), Color.TRANSPARENT, Color.TRANSPARENT, radius, padding))
	var ring := _surface(Color.TRANSPARENT, focus, Color.TRANSPARENT, radius, padding)
	ring.set_border_width_all(2)
	theme.set_stylebox("focus", type, ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, type, text)
	theme.set_color("font_disabled_color", type, muted)
	if type == &"OptionButton":
		theme.set_constant("modulate_arrow", type, 1)
		theme.set_constant("arrow_margin", type, 16)


static func _knob(inside: Color, rim: Color) -> Texture2D:
	var image := Image.create_empty(22, 22, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var distance := Vector2(x, y).distance_to(Vector2(10.5, 10.5))
			var tint := inside.lerp(rim, smoothstep(7.0, 8.5, distance))
			image.set_pixel(x, y, Color(tint, 1.0 - smoothstep(9.0, 10.5, distance)))
	return ImageTexture.create_from_image(image)


static func appearance_inactive() -> Color:
	return Color("#dae2e7") if GameState.is_light_theme() else Color("#303949")


static func _surface(fill: Color, bevel: Color, shadow: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.corner_detail = 16
	style.anti_aliasing_size = 1.6
	style.set_corner_radius_all(radius)
	style.border_color = bevel
	style.set_border_width_all(1 if bevel.a > 0 else 0)
	style.shadow_color = shadow
	style.shadow_size = 6 if shadow.a > 0 else 0
	style.shadow_offset = Vector2(0, 3)
	style.set_content_margin(SIDE_LEFT, margin.x)
	style.set_content_margin(SIDE_RIGHT, margin.x)
	style.set_content_margin(SIDE_TOP, margin.y)
	style.set_content_margin(SIDE_BOTTOM, margin.y)
	return style
