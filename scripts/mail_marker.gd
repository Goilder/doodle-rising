extends Area2D

const SOFT := preload("res://scripts/soft_shape.gd")
const CREAM := Color("#fff1d2")
const WARM := Color("#bd6856")
const GREEN := Color("#407c77")
const INK := Color("#354758")

var is_box := false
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
	draw_circle(center, 26.0, Color("#ead29c22"), true, -1.0, true)
	var shadow := Rect2(center + Vector2(-14, -8), Vector2(28, 20))
	_card(shadow, Color("#ba876b"), 5.0)
	_card(Rect2(center + Vector2(-14, -10), Vector2(28, 20)), CREAM, 5.0)
	var flap := PackedVector2Array([center + Vector2(-10, -6), center + Vector2(0, 2), center + Vector2(10, -6)])
	draw_polyline(flap, WARM, 1.6, true)
	draw_circle(center + Vector2(0, 2), 3.3, WARM, true, -1.0, true)


func _draw_box() -> void:
	var shell := GREEN if accepting else Color("#718297")
	if accepting:
		draw_circle(Vector2.ZERO, 29.0, Color("#a9dac83d"), true, -1.0, true)
	_card(Rect2(Vector2(-16, -16), Vector2(32, 38)), shell.darkened(0.22), 9.0)
	_card(Rect2(Vector2(-16, -19), Vector2(32, 38)), shell, 9.0)
	_card(Rect2(Vector2(-10, -10), Vector2(20, 6)), INK, 3.0)
	_card(Rect2(Vector2(-6, 3), Vector2(12, 8)), CREAM, 2.0)
	draw_line(Vector2(-3, 5), Vector2(0, 8), shell, 1.1, true)
	draw_line(Vector2(0, 8), Vector2(3, 5), shell, 1.1, true)


func _card(bounds: Rect2, tint: Color, radius: float) -> void:
	var corners: Array[Vector2] = [bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)]
	SOFT.fill(self, SOFT.rounded(corners, radius), tint)
