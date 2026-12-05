extends Node

var reset_button: Button
var lighting_button: Button
var pending_reset := false


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root)
	column.add_child(FlightUI.label("Настройки", FlightUI.Text.TITLE))
	FlightUI.space(column, FlightUI.SMALL_GAP)
	var frame := FlightUI.panel(column)
	var items := VBoxContainer.new()
	items.add_theme_constant_override("separation", 12)
	frame.add_child(items)

	_volume_row(items, "Общая громкость", "master")
	_volume_row(items, "Музыка", "music")
	_volume_row(items, "Эффекты", "sfx")
	FlightUI.space(items, 10)
	_choice_row(items, "Управление", "control_scheme", ["Свайп", "Наклон", "Клавиши"])
	_choice_row(items, "Качество графики", "quality", ["Высокое", "Среднее", "Низкое"])
	FlightUI.space(items, 5)
	lighting_button = FlightUI.button("", GameState.toggle_cinematic_light, false, 64)
	lighting_button.name = "CinematicLighting"
	lighting_button.toggle_mode = true
	items.add_child(lighting_button)
	items.add_child(FlightUI.label("Мягкие тени и световые ореолы", FlightUI.Text.CAPTION, FlightUI.SOFT))
	GameState.graphics_changed.connect(_refresh_lighting)
	_refresh_lighting()
	FlightUI.space(column, 10)
	reset_button = FlightUI.button("Сбросить рекорд", _reset)
	column.add_child(reset_button)
	column.add_child(FlightUI.button("Конфиденциальность", _open_privacy))
	column.add_child(FlightUI.button("В меню", _back))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()


func _volume_row(parent: Control, title: String, setting: String) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var caption := FlightUI.label(title, FlightUI.Text.BODY, FlightUI.SOFT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = GameState.settings[setting]
	slider.custom_minimum_size = Vector2(125, 38)
	slider.tooltip_text = title
	line.add_child(slider)
	var value := FlightUI.label("%d%%" % roundi(slider.value * 100.0), FlightUI.Text.BODY, FlightUI.MINT)
	value.custom_minimum_size.x = 63
	line.add_child(value)
	slider.value_changed.connect(func(level: float) -> void:
		GameState.settings[setting] = level
		value.text = "%d%%" % roundi(level * 100.0)
		AudioManager.apply_settings()
	)
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			GameState.save_progress()
	)
	slider.focus_exited.connect(GameState.save_progress)


func _choice_row(parent: Control, title: String, setting: String, options: Array[String]) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var caption := FlightUI.label(title, FlightUI.Text.BODY, FlightUI.SOFT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(195, 59)
	picker.accessibility_name = title
	for option in options:
		picker.add_item(option)
	picker.select(GameState.settings[setting])
	picker.item_selected.connect(func(index: int) -> void:
		if setting == "quality":
			GameState.set_quality(index)
		else:
			GameState.settings[setting] = index
			GameState.save_progress()
	)
	line.add_child(picker)


func _refresh_lighting() -> void:
	var enabled := bool(GameState.settings["cinematic_light"])
	lighting_button.text = "Киносвет включён" if enabled else "Киносвет выключен"
	lighting_button.theme_type_variation = &"PrimaryButton" if enabled else &""
	lighting_button.set_pressed_no_signal(enabled)


func _reset() -> void:
	if not pending_reset:
		pending_reset = true
		reset_button.text = "Подтвердить сброс"
		return
	GameState.best_score = 0
	GameState.save_progress()
	reset_button.text = "Рекорд сброшен"
	reset_button.disabled = true


func _back() -> void:
	GameState.save_progress()
	SceneRouter.go(SceneRouter.MENU)


func _open_privacy() -> void:
	GameState.save_progress()
	SceneRouter.go(SceneRouter.PRIVACY)
