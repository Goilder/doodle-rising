extends Node

const SKINS := preload("res://scripts/courier_skins.gd")
const World := preload("res://scripts/world_style.gd")
const Holiday := preload("res://scripts/holiday_season.gd")

func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(548, 0))
	column.add_child(FlightUI.label(GameState.current_biome, FlightUI.Text.CAPTION, FlightUI.PEACH, true))
	column.add_child(FlightUI.label("Полёт завершён", FlightUI.Text.TITLE))
	if not GameState.finish_reason.is_empty():
		var reason := FlightUI.label(GameState.finish_reason, FlightUI.Text.BODY, FlightUI.SOFT)
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(reason)
	FlightUI.space(column, FlightUI.SMALL_GAP)
	var record := FlightUI.panel(column)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	record.add_child(stats)
	stats.add_child(FlightUI.label("Новый рекорд" if GameState.new_record else "Счёт", FlightUI.Text.BODY, FlightUI.MINT, true))
	stats.add_child(FlightUI.label(str(GameState.score), FlightUI.Text.SCORE))
	if not GameState.new_record:
		stats.add_child(FlightUI.label("Рекорд %d" % GameState.best_score, FlightUI.Text.CAPTION, FlightUI.SOFT))
	FlightUI.space(stats, FlightUI.SMALL_GAP)
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	stats.add_child(metrics)
	_add_metric(metrics, "Высота", str(floori(GameState.max_height)))
	_add_metric(metrics, "Доставлено", str(GameState.delivered_letters))
	_add_metric(metrics, "Марки", "+%d" % GameState.earned_stamps if GameState.earned_stamps > 0 else "0")
	_add_contract_result(column)
	column.add_child(FlightUI.button("Повторить полёт", _restart, true))
	if Holiday.is_open() and (GameState.selected_world == World.Place.HOLIDAY or GameState.run_holiday_letters > 0):
		column.add_child(FlightUI.button("К новогоднему событию", SceneRouter.open_holiday.bind(SceneRouter.RESULTS), false, 58))
	var shortcuts := HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	column.add_child(shortcuts)
	var shop := FlightUI.button("Магазин", SceneRouter.open_shop.bind(SceneRouter.RESULTS))
	var back := FlightUI.button("В меню", SceneRouter.go.bind(SceneRouter.MENU))
	for button in [shop, back]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shortcuts.add_child(button)


func _add_metric(parent: HBoxContainer, title: String, value: String) -> void:
	var metric := VBoxContainer.new()
	metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metric.add_theme_constant_override("separation", 2)
	parent.add_child(metric)
	metric.add_child(FlightUI.label(value, FlightUI.Text.STAT))
	metric.add_child(FlightUI.label(title, FlightUI.Text.CAPTION, FlightUI.SOFT))


func _add_contract_result(column: VBoxContainer) -> void:
	var contract := GameState.flight_contract
	var title := contract.title()
	if title.is_empty() and GameState.new_world < 0 and GameState.new_skin.is_empty() and GameState.run_holiday_letters == 0:
		return
	var frame := FlightUI.panel(column, FlightUI.INSET)
	var details := VBoxContainer.new()
	frame.add_child(details)
	if not title.is_empty():
		var result := contract.status() if contract.completed else "%s · не выполнен" % title
		_add_contract_line(details, result, FlightUI.MINT if contract.completed else FlightUI.SOFT)
	if GameState.new_world >= 0:
		var world_name: String = World.WORLDS[GameState.new_world]["name"]
		_add_contract_line(details, "Открыта локация «%s»" % world_name, FlightUI.MINT)
	if not GameState.new_skin.is_empty():
		_add_contract_line(details, "Новый облик «%s»" % SKINS.CATALOG[GameState.new_skin]["name"], FlightUI.MINT)
	if GameState.run_holiday_letters > 0:
		_add_contract_line(details, "Праздничные письма · %d за полёт" % GameState.run_holiday_letters, FlightUI.PEACH)
	for id in GameState.run_holiday_rewards:
		_add_contract_line(details, "Новый облик «%s»" % SKINS.CATALOG[id]["name"], FlightUI.MINT)


func _add_contract_line(parent: VBoxContainer, copy: String, tone: StringName) -> void:
	var line := FlightUI.label(copy, FlightUI.Text.BODY, tone)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(line)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not event.is_echo():
		_restart()
		get_viewport().set_input_as_handled()


func _restart() -> void:
	SceneRouter.go(SceneRouter.GAME)
