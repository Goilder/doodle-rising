extends Node

const SKINS := preload("res://scripts/courier_skins.gd")
const HERO := preload("res://scripts/menu_art.gd")

var selected_skin := SKINS.CLASSIC
var previews: Dictionary[String, Button] = {}
var preview: HERO
var balance: Label
var skin_name: Label
var description: Label
var status: Label
var action: Button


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
	var card := FlightUI.panel(column)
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

	var catalog := HBoxContainer.new()
	catalog.add_theme_constant_override("separation", 8)
	column.add_child(catalog)
	var group := ButtonGroup.new()
	for id: String in SKINS.CATALOG:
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()


func _back() -> void:
	SceneRouter.go(SceneRouter.MENU)


func _select(id: String) -> void:
	selected_skin = id
	_refresh()


func _refresh() -> void:
	var skin: Dictionary = SKINS.CATALOG[selected_skin]
	var price: int = skin["price"]
	var owned := GameState.unlocked_skins.has(selected_skin)
	var equipped := GameState.equipped_skin == selected_skin
	var shortfall := maxi(0, price - GameState.stamps)
	balance.text = "Марки · %d" % GameState.stamps
	skin_name.text = skin["name"]
	description.text = skin["description"]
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
