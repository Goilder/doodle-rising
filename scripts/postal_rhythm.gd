extends Node

const Chart := preload("res://scripts/rhythm_chart.gd")
const Field := preload("res://scripts/rhythm_field.gd")
const TRACK := preload("res://audio/evening-route-rhythm.wav")
const SWIPE_THRESHOLD := 40.0
const KEYS := [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]

enum Mode { INTRO, PLAYING, PAUSED, RESULTS, LEAVING }

var mode := Mode.INTRO
var chart: Chart
var song_time := 0.0
var track := AudioStreamPlayer.new()
var stage: Control
var field: Field
var intro: Control
var pause_overlay: Control
var results: Control
var play_button: Button
var resume_button: Button
var retry_button: Button
var score_line: Label
var feedback: Label
var progress: ProgressBar
var final_score: Label
var final_combo: Label
var final_grades: Array[Label] = []
var swipe_finger := -1
var swipe_start := Vector2.ZERO
var swipe_sent := false


func _ready() -> void:
	AudioManager.set_background_paused(true)
	track.bus = &"Music"
	track.volume_db = -8.0
	# The Web sample cursor loses time when its reporting worklet starts or resumes.
	track.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	track.stream = TRACK
	track.finished.connect(_finish)
	add_child(track)

	var root := FlightUI.layer(self)
	_build_stage(root)
	_build_panels(root)
	set_process(false)
	play_button.grab_focus()


func _exit_tree() -> void:
	AudioManager.set_background_paused(false)


func _process(_delta: float) -> void:
	var at := _audio_position()
	chart.advance(at)
	_refresh_stage(at)


func _audio_position() -> float:
	var position := track.get_playback_position() + AudioServer.get_time_since_last_mix()
	position -= AudioServer.get_output_latency()
	song_time = clampf(position, song_time, TRACK.get_length())
	return song_time


func _input(event: InputEvent) -> void:
	if SceneRouter.transitioning:
		return
	if event.is_action_pressed(&"pause"):
		match mode:
			Mode.PLAYING:
				_pause()
			Mode.PAUSED:
				_resume()
			Mode.INTRO, Mode.RESULTS:
				_menu()
		get_viewport().set_input_as_handled()
	elif mode == Mode.RESULTS and event.is_action_pressed(&"restart"):
		_start()
		get_viewport().set_input_as_handled()
	elif mode == Mode.PLAYING and event is InputEventKey and event.pressed and not event.echo:
		var direction := KEYS.find(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if direction >= 0:
			_hit(direction)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if mode != Mode.PLAYING or SceneRouter.transitioning:
		return
	if event is InputEventScreenTouch:
		if event.index == swipe_finger and not event.pressed:
			if not event.canceled:
				_swipe(event.position)
			swipe_finger = -1
			get_viewport().set_input_as_handled()
		elif event.pressed and swipe_finger == -1 and field.get_global_rect().has_point(event.position):
			swipe_finger = event.index
			swipe_start = event.position
			swipe_sent = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == swipe_finger:
		_swipe(event.position)
		get_viewport().set_input_as_handled()


func _swipe(position: Vector2) -> void:
	var travel := position - swipe_start
	if swipe_sent or travel.length_squared() < SWIPE_THRESHOLD * SWIPE_THRESHOLD:
		return
	swipe_sent = true
	var direction: int
	if absf(travel.x) >= absf(travel.y):
		direction = Chart.Direction.RIGHT if travel.x > 0 else Chart.Direction.LEFT
	else:
		direction = Chart.Direction.DOWN if travel.y > 0 else Chart.Direction.UP
	_hit(direction)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAYING:
		_pause()


func _hit(direction: int) -> void:
	var at := _audio_position()
	chart.hit(direction, at)
	_refresh_stage(at)


func _start() -> void:
	if SceneRouter.transitioning or mode not in [Mode.INTRO, Mode.RESULTS]:
		return
	chart = Chart.new()
	song_time = 0.0
	swipe_finger = -1
	mode = Mode.PLAYING
	intro.hide()
	results.hide()
	stage.show()
	field.chart = chart
	_refresh_stage(0.0)
	track.play()
	set_process(true)


func _pause() -> void:
	if mode != Mode.PLAYING:
		return
	var at := _audio_position()
	track.stream_paused = true
	mode = Mode.PAUSED
	swipe_finger = -1
	chart.advance(at)
	_refresh_stage(at)
	set_process(false)
	pause_overlay.show()
	resume_button.grab_focus()


func _resume() -> void:
	if mode != Mode.PAUSED or SceneRouter.transitioning:
		return
	pause_overlay.hide()
	mode = Mode.PLAYING
	track.stream_paused = false
	set_process(true)


func _finish() -> void:
	if mode != Mode.PLAYING:
		return
	chart.advance(TRACK.get_length())
	mode = Mode.RESULTS
	set_process(false)
	stage.hide()
	final_score.text = str(chart.score)
	final_combo.text = "Макс. комбо · %d" % chart.best_combo
	for grade in final_grades.size():
		final_grades[grade].text = str(chart.grades[grade])
	results.show()
	retry_button.grab_focus()


func _menu() -> void:
	if SceneRouter.transitioning or mode == Mode.LEAVING:
		return
	mode = Mode.LEAVING
	track.stop()
	set_process(false)
	SceneRouter.go(SceneRouter.MENU)


func _refresh_stage(at: float) -> void:
	field.song_time = at
	field.queue_redraw()
	progress.value = at
	score_line.text = "Счёт %d    ·    Комбо %d" % [chart.score, chart.combo]
	if chart.last_grade >= 0:
		feedback.text = Chart.GRADE_NAMES[chart.last_grade]
		feedback.theme_type_variation = FlightUI.PEACH if chart.last_grade == Chart.Grade.MISS else FlightUI.MINT
		feedback.modulate.a = 1.0 - smoothstep(0.20, 0.56, at - chart.feedback_time)
	else:
		feedback.text = ""


func _build_stage(root: Control) -> void:
	stage = Control.new()
	stage.name = "Playfield"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.offset_left = -258
	stage.offset_right = 258
	stage.offset_top = -548
	stage.offset_bottom = 548

	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 13)
	stage.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var heading := HBoxContainer.new()
	top.add_child(heading)
	var title := FlightUI.label("Почтовый ритм", FlightUI.Text.SECTION)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var pause_button := FlightUI.button("Пауза", _pause, false, 52)
	pause_button.name = "Pause"
	pause_button.theme_type_variation = &"CompactButton"
	pause_button.tooltip_text = "Пауза · Esc / P"
	pause_button.accessibility_name = "Пауза"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size.x = 68
	heading.add_child(pause_button)
	progress = ProgressBar.new()
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.max_value = TRACK.get_length()
	progress.step = 0.0
	progress.custom_minimum_size.y = 8
	progress.add_theme_stylebox_override("background", _progress_style(Color("#596777")))
	progress.add_theme_stylebox_override("fill", _progress_style(Color("#85b9a2")))
	top.add_child(progress)
	score_line = FlightUI.label("", FlightUI.Text.BODY, FlightUI.CREAM, true)
	top.add_child(score_line)

	field = Field.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.daylight = GameState.is_light_theme()
	stage.add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.offset_top = 144
	field.offset_bottom = -176
	var footer := VBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 9)
	stage.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -162
	feedback = FlightUI.label("", FlightUI.Text.STAT, FlightUI.MINT)
	feedback.custom_minimum_size.y = 48
	footer.add_child(feedback)
	footer.add_child(FlightUI.label("↑  ↓  ←  →   /   свайп", FlightUI.Text.BODY, FlightUI.SOFT))
	stage.hide()


func _progress_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(4)
	return style


func _build_panels(root: Control) -> void:
	intro = _overlay(root, "Tutorial")
	var intro_body := _panel_body(intro)
	var courier_space := Control.new()
	courier_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	courier_space.custom_minimum_size.y = 156
	intro_body.add_child(courier_space)
	var courier := PaperArt.new()
	courier.skin_id = GameState.equipped_skin
	courier.position = Vector2(231, 82)
	courier.scale = Vector2(1.18, 1.18)
	courier.wind = 175.0
	courier_space.add_child(courier)
	intro_body.add_child(FlightUI.label("Почтовый ритм", FlightUI.Text.TITLE))
	intro_body.add_child(FlightUI.label("Вечерний маршрут · 0:53", FlightUI.Text.BODY, FlightUI.MINT, true))
	FlightUI.space(intro_body, 8)
	intro_body.add_child(FlightUI.label("Дождитесь, пока конверт войдёт в круг.\nСмахните в сторону стрелки на печати\nили нажмите эту стрелку на клавиатуре.", FlightUI.Text.BODY))
	FlightUI.space(intro_body, 8)
	play_button = FlightUI.button("Начать трек", _start, true)
	play_button.name = "StartTrack"
	intro_body.add_child(play_button)
	intro_body.add_child(FlightUI.button("В меню", _menu))

	pause_overlay = _overlay(root, "Paused")
	var shade := ColorRect.new()
	shade.color = Color("#17192b9e")
	pause_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pause_body := _panel_body(pause_overlay)
	pause_body.add_child(FlightUI.label("Пауза", FlightUI.Text.TITLE))
	resume_button = FlightUI.button("Продолжить", _resume, true)
	pause_body.add_child(resume_button)
	pause_body.add_child(FlightUI.button("В меню", _menu))
	pause_overlay.hide()

	results = _overlay(root, "Results")
	var result_body := _panel_body(results)
	result_body.add_child(FlightUI.label("Маршрут завершён", FlightUI.Text.SECTION))
	final_score = FlightUI.label("", FlightUI.Text.SCORE)
	result_body.add_child(final_score)
	final_combo = FlightUI.label("", FlightUI.Text.BODY, FlightUI.SOFT)
	result_body.add_child(final_combo)
	var breakdown := HBoxContainer.new()
	breakdown.add_theme_constant_override("separation", 10)
	result_body.add_child(breakdown)
	for grade in Chart.GRADE_NAMES:
		var card := FlightUI.panel(breakdown, FlightUI.BADGE)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		card.add_child(column)
		column.add_child(FlightUI.label(grade, FlightUI.Text.CAPTION, FlightUI.SOFT))
		var count := FlightUI.label("", FlightUI.Text.SECTION)
		column.add_child(count)
		final_grades.append(count)
	FlightUI.space(result_body, 8)
	retry_button = FlightUI.button("Сыграть снова", _start, true)
	result_body.add_child(retry_button)
	result_body.add_child(FlightUI.button("В меню", _menu))
	results.hide()


func _overlay(root: Control, panel_name: String) -> Control:
	var overlay := Control.new()
	overlay.name = panel_name
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return overlay


func _panel_body(overlay: Control) -> VBoxContainer:
	var column := FlightUI.layout(overlay, Vector2(510, 0))
	var card := FlightUI.panel(column)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 15)
	card.add_child(body)
	return body
