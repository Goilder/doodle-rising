extends Node

const SKINS := preload("res://scripts/courier_skins.gd")
const HERO := preload("res://scripts/menu_art.gd")
const NO_DRAG := -2
const MOUSE_DRAG := -1
const SWIPE_DISTANCE := 58.0

var selected_skin := SKINS.CLASSIC
var skin_ids: Array[String] = []
var previews: Dictionary[String, Button] = {}
var card: PanelContainer
var preview: HERO
var balance: Label
var skin_name: Label
var description: Label
var page_hint: Label
var status: Label
var action: Button
var drag_pointer := NO_DRAG
var drag_origin := Vector2.ZERO
var slide: Tween


func _ready() -> void:
	selected_skin = GameState.equipped_skin
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(510, 0), 16)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 14)
	column.add_child(toolbar)
	var back := FlightUI.button("В меню", _back, false, 62)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(back)
	var wallet := FlightUI.panel(toolbar, &"MetricSurface")
	wallet.custom_minimum_size.x = 177
	balance = FlightUI.label("", 23, FlightUI.MINT, true)
	wallet.add_child(balance)

	FlightUI.space(column, 12)
	column.add_child(FlightUI.label("Магазин", 62, FlightUI.CREAM, true))
	column.add_child(FlightUI.label("Облики курьера", 24, FlightUI.SOFT))
	card = FlightUI.panel(column)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	card.add_child(detail)
	preview = HERO.new()
	preview.custom_minimum_size.y = 276
	detail.add_child(preview)
	skin_name = FlightUI.label("", 36, FlightUI.CREAM, true)
	detail.add_child(skin_name)
	description = FlightUI.label("", 22, FlightUI.SOFT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 60
	detail.add_child(description)
	page_hint = FlightUI.label("", 20, FlightUI.SOFT)
	detail.add_child(page_hint)

	var catalog := HBoxContainer.new()
	catalog.add_theme_constant_override("separation", 8)
	column.add_child(catalog)
	var group := ButtonGroup.new()
	for id: String in SKINS.CATALOG:
		skin_ids.append(id)
		var option := FlightUI.button(SKINS.CATALOG[id]["name"], _select.bind(id), false, 65)
		option.add_theme_font_size_override("font_size", 22)
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.toggle_mode = true
		option.button_group = group
		catalog.add_child(option)
		previews[id] = option

	action = FlightUI.button("", _apply_selection, true)
	column.add_child(action)
	status = FlightUI.label("", 21, FlightUI.SOFT)
	status.custom_minimum_size.y = 30
	column.add_child(status)
	_refresh()


func _input(event: InputEvent) -> void:
	if not is_node_ready() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_touch_card(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag and event.index == drag_pointer:
		_move_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_touch_card(MOUSE_DRAG, event.position, event.pressed)
	elif event is InputEventMouseMotion and drag_pointer == MOUSE_DRAG:
		_move_drag(event.position)


func _touch_card(pointer: int, at: Vector2, pressed: bool, canceled := false) -> void:
	if pressed:
		if drag_pointer != NO_DRAG or SceneRouter.transitioning or not card.get_global_rect().has_point(at):
			return
		drag_pointer = pointer
		drag_origin = at
		if slide != null:
			slide.kill()
	elif drag_pointer == pointer:
		drag_pointer = NO_DRAG
		var travel := at - drag_origin
		if not canceled and absf(travel.x) >= SWIPE_DISTANCE and absf(travel.x) > absf(travel.y) * 1.3:
			_step_skin(-1 if travel.x > 0 else 1)
		else:
			_slide_to_center()
	else:
		return
	get_viewport().set_input_as_handled()


func _move_drag(at: Vector2) -> void:
	var travel := at - drag_origin
	preview.courier.position.x = _preview_center() + clampf(travel.x * 0.40, -85.0, 85.0)
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and drag_pointer != NO_DRAG:
		drag_pointer = NO_DRAG
		_slide_to_center()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") and not event.is_echo():
		_step_skin(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") and not event.is_echo():
		_step_skin(1)
		get_viewport().set_input_as_handled()


func _back() -> void:
	SceneRouter.go(SceneRouter.MENU)


func _select(id: String) -> void:
	selected_skin = id
	_refresh()


func _step_skin(direction: int) -> void:
	var index := posmod(skin_ids.find(selected_skin) + direction, skin_ids.size())
	_select(skin_ids[index])
	preview.courier.position.x = _preview_center() + 74.0 * direction
	_slide_to_center()


func _preview_center() -> float:
	return preview.size.x * 0.5 - 4.0


func _slide_to_center() -> void:
	if slide != null:
		slide.kill()
	slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(preview.courier, "position:x", _preview_center(), 0.19)


func _refresh() -> void:
	var skin: Dictionary = SKINS.CATALOG[selected_skin]
	var price: int = skin["price"]
	var owned := GameState.unlocked_skins.has(selected_skin)
	var equipped := GameState.equipped_skin == selected_skin
	var shortfall := maxi(0, price - GameState.stamps)
	balance.text = "Марки · %d" % GameState.stamps
	skin_name.text = skin["name"]
	description.text = skin["description"]
	page_hint.text = "‹   %d / %d   ›    Свайп по карточке" % [skin_ids.find(selected_skin) + 1, skin_ids.size()]
	preview.courier.skin_id = selected_skin
	for id: String in previews:
		previews[id].theme_type_variation = &"PrimaryButton" if id == selected_skin else &""
	previews[selected_skin].set_pressed_no_signal(true)
	action.disabled = equipped or (not owned and shortfall > 0)
	if equipped:
		action.text = "Сейчас надет"
	elif owned:
		action.text = "Надеть"
	else:
		action.text = "Купить и надеть · %d" % price
	status.text = "Не хватает марок · %d" % shortfall if not owned and shortfall > 0 else "Марки начисляются за полёты и доставки"


func _apply_selection() -> void:
	if GameState.select_skin(selected_skin) == OK:
		_refresh()
	else:
		status.text = "Не удалось сохранить выбор"
