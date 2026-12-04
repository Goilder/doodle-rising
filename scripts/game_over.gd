extends Node


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(472, 0), 15)
	column.add_child(FlightUI.label(GameState.current_biome.to_upper(), 24, FlightUI.PEACH, true))
	FlightUI.space(column, 10)
	column.add_child(FlightUI.label("Полёт завершён", 49, FlightUI.CREAM, true))
	FlightUI.space(column, 16)
	var record := FlightUI.panel(column)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 3)
	record.add_child(stats)
	stats.add_child(FlightUI.label("НОВЫЙ РЕКОРД" if GameState.new_record else "СЧЁТ", 21, FlightUI.MINT, true))
	stats.add_child(FlightUI.label(str(GameState.score), 74, FlightUI.CREAM, true))
	stats.add_child(FlightUI.label("Высота  %s  ·  Рекорд  %s" % [floori(GameState.max_height), GameState.best_score], 24, FlightUI.SOFT))
	if GameState.delivered_letters > 0:
		stats.add_child(FlightUI.label("Писем доставлено  %d" % GameState.delivered_letters, 23, FlightUI.MINT, true))
	if GameState.earned_stamps > 0:
		stats.add_child(FlightUI.label("Марки  +%d" % GameState.earned_stamps, 23, FlightUI.MINT, true))
	FlightUI.space(column, 13)
	column.add_child(FlightUI.button("Заново", _restart, true))
	column.add_child(FlightUI.button("Магазин", func() -> void: SceneRouter.go(SceneRouter.SHOP)))
	column.add_child(FlightUI.button("В меню", func() -> void: SceneRouter.go(SceneRouter.MENU)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not event.is_echo():
		_restart()
		get_viewport().set_input_as_handled()


func _restart() -> void:
	SceneRouter.go(SceneRouter.GAME)
