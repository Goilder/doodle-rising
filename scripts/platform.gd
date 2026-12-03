class_name RoofPlatform
extends StaticBody2D

signal platform_broken(platform: RoofPlatform)

enum Kind { NORMAL, MOVING, BREAKABLE, SPRING }

const TILE_WIDTH := 128.0
const MOTION_AMPLITUDE := 80.0
const TOP_COLORS := [
	Color("#a4dfbb"), Color("#a0c9ee"), Color("#efab9d"), Color("#f9d091"),
]
const SIDE_COLORS := [
	Color("#487d78"), Color("#526e9e"), Color("#9b5965"), Color("#a97556"),
]

const INK := Color("#243147")
const LIGHT := Color("#fff3d4")

@export var kind: Kind = Kind.NORMAL
var home_x := 0.0
var phase := 0.0
var motion_speed := 1.0
var break_time := -1.0
var spring_time := 0.0
var width_ratio := 1.0
var side_route := false
var style := 0
var active := false


func _ready() -> void:
	$CollisionShape2D.shape = $CollisionShape2D.shape.duplicate()


func place(at: Vector2, speed: float, start_phase: float, span: float = 1.0, alternate: bool = false) -> void:
	position = at
	home_x = at.x
	phase = start_phase
	width_ratio = span
	side_route = alternate
	style = floori(start_phase * 10.0) % 3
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
				queue_redraw()
		Kind.SPRING:
			spring_time = 0.24
			queue_redraw()
			return -1600.0
	return -900.0


func top_color() -> Color:
	var tone: Color = TOP_COLORS[kind]
	return tone.lightened(0.14) if side_route else tone


func _draw() -> void:
	var half := TILE_WIDTH * width_ratio
	var surface := top_color()
	var side: Color = SIDE_COLORS[kind]
	# Передняя кромка совпадает с верхом CollisionShape2D на y = 0.
	var left := Vector2(-half, 0)
	var right := Vector2(half, 0)
	var back_left := Vector2(-half + 30.0, -24)
	var back_right := Vector2(half - 18.0, -24)
	var front := PackedVector2Array([left, right, right + Vector2(-13, 19),
		Vector2(half * 0.38, 27), Vector2(-half * 0.58, 24), left + Vector2(12, 14)])
	draw_colored_polygon(front, side)
	_outline(front)
	draw_colored_polygon(PackedVector2Array([Vector2(-half + 17, 8), Vector2(half - 16, 8),
		Vector2(half - 24, 16), Vector2(-half + 25, 15)]), side.darkened(0.27))

	var deck := PackedVector2Array([left, back_left, back_right, right])
	draw_colored_polygon(deck, surface)
	_outline(deck)
	draw_line(back_left + Vector2(4, 3), back_right + Vector2(-3, 3), LIGHT, 1.4, true)

	match kind:
		Kind.NORMAL:
			_draw_roof_details(half, side)
		Kind.MOVING:
			_draw_moving(half, side)
		Kind.BREAKABLE:
			_draw_cracks(half, side)
		Kind.SPRING:
			_draw_spring(half, side, surface)

	draw_line(left + Vector2(2, 0), right - Vector2(2, 0), LIGHT.lerp(surface, 0.28), 2.1, true)


func _outline(points: PackedVector2Array) -> void:
	var loop := points.duplicate()
	loop.append(loop[0])
	draw_polyline(loop, INK, 2.5, true)


func _draw_roof_details(half: float, side: Color) -> void:
	for index in range(-2, 3):
		var x := half * index * 0.22
		draw_line(Vector2(x - 5, 12), Vector2(x + 5, 12), LIGHT.darkened(0.18), 1.4, true)
	var offset := -half * 0.36 if style != 1 else half * 0.34
	match style:
		0:
			# Стеклянный фонарь на крыше.
			var window := PackedVector2Array([Vector2(offset - 23, -5), Vector2(offset - 14, -19),
				Vector2(offset + 17, -19), Vector2(offset + 25, -5)])
			draw_colored_polygon(window, Color("#d0f0d7"))
			_outline(window)
			draw_line(Vector2(offset + 1, -18), Vector2(offset + 1, -6), side, 1.2, true)
		1:
			# Низкая клумба.
			draw_rect(Rect2(offset - 22, -13, 44, 8), side)
			for index in range(-2, 3):
				draw_circle(Vector2(offset + index * 8, -14 - absi(index) % 2 * 4),
					4.0, Color("#e9e6a3"), true, -1.0, true)
		2:
			for index in 3:
				var x := offset + index * 14
				draw_line(Vector2(x, -5), Vector2(x + 12, -16), side, 2.6, true)
	if side_route:
		draw_circle(Vector2(half * 0.62, -10), 3.4, LIGHT, true, -1.0, true)


func _draw_moving(half: float, side: Color) -> void:
	draw_line(Vector2(-half * 0.65, -12), Vector2(half * 0.65, -12), side, 2.0, true)
	for direction in [-1, 1]:
		var center := Vector2(half * 0.47 * direction, -11)
		draw_polyline(PackedVector2Array([center + Vector2(-8 * direction, -6),
			center + Vector2(3 * direction, 0), center + Vector2(-8 * direction, 6)]),
			INK, 2.4, true)
		draw_circle(Vector2(half * 0.78 * direction, 10), 3.5, Color("#c8e8ff"), true, -1.0, true)
	draw_circle(Vector2(0, -12), 4, LIGHT, true, -1.0, true)


func _draw_cracks(half: float, side: Color) -> void:
	var stressed := break_time >= 0.0
	var crack := PackedVector2Array([Vector2(-18, -23), Vector2(-8, -15),
		Vector2(-15, -9), Vector2(2, -4), Vector2(8, 5), Vector2(2, 12), Vector2(13, 24)])
	draw_polyline(crack, INK if stressed else side, 3.2 if stressed else 2.2, true)
	draw_line(Vector2(-15, -9), Vector2(-half * 0.54, -5), side, 1.6, true)
	draw_line(Vector2(2, -4), Vector2(half * 0.44, -15), side, 1.6, true)
	if stressed:
		draw_line(Vector2(8, 5), Vector2(half * 0.52, 16), LIGHT, 2.0, true)


func _draw_spring(half: float, side: Color, surface: Color) -> void:
	var press := sin(spring_time / 0.24 * PI) * 6.0
	var coil := PackedVector2Array([Vector2(-18, 3 + press), Vector2(17, 6 + press),
		Vector2(-16, 10 + press * 0.5), Vector2(16, 14 + press * 0.5), Vector2(-14, 19)])
	draw_polyline(coil, INK, 4.0, true)
	draw_polyline(coil, LIGHT, 1.6, true)
	var pad := PackedVector2Array([Vector2(-half * 0.55, -4), Vector2(-half * 0.40, -19),
		Vector2(half * 0.41, -19), Vector2(half * 0.55, -4)])
	draw_colored_polygon(pad, surface.lightened(0.54))
	_outline(pad)
	draw_polyline(PackedVector2Array([Vector2(-10, -8), Vector2(0, -15), Vector2(10, -8)]),
		side, 2.5, true)
