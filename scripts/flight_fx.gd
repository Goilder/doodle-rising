extends Node2D

const PARTICLE := preload("res://shaders/particle_additive.gdshader")
const TRAIL_POINTS := 22
const POOL_SIZE := 9
const READY_RING_TIME := 0.6
const READY_GOLD := Color("#ffde83")

var emitters: Array[CPUParticles2D] = []
var slot := 0
var trail := Line2D.new()
var sample_time := 0.0
var quality := 0
var ready_aura := Node2D.new()
var ready_age := 0.0


func _ready() -> void:
	quality = int(GameState.settings["quality"])
	var diamond := ShaderMaterial.new()
	diamond.shader = PARTICLE
	for index in POOL_SIZE:
		var emitter := CPUParticles2D.new()
		emitter.emitting = false
		emitter.one_shot = true
		emitter.explosiveness = 1.0
		emitter.gravity = Vector2(0.0, 160.0)
		emitter.scale_amount_min = 3.0
		emitter.scale_amount_max = 10.0
		emitter.local_coords = false
		emitter.material = diamond
		var opacity := Gradient.new()
		opacity.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		emitter.color_ramp = opacity
		emitters.append(emitter)
		add_child(emitter)
	var width := Curve.new()
	width.add_point(Vector2(0.0, 0.0))
	width.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width
	trail.antialiased = true
	trail.z_index = -1
	add_child(trail)
	ready_aura.z_index = 3
	ready_aura.hide()
	add_child(ready_aura)
	ready_aura.draw.connect(_draw_ready_aura)


func burst(at: Vector2, tint: Color, strength: float = 1.0) -> void:
	var emitter := emitters[slot]
	slot = (slot + 1) % emitters.size()
	emitter.position = at
	var base_amount := [15, 10, 5][quality] as int
	emitter.amount = mini(20, base_amount + (5 if strength > 1.0 else 0))
	emitter.color = tint
	emitter.direction = Vector2.UP
	emitter.spread = 180.0 if strength > 1.0 else 78.0
	emitter.initial_velocity_min = 28.0 * strength
	emitter.initial_velocity_max = 105.0 * strength
	emitter.lifetime = 0.36 if strength == 1.0 else 0.54
	emitter.restart()
	emitter.emitting = true


func advance(delta: float, point: Vector2, boosted: bool, rising: bool) -> void:
	sample_time += delta
	if sample_time < 0.026:
		return
	sample_time = 0.0
	var max_points := TRAIL_POINTS if boosted else 7
	if boosted or (rising and quality < 2):
		if trail.get_point_count() == 0 or trail.get_point_position(trail.get_point_count() - 1).distance_to(point) > 4.0:
			trail.add_point(point)
	elif trail.get_point_count() > 0:
		trail.remove_point(0)
	while trail.get_point_count() > max_points:
		trail.remove_point(0)
	trail.width = 15.0 if boosted else 5.0
	trail.default_color = Color(1.0, 0.80, 0.39, 0.61) if boosted else Color(0.65, 0.91, 0.88, 0.22)


func show_boost_ready(delta: float, point: Vector2, ready: bool) -> void:
	if not ready:
		ready_aura.hide()
		return
	if not ready_aura.visible:
		ready_age = 0.0
		ready_aura.show()
	ready_aura.position = point + Vector2(0, -13)
	if quality < 2:
		ready_age += delta
		ready_aura.queue_redraw()


func _draw_ready_aura() -> void:
	var pulse := 0.5 + 0.5 * sin(ready_age * 6.0)
	var radius := 54.0 + pulse * 3.0
	if quality < 2 and ready_age < READY_RING_TIME:
		var progress := ready_age / READY_RING_TIME
		ready_aura.draw_arc(Vector2.ZERO, lerpf(47.0, 83.0, progress), 0.0, TAU, 48,
			Color(READY_GOLD, 0.85 * (1.0 - progress)), 3.0, true)
	for direction in [-1, 1]:
		var angle := 0.0 if direction == 1 else PI
		ready_aura.draw_arc(Vector2.ZERO, radius, angle - 0.42, angle + 0.42, 16,
			Color("#35283c"), 6.0, true)
		ready_aura.draw_arc(Vector2.ZERO, radius, angle - 0.42, angle + 0.42, 16,
			READY_GOLD, 3.0, true)
		var center := Vector2(direction * (radius + 7.0), -25.0)
		var points := PackedVector2Array([center + Vector2(0, -7), center + Vector2(5, 0),
			center + Vector2(0, 7), center + Vector2(-5, 0)])
		ready_aura.draw_colored_polygon(points, READY_GOLD.lightened(0.35))
