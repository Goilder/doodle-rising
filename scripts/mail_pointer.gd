extends Node2D

const GOLD := Color("#ffe4aa")
const INK := Color("#293348e8")

var arrow_direction := Vector2.DOWN
var on_destination := false


func point_to(courier: Vector2, destination: Vector2) -> void:
	if courier.distance_squared_to(destination) < 70.0 * 70.0:
		hide()
		return
	var frame := get_viewport_rect()
	var field := Rect2(Vector2(44, 268), frame.size - Vector2(88, 330))
	var marker := destination - Vector2(0, 42)
	on_destination = field.has_point(marker)
	if on_destination:
		position = marker
		arrow_direction = Vector2.DOWN
	else:
		position = marker.clamp(field.position, field.end)
		arrow_direction = (destination - position).normalized()
		if arrow_direction == Vector2.ZERO:
			arrow_direction = (destination - courier).normalized()
	show()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, arrow_direction.angle())
	if not on_destination:
		draw_circle(Vector2.ZERO, 22.0, INK, true, -1.0, true)
		draw_circle(Vector2.ZERO, 21.0, Color(GOLD, 0.62), false, 1.6, true)
	var chevron := PackedVector2Array([Vector2(-5, -8), Vector2(4, 0), Vector2(-5, 8)])
	draw_polyline(chevron, INK, 7.0, true)
	draw_polyline(chevron, GOLD, 3.4, true)
