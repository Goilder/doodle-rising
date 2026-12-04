extends Control

var elapsed := 0.0


func _draw() -> void:
	var alpha := clampf((10.0 - elapsed) * 0.8, 0.0, 1.0)
	var pulse := 0.64 + 0.25 * sin(elapsed * 4.2)
	var tone := Color("#36586b") if GameState.is_light_theme() else Color("#f5ead6")
	var tint := Color(tone, alpha * pulse)
	var center := Vector2(size.x * 0.5, size.y * 0.83)
	if elapsed < 2.4:
		var lift := fmod(elapsed * 28.0, 21.0)
		for index in 2:
			var point := center + Vector2(0, -31.0 - lift - index * 21.0)
			draw_polyline(PackedVector2Array([point + Vector2(-14, 8), point, point + Vector2(14, 8)]), tint, 3.2, true)
	else:
		var distance := 65.0 + 14.0 * sin(elapsed * 3.7)
		for direction in [-1, 1]:
			var point := center + Vector2(distance * direction, 0)
			draw_line(point + Vector2(-32 * direction, 0), point, tint, 3.2, true)
			draw_polyline(PackedVector2Array([point + Vector2(-14 * direction, -10), point, point + Vector2(-14 * direction, 10)]), tint, 3.2, true)
