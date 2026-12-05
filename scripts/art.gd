class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const INK := Color("#362b2a")
const AMBER := Color("#ddaa63")
const CAP := Color("#2b3c4d")
const CAP_LIGHT := Color("#405264")
const SATCHEL := Color("#eed3a2")
const SATCHEL_SHADOW := Color("#af8059")
const SKINS := preload("res://scripts/courier_skins.gd")
const TOON := preload("res://shaders/toon_outline.gdshader")
const World := preload("res://scripts/world_style.gd")

enum Gesture { NONE, THROW, BOOST, PICKUP, DELIVER, PORTAL, HIT }

const GESTURE_TIMES: Array[float] = [0.0, 0.24, 0.48, 0.32, 0.40, 0.38, 0.30]

var facing := 1.0
var wind := 0.0
var clock := 0.0
var climb := 0.0
var climb_target := 0.0
var landing := 0.0
var takeoff := 0.0
var boost_glow := 0.0
var boosted := false
var gesture := Gesture.NONE
var gesture_time := 0.0
var carrying_mail := false:
	set(value):
		carrying_mail = value
		queue_redraw()
var skin_id := SKINS.CLASSIC:
	set(value):
		skin_id = value
		queue_redraw()


func _ready() -> void:
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	material = toon
	GameState.graphics_changed.connect(_refresh_light)
	GameState.biome_changed.connect(_refresh_light)
	_refresh_light()


func set_flight(vertical_speed: float, lift_active: bool) -> void:
	climb_target = clampf(-vertical_speed, -1.0, 1.0)
	boosted = lift_active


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
	queue_redraw()


func _process(delta: float) -> void:
	clock += delta
	climb = move_toward(climb, climb_target, delta * 8.0)
	landing = move_toward(landing, 0.0, delta * 6.0)
	takeoff = move_toward(takeoff, 0.0, delta * 4.2)
	if boost_glow != (1.0 if boosted else 0.0):
		boost_glow = move_toward(boost_glow, 1.0 if boosted else 0.0, delta * 8.0)
		self_modulate = Color.WHITE.lerp(Color("#ffe8a6"), boost_glow)
	if gesture != Gesture.NONE:
		gesture_time += delta
		if gesture_time >= GESTURE_TIMES[gesture]:
			gesture = Gesture.NONE
	queue_redraw()


func _refresh_light() -> void:
	var toon := material as ShaderMaterial
	var color: Color = World.WORLDS[GameState.biome_index]["light"]
	toon.set_shader_parameter("cinematic", bool(GameState.settings["cinematic_light"]))
	toon.set_shader_parameter("light_tint", Vector3(color.r, color.g, color.b))


func _draw() -> void:
	var rise := maxf(0.0, climb)
	var fall := maxf(0.0, -climb)
	var pulse := _gesture_pulse()
	var squash := landing * 0.21
	var stretch := takeoff * (1.0 - landing) * 0.15 + fall * 0.055
	if gesture == Gesture.BOOST:
		stretch += pulse * 0.12
	elif gesture == Gesture.PORTAL:
		stretch += pulse * 0.17
	elif gesture == Gesture.HIT:
		squash += pulse * 0.12
	var silhouette := Vector2(facing * (1.0 + squash * 0.68 - stretch * 0.56), 1.0 + stretch - squash)
	var origin := Vector2(0, (1.0 - silhouette.y) * 27.0)
	draw_set_transform(origin, 0.0, silhouette)
	var tail := clampf(wind * facing * 0.019 + sin(clock * 10.0) * 2.7 - fall * 14.0, -20.0, 18.0)
	tail += boost_glow * 12.0
	var palette: Dictionary = SKINS.CATALOG[skin_id]
	_draw_scarf_tail(palette["scarf"], tail)
	_draw_body(palette, rise, fall)
	var nod := Vector2(clampf(wind / 230.0, -2.7, 2.7), landing * 4.0 - rise * 2.0 + fall * 3.0)
	draw_set_transform(origin + nod, 0.0, silhouette)
	_draw_head(palette["face"], palette["scarf"], fall, pulse)
	draw_set_transform(origin, 0.0, silhouette)
	_draw_hand(pulse, palette["coat"], palette["face"], rise)
	draw_set_transform(Vector2.ZERO)
	if carrying_mail:
		_draw_mail_badge()


func _draw_scarf_tail(scarf: Color, lift: float) -> void:
	SOFT.fill(self, SOFT.rounded([Vector2(-13, -2), Vector2(-27, 4), Vector2(-49, 13 + lift * 0.58),
		Vector2(-44, 23 + lift * 0.58), Vector2(-25, 16), Vector2(-10, 7)], 7.0), scarf.darkened(0.19))
	SOFT.fill(self, SOFT.rounded([Vector2(-12, -6), Vector2(-34, -3), Vector2(-53, 5 + lift),
		Vector2(-47, 13 + lift), Vector2(-28, 8), Vector2(-10, 3)], 8.0), scarf)


func _draw_body(palette: Dictionary, rise: float, fall: float) -> void:
	var coat: Color = palette["coat"]
	var paws: Color = palette["boots"]
	var scuff := clampf(absf(wind) / 620.0, 0.0, 1.0) * sin(clock * 13.0) * 2.0
	var back_foot := Vector2(-17 - rise * 5.0, 27 - fall * 2.0 + scuff)
	var front_foot := Vector2(14 + rise * 8.0, 28 - rise * 9.0 - scuff)
	SOFT.ellipse(self, back_foot, Vector2(13, 7), paws.darkened(0.18))
	SOFT.ellipse(self, back_foot + Vector2(0, -2), Vector2(12, 6), paws)
	SOFT.ellipse(self, Vector2(1, 13), Vector2(24, 18), coat.darkened(0.18))
	SOFT.ellipse(self, Vector2(3, 10), Vector2(22, 16), coat)
	SOFT.ellipse(self, Vector2(11, 6), Vector2(11, 11), coat.lightened(0.08))
	SOFT.ellipse(self, front_foot, Vector2(12, 7), paws.darkened(0.16))
	SOFT.ellipse(self, front_foot + Vector2(0, -2), Vector2(12, 6), paws)
	SOFT.ellipse(self, front_foot + Vector2(4, 1), Vector2(4.5, 2.3), paws.darkened(0.21))
	draw_circle(Vector2(18, 8), 3.0, AMBER, true, -1.0, true)
	draw_circle(Vector2(19, 8), 1.15, Color("#f3d09a"), true, -1.0, true)
	_draw_satchel()


func _draw_satchel() -> void:
	draw_line(Vector2(13, -1), Vector2(-14, 18), SATCHEL_SHADOW, 7.2, true)
	draw_line(Vector2(13, -2), Vector2(-14, 17), SATCHEL, 4.8, true)
	SOFT.fill(self, SOFT.rounded([Vector2(-23, 12), Vector2(0, 15), Vector2(-1, 31), Vector2(-26, 28)], 5.0), SATCHEL_SHADOW)
	SOFT.fill(self, SOFT.rounded([Vector2(-23, 11), Vector2(0, 14), Vector2(-2, 28), Vector2(-25, 26)], 5.0), SATCHEL)
	SOFT.fill(self, SOFT.rounded([Vector2(-23, 11), Vector2(0, 14), Vector2(-12, 22)], 2.4), Color("#f7e1b8"))
	draw_circle(Vector2(-12, 21), 3.2, Color("#aa563e"), true, -1.0, true)
	draw_circle(Vector2(-12, 21), 1.5, Color("#ca7452"), true, -1.0, true)


func _draw_head(face: Color, scarf: Color, fall: float, pulse: float) -> void:
	var shade := face.darkened(0.17)
	var ear_tip := Vector2(-33, -14 + fall * -5.0 + sin(clock * 8.0) * 1.5)
	SOFT.ellipse(self, Vector2(-17, -25), Vector2(16, 8), shade)
	SOFT.fill(self, SOFT.rounded([Vector2(-17, -23), ear_tip + Vector2(-7, -3),
		ear_tip + Vector2(-8, 4), ear_tip + Vector2(4, 9), Vector2(-14, -11)], 7.0), shade)
	SOFT.fill(self, SOFT.rounded([Vector2(-15, -24), ear_tip + Vector2(-7, -4),
		ear_tip + Vector2(-6, 3), ear_tip + Vector2(5, 6), Vector2(-12, -11)], 7.0), face.lerp(shade, 0.42))
	SOFT.ellipse(self, Vector2(3, -17), Vector2(28, 24), shade)
	SOFT.ellipse(self, Vector2(6, -20), Vector2(27, 23), face)
	SOFT.ellipse(self, Vector2(2, -31), Vector2(16, 7), face.lightened(0.28))
	SOFT.ellipse(self, Vector2(21, -11), Vector2(14, 11), face.lightened(0.17))
	SOFT.ellipse(self, Vector2(9, -12), Vector2(8.5, 6.7), face.lerp(Color("#e38964"), 0.65))
	SOFT.ellipse(self, Vector2(7, 3), Vector2(24, 7), scarf.darkened(0.17))
	SOFT.ellipse(self, Vector2(7, 1), Vector2(23, 5), scarf)
	draw_arc(Vector2(4, -5), 10.0, 0.49, 2.12, 10, scarf.lightened(0.20), 1.3, true)
	if skin_id != "breeze" and skin_id != "frost":
		_draw_post_cap()
	_draw_expression(fall, pulse)
	_draw_accessory(face)


func _draw_post_cap() -> void:
	SOFT.fill(self, SOFT.rounded([Vector2(-24, -31), Vector2(-22, -43), Vector2(-9, -53),
		Vector2(7, -53), Vector2(17, -46), Vector2(20, -40), Vector2(7, -34), Vector2(-16, -29)], 9.0), CAP)
	SOFT.fill(self, SOFT.rounded([Vector2(-21, -41), Vector2(-8, -51), Vector2(7, -51),
		Vector2(15, -46), Vector2(-4, -46)], 7.0), CAP_LIGHT)
	SOFT.fill(self, SOFT.rounded([Vector2(-22, -34), Vector2(-5, -43), Vector2(17, -43),
		Vector2(25, -39), Vector2(25, -35), Vector2(7, -37), Vector2(-13, -30)], 6.0), CAP.darkened(0.25))
	draw_line(Vector2(-17, -36), Vector2(-3, -42), Color("#a57a55"), 2.0, true)
	draw_circle(Vector2(-13, -38), 4.2, AMBER, true, -1.0, true)
	draw_circle(Vector2(-13, -39), 2.3, Color("#f5cb83"), true, -1.0, true)


func _draw_expression(fall: float, pulse: float) -> void:
	var blink := 1.0 - 0.86 * maxf(0.0, 1.0 - absf(fposmod(clock + 0.75, 4.8) - 3.9) * 11.0)
	if gesture == Gesture.HIT:
		blink = lerpf(blink, 0.23, pulse)
	var gaze := Vector2(0, climb * -1.7)
	var eye_height := 3.6 * blink * (1.0 + fall * 0.18 - boost_glow * 0.19)
	SOFT.ellipse(self, Vector2(9, -23) + gaze, Vector2(2.7, eye_height), INK)
	SOFT.ellipse(self, Vector2(26, -25) + gaze, Vector2(2.3, eye_height * 0.92), INK)
	SOFT.ellipse(self, Vector2(29, -15), Vector2(3.9, 2.7), Color("#8e4d3e"))
	if fall > 0.76 or gesture == Gesture.HIT:
		SOFT.ellipse(self, Vector2(25, -8), Vector2(3.0, 3.3), INK)
	elif climb > 0.5:
		SOFT.fill(self, SOFT.rounded([Vector2(19, -12), Vector2(25, -10), Vector2(31, -13),
			Vector2(29, -7), Vector2(25, -3), Vector2(21, -6)], 3.9), INK)
		SOFT.ellipse(self, Vector2(25, -5.8), Vector2(2.4, 1.6), Color("#d38769"))
	else:
		draw_arc(Vector2(24, -11), 5.1, 0.12, 2.42, 12, INK, 1.65, true)
	var whisker := Color("#987256")
	draw_line(Vector2(8, -11), Vector2(-3, -13), whisker, 1.05, true)
	draw_line(Vector2(8, -9), Vector2(-2, -6), whisker, 1.05, true)


func _draw_mail_badge() -> void:
	var center := Vector2(-facing * 38.0, -37.0 + sin(clock * 5.5) * 2.0)
	draw_circle(center, 16.0, Color("#24364ae8"), true, -1.0, true)
	draw_circle(center, 15.0, Color("#ffd996ba"), false, 1.8, true)
	var paper := SOFT.rounded([center + Vector2(-10, -6), center + Vector2(10, -6),
		center + Vector2(10, 7), center + Vector2(-10, 7)], 3.0)
	SOFT.fill(self, paper, Color("#ffe4a3"))
	draw_polyline(PackedVector2Array([center + Vector2(-7, -3), center + Vector2(0, 2),
		center + Vector2(7, -3)]), Color("#815941"), 1.7, true)


func _gesture_pulse() -> float:
	if gesture == Gesture.NONE:
		return 0.0
	var phase := gesture_time / GESTURE_TIMES[gesture]
	return smoothstep(0.0, 0.21, phase) * (1.0 - smoothstep(0.43, 1.0, phase))


func _draw_hand(pulse: float, coat: Color, face: Color, rise: float) -> void:
	var hand := Vector2(26 + rise * 16.0, 10 - rise * 28.0)
	match gesture:
		Gesture.THROW:
			hand += Vector2(23, -29) * pulse
		Gesture.PICKUP:
			hand += Vector2(7, -15) * pulse
		Gesture.DELIVER:
			hand += Vector2(18, -9) * pulse
		Gesture.BOOST, Gesture.PORTAL:
			hand += Vector2(13, -17) * pulse
		Gesture.HIT:
			hand += Vector2(9, -22) * pulse
	draw_line(Vector2(16, 11), hand, coat.darkened(0.14), 9.0, true)
	draw_line(Vector2(16, 9), hand, coat, 6.5, true)
	SOFT.ellipse(self, hand, Vector2(6.6, 5.8), face.darkened(0.11))
	SOFT.ellipse(self, hand + Vector2(0, -1.0), Vector2(5.7, 4.7), face)
	draw_arc(hand + Vector2(1, -0.5), 3.2, 4.04, 5.46, 7, face.darkened(0.22), 0.9, true)


func _draw_accessory(face: Color) -> void:
	match skin_id:
		"moon":
			draw_circle(Vector2(-11, -32), 8.0, Color("#bd9fdd"), true, -1.0, true)
			draw_circle(Vector2(-7, -35), 6.5, face, true, -1.0, true)
		"garden":
			var flower := Vector2(-14, -33)
			for index in 5:
				var tip := flower + Vector2.from_angle(index * TAU / 5.0) * 5.0
				draw_circle(tip, 4.1, Color("#e3a2b9"), true, -1.0, true)
			draw_circle(flower, 3.2, Color("#ffe3a2"), true, -1.0, true)
		"pilot":
			var leather := Color("#80594f")
			draw_line(Vector2(-29, -29), Vector2(32, -32), leather, 4.0, true)
			for x in [5.0, 22.0]:
				SOFT.ellipse(self, Vector2(x, -32), Vector2(9, 6), leather)
				SOFT.ellipse(self, Vector2(x, -32), Vector2(6.6, 4), Color("#bfd9de"))
		"breeze":
			SOFT.ellipse(self, Vector2(-1, -38), Vector2(33, 6), Color("#dbad68"))
			SOFT.ellipse(self, Vector2(-8, -43), Vector2(18, 8), Color("#f0cc81"))
			draw_line(Vector2(-25, -40), Vector2(11, -40), Color("#488e86"), 3.2, true)
		"dew":
			SOFT.fill(self, SOFT.rounded([Vector2(-24, -23), Vector2(-27, -42), Vector2(-7, -39), Vector2(-7, -28)], 5.0), Color("#70b895"))
			draw_line(Vector2(-23, -38), Vector2(-10, -28), Color("#d3f0b0"), 1.7, true)
		"brass":
			draw_circle(Vector2(-16, -32), 8, Color("#b17b57"), true, -1.0, true)
			for index in 6:
				var rim := Vector2(-16, -32) + Vector2.from_angle(index * TAU / 6.0) * 8.0
				draw_circle(rim, 2.8, Color("#e8b477"), true, -1.0, true)
			draw_circle(Vector2(-16, -32), 3.1, Color("#ffe4a8"), true, -1.0, true)
		"frost":
			SOFT.ellipse(self, Vector2(-4, -39), Vector2(28, 12), Color("#899fd0"))
			SOFT.ellipse(self, Vector2(-25, -29), Vector2(7, 17), Color("#b7d4ee"))
			draw_line(Vector2(-19, -36), Vector2(18, -36), Color("#dceefd"), 5.0, true)
		"stargazer":
			var star := Vector2(-15, -33)
			for index in 4:
				var axis := Vector2.from_angle(index * TAU / 4.0)
				draw_line(star, star + axis * (10.0 if index % 2 == 1 else 7.0), Color("#f6d88c"), 2.6, true)
			draw_circle(star + Vector2(9, -8), 2.6, Color("#f6d88c"), true, -1.0, true)
		"lantern":
			draw_line(Vector2(-19, -36), Vector2(-23, -19), Color("#bf755e"), 2.0, true)
			SOFT.ellipse(self, Vector2(-23, -28), Vector2(6, 8), Color("#e99370"))
			draw_line(Vector2(-26, -28), Vector2(-20, -28), Color("#ffd487"), 2.2, true)
