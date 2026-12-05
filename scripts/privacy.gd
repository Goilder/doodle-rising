extends Node

const SECTIONS := [
	["Локальное сохранение",
		"Doodle Rising хранит рекорд, марки, открытые облики, локации и настройки на устройстве. Игра работает без учётной записи, рекламы и игровой аналитики."],
	["Управление наклоном",
		"При выборе наклона игра считывает акселерометр, чтобы двигать курьера. Показания датчика обрабатываются в момент движения и остаются на устройстве."],
	["Удаление данных",
		"Сохранение остаётся на устройстве до удаления данных приложения. Для Web-версии сохранение можно удалить, очистив данные сайта в браузере."],
]


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(560, 0), 22)
	var heading := FlightUI.label("Конфиденциальность", FlightUI.Text.SECTION)
	column.add_child(heading)
	var frame := FlightUI.panel(column)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 13)
	frame.add_child(contents)
	for section: Array in SECTIONS:
		var title := FlightUI.label(section[0], FlightUI.Text.BODY, FlightUI.MINT, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		contents.add_child(title)
		var body := FlightUI.label(section[1], FlightUI.Text.CAPTION, FlightUI.CREAM)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		contents.add_child(body)
	column.add_child(FlightUI.button("К настройкам", SceneRouter.go.bind(SceneRouter.SETTINGS)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		SceneRouter.go(SceneRouter.SETTINGS)
		get_viewport().set_input_as_handled()
