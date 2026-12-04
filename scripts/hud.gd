extends CanvasLayer

const GOLD := Color("#fde047")

signal pause_pressed
signal boost_pressed
signal menu_pressed

var score_value: Label
var record_value: Label
var boost_button: Button
var pause_button: Button
var biome_label: Label
var biome_banner: Control
var biome_tween: Tween
var mail_banner: PanelContainer
var mail_label: Label
var mail_tween: Tween
var cells: Array[ColorRect] = []
var pause_overlay: ColorRect
var guide_overlay: Control
var low_quality := false
var previous_score := -1
var previous_record := -1
var previous_charge := -1
var elapsed := 0.0


func _ready() -> void:
	layer = 5
	low_quality = int(GameState.settings["quality"]) == 2
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = FlightUI.appearance_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_right = -28
	top.offset_top = 29
	top.add_theme_constant_override("separation", 13)
	score_value = _metric(top, "СЧЁТ", FlightUI.MINT)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	record_value = _metric(top, "РЕКОРД", FlightUI.SOFT)
	pause_button = FlightUI.button("", func() -> void: pause_pressed.emit(), false, 72)
	pause_button.name = "PauseButton"
	pause_button.draw.connect(func() -> void:
		var middle := pause_button.size * 0.5
		for x in [-5.0, 5.0]:
			pause_button.draw_line(middle + Vector2(x, -9), middle + Vector2(x, 9), root.theme.get_color("font_color", "Button"), 3.0, true)
	)
	pause_button.custom_minimum_size.x = 72
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_button.tooltip_text = "Пауза"
	pause_button.focus_mode = Control.FOCUS_NONE
	top.add_child(pause_button)

	var banner_slot := CenterContainer.new()
	banner_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_slot)
	banner_slot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_slot.offset_top = 138
	biome_banner = FlightUI.panel(banner_slot, &"MetricSurface")
	biome_label = FlightUI.label("", 23, FlightUI.PEACH, true)
	biome_banner.add_child(biome_label)
	biome_banner.modulate.a = 0.0

	var bottom := CenterContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -126
	bottom.offset_bottom = -27
	var boost_frame := FlightUI.panel(bottom, &"DockSurface")
	var lift := HBoxContainer.new()
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.add_theme_constant_override("separation", 14)
	boost_frame.add_child(lift)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.add_child(left)
	var boost_title := FlightUI.label("ВТОРАЯ ЖИЗНЬ", 18, FlightUI.SOFT, true)
	left.add_child(boost_title)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 5)
	left.add_child(bar)
	for index in 5:
		var cell := ColorRect.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size = Vector2(26, 11)
		bar.add_child(cell)
		cells.append(cell)
	boost_button = FlightUI.button("Взлёт", func() -> void: boost_pressed.emit(), true, 65)
	boost_button.focus_mode = Control.FOCUS_NONE
	boost_button.custom_minimum_size.x = 132
	lift.add_child(boost_button)

	var mail_slot := CenterContainer.new()
	mail_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mail_slot)
	mail_slot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	mail_slot.offset_top = -211
	mail_slot.offset_bottom = -137
	mail_banner = FlightUI.panel(mail_slot, &"MetricSurface")
	mail_label = FlightUI.label("", 20, FlightUI.CREAM, true)
	mail_banner.add_child(mail_label)
	mail_banner.hide()

	guide_overlay = Control.new()
	guide_overlay.set_script(preload("res://scripts/guide.gd"))
	guide_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(guide_overlay)
	guide_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.10, 0.13, 0.21, 0.63)
	root.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pause_column := FlightUI.layout(pause_overlay, Vector2(410, 0), 16)
	var pause_frame := FlightUI.panel(pause_column)
	var commands := VBoxContainer.new()
	pause_frame.add_child(commands)
	commands.add_child(FlightUI.label("Пауза", 52, FlightUI.CREAM, true))
	FlightUI.space(commands, 9)
	commands.add_child(FlightUI.button("Продолжить", func() -> void: pause_pressed.emit(), true))
	commands.add_child(FlightUI.button("В меню", func() -> void: menu_pressed.emit()))
	pause_overlay.hide()


func _unhandled_input(event: InputEvent) -> void:
	if pause_overlay.visible and event.is_action_pressed("pause") and not event.is_echo():
		pause_pressed.emit()
		get_viewport().set_input_as_handled()


func _metric(parent: Control, title: String, tone: StringName) -> Label:
	var frame := FlightUI.panel(parent, &"MetricSurface")
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_theme_constant_override("separation", -4)
	frame.add_child(labels)
	labels.add_child(FlightUI.label(title, 19, tone, true))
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
	if previous_charge != GameState.charge:
		previous_charge = GameState.charge
		boost_button.disabled = previous_charge < 5
		var light := GameState.is_light_theme()
		var charged := Color("#a97019") if light else GOLD
		var drained := Color("#b1bfcc") if light else Color("#49586c")
		for index in cells.size():
			cells[index].color = charged if index < previous_charge else drained
	var alpha := 1.0
	if previous_charge == 5 and not low_quality:
		alpha = 0.82 + sin(elapsed * 6.5) * 0.18
	boost_button.modulate.a = alpha
	for cell in cells:
		cell.modulate.a = alpha


func is_game_surface(at: Vector2) -> bool:
	return (not pause_overlay.visible
		and not pause_button.get_global_rect().has_point(at)
		and not boost_button.get_global_rect().has_point(at))


func guide(time: float) -> void:
	elapsed = time
	guide_overlay.visible = time < 10.0
	if guide_overlay.visible:
		guide_overlay.elapsed = time
		guide_overlay.queue_redraw()


func show_mail_status(message: String, transient: bool) -> void:
	if mail_tween != null:
		mail_tween.kill()
		mail_tween = null
	mail_label.text = message
	mail_banner.modulate.a = 1.0
	mail_banner.visible = not message.is_empty()
	if transient:
		mail_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		mail_tween.tween_property(mail_banner, "modulate:a", 0.0, 0.35).set_delay(2.0)
		mail_tween.tween_callback(mail_banner.hide)


func show_biome() -> void:
	if biome_tween != null:
		biome_tween.kill()
	biome_label.text = GameState.current_biome
	biome_banner.modulate.a = 1.0
	biome_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	biome_tween.tween_property(biome_banner, "modulate:a", 0.0, 0.65).set_delay(1.8)


func show_pause(paused: bool) -> void:
	pause_overlay.visible = paused
