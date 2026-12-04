extends Node

const Contract := preload("res://scripts/flight_contract.gd")
const World := preload("res://scripts/world_style.gd")

var list: VBoxContainer
var scroll: ScrollContainer
var tabs: Array[Button] = []


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root)
	column.add_child(FlightUI.label("Почтовые маршруты", FlightUI.Text.TITLE))
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	column.add_child(navigation)
	for index in 2:
		var title := "Испытания" if index == 0 else "Локации"
		var button := FlightUI.button(title, _show_list.bind(index), false, 62)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		navigation.add_child(button)
		tabs.append(button)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(510, 760)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.scroll_deadzone = 12
	column.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	scroll.add_child(list)
	column.add_child(FlightUI.button("В меню", SceneRouter.go.bind(SceneRouter.MENU), false, 62))
	_show_list(0)


func _show_list(page: int) -> void:
	for index in tabs.size():
		tabs[index].theme_type_variation = &"PrimaryButton" if index == page else &"CompactButton"
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if page == 0:
		for kind: Contract.Kind in Contract.BRIEFS:
			if kind != Contract.Kind.FIRST_LETTER:
				_add_offer(kind)
	else:
		_add_location(World.Place.CITY)
		for brief: Dictionary in Contract.BRIEFS.values():
			if brief.has("opens"):
				_add_location(brief["opens"], brief["title"])
	scroll.set_deferred("scroll_vertical", 0)


func _add_offer(kind: Contract.Kind) -> void:
	var brief: Dictionary = Contract.BRIEFS[kind]
	var destination: Dictionary = World.WORLDS[brief["opens"]]
	var available := GameState.can_start_contract(kind)
	var card := _card(brief["title"], brief["task"])
	var reward := "Пройдено" if GameState.is_world_unlocked(brief["opens"]) else "%s + облик" % destination["name"]
	var tag := FlightUI.label(reward, FlightUI.Text.CAPTION, FlightUI.MINT, true)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(tag)
	var text := "Начать" if available else "Сначала открой «%s»" % World.WORLDS[brief["begin"]]["name"]
	var button := FlightUI.button(text, _start_challenge.bind(kind), available, 54)
	button.add_theme_font_size_override("font_size", FlightUI.TEXT_SIZES[FlightUI.Text.CAPTION])
	button.accessibility_name = "Начать испытание «%s»" % brief["title"]
	button.disabled = not available
	card.add_child(button)


func _add_location(index: int, trial := "") -> void:
	var world: Dictionary = World.WORLDS[index]
	var available := GameState.is_world_unlocked(index)
	var card := _card(world["name"], world["detail"])
	var hint := FlightUI.label("%s · %s" % [world["pickup"], World.BOOST_HINTS[world["boost"]]], FlightUI.Text.CAPTION, FlightUI.MINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(hint)
	var caption := "Лететь" if available else "За испытание «%s»" % trial
	var action := FlightUI.button(caption, _start_location.bind(index), available, 54)
	action.add_theme_font_size_override("font_size", FlightUI.TEXT_SIZES[FlightUI.Text.CAPTION])
	action.disabled = not available
	action.accessibility_name = "Лететь в локацию «%s»" % world["name"]
	card.add_child(action)


func _card(title: String, description: String) -> VBoxContainer:
	var panel := FlightUI.panel(list, FlightUI.INSET)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", FlightUI.SMALL_GAP)
	panel.add_child(content)
	content.add_child(FlightUI.label(title, FlightUI.Text.BODY, FlightUI.CREAM, true))
	var body := FlightUI.label(description, FlightUI.Text.CAPTION, FlightUI.SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(body)
	return content


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		SceneRouter.go(SceneRouter.MENU)
		get_viewport().set_input_as_handled()


func _start_location(index: int) -> void:
	if not SceneRouter.transitioning and GameState.is_world_unlocked(index):
		GameState.selected_contract = Contract.Kind.NONE
		GameState.selected_world = index
		SceneRouter.go(SceneRouter.GAME)


func _start_challenge(kind: Contract.Kind) -> void:
	if not SceneRouter.transitioning and GameState.can_start_contract(kind):
		GameState.selected_contract = kind
		GameState.selected_world = Contract.BRIEFS[kind]["begin"]
		SceneRouter.go(SceneRouter.GAME)
