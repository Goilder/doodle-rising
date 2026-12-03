extends Node


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(510, 0), 15)
	column.add_child(FlightUI.label(GameState.current_biome.to_upper(), 21, FlightUI.PEACH, true))
	column.add_child(FlightUI.label("Полёт завершён", 51, FlightUI.CREAM, true))
	FlightUI.space(column, 13)

	var record := FlightUI.panel(column)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 3)
	record.add_child(stats)
	stats.add_child(FlightUI.label("НОВЫЙ РЕКОРД" if GameState.new_record else "СЧЁТ", 21, FlightUI.MINT, true))
	stats.add_child(FlightUI.label(str(GameState.score), 84, FlightUI.CREAM, true))
	FlightUI.space(stats, 6)
	var details := HBoxContainer.new()
	details.add_theme_constant_override("separation", 10)
	stats.add_child(details)
	_stat(details, "ВЫСОТА", str(floori(GameState.max_height)))
	_stat(details, "РЕКОРД", str(GameState.best_score))
	FlightUI.space(stats, 8)

	FlightUI.space(column, 9)
	column.add_child(FlightUI.button("Заново", _restart, true))
	column.add_child(FlightUI.button("В меню", func() -> void: SceneRouter.go(SceneRouter.MENU)))


func _stat(parent: Control, title: String, value: String) -> void:
	var card := FlightUI.panel(parent, Color("#1b273a"))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	column.add_child(FlightUI.label(title, 17, FlightUI.SOFT, true))
	column.add_child(FlightUI.label(value, 30, FlightUI.CREAM, true))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not event.is_echo():
		_restart()
		get_viewport().set_input_as_handled()


func _restart() -> void:
	SceneRouter.go(SceneRouter.GAME)
