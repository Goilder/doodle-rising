extends Node2D

const ROOFS: Array[PackedScene] = [
	preload("res://scenes/objects/platform_base.tscn"),
	preload("res://scenes/objects/platform_moving.tscn"),
	preload("res://scenes/objects/platform_breakable.tscn"),
	preload("res://scenes/objects/platform_spring.tscn"),
]
const WISP := preload("res://scenes/objects/enemy_base.tscn")
const CHARGE := preload("res://scenes/objects/pickup_boost.tscn")
const PORTAL := preload("res://scenes/objects/theme_portal.tscn")
const DORMANT_ROOFS_PER_KIND := 6
const TUTORIAL_CENTERS := [0.0, 28.0, -60.0, 48.0, 113.0]
const ROUTE_EDGE := 252.0
const MAX_ROUTE_STEP := 174.0
const SHAKE_DURATION := 0.10

@onready var player: Courier = $World/Courier
@onready var camera: Camera2D = $Camera
@onready var world: Node2D = $World
@onready var death_zone: Area2D = $DeathZone
@onready var fx = $FlightFx
@onready var hud = $Hud

var random := RandomNumberGenerator.new()
var roofs: Array[RoofPlatform] = []
var pool: Array[Array] = [[], [], [], []]
var enemies: Array[PaperWisp] = []
var pickups: Array[LiftCharge] = []
var portals: Array[Area2D] = []
var next_portal := 0.0
var map_floor_y := 0.0
var row := 0
var roof_y := 0.0
var route_x := 0.0
var next_pickup := 3000.0
var since_enemy := 5
var motion_multiplier := 1.0
var enemy_chance := 0.20
var difficulty_tier := 0
var elapsed := 0.0
var shake := 0.0
var camera_goal := 0.0
var dead := false
var previous_was_breakable := false
var previous_gap := 105
var last_enemy := PaperWisp.Species.WISP
var seen_enemy_species: Array[PaperWisp.Species] = [PaperWisp.Species.WISP]


func _ready() -> void:
	GameState.start_run()
	random.randomize()
	next_portal = random.randf_range(1900.0, 3200.0)
	camera.position.y = -get_viewport_rect().size.y * 0.32
	camera_goal = camera.position.y
	player.position = Vector2(0, -Courier.FEET - 4.0)
	player.previous_position = player.position
	player.platform_landed.connect(_on_landed)
	player.boost_used.connect(_on_boosted)
	hud.pause_pressed.connect(_set_paused)
	hud.boost_pressed.connect(func() -> void: player.boost_requested = true)
	hud.menu_pressed.connect(_leave_run)
	death_zone.body_entered.connect(_on_death_zone_entered)
	_ensure_roofs()
	_update_death_zone()
	hud.refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo() and not dead:
		_set_paused()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		player.clear_touch()


func _physics_process(delta: float) -> void:
	if dead:
		return
	elapsed += delta
	for roof in roofs.duplicate():
		roof.advance(delta)
	player.step(delta)
	for enemy in enemies.duplicate():
		enemy.advance(delta)
		match enemy.contact_with(player):
			1:
				_defeat(enemy)
			-1:
				if player.immunity <= 0.0:
					_end_run()
					return

	GameState.update_height(maxf(0.0, -player.position.y - Courier.FEET))
	_update_difficulty()
	_update_camera(delta)
	_update_death_zone()
	if player.position.y + Courier.FEET >= death_zone.position.y:
		_end_run()
		return
	_ensure_roofs()
	_recycle_below(death_zone.position.y + 180.0)
	for portal in portals.duplicate():
		if portal.position.y > death_zone.position.y + 180.0:
			portals.erase(portal)
			portal.queue_free()
	fx.advance(delta, player.position + Vector2(0, 12), player.trail_time > 0.0, player.velocity.y < -100.0)
	hud.refresh()
	hud.guide(elapsed)


func _ensure_roofs() -> void:
	var top := minf(camera_goal, player.position.y) - get_viewport_rect().size.y * 0.84
	while roof_y > top:
		_spawn_row()
		roof_y -= _next_gap()
		row += 1


func _next_gap() -> int:
	var longest: int = [145, 130, 148][GameState.biome_index]
	var shortest: int = [86, 82, 95][GameState.biome_index]
	# Короткие связки перемежаются более свободными прыжками.
	var gap := random.randi_range(shortest, longest)
	if absi(gap - previous_gap) < 12:
		gap = longest if previous_gap < (shortest + longest) / 2.0 else shortest
	previous_gap = gap
	return gap


func _spawn_row() -> void:
	if row < TUTORIAL_CENTERS.size():
		route_x = TUTORIAL_CENTERS[row]
		_add_roof(RoofPlatform.Kind.NORMAL, Vector2(route_x, roof_y))
		return

	var target_x := random.randf_range(-ROUTE_EDGE, ROUTE_EDGE)
	if random.randf() < 0.20:
		target_x = clampf(route_x + random.randf_range(-60.0, 60.0), -ROUTE_EDGE, ROUTE_EDGE)
	# Основная опора остаётся достижимой даже между двумя движущимися крышами.
	route_x = move_toward(route_x, target_x, MAX_ROUTE_STEP)
	var kind := _roll_roof()
	var roof := _add_roof(kind, Vector2(route_x, roof_y), random.randf_range(0.73, 1.03))
	var shortcut: RoofPlatform
	var first_fork := row == TUTORIAL_CENTERS.size()
	var second_fork := row == TUTORIAL_CENTERS.size() + 1
	if first_fork or second_fork or random.randf() < 0.52:
		var spring := first_fork or (not second_fork and random.randf() < 0.32)
		var alternate_kind := RoofPlatform.Kind.SPRING if spring else RoofPlatform.Kind.NORMAL
		var reach := random.randf_range(172.0, 252.0)
		var direction := -1.0 if route_x > 0.0 else 1.0
		if absf(route_x) < 32.0 and random.randf() < 0.5:
			direction = -direction
		var fork_x := clampf(route_x + direction * reach, -277.0, 277.0)
		var fork_y := roof_y + random.randf_range(-18.0, 27.0)
		shortcut = _add_roof(alternate_kind, Vector2(fork_x, fork_y), random.randf_range(0.49, 0.69), true)

	var altitude := -roof_y
	var map_height := map_floor_y - roof_y
	if GameState.biome_index == 0 and row == TUTORIAL_CENTERS.size() + 1 and shortcut != null:
		_add_enemy(shortcut, PaperWisp.Species.WISP)
	elif map_height >= 800.0:
		since_enemy += 1
		if since_enemy >= 5 or (since_enemy >= 3 and random.randf() < enemy_chance):
			since_enemy = 0
			var host := shortcut if shortcut != null and shortcut.kind == RoofPlatform.Kind.NORMAL else roof
			_add_enemy(host, _next_enemy(altitude))

	if altitude >= next_pickup:
		next_pickup += 3000.0
		var pickup_roof := shortcut if shortcut != null else roof
		_add_pickup(pickup_roof.position + Vector2(20.0, -59.0))
	if altitude >= next_portal:
		next_portal += random.randf_range(3500.0, 5600.0)
		_add_portal((shortcut if shortcut != null else roof).position + Vector2(0, -78))


func _roll_roof() -> RoofPlatform.Kind:
	var roll := random.randf()
	var can_break := not previous_was_breakable
	previous_was_breakable = roll >= 0.74 and roll < 0.86 and can_break
	if roll >= 0.86:
		return RoofPlatform.Kind.SPRING
	if previous_was_breakable:
		return RoofPlatform.Kind.BREAKABLE
	if roll >= 0.57 and roll < 0.74:
		return RoofPlatform.Kind.MOVING
	return RoofPlatform.Kind.NORMAL


func _next_enemy(altitude: float) -> PaperWisp.Species:
	var options: Array[PaperWisp.Species] = [PaperWisp.Species.WISP, PaperWisp.Species.MOTH, PaperWisp.Species.BUD]
	if altitude >= 2100.0:
		options.append(PaperWisp.Species.KITE)
	# Каждый доступный вид появляется до начала следующего круга.
	var unseen := options.filter(func(species: PaperWisp.Species) -> bool:
		return not seen_enemy_species.has(species)
	)
	if unseen.is_empty():
		seen_enemy_species.clear()
		options.erase(last_enemy)
		unseen = options
	last_enemy = unseen[random.randi_range(0, unseen.size() - 1)]
	seen_enemy_species.append(last_enemy)
	return last_enemy


func _add_roof(kind: RoofPlatform.Kind, at: Vector2, width_ratio: float = 1.0, side_route: bool = false) -> RoofPlatform:
	var roof: RoofPlatform
	if pool[kind].is_empty():
		roof = ROOFS[kind].instantiate() as RoofPlatform
		world.add_child(roof)
		roof.platform_broken.connect(_reclaim_roof)
	else:
		roof = pool[kind].pop_back() as RoofPlatform
	var phase := random.randf_range(0.0, TAU)
	roof.place(at, motion_multiplier, phase, width_ratio, side_route)
	roofs.append(roof)
	return roof


func _add_enemy(roof: RoofPlatform, species: PaperWisp.Species = PaperWisp.Species.WISP) -> void:
	var enemy := WISP.instantiate() as PaperWisp
	world.add_child(enemy)
	enemy.place(roof, motion_multiplier, species)
	player.add_collision_exception_with(enemy)
	enemy.add_collision_exception_with(player)
	enemies.append(enemy)


func _add_portal(at: Vector2) -> void:
	var portal := PORTAL.instantiate() as Area2D
	portal.set("destination", (GameState.biome_index + random.randi_range(1, GameState.BIOMES.size() - 1)) % GameState.BIOMES.size())
	world.add_child(portal)
	portal.position = at
	portal.entered.connect(_on_portal_entered, CONNECT_DEFERRED)
	portals.append(portal)


func _on_portal_entered(portal: Area2D) -> void:
	if dead or not is_instance_valid(portal) or not portals.has(portal):
		return
	var destination: int = portal.destination
	for previous in portals:
		previous.queue_free()
	portals.clear()
	for pickup in pickups:
		pickup.queue_free()
	pickups.clear()
	for roof in roofs.duplicate():
		_reclaim_roof(roof)

	GameState.change_biome(destination)
	GameState.award(250)
	player.position.x = 0.0
	player.velocity.x = 0.0
	player.launch()
	map_floor_y = player.position.y + Courier.FEET + 6.0
	roof_y = map_floor_y
	row = 0
	route_x = 0.0
	previous_was_breakable = false
	next_pickup = -map_floor_y + 900.0
	next_portal = -map_floor_y + random.randf_range(3000.0, 5200.0)
	_ensure_roofs()
	fx.burst(player.position, Color("#f0c7ff"), 2.0)
	hud.show_biome()


func _add_pickup(at: Vector2) -> void:
	var pickup := CHARGE.instantiate() as LiftCharge
	world.add_child(pickup)
	pickup.position = at
	pickup.body_entered.connect(_on_pickup_entered.bind(pickup))
	pickups.append(pickup)


func _reclaim_roof(roof: RoofPlatform) -> void:
	for enemy in enemies.duplicate():
		if enemy.roof == roof:
			_remove_enemy(enemy)
	roofs.erase(roof)
	roof.reclaim()
	if pool[roof.kind].size() < DORMANT_ROOFS_PER_KIND:
		pool[roof.kind].append(roof)
	else:
		roof.queue_free()


func _recycle_below(bottom: float) -> void:
	for roof in roofs.duplicate():
		if roof.position.y > bottom:
			_reclaim_roof(roof)
	for pickup in pickups.duplicate():
		if pickup.position.y > bottom:
			pickups.erase(pickup)
			pickup.queue_free()


func _defeat(enemy: PaperWisp) -> void:
	player.position.y = minf(player.position.y, enemy.position.y - PaperWisp.CONTACT_HALF_HEIGHT - Courier.FEET)
	player.launch()
	GameState.award(50, 1)
	fx.burst(enemy.position, enemy.pigment().lightened(0.16), 1.4)
	shake = SHAKE_DURATION
	_remove_enemy(enemy)


func _remove_enemy(enemy: PaperWisp) -> void:
	enemies.erase(enemy)
	enemy.hide()
	enemy.collision_layer = 0
	enemy.queue_free()


func _on_landed(roof: RoofPlatform) -> void:
	fx.burst(player.position + Vector2(0, Courier.FEET), roof.top_color().lightened(0.22))
	if roof.kind == RoofPlatform.Kind.SPRING:
		GameState.award(10)


func _on_boosted() -> void:
	fx.burst(player.position, Color("#fde047"), 2.0)
	shake = SHAKE_DURATION


func _on_pickup_entered(body: Node2D, pickup: LiftCharge) -> void:
	if dead or body != player or not pickups.has(pickup):
		return
	GameState.award(100, 1)
	fx.burst(pickup.position, Color("#fde047"), 1.35)
	pickups.erase(pickup)
	pickup.hide()
	pickup.queue_free()


func _update_difficulty() -> void:
	var tier := floori(GameState.max_height / 5000.0)
	if tier == difficulty_tier:
		return
	difficulty_tier = tier
	motion_multiplier = minf(2.2, pow(1.08, tier))
	enemy_chance = minf(0.35, 0.20 + tier * 0.05)
	for roof in roofs:
		roof.motion_speed = motion_multiplier
	for enemy in enemies:
		enemy.speed_scale = motion_multiplier


func _update_camera(delta: float) -> void:
	var dead_margin := get_viewport_rect().size.y * 0.10
	camera_goal = minf(camera_goal, player.position.y - dead_margin)
	camera.position.y = lerpf(camera.position.y, camera_goal, minf(delta * 6.0, 1.0))
	shake = maxf(0.0, shake - delta)
	camera.offset = Vector2.ZERO
	if shake > 0.0:
		camera.offset = Vector2.from_angle(random.randf_range(0.0, TAU)) * (2.0 * shake / SHAKE_DURATION)


func _update_death_zone() -> void:
	var viewport_size := get_viewport_rect().size
	death_zone.position.y = camera.position.y + viewport_size.y * 0.75
	var shape := $DeathZone/CollisionShape2D.shape as RectangleShape2D
	shape.size.x = viewport_size.x + 200.0


func _on_death_zone_entered(body: Node2D) -> void:
	if body == player and player.position.y + Courier.FEET >= death_zone.position.y:
		_end_run()


func _end_run() -> void:
	if dead:
		return
	dead = true
	player.clear_touch()
	GameState.finish_run()
	SceneRouter.go(SceneRouter.RESULTS)


func _set_paused() -> void:
	if dead or SceneRouter.transitioning:
		return
	player.clear_touch()
	player.boost_requested = false
	var paused := not get_tree().paused
	hud.show_pause(paused)
	get_tree().paused = paused


func _leave_run() -> void:
	dead = true
	GameState.finish_run()
	SceneRouter.go(SceneRouter.MENU)
