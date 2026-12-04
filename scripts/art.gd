class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const INK := Color("#4c485b")
const CREAM := Color("#fff1da")
const TOON := preload("res://shaders/toon_outline.gdshader")

var facing := 1.0
var wind := 0.0


func _ready() -> void:
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	material = toon


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var tail := clampf(wind * facing * 0.020, -11.0, 11.0)
	var scarf := Color("#e6a18b")
	var mint := Color("#a1c8b3")
	var boots := Color("#747a9c")
	SOFT.fill(self, SOFT.rounded([Vector2(-13, 1), Vector2(-30, 2), Vector2(-46, 22 + tail),
		Vector2(-36, 27 + tail), Vector2(-19, 17), Vector2(-10, 14)], 11.0), scarf)
	SOFT.ellipse(self, Vector2(-14, 28), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(14, 28), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(1, 15), Vector2(24, 15), mint.darkened(0.13))
	SOFT.ellipse(self, Vector2(2, 12), Vector2(22, 14), mint)
	SOFT.ellipse(self, Vector2(11, 18), Vector2(10, 8), Color("#eacba8"))
	draw_line(Vector2(5, 16), Vector2(11, 20), Color("#bf967c"), 1.4, true)
	draw_line(Vector2(11, 20), Vector2(17, 15), Color("#bf967c"), 1.4, true)
	SOFT.ellipse(self, Vector2(3, -18), Vector2(33, 29), Color("#d9c0a7"))
	SOFT.ellipse(self, Vector2(5, -21), Vector2(32, 27), CREAM)
	SOFT.ellipse(self, Vector2(-7, -39), Vector2(13, 5), Color("#fff9eb"))
	SOFT.ellipse(self, Vector2(8, 2), Vector2(24, 6), scarf)
	draw_line(Vector2(-11, -44), Vector2(-15, -54), Color("#967765"), 2.6, true)
	draw_circle(Vector2(-16, -55), 4.5, Color("#f0c879"), true, -1.0, true)
	for x in [9.0, 23.0]:
		SOFT.ellipse(self, Vector2(x, -21), Vector2(2.6, 3.6), INK)
	SOFT.ellipse(self, Vector2(27, -13), Vector2(4, 2.2), Color("#ecb4a1"))
	draw_arc(Vector2(16, -14), 3.9, 0.18, 2.65, 12, INK, 1.55, true)
	draw_set_transform(Vector2.ZERO)
