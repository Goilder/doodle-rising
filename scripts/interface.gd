class_name FlightUI
extends RefCounted

const THEME := preload("res://ui/theme.tres")
const SOFT := Color("#b8c5da")
const CREAM := Color("#fff1d2")
const MINT := Color("#b1e6ce")
const PEACH := Color("#f8b799")
const NAVY := Color("#1a2539")
const PANEL := Color("#243147")


static func layer(parent: Node, name: String = "Overlay") -> Control:
	var canvas := CanvasLayer.new()
	canvas.name = name
	canvas.layer = 5
	parent.add_child(canvas)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = THEME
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


static func label(copy: String, size: int = 26, tint: Color = CREAM, heavy: bool = false) -> Label:
	var component := Label.new()
	component.text = copy
	component.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	component.mouse_filter = Control.MOUSE_FILTER_IGNORE
	component.add_theme_font_size_override("font_size", size)
	component.add_theme_color_override("font_color", tint)
	if heavy:
		var font := FontVariation.new()
		font.base_font = THEME.get_font("font", "Label")
		font.variation_embolden = 1.0
		component.add_theme_font_override("font", font)
	return component


static func button(copy: String, action: Callable, primary: bool = false, height: int = 82) -> Button:
	var component := Button.new()
	component.text = copy
	component.custom_minimum_size.y = height
	component.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	component.pressed.connect(action)
	if primary:
		var normal := THEME.get_stylebox("normal", "Button") as StyleBoxFlat
		for state in ["normal", "hover", "pressed"]:
			var paint := normal.duplicate() as StyleBoxFlat
			paint.bg_color = MINT if state == "normal" else (MINT.lightened(0.15) if state == "hover" else MINT.darkened(0.18))
			paint.border_color = MINT.lightened(0.30)
			component.add_theme_stylebox_override(state, paint)
			component.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, NAVY)
		component.add_theme_color_override("font_focus_color", NAVY)
	return component


static func panel(parent: Control, tint: Color = PANEL) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := THEME.get_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	background.bg_color = tint
	frame.add_theme_stylebox_override("panel", background)
	parent.add_child(frame)
	return frame


static func space(parent: Control, height: int) -> void:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = height
	parent.add_child(spacer)
