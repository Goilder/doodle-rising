extends Node

const SKINS := preload("res://scripts/courier_skins.gd")
const Contract := preload("res://scripts/flight_contract.gd")
const HERO := preload("res://scripts/menu_art.gd")
const SOFT := preload("res://scripts/soft_shape.gd")
const NO_DRAG := -2
const MOUSE_DRAG := -1
const SWIPE_DISTANCE := 58.0

var selected_skin := SKINS.CLASSIC
var skin_ids: Array[String] = []
var thumbnails: Dictionary[String, Button] = {}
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
	var column := FlightUI.layout(root)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", FlightUI.GAP)
	column.add_child(toolbar)
	var back := FlightUI.button("←  Назад", _back, false, 62)
	back.accessibility_name = "Назад"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(back)
	var wallet := FlightUI.panel(toolbar, FlightUI.BADGE)
	wallet.custom_minimum_size.x = 177
	balance = FlightUI.label("", FlightUI.Text.BODY, FlightUI.MINT, true)
	wallet.add_child(balance)

	FlightUI.space(column, FlightUI.SMALL_GAP)
	column.add_child(FlightUI.label("Магазин", FlightUI.Text.TITLE))
	card = FlightUI.panel(column)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	card.add_child(detail)
	preview = HERO.new()
	preview.custom_minimum_size.y = 276
	detail.add_child(preview)
	skin_name = FlightUI.label("", FlightUI.Text.SECTION)
	skin_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(skin_name)
	description = FlightUI.label("", FlightUI.Text.BODY, FlightUI.SOFT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 60
	detail.add_child(description)
	var catalog := HBoxContainer.new()
	catalog.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	column.add_child(catalog)
	for id: String in SKINS.CATALOG:
		skin_ids.append(id)
	catalog.add_child(_page_button("‹", "Предыдущий облик", -1))
	page_hint = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.SOFT)
	page_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	catalog.add_child(page_hint)
	catalog.add_child(_page_button("›", "Следующий облик", 1))
	_add_catalog(column)

	action = FlightUI.button("", _apply_selection, true)
	column.add_child(action)
	status = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.SOFT)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 30
	column.add_child(status)
	_refresh()


func _page_button(label: String, description_text: String, step: int) -> Button:
	var button := FlightUI.button(label, _step_skin.bind(step), false, 68)
	button.custom_minimum_size.x = 86
	button.add_theme_font_size_override("font_size", 39)
	button.theme_type_variation = &"CompactButton"
	button.accessibility_name = description_text
	return button


func _add_catalog(column: VBoxContainer) -> void:
	var gallery := FlightUI.panel(column, FlightUI.INSET)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	gallery.add_child(contents)
	contents.add_child(FlightUI.label("Все облики", FlightUI.Text.CAPTION, FlightUI.SOFT, true))
	var row: HBoxContainer
	for index in skin_ids.size():
		if index % 5 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
			contents.add_child(row)
		var id := skin_ids[index]
		var button := FlightUI.button("", _select.bind(id), false, 52)
		button.name = id
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.accessibility_name = SKINS.CATALOG[id]["name"]
		button.tooltip_text = button.accessibility_name
		button.draw.connect(_draw_thumbnail.bind(button, id))
		thumbnails[id] = button
		row.add_child(button)


func _draw_thumbnail(button: Button, id: String) -> void:
	var style: Dictionary = SKINS.CATALOG[id]
	var center := button.size * 0.5
	var face: Color = style["face"]
	SOFT.ellipse(button, center + Vector2(1, 9), Vector2(10, 6), style["coat"])
	SOFT.ellipse(button, center + Vector2(-9, 0), Vector2(6, 3.4), face.darkened(0.13))
	SOFT.ellipse(button, center + Vector2(1, -3), Vector2(10.5, 9), face)
	button.draw_line(center + Vector2(-9, 4), center + Vector2(8, 4), style["scarf"], 3.2, true)
	var cap := PaperArt.CAP
	if id == "breeze":
		cap = Color("#e8bc78")
	elif id == "frost":
		cap = Color("#a6bde3")
	SOFT.ellipse(button, center + Vector2(-1, -11), Vector2(10, 4.5), cap)
	SOFT.ellipse(button, center + Vector2(4, -9), Vector2(8, 2.3), cap.darkened(0.14))
	button.draw_circle(center + Vector2(4, -3), 1.45, PaperArt.INK, true, -1.0, true)
	button.draw_circle(center + Vector2(1, 0), 2.1, face.lerp(Color("#e38964"), 0.65), true, -1.0, true)
	if not GameState.unlocked_skins.has(id):
		button.draw_circle(center + Vector2(16, 11), 3.4, button.get_theme_color("font_color"), false, 1.45, true)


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
	SceneRouter.go(SceneRouter.shop_return)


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
	page_hint.text = "Облик %d из %d" % [skin_ids.find(selected_skin) + 1, skin_ids.size()]
	preview.courier.skin_id = selected_skin
	for id in thumbnails:
		thumbnails[id].theme_type_variation = &"PrimaryButton" if id == selected_skin else &"CompactButton"
	action.disabled = equipped or (not owned and price >= 0 and shortfall > 0)
	status.text = "Одна марка за 500 очков"
	if equipped:
		action.text = "Этот облик надет"
	elif owned:
		action.text = "Надеть"
	elif price < 0:
		action.text = "К испытаниям"
		for brief: Dictionary in Contract.BRIEFS.values():
			if brief.get("skin", "") == selected_skin:
				status.text = "Пройди «%s»" % brief["title"]
				break
	else:
		action.text = "Купить и надеть · %d" % price
		if shortfall > 0:
			status.text = "Не хватает марок · %d" % shortfall


func _apply_selection() -> void:
	if SKINS.CATALOG[selected_skin]["price"] < 0 and not GameState.unlocked_skins.has(selected_skin):
		SceneRouter.go(SceneRouter.CONTRACTS)
		return
	if GameState.select_skin(selected_skin) == OK:
		_refresh()
	else:
		status.text = "Не удалось сохранить выбор"
