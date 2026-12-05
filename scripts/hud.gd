extends CanvasLayer

const World := preload("res://scripts/world_style.gd")
const MailPointer := preload("res://scripts/mail_pointer.gd")
const NO_HOLD := -2
const MOUSE_HOLD := -1
const BOOST_HOLD_SECONDS := 0.38
const HOLD_TOLERANCE := 20.0

signal pause_pressed
signal boost_pressed
signal menu_pressed

var score_value: Label
var boost_button: Button
var pause_button: Button
var biome_label: Label
var biome_banner: Control
var biome_tween: Tween
var weather_notice := false
var mail_banner: PanelContainer
var mail_label: Label
var mail_tween: Tween
var contract_banner: PanelContainer
var contract_label: Label
var pause_overlay: ColorRect
var mail_pointer := MailPointer.new()
var previous_score := -1
var previous_charge := -1
var movement_tip_seen := false
var held_pointer := NO_HOLD
var hold_origin := Vector2.ZERO
var hold_elapsed := 0.0


func _ready() -> void:
	layer = 5
	set_process(false)
	add_child(mail_pointer)
	mail_pointer.hide()
	var root := FlightUI.root_control()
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
	score_value = _metric(top, "Счёт", FlightUI.MINT)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	boost_button = Button.new()
	boost_button.name = "LiftButton"
	boost_button.text = "Взлёт · 0/5"
	boost_button.disabled = true
	boost_button.theme_type_variation = &"PrimaryButton"
	boost_button.focus_mode = Control.FOCUS_NONE
	boost_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boost_button.custom_minimum_size = Vector2(176, 72)
	boost_button.add_theme_font_size_override("font_size", FlightUI.TEXT_SIZES[FlightUI.Text.BODY])
	boost_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boost_button.tooltip_text = "Удерживай кнопку для взлёта. На клавиатуре — Shift."
	boost_button.accessibility_name = "Удерживай для взлёта"
	boost_button.draw.connect(_draw_lift_hold)
	top.add_child(boost_button)
	pause_button = FlightUI.button("", func() -> void: pause_pressed.emit(), false, 72)
	pause_button.theme_type_variation = &"CompactButton"
	pause_button.name = "PauseButton"
	pause_button.draw.connect(func() -> void:
		var middle := pause_button.size * 0.5
		for x in [-5.0, 5.0]:
			pause_button.draw_line(middle + Vector2(x, -9), middle + Vector2(x, 9), root.theme.get_color("font_color", "Button"), 3.0, true)
	)
	pause_button.custom_minimum_size.x = 72
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_button.tooltip_text = "Пауза"
	pause_button.accessibility_name = pause_button.tooltip_text
	pause_button.focus_mode = Control.FOCUS_NONE
	top.add_child(pause_button)

	var contract_slot := CenterContainer.new()
	contract_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(contract_slot)
	contract_slot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	contract_slot.offset_top = 127
	contract_banner = FlightUI.panel(contract_slot, FlightUI.BADGE)
	contract_label = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.MINT, true)
	contract_banner.add_child(contract_label)
	contract_banner.hide()

	var banner_slot := CenterContainer.new()
	banner_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_slot)
	banner_slot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_slot.offset_top = 221
	biome_banner = FlightUI.panel(banner_slot, FlightUI.BADGE)
	biome_label = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.PEACH, true)
	biome_banner.add_child(biome_label)
	biome_banner.hide()

	var mail_slot := CenterContainer.new()
	mail_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mail_slot)
	mail_slot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mail_slot.offset_top = 174
	mail_banner = FlightUI.panel(mail_slot, FlightUI.BADGE)
	mail_label = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.CREAM, true)
	mail_banner.add_child(mail_label)
	mail_banner.hide()

	pause_overlay = ColorRect.new()
	pause_overlay.color = Color("#192a29aa")
	root.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pause_column := FlightUI.layout(pause_overlay, Vector2(410, 0), 16)
	var pause_frame := FlightUI.panel(pause_column)
	var commands := VBoxContainer.new()
	pause_frame.add_child(commands)
	commands.add_child(FlightUI.label("Пауза", FlightUI.Text.TITLE))
	FlightUI.space(commands, FlightUI.SMALL_GAP)
	commands.add_child(FlightUI.button("Продолжить", func() -> void: pause_pressed.emit(), true))
	commands.add_child(FlightUI.button("В меню", func() -> void: menu_pressed.emit()))
	pause_overlay.hide()


func _input(event: InputEvent) -> void:
	if not is_node_ready() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_lift_press(event.index, event.position, event.pressed and not event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_lift_press(MOUSE_HOLD, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == held_pointer:
		_lift_drag(event.position)
	elif event is InputEventMouseMotion and held_pointer == MOUSE_HOLD:
		_lift_drag(event.position)


func _lift_press(pointer: int, at: Vector2, pressed: bool) -> void:
	if pressed:
		if (held_pointer != NO_HOLD or boost_button.disabled or pause_overlay.visible
				or not boost_button.get_global_rect().has_point(at)):
			return
		held_pointer = pointer
		hold_origin = at
		hold_elapsed = 0.0
		set_process(true)
	elif held_pointer == pointer:
		_clear_hold()
	else:
		return
	get_viewport().set_input_as_handled()


func _lift_drag(at: Vector2) -> void:
	if not boost_button.get_global_rect().has_point(at) or at.distance_to(hold_origin) > HOLD_TOLERANCE:
		_stop_hold()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if boost_button.disabled or not GameState.run_active or pause_overlay.visible:
		_stop_hold()
		return
	hold_elapsed += delta
	if hold_elapsed >= BOOST_HOLD_SECONDS:
		_stop_hold()
		boost_pressed.emit()
	boost_button.queue_redraw()


func _draw_lift_hold() -> void:
	if hold_elapsed <= 0.0:
		return
	var origin := Vector2(17, boost_button.size.y - 7)
	var width := (boost_button.size.x - 34.0) * clampf(hold_elapsed / BOOST_HOLD_SECONDS, 0.0, 1.0)
	boost_button.draw_line(origin, origin + Vector2(width, 0), boost_button.get_theme_color("font_color"), 3.0, true)


func _stop_hold() -> void:
	hold_elapsed = 0.0
	set_process(false)
	boost_button.queue_redraw()


func _clear_hold() -> void:
	held_pointer = NO_HOLD
	_stop_hold()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and held_pointer != NO_HOLD:
		_clear_hold()


func _unhandled_input(event: InputEvent) -> void:
	if pause_overlay.visible and event.is_action_pressed("pause") and not event.is_echo():
		pause_pressed.emit()
		get_viewport().set_input_as_handled()


func _metric(parent: Control, title: String, tone: StringName) -> Label:
	var frame := FlightUI.panel(parent, FlightUI.BADGE)
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_theme_constant_override("separation", 1)
	frame.add_child(labels)
	labels.add_child(FlightUI.label(title, FlightUI.Text.CAPTION, tone, true))
	var value := FlightUI.label("0", FlightUI.Text.STAT)
	value.custom_minimum_size.x = 73
	labels.add_child(value)
	return value


func refresh() -> void:
	if previous_score != GameState.score:
		previous_score = GameState.score
		score_value.text = str(previous_score)
	if previous_charge != GameState.charge:
		previous_charge = GameState.charge
		boost_button.disabled = previous_charge < 5
		boost_button.text = "Взлёт · %d/5" % previous_charge if boost_button.disabled else "Взлёт · удержи"
	boost_button.visible = GameState.first_delivery_done or GameState.charge > 0


func is_game_surface(at: Vector2) -> bool:
	return (not pause_overlay.visible
		and not pause_button.get_global_rect().has_point(at)
		and (not boost_button.visible or not boost_button.get_global_rect().has_point(at)))


func guide(time: float) -> void:
	if not GameState.first_delivery_done and not movement_tip_seen and time < 3.0 and not mail_banner.visible:
		movement_tip_seen = true
		show_mail_status(_movement_hint(), true)


func _movement_hint() -> String:
	if DisplayServer.is_touchscreen_available():
		match int(GameState.settings["control_scheme"]):
			0:
				return "Веди палец в сторону · Прыжок автоматический"
			1:
				return "Наклоняй устройство · Прыжок автоматический"
	return "A/D или ←/→ · Прыжок автоматический"


func try_show_combat_hint() -> bool:
	if mail_banner.visible or biome_banner.visible:
		return false
	var touch := DisplayServer.is_touchscreen_available()
	var message := "Тап по врагу · Выбрать цель" if touch else "Клик или Tab · Выбор цели"
	show_location_notice(message)
	return true


func show_recovery() -> void:
	if not biome_banner.visible:
		show_location_notice("Возврат на крышу")


func show_contract_status(message: String) -> void:
	if GameState.flight_contract.completed and GameState.new_world >= 0:
		message = "Открыта локация · %s" % World.WORLDS[GameState.new_world]["name"]
	contract_label.text = message
	contract_banner.visible = not message.is_empty()


func show_mail_status(message: String, transient: bool) -> void:
	if mail_tween != null:
		mail_tween.kill()
		mail_tween = null
	mail_label.text = message
	mail_banner.visible = not message.is_empty()
	if transient:
		mail_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		mail_tween.tween_interval(2.8)
		mail_tween.tween_callback(mail_banner.hide)


func show_biome() -> void:
	weather_notice = false
	show_location_notice(GameState.current_biome)


func show_weather_notice(message: String) -> void:
	show_location_notice(message, true)


func show_location_notice(message: String, is_weather := false) -> void:
	if weather_notice and not is_weather:
		return
	weather_notice = is_weather
	if biome_tween != null:
		biome_tween.kill()
	biome_label.text = message
	biome_banner.show()
	biome_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	biome_tween.tween_interval(2.8)
	biome_tween.tween_callback(func() -> void:
		weather_notice = false
		biome_banner.hide()
	)


func show_pause(paused: bool) -> void:
	if paused and held_pointer != NO_HOLD:
		_clear_hold()
	pause_overlay.visible = paused
	if paused:
		mail_pointer.hide()
