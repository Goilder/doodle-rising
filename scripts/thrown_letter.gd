extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const World := preload("res://scripts/world_style.gd")
const LIFETIME := 0.72
const GUIDED_SPEED := 885.0
const TURN_RATE := 9.0
const HIT_RADII := Vector2(PaperWisp.CONTACT_HALF_WIDTH + 8.0, PaperWisp.CONTACT_HALF_HEIGHT + 8.0)

var velocity := Vector2.ZERO
var previous_position := Vector2.ZERO
var age := 0.0
var target: PaperWisp
var paper_flip := 0.0


func launch(at: Vector2, facing: float, aim: PaperWisp = null) -> void:
	position = at + Vector2(17.0 * facing, -10.0)
	previous_position = position
	velocity = Vector2(840.0 * facing, -260.0)
	target = aim
	if target != null:
		var direction := _aim_direction()
		if not direction.is_zero_approx():
			velocity = direction * GUIDED_SPEED
	paper_flip = PI if velocity.x < 0.0 else 0.0
	z_index = 3
	_rotate_paper()


func advance(delta: float) -> void:
	previous_position = position
	age += delta
	if is_instance_valid(target) and not target.is_queued_for_deletion():
		var direction := _aim_direction()
		if not direction.is_zero_approx():
			var heading := rotate_toward(velocity.angle(), direction.angle(), TURN_RATE * delta)
			velocity = Vector2.from_angle(heading) * GUIDED_SPEED
	else:
		target = null
		velocity.y += delta * 410.0
	position += velocity * delta
	_rotate_paper()


func _aim_direction() -> Vector2:
	var distance := position.distance_to(target.position)
	var lead := minf(0.13, distance / GUIDED_SPEED * 0.62)
	var predicted := target.position + target.velocity.limit_length(420.0) * lead
	return position.direction_to(predicted)


func _rotate_paper() -> void:
	rotation = velocity.angle() + paper_flip + sin(age * 24.0) * 0.17


func hit_time(enemy: PaperWisp) -> float:
	var start := (previous_position - enemy.previous_position) / HIT_RADII
	var finish := (position - enemy.position) / HIT_RADII
	var step := finish - start
	var distance := step.length_squared()
	if start.length_squared() <= 1.0:
		return 0.0
	if is_zero_approx(distance):
		return INF
	var projection := start.dot(step)
	var discriminant := projection * projection - distance * (start.length_squared() - 1.0)
	if discriminant < 0.0:
		return INF
	var contact := (-projection - sqrt(discriminant)) / distance
	return contact if contact >= 0.0 and contact <= 1.0 else INF


func _draw() -> void:
	var shape := SOFT.rounded([Vector2(-9, -6), Vector2(9, -6), Vector2(9, 6), Vector2(-9, 6)], 3.0)
	var world: Dictionary = World.WORLDS[GameState.biome_index]
	var crease: Color = world["edge"]
	SOFT.fill(self, shape, world["light"])
	draw_polyline(PackedVector2Array([Vector2(-6, -3), Vector2(0, 1), Vector2(6, -3)]), crease.darkened(0.22), 1.4, true)
