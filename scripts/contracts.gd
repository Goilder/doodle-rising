extends Node

const Contract := preload("res://scripts/flight_contract.gd")
const World := preload("res://scripts/world_style.gd")
const Holiday := preload("res://scripts/holiday_season.gd")
const Skins := preload("res://scripts/courier_skins.gd")
const POSTCARD := preload("res://shaders/route_postcard.gdshader")
const SWIPE_DISTANCE := 62.0
const NO_DRAG := -2
const MOUSE_DRAG := -1

var places: Array[int] = [World.Place.CITY]
var departures: Dictionary[int, Contract.Kind] = {}
var arrivals: Dictionary[int, Contract.Kind] = {}
var page := 0
var drag_pointer := NO_DRAG
var drag_start := Vector2.ZERO
var transition: Tween
var root: Control
var album_theme: Theme
var theme_is_light := false
var wash := Gradient.new()
var album: Control
var postcard: Panel
var illustration: ColorRect
var paper := ShaderMaterial.new()
var postcard_name: Label
var stamp: Label
var stamp_frame: PanelContainer
var paging: Label
var page_dots: Control
var details: PanelContainer
var mission: Label
var task: Label
var reward: HBoxContainer
var reward_art: TextureRect
var reward_text: Label
var primary: Button
var free_flight: Button
var selected_ink := Color.WHITE


func _ready() -> void:
	for kind: Contract.Kind in Contract.BRIEFS:
		var brief: Dictionary = Contract.BRIEFS[kind]
		if not brief.has("opens"):
			continue
		var destination: int = brief["opens"]
		places.append(destination)
		departures[brief["begin"]] = kind
		arrivals[destination] = kind
	root = FlightUI.layer(self)
	_add_background()
	var column := FlightUI.layout(root, Vector2(584, 1000), 12)
	_build_header(column)
	_build_postcard(column)
	_build_pager(column)
	_build_details(column)
	if Holiday.is_open():
		var seasonal := FlightUI.button("Новогодняя почта  ›", _open_holiday, false, 62)
		seasonal.name = "SeasonalDelivery"
		seasonal.theme_type_variation = &"CompactButton"
		column.add_child(seasonal)
	var requested := places.find(SceneRouter.routes_place)
	page = requested if requested >= 0 else _suggested_page()
	SceneRouter.routes_place = -1
	_refresh_page()
	GameState.appearance_changed.connect(_refresh_page)


func _add_background() -> void:
	wash.offsets = PackedFloat32Array([0.0, 0.53, 1.0])
	var gradient := GradientTexture2D.new()
	gradient.gradient = wash
	gradient.width = 8
	gradient.height = 256
	gradient.fill_to = Vector2(0, 1)
	var background := TextureRect.new()
	background.texture = gradient
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_header(column: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 13)
	column.add_child(header)
	var back := FlightUI.button("←", _back, false, 64)
	back.name = "AlbumBack"
	back.custom_minimum_size.x = 68
	back.theme_type_variation = &"CompactButton"
	back.add_theme_font_size_override("font_size", 32)
	back.accessibility_name = "Назад"
	header.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(_text("Альбом районов", FlightUI.Text.SECTION, FlightUI.CREAM, true))
	titles.add_child(_text("Открыто %d из %d районов" % [GameState.unlocked_worlds.size(), places.size()],
		FlightUI.Text.CAPTION, FlightUI.SOFT))


func _build_postcard(column: VBoxContainer) -> void:
	album = Control.new()
	album.name = "Postcard"
	album.custom_minimum_size.y = 382
	album.clip_contents = true
	album.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(album)
	postcard = Panel.new()
	postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	album.add_child(postcard)
	postcard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	postcard.offset_left = 4
	postcard.offset_right = -4
	postcard.offset_top = 4
	postcard.offset_bottom = -8
	illustration = ColorRect.new()
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.shader = POSTCARD
	illustration.material = paper
	postcard.add_child(illustration)
	illustration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	illustration.offset_left = 8
	illustration.offset_right = -8
	illustration.offset_top = 8
	illustration.offset_bottom = -8
	illustration.resized.connect(_fit_art)

	var stamp_row := HBoxContainer.new()
	stamp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp_row.alignment = BoxContainer.ALIGNMENT_END
	illustration.add_child(stamp_row)
	stamp_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	stamp_row.offset_right = -19
	stamp_row.offset_left = 19
	stamp_row.offset_top = 19
	stamp_frame = FlightUI.panel(stamp_row, FlightUI.BADGE)
	stamp = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.CREAM, true)
	stamp_frame.add_child(stamp)

	postcard_name = FlightUI.label("", FlightUI.Text.TITLE)
	postcard_name.name = "DistrictName"
	postcard_name.add_theme_font_size_override("font_size", 44)
	postcard_name.add_theme_color_override("font_color", Color("#fff5e3"))
	postcard_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	postcard_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	postcard_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	illustration.add_child(postcard_name)
	postcard_name.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	postcard_name.offset_left = 24
	postcard_name.offset_right = -24
	postcard_name.offset_top = -116
	postcard_name.offset_bottom = -22


func _build_pager(column: VBoxContainer) -> void:
	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation", 12)
	column.add_child(pager)
	pager.add_child(_page_button("‹", "Предыдущий район", -1))
	var marker := VBoxContainer.new()
	marker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marker.add_theme_constant_override("separation", 3)
	pager.add_child(marker)
	paging = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.SOFT, true)
	marker.add_child(paging)
	page_dots = Control.new()
	page_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_dots.custom_minimum_size.y = 21
	page_dots.draw.connect(_draw_page_dots)
	marker.add_child(page_dots)
	pager.add_child(_page_button("›", "Следующий район", 1))


func _build_details(column: VBoxContainer) -> void:
	details = FlightUI.panel(column)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	details.add_child(box)
	mission = _text("", FlightUI.Text.SECTION, FlightUI.CREAM, true)
	mission.name = "RouteTitle"
	box.add_child(mission)
	task = _text("", FlightUI.Text.BODY, FlightUI.SOFT)
	task.custom_minimum_size.y = 62
	box.add_child(task)
	reward = HBoxContainer.new()
	reward.add_theme_constant_override("separation", 12)
	box.add_child(reward)
	reward_art = TextureRect.new()
	reward_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reward_art.custom_minimum_size = Vector2(69, 69)
	reward_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward.add_child(reward_art)
	reward_text = _text("", FlightUI.Text.CAPTION, FlightUI.CREAM, true)
	reward_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reward.add_child(reward_text)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	primary = FlightUI.button("", _activate, true, 66)
	primary.name = "RouteAction"
	primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(primary)
	free_flight = FlightUI.button("Свободный полёт", _start_free_flight, false, 66)
	free_flight.name = "FreeFlight"
	free_flight.theme_type_variation = &"CompactButton"
	actions.add_child(free_flight)


func _refresh_page() -> void:
	var place := places[page]
	var world: Dictionary = World.WORLDS[place]
	var available := GameState.is_world_unlocked(place)
	var departure := departures.get(place, Contract.Kind.NONE) as Contract.Kind
	var completed := departure != Contract.Kind.NONE and GameState.is_world_unlocked(Contract.BRIEFS[departure]["opens"])
	paging.text = "%d из %d" % [page + 1, places.size()]
	postcard_name.text = world["name"]
	stamp.text = "Рейс пройден" if completed else ("Район открыт" if available else "Район закрыт")
	var art := load(World.illustration_path(place)) as Texture2D
	paper.set_shader_parameter("illustration", art)
	paper.set_shader_parameter("locked", not available)
	_fit_art()

	var briefing := departure if available else arrivals[place]
	reward.visible = briefing != Contract.Kind.NONE
	free_flight.visible = available and briefing != Contract.Kind.NONE
	if briefing == Contract.Kind.NONE:
		mission.text = "Свободный полёт"
		task.text = "%s\n%s · %s" % [world["detail"], world["pickup"], World.BOOST_HINTS[world["boost"]]]
		primary.text = "В полёт"
	else:
		var brief: Dictionary = Contract.BRIEFS[briefing]
		var skin: String = brief["skin"]
		var destination: String = World.WORLDS[brief["opens"]]["name"]
		mission.text = brief["title"] if available else "Откроется после «%s»" % brief["title"]
		task.text = brief["task"]
		reward_art.texture = Skins.portrait(skin)
		var reward_heading := "Уже открыты" if completed else ("Награда за рейс" if available else "Откроются после рейса")
		reward_text.text = "%s\n%s · «%s»" % [reward_heading, destination, Skins.CATALOG[skin]["name"]]
		primary.text = "К нужному рейсу" if not available else ("Повторить рейс" if completed else "Начать рейс")
	primary.accessibility_name = primary.text
	_refresh_palette(world, completed, available)


func _refresh_palette(world: Dictionary, completed: bool, available: bool) -> void:
	var light_theme := GameState.is_light_theme()
	if album_theme == null or theme_is_light != light_theme:
		theme_is_light = light_theme
		album_theme = FlightUI.appearance_theme().duplicate() as Theme
		root.theme = album_theme
	var regional_ink: Color = world["ink"]
	var regional_edge: Color = world["edge"]
	var regional_light: Color = world["light"]
	var surface: Color = world["surface"]
	var accent: Color = world["accent"]
	var paper_tint := Color("#faf4e9").lerp(regional_light, 0.22) if light_theme else Color("#202d30").lerp(regional_ink, 0.16)
	var wash_base := regional_light.lerp(Color("#ece3d2"), 0.43) if light_theme else regional_ink.lerp(Color("#172631"), 0.78)
	var wash_bottom := surface.lerp(wash_base, 0.51) if light_theme else regional_ink.lerp(Color("#192729"), 0.63)
	wash.colors = PackedColorArray([wash_base, wash_base.lerp(wash_bottom, 0.38), wash_bottom])
	var stroke := regional_edge.lerp(paper_tint, 0.62)
	var matte := paper_tint.lerp(regional_light, 0.26 if light_theme else 0.11)
	postcard.add_theme_stylebox_override("panel", _surface(matte, stroke, 31))
	details.add_theme_stylebox_override("panel", _surface(paper_tint, stroke, 27, Vector2(21, 17)))
	var art_ink := regional_ink.lerp(Color("#142224"), 0.81)
	paper.set_shader_parameter("ink", Vector3(art_ink.r, art_ink.g, art_ink.b))
	var seal := accent.lerp(Color("#402b24"), 0.66) if completed else regional_ink.lerp(Color("#18272b"), 0.68)
	if not available:
		seal = regional_ink.lerp(Color("#292d3a"), 0.75)
	stamp_frame.add_theme_stylebox_override("panel", _surface(seal, Color(regional_light, 0.52), 13, Vector2(12, 8)))
	stamp.add_theme_color_override("font_color", Color("#fff5e3"))
	selected_ink = accent.lerp(Color("#182d25"), 0.70) if light_theme else accent.lerp(Color("#eff5e4"), 0.57)
	var button_text := Color("#fff7eb") if light_theme else Color("#192827")
	var compact_fill := paper_tint.lerp(regional_ink, 0.11 if light_theme else 0.22)
	for state in ["normal", "hover", "pressed"]:
		var fill := selected_ink
		var compact := compact_fill
		if state == "hover":
			fill = fill.lightened(0.06)
			compact = compact.lightened(0.05)
		elif state == "pressed":
			fill = fill.darkened(0.07)
			compact = compact.darkened(0.06)
		primary.add_theme_stylebox_override(state, _surface(fill, Color.TRANSPARENT, 21, Vector2(16, 8)))
		album_theme.set_stylebox(state, "CompactButton", _surface(compact, Color.TRANSPARENT, 21, Vector2(13, 9)))
	var focus := _surface(Color.TRANSPARENT, selected_ink, 21)
	focus.set_border_width_all(2)
	album_theme.set_stylebox("focus", "CompactButton", focus)
	primary.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		primary.add_theme_color_override(state, button_text)
	page_dots.queue_redraw()


func _fit_art() -> void:
	var art := paper.get_shader_parameter("illustration") as Texture2D
	if art == null or illustration.size.x <= 0.0 or illustration.size.y <= 0.0:
		return
	var aspect := illustration.size.aspect() / (float(art.get_width()) / art.get_height())
	paper.set_shader_parameter("cover", Vector2(minf(1.0, aspect), minf(1.0, 1.0 / aspect)))
	paper.set_shader_parameter("card_size", illustration.size)


func _draw_page_dots() -> void:
	var origin := page_dots.size * 0.5 - Vector2((places.size() - 1) * 11.0, 0)
	for index in places.size():
		var dot := Color(selected_ink, 1.0 if index == page else (0.50 if GameState.is_world_unlocked(places[index]) else 0.23))
		page_dots.draw_circle(origin + Vector2(index * 22.0, 0), 5.2 if index == page else 3.8, dot, true, -1.0, true)


func _suggested_page() -> int:
	for place in places:
		var kind := departures.get(place, Contract.Kind.NONE) as Contract.Kind
		if kind != Contract.Kind.NONE and GameState.can_start_contract(kind):
			if not GameState.is_world_unlocked(Contract.BRIEFS[kind]["opens"]):
				return places.find(place)
	var recent := places.find(GameState.selected_world)
	return recent if recent >= 0 else 0


func _step(direction: int) -> void:
	if not SceneRouter.transitioning:
		_select(posmod(page + direction, places.size()), direction)


func _select(next_page: int, direction: int) -> void:
	page = next_page
	_refresh_page()
	if transition != null:
		transition.kill()
	postcard.offset_left = 4
	postcard.offset_right = -4
	if direction == 0 or int(GameState.settings["quality"]) == 2:
		return
	postcard.offset_left += 31.0 * direction
	postcard.offset_right += 31.0 * direction
	transition = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	transition.tween_property(postcard, "offset_left", 4.0, 0.17)
	transition.tween_property(postcard, "offset_right", -4.0, 0.17)


func _input(event: InputEvent) -> void:
	if not is_node_ready() or event.device == InputEvent.DEVICE_ID_EMULATION or SceneRouter.transitioning:
		return
	if event.is_action_pressed("ui_left") and not event.is_echo():
		_step(-1)
	elif event.is_action_pressed("ui_right") and not event.is_echo():
		_step(1)
	elif event is InputEventScreenTouch:
		_swipe(event.index, event.position, event.pressed, event.canceled)
		return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_swipe(MOUSE_DRAG, event.position, event.pressed)
		return
	else:
		return
	get_viewport().set_input_as_handled()


func _swipe(pointer: int, at: Vector2, pressed: bool, canceled := false) -> void:
	if pressed:
		if drag_pointer != NO_DRAG or not album.get_global_rect().has_point(at):
			return
		drag_pointer = pointer
		drag_start = at
	elif pointer == drag_pointer:
		drag_pointer = NO_DRAG
		var travel := at - drag_start
		if not canceled and absf(travel.x) >= SWIPE_DISTANCE and absf(travel.x) > absf(travel.y) * 1.3:
			_step(-1 if travel.x > 0 else 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		drag_pointer = NO_DRAG


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		_back()
		get_viewport().set_input_as_handled()


func _activate() -> void:
	if SceneRouter.transitioning:
		return
	var place := places[page]
	if not GameState.is_world_unlocked(place):
		var needed: int = Contract.BRIEFS[arrivals[place]]["begin"]
		_select(places.find(needed), -1)
		return
	var kind := departures.get(place, Contract.Kind.NONE) as Contract.Kind
	if kind == Contract.Kind.NONE:
		_start_free_flight()
	elif GameState.can_start_contract(kind):
		GameState.selected_contract = kind
		GameState.selected_world = place
		SceneRouter.go(SceneRouter.GAME)


func _start_free_flight() -> void:
	var place := places[page]
	if not SceneRouter.transitioning and GameState.is_world_unlocked(place):
		GameState.selected_contract = Contract.Kind.NONE
		GameState.selected_world = place
		SceneRouter.go(SceneRouter.GAME)


func _open_holiday() -> void:
	if Holiday.is_open() and not SceneRouter.transitioning:
		SceneRouter.routes_place = places[page]
		SceneRouter.open_holiday(SceneRouter.CONTRACTS)


func _back() -> void:
	SceneRouter.go(SceneRouter.routes_return)


func _page_button(copy: String, description: String, direction: int) -> Button:
	var button := FlightUI.button(copy, _step.bind(direction), false, 65)
	button.name = "PreviousDistrict" if direction < 0 else "NextDistrict"
	button.theme_type_variation = &"CompactButton"
	button.custom_minimum_size.x = 82
	button.add_theme_font_size_override("font_size", 40)
	button.accessibility_name = description
	return button


func _text(copy: String, role: FlightUI.Text, tone: StringName, strong := false) -> Label:
	var label := FlightUI.label(copy, role, tone, strong)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _surface(fill: Color, stroke: Color, corners: int, margin := Vector2.ZERO) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1 if stroke.a > 0.0 else 0)
	style.set_corner_radius_all(corners)
	style.set_content_margin(SIDE_LEFT, margin.x)
	style.set_content_margin(SIDE_TOP, margin.y)
	style.set_content_margin(SIDE_RIGHT, margin.x)
	style.set_content_margin(SIDE_BOTTOM, margin.y)
	return style
