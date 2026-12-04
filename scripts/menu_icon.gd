extends Button

enum Glyph { PLAY, SHOP, SETTINGS, SUN, MOON }

const SOFT := preload("res://scripts/soft_shape.gd")

var glyph := Glyph.PLAY:
	set(value):
		glyph = value
		queue_redraw()


func _draw() -> void:
	var ink := get_theme_color("font_color")
	var scale_factor := 1.34 if glyph in [Glyph.PLAY, Glyph.SHOP] else 1.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * scale_factor)
	match glyph:
		Glyph.PLAY:
			SOFT.fill(self, SOFT.rounded([Vector2(-19, -16), Vector2(22, 0), Vector2(-19, 17),
				Vector2(-10, 0)], 5.0), ink)
			draw_line(Vector2(-9, 0), Vector2(12, 0), Color("#ffffff88"), 2.2, true)
		Glyph.SHOP:
			draw_arc(Vector2(0, -10), 8.5, PI, TAU, 22, ink, 3.2, true)
			SOFT.fill(self, SOFT.rounded([Vector2(-17, -9), Vector2(17, -9),
				Vector2(20, 17), Vector2(-20, 17)], 6.0), ink)
			var seal := Color("#88bdaa") if GameState.is_light_theme() else Color("#526b70")
			draw_circle(Vector2(0, 3), 5.2, seal, true, -1.0, true)
		Glyph.SETTINGS:
			var gears: Array[Vector2] = []
			for index in 32:
				var radius := 20.0 if index % 4 in [1, 2] else 16.0
				gears.append(Vector2.from_angle(index * TAU / 32.0) * radius)
			var line := SOFT.rounded(gears, 2.6)
			line.append(line[0])
			draw_polyline(line, ink, 3.1, true)
			draw_circle(Vector2.ZERO, 6.0, ink, false, 3.1, true)
		Glyph.SUN:
			draw_circle(Vector2.ZERO, 9.0, ink, false, 3.0, true)
			for index in 8:
				var ray := Vector2.from_angle(index * TAU / 8.0)
				draw_line(ray * 15.0, ray * 19.0, ink, 3.0, true)
				draw_circle(ray * 19.0, 1.5, ink, true, -1.0, true)
		Glyph.MOON:
			var crescent := PackedVector2Array()
			for index in 22:
				crescent.append(Vector2.from_angle(lerpf(0.61, 4.89, float(index) / 21.0)) * 17.0)
			var start := crescent[21]
			var end := crescent[0]
			var inner := Vector2(-17.0, 12.0)
			for index in range(1, 19):
				var arc := float(index) / 19.0
				crescent.append(start.lerp(inner, arc).lerp(inner.lerp(end, arc), arc))
			SOFT.fill(self, crescent, ink)
			draw_circle(Vector2(11, -9), 2.1, ink, true, -1.0, true)
