class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const INK := Color("#4c485b")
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
	var scarf: Color = palette["scarf"]
	var coat: Color = palette["coat"]
	var boots: Color = palette["boots"]
	var face: Color = palette["face"]
	SOFT.fill(self, SOFT.rounded([Vector2(-13, 1), Vector2(-30, 2), Vector2(-46, 22 + tail),
		Vector2(-36, 27 + tail), Vector2(-19, 17), Vector2(-10, 14)], 11.0), scarf)
	var foot_swing := clampf(absf(wind) / 620.0, 0.0, 1.0) * sin(clock * 13.0) * 3.0
	SOFT.ellipse(self, Vector2(-14 - fall * 3.0, 28 - rise * 7.0 + foot_swing), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(14 + fall * 3.0, 28 - rise * 3.0 - foot_swing), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(1, 15), Vector2(24, 15), coat.darkened(0.13))
	SOFT.ellipse(self, Vector2(2, 12), Vector2(22, 14), coat)
	SOFT.ellipse(self, Vector2(11, 18), Vector2(10, 8), Color("#eacba8"))
	draw_line(Vector2(5, 16), Vector2(11, 20), Color("#bf967c"), 1.4, true)
	draw_line(Vector2(11, 20), Vector2(17, 15), Color("#bf967c"), 1.4, true)
	var nod := Vector2(clampf(wind / 230.0, -2.7, 2.7), landing * 4.0 - rise * 2.0 + fall * 3.0)
	draw_set_transform(origin + nod, 0.0, silhouette)
	SOFT.ellipse(self, Vector2(3, -18), Vector2(33, 29), face.darkened(0.16))
	SOFT.ellipse(self, Vector2(5, -21), Vector2(32, 27), face)
	SOFT.ellipse(self, Vector2(-7, -39), Vector2(13, 5), Color("#fff9eb"))
	SOFT.ellipse(self, Vector2(8, 2), Vector2(24, 6), scarf)
	var antenna := Vector2(-16 + clampf(-wind * facing * 0.011, -7.0, 7.0)
		+ sin(clock * 8.0) * 1.9, -55 + landing * 3.5)
	draw_line(Vector2(-11, -44), antenna, Color("#967765"), 2.6, true)
	draw_circle(antenna, 4.5, Color("#f0c879"), true, -1.0, true)
	var blink := 1.0 - 0.86 * maxf(0.0, 1.0 - absf(fposmod(clock + 0.75, 4.8) - 3.9) * 11.0)
	if gesture == Gesture.HIT:
		blink = lerpf(blink, 0.23, pulse)
	var gaze := Vector2(0, climb * -1.7)
	var eye_height := 3.6 * blink * (1.0 + fall * 0.18 - boost_glow * 0.19)
	for x in [9.0, 23.0]:
		SOFT.ellipse(self, Vector2(x, -21) + gaze, Vector2(2.6, eye_height), INK)
	SOFT.ellipse(self, Vector2(27, -13), Vector2(4, 2.2), Color("#ecb4a1"))
	if fall > 0.76 or gesture == Gesture.HIT:
		SOFT.ellipse(self, Vector2(16, -13), Vector2(3.0, 3.5), INK)
	else:
		draw_arc(Vector2(16, -14), 3.9, 0.18, 2.65, 12, INK, 1.55, true)
	_draw_accessory(face)
	draw_set_transform(origin, 0.0, silhouette)
	_draw_hand(pulse, coat, face)
	draw_set_transform(Vector2.ZERO)
	if carrying_mail:
		_draw_mail_badge()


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


func _draw_hand(pulse: float, coat: Color, face: Color) -> void:
	var hand := Vector2(19, 17)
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
	draw_line(Vector2(12, 14), hand, coat.darkened(0.12), 6.4, true)
	SOFT.ellipse(self, hand, Vector2(4.6, 4.0), face.darkened(0.04))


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
