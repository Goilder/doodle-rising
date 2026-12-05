class_name PaperWisp
extends CharacterBody2D

enum Species { WISP, MOTH, BUD, KITE, GLIDER, SHELL, LANTERN }

const NAMES := ["патрульный", "моль", "росток", "змей", "планёр", "панцирник", "фонарик"]
const PATROL_SPEED := 120.0
const PATROL_RANGE := 76.0
const CONTACT_HALF_WIDTH := 21.0
const CONTACT_HALF_HEIGHT := 16.0
const ART_SCALE := 0.8
const GLIDE_CYCLE := 3.4
const GLIDE_WARNING := 0.85
const GLIDE_START := 1.4
const AREA_HALF_WIDTH := 131.0
const COURSE_EDGE := 319.0
const FLIGHT_SPEEDS := [300.0, 330.0, 350.0, 485.0, 530.0, 290.0, 450.0]
const PALETTE := [
	Color("#c2a8d7"), Color("#efb893"), Color("#a8c8a9"), Color("#de9fae"),
	Color("#b2a7d8"), Color("#9fc9bd"), Color("#f0ca8d"),
]
const INK := Color("#4c405b")
const SOFT := preload("res://scripts/soft_shape.gd")
const World := preload("res://scripts/world_style.gd")

var roof: RoofPlatform
var biome := 0
var species: Species = Species.WISP
var age := 0.0
var speed_scale := 1.0
var facing := 1.0
var previous_position := Vector2.ZERO
var dive_x := 0.0
var armor := 0
var hit_flash := 0.0
var aim_flash := 0.0
var aim_selected := false
var roam_random: RandomNumberGenerator
var roam_from := Vector2.ZERO
var roam_goal := Vector2.ZERO
var roam_duration := 1.0
var roam_elapsed := 0.0


func place(platform: RoofPlatform, speed: float, variant: Species = Species.WISP, roam_seed := -1) -> void:
	roof = platform
	biome = GameState.biome_index
	species = variant
	speed_scale = speed
	armor = 1 if species == Species.SHELL else 0
	if roam_seed >= 0:
		roam_random = RandomNumberGenerator.new()
		roam_random.seed = roam_seed
		_next_roam_leg()
	# Все виды начинают под следующим рядом крыш и набирают высоту в полёте.
	position = platform.position + Vector2(_patrol_offset().x, -53.0)
	position.x = clampf(position.x, -COURSE_EDGE, COURSE_EDGE)
	previous_position = position


func advance(delta: float, player_x: float) -> void:
	previous_position = position
	var last_phase := fposmod(age, GLIDE_CYCLE)
	age += delta * speed_scale
	hit_flash = maxf(0.0, hit_flash - delta)
	aim_flash = maxf(0.0, aim_flash - delta)
	if species == Species.GLIDER and last_phase < GLIDE_WARNING and fposmod(age, GLIDE_CYCLE) >= GLIDE_WARNING:
		dive_x = clampf(player_x - roof.position.x, -100.0, 100.0)
	var offset := _patrol_offset()
	if roam_random != null:
		roam_elapsed += delta * minf(speed_scale, 1.45)
		if roam_elapsed >= roam_duration:
			roam_from = roam_goal
			roam_elapsed -= roam_duration
			_next_roam_leg()
		var wander := roam_from.lerp(roam_goal, smoothstep(0.0, roam_duration, roam_elapsed))
		if species == Species.GLIDER:
			wander *= 1.0 - _dive_amount()
		offset += wander
	offset.x = clampf(offset.x, -AREA_HALF_WIDTH, AREA_HALF_WIDTH)
	offset.y = clampf(offset.y, -176.0, -37.0)
	var target := roof.position + offset
	target.x = clampf(target.x, -COURSE_EDGE, COURSE_EDGE)
	# Заблокированный участок маршрута не должен превращаться в скачок после освобождения пути.
	var max_speed: float = FLIGHT_SPEEDS[species] * minf(speed_scale, 1.30)
	velocity = ((target - position) / delta).limit_length(max_speed)
	move_and_slide()
	velocity = (position - previous_position) / delta
	if absf(velocity.x) > 10.0:
		facing = signf(velocity.x)
	queue_redraw()


func _next_roam_leg() -> void:
	roam_duration = roam_random.randf_range(1.25, 2.85)
	var horizontal := 39.0 if species == Species.SHELL else 69.0
	var vertical := -5.0 if species == Species.SHELL else -34.0
	roam_goal = Vector2(roam_random.randf_range(-horizontal, horizontal), roam_random.randf_range(vertical, 6.0))


func _dive_amount() -> float:
	var phase := fposmod(age, GLIDE_CYCLE)
	return smoothstep(GLIDE_START, 1.86, phase) * (1.0 - smoothstep(2.07, 3.13, phase))


func pigment() -> Color:
	var hue: Color = World.WORLDS[biome]["accent"]
	var body: Color = PALETTE[species]
	return body.lerp(hue, 0.19 if biome == World.Place.CITY else 0.61)


func absorbs_letter() -> bool:
	if armor == 0:
		return false
	armor -= 1
	hit_flash = 0.18
	return true


func mark_aimed() -> void:
	aim_flash = 0.38
	queue_redraw()


func set_aim_selected(selected: bool) -> void:
	aim_selected = selected
	queue_redraw()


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
		Species.GLIDER:
			var dive := _dive_amount()
			return Vector2(dive_x * dive, -118.0 + 74.0 * dive)
		Species.SHELL:
			return Vector2(sin(age * 1.45) * reach * 0.83, -51.0)
		Species.LANTERN:
			var phase := fposmod(age, 2.85)
			var rise := smoothstep(0.78, 1.18, phase) * (1.0 - smoothstep(1.40, 2.69, phase))
			return Vector2(sin(age * 1.7) * reach * 0.48, -63.0 - 92.0 * rise)
	var distance := fposmod(reach + PATROL_SPEED * age, reach * 4.0)
	return Vector2(reach - absf(distance - 2.0 * reach), -52.0)


func contact_with(player: Courier) -> int:
	var body_delta := player.position - position
	var old_delta := player.previous_position - previous_position
	var before_feet := old_delta.y + Courier.FEET
	var now_feet := body_delta.y + Courier.FEET
	if not player.wrapped_this_step and player.descending and before_feet <= -CONTACT_HALF_HEIGHT and now_feet >= -CONTACT_HALF_HEIGHT:
		var fraction := inverse_lerp(before_feet, now_feet, -CONTACT_HALF_HEIGHT)
		if absf(lerpf(old_delta.x, body_delta.x, fraction)) <= CONTACT_HALF_WIDTH + 13.0:
			return 1
	if $Contact.overlaps_body(player) and absf(body_delta.x) <= 36.0 and absf(body_delta.y) < 40.0:
		return -1
	return 0


func _draw() -> void:
	var color_top := pigment().lightened(hit_flash * 2.5)
	var color_fold := color_top.darkened(0.21)
	var bob := sin(age * 6.0) * 1.7
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE * ART_SCALE)
	_draw_world_silhouette(World.WORLDS[biome]["edge"], color_top)
	match species:
		Species.MOTH:
			_draw_moth(color_top, color_fold)
		Species.BUD:
			_draw_bud(color_top, color_fold)
		Species.KITE:
			_draw_kite(color_top, color_fold)
		Species.GLIDER:
			_draw_glider(color_top, color_fold)
		Species.SHELL:
			_draw_shell(color_top, color_fold)
		Species.LANTERN:
			_draw_lantern(color_top, color_fold)
		_:
			_draw_wisp(color_top, color_fold)
	for x in [-8.0, 8.0]:
		draw_circle(Vector2(x + facing * 3.0, -4.5), 2.55, INK, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if aim_selected or aim_flash > 0.0:
		var alpha := maxf(0.78 if aim_selected else 0.0, minf(1.0, aim_flash * 7.0))
		for quadrant in 4:
			var start := quadrant * TAU / 4.0 + 0.27
			draw_arc(Vector2.ZERO, 31.0, start, start + 0.60, 10,
				Color(Color("#ffe5a7"), alpha), 2.6, true)


func _draw_world_silhouette(edge: Color, body: Color) -> void:
	match biome:
		World.Place.GREENHOUSE:
			for side in [-1, 1]:
				_sheet(PackedVector2Array([Vector2(side * 9, -8), Vector2(side * 34, -26), Vector2(side * 35, -7), Vector2(side * 12, 8)]), body.lightened(0.27))
		World.Place.COPPER:
			for side in [-1, 1]:
				var axle := Vector2(side * 24, 11)
				draw_circle(axle, 9.0, edge, true, -1.0, true)
				draw_arc(axle, 5.2, 0, TAU, 15, body.lightened(0.34), 2.0, true)
		World.Place.BEACH:
			for side in [-1, 1]:
				var claw := Vector2(side * 35, 3)
				SOFT.ellipse(self, claw, Vector2(9, 8), body.lightened(0.25))
				draw_line(claw + Vector2(0, -6), claw + Vector2(side * 6, 0), edge, 2.1, true)
				draw_line(Vector2(side * 22, 8), claw, edge, 3.2, true)
		World.Place.FROST:
			draw_colored_polygon(PackedVector2Array([Vector2(-30, 7), Vector2(-14, -29), Vector2(-4, -12),
				Vector2(14, -31), Vector2(28, -5), Vector2(24, 13)]), body.lightened(0.40))
		World.Place.OBSERVATORY:
			draw_set_transform(Vector2.ZERO, -0.28, Vector2(1.0, 0.52) * ART_SCALE)
			draw_arc(Vector2.ZERO, 44.0, 0, TAU, 31, body.lightened(0.54), 2.5, true)
			draw_circle(Vector2(37, 19), 4.5, body.lightened(0.52), true, -1.0, true)
			draw_set_transform(Vector2(0, sin(age * 6.0) * 1.7), 0, Vector2.ONE * ART_SCALE)
		World.Place.GROVE:
			for index in 5:
				var petal := Vector2.from_angle(index * TAU / 5.0 - PI * 0.5) * 22.0
				SOFT.ellipse(self, petal, Vector2(14, 11), body.lightened(0.25))
		World.Place.HOLIDAY:
			for side in [-1, 1]:
				var ear := Vector2(side * 21, -17)
				draw_line(ear, ear + Vector2(side * 7, -11), Color("#e8bf82"), 3.1, true)
				draw_line(ear + Vector2(side * 4, -6), ear + Vector2(side * 13, -8), Color("#e8bf82"), 2.7, true)
				draw_circle(Vector2(side * 23, 8), 3.5, Color("#c35d62"), true, -1.0, true)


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


func _draw_glider(top: Color, fold: Color) -> void:
	var phase := fposmod(age, GLIDE_CYCLE)
	if phase >= GLIDE_WARNING and phase < GLIDE_START:
		var charge := inverse_lerp(GLIDE_WARNING, GLIDE_START, phase)
		draw_arc(Vector2.ZERO, 34.0, 0.12, TAU * charge, 32, Color("#f6cb98"), 2.4, true)
	var wing := clampf(velocity.y * 0.062, -11.0, 14.0)
	for direction in [-1, 1]:
		_sheet(PackedVector2Array([Vector2(0, 2), Vector2(direction * 13, -16),
			Vector2(direction * 44, -9 - wing), Vector2(direction * 29, 12 - wing * 0.5),
			Vector2(direction * 15, 13)]), top.lightened(0.28))
	_sheet(PackedVector2Array([Vector2(-16, -9), Vector2(0, -15), Vector2(16, -9),
		Vector2(15, 9), Vector2(0, 22), Vector2(-15, 9)]), top)
	draw_line(Vector2(-5, 12), Vector2(0, 16), fold, 2.0, true)
	draw_line(Vector2(0, 16), Vector2(5, 12), fold, 2.0, true)


func _draw_shell(top: Color, fold: Color) -> void:
	SOFT.ellipse(self, Vector2(0, 3), Vector2(29, 18), INK)
	SOFT.ellipse(self, Vector2(0, 3), Vector2(27, 16), fold)
	SOFT.ellipse(self, Vector2(0, 0), Vector2(26, 17), top)
	for x in [-18.0, 18.0]:
		SOFT.ellipse(self, Vector2(x, 15), Vector2(6, 4), fold)
	if armor > 0:
		draw_arc(Vector2.ZERO, 27.0, 3.3, 6.1, 32, top.lightened(0.70), 4.0, true)
		draw_line(Vector2(-13, -14), Vector2(-19, -6), top.lightened(0.40), 2.0, true)
		draw_line(Vector2(13, -14), Vector2(19, -6), top.lightened(0.40), 2.0, true)
	else:
		draw_polyline(PackedVector2Array([Vector2(-4, -15), Vector2(0, -11),
			Vector2(-3, -8), Vector2(2, -5)]), fold, 2.0, true)


func _draw_lantern(top: Color, fold: Color) -> void:
	var charge := smoothstep(0.25, 0.78, fposmod(age, 2.85))
	draw_circle(Vector2.ZERO, 24.0 + charge * 9.0, Color(top, 0.14 + charge * 0.14), true, -1.0, true)
	SOFT.ellipse(self, Vector2(0, 0), Vector2(24, 19), INK)
	SOFT.ellipse(self, Vector2(0, 0), Vector2(22, 17), fold)
	SOFT.ellipse(self, Vector2(0, -3), Vector2(22, 16), top)
	for x in [-15.0, 15.0]:
		draw_arc(Vector2(x * 0.51, -2), 14.0, 4.6 if x < 0 else -1.5,
			7.7 if x < 0 else 1.43, 16, top.lightened(0.43), 1.6, true)
	SOFT.ellipse(self, Vector2(0, -18), Vector2(8, 3), fold)
	SOFT.ellipse(self, Vector2(0, 15), Vector2(8, 3), fold)
	draw_line(Vector2(0, 16), Vector2(0, 23 + charge * 3.0), fold, 2.0, true)


func _sheet(points: PackedVector2Array, tint: Color) -> void:
	var corners: Array[Vector2] = []
	for point in points:
		corners.append(point)
	var outline := SOFT.rounded(corners, 7.0)
	draw_colored_polygon(outline, tint)
	outline.append(outline[0])
	draw_polyline(outline, INK, 2.8, true)
