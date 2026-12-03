extends Node

const HERO := preload("res://scripts/menu_art.gd")


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(510, 0), 12)
	column.add_child(FlightUI.label(GameState.current_biome.to_upper(), 22, FlightUI.PEACH, true))

	var title := VBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", -19)
	column.add_child(title)
	title.add_child(FlightUI.label("DOODLE", 94, FlightUI.CREAM, true))
	title.add_child(FlightUI.label("RISING", 94, FlightUI.MINT, true))

	var hero := Control.new()
	hero.set_script(HERO)
	hero.custom_minimum_size.y = 344
	column.add_child(hero)
	column.add_child(FlightUI.button("Играть", _play, true))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	column.add_child(actions)
	var settings := FlightUI.button("Настройки", _settings)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(settings)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var exit := FlightUI.button("Выход", get_tree().quit)
		exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(exit)

	FlightUI.space(column, 9)
	var record := FlightUI.panel(column)
	var summary := HBoxContainer.new()
	record.add_child(summary)
	var caption := FlightUI.label("ЛИЧНЫЙ РЕКОРД", 19, FlightUI.SOFT, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(caption)
	summary.add_child(FlightUI.label(str(GameState.best_score), 28, FlightUI.CREAM, true))


func _play() -> void:
	SceneRouter.go(SceneRouter.GAME)


func _settings() -> void:
	SceneRouter.go(SceneRouter.SETTINGS)
