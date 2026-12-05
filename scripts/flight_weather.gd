extends Node2D

signal notice(message: String)

const World := preload("res://scripts/world_style.gd")
const Light := preload("res://scripts/paper_light.gd")
const WARNING_SECONDS := 2.4
const MAX_MOTES := 43

enum Phase { CALM, WARNING, ACTIVE }

# The surface weights are moving, fragile, spring and slippery respectively.
const PROFILES: Array[Dictionary] = [
	{"name": "Порывы над крышами", "effect": "Сносит в сторону", "tint": Color("#ffe4bb"),
		"drift": Vector2(36, 22), "wind": 64.0, "gravity": 1.0, "haze": 0.12,
		"calm": Vector4(0.23, 0.12, 0.14, 0.0), "event": Vector4(0.36, 0.15, 0.14, 0.0)},
	{"name": "Облако пыльцы", "effect": "Видимость ниже", "tint": Color("#dded9e"),
		"drift": Vector2(15, -29), "wind": 0.0, "gravity": 1.0, "haze": 0.38,
		"calm": Vector4(0.17, 0.12, 0.22, 0.0), "event": Vector4(0.17, 0.14, 0.34, 0.0)},
	{"name": "Песчаная буря", "effect": "Прыжки ниже", "tint": Color("#f3b582"),
		"drift": Vector2(58, 18), "wind": 0.0, "gravity": 1.06, "haze": 0.32,
		"calm": Vector4(0.13, 0.24, 0.12, 0.0), "event": Vector4(0.13, 0.40, 0.12, 0.0)},
	{"name": "Морской шквал", "effect": "Настилы скользят", "tint": Color("#c1eee0"),
		"drift": Vector2(29, -42), "wind": 0.0, "gravity": 1.0, "haze": 0.24,
		"calm": Vector4(0.24, 0.12, 0.15, 0.21), "event": Vector4(0.30, 0.17, 0.15, 0.66)},
	{"name": "Метель", "effect": "Сносит вбок, больше льда", "tint": Color("#e1f4ff"),
		"drift": Vector2(16, 51), "wind": 78.0, "gravity": 1.0, "haze": 0.42,
		"calm": Vector4(0.14, 0.25, 0.11, 0.52), "event": Vector4(0.14, 0.42, 0.11, 0.83)},
	{"name": "Невесомость", "effect": "Дольше в воздухе", "tint": Color("#decfff"),
		"drift": Vector2(-51, 42), "wind": 0.0, "gravity": 0.80, "haze": 0.15,
		"calm": Vector4(0.27, 0.11, 0.14, 0.0), "event": Vector4(0.39, 0.11, 0.17, 0.0)},
	{"name": "Вихрь лепестков", "effect": "Ветер меняет сторону", "tint": Color("#ffbfd8"),
		"drift": Vector2(23, 36), "wind": 70.0, "gravity": 1.0, "haze": 0.23,
		"calm": Vector4(0.17, 0.18, 0.18, 0.0), "event": Vector4(0.18, 0.28, 0.21, 0.0)},
	{"name": "Звёздный снегопад", "effect": "Больше пружин", "tint": Color("#ffebbe"),
		"drift": Vector2(13, 43), "wind": 0.0, "gravity": 1.0, "haze": 0.16,
		"calm": Vector4(0.18, 0.13, 0.19, 0.0), "event": Vector4(0.18, 0.15, 0.36, 0.0)},
]

var random := RandomNumberGenerator.new()
var motes := PackedVector4Array()
var place := int(World.Place.CITY)
var profile: Dictionary = PROFILES[World.Place.CITY]
var phase := Phase.CALM
var remaining := 0.0
var intensity := 0.0
var clock := 0.0
var gust_direction := 1.0
var gust := 0.0
var gravity_scale := 1.0
var travel := Vector2.ZERO
var redraw_in := 0.0
var quality := 0


func _ready() -> void:
	random.randomize()
	for index in MAX_MOTES:
		motes.append(Vector4(random.randf(), random.randf(), random.randf(), random.randf()))
	GameState.graphics_changed.connect(_refresh_quality)
	_refresh_quality()


func enter_world(index: int) -> void:
	place = index
	profile = PROFILES[index]
	phase = Phase.CALM
	remaining = random.randf_range(11.0, 17.0)
	intensity = 0.0
	clock = 0.0
	gust = 0.0
	gravity_scale = 1.0
	travel = Vector2.ZERO
	queue_redraw()


func roof_weights() -> Vector4:
	return profile["event"] if phase != Phase.CALM else profile["calm"]


func slick_chance() -> float:
	var weights: Vector4 = profile["event"] if phase == Phase.ACTIVE else profile["calm"]
	return weights.w


func advance(delta: float, can_start: bool) -> bool:
	var previous := phase
	if can_start or phase != Phase.CALM:
		remaining -= delta
		if remaining <= 0.0:
			_next_phase()
	clock += delta
	var target := 1.0 if phase == Phase.ACTIVE else (0.25 if phase == Phase.WARNING else 0.0)
	intensity = move_toward(intensity, target, delta * 1.15)
	var pressure := smoothstep(0.25, 1.0, intensity)
	var variation := sin(clock * 2.1) if place == World.Place.GROVE else 0.82 + 0.18 * sin(clock * 3.2)
	gust = float(profile["wind"]) * gust_direction * variation * pressure
	gravity_scale = lerpf(1.0, float(profile["gravity"]), pressure)
	var drift: Vector2 = profile["drift"]
	var event_drift := Vector2(gust_direction * 195.0, 18.0) if place == World.Place.FROST else drift * 1.45
	if place in [World.Place.CITY, World.Place.GROVE]:
		event_drift.x = gust * 2.3
	travel += (drift + event_drift * intensity) * delta
	redraw_in -= delta
	if redraw_in <= 0.0:
		redraw_in += 1.0 / (24.0 if quality == 2 else 30.0)
		queue_redraw()
	return phase != previous


func _next_phase() -> void:
	match phase:
		Phase.CALM:
			phase = Phase.WARNING
			remaining = WARNING_SECONDS
			gust_direction = -1.0 if random.randf() < 0.5 else 1.0
			notice.emit("Скоро · %s" % profile["name"])
		Phase.WARNING:
			phase = Phase.ACTIVE
			remaining = random.randf_range(7.0, 9.0)
			notice.emit("%s · %s" % [profile["name"], profile["effect"]])
		Phase.ACTIVE:
			phase = Phase.CALM
			remaining = random.randf_range(16.0, 24.0)


func _refresh_quality() -> void:
	quality = int(GameState.settings["quality"])
	queue_redraw()


func _draw() -> void:
	var viewport := get_viewport_rect().size
	var tint: Color = profile["tint"]
	var daylight := GameState.is_light_theme()
	var ink: Color = World.WORLDS[place]["ink"]
	if intensity > 0.01:
		_draw_haze(viewport, tint)
	var count := [23, 16, 8][quality] as int
	count += roundi(float([20, 13, 7][quality]) * intensity)
	var area := viewport + Vector2(96, 96)
	for index in count:
		var seed := motes[index]
		var speed := 0.61 + seed.z * 0.81
		var angle := clock * (0.9 + seed.w) + seed.x * TAU
		var bob := Vector2(sin(angle) * 15.0, cos(angle) * 7.0)
		var position := (Vector2(seed.x, seed.y) * area + speed * travel + bob).posmodv(area) - Vector2(48, 48)
		var contrast := tint.lerp(ink, 0.56) if daylight and index % 3 == 0 else tint.lerp(Color.WHITE, seed.w * 0.42)
		var color := Color(contrast, (0.28 + seed.z * 0.44) * (0.82 + intensity * 0.18))
		_draw_mote(position, 2.2 + seed.z * (3.4 + intensity), angle, color)


func _draw_haze(viewport: Vector2, tint: Color) -> void:
	var extent := Vector2(viewport.x * 0.72, viewport.y * 1.26)
	var strength := float(profile["haze"]) * intensity
	for side in [-1.0, 1.0]:
		var center := Vector2(viewport.x * (0.5 + side * 0.52), viewport.y * (0.48 + 0.13 * sin(clock * 0.31 + side)))
		draw_texture_rect(Light.gradient(), Rect2(center - extent * 0.5, extent),
			false, Color(tint, strength))
	if place in [World.Place.FROST, World.Place.COPPER, World.Place.GREENHOUSE]:
		var band := Vector2(viewport.x * 0.70, viewport.y * 0.14)
		for side in [-1.0, 1.0]:
			var drift := 0.08 * sin(clock * 0.72 + side)
			var center := viewport * Vector2(0.5 + side * 0.37 + drift, 0.5 + side * 0.22)
			draw_texture_rect(Light.gradient(), Rect2(center - band * 0.5, band), false, Color(tint, strength * 0.54))


func _draw_mote(at: Vector2, radius: float, angle: float, color: Color) -> void:
	match place:
		World.Place.CITY:
			var wing := Vector2.from_angle(angle) * (radius * 1.35)
			var spine := wing.orthogonal() * 0.52
			draw_colored_polygon(PackedVector2Array([at - wing, at - spine, at + wing * 1.5, at + spine]), color)
		World.Place.GREENHOUSE:
			draw_circle(at, radius * 1.35, Color(color, color.a * 0.20), true, -1.0, true)
			draw_circle(at, radius * 0.49, color, true, -1.0, true)
		World.Place.COPPER:
			draw_line(at, at + Vector2(radius * (1.3 + intensity * 2.6), radius * 0.32), color, 1.4, true)
		World.Place.BEACH:
			draw_arc(at, radius, 0.4, 5.55, 10, color, 1.3, true)
			draw_circle(at - Vector2(radius * 0.32, radius * 0.55), 0.8, color, true, -1.0, true)
		World.Place.FROST:
			draw_circle(at, radius * 0.74, color, true, -1.0, true)
			if intensity > 0.16:
				var streak := Vector2(-gust_direction * radius * (2.0 + intensity * 5.2), -radius * 1.65)
				draw_line(at, at + streak, Color(color, color.a * intensity * 0.68), 1.75, true)
			elif radius > 4.0 and quality < 2:
				var ray := Vector2(radius, 0).rotated(angle)
				draw_line(at - ray, at + ray, color, 1.0, true)
				draw_line(at - ray.orthogonal(), at + ray.orthogonal(), color, 1.0, true)
		World.Place.OBSERVATORY:
			var tail := Vector2(radius * (1.5 + intensity * 3.0), -radius)
			draw_line(at, at + tail, Color(color, color.a * 0.67), 1.4, true)
			draw_circle(at, radius * 0.52, color, true, -1.0, true)
		World.Place.GROVE:
			var axis := Vector2.from_angle(angle) * (radius * 1.4)
			var bloom := axis.orthogonal() * 0.67
			draw_colored_polygon(PackedVector2Array([at - axis, at - bloom, at + axis * 1.3, at + bloom, at - axis * 0.52 + bloom * 0.7]), color)
		World.Place.HOLIDAY:
			if radius < 4.3:
				draw_circle(at, radius * 0.65, Color("#eef7ff", color.a), true, -1.0, true)
			else:
				var ray := Vector2.from_angle(angle) * radius
				draw_line(at - ray, at + ray, color, 1.5, true)
				draw_line(at - ray.orthogonal(), at + ray.orthogonal(), color, 1.5, true)
