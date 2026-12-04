class_name RoofPlatform
extends StaticBody2D

signal platform_broken(platform: RoofPlatform)

enum Kind { NORMAL, MOVING, BREAKABLE, SPRING }

const SOFT := preload("res://scripts/soft_shape.gd")
const LIGHT := preload("res://scripts/paper_light.gd")
const HALF_WIDTH := 98.0
const MOTION_AMPLITUDE := 54.0
const TOP_COLORS := [
	Color("#b2d8c6"), Color("#b5cce6"), Color("#e5bcb9"), Color("#edc2a5"),
]
const SIDE_COLORS := [
	Color("#83ad9d"), Color("#899fb9"), Color("#b9878b"), Color("#bf8f79"),
]

@export var kind: Kind = Kind.NORMAL
var home_x := 0.0
var phase := 0.0
var motion_speed := 1.0
var motion_span := MOTION_AMPLITUDE
var break_time := -1.0
var spring_time := 0.0
var width_ratio := 1.0
var side_route := false
var active := false


func _ready() -> void:
	$CollisionShape2D.shape = $CollisionShape2D.shape.duplicate()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func place(at: Vector2, speed: float, start_phase: float, span: float = 1.0, alternate: bool = false) -> void:
	position = at
	home_x = at.x
	phase = start_phase
	width_ratio = span
	side_route = alternate
	var collider := $CollisionShape2D.shape as RectangleShape2D
	collider.size.x = 2.0 * HALF_WIDTH * width_ratio
	motion_span = clampf(338.0 - absf(home_x) - HALF_WIDTH * width_ratio, 12.0, MOTION_AMPLITUDE)
	if kind == Kind.MOVING:
		position.x += sin(phase) * motion_span
	motion_speed = speed
	break_time = -1.0
	spring_time = 0.0
	active = true
	collision_layer = 1
	show()
	queue_redraw()


func reclaim() -> void:
	active = false
	collision_layer = 0
	hide()


func advance(delta: float) -> void:
	if not active:
		return
	match kind:
		Kind.MOVING:
			phase = fposmod(phase + PI * motion_speed * delta, TAU)
			position.x = home_x + sin(phase) * motion_span
		Kind.BREAKABLE:
			if break_time >= 0.0:
				break_time -= delta
				queue_redraw()
				if break_time <= 0.0:
					platform_broken.emit(self)
		Kind.SPRING:
			if spring_time > 0.0:
				spring_time = maxf(0.0, spring_time - delta)
				queue_redraw()


func contact() -> float:
	match kind:
		Kind.BREAKABLE:
			if break_time < 0.0:
				break_time = 0.25
		Kind.SPRING:
			spring_time = 0.24
			queue_redraw()
			return -1600.0
	return -900.0


func top_color() -> Color:
	var tone: Color = TOP_COLORS[kind]
	match GameState.biome_index:
		1:
			tone = [Color("#b9d8ca"), Color("#c4c5e0"), Color("#d9b7c8"), Color("#e8d19b")][kind]
		2:
			tone = [Color("#d2b58a"), Color("#b7c8d8"), Color("#d69589"), Color("#ebbd76")][kind]
	return tone.lightened(0.14) if side_route else tone


func _draw() -> void:
	var surface := top_color()
	var side: Color = SIDE_COLORS[kind]
	var half := HALF_WIDTH * width_ratio
	var depth := lerpf(12.0, 17.0, clampf(width_ratio, 0.0, 1.0))
	var cinematic := bool(GameState.settings["cinematic_light"])
	var key: Color = LIGHT.TINTS[GameState.biome_index]
	if cinematic:
		draw_texture_rect(LIGHT.gradient(), Rect2(-half * 1.22, -1.0, half * 2.28, 42.0),
			false, Color("#1b183c90"))
		surface = surface.lerp(key, 0.11)
		side = side.lerp(Color("#514967"), 0.12)
	var silhouette := SOFT.rounded([Vector2(-half, 0), Vector2(-half * 0.70, -depth),
		Vector2(half * 0.68, -depth), Vector2(half, 0),
		Vector2(half * 0.72, depth * 0.82), Vector2(-half * 0.78, depth * 0.82)], 23.0)
	var base := silhouette.duplicate()
	for index in base.size():
		base[index].y += 8.0
	SOFT.fill(self, base, side)
	SOFT.fill(self, silhouette, surface)
	draw_line(Vector2(-half * 0.51, -depth + 3.0), Vector2(half * 0.45, -depth + 3.0),
		surface.lerp(key if cinematic else Color("#fff8ed"), 0.64 if cinematic else 0.47), 1.6, true)
	var detail := side.darkened(0.13)
	match kind:
		Kind.NORMAL:
			if side_route:
				draw_circle(Vector2.ZERO, 3.3, Color("#fff1cc"), true, -1.0, true)
		Kind.MOVING:
			_draw_chevrons(half, detail)
		Kind.BREAKABLE:
			_draw_fold(detail)
		Kind.SPRING:
			_draw_trampoline(half, depth, surface)


func _draw_chevrons(half: float, pigment: Color) -> void:
	for direction in [-1, 1]:
		var middle := Vector2(half * 0.31 * direction, 0)
		draw_polyline(PackedVector2Array([middle + Vector2(-5 * direction, -4),
			middle + Vector2(4 * direction, 0), middle + Vector2(-5 * direction, 4)]), pigment, 2.0, true)


func _draw_fold(pigment: Color) -> void:
	var crease := PackedVector2Array([Vector2(-16, -9), Vector2(-8, -3), Vector2(-12, 1),
		Vector2(4, 3), Vector2(14, 9)])
	draw_polyline(crease, pigment, 1.65 if break_time < 0.0 else 2.8, true)


func _draw_trampoline(half: float, depth: float, surface: Color) -> void:
	var progress := 1.0 - spring_time / 0.24
	var flex := sin(progress * PI) * (1.0 - progress)
	var membrane := Color("#b39ed6")
	var center := Vector2(0, -2.0 + flex * 4.0)
	SOFT.ellipse(self, center + Vector2(0, 2), Vector2(half * 0.78, depth * 0.70), surface.darkened(0.17))
	SOFT.ellipse(self, center, Vector2(half * 0.76, depth * 0.70), Color("#f5d6be"))
	SOFT.ellipse(self, center, Vector2(half * (0.65 + 0.04 * flex), depth * (0.50 - 0.07 * flex)), membrane)
	var shine := membrane.lerp(Color("#fff2fa"), 0.58)
	draw_polyline(PackedVector2Array([center + Vector2(-7, 1.5), center + Vector2(0, -3.2),
		center + Vector2(7, 1.5)]), shine, 1.6, true)
