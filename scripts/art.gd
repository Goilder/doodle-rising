class_name PaperArt
extends Node2D

const INK := Color("#19243b")
const CREAM := Color("#fff1d2")
const PEACH := Color("#ff9a79")
const MINT := Color("#abe5c9")

var facing := 1.0
var wind := 0.0
var lift := 0.0


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	_draw_scarf()
	_draw_suit()
	_draw_helmet()
	draw_set_transform(Vector2.ZERO)


func _draw_scarf() -> void:
	var tail := clampf(wind * facing * 0.017 + lift * 9.0, -15.0, 15.0)
	var tip := Vector2(-60, 6 + tail)
	_paper([Vector2(-16, -12), Vector2(-37, -8), tip, tip + Vector2(11, 4),
		tip + Vector2(3, 12), Vector2(-33, 10), Vector2(-17, 7)], PEACH)
	draw_line(tip + Vector2(11, 4), Vector2(-25, 0), Color("#c6575d"), 2.0, true)


func _draw_suit() -> void:
	var far_boot := -maxf(lift, 0.0) * 5.0
	_paper([Vector2(-20, 17), Vector2(-5, 19), Vector2(-5, 31 + far_boot),
		Vector2(-24, 31 + far_boot), Vector2(-25, 26 + far_boot)], Color("#425975"))
	_paper([Vector2(7, 16), Vector2(21, 17), Vector2(28, 27), Vector2(27, 31),
		Vector2(7, 31), Vector2(4, 25)], Color("#5d7591"))
	draw_line(Vector2(10, 28), Vector2(24, 28), MINT, 1.3, true)
	_paper([Vector2(-18, -5), Vector2(16, -6), Vector2(26, 6), Vector2(20, 23),
		Vector2(-16, 23), Vector2(-25, 11)], MINT)
	_paper([Vector2(-18, 3), Vector2(-10, 6), Vector2(-10, 22), Vector2(-19, 20)],
		Color("#65ad9d"), 0.0)
	_paper([Vector2(-8, 8), Vector2(14, 8), Vector2(13, 22), Vector2(-8, 22)], CREAM, 1.6)
	draw_polyline(PackedVector2Array([Vector2(-7, 9), Vector2(3, 16), Vector2(13, 9)]),
		Color("#ad7865"), 1.5, true)
	draw_circle(Vector2(3, 16), 2.4, PEACH, true, -1.0, true)


func _draw_helmet() -> void:
	draw_line(Vector2(-16, -45), Vector2(-21, -57), INK, 3.2, true)
	draw_circle(Vector2(-22, -59), 5.6, INK, true, -1.0, true)
	draw_circle(Vector2(-22, -59), 3.3, Color("#ffd084"), true, -1.0, true)
	_paper([Vector2(-39, -28), Vector2(-26, -48), Vector2(0, -56), Vector2(26, -49),
		Vector2(41, -33), Vector2(43, -13), Vector2(28, 2), Vector2(-21, 4),
		Vector2(-36, -7)], CREAM, 3.0)
	_paper([Vector2(-37, -28), Vector2(-25, -46), Vector2(-1, -54), Vector2(-11, -42),
		Vector2(-25, -27), Vector2(-22, 2), Vector2(-34, -8)], Color("#e0af9a"), 0.0)
	draw_line(Vector2(-9, -46), Vector2(6, -50), Color("#fffaf0"), 2.5, true)
	_paper([Vector2(-14, -30), Vector2(11, -39), Vector2(36, -34), Vector2(41, -20),
		Vector2(33, -10), Vector2(7, -6), Vector2(-11, -12)], Color("#293850"))
	_paper([Vector2(-11, -29), Vector2(11, -37), Vector2(35, -32),
		Vector2(17, -29), Vector2(-10, -19)], Color("#466682"), 0.0)
	for eye in [Vector2(9, -23), Vector2(27, -25)]:
		draw_line(eye, eye + Vector2(0, 6), MINT, 3.8, true)
	draw_arc(Vector2(-25, -20), 8, 0, TAU, 22, INK, 2.0, true)
	draw_circle(Vector2(-25, -20), 6.7, PEACH, true, -1.0, true)
	draw_line(Vector2(-29, -19), Vector2(-22, -22), CREAM, 1.4, true)
	_paper([Vector2(-30, -3), Vector2(-7, 3), Vector2(20, 0), Vector2(23, 7),
		Vector2(-6, 12), Vector2(-29, 6)], PEACH)


func _paper(points: Array[Vector2], pigment: Color, outline: float = 2.3) -> void:
	var polygon := PackedVector2Array(points)
	draw_colored_polygon(polygon, pigment)
	if outline > 0.0:
		polygon.append(polygon[0])
		draw_polyline(polygon, INK, outline, true)
