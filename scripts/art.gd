class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const SKINS := preload("res://scripts/courier_skins.gd")
const World := preload("res://scripts/world_style.gd")
const MOTION := preload("res://shaders/courier_motion.gdshader")

enum Gesture { NONE, THROW, BOOST, PICKUP, DELIVER, PORTAL, HIT, WAVE, THROW_READY }
enum Pose { IDLE, RISE, GLIDE, LAND, THROW_READY, THROW_RELEASE }

const GESTURE_TIMES: Array[float] = [0.0, 0.24, 0.48, 0.32, 0.40, 0.38, 0.30, 0.76, 0.12]
const THROW_LEAD := 0.05
const FEET_PIVOT := Vector2(0, 27)
const ART_SIZE := 97.0
const EYES := Vector4(0.622, 0.236, 0.776, 0.211)
const WINTER_EYES := Vector4(0.617, 0.250, 0.768, 0.225)
const ROUND_EYES := Vector4(0.516, 0.336, 0.646, 0.315)
const ROUND_PAWS := Vector4(0.724, 0.716, 0.15, 0.23)
const LEGACY_PAWS := Vector4(0.91, 0.40, 0.24, 0.25)
const ROUND_FEET := Vector2(0, 32)
const ROUND_HAND := Vector2(32, -59)
const ROUND_SIZE := 106.0
const ROUND_FOOT_LINE := 368.0

var pivot := Node2D.new()
var sprite := Sprite2D.new()
var mail_badge := Node2D.new()
var motion_material := ShaderMaterial.new()
var rounded_frames: Array[Texture2D] = []
var active_pose := -1
var release_hand := ROUND_HAND
var preview_standing := false
var airborne := false
var contact_time := 0.0
var throw_direction := 0.0
var facing := 1.0
var wind := 0.0
var clock := 0.0
var scarf_phase := 0.0
var scarf_wind := 0.0
var climb := 0.0
var climb_target := 0.0
var landing := 0.0
var takeoff := 0.0
var boost_glow := 0.0
var boosted := false
var base_light := Color.WHITE
var idle_detail := true
var gesture := Gesture.NONE
var gesture_time := 0.0
var holiday_mail := false
var carrying_mail := false:
	set(value):
		carrying_mail = value
		mail_badge.visible = value
		if value:
			_position_mail_badge()
			mail_badge.queue_redraw()
var skin_id := SKINS.CLASSIC:
	set(value):
		if skin_id == value:
			return
		skin_id = value
		if is_node_ready():
			_apply_skin()


func _ready() -> void:
	# Scaling from the sole keeps the contact point in place during the bounce.
	add_child(pivot)
	pivot.add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	motion_material.shader = MOTION
	sprite.material = motion_material
	_apply_skin()
	add_child(mail_badge)
	mail_badge.draw.connect(_draw_mail_badge)
	mail_badge.visible = carrying_mail
	GameState.graphics_changed.connect(_refresh_graphics)
	GameState.biome_changed.connect(_refresh_light)
	_refresh_graphics()
	_apply_pose()


func _apply_skin() -> void:
	active_pose = -1
	rounded_frames = SKINS.pose_frames(skin_id)
	if uses_rounded_model():
		var idle := rounded_frames[Pose.IDLE]
		var skin: Dictionary = SKINS.CATALOG[skin_id]
		pivot.position = ROUND_FEET
		sprite.scale = Vector2.ONE * (ROUND_SIZE / idle.get_height())
		sprite.position.y = (idle.get_height() * 0.5 - ROUND_FOOT_LINE) * sprite.scale.y
		release_hand = skin.get("release_hand", ROUND_HAND)
		motion_material.set_shader_parameter("eyes", skin.get("idle_eyes", ROUND_EYES))
		motion_material.set_shader_parameter("paw_zone", skin.get("idle_paw", ROUND_PAWS))
		motion_material.set_shader_parameter("scarf_flow", Vector3.ZERO)
	else:
		var portrait := SKINS.portrait(skin_id)
		sprite.texture = portrait
		pivot.position = FEET_PIVOT
		sprite.scale = Vector2.ONE * (ART_SIZE / portrait.get_height())
		sprite.position.y = -ART_SIZE * 0.49
		release_hand = ROUND_HAND
		motion_material.set_shader_parameter("eyes", WINTER_EYES if skin_id == "frost" else EYES)
		motion_material.set_shader_parameter("paw_zone", LEGACY_PAWS)
	_apply_pose()


func uses_rounded_model() -> bool:
	return not rounded_frames.is_empty()


func prepare_throw(look := 0.0) -> float:
	if not uses_rounded_model() or gesture == Gesture.HIT:
		return 0.0
	throw_direction = facing if is_zero_approx(look) else signf(look)
	play(Gesture.THROW_READY)
	return THROW_LEAD


func cancel_throw_preparation() -> void:
	if gesture == Gesture.THROW_READY:
		play(Gesture.NONE)


func release_point() -> Vector2:
	return pivot.to_global(Vector2(release_hand.x * visible_facing(), release_hand.y))


func visible_facing() -> float:
	if uses_rounded_model() and (gesture == Gesture.THROW_READY or gesture == Gesture.THROW) and not is_zero_approx(throw_direction):
		return throw_direction
	return facing


func set_flight(vertical_speed: float, lift_active: bool) -> void:
	climb_target = clampf(-vertical_speed, -1.0, 1.0)
	boosted = lift_active
	if absf(climb_target) > 0.17:
		airborne = true
	if not is_processing():
		climb = climb_target
		_apply_pose()


func land(fall_speed: float) -> void:
	landing = clampf(fall_speed / 800.0, 0.35, 1.0)
	takeoff = 0.0
	airborne = false
	contact_time = 0.05


func jump(strength: float) -> void:
	takeoff = clampf(strength / 1300.0, 0.45, 1.0)
	airborne = true


func play(action: Gesture) -> void:
	if gesture == Gesture.HIT:
		return
	gesture = action
	gesture_time = 0.0
	if action != Gesture.THROW_READY and action != Gesture.THROW:
		throw_direction = 0.0
	if is_node_ready():
		_apply_pose()


func _process(delta: float) -> void:
	clock += delta
	scarf_wind = move_toward(scarf_wind, minf(absf(wind) / 620.0, 1.0), delta * 4.0)
	scarf_phase = fposmod(scarf_phase + delta * (7.0 + scarf_wind * 3.0), TAU)
	climb = move_toward(climb, climb_target, delta * 8.0)
	landing = move_toward(landing, 0.0, delta * 7.0)
	contact_time = maxf(0.0, contact_time - delta)
	if landing < 0.34:
		takeoff = move_toward(takeoff, 0.0, delta * 3.9)
	var glow_target := 1.0 if boosted else 0.0
	if boost_glow != glow_target:
		boost_glow = move_toward(boost_glow, glow_target, delta * 8.0)
		_apply_light()
	if gesture != Gesture.NONE:
		gesture_time += delta
		if gesture_time >= GESTURE_TIMES[gesture]:
			gesture = Gesture.NONE
			throw_direction = 0.0
	_apply_pose()


func _apply_pose() -> void:
	var rise := maxf(climb, 0.0)
	var fall := maxf(-climb, 0.0)
	var pulse := _gesture_pulse()
	var side := visible_facing()
	var rounded := uses_rounded_model()
	var squash := landing * (0.105 if rounded else 0.26)
	var stretch := (rise * 0.05 + takeoff * (0.11 if rounded else 0.19)) * (1.0 - landing) + fall * 0.035
	var tilt := clampf(wind * 0.00006, -0.035, 0.035) - side * rise * 0.045
	match gesture:
		Gesture.THROW:
			tilt += side * pulse * 0.20
		Gesture.PICKUP:
			tilt -= side * pulse * 0.10
		Gesture.DELIVER:
			tilt += side * pulse * 0.12
		Gesture.BOOST, Gesture.PORTAL:
			stretch += pulse * 0.14
			tilt -= side * pulse * 0.13
		Gesture.HIT:
			squash += pulse * 0.11
			tilt += side * pulse * 0.14
	pivot.scale = Vector2(1.0 + squash * 0.65 - stretch * 0.53, 1.0 + stretch - squash)
	pivot.rotation = tilt
	sprite.flip_h = side < 0.0
	sprite.position.x = 0.0 if rounded else -7.0 * facing
	if rounded:
		_apply_rounded_animation(pulse)
	else:
		_apply_limb_motion(rise, fall, pulse)
	if carrying_mail:
		_position_mail_badge()


func _apply_rounded_animation(pulse: float) -> void:
	var pose := _choose_rounded_pose()
	if active_pose != pose:
		active_pose = pose
		sprite.texture = rounded_frames[pose]
	var paw := Vector2.ZERO
	var blink := 0.0
	if pose == Pose.IDLE:
		blink = _ambient_blink()
		if idle_detail and is_processing():
			pivot.scale.y += sin(clock * 2.8) * 0.014
		if gesture == Gesture.WAVE:
			paw = Vector2(sin(gesture_time * 26.0) * 0.025, -0.056) * pulse
	elif pose == Pose.LAND:
		pivot.rotation = 0.0
	motion_material.set_shader_parameter("limbs", Vector4(paw.x, paw.y, 0.0, 0.0))
	motion_material.set_shader_parameter("upper_body", Vector4(0.0, 0.0, 0.0, blink))


func _choose_rounded_pose() -> Pose:
	if gesture == Gesture.THROW_READY:
		return Pose.THROW_READY
	if gesture == Gesture.THROW and gesture_time < 0.16:
		return Pose.THROW_RELEASE
	if contact_time > 0.0:
		return Pose.LAND
	if preview_standing or not airborne:
		return Pose.IDLE
	return Pose.RISE if boosted or climb_target > 0.22 else Pose.GLIDE


func _apply_limb_motion(rise: float, fall: float, pulse: float) -> void:
	var drift := sin(clock * 5.0) if idle_detail else 0.0
	var paw := Vector2(-0.013 * fall, 0.038 * fall + drift * 0.008 - rise * 0.026)
	var front_foot := 0.020 * fall - takeoff * 0.039 - landing * 0.014
	var rear_foot := takeoff * 0.031 - 0.019 * fall - landing * 0.012
	var head := (0.014 if idle_detail else 0.0) * sin(clock * 2.8) - rise * 0.015 + landing * 0.034
	var ear := drift * 0.012 + takeoff * 0.037 - fall * 0.027 + landing * 0.040
	var bag := drift * 0.012 + rise * 0.013 - fall * 0.017
	var tail := rise * 0.050 - fall * 0.064 + landing * 0.031
	var ripple := (0.013 + 0.024 * scarf_wind) if idle_detail else 0.0
	var blink := _ambient_blink()

	match gesture:
		Gesture.THROW:
			paw += Vector2(0.069, -0.045) * pulse
			bag -= pulse * 0.025
			tail -= pulse * 0.041
		Gesture.PICKUP:
			paw += Vector2(0.027, 0.109) * pulse
			head += pulse * 0.040
		Gesture.DELIVER:
			paw += Vector2(0.058, 0.039) * pulse
			bag += pulse * 0.033
		Gesture.BOOST:
			paw += Vector2(0.010, -0.095) * pulse
			tail += pulse * 0.078
			front_foot += pulse * 0.058
		Gesture.PORTAL:
			paw += Vector2(-0.073, 0.020) * pulse
			front_foot -= pulse * 0.065
			rear_foot -= pulse * 0.051
			tail -= pulse * 0.055
		Gesture.HIT:
			paw += Vector2(-0.076, -0.057) * pulse
			ear += pulse * 0.060
			blink = maxf(blink, pulse)
		Gesture.WAVE:
			paw += Vector2(0.021 * sin(gesture_time * 28.0), -0.088) * pulse
			ear += pulse * 0.025

	motion_material.set_shader_parameter("limbs", Vector4(paw.x, paw.y, front_foot, rear_foot))
	motion_material.set_shader_parameter("upper_body", Vector4(head, ear, bag, blink))
	motion_material.set_shader_parameter("scarf_flow", Vector3(tail, ripple, scarf_phase))


func _ambient_blink() -> float:
	var phase := fposmod(clock + 1.15, 4.1)
	return 1.0 - smoothstep(0.018, 0.103, absf(phase - 3.15)) if idle_detail else 0.0


func _gesture_pulse() -> float:
	if gesture == Gesture.NONE:
		return 0.0
	var phase := gesture_time / GESTURE_TIMES[gesture]
	return smoothstep(0.0, 0.21, phase) * (1.0 - smoothstep(0.43, 1.0, phase))


func _refresh_graphics() -> void:
	idle_detail = int(GameState.settings["quality"]) < 2
	_refresh_light()


func _refresh_light() -> void:
	var tint: Color = World.WORLDS[GameState.biome_index]["light"]
	base_light = Color.WHITE.lerp(tint, 0.24) if GameState.settings["cinematic_light"] else Color.WHITE
	_apply_light()


func _apply_light() -> void:
	sprite.self_modulate = base_light.lerp(Color("#ffe8a6"), boost_glow * 0.52)


func _position_mail_badge() -> void:
	mail_badge.position = Vector2(-visible_facing() * 38.0, -37.0 + sin(clock * 5.5) * 2.0)


func _draw_mail_badge() -> void:
	mail_badge.draw_circle(Vector2.ZERO, 16.0, Color("#8f3548f2") if holiday_mail else Color("#24364ae8"), true, -1.0, true)
	mail_badge.draw_circle(Vector2.ZERO, 15.0, Color("#ffd996ba"), false, 1.8, true)
	var paper := SOFT.rounded([Vector2(-10, -6), Vector2(10, -6), Vector2(10, 7), Vector2(-10, 7)], 3.0)
	SOFT.fill(mail_badge, paper, Color("#ffe4a3"))
	mail_badge.draw_polyline(PackedVector2Array([Vector2(-7, -3), Vector2(0, 2), Vector2(7, -3)]),
		Color("#815941"), 1.7, true)
	if holiday_mail:
		mail_badge.draw_circle(Vector2(0, 2), 3.2, Color("#c04954"), true, -1.0, true)
		mail_badge.draw_line(Vector2(0, 0), Vector2(0, 4), Color("#ffe0a2"), 1.0, true)
