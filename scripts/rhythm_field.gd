extends Control

const Chart := preload("res://scripts/rhythm_chart.gd")
const DIRECTION_COLORS := [Color("#8acbb7"), Color("#eac18b"), Color("#a8bde6"), Color("#e9a693")]
const PAPER := Color("#fdf0dc")
const INK := Color("#344457")
const TARGET_Y := 680.0
const ENTRY_Y := 52.0

var chart: Chart
var song_time := 0.0
var daylight := false


func _draw() -> void:
	var center := size.x * 0.5
	var target := Vector2(center, TARGET_Y)
	var route_ink := Color("#38526b") if daylight else Color("#f5e1c8")
	var surface := Color("#f7ecdbd9") if daylight else Color("#202b3bef")
	var corners := PackedVector2Array([
		Vector2(center - 75, 38), Vector2(center + 75, 38),
		Vector2(center + 216, TARGET_Y + 84), Vector2(center - 216, TARGET_Y + 84),
	])
	draw_colored_polygon(corners, surface)
	for side in [0, 1]:
		draw_line(corners[side], corners[3 - side], Color(route_ink, 0.36), 2.0, true)
	for index in range(1, 21):
		var y := lerpf(ENTRY_Y, TARGET_Y, index / 21.0)
		draw_line(Vector2(center, y), Vector2(center, y + 9), Color(route_ink, 0.24), 2.0, true)

	var half_width := Vector2(188, 0)
	draw_line(target - half_width, target + half_width, Color(route_ink, 0.52), 2.0, true)
	var pulse := 1.0 - smoothstep(0.0, 0.27, fposmod(song_time, Chart.STEP * 2.0))
	var target_tint := Color("#327366") if daylight else Color("#bfe9d2")
	if chart.last_grade == Chart.Grade.MISS:
		var miss_flash := 1.0 - smoothstep(0.0, 0.30, song_time - chart.feedback_time)
		target_tint = target_tint.lerp(Color("#dd795e"), miss_flash)
	draw_circle(target, 63.0 + 8.0 * pulse, Color(target_tint, 0.13 + pulse * 0.12), true, -1.0, true)
	draw_circle(target, 61.0, target_tint, false, 3.0, true)
	draw_circle(target, 53.0, Color(target_tint, 0.45), false, 1.0, true)

	var last_visible := chart.next_note
	while last_visible < chart.note_times.size() and chart.note_times[last_visible] - song_time <= Chart.APPROACH_TIME:
		last_visible += 1
	for index in range(last_visible - 1, chart.next_note - 1, -1):
		var until := chart.note_times[index] - song_time
		var progress := 1.0 - until / Chart.APPROACH_TIME
		var y := lerpf(ENTRY_Y, TARGET_Y, progress)
		var scale_factor := lerpf(0.38, 1.0, minf(progress, 1.0))
		var opacity := smoothstep(0.0, 0.16, progress)
		stamp_envelope(Vector2(center, y), chart.directions[index], scale_factor, opacity)

	var age := song_time - chart.feedback_time
	if chart.last_grade >= 0 and chart.last_grade != Chart.Grade.MISS and age < 0.24:
		var direction := chart.directions[chart.next_note - 1]
		var travel: Vector2 = Chart.ARROWS[direction] * (age / 0.24) * 145.0
		stamp_envelope(target + travel, direction, 0.80, 1.0 - age / 0.24)


func stamp_envelope(center: Vector2, direction: int, scale_factor: float, opacity: float) -> void:
	var seal: Color = DIRECTION_COLORS[direction]
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	draw_rect(Rect2(-51, -30, 104, 68), Color(INK, 0.32 * opacity))
	draw_rect(Rect2(-52, -34, 104, 68), Color(PAPER, opacity))
	draw_rect(Rect2(-52, -34, 104, 68), Color(seal.darkened(0.28), opacity), false, 2.0)
	draw_polyline(PackedVector2Array([Vector2(-50, 31), Vector2(0, -4), Vector2(50, 31)]),
		Color(seal.darkened(0.19), 0.64 * opacity), 1.8, true)
	var flap := PackedVector2Array([Vector2(-51, -33), Vector2(0, 12), Vector2(51, -33)])
	draw_colored_polygon(flap, Color(PAPER.lightened(0.21), opacity))
	draw_polyline(flap, Color(seal.darkened(0.30), opacity), 2.0, true)
	draw_circle(Vector2.ZERO, 22.0, Color(seal, opacity), true, -1.0, true)
	draw_circle(Vector2.ZERO, 18.0, Color(PAPER, opacity * 0.60), false, 1.0, true)
	var arrow: Vector2 = Chart.ARROWS[direction]
	var wing := arrow.orthogonal() * 7.0
	draw_line(arrow * -9.0, arrow * 10.0, Color(INK, opacity), 3.0, true)
	draw_polyline(PackedVector2Array([wing, arrow * 10.0, -wing]), Color(INK, opacity), 3.0, true)
	draw_set_transform(Vector2.ZERO)
