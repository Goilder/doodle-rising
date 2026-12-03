class_name LiftCharge
extends Area2D

var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0.0, sin(elapsed * 3.5) * 5.0)
	var gold := Color("#fde047")
	draw_circle(bob, 30, Color(0.99, 0.88, 0.28, 0.12), true, -1.0, true)
	draw_arc(bob, 27, elapsed, elapsed + PI * 1.58, 38, Color(0.99, 0.88, 0.28, 0.58), 2.0, true)
	var gem := PackedVector2Array([bob + Vector2(0, -20), bob + Vector2(16, 0), bob + Vector2(0, 20), bob + Vector2(-16, 0)])
	draw_colored_polygon(gem, gold)
	draw_colored_polygon(PackedVector2Array([gem[0], gem[3], gem[2], bob]), Color("#f59e0b"))
	draw_line(gem[0], gem[1], Color("#fff9d1"), 2.8, true)
