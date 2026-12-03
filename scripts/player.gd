class_name Courier
extends CharacterBody2D

signal platform_landed(platform: RoofPlatform)
signal boost_used

const GRAVITY := 2200.0
const JUMP_VELOCITY := -900.0
const MAX_FALL_SPEED := 1500.0
const RUN_SPEED := 620.0
const ACCEL := 4200.0
const FRICTION := 5200.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const FEET := 32.0
const DOUBLE_TAP_TIME := 0.28

@onready var pose: Node2D = $Pose
@onready var art: PaperArt = $Pose/Art

var touch_index := -1
var touch_origin := 0.0
var touch_axis := 0.0
var touch_travel := 0.0
var touch_elapsed := 0.0
var last_tap := 1.0
var boost_requested := false
var immunity := 0.0
var trail_time := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var queued_bounce := 0.0
var squash: Tween
var previous_position := Vector2.ZERO
var descending := false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("activate_boost") and not event.is_echo():
		boost_requested = true
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.pressed and touch_index == -1:
		touch_index = event.index
		touch_origin = event.position.x
		touch_travel = 0.0
		touch_elapsed = 0.0


func _input(event: InputEvent) -> void:
	# Отпускание пальца приходит сюда даже поверх кнопок HUD.
	if event is InputEventScreenTouch and not event.pressed and event.index == touch_index:
		if not event.canceled and touch_travel < 22.0 and touch_elapsed < 0.24:
			if last_tap < DOUBLE_TAP_TIME:
				boost_requested = true
				last_tap = 1.0
			else:
				last_tap = 0.0
		clear_touch()
	elif event is InputEventScreenDrag and event.index == touch_index:
		var distance: float = event.position.x - touch_origin
		touch_travel = maxf(absf(distance), touch_travel)
		touch_axis = clampf(distance / 76.0, -1.0, 1.0)
		if absf(distance) < 8.0:
			touch_axis = 0.0


func clear_touch() -> void:
	touch_index = -1
	touch_axis = 0.0


func step(delta: float) -> void:
	previous_position = position
	touch_elapsed += delta
	last_tap += delta
	immunity = maxf(0.0, immunity - delta)
	trail_time = maxf(0.0, trail_time - delta)
	GameState.boost_active = immunity > 0.0
	var axis := _steering()
	var acceleration := FRICTION if is_zero_approx(axis) else ACCEL
	velocity.x = move_toward(velocity.x, axis * RUN_SPEED, acceleration * delta)
	var launched := false
	if boost_requested and GameState.charge >= GameState.BOOST_COST:
		GameState.charge = 0
		GameState.boost_active = true
		immunity = 1.5
		trail_time = 3.0
		launch(-1600.0)
		boost_used.emit()
		launched = true
	boost_requested = false

	if queued_bounce < 0.0:
		if not launched and coyote > 0.0 and jump_buffer > 0.0:
			launch(queued_bounce, true)
			launched = true
		queued_bounce = 0.0
	coyote = maxf(0.0, coyote - delta)
	jump_buffer = maxf(0.0, jump_buffer - delta)
	if not launched:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	descending = velocity.y > 0.0

	move_and_slide()
	var half_width := get_viewport_rect().size.x * 0.5
	var limit := maxf(half_width, 316.0) - 25.0
	position.x = clampf(position.x, -limit, limit)
	if is_on_floor():
		for index in get_slide_collision_count():
			var contact := get_slide_collision(index)
			var roof := contact.get_collider() as RoofPlatform
			if roof != null and contact.get_angle(Vector2.UP) < floor_max_angle:
				queued_bounce = roof.contact()
				coyote = COYOTE_TIME
				jump_buffer = JUMP_BUFFER
				_animate_scale(0.85)
				platform_landed.emit(roof)
				break
	_update_art(axis)


func launch(speed: float = JUMP_VELOCITY, from_roof: bool = false) -> void:
	velocity.y = speed
	coyote = 0.0
	jump_buffer = 0.0
	queued_bounce = 0.0
	_animate_scale(1.15, from_roof)


func _steering() -> float:
	var axis := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(axis):
		return axis
	match int(GameState.settings["control_scheme"]):
		0:
			return touch_axis
		1:
			var tilt := Input.get_accelerometer().x
			if absf(tilt) > 0.25:
				return clampf(tilt / 4.2, -1.0, 1.0)
	return 0.0


func _animate_scale(y_scale: float, ease_from_landing: bool = false) -> void:
	if squash != null and squash.is_running():
		squash.kill()
	# Масштабируем от подошв, чтобы сжатие не сдвигало точку контакта.
	var target := Vector2(2.0 - y_scale, y_scale)
	squash = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if ease_from_landing:
		squash.tween_property(pose, "scale", target, 0.035)
	else:
		pose.scale = target
	squash.tween_property(pose, "scale", Vector2.ONE, 0.15)


func _update_art(axis: float) -> void:
	if absf(axis) > 0.10:
		art.facing = signf(axis)
	var target_rotation := velocity.x / RUN_SPEED * 0.13
	pose.rotation = 0.0 if is_on_floor() else lerpf(pose.rotation, target_rotation, 0.2)
	art.wind = velocity.x
	art.lift = clampf(-velocity.y / absf(JUMP_VELOCITY), -1.0, 1.0)
	art.modulate = Color("#ffeeab") if immunity > 0.0 else Color.WHITE
	art.queue_redraw()
