extends Node

const HERO := preload("res://scripts/menu_art.gd")

var interface_root: Control
var theme_button: Button


func _ready() -> void:
	interface_root = FlightUI.layer(self)
	var column := FlightUI.layout(interface_root, Vector2(480, 0), 12)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 13)
	column.add_child(toolbar)
	theme_button = FlightUI.button("", GameState.toggle_theme, false, 72)
	theme_button.name = "ThemeButton"
	theme_button.tooltip_text = "Сменить тему интерфейса"
	theme_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(theme_button)
	var record := FlightUI.panel(toolbar, &"MetricSurface")
	record.custom_minimum_size.x = 150
	var summary := VBoxContainer.new()
	summary.add_theme_constant_override("separation", -3)
	record.add_child(summary)
	summary.add_child(FlightUI.label("Рекорд", 18, FlightUI.SOFT))
	summary.add_child(FlightUI.label(str(GameState.best_score), 27, FlightUI.CREAM, true))

	FlightUI.space(column, 21)
	column.add_child(FlightUI.label(GameState.current_biome, 25, FlightUI.PEACH, true))
	var title := FlightUI.label("Doodle\nRising", 94, FlightUI.CREAM, true)
	title.add_theme_constant_override("line_spacing", -19)
	column.add_child(title)
	var hero := Control.new()
	hero.set_script(HERO)
	hero.custom_minimum_size.y = 284
	column.add_child(hero)

	var dock := FlightUI.panel(column, &"DockSurface")
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	dock.add_child(actions)
	actions.add_child(FlightUI.button("Играть", func() -> void: SceneRouter.go(SceneRouter.GAME), true, 83))
	var secondary := HBoxContainer.new()
	secondary.add_theme_constant_override("separation", 10)
	actions.add_child(secondary)
	var settings := FlightUI.button("Настройки", func() -> void: SceneRouter.go(SceneRouter.SETTINGS))
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	secondary.add_child(settings)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var exit := FlightUI.button("Выход", _quit)
		exit.custom_minimum_size.x = 144
		secondary.add_child(exit)

	GameState.appearance_changed.connect(_refresh_theme)
	_refresh_theme()


func _refresh_theme() -> void:
	interface_root.theme = FlightUI.appearance_theme()
	theme_button.text = "Тема · Светлая" if GameState.is_light_theme() else "Тема · Тёмная"


func _quit() -> void:
	get_tree().quit()
