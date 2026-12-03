extends Node2D

const PLAYER := preload("res://scenes/objects/player.tscn")
const ROOFS: Array[PackedScene] = [
	preload("res://scenes/objects/platform_base.tscn"),
	preload("res://scenes/objects/platform_moving.tscn"),
	preload("res://scenes/objects/platform_breakable.tscn"),
	preload("res://scenes/objects/platform_spring.tscn"),
]
const STEP := 1.0 / 60.0

var failures := 0


func _ready() -> void:
	y_sort_enabled = true
	for scene in ROOFS:
		await _check_roof(scene)
	print("Platform visual regressions: %d failures." % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _check_roof(scene: PackedScene) -> void:
	var roof := scene.instantiate() as RoofPlatform
	var courier := PLAYER.instantiate() as Courier
	add_child(courier)
	add_child(roof)
	var kind := RoofPlatform.Kind.keys()[roof.kind] as String
	roof.place(Vector2.ZERO, 1.0, 0.0, 0.61, true)
	courier.position = Vector2(0, 48)
	courier.launch(Courier.JUMP_VELOCITY)
	var broke := [false]
	roof.platform_broken.connect(func(broken: RoofPlatform) -> void:
		broke[0] = true
		broken.reclaim()
	)

	var crossed_upward := false
	var landed := false
	for _frame in 65:
		await get_tree().physics_frame
		roof.advance(STEP)
		courier.step(STEP)
		var art_layer := courier.z_index + courier.pose.z_index + courier.art.z_index
		if courier.velocity.y < 0 and courier.position.y < 0:
			crossed_upward = true
			_expect(art_layer > roof.z_index, kind + " roof can cover courier on ascent")
		if courier.is_on_floor():
			landed = true
			_expect(absf(courier.pose.global_position.y - roof.position.y) < 1.0,
				kind + " boots are off the landing edge")
			var drawn_feet := courier.art.to_global(Vector2(0, Courier.FEET))
			_expect(absf(drawn_feet.y - roof.position.y) < 1.0,
				kind + " landing squash moved the art away from the contact line")
			_expect(courier.pose.scale.y < 1.0, kind + " landing squash did not play")
			await get_tree().physics_frame
			courier.step(STEP)
			var bounce := -1600.0 if roof.kind == RoofPlatform.Kind.SPRING else Courier.JUMP_VELOCITY
			_expect(is_equal_approx(courier.velocity.y, bounce), kind + " bounce changed")
			break

	_expect(crossed_upward, kind + " blocked the upward pass")
	_expect(landed, kind + " missed the downward landing")
	if roof.kind == RoofPlatform.Kind.BREAKABLE:
		for _frame in 17:
			await get_tree().physics_frame
			roof.advance(STEP)
		_expect(broke[0] and not roof.visible and roof.collision_layer == 0,
			"Broken roof remains visible or collidable")
		roof.place(Vector2.ZERO, 1.0, 0.0)
		_expect(roof.visible and roof.collision_layer == 1 and roof.break_time < 0.0,
			"Reused roof kept its broken state")
	roof.queue_free()
	courier.queue_free()
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
