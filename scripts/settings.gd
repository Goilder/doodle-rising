extends Node

var reset_button: Button
var pending_reset := false


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(510, 0), 15)
	column.add_child(FlightUI.label("Настройки", 57, FlightUI.CREAM, true))
	FlightUI.space(column, 16)
	var audio := _section(column, "ЗВУК")
	_volume_row(audio, "Общая громкость", "master")
	_volume_row(audio, "Музыка", "music")
	_volume_row(audio, "Эффекты", "sfx")

	var gameplay := _section(column, "ИГРА")
	_choice_row(gameplay, "Управление", "control_scheme", ["Свайп", "Наклон", "Клавиши"])
	_choice_row(gameplay, "Графика", "quality", ["Высокое", "Среднее", "Низкое"])
	FlightUI.space(column, 10)
	reset_button = FlightUI.button("Сбросить рекорд", _reset)
	column.add_child(reset_button)
	column.add_child(FlightUI.button("В меню", _back, true))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()


func _section(parent: Control, title: String) -> VBoxContainer:
	var frame := FlightUI.panel(parent)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	frame.add_child(rows)
	var caption := FlightUI.label(title, 18, FlightUI.MINT, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rows.add_child(caption)
	return rows


func _volume_row(parent: Control, title: String, setting: String) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var caption := FlightUI.label(title, 23, FlightUI.SOFT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = GameState.settings[setting]
	slider.custom_minimum_size = Vector2(125, 58)
	slider.tooltip_text = title
	line.add_child(slider)
	var value := FlightUI.label("%d%%" % roundi(slider.value * 100.0), 21, FlightUI.MINT)
	value.custom_minimum_size.x = 53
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
	var caption := FlightUI.label(title, 23, FlightUI.SOFT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(195, 82)
	picker.add_theme_font_size_override("font_size", 23)
	for option in options:
		picker.add_item(option)
	picker.select(GameState.settings[setting])
	picker.item_selected.connect(func(index: int) -> void:
		GameState.settings[setting] = index
		GameState.save_progress()
	)
	line.add_child(picker)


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
