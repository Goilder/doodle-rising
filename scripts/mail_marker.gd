extends Area2D

const SOFT := preload("res://scripts/soft_shape.gd")
const World := preload("res://scripts/world_style.gd")
const INK := Color("#354758")

var is_box := false
var biome := 0
var festive := false
var accepting := false:
	set(value):
		accepting = value
		queue_redraw()
var age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = 2
	var hit := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0 if is_box else 20.0
	hit.shape = shape
	add_child(hit)


func _process(delta: float) -> void:
	if not is_box:
		age += delta
		queue_redraw()


func _draw() -> void:
	if is_box:
		_draw_box()
	else:
		_draw_letter()


func _draw_letter() -> void:
	var center := Vector2(0, sin(age * 3.4) * 3.4)
	var palette: Dictionary = World.WORLDS[biome]
	var paper: Color = palette["light"]
	var seal: Color = palette["accent"]
	if festive:
		paper = Color("#fff0c2")
		seal = Color("#bc4054")
	draw_circle(center, 26.0, Color(paper, 0.20), true, -1.0, true)
	var shadow := Rect2(center + Vector2(-14, -8), Vector2(28, 20))
	_card(shadow, seal.darkened(0.23), 5.0)
	_card(Rect2(center + Vector2(-14, -10), Vector2(28, 20)), paper, 5.0)
	var flap := PackedVector2Array([center + Vector2(-10, -6), center + Vector2(0, 2), center + Vector2(10, -6)])
	draw_polyline(flap, seal.darkened(0.20), 1.6, true)
	draw_circle(center + Vector2(0, 2), 3.3, seal.darkened(0.20), true, -1.0, true)
	if festive:
		draw_circle(center + Vector2(0, 2), 5.3, seal, true, -1.0, true)
		_spark(center + Vector2(0, 2), 3.1, Color("#ffe4a0"))
		_spark(center + Vector2(-20, -14), 3.4, paper)
		_spark(center + Vector2(19, 9), 2.8, paper)


func _draw_box() -> void:
	var palette: Dictionary = World.WORLDS[biome]
	var accent: Color = palette["accent"]
	var light: Color = palette["light"]
	if festive:
		accent = Color("#b54a55")
		light = Color("#ffde97")
	var shell := accent.darkened(0.25) if accepting else accent.lerp(INK, 0.48)
	if accepting:
		draw_circle(Vector2.ZERO, 29.0, Color(light, 0.25), true, -1.0, true)
	_card(Rect2(Vector2(-16, -16), Vector2(32, 38)), shell.darkened(0.22), 9.0)
	_card(Rect2(Vector2(-16, -19), Vector2(32, 38)), shell, 9.0)
	_card(Rect2(Vector2(-10, -10), Vector2(20, 6)), INK, 3.0)
	_card(Rect2(Vector2(-6, 3), Vector2(12, 8)), light, 2.0)
	draw_line(Vector2(-3, 5), Vector2(0, 8), shell, 1.1, true)
	draw_line(Vector2(0, 8), Vector2(3, 5), shell, 1.1, true)
	if festive:
		_card(Rect2(-18, -24, 36, 8), Color("#e9f4f2"), 4.0)
		_spark(Vector2(0, 7), 5.5, light)
		draw_line(Vector2(-12, -14), Vector2(-12, 14), light, 1.6, true)
		draw_line(Vector2(12, -14), Vector2(12, 14), light, 1.6, true)
	else:
		_draw_world_roof(light)


func _spark(at: Vector2, radius: float, color: Color) -> void:
	draw_line(at - Vector2(radius, 0), at + Vector2(radius, 0), color, 1.3, true)
	draw_line(at - Vector2(0, radius), at + Vector2(0, radius), color, 1.3, true)


func _draw_world_roof(tint: Color) -> void:
	match biome:
		World.Place.GREENHOUSE, World.Place.GROVE:
			for offset in [-1.0, 1.0]:
				SOFT.ellipse(self, Vector2(offset * 9.0, -20.0), Vector2(7.0, 4.0), tint)
		World.Place.BEACH:
			for offset in [-10.0, 0.0, 10.0]:
				draw_circle(Vector2(offset, -19.0), 6.5, tint, true, -1.0, true)
			draw_arc(Vector2(0, -18), 13.0, PI, TAU, 16, tint, 2.0, true)
		World.Place.FROST:
			_card(Rect2(-18, -23, 36, 8), tint, 4.0)
			for offset in [-11.0, 6.0]:
				draw_line(Vector2(offset, -16), Vector2(offset + 2.0, -12), tint, 2.2, true)
		World.Place.OBSERVATORY:
			draw_arc(Vector2(0, -17), 10.0, PI, TAU, 18, tint, 2.0, true)
			draw_circle(Vector2(0, -27), 2.6, tint, true, -1.0, true)
		World.Place.COPPER:
			draw_line(Vector2(-17, -19), Vector2(17, -19), tint, 2.5, true)
			for offset in [-12.0, 12.0]:
				draw_circle(Vector2(offset, -16), 2.0, tint, true, -1.0, true)


func _card(bounds: Rect2, tint: Color, radius: float) -> void:
	var corners: Array[Vector2] = [bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)]
	SOFT.fill(self, SOFT.rounded(corners, radius), tint)
