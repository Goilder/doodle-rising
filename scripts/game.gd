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
const ThrownLetter := preload("res://scripts/thrown_letter.gd")
const DORMANT_ROOFS_PER_KIND := 6
const TUTORIAL_CENTERS := [0.0, 28.0, -60.0, 48.0, 113.0]
const ROUTE_EDGE := 252.0
const MAX_ROUTE_STEP := 174.0
const SHAKE_DURATION := 0.10
const THROW_COOLDOWN := 0.32
const AIM_RANGE := 470.0

enum RouteItem { NONE, LETTER, MAILBOX, CHARGE, PORTAL }

@onready var player: Courier = $World/Courier
@onready var camera: Camera2D = $Camera
@onready var world: Node2D = $World
@onready var death_zone: Area2D = $DeathZone
@onready var fx = $FlightFx
@onready var hud = $Hud
@onready var mail = $World/Mail

var random := RandomNumberGenerator.new()
var roofs: Array[RoofPlatform] = []
var pool: Array[Array] = [[], [], [], []]
var enemies: Array[PaperWisp] = []
var pickups: Array[LiftCharge] = []
var portals: Array[Area2D] = []
var thrown_letters: Array[ThrownLetter] = []
var throw_requested := false
var throw_cooldown := 0.0
var item_rejoin_row := -1
var next_portal := 0.0
var map_floor_y := 0.0
var row := 0
var roof_y := 0.0
var route_x := 0.0
var next_pickup := 3000.0
var since_enemy := 0
var intro_enemy_pending := true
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
	player.touch_on_field = hud.is_game_surface
	player.throw_tapped.connect(_request_throw)
	hud.menu_pressed.connect(_leave_run)
	mail.status_changed.connect(hud.show_mail_status)
	mail.delivered.connect(func(at: Vector2) -> void: fx.burst(at, Color("#f7d795"), 1.4))
	death_zone.body_entered.connect(_on_death_zone_entered)
	_ensure_roofs()
	_update_death_zone()
	hud.refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo() and not dead:
		_set_paused()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(GameState.THROW_ACTION) and not event.is_echo():
		_request_throw()
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
			and event.device != InputEvent.DEVICE_ID_EMULATION and hud.is_game_surface(event.position)):
		_request_throw()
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
	for enemy in enemies:
		enemy.advance(delta, player.position.x)
	_advance_throws(delta)
	for enemy in enemies.duplicate():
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
	mail.advance(player.position.y, death_zone.position.y + 180.0, row)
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
	var longest: int = [152, 145, 156][GameState.biome_index]
	var shortest: int = [112, 108, 116][GameState.biome_index]
	# Короткие связки перемежаются более свободными прыжками.
	var gap := random.randi_range(shortest, longest)
	if absi(gap - previous_gap) < 12:
		gap = longest if previous_gap < (shortest + longest) / 2.0 else shortest
	previous_gap = gap
	return gap


func _spawn_row() -> void:
	var rejoin := row == item_rejoin_row
	if rejoin:
		mail.defer_row(row)
	var item := RouteItem.NONE if rejoin else _item_for_row()
	var item_side := -1.0 if route_x >= 0.0 else 1.0
	var tutorial := row < TUTORIAL_CENTERS.size()
	var target_x := float(TUTORIAL_CENTERS[row]) if tutorial else random.randf_range(-ROUTE_EDGE, ROUTE_EDGE)
	if rejoin:
		target_x = random.randf_range(-24.0, 24.0)
	elif item != RouteItem.NONE:
		target_x = -item_side * random.randf_range(42.0, 112.0)
	elif not tutorial and random.randf() < 0.20:
		target_x = clampf(route_x + random.randf_range(-60.0, 60.0), -ROUTE_EDGE, ROUTE_EDGE)

	# Возврат с боковой платформы идёт через спокойную опору возле центра.
	route_x = move_toward(route_x, target_x, MAX_ROUTE_STEP)
	var safe_roof := tutorial or rejoin or item != RouteItem.NONE
	var kind := RoofPlatform.Kind.NORMAL if safe_roof else _roll_roof()
	if safe_roof:
		previous_was_breakable = false
	var span := 1.0 if safe_roof else random.randf_range(0.73, 1.03)
	var roof := _add_roof(kind, Vector2(route_x, roof_y), span)
	if item != RouteItem.NONE:
		_spawn_item_branch(item, item_side)
		item_rejoin_row = row + 1
		return
	if tutorial or rejoin:
		return

	var first_enemy_row := intro_enemy_pending and row >= TUTORIAL_CENTERS.size() + 2
	var shortcut: RoofPlatform
	if first_enemy_row or random.randf() < 0.52:
		var alternate_kind := RoofPlatform.Kind.SPRING if not first_enemy_row and random.randf() < 0.32 else RoofPlatform.Kind.NORMAL
		var span_side := random.randf_range(0.49, 0.69)
		var drift := roof.motion_span if kind == RoofPlatform.Kind.MOVING else 0.0
		var minimum := RoofPlatform.HALF_WIDTH * (span + span_side) + drift + 24.0
		var reach := maxf(random.randf_range(200.0, 253.0), minimum)
		var direction := -1.0 if route_x >= 0.0 else 1.0
		var fork_x := clampf(route_x + direction * reach, -277.0, 277.0)
		var fork_y := roof_y + random.randf_range(-12.0, 21.0)
		shortcut = _add_roof(alternate_kind, Vector2(fork_x, fork_y), span_side, true)

	var map_height := map_floor_y - roof_y
	if first_enemy_row and shortcut != null:
		_add_enemy(shortcut, PaperWisp.Species.WISP, false)
		intro_enemy_pending = false
	elif not intro_enemy_pending and map_height >= 800.0:
		since_enemy += 1
		if since_enemy >= 5 or (since_enemy >= 3 and random.randf() < enemy_chance):
			var host := shortcut if shortcut != null and shortcut.kind == RoofPlatform.Kind.NORMAL else roof
			_add_enemy(host, _next_enemy(-roof_y))


func _item_for_row() -> RouteItem:
	if mail.wants_letter(row):
		return RouteItem.LETTER
	if mail.wants_box(row):
		return RouteItem.MAILBOX
	if row < TUTORIAL_CENTERS.size():
		return RouteItem.NONE
	if -roof_y >= next_portal:
		return RouteItem.PORTAL
	if -roof_y >= next_pickup:
		return RouteItem.CHARGE
	return RouteItem.NONE


func _spawn_item_branch(item: RouteItem, side: float) -> void:
	var at := Vector2(side * random.randf_range(236.0, 260.0), roof_y - 23.0)
	var kind := RoofPlatform.Kind.SPRING if item == RouteItem.LETTER else RoofPlatform.Kind.NORMAL
	var landing := _add_roof(kind, at, random.randf_range(0.58, 0.67), true)
	match item:
		RouteItem.LETTER:
			mail.place_letter(landing, row)
		RouteItem.MAILBOX:
			mail.place_box(landing, row)
		RouteItem.CHARGE:
			next_pickup = -roof_y + 3000.0
			_add_pickup(at + Vector2(0, -59))
		RouteItem.PORTAL:
			next_portal = -roof_y + random.randf_range(3500.0, 5600.0)
			_add_portal(at + Vector2(0, -69))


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
	if altitude >= 1550.0:
		options.append(PaperWisp.Species.LANTERN)
	if altitude >= 2050.0:
		options.append(PaperWisp.Species.KITE)
		options.append(PaperWisp.Species.SHELL)
	if altitude >= 2700.0:
		options.append(PaperWisp.Species.GLIDER)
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


func _add_enemy(roof: RoofPlatform, species: PaperWisp.Species = PaperWisp.Species.WISP, can_roam := true) -> void:
	var enemy := WISP.instantiate() as PaperWisp
	world.add_child(enemy)
	var roam_seed := random.randi() if can_roam else -1
	enemy.place(roof, motion_multiplier, species, roam_seed)
	player.add_collision_exception_with(enemy)
	enemy.add_collision_exception_with(player)
	enemies.append(enemy)
	since_enemy = 0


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
	since_enemy = 0
	route_x = 0.0
	previous_was_breakable = false
	item_rejoin_row = -1
	for paper in thrown_letters:
		paper.queue_free()
	thrown_letters.clear()
	throw_requested = false
	next_pickup = -map_floor_y + 900.0
	next_portal = -map_floor_y + random.randf_range(3000.0, 5200.0)
	mail.start_map()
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


func _request_throw() -> void:
	if not dead and not get_tree().paused and throw_cooldown <= 0.0:
		throw_requested = true


func _advance_throws(delta: float) -> void:
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	if throw_requested:
		var paper := ThrownLetter.new()
		world.add_child(paper)
		paper.launch(player.position, player.art.facing, _aim_target())
		thrown_letters.append(paper)
		throw_cooldown = THROW_COOLDOWN
		throw_requested = false
	for paper: ThrownLetter in thrown_letters.duplicate():
		paper.advance(delta)
		var struck: PaperWisp
		var earliest := INF
		for enemy in enemies:
			var contact := paper.hit_time(enemy)
			if contact < earliest:
				struck = enemy
				earliest = contact
		if struck != null:
			fx.burst(struck.position, Color("#f5d9b4"), 0.85)
			if not struck.absorbs_letter():
				GameState.award(25)
				_remove_enemy(struck)
		if struck != null or paper.age >= ThrownLetter.LIFETIME:
			paper.queue_free()
			thrown_letters.erase(paper)


func _aim_target() -> PaperWisp:
	var best: PaperWisp
	var best_score := INF
	var bounds := get_viewport_rect()
	var canvas := get_canvas_transform()
	for enemy in enemies:
		var offset := enemy.position - player.position
		var distance := offset.length()
		if distance > AIM_RANGE or not bounds.has_point(canvas * enemy.global_position):
			continue
		var behind := maxf(0.0, -offset.x * player.art.facing)
		var below := maxf(0.0, offset.y)
		var aim_score := distance + behind * 0.22 + below * 0.55
		if aim_score < best_score:
			best = enemy
			best_score = aim_score
	return best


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
	throw_requested = false
	var paused := not get_tree().paused
	hud.show_pause(paused)
	get_tree().paused = paused


func _leave_run() -> void:
	dead = true
	GameState.finish_run()
	SceneRouter.go(SceneRouter.MENU)
