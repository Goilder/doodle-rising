extends Node

const Holiday := preload("res://scripts/holiday_season.gd")
const World := preload("res://scripts/world_style.gd")
const Contract := preload("res://scripts/flight_contract.gd")
const Skins := preload("res://scripts/courier_skins.gd")
const Landscape := preload("res://scripts/flight_landscape.gd")

var reward_buttons: Dictionary[String, Button] = {}
var selection_status: Label


func _ready() -> void:
	var background := CanvasLayer.new()
	background.layer = -12
	add_child(background)
	var landscape := Landscape.new()
	background.add_child(landscape)
	landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landscape.set_appearance(World.Place.HOLIDAY, GameState.is_light_theme())
	landscape.set_graphics(2, false)

	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(560, 0), 13)
	var header := VBoxContainer.new()
	FlightUI.panel(column).add_child(header)
	header.add_child(FlightUI.label(Holiday.DATES, FlightUI.Text.CAPTION, FlightUI.PEACH, true))
	header.add_child(FlightUI.label("Новогодняя\nпочта", FlightUI.Text.TITLE))
	FlightUI.space(header, FlightUI.SMALL_GAP)
	var instructions := FlightUI.label("Забирай письма с золотой печатью на Почте Санты и доставляй их в ящики. Доставки суммируются между полётами.", FlightUI.Text.BODY, FlightUI.SOFT)
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(instructions)
	FlightUI.space(header, FlightUI.GAP)
	var progress := mini(GameState.holiday_letters, Holiday.FINAL_GOAL)
	header.add_child(FlightUI.label("Праздничные доставки · %d/%d" % [progress, Holiday.FINAL_GOAL],
		FlightUI.Text.CAPTION, FlightUI.MINT, true))
	var meter := ProgressBar.new()
	meter.max_value = Holiday.FINAL_GOAL
	meter.value = progress
	meter.show_percentage = false
	meter.custom_minimum_size.y = 8.0
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", _meter_style(FlightUI.appearance_inactive()))
	meter.add_theme_stylebox_override("fill", _meter_style(Color("#358771") if GameState.is_light_theme() else Color("#a5d5ba")))
	header.add_child(meter)

	var rewards := HBoxContainer.new()
	rewards.add_theme_constant_override("separation", 13)
	column.add_child(rewards)
	for id: String in Holiday.REWARDS:
		_add_reward(rewards, id)
	selection_status = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.PEACH)
	column.add_child(selection_status)
	selection_status.hide()
	_refresh_rewards()

	var entry := FlightUI.button("Лететь на Почту Санты", _start_event, true)
	entry.name = "StartHolidayFlight"
	entry.disabled = not Holiday.is_open()
	if entry.disabled:
		entry.text = "Откроется %d декабря" % Holiday.OPENING_DAY
	column.add_child(entry)
	var back := FlightUI.button("Назад", _back, false, 58)
	back.theme_type_variation = &"CompactButton"
	column.add_child(back)


func _add_reward(rewards: HBoxContainer, id: String) -> void:
	var frame := FlightUI.panel(rewards, FlightUI.INSET)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	frame.add_child(card)
	var portrait := TextureRect.new()
	portrait.texture = Skins.portrait(id)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.custom_minimum_size = Vector2(147, 147)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(portrait)
	card.add_child(FlightUI.label(Skins.CATALOG[id]["name"], FlightUI.Text.BODY, FlightUI.CREAM, true))
	var action := FlightUI.button("", _equip.bind(id), false, 51)
	action.theme_type_variation = &"CompactButton"
	action.accessibility_name = "Облик «%s»" % Skins.CATALOG[id]["name"]
	card.add_child(action)
	reward_buttons[id] = action


func _refresh_rewards() -> void:
	for id in reward_buttons:
		var action := reward_buttons[id]
		if GameState.equipped_skin == id:
			action.text = "Надет"
			action.disabled = true
		elif GameState.unlocked_skins.has(id):
			action.text = "Надеть"
			action.disabled = false
		else:
			action.text = "За %d доставки" % Holiday.REWARDS[id] if Holiday.REWARDS[id] == 2 else "За %d доставок" % Holiday.REWARDS[id]
			action.disabled = true


func _equip(id: String) -> void:
	if GameState.select_skin(id) == OK:
		selection_status.hide()
		_refresh_rewards()
	else:
		selection_status.text = "Не удалось сохранить выбор"
		selection_status.show()


func _start_event() -> void:
	if Holiday.is_open() and not SceneRouter.transitioning:
		GameState.selected_contract = Contract.Kind.NONE
		GameState.selected_world = World.Place.HOLIDAY
		SceneRouter.go(SceneRouter.GAME)


func _back() -> void:
	SceneRouter.go(SceneRouter.holiday_return)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()


func _meter_style(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(4)
	return style
