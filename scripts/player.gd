class_name Courier
extends CharacterBody2D

const World := preload("res://scripts/world_style.gd")

signal platform_landed(platform: RoofPlatform)
signal boost_used
signal throw_tapped(at: Vector2)

const GRAVITY := 2200.0
const JUMP_VELOCITY := -900.0
const MAX_FALL_SPEED := 1500.0
const RUN_SPEED := 620.0
const ACCEL := 4200.0
const FRICTION := 5200.0
const ICE_FRICTION := 1550.0
const SLIP_SECONDS := 0.26
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const FEET := 24.0
const TAP_DURATION := 0.24
const TAP_DISTANCE := 22.0
const SCREEN_WRAP_MARGIN := 22.0

@onready var art: PaperArt = $Art

var touch_index := -1
var touch_origin := Vector2.ZERO
var touch_on_field: Callable
var touch_axis := 0.0
var touch_travel := 0.0
var touch_elapsed := 0.0
var boost_requested := false
var immunity := 0.0
var trail_time := 0.0
var tailwind := 0.0
var shield := 0.0
var shield_grace := 0.0
var local_lift := false
var coyote := 0.0
var jump_buffer := 0.0
var queued_bounce := 0.0
var previous_position := Vector2.ZERO
var descending := false
var wrapped_this_step := false
var slip_time := 0.0


func _ready() -> void:
	art.skin_id = GameState.equipped_skin


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("activate_boost") and not event.is_echo():
		boost_requested = true
		get_viewport().set_input_as_handled()
	if (event is InputEventScreenTouch and event.pressed and touch_index == -1
			and event.device != InputEvent.DEVICE_ID_EMULATION
			and touch_on_field.is_valid() and touch_on_field.call(event.position)):
		touch_index = event.index
		touch_origin = event.position
		touch_travel = 0.0
		touch_elapsed = 0.0


func _input(event: InputEvent) -> void:
	# Отпускание пальца приходит сюда даже поверх кнопок HUD.
	if event is InputEventScreenTouch and not event.pressed and event.index == touch_index:
		var distance := maxf(touch_travel, event.position.distance_to(touch_origin))
		if (not event.canceled and event.device != InputEvent.DEVICE_ID_EMULATION
				and distance < TAP_DISTANCE and touch_elapsed < TAP_DURATION
				and touch_on_field.call(event.position)):
			throw_tapped.emit(event.position)
		clear_touch()
	elif event is InputEventScreenDrag and event.index == touch_index:
		var offset: Vector2 = event.position - touch_origin
		touch_travel = maxf(offset.length(), touch_travel)
		touch_axis = clampf(offset.x / 76.0, -1.0, 1.0) if absf(offset.x) >= 8.0 else 0.0


func clear_touch() -> void:
	touch_index = -1
	touch_axis = 0.0


func horizontal_period() -> float:
	return get_viewport_rect().size.x + 2.0 * SCREEN_WRAP_MARGIN


func step(delta: float, wind := 0.0, gravity_scale := 1.0) -> void:
	previous_position = position
	touch_elapsed += delta
	immunity = maxf(0.0, immunity - delta)
	trail_time = maxf(0.0, trail_time - delta)
	tailwind = maxf(0.0, tailwind - delta)
	shield = maxf(0.0, shield - delta)
	shield_grace = maxf(0.0, shield_grace - delta)
	slip_time = maxf(0.0, slip_time - delta)
	GameState.boost_active = immunity > 0.0
	var axis := _steering()
	var braking := ICE_FRICTION if slip_time > 0.0 else FRICTION
	var acceleration := braking if is_zero_approx(axis) else ACCEL
	var steering_speed := RUN_SPEED * 1.22 if tailwind > 0.0 else RUN_SPEED
	velocity.x = move_toward(velocity.x, axis * steering_speed + wind, acceleration * delta)
	var launched := false
	if boost_requested and GameState.charge >= 5:
		GameState.charge = 0
		GameState.boost_active = true
		immunity = 1.5
		trail_time = 3.0
		launch(-1600.0)
		art.play(PaperArt.Gesture.BOOST)
		boost_used.emit()
		launched = true
	boost_requested = false
	if local_lift and not launched:
		launch(-1190.0)
		launched = true
	local_lift = false

	if queued_bounce < 0.0:
		if not launched and coyote > 0.0 and jump_buffer > 0.0:
			launch(queued_bounce)
			launched = true
		queued_bounce = 0.0
	coyote = maxf(0.0, coyote - delta)
	jump_buffer = maxf(0.0, jump_buffer - delta)
	if not launched:
		velocity.y = minf(velocity.y + GRAVITY * gravity_scale * delta, MAX_FALL_SPEED)
	descending = velocity.y > 0.0

	var fall_speed := maxf(0.0, velocity.y)
	move_and_slide()
	var edge := horizontal_period() * 0.5
	wrapped_this_step = position.x < -edge or position.x >= edge
	if wrapped_this_step:
		position.x = wrapf(position.x, -edge, edge)
		previous_position = position
		reset_physics_interpolation()
	if not wrapped_this_step and is_on_floor():
		for index in get_slide_collision_count():
			var contact := get_slide_collision(index)
			var roof := contact.get_collider() as RoofPlatform
			if roof != null and contact.get_angle(Vector2.UP) < floor_max_angle:
				queued_bounce = roof.contact()
				slip_time = SLIP_SECONDS if roof.slippery else 0.0
				coyote = COYOTE_TIME
				jump_buffer = JUMP_BUFFER
				art.land(fall_speed)
				platform_landed.emit(roof)
				break
	_update_art(axis)


func launch(speed: float = JUMP_VELOCITY) -> void:
	velocity.y = speed
	coyote = 0.0
	jump_buffer = 0.0
	queued_bounce = 0.0
	art.jump(absf(speed))


func apply_local_boost(kind: World.Boost) -> void:
	match kind:
		World.Boost.TAILWIND:
			tailwind = 3.5
		World.Boost.LIFT:
			local_lift = true
		World.Boost.SHIELD:
			shield = 4.0


func survives_contact() -> bool:
	if immunity > 0.0 or shield_grace > 0.0:
		return true
	if shield <= 0.0:
		return false
	shield = 0.0
	shield_grace = 0.5
	return true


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


func _update_art(axis: float) -> void:
	if absf(axis) > 0.10:
		art.facing = signf(axis)
	var target_rotation := velocity.x / RUN_SPEED * 0.13
	art.rotation = lerpf(art.rotation, target_rotation, 0.2)
	art.wind = velocity.x
	var vertical_speed := velocity.y / (MAX_FALL_SPEED if velocity.y > 0.0 else -JUMP_VELOCITY)
	art.set_flight(vertical_speed, immunity > 0.0)
