extends Node2D

const LIGHT := preload("res://scripts/paper_light.gd")
const World := preload("res://scripts/world_style.gd")

var biome := 0
var daylight := false


func set_appearance(index: int, light_theme: bool) -> void:
	biome = index
	daylight = light_theme
	queue_redraw()


func _draw() -> void:
	match biome:
		1:
			_draw_seed()
		2:
			_draw_kite()
		World.Place.BEACH, World.Place.FROST, World.Place.OBSERVATORY, World.Place.GROVE:
			_draw_world_mote()
		_:
			_draw_plane()


func _draw_plane() -> void:
	var paper := Color("#597185") if daylight else Color("#f3ddbd")
	var fold := paper.lightened(0.17) if daylight else Color("#b98981")
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -8), Vector2(18, -1), Vector2(-4, 10), Vector2(-8, 2)]), paper)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, 2), Vector2(18, -1), Vector2(-4, 10)]), fold)
	for index in 3:
		var start := Vector2(-26.0 - index * 10.0, 3.0 - index)
		draw_line(start, start + Vector2(-5.0, 0), Color(paper, 0.44 - index * 0.11), 1.65, true)


func _draw_seed() -> void:
	var leaf := Color("#397575") if daylight else Color("#bff2cf")
	draw_texture_rect(LIGHT.gradient(), Rect2(-20, -20, 40, 40), false, Color(leaf, 0.47))
	draw_circle(Vector2.ZERO, 4.5, leaf, true, -1.0, true)
	draw_arc(Vector2(-2, -2), 8.0, 3.25, 5.85, 16, leaf, 1.6, true)
	draw_arc(Vector2(4, -2), 7.0, 3.7, 5.9, 15, leaf, 1.4, true)
	draw_line(Vector2(0, 3), Vector2(-10, 13), Color(leaf, 0.6), 1.5, true)


func _draw_kite() -> void:
	var paper := Color("#a35c51") if daylight else Color("#ffc295")
	draw_colored_polygon(PackedVector2Array([Vector2(0, -13), Vector2(12, -3), Vector2(0, 12), Vector2(-12, -3)]), paper)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -13), Vector2(12, -3), Vector2(0, 12)]), paper.darkened(0.21))
	draw_polyline(PackedVector2Array([Vector2(0, 12), Vector2(-4, 17), Vector2(2, 22), Vector2(-4, 27)]),
		Color(paper, 0.73), 1.7, true)


func _draw_world_mote() -> void:
	var palette: Dictionary = World.WORLDS[biome]
	var tint: Color = palette["ink"] if daylight else palette["light"]
	match biome:
		World.Place.BEACH:
			draw_arc(Vector2.ZERO, 9.0, 0.72, 5.85, 23, tint, 1.7, true)
			draw_circle(Vector2(15, 7), 3.2, Color(tint, 0.68), true, -1.0, true)
		World.Place.FROST:
			for index in 6:
				var ray := Vector2.from_angle(index * TAU / 6.0) * 11.0
				draw_line(Vector2.ZERO, ray, tint, 1.6, true)
				draw_line(ray * 0.64, ray.rotated(0.39) * 0.75, tint, 1.4, true)
		World.Place.OBSERVATORY:
			draw_texture_rect(LIGHT.gradient(), Rect2(-20, -20, 40, 40), false, Color(tint, 0.40))
			draw_circle(Vector2.ZERO, 5.0, tint, true, -1.0, true)
			draw_line(Vector2(-25, 12), Vector2(-4, 3), Color(tint, 0.67), 2.0, true)
		World.Place.GROVE:
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -3), Vector2(-3, -9), Vector2(7, -6),
				Vector2(11, 0), Vector2(5, 6), Vector2(-4, 5)]), tint)
			draw_line(Vector2(-7, 0), Vector2(8, -2), tint.darkened(0.17), 1.4, true)
