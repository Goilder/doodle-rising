extends Node

const LESSONS := [
	["Прыжки", "Веди палец или нажимай A/D. Прыжок автоматический. Выйди за край, чтобы появиться с другой стороны."],
	["Бросок", "Тап или клик по врагу выбирает цель. На клавиатуре — Tab для выбора и пробел для броска."],
	["Взлёт", "Собери пять зарядов. Удерживай кнопку «Взлёт» или нажми Shift, чтобы подняться."],
]

var lesson := 0
var clock := 0.0
var art := PaperArt.new()
var preview := Control.new()
var preview_surface := StyleBoxFlat.new()
var caption: Label
var tabs: Array[Button] = []


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(560, 0), 22)
	column.add_child(FlightUI.label("Как играть", FlightUI.Text.TITLE))
	var card := FlightUI.panel(column)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	card.add_child(content)
	preview.custom_minimum_size = Vector2(0, 266)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.clip_contents = true
	preview_surface.bg_color = Color("#eee0cc") if GameState.is_light_theme() else Color("#2b3c39")
	preview_surface.set_corner_radius_all(24)
	preview.draw.connect(_draw_preview)
	content.add_child(preview)
	art.scale = Vector2.ONE * 1.15
	preview.add_child(art)
	art.facing = 1.0
	var selector := HBoxContainer.new()
	selector.add_theme_constant_override("separation", 10)
	content.add_child(selector)
	for index in LESSONS.size():
		var tab := FlightUI.button(LESSONS[index][0], _select.bind(index), false, 62)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		var group := tabs[0].button_group if not tabs.is_empty() else ButtonGroup.new()
		tab.button_group = group
		selector.add_child(tab)
		tabs.append(tab)
	caption = FlightUI.label("", FlightUI.Text.BODY, FlightUI.SOFT)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.y = 95
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(caption)
	column.add_child(FlightUI.button("В меню", SceneRouter.go.bind(SceneRouter.MENU)))
	_select(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		SceneRouter.go(SceneRouter.MENU)
		get_viewport().set_input_as_handled()


func _select(index: int) -> void:
	lesson = index
	clock = 0.0
	tabs[index].set_pressed_no_signal(true)
	tabs[index].theme_type_variation = &"PrimaryButton"
	for tab in tabs:
		if tab != tabs[index]:
			tab.theme_type_variation = &"CompactButton"
	caption.text = LESSONS[index][1]


func _process(delta: float) -> void:
	var previous := clock
	clock = fposmod(clock + delta, 2.8)
	var middle := preview.size.x * 0.5
	match lesson:
		0:
			var hop := fposmod(clock + 0.08, 1.4) / 1.4
			var previous_hop := fposmod(previous + 0.08, 1.4) / 1.4
			var side := 1.0 if clock < 1.32 or clock > 2.72 else -1.0
			art.position = Vector2(middle + lerpf(-118.0, 118.0, hop) * side, 172.0 - sin(hop * PI) * 112.0)
			art.facing = side
			art.set_flight(-cos(hop * PI) * 0.78, false)
			if hop < previous_hop:
				art.land(720.0)
			elif previous_hop < 0.075 and hop >= 0.075:
				art.jump(900.0)
		1:
			art.facing = 1.0
			art.set_flight(0.0, false)
			art.position = Vector2(middle - 116.0, 132.0 + sin(clock * TAU / 2.8) * 12.0)
			if previous < 0.85 - PaperArt.THROW_LEAD and clock >= 0.85 - PaperArt.THROW_LEAD:
				art.prepare_throw()
			if previous < 0.85 and clock >= 0.85:
				art.play(PaperArt.Gesture.THROW)
		2:
			var climb := smoothstep(0.90, 2.29, clock)
			art.set_flight(-0.45 * sin(climb * PI), clock >= 0.9 and clock < 2.29)
			art.position = Vector2(middle, lerpf(170.0, 54.0, climb))
			if previous < 0.9 and clock >= 0.9:
				art.play(PaperArt.Gesture.BOOST)
	preview.queue_redraw()


func _draw_preview() -> void:
	var middle := preview.size.x * 0.5
	var light := GameState.is_light_theme()
	var mint := Color("#78af9c") if light else Color("#98cab6")
	var golden := Color("#996120") if light else Color("#ffe4aa")
	preview.draw_style_box(preview_surface, Rect2(Vector2.ZERO, preview.size))
	match lesson:
		0:
			for x in [-118.0, 118.0]:
				_roof(Vector2(middle + x, 203), mint)
			preview.draw_dashed_line(Vector2(middle - 100, 232), Vector2(middle + 100, 232), golden, 2.8, 8.0, true, true)
		1:
			var target := Vector2(middle + 118.0 + sin(clock * 2.25) * 16.0, 92.0)
			var hand := preview.get_global_transform().affine_inverse() * art.release_point()
			var envelope := hand.lerp(target, smoothstep(0.86, 1.55, clock))
			preview.draw_circle(target, 21, Color("#bd9dc9"), true, -1.0, true)
			for x in [-5.0, 5.0]:
				preview.draw_circle(target + Vector2(x, -3), 2.3, Color("#393048"), true, -1.0, true)
			if clock >= 0.62 and clock < 1.8:
				for index in 4:
					var angle := index * TAU / 4.0 + 0.27
					preview.draw_arc(target, 31.0, angle, angle + 0.60, 10, golden, 2.6, true)
			if clock >= 0.85 and clock < 1.55:
				preview.draw_rect(Rect2(envelope - Vector2(9, 6), Vector2(18, 12)), golden)
			_roof(Vector2(middle - 116, 188), mint)
		2:
			_roof(Vector2(middle, 203), mint)
			for index in 5:
				var filled := clock < 0.9 and float(index) * 0.12 <= clock
				preview.draw_circle(Vector2(middle + (index - 2) * 25, 235), 7.0,
					golden if filled else Color(golden, 0.24), true, -1.0, true)
			if clock >= 0.9:
				preview.draw_line(art.position + Vector2(0, 23), Vector2(middle, 202), Color(golden, 0.42), 8.0, true)


func _roof(at: Vector2, color: Color) -> void:
	preview.draw_line(at + Vector2(-61, 0), at + Vector2(61, 0), color.darkened(0.19), 13.0, true)
	preview.draw_line(at + Vector2(-59, -4), at + Vector2(59, -4), color, 9.0, true)
