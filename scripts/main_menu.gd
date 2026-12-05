extends Node

const HERO := preload("res://scripts/menu_art.gd")
const MENU_ICON := preload("res://scripts/menu_icon.gd")
const Contract := preload("res://scripts/flight_contract.gd")
const Holiday := preload("res://scripts/holiday_season.gd")
const CITY_ART := preload("res://ui/menu/paper-city-menu.jpg")

var interface_root: Control
var theme_button: MENU_ICON
var city_backing := ColorRect.new()
var city_art := TextureRect.new()
var city_grade := Gradient.new()


func _ready() -> void:
	interface_root = FlightUI.layer(self)
	_add_city_scene()
	theme_button = _icon(MENU_ICON.Glyph.SUN, "Светлая тема", GameState.toggle_theme, Vector2(80, 80))
	theme_button.name = "ThemeButton"
	interface_root.add_child(theme_button)
	theme_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	theme_button.offset_left = -123.0
	theme_button.offset_right = -43.0
	theme_button.offset_top = 46.0
	theme_button.offset_bottom = 126.0

	var heading := VBoxContainer.new()
	heading.name = "Heading"
	heading.add_theme_constant_override("separation", 0)
	heading.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_centered(heading, -141.0, -141.0)
	var title := FlightUI.label("Doodle\nRising", FlightUI.Text.WORDMARK)
	title.add_theme_constant_override("line_spacing", -8)
	heading.add_child(title)
	FlightUI.space(heading, 18)
	heading.add_child(FlightUI.label("Рекорд", FlightUI.Text.BODY, FlightUI.SOFT, true))
	var record := FlightUI.label(str(GameState.best_score), FlightUI.Text.SCORE)
	record.name = "Record"
	heading.add_child(record)

	var hero := HERO.new()
	hero.name = "Hero"
	hero.featured = true
	_centered(hero, -65.0, 190.0)

	var actions := VBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 15)
	_centered(actions, 201.0, 201.0, 344.0)
	actions.add_child(_icon(MENU_ICON.Glyph.PLAY, "Играть", _start_free_flight, Vector2(344, 98), true))
	var shortcuts := HBoxContainer.new()
	shortcuts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shortcuts.add_theme_constant_override("separation", 20)
	actions.add_child(shortcuts)
	shortcuts.add_child(_icon(MENU_ICON.Glyph.SHOP, "Магазин", SceneRouter.open_shop, Vector2(96, 93)))
	shortcuts.add_child(_icon(MENU_ICON.Glyph.CONTRACTS, "Альбом районов и испытаний", SceneRouter.open_routes, Vector2(96, 93)))
	shortcuts.add_child(_icon(MENU_ICON.Glyph.SETTINGS, "Настройки", SceneRouter.go.bind(SceneRouter.SETTINGS), Vector2(96, 93)))
	var help := FlightUI.button("Как играть", SceneRouter.go.bind(SceneRouter.HELP), false, 52)
	help.theme_type_variation = &"CompactButton"
	help.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if Holiday.is_open():
		var footer := HBoxContainer.new()
		footer.alignment = BoxContainer.ALIGNMENT_CENTER
		footer.add_theme_constant_override("separation", 8)
		actions.add_child(footer)
		var invite := FlightUI.button("Новогодняя почта", SceneRouter.open_holiday, true, 52)
		invite.name = "HolidayButton"
		invite.add_theme_font_size_override("font_size", FlightUI.TEXT_SIZES[FlightUI.Text.CAPTION])
		footer.add_child(invite)
		footer.add_child(help)
	else:
		actions.add_child(help)

	GameState.appearance_changed.connect(_refresh_theme)
	_refresh_theme()


func _add_city_scene() -> void:
	city_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface_root.add_child(city_backing)
	city_backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	city_art.texture = CITY_ART
	city_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	city_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	city_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface_root.add_child(city_art)
	city_art.set_anchor(SIDE_LEFT, 0.5, true)
	city_art.set_anchor(SIDE_RIGHT, 0.5, true)
	city_art.set_anchor(SIDE_BOTTOM, 1.0, true)
	interface_root.resized.connect(_fit_city_scene)
	_fit_city_scene()

	city_grade.offsets = PackedFloat32Array([0.0, 0.34, 0.58, 0.84, 1.0])
	var wash := GradientTexture2D.new()
	wash.gradient = city_grade
	wash.width = 8
	wash.height = 256
	wash.fill_to = Vector2(0, 1)
	var wash_view := TextureRect.new()
	wash_view.texture = wash
	wash_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	city_art.add_child(wash_view)
	wash_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fit_city_scene() -> void:
	var half_width := minf(interface_root.size.x, interface_root.size.y * 0.78) * 0.5
	city_art.offset_left = -half_width
	city_art.offset_right = half_width


func _start_free_flight() -> void:
	if not SceneRouter.transitioning:
		GameState.selected_contract = Contract.Kind.NONE
		GameState.selected_world = 0
		SceneRouter.go(SceneRouter.GAME)


func _refresh_theme() -> void:
	interface_root.theme = FlightUI.appearance_theme()
	var daylight := GameState.is_light_theme()
	city_backing.color = Color("#d9c7ae") if daylight else Color("#1b262c")
	if daylight:
		city_grade.colors = PackedColorArray([Color("#f5efe137"), Color("#fbecce14"), Color.TRANSPARENT,
			Color("#f4dfc45c"), Color("#f4dfc4")])
	else:
		city_grade.colors = PackedColorArray([Color("#192a32ed"), Color("#1c2a35bb"), Color("#4934425e"),
			Color("#263038d4"), Color("#1b262c")])
	theme_button.glyph = MENU_ICON.Glyph.MOON if daylight else MENU_ICON.Glyph.SUN
	theme_button.tooltip_text = "Включить тёмную тему" if daylight else "Включить светлую тему"
	theme_button.accessibility_name = theme_button.tooltip_text


func _icon(glyph: MENU_ICON.Glyph, title: String, action: Callable, dimensions: Vector2, primary := false) -> MENU_ICON:
	var button := MENU_ICON.new()
	button.glyph = glyph
	button.theme_type_variation = &"MenuPlay" if primary else &"MenuIcon"
	button.custom_minimum_size = dimensions
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = title
	button.accessibility_name = title
	button.pressed.connect(action)
	return button


func _centered(control: Control, top: float, bottom: float, width := 480.0) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface_root.add_child(control)
	control.set_anchors_preset(Control.PRESET_CENTER)
	control.offset_left = -width * 0.5
	control.offset_right = width * 0.5
	control.offset_top = top
	control.offset_bottom = bottom
