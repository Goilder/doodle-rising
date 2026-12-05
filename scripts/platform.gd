class_name RoofPlatform
extends StaticBody2D

signal platform_broken(platform: RoofPlatform)

enum Kind { NORMAL, MOVING, BREAKABLE, SPRING }

const SOFT := preload("res://scripts/soft_shape.gd")
const LIGHT := preload("res://scripts/paper_light.gd")
const World := preload("res://scripts/world_style.gd")
const HALF_WIDTH := 98.0
const OUTER_EDGE := 350.0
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
var mail_route := -1
var unfolded := 0.0
var wants_open := false
var slick_roll := 1.0
var slippery := false


func _ready() -> void:
	$CollisionShape2D.shape = $CollisionShape2D.shape.duplicate()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func place(at: Vector2, speed: float, start_phase: float, span: float = 1.0, alternate: bool = false) -> void:
	position = at
	home_x = at.x
	phase = start_phase
	# Оставляем место у шва экрана, чтобы перенос не перескакивал через коллизию крыши.
	var minimum_motion := 14.0 if kind == Kind.MOVING else 0.0
	var available_width := OUTER_EDGE - absf(home_x)
	width_ratio = minf(span, (available_width - minimum_motion) / HALF_WIDTH)
	side_route = alternate
	var collider := $CollisionShape2D.shape as RectangleShape2D
	collider.size.x = 2.0 * HALF_WIDTH * width_ratio
	motion_span = clampf(available_width - HALF_WIDTH * width_ratio, minimum_motion, MOTION_AMPLITUDE)
	if kind == Kind.MOVING:
		position.x += sin(phase) * motion_span
	motion_speed = speed
	break_time = -1.0
	spring_time = 0.0
	mail_route = -1
	unfolded = 0.0
	wants_open = false
	slick_roll = 1.0
	slippery = false
	active = true
	collision_layer = 1
	show()
	queue_redraw()


func reclaim() -> void:
	active = false
	collision_layer = 0
	hide()


func set_mail_step(route: int, open: bool) -> void:
	mail_route = route
	unfolded = 0.0
	set_mail_open(open)
	queue_redraw()


func set_mail_open(open: bool) -> void:
	wants_open = open
	collision_layer = 1 if active and open and unfolded >= 0.9 else 0


func set_slippery(enabled: bool) -> void:
	if slippery != enabled:
		slippery = enabled
		queue_redraw()


func advance(delta: float) -> void:
	if not active:
		return
	if mail_route >= 0:
		var target := 1.0 if wants_open else 0.0
		if unfolded != target:
			unfolded = move_toward(unfolded, target, delta * 6.0)
			if wants_open and unfolded >= 0.9:
				collision_layer = 1
			queue_redraw()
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
	if mail_route >= 0:
		return -980.0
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
	var base: Color = World.WORLDS[GameState.biome_index]["surface"]
	var tone := base.lerp(TOP_COLORS[kind], 0.42 if kind != Kind.NORMAL else 0.12)
	return tone.lightened(0.14) if side_route else tone


func _draw() -> void:
	var surface := top_color()
	var style: Dictionary = World.WORLDS[GameState.biome_index]
	var trim: Color = style["edge"]
	var side := trim.lerp(SIDE_COLORS[kind], 0.31)
	var half := HALF_WIDTH * width_ratio
	var depth := lerpf(12.0, 17.0, clampf(width_ratio, 0.0, 1.0))
	if mail_route >= 0:
		_draw_mail_step(half, surface, trim)
		return
	if active:
		surface = surface.lightened(0.10)
	if slippery:
		surface = surface.lerp(Color("#9edbee"), 0.54)
	var cinematic := bool(GameState.settings["cinematic_light"])
	var key: Color = style["light"]
	if cinematic:
		draw_texture_rect(LIGHT.gradient(), Rect2(-half * 1.22, -1.0, half * 2.28, 42.0),
			false, Color("#1b183c90"))
		surface = surface.lerp(key, 0.11)
		side = side.lerp(Color("#514967"), 0.12)
	var slope := 0.70
	var curve := 23.0
	if GameState.biome_index == World.Place.FROST:
		slope = 0.86
		curve = 7.0
	elif GameState.biome_index == World.Place.OBSERVATORY:
		slope = 0.93
		curve = 13.0
	var silhouette := SOFT.rounded([Vector2(-half, 0), Vector2(-half * slope, -depth),
		Vector2(half * slope, -depth), Vector2(half, 0),
		Vector2(half * 0.72, depth * 0.82), Vector2(-half * 0.78, depth * 0.82)], curve)
	var base := silhouette.duplicate()
	for index in base.size():
		base[index].y += 8.0
	SOFT.fill(self, base, side)
	if active:
		draw_colored_polygon(silhouette, surface)
		var contour := silhouette.duplicate()
		contour.append(contour[0])
		draw_polyline(contour, Color("#27324dbd"), 2.4, true)
	else:
		SOFT.fill(self, silhouette, surface)
	draw_line(Vector2(-half * 0.51, -depth + 3.0), Vector2(half * 0.45, -depth + 3.0),
		surface.lerp(key if cinematic else Color("#fff8ed"), 0.64 if cinematic else 0.47), 1.6, true)
	_draw_world_trim(half, trim.lerp(key, 0.28))
	var detail := side.darkened(0.13)
	match kind:
		Kind.NORMAL:
			if slippery:
				_draw_slick(half, Color("#f4fffe"), trim.darkened(0.24))
			elif side_route:
				draw_circle(Vector2.ZERO, 3.3, Color("#fff1cc"), true, -1.0, true)
		Kind.MOVING:
			_draw_chevrons(half, detail)
		Kind.BREAKABLE:
			_draw_fold(detail)
		Kind.SPRING:
			_draw_trampoline(half, depth, surface)


func _draw_mail_step(half: float, surface: Color, edge: Color) -> void:
	var amount := smoothstep(0.0, 1.0, unfolded)
	var width := lerpf(13.0, half, amount)
	var outline := SOFT.rounded([Vector2(-width, -10), Vector2(width, -10),
		Vector2(width, 10), Vector2(-width, 10)], 7.0)
	if unfolded <= 0.01:
		outline.append(outline[0])
		draw_polyline(outline, Color(surface, 0.63), 2.0, true)
	else:
		SOFT.fill(self, outline, surface.lerp(Color("#fff1cc"), 0.47).lerp(surface, 1.0 - amount))
		draw_line(Vector2(-width + 8, 7), Vector2(width - 8, 7), edge, 2.3, true)
	draw_polyline(PackedVector2Array([Vector2(-8, -5), Vector2(0, 1), Vector2(8, -5)]),
		Color(surface, 0.72) if unfolded <= 0.01 else edge.darkened(0.14), 2.0, true)


func _draw_world_trim(half: float, tint: Color) -> void:
	for side in [-1.0, 1.0]:
		var point := Vector2(side * half * 0.56, 4)
		match GameState.biome_index:
			World.Place.GREENHOUSE:
				draw_line(point + Vector2(-7, 3), point + Vector2(7, -4), tint, 2.2, true)
				draw_arc(point - Vector2(3, 0), 5, 3.0, 5.7, 10, tint, 1.6, true)
			World.Place.COPPER, World.Place.OBSERVATORY:
				for offset in [-5.0, 5.0]:
					draw_circle(point + Vector2(offset, 1), 2.35, tint, true, -1.0, true)
			World.Place.BEACH:
				draw_arc(point - Vector2(5, 2), 5.0, 0.32, 2.9, 10, tint, 2.0, true)
				draw_arc(point + Vector2(5, 2), 5.0, 3.48, 5.95, 10, tint, 2.0, true)
			World.Place.FROST:
				draw_line(point + Vector2(-7, 4), point + Vector2(1, -4), tint, 1.8, true)
				draw_line(point + Vector2(2, 4), point + Vector2(7, -1), tint, 1.6, true)
			World.Place.GROVE:
				SOFT.ellipse(self, point + Vector2(-4, -1), Vector2(3, 5), tint)
				SOFT.ellipse(self, point + Vector2(4, 2), Vector2(4, 2), tint)
			World.Place.HOLIDAY:
				draw_arc(point - Vector2(0, 2), 8.0, 0.15, 2.99, 12, tint.darkened(0.24), 1.4, true)
				draw_circle(point - Vector2(4, 0), 2.1, Color("#bb5b67"), true, -1.0, true)
				draw_circle(point + Vector2(4, 0), 2.1, Color("#f0c971"), true, -1.0, true)


func _draw_chevrons(half: float, pigment: Color) -> void:
	for direction in [-1, 1]:
		var middle := Vector2(half * 0.31 * direction, 0)
		draw_polyline(PackedVector2Array([middle + Vector2(-5 * direction, -4),
			middle + Vector2(4 * direction, 0), middle + Vector2(-5 * direction, 4)]), pigment, 2.0, true)


func _draw_fold(pigment: Color) -> void:
	var crease := PackedVector2Array([Vector2(-16, -9), Vector2(-8, -3), Vector2(-12, 1),
		Vector2(4, 3), Vector2(14, 9)])
	draw_polyline(crease, pigment, 1.65 if break_time < 0.0 else 2.8, true)
	draw_line(Vector2(-12, 1), Vector2(-22, 7), Color(pigment, 0.76), 1.45, true)


func _draw_slick(half: float, glint: Color, edge: Color) -> void:
	for index in 3:
		var start := Vector2(half * (index - 1) * 0.38, 4)
		var finish := start + Vector2(7, -9)
		draw_line(start + Vector2(0, 1.5), finish + Vector2(0, 1.5), Color(edge, 0.76), 2.4, true)
		draw_line(start, finish, glint, 2.0, true)


func _draw_trampoline(half: float, depth: float, surface: Color) -> void:
	var progress := 1.0 - spring_time / 0.24
	var flex := sin(progress * PI) * (1.0 - progress)
	var palette: Dictionary = World.WORLDS[GameState.biome_index]
	var material_color: Color = palette["accent"]
	var ring: Color = palette["light"]
	var membrane := material_color.lerp(Color("#b39ed6"), 0.44)
	var center := Vector2(0, -2.0 + flex * 4.0)
	SOFT.ellipse(self, center + Vector2(0, 2), Vector2(half * 0.78, depth * 0.70), surface.darkened(0.17))
	SOFT.ellipse(self, center, Vector2(half * 0.76, depth * 0.70), ring)
	SOFT.ellipse(self, center, Vector2(half * (0.65 + 0.04 * flex), depth * (0.50 - 0.07 * flex)), membrane)
	var shine := membrane.lerp(Color("#fff2fa"), 0.58)
	draw_polyline(PackedVector2Array([center + Vector2(-7, 1.5), center + Vector2(0, -3.2),
		center + Vector2(7, 1.5)]), shine, 1.6, true)
