extends RefCounted


static func ellipse(canvas: CanvasItem, at: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 40:
		points.append(at + Vector2.from_angle(step * TAU / 40.0) * radii)
	fill(canvas, points, color)


static func rounded(points: Array[Vector2], radius: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for index in points.size():
		var vertex := points[index]
		var before := points[posmod(index - 1, points.size())]
		var after := points[(index + 1) % points.size()]
		var a := vertex.move_toward(before, minf(radius, vertex.distance_to(before) * 0.48))
		var b := vertex.move_toward(after, minf(radius, vertex.distance_to(after) * 0.48))
		for step in 6:
			var t := step / 5.0
			outline.append(a.lerp(vertex, t).lerp(vertex.lerp(b, t), t))
	return outline


static func fill(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(points, color)
	var edge := points.duplicate()
	edge.append(points[0])
	canvas.draw_polyline(edge, color, 1.4, true)
