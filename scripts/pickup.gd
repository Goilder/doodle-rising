class_name LiftCharge
extends Area2D

const SOFT := preload("res://scripts/soft_shape.gd")
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(elapsed * 3.5) * 4.0)
	var gold := Color("#f3cd81")
	draw_circle(bob, 23.0, Color(gold, 0.10), true, -1.0, true)
	SOFT.ellipse(self, bob + Vector2(0, 2), Vector2(11, 13), Color("#c59b63"))
	SOFT.ellipse(self, bob, Vector2(11, 12), gold)
	draw_line(bob + Vector2(0, -4), bob + Vector2(0, 4), Color("#fff4d5"), 2.0, true)
	draw_line(bob + Vector2(-4, 0), bob + Vector2(4, 0), Color("#fff4d5"), 2.0, true)
