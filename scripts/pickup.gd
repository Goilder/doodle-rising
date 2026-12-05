class_name LiftCharge
extends Area2D

const SOFT := preload("res://scripts/soft_shape.gd")
const World := preload("res://scripts/world_style.gd")
var elapsed := 0.0
var biome := 0
var local_boost := false


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(elapsed * 3.5) * 4.0)
	var tint := pigment()
	draw_circle(bob, 23.0, Color(tint, 0.18), true, -1.0, true)
	if not local_boost:
		SOFT.ellipse(self, bob + Vector2(0, 2), Vector2(11, 13), tint.darkened(0.28))
		SOFT.ellipse(self, bob, Vector2(11, 12), tint)
		draw_line(bob + Vector2(0, -4), bob + Vector2(0, 4), Color("#fff4d5"), 2.0, true)
		draw_line(bob + Vector2(-4, 0), bob + Vector2(4, 0), Color("#fff4d5"), 2.0, true)
		return
	draw_set_transform(bob)
	if biome == World.Place.HOLIDAY:
		var paper := SOFT.rounded([Vector2(-13, -9), Vector2(13, -9), Vector2(13, 12), Vector2(-13, 12)], 4.0)
		SOFT.fill(self, paper, tint)
		var ribbon := Color("#ffe4a0")
		draw_line(Vector2(0, -9), Vector2(0, 11), ribbon, 3.5, true)
		draw_line(Vector2(-12, -2), Vector2(12, -2), ribbon, 2.8, true)
		for side in [-1, 1]:
			draw_arc(Vector2(side * 4, -11), 4, PI, TAU, 9, ribbon, 1.8, true)
		draw_set_transform(Vector2.ZERO)
		return
	match World.WORLDS[biome]["boost"]:
		World.Boost.TAILWIND:
			SOFT.fill(self, SOFT.rounded([Vector2(-13, -5), Vector2(14, -9), Vector2(1, 13), Vector2(-2, 1)], 3.0), tint)
			draw_line(Vector2(-1, 2), Vector2(8, -5), tint.darkened(0.35), 2.0, true)
		World.Boost.LIFT:
			SOFT.fill(self, SOFT.rounded([Vector2(-7, 12), Vector2(-9, -1), Vector2(8, -14), Vector2(12, -3), Vector2(4, 8)], 4.0), tint)
			draw_line(Vector2(-7, 12), Vector2(8, -9), tint.lightened(0.67), 2.0, true)
		World.Boost.SHIELD:
			SOFT.fill(self, SOFT.rounded([Vector2(-11, -9), Vector2(0, -14), Vector2(11, -9), Vector2(8, 6), Vector2(0, 13), Vector2(-8, 6)], 3.0), tint)
			draw_arc(Vector2.ZERO, 4.6, 0, TAU, 15, tint.lightened(0.60), 2.0, true)
	draw_set_transform(Vector2.ZERO)


func pigment() -> Color:
	var style: Dictionary = World.WORLDS[biome]
	return style["accent"] if local_boost else style["light"]
