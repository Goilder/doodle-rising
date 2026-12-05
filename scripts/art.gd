class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const SKINS := preload("res://scripts/courier_skins.gd")
const World := preload("res://scripts/world_style.gd")

enum Gesture { NONE, THROW, BOOST, PICKUP, DELIVER, PORTAL, HIT }

const GESTURE_TIMES: Array[float] = [0.0, 0.24, 0.48, 0.32, 0.40, 0.38, 0.30]
const FEET_PIVOT := Vector2(0, 27)
const ART_SIZE := 97.0

var pivot := Node2D.new()
var sprite := Sprite2D.new()
var mail_badge := Node2D.new()
var facing := 1.0
var wind := 0.0
var clock := 0.0
var climb := 0.0
var climb_target := 0.0
var landing := 0.0
var takeoff := 0.0
var boost_glow := 0.0
var boosted := false
var base_light := Color.WHITE
var gesture := Gesture.NONE
var gesture_time := 0.0
var carrying_mail := false:
	set(value):
		carrying_mail = value
		mail_badge.visible = value
		if value:
			_position_mail_badge()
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
	pivot.position = FEET_PIVOT
	pivot.add_child(sprite)
	sprite.position = Vector2(-7.0, -ART_SIZE * 0.49)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_apply_skin()
	add_child(mail_badge)
	mail_badge.draw.connect(_draw_mail_badge)
	mail_badge.visible = carrying_mail
	GameState.graphics_changed.connect(_refresh_light)
	GameState.biome_changed.connect(_refresh_light)
	_refresh_light()
	_apply_pose()


func _apply_skin() -> void:
	sprite.texture = SKINS.portrait(skin_id)
	sprite.scale = Vector2.ONE * (ART_SIZE / sprite.texture.get_height())


func set_flight(vertical_speed: float, lift_active: bool) -> void:
	climb_target = clampf(-vertical_speed, -1.0, 1.0)
	boosted = lift_active
	if not is_processing():
		climb = climb_target
		_apply_pose()


func land(fall_speed: float) -> void:
	landing = clampf(fall_speed / 800.0, 0.35, 1.0)
	takeoff = 0.0


func jump(strength: float) -> void:
	takeoff = clampf(strength / 1300.0, 0.45, 1.0)


func play(action: Gesture) -> void:
	if gesture == Gesture.HIT:
		return
	gesture = action
	gesture_time = 0.0


func _process(delta: float) -> void:
	clock += delta
	climb = move_toward(climb, climb_target, delta * 8.0)
	landing = move_toward(landing, 0.0, delta * 7.0)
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
	_apply_pose()


func _apply_pose() -> void:
	var rise := maxf(climb, 0.0)
	var fall := maxf(-climb, 0.0)
	var pulse := _gesture_pulse()
	var squash := landing * 0.26
	var stretch := (rise * 0.05 + takeoff * 0.19) * (1.0 - landing) + fall * 0.035
	var tilt := clampf(wind * 0.00006, -0.035, 0.035) - facing * rise * 0.045
	match gesture:
		Gesture.THROW:
			tilt += facing * pulse * 0.20
		Gesture.PICKUP:
			tilt -= facing * pulse * 0.10
		Gesture.DELIVER:
			tilt += facing * pulse * 0.12
		Gesture.BOOST, Gesture.PORTAL:
			stretch += pulse * 0.14
			tilt -= facing * pulse * 0.13
		Gesture.HIT:
			squash += pulse * 0.11
			tilt += facing * pulse * 0.14
	pivot.scale = Vector2(1.0 + squash * 0.65 - stretch * 0.53, 1.0 + stretch - squash)
	pivot.rotation = tilt
	sprite.flip_h = facing < 0.0
	sprite.position.x = -7.0 * facing
	if carrying_mail:
		_position_mail_badge()


func _gesture_pulse() -> float:
	if gesture == Gesture.NONE:
		return 0.0
	var phase := gesture_time / GESTURE_TIMES[gesture]
	return smoothstep(0.0, 0.21, phase) * (1.0 - smoothstep(0.43, 1.0, phase))


func _refresh_light() -> void:
	var tint: Color = World.WORLDS[GameState.biome_index]["light"]
	base_light = Color.WHITE.lerp(tint, 0.24) if GameState.settings["cinematic_light"] else Color.WHITE
	_apply_light()


func _apply_light() -> void:
	sprite.self_modulate = base_light.lerp(Color("#ffe8a6"), boost_glow * 0.52)


func _position_mail_badge() -> void:
	mail_badge.position = Vector2(-facing * 38.0, -37.0 + sin(clock * 5.5) * 2.0)


func _draw_mail_badge() -> void:
	mail_badge.draw_circle(Vector2.ZERO, 16.0, Color("#24364ae8"), true, -1.0, true)
	mail_badge.draw_circle(Vector2.ZERO, 15.0, Color("#ffd996ba"), false, 1.8, true)
	var paper := SOFT.rounded([Vector2(-10, -6), Vector2(10, -6), Vector2(10, 7), Vector2(-10, 7)], 3.0)
	SOFT.fill(mail_badge, paper, Color("#ffe4a3"))
	mail_badge.draw_polyline(PackedVector2Array([Vector2(-7, -3), Vector2(0, 2), Vector2(7, -3)]),
		Color("#815941"), 1.7, true)
