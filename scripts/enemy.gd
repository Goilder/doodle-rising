class_name PaperWisp
extends CharacterBody2D

enum Species { WISP, MOTH, BUD, KITE }

const PATROL_SPEED := 120.0
const PATROL_RANGE := 76.0
const CONTACT_HALF_WIDTH := 21.0
const CONTACT_HALF_HEIGHT := 16.0
const ART_SCALE := 0.8
const PALETTE := [
	Color("#c2a8d7"), Color("#efb893"), Color("#a8c8a9"), Color("#de9fae"),
]
const INK := Color("#4c405b")
const SOFT := preload("res://scripts/soft_shape.gd")

var roof: RoofPlatform
var species: Species = Species.WISP
var age := 0.0
var speed_scale := 1.0
var facing := 1.0
var previous_position := Vector2.ZERO


func place(platform: RoofPlatform, speed: float, variant: Species = Species.WISP) -> void:
	roof = platform
	species = variant
	speed_scale = speed
	position = platform.position + _patrol_offset()
	previous_position = position


func advance(delta: float) -> void:
	previous_position = position
	age += delta * speed_scale
	var target := roof.position + _patrol_offset()
	velocity = (target - position) / delta
	if absf(velocity.x) > 10.0:
		facing = signf(velocity.x)
	move_and_slide()
	queue_redraw()


func pigment() -> Color:
	return PALETTE[species]


func _patrol_offset() -> Vector2:
	var reach := PATROL_RANGE * roof.width_ratio
	match species:
		Species.MOTH:
			var arc := age * TAU / 3.25
			return Vector2(sin(arc) * reach * 0.84, -69.0 - 18.0 * cos(arc * 2.0))
		Species.BUD:
			var hop := clampf((fposmod(age, 1.72) - 0.38) / 0.66, 0.0, 1.0)
			return Vector2(sin(age * 1.35) * reach * 0.68, -42.0 - sin(hop * PI) * 46.0)
		Species.KITE:
			var cycle := fposmod(age, 3.0) / 1.50
			var dash := smoothstep(0.35, 0.80, fposmod(cycle, 1.0))
			var direction := 1.0 if cycle < 1.0 else -1.0
			return Vector2(lerpf(-reach, reach, dash) * direction, -55.0 - sin(dash * PI) * 17.0)
	var distance := fposmod(reach + PATROL_SPEED * age, reach * 4.0)
	return Vector2(reach - absf(distance - 2.0 * reach), -52.0)


func contact_with(player: Courier) -> int:
	var body_delta := player.position - position
	var old_delta := player.previous_position - previous_position
	var before_feet := old_delta.y + Courier.FEET
	var now_feet := body_delta.y + Courier.FEET
	if player.descending and before_feet <= -CONTACT_HALF_HEIGHT and now_feet >= -CONTACT_HALF_HEIGHT:
		var fraction := inverse_lerp(before_feet, now_feet, -CONTACT_HALF_HEIGHT)
		if absf(lerpf(old_delta.x, body_delta.x, fraction)) <= CONTACT_HALF_WIDTH + 13.0:
			return 1
	if $Contact.overlaps_body(player) and absf(body_delta.x) <= 36.0 and absf(body_delta.y) < 40.0:
		return -1
	return 0


func _draw() -> void:
	var color_top := pigment()
	var color_fold := color_top.darkened(0.21)
	var bob := sin(age * 6.0) * 1.7
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE * ART_SCALE)
	match species:
		Species.MOTH:
			_draw_moth(color_top, color_fold)
		Species.BUD:
			_draw_bud(color_top, color_fold)
		Species.KITE:
			_draw_kite(color_top, color_fold)
		_:
			_draw_wisp(color_top, color_fold)
	for x in [-8.0, 8.0]:
		draw_circle(Vector2(x + facing * 3.0, -4.5), 2.55, INK, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_wisp(top: Color, fold: Color) -> void:
	var paper := PackedVector2Array([
		Vector2(-32, 4), Vector2(-23, -12), Vector2(-5, -21), Vector2(21, -17),
		Vector2(33, 1), Vector2(29, 11), Vector2(13, 17), Vector2(0, 14), Vector2(-12, 20)
	])
	_sheet(paper, top)
	draw_colored_polygon(PackedVector2Array([paper[0], Vector2(-8, 4), paper[5], paper[6], paper[7], paper[8]]), fold)
	draw_line(Vector2(-14, -11), Vector2(5, -16), top.lightened(0.48), 2.0, true)


func _draw_moth(top: Color, fold: Color) -> void:
	var flap := sin(age * TAU * 3.4) * 6.0
	for wing in [-1, 1]:
		var edge := Vector2(wing * (36.0 + flap), -13)
		var petal := PackedVector2Array([Vector2(wing * 4, 3), Vector2(wing * 14, -18), edge, edge + Vector2(wing * 4, 13), Vector2(wing * 21, 14)])
		_sheet(petal, top.lightened(0.30))
		draw_line(edge + Vector2(-wing * 4, 4), Vector2(wing * 13, 6), fold, 1.55, true)
		draw_line(Vector2(wing * 5, -9), Vector2(wing * 12, -20), fold, 1.6, true)
	_sheet(PackedVector2Array([Vector2(-16, 5), Vector2(-11, -11), Vector2(0, -15), Vector2(14, -9), Vector2(17, 5), Vector2(0, 16)]), top)


func _draw_bud(top: Color, fold: Color) -> void:
	var lower := PackedVector2Array([Vector2(-27, 8), Vector2(-19, -10), Vector2(0, -17), Vector2(21, -9), Vector2(28, 4), Vector2(16, 15), Vector2(-13, 16)])
	_sheet(lower, top)
	draw_colored_polygon(PackedVector2Array([lower[0], Vector2(-4, 7), lower[4], lower[5], lower[6]]), fold)
	draw_colored_polygon(PackedVector2Array([Vector2(1, -14), Vector2(-5, -26), Vector2(7, -25), Vector2(17, -29), Vector2(14, -19)]), top.lightened(0.36))
	for x in [-18.0, 18.0]:
		draw_circle(Vector2(x, 12), 4.0, fold, true, -1.0, true)


func _draw_kite(top: Color, fold: Color) -> void:
	var wind := clampf(absf(velocity.x) / 220.0, 0.0, 1.0)
	var direction := facing
	var point := Vector2(30 * direction, -3)
	_sheet(PackedVector2Array([Vector2(1, -21), point, Vector2(2, 19), Vector2(-32 * direction, 0)]), top)
	draw_colored_polygon(PackedVector2Array([point, Vector2(2, 19), Vector2(-32 * direction, 0), Vector2(0, 2)]), fold)
	draw_line(Vector2(-21 * direction, 4), Vector2(-(32.0 + wind * 18.0) * direction, 12), top.lightened(0.33), 2.0, true)
	if wind > 0.45:
		draw_line(Vector2(-22 * direction, -8), Vector2(-52 * direction, -6), Color(top, wind * 0.46), 1.7, true)


func _sheet(points: PackedVector2Array, tint: Color) -> void:
	var corners: Array[Vector2] = []
	for point in points:
		corners.append(point)
	SOFT.fill(self, SOFT.rounded(corners, 7.0), tint)
