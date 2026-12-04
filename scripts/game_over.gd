extends Node

const SKINS := preload("res://scripts/courier_skins.gd")
const World := preload("res://scripts/world_style.gd")

func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root)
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
	stats.add_child(FlightUI.label("Высота %d · Рекорд %d" % [floori(GameState.max_height), GameState.best_score], FlightUI.Text.BODY, FlightUI.SOFT))
	if GameState.delivered_letters > 0:
		stats.add_child(FlightUI.label("Писем доставлено · %d" % GameState.delivered_letters, FlightUI.Text.BODY, FlightUI.MINT, true))
	if GameState.earned_stamps > 0:
		stats.add_child(FlightUI.label("Марки +%d" % GameState.earned_stamps, FlightUI.Text.BODY, FlightUI.MINT, true))
	var contract := GameState.flight_contract
	if not contract.title().is_empty():
		var result := contract.status() if contract.completed else "%s · не выполнен" % contract.title()
		var contract_label := FlightUI.label(result, FlightUI.Text.BODY, FlightUI.MINT if contract.completed else FlightUI.SOFT)
		contract_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats.add_child(contract_label)
	if GameState.new_world >= 0:
		var world_name: String = World.WORLDS[GameState.new_world]["name"]
		stats.add_child(FlightUI.label("Открыта локация «%s»" % world_name, FlightUI.Text.BODY, FlightUI.MINT, true))
	if not GameState.new_skin.is_empty():
		stats.add_child(FlightUI.label("Новый облик «%s»" % SKINS.CATALOG[GameState.new_skin]["name"], FlightUI.Text.BODY, FlightUI.MINT, true))
	column.add_child(FlightUI.button("Повторить полёт", _restart, true))
	var shortcuts := HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	column.add_child(shortcuts)
	var shop := FlightUI.button("Магазин", SceneRouter.open_shop.bind(SceneRouter.RESULTS))
	var back := FlightUI.button("В меню", SceneRouter.go.bind(SceneRouter.MENU))
	for button in [shop, back]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shortcuts.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not event.is_echo():
		_restart()
		get_viewport().set_input_as_handled()


func _restart() -> void:
	SceneRouter.go(SceneRouter.GAME)
