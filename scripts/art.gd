class_name PaperArt
extends Node2D

const INK := Color("#414052")
const CREAM := Color("#f8f4e3")
const TOON := preload("res://shaders/toon_outline.gdshader")

var facing := 1.0
var wind := 0.0


func _ready() -> void:
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	material = toon


func _draw() -> void:
	var flip := Vector2(facing, 1.0)
	var tail := clampf(wind * facing * 0.022, -13.0, 13.0)
	_paper([Vector2(-20, -14), Vector2(-38, -7), Vector2(-50, 21 + tail), Vector2(-36, 16 + tail), Vector2(-41, 31 + tail), Vector2(-18, 15)], Color("#e59e89"), flip, 2.25)
	_paper([Vector2(-15, 8), Vector2(18, 4), Vector2(26, 22), Vector2(14, 33), Vector2(-16, 29), Vector2(-24, 17)], Color("#9bc9b2"), flip)
	_paper([Vector2(-20, 23), Vector2(-6, 25), Vector2(-8, 34), Vector2(-23, 35)], Color("#586488"), flip, 2.25)
	_paper([Vector2(7, 25), Vector2(22, 21), Vector2(25, 34), Vector2(10, 35)], Color("#586488"), flip, 2.25)
	_paper([Vector2(-34, -26), Vector2(-20, -46), Vector2(9, -53), Vector2(31, -42), Vector2(40, -20), Vector2(31, -3), Vector2(5, 9), Vector2(-27, 2)], CREAM, flip)
	_paper([Vector2(-34, -26), Vector2(-20, -46), Vector2(9, -53), Vector2(2, -37), Vector2(-20, -24), Vector2(-27, 2)], Color("#e3d3bd"), flip, 0.0)
	_paper([Vector2(-19, -46), Vector2(9, -53), Vector2(31, -42), Vector2(2, -37)], Color("#fff9eb"), flip, 0.0)
	_paper([Vector2(-27, 2), Vector2(5, 9), Vector2(31, -3), Vector2(18, 12), Vector2(-12, 15)], Color("#f0a289"), flip, 2.25)
	draw_line(Vector2(-12, -46) * flip, Vector2(-15, -58) * flip, INK, 3.0, true)
	draw_circle(Vector2(-16, -60) * flip, 4.5, Color("#fbbf24"), true, -1.0, true)
	for eye in [Vector2(7, -21), Vector2(24, -23)]:
		var center: Vector2 = eye * flip
		draw_line(center - Vector2(0, 3), center + Vector2(0, 3), INK, 4.0, true)
	draw_line(Vector2(15, -10) * flip, Vector2(21, -11) * flip, INK, 2.0, true)
	_paper([Vector2(-1, 15), Vector2(15, 13), Vector2(14, 24), Vector2(0, 25)], Color("#f8e6bc"), flip, 1.8)
	draw_line(Vector2(1, 16) * flip, Vector2(6, 20) * flip, Color("#c58c70"), 1.4, true)
	draw_line(Vector2(6, 20) * flip, Vector2(14, 14) * flip, Color("#c58c70"), 1.4, true)


func _paper(points: Array[Vector2], pigment: Color, flip: Vector2, outline: float = 2.6) -> void:
	var polygon := PackedVector2Array()
	for point in points:
		polygon.append(point * flip)
	draw_colored_polygon(polygon, pigment)
	if outline > 0.0:
		polygon.append(polygon[0])
		draw_polyline(polygon, INK, outline, true)
