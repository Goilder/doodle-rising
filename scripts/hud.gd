extends CanvasLayer

const GOLD := Color("#fde047")

signal pause_pressed
signal boost_pressed
signal menu_pressed

var score_value: Label
var record_value: Label
var boost_button: Button
var boost_title: Label
var boost_prompt := "Пробел"
var cells: Array[ColorRect] = []
var pause_overlay: ColorRect
var guide_overlay: PanelContainer
var low_quality := false
var previous_score := -1
var previous_record := -1
var previous_charge := -1
var previous_active := false
var elapsed := 0.0


func _ready() -> void:
	layer = 5
	low_quality = int(GameState.settings["quality"]) == 2
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = FlightUI.THEME
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	root.resized.connect(func() -> void: _fit_header(top, root.size.x))
	_fit_header(top, root.size.x)
	top.offset_top = 28
	top.add_theme_constant_override("separation", 13)
	score_value = _metric(top, "СЧЁТ", FlightUI.MINT)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	record_value = _metric(top, "РЕКОРД", FlightUI.SOFT)
	var pause_button := FlightUI.button("", func() -> void: pause_pressed.emit())
	pause_button.name = "PauseButton"
	pause_button.draw.connect(func() -> void:
		var middle := pause_button.size * 0.5
		for x in [-5.0, 5.0]:
			pause_button.draw_line(middle + Vector2(x, -9), middle + Vector2(x, 9), FlightUI.CREAM, 3.0, true)
	)
	pause_button.custom_minimum_size.x = 82
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_button.tooltip_text = "Пауза"
	pause_button.focus_mode = Control.FOCUS_NONE
	top.add_child(pause_button)

	var bottom := CenterContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -132
	bottom.offset_bottom = -27
	var boost_frame := FlightUI.panel(bottom)
	var lift := HBoxContainer.new()
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.add_theme_constant_override("separation", 18)
	boost_frame.add_child(lift)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.add_child(left)
	boost_title = FlightUI.label("", 18, FlightUI.SOFT, true)
	boost_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.add_child(boost_title)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 5)
	left.add_child(bar)
	for index in GameState.BOOST_COST:
		var cell := ColorRect.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size = Vector2(28, 10)
		bar.add_child(cell)
		cells.append(cell)
	boost_button = FlightUI.button("Взлёт", func() -> void: boost_pressed.emit(), true)
	boost_button.focus_mode = Control.FOCUS_NONE
	boost_button.custom_minimum_size.x = 133
	boost_button.tooltip_text = "Взлёт · Пробел / Shift"
	if DisplayServer.is_touchscreen_available():
		boost_prompt = "Нажми"
		boost_button.tooltip_text = "Взлёт · Коснись кнопки"
	lift.add_child(boost_button)

	var guide_center := CenterContainer.new()
	guide_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(guide_center)
	guide_center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	guide_center.offset_top = -194
	guide_center.offset_bottom = -139
	guide_overlay = FlightUI.panel(guide_center, Color("#243147e8"))
	var controls := "A / D или стрелки"
	if DisplayServer.is_touchscreen_available():
		match int(GameState.settings["control_scheme"]):
			0:
				controls = "Тяни палец влево или вправо"
			1:
				controls = "Наклоняй устройство в стороны"
	guide_overlay.add_child(FlightUI.label(controls + "   ·   Автопрыжок", 19, FlightUI.CREAM))

	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.07, 0.08, 0.16, 0.78)
	root.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pause_column := FlightUI.layout(pause_overlay, Vector2(435, 0), 16)
	var pause_frame := FlightUI.panel(pause_column)
	var commands := VBoxContainer.new()
	commands.add_theme_constant_override("separation", 13)
	pause_frame.add_child(commands)
	FlightUI.space(commands, 8)
	commands.add_child(FlightUI.label("Пауза", 52, FlightUI.CREAM, true))
	FlightUI.space(commands, 9)
	commands.add_child(FlightUI.button("Продолжить", func() -> void: pause_pressed.emit(), true))
	commands.add_child(FlightUI.button("В меню", func() -> void: menu_pressed.emit()))
	FlightUI.space(commands, 8)
	pause_overlay.hide()


func _unhandled_input(event: InputEvent) -> void:
	if pause_overlay.visible and event.is_action_pressed("pause") and not event.is_echo():
		pause_pressed.emit()
		get_viewport().set_input_as_handled()


func _fit_header(header: HBoxContainer, viewport_width: float) -> void:
	var margin := maxf(28.0, (viewport_width - 664.0) * 0.5)
	header.offset_left = margin
	header.offset_right = -margin


func _metric(parent: Control, title: String, tint: Color) -> Label:
	var frame := FlightUI.panel(parent)
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_theme_constant_override("separation", -4)
	frame.add_child(labels)
	labels.add_child(FlightUI.label(title, 19, tint, true))
	var value := FlightUI.label("0", 37, FlightUI.CREAM, true)
	value.custom_minimum_size.x = 73
	labels.add_child(value)
	return value


func refresh() -> void:
	var record := maxi(GameState.best_score, GameState.score)
	if previous_score != GameState.score:
		previous_score = GameState.score
		score_value.text = str(previous_score)
	if previous_record != record:
		previous_record = record
		record_value.text = str(previous_record)
	if previous_charge != GameState.charge or previous_active != GameState.boost_active:
		previous_charge = GameState.charge
		previous_active = GameState.boost_active
		var ready := previous_charge >= GameState.BOOST_COST
		if ready:
			boost_title.text = "ВЗЛЁТ ГОТОВ"
		elif previous_active:
			boost_title.text = "ВЗЛЁТ АКТИВЕН"
		else:
			boost_title.text = "ЗАРЯД  %d / %d" % [previous_charge, GameState.BOOST_COST]
		boost_title.add_theme_color_override("font_color", GOLD if ready or previous_active else FlightUI.SOFT)
		boost_button.text = boost_prompt if ready else "Взлёт"
		boost_button.disabled = not ready
		for index in cells.size():
			cells[index].color = GOLD if index < previous_charge else Color("#40506a")

	var alpha := 1.0
	if previous_charge >= GameState.BOOST_COST and not low_quality:
		alpha = 0.82 + sin(elapsed * 6.5) * 0.18
	boost_button.modulate.a = alpha
	for cell in cells:
		cell.modulate.a = alpha


func guide(time: float) -> void:
	elapsed = time
	guide_overlay.visible = time < 8.0
	guide_overlay.modulate.a = clampf(8.0 - time, 0.0, 1.0)


func show_pause(paused: bool) -> void:
	pause_overlay.visible = paused
