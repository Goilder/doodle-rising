extends ColorRect

var layer_index := 0
var haze := GradientTexture2D.new()


func _ready() -> void:
	color = Color.TRANSPARENT
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.39, 0.72, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
	haze.gradient = fade
	haze.width = 128
	haze.height = 128
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(0.5, 0.5)
	haze.fill_to = Vector2(1.0, 0.5)


func _draw() -> void:
	if size.x <= 0.0:
		return
	var random := RandomNumberGenerator.new()
	random.seed = 75421 + layer_index
	match layer_index:
		0:
			_draw_moon(Vector2(size.x * 0.79, 545))
			for index in 16:
				var light := Vector2(random.randf_range(24, size.x - 24), random.randf_range(36, 1244))
				_mist(light, Vector2(5, 5), Color(0.98, 0.83, 0.66, 0.13))
		1:
			for index in 9:
				var left := index % 2 == 0
				var x := size.x * (0.12 if left else 0.87) + random.randf_range(-74, 74)
				var cloud := Vector2(x, 109.0 + index * 140.0)
				var span := random.randf_range(120, 262)
				_mist(cloud, Vector2(span, 38), Color(1.0, 0.84, 0.75, 0.14))
				_mist(cloud + Vector2(span * 0.22, -15), Vector2(span * 0.76, 27), Color(1.0, 0.85, 0.79, 0.08))
		2:
			for index in 14:
				var right := index % 2 == 1
				var x := size.x * (0.93 if right else 0.07) + random.randf_range(-49, 49)
				var base := Vector2(x, 67 + index * 89)
				var width := random.randf_range(33, 81)
				var height := random.randf_range(45, 122)
				match GameState.biome_index:
					1:
						_draw_greenhouse(base, width, height)
					2:
						_draw_cliff(base, width, height)
					_:
						_draw_tower(base, width, height, index)


func _draw_moon(point: Vector2) -> void:
	_mist(point, Vector2(187, 174), Color(1.0, 0.68, 0.49, 0.24))
	_mist(point, Vector2(104, 104), Color(0.96, 0.67, 0.52, 0.60))
	draw_circle(point, 74, Color(0.99, 0.79, 0.62, 0.39), true, -1.0, true)
	draw_arc(point, 91, 2.7, 5.9, 52, Color(1.0, 0.87, 0.73, 0.16), 1.2, true)
	_mist(point + Vector2(-14, 11), Vector2(75, 66), Color(1.0, 0.93, 0.77, 0.44))


func _mist(center: Vector2, radius: Vector2, color_core: Color) -> void:
	draw_texture_rect(haze, Rect2(center - radius, radius * 2.0), false, color_core)


func _draw_greenhouse(point: Vector2, width: float, height: float) -> void:
	var glass := Color(0.55, 0.84, 0.72, 0.25)
	draw_arc(point, width * 0.55, PI, TAU, 28, glass, 2.0, true)
	draw_line(point + Vector2(-width * 0.55, 0), point + Vector2(width * 0.55, 0), glass, 2.0, true)
	for direction in [-1, 1]:
		var leaf_tip := point + Vector2(width * 0.42 * direction, height * 0.46)
		draw_line(point, leaf_tip, glass, 2.0, true)
		draw_circle(leaf_tip, width * 0.17, glass, true, -1.0, true)


func _draw_cliff(point: Vector2, width: float, height: float) -> void:
	var copper := Color(0.80, 0.54, 0.39, 0.30)
	var silhouette := PackedVector2Array([point + Vector2(-width, 5), point + Vector2(-width * 0.28, -22),
		point + Vector2(width * 0.64, -8), point + Vector2(width * 0.85, height * 0.60),
		point + Vector2(width * 0.06, height), point + Vector2(-width * 0.64, height * 0.57)])
	draw_colored_polygon(silhouette, copper)
	draw_line(silhouette[1], silhouette[4], copper.lightened(0.24), 1.8, true)


func _draw_tower(point: Vector2, width: float, height: float, style: int) -> void:
	var left := point + Vector2(-width * 0.5, 0)
	var top := point + Vector2(0, -width * 0.23)
	var right := point + Vector2(width * 0.5, 0)
	var front := point + Vector2(0, width * 0.26)
	var down := Vector2(0, height)
	draw_colored_polygon(PackedVector2Array([left, front, front + down, left + down]), Color(0.50, 0.49, 0.65, 0.32))
	draw_colored_polygon(PackedVector2Array([front, right, right + down, front + down]), Color(0.22, 0.27, 0.43, 0.31))
	draw_colored_polygon(PackedVector2Array([left, top, right, front]), Color(0.75, 0.65, 0.70, 0.28))
	draw_line(top, right, Color(1.0, 0.80, 0.73, 0.21), 1.2, true)
	for level in range(1, floori(height / 16.0)):
		if (style + level) % 4 == 0:
			continue
		var offset := Vector2(0, level * 16.0)
		var window := left.lerp(front, 0.53) + offset
		draw_line(window, window + Vector2(width * 0.15, width * 0.039), Color(1.0, 0.81, 0.59, 0.29), 2.3, true)
