extends Node

const HERO := preload("res://scripts/menu_art.gd")
const MENU_ICON := preload("res://scripts/menu_icon.gd")

var interface_root: Control
var theme_button: MENU_ICON


func _ready() -> void:
	interface_root = FlightUI.layer(self)
	var column := FlightUI.layout(interface_root, Vector2(480, 0), 12)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 13)
	column.add_child(toolbar)
	var record := FlightUI.panel(toolbar, &"MetricSurface")
	record.custom_minimum_size.x = 145
	var summary := VBoxContainer.new()
	summary.add_theme_constant_override("separation", -3)
	record.add_child(summary)
	summary.add_child(FlightUI.label("Рекорд", 18, FlightUI.SOFT))
	summary.add_child(FlightUI.label(str(GameState.best_score), 27, FlightUI.CREAM, true))
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(spacer)
	theme_button = _icon(MENU_ICON.Glyph.SUN, "Светлая тема", GameState.toggle_theme, Vector2(76, 76))
	theme_button.name = "ThemeButton"
	theme_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	toolbar.add_child(theme_button)

	FlightUI.space(column, 21)
	column.add_child(FlightUI.label(GameState.current_biome, 25, FlightUI.PEACH, true))
	var title := FlightUI.label("Doodle\nRising", 94, FlightUI.CREAM, true)
	title.add_theme_constant_override("line_spacing", -19)
	column.add_child(title)
	var hero := Control.new()
	hero.set_script(HERO)
	hero.custom_minimum_size.y = 284
	column.add_child(hero)

	var dock := FlightUI.panel(column, &"MenuDock")
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	dock.add_child(actions)
	actions.add_child(_icon(MENU_ICON.Glyph.SHOP, "Магазин", SceneRouter.go.bind(SceneRouter.SHOP), Vector2(116, 113)))
	actions.add_child(_icon(MENU_ICON.Glyph.PLAY, "Играть", SceneRouter.go.bind(SceneRouter.GAME), Vector2(155, 113), true))
	actions.add_child(_icon(MENU_ICON.Glyph.SETTINGS, "Настройки", SceneRouter.go.bind(SceneRouter.SETTINGS), Vector2(116, 113)))

	GameState.appearance_changed.connect(_refresh_theme)
	_refresh_theme()


func _refresh_theme() -> void:
	interface_root.theme = FlightUI.appearance_theme()
	var daylight := GameState.is_light_theme()
	theme_button.glyph = MENU_ICON.Glyph.MOON if daylight else MENU_ICON.Glyph.SUN
	theme_button.tooltip_text = "Включить тёмную тему" if daylight else "Включить светлую тему"
	theme_button.accessibility_name = theme_button.tooltip_text


func _icon(glyph: MENU_ICON.Glyph, title: String, action: Callable, dimensions: Vector2, primary := false) -> MENU_ICON:
	var button := MENU_ICON.new()
	button.glyph = glyph
	button.theme_type_variation = &"MenuPlay" if primary else &"MenuTile"
	button.custom_minimum_size = dimensions
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = title
	button.accessibility_name = title
	button.pressed.connect(action)
	return button
