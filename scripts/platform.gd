class_name RoofPlatform
extends StaticBody2D

signal platform_broken(platform: RoofPlatform)

enum Kind { NORMAL, MOVING, BREAKABLE, SPRING }

const TILE_WIDTH := 128.0
const MOTION_AMPLITUDE := 80.0
const TOP_COLORS := [
	Color("#9bd4bd"), Color("#a6c2e0"), Color("#e6aea7"), Color("#ebca91"),
]
const SIDE_COLORS := [
	Color("#689987"), Color("#778dac"), Color("#b77c7c"), Color("#bb946b"),
]

@export var kind: Kind = Kind.NORMAL
var home_x := 0.0
var phase := 0.0
var motion_speed := 1.0
var break_time := -1.0
var spring_time := 0.0
var width_ratio := 1.0
var side_route := false
var active := false


func _ready() -> void:
	$CollisionShape2D.shape = $CollisionShape2D.shape.duplicate()


func place(at: Vector2, speed: float, start_phase: float, span: float = 1.0, alternate: bool = false) -> void:
	position = at
	home_x = at.x
	phase = start_phase
	width_ratio = span
	side_route = alternate
	var collider := $CollisionShape2D.shape as RectangleShape2D
	collider.size.x = 2.0 * TILE_WIDTH * width_ratio
	if kind == Kind.MOVING:
		position.x += sin(phase) * MOTION_AMPLITUDE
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
			position.x = home_x + sin(phase) * MOTION_AMPLITUDE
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
	var half := TILE_WIDTH * width_ratio
	var depth := lerpf(23.0, 36.0, width_ratio)
	var drop := Vector2(0, lerpf(12.0, 19.0, width_ratio))
	var left := Vector2(-half, -3)
	var back_left := Vector2(-half * 0.57, -depth)
	var back_right := Vector2(half * 0.77, -depth * 0.67)
	var right := Vector2(half, 2)
	var front_right := Vector2(half * 0.53, depth * 0.78)
	var front_left := Vector2(-half * 0.73, depth * 0.42)
	var crown := _soft_corners([left, back_left, back_right, right, front_right, front_left])
	var body := crown.duplicate()
	for index in body.size():
		body[index] += drop
	draw_colored_polygon(body, side.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([left, front_left, front_right, right, right + drop, front_right + drop, front_left + drop, left + drop]), side)
	draw_colored_polygon(PackedVector2Array([front_right, right, right + drop, front_right + drop]), side.darkened(0.17))
	draw_colored_polygon(crown, surface)
	var inner := crown.duplicate()
	for index in inner.size():
		inner[index] = inner[index] * Vector2(0.94, 0.78) - Vector2(0, 2.0)
	draw_colored_polygon(inner, surface.lerp(Color("#fff2db"), 0.21))
	crown.append(crown[0])
	draw_polyline(crown, surface.darkened(0.28), 1.4, true)
	draw_polyline(PackedVector2Array([
		left.lerp(back_left, 0.27), back_left.lerp(left, 0.12),
		back_left.lerp(back_right, 0.10), back_right.lerp(back_left, 0.14)
	]), surface.lerp(Color("#fff7e4"), 0.74), 1.8, true)
	draw_line(front_left.lerp(front_right, 0.11) + drop * 0.58, front_right.lerp(front_left, 0.09) + drop * 0.58, side.lightened(0.18), 1.2, true)

	var detail := side.darkened(0.15)
	match kind:
		Kind.NORMAL:
			_draw_seam(half, surface.darkened(0.16))
		Kind.MOVING:
			_draw_chevrons(half, detail)
		Kind.BREAKABLE:
			_draw_fold(detail)
		Kind.SPRING:
			_draw_spring(detail, surface)


func _soft_corners(points: Array[Vector2]) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for index in points.size():
		var vertex := points[index]
		var before := points[posmod(index - 1, points.size())]
		var after := points[(index + 1) % points.size()]
		var a := vertex.move_toward(before, 12.0)
		var b := vertex.move_toward(after, 12.0)
		for step in 4:
			var t := step / 3.0
			outline.append(a.lerp(vertex, t).lerp(vertex.lerp(b, t), t))
	return outline


func _draw_seam(half: float, pigment: Color) -> void:
	draw_line(Vector2(-half * 0.57, 8), Vector2(half * 0.39, 13), pigment, 1.25, true)
	for x in [-0.39, -0.25, -0.11, 0.03, 0.17, 0.31]:
		var center := Vector2(half * x, 12)
		draw_line(center, center + Vector2(4, 0), pigment, 1.1, true)
	if side_route:
		draw_circle(Vector2(half * 0.53, 1), 5, Color("#fff2cd"), true, -1.0, true)


func _draw_chevrons(half: float, pigment: Color) -> void:
	for direction in [-1, 1]:
		var middle := Vector2(half * 0.35 * direction, 0)
		draw_polyline(PackedVector2Array([
			middle + Vector2(-6 * direction, -6), middle + Vector2(4 * direction, 0),
			middle + Vector2(-6 * direction, 6)
		]), pigment, 2.25, true)


func _draw_fold(pigment: Color) -> void:
	var crack := PackedVector2Array([
		Vector2(-21, -22), Vector2(-8, -9), Vector2(-15, 0),
		Vector2(4, 5), Vector2(19, 22)
	])
	draw_polyline(crack, pigment, 2.0 if break_time < 0.0 else 3.1, true)
	draw_line(Vector2(-15, 0), Vector2(-37, 6), pigment, 1.3, true)
	if break_time >= 0.0:
		draw_line(Vector2(4, 5), Vector2(37, 2), pigment, 1.55, true)


func _draw_spring(pigment: Color, surface: Color) -> void:
	var top_y := -32.0 + 13.0 * sin(spring_time / 0.24 * PI)
	draw_circle(Vector2(0, 3), 22, surface.darkened(0.10), true, -1.0, true)
	for index in 4:
		var y := lerpf(0.0, top_y, index / 3.0)
		draw_line(Vector2(-16 + (index % 2) * 5, y), Vector2(16 + (index % 2) * 5, y - 4), pigment, 3.0, true)
	var cap := PackedVector2Array([Vector2(-24, top_y - 4), Vector2(-6, top_y - 13), Vector2(26, top_y - 8), Vector2(9, top_y + 3)])
	draw_colored_polygon(cap, surface.lightened(0.53))
	draw_line(cap[0], cap[1], surface.lightened(0.76), 1.5, true)
