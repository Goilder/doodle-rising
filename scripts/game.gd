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
const Contract := preload("res://scripts/flight_contract.gd")
const World := preload("res://scripts/world_style.gd")
const PaperMail := preload("res://scripts/paper_mail.gd")
const Skins := preload("res://scripts/courier_skins.gd")
const FlightWeather := preload("res://scripts/flight_weather.gd")
const DORMANT_ROOFS_PER_KIND := 6
const FIRST_FLIGHT_SAFE_ROWS := 10
const FIRST_FLIGHT_GRACE := 40.0
const COMBAT_GRACE := 5.0
const FIRST_FLIGHT_BOOST_HEIGHT := 1800.0
const FIRST_FLIGHT_BREAK_HEIGHT := 2500.0
const ROUTE_EDGE := 296.0
const MAIN_ROOF_WIDTH_RATIO := 0.70
const MAIL_STEP_WIDTH_RATIO := 0.52
const BRANCH_REACH := 320.0
const ROOF_CLEARANCE_Y := 100.0
const ROOF_CLEARANCE_X := 54.0
const SHAKE_DURATION := 0.10
const THROW_COOLDOWN := 0.32
const AIM_RANGE := 470.0
const MANUAL_AIM_RANGE := 540.0
const AIM_MOUSE_RADIUS := 36.0
const AIM_TOUCH_RADIUS := 48.0

enum RouteItem { NONE, LETTER, MAILBOX, CHARGE, PORTAL, MAIL_PORTAL, LOCAL_BOOST }

@onready var player: Courier = $World/Courier
@onready var camera: Camera2D = $Camera
@onready var world: Node2D = $World
@onready var death_zone: Area2D = $DeathZone
@onready var fx = $FlightFx
@onready var hud = $Hud
@onready var mail: PaperMail = $World/Mail
@onready var weather: FlightWeather = $Atmosphere/Weather

var random := RandomNumberGenerator.new()
var roofs: Array[RoofPlatform] = []
var pool: Array[Array] = [[], [], [], []]
var enemies: Array[PaperWisp] = []
var pickups: Array[LiftCharge] = []
var portals: Array[ThemePortal] = []
var visited_worlds: Array[int] = []
var previous_portal_world := -1
var thrown_letters: Array[ThrownLetter] = []
var throw_requested := false
var throw_windup := 0.0
var nominated_enemy: PaperWisp
var selected_enemy: PaperWisp
var throw_cooldown := 0.0
var item_rejoin_row := -1
var next_portal := 0.0
var map_floor_y := 0.0
var row := 0
var roof_y := 0.0
var route_x := 0.0
var recent_route_x: Array[float] = []
var route_drift := 0.0
var next_pickup := 3000.0
var next_local_boost := 950.0
var since_enemy := 0
var intro_enemy_pending := true
var first_flight := false
var safe_roof: RoofPlatform
var combat_grace_until := 0.0
var motion_multiplier := 1.0
var enemy_chance := 0.20
var difficulty_tier := 0
var elapsed := 0.0
var shake := 0.0
var camera_goal := 0.0
var dead := false
var previous_fork_was_breakable := false
var previous_gap := 105
var gap_rhythm := -1
var same_gap_count := 0
var previous_stretch_aspect: Window.ContentScaleAspect
var last_enemy := PaperWisp.Species.WISP
var seen_enemy_species: Array[PaperWisp.Species] = [PaperWisp.Species.WISP]


func _enter_tree() -> void:
	var window := get_tree().root
	previous_stretch_aspect = window.content_scale_aspect
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH


func _exit_tree() -> void:
	get_tree().root.content_scale_aspect = previous_stretch_aspect


func _ready() -> void:
	GameState.start_run()
	visited_worlds.append(GameState.biome_index)
	weather.enter_world(GameState.biome_index)
	weather.notice.connect(hud.show_weather_notice)
	random.randomize()
	first_flight = GameState.flight_contract.kind == Contract.Kind.FIRST_LETTER
	intro_enemy_pending = GameState.biome_index == World.Place.CITY
	if not intro_enemy_pending:
		since_enemy = 2
	if GameState.flight_contract.kind == Contract.Kind.RELICS:
		next_local_boost = 680.0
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
	player.throw_tapped.connect(func(at: Vector2) -> void: _request_throw(at, AIM_TOUCH_RADIUS))
	hud.menu_pressed.connect(_leave_run)
	mail.status_changed.connect(hud.show_mail_status)
	mail.contract_status_changed.connect(hud.show_contract_status)
	mail.cargo_changed.connect(_refresh_mail_steps)
	mail.delivered.connect(func(at: Vector2) -> void:
		fx.burst(at, Color("#f7d795"), 1.4)
		AudioManager.cue(AudioManager.Cue.DELIVERY)
	)
	mail.holiday_skin_earned.connect(func(id: String) -> void:
		hud.show_location_notice("Новый облик · %s" % Skins.CATALOG[id]["name"])
	)
	_ensure_roofs()
	_update_death_zone()
	hud.refresh()
	hud.show_contract_status(GameState.flight_contract.status())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo() and not dead:
		_set_paused()
		get_viewport().set_input_as_handled()
	elif (event is InputEventKey and event.pressed and not event.is_echo()
			and (event.physical_keycode == KEY_TAB or event.keycode == KEY_TAB)):
		_cycle_target(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(GameState.THROW_ACTION) and not event.is_echo():
		_request_throw()
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
			and event.device != InputEvent.DEVICE_ID_EMULATION and hud.is_game_surface(event.position)):
		_request_throw(event.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		player.clear_touch()
		_cancel_queued_throw()


func _physics_process(delta: float) -> void:
	if dead:
		return
	elapsed += delta
	if weather.advance(delta, not _first_flight_protected()):
		var chance := weather.slick_chance()
		for roof in roofs:
			roof.set_slippery(roof.slick_roll < chance)
	for roof in roofs.duplicate():
		roof.advance(delta)
	player.step(delta, weather.gust, weather.gravity_scale)
	if player.wrapped_this_step:
		fx.clear_trail()
	for enemy in enemies:
		enemy.advance(delta, player.position.x)
	if is_instance_valid(selected_enemy) and not _is_manual_target(selected_enemy):
		_select_enemy(null)
	_advance_throws(delta)
	for enemy in enemies.duplicate():
		match enemy.contact_with(player):
			1:
				_defeat(enemy)
			-1:
				if not player.survives_contact():
					if _recover_first_flight():
						return
					player.art.play(PaperArt.Gesture.HIT)
					_end_run("Столкновение с врагом · %s" % PaperWisp.NAMES[enemy.species])
					return

	GameState.update_height(maxf(0.0, -player.position.y - Courier.FEET))
	if GameState.flight_contract.kind == Contract.Kind.HEIGHT:
		var climb := floori(maxf(0.0, map_floor_y - player.position.y - Courier.FEET) / 50.0) * 50
		if climb > GameState.flight_contract.progress:
			_record_objective(Contract.Kind.HEIGHT, climb)
	_update_difficulty()
	_update_camera(delta)
	_update_death_zone()
	if player.position.y + Courier.FEET >= death_zone.position.y:
		if not _recover_first_flight():
			_end_run("Курьер упал ниже крыш")
		return
	_ensure_roofs()
	_recycle_below(death_zone.position.y + 180.0)
	var mail_portal := mail.post_portal
	mail.advance(player.position.y, death_zone.position.y + 180.0, row, delta)
	if is_instance_valid(mail_portal) and mail.post_portal != mail_portal:
		portals.erase(mail_portal)
		mail_portal.queue_free()
	for portal in portals.duplicate():
		if portal.position.y > death_zone.position.y + 180.0:
			portals.erase(portal)
			portal.queue_free()
	fx.advance(delta, player.position + Vector2(0, 12), player.trail_time > 0.0, player.velocity.y < -100.0)
	hud.refresh()
	hud.guide(elapsed)
	_teach_combat()
	_update_mail_pointer()


func _ensure_roofs() -> void:
	var top := minf(camera_goal, player.position.y) - get_viewport_rect().size.y * 0.84
	while roof_y > top:
		_spawn_row()
		roof_y -= _next_gap()
		row += 1


func _next_gap() -> int:
	var gap_range: Vector2i = World.WORLDS[GameState.biome_index]["gap"]
	if first_flight and row < FIRST_FLIGHT_SAFE_ROWS:
		previous_gap = random.randi_range(gap_range.x, gap_range.y)
		return previous_gap
	var rhythm := random.randi_range(0, 2)
	if rhythm == gap_rhythm and same_gap_count >= 2:
		rhythm = posmod(rhythm + random.randi_range(1, 2), 3)
	same_gap_count = same_gap_count + 1 if rhythm == gap_rhythm else 1
	gap_rhythm = rhythm
	var gap_limit := 166 if float(weather.profile["gravity"]) > 1.0 else 172
	match rhythm:
		0: previous_gap = random.randi_range(maxi(101, gap_range.x - 11), gap_range.x + 7)
		1: previous_gap = random.randi_range(gap_range.x + 10, gap_range.y - 5)
		2: previous_gap = random.randi_range(gap_range.y - 1, mini(gap_limit, gap_range.y + 16))
	return previous_gap


func _route_target_x(max_step: float, learning: bool, can_wrap: bool) -> float:
	var period := player.horizontal_period()
	var min_step := minf(103.0 if learning else 122.0, max_step * 0.73)
	var preferred_step := random.randf_range(min_step, max_step)
	var wants_edge := can_wrap and random.randf() < 0.42
	var previous_wrap := recent_route_x.size() > 1 and absf(route_x - recent_route_x[1]) > period * 0.5
	var wants_wrap := wants_edge and not previous_wrap and absf(route_x) > 205.0 and random.randf() < 0.62
	var direction := -1.0 if route_x > 0.0 else 1.0
	var best := clampf(route_x + direction * preferred_step, -ROUTE_EDGE, ROUTE_EDGE)
	var best_score := -INF
	for index in 22:
		var x := lerpf(-ROUTE_EDGE, ROUTE_EDGE, (index + random.randf()) / 22.0)
		var direct := absf(x - route_x)
		var wraps := can_wrap and direct > period * 0.5
		var distance := period - direct if wraps else direct
		if distance < min_step or distance > max_step:
			continue
		var rank := random.randf_range(0.0, 25.0) - absf(distance - preferred_step) * 0.54
		for old_x in recent_route_x:
			rank -= maxf(0.0, 85.0 - absf(x - old_x)) * 0.73
		if wants_edge:
			rank += absf(x) * 0.18
		if wraps:
			rank += 103.0 if wants_wrap else -39.0
		if rank > best_score:
			best_score = rank
			best = x
	return best


func _main_jump_reach() -> float:
	return minf(310.0, _jump_reach(previous_gap))


func _jump_reach(gap: float) -> float:
	var speed := -Courier.JUMP_VELOCITY
	var gravity := Courier.GRAVITY * maxf(1.0, float(weather.profile["gravity"]))
	var run_speed := Courier.RUN_SPEED - float(weather.profile["wind"])
	var height_term := maxf(0.0, speed * speed - 2.0 * gravity * gap)
	var available_time := (speed + sqrt(height_term)) / gravity - 0.055
	var acceleration_loss := run_speed * run_speed / (2.0 * Courier.ACCEL)
	return available_time * run_speed - acceleration_loss


func _branch_position(main: RoofPlatform, preferred: float, span: float) -> Vector2:
	var motion := main.motion_span if main.kind == RoofPlatform.Kind.MOVING else 0.0
	var reach := minf(BRANCH_REACH, _jump_reach(61.0) - motion)
	var left := maxf(-ROUTE_EDGE, main.home_x - reach)
	var right := minf(ROUTE_EDGE, main.home_x + reach)
	var best := Vector2.INF
	var best_cost := INF
	for index in 23:
		var x := clampf(preferred, left, right) if index == 0 else lerpf(left, right, (index - 1 + random.randf()) / 22.0)
		# Side landings sit below the main roof so they cannot crowd the next mandatory jump.
		var candidate := Vector2(x, main.position.y + random.randf_range(34.0, 61.0))
		if not _has_roof_clearance(candidate, span):
			continue
		var cost := absf(x - preferred) + random.randf_range(0.0, 22.0)
		if cost < best_cost:
			best_cost = cost
			best = candidate
	return best


func _has_roof_clearance(at: Vector2, span: float) -> bool:
	var half_width := minf(RoofPlatform.HALF_WIDTH * span, RoofPlatform.OUTER_EDGE - absf(at.x))
	for existing in roofs:
		var height_delta := absf(at.y - existing.position.y)
		if height_delta >= ROOF_CLEARANCE_Y:
			continue
		var motion := existing.motion_span if existing.kind == RoofPlatform.Kind.MOVING else 0.0
		var edge_gap := absf(at.x - existing.home_x) - half_width - RoofPlatform.HALF_WIDTH * existing.width_ratio - motion
		var clearance := ROOF_CLEARANCE_X * (1.0 - height_delta / ROOF_CLEARANCE_Y)
		if edge_gap < clearance:
			return false
	return true


func _spawn_row() -> void:
	var rejoin := row == item_rejoin_row
	if rejoin:
		mail.defer_row(row)
	var item := RouteItem.NONE if rejoin else _item_for_row()
	var mail_step := item == RouteItem.NONE and mail.wants_mail_step(row)
	var opening := row < 2
	var learning := first_flight and row < FIRST_FLIGHT_SAFE_ROWS
	var first_enemy_row := intro_enemy_pending and row >= PaperMail.FIRST_LETTER_ROW + 2 and not learning
	var stable_row := (opening or rejoin or mail_step or item != RouteItem.NONE
		or first_enemy_row or (first_flight and intro_enemy_pending))
	var rolled_kind := RoofPlatform.Kind.NORMAL if stable_row else _roll_roof()
	if stable_row:
		previous_fork_was_breakable = false
	# Ломающаяся крыша ведёт по боковой ветке. У основного ряда всегда есть постоянная опора.
	var optional_roof := rolled_kind in [RoofPlatform.Kind.BREAKABLE, RoofPlatform.Kind.SPRING]
	var kind := RoofPlatform.Kind.NORMAL if optional_roof else rolled_kind
	var span := MAIN_ROOF_WIDTH_RATIO * (1.0 if stable_row else random.randf_range(0.73, 1.03))
	var moving_margin := RoofPlatform.MOTION_AMPLITUDE if kind == RoofPlatform.Kind.MOVING else 0.0
	var max_step := _main_jump_reach() - route_drift - moving_margin
	if learning:
		max_step = minf(max_step, 174.0)
	var can_wrap := not (opening or learning or rejoin or mail_step or item != RouteItem.NONE or first_enemy_row)
	route_x = 0.0 if row == 0 else _route_target_x(max_step, learning, can_wrap)
	recent_route_x.push_front(route_x)
	if recent_route_x.size() > 4:
		recent_route_x.pop_back()
	var roof := _add_roof(kind, Vector2(route_x, roof_y), span)
	if kind == RoofPlatform.Kind.NORMAL and not stable_row:
		_set_roof_surface(roof)
	route_drift = roof.motion_span if kind == RoofPlatform.Kind.MOVING else 0.0
	if row == 0 and first_flight:
		safe_roof = roof
	if item != RouteItem.NONE:
		var guided := (item in [RouteItem.LETTER, RouteItem.MAILBOX]
			and first_flight and not GameState.flight_contract.completed)
		var destination := item in [RouteItem.MAILBOX, RouteItem.MAIL_PORTAL]
		var preferred := mail.destination_x if destination else _branch_start_x(guided)
		var branch_span := 0.73 if guided else random.randf_range(0.53, 0.66)
		var branch := _branch_position(roof, preferred, branch_span)
		if branch == Vector2.INF:
			mail.defer_row(row)
		else:
			_spawn_item_branch(item, branch, branch_span, guided)
			item_rejoin_row = row + 1
		return
	if mail_step:
		var branch := _branch_position(roof, mail.step_x(row), MAIL_STEP_WIDTH_RATIO)
		if branch != Vector2.INF:
			var folded := _add_roof(RoofPlatform.Kind.NORMAL, branch, MAIL_STEP_WIDTH_RATIO, true)
			folded.set_mail_step(mail.route_id, mail.carrying)
		return
	if opening or rejoin or learning:
		return

	var shortcut: RoofPlatform
	if first_enemy_row or optional_roof or random.randf() < 0.22:
		var alternate_kind := rolled_kind if optional_roof else RoofPlatform.Kind.NORMAL
		if not optional_roof and not first_enemy_row and _boost_routes_ready() and random.randf() < 0.17:
			alternate_kind = RoofPlatform.Kind.SPRING
		var span_side := random.randf_range(0.43, 0.61)
		var preferred := _branch_start_x(false)
		var branch := _branch_position(roof, preferred, span_side)
		if branch != Vector2.INF:
			shortcut = _add_roof(alternate_kind, branch, span_side, true)
			if alternate_kind == RoofPlatform.Kind.NORMAL and not first_enemy_row:
				_set_roof_surface(shortcut)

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
	if mail.wants_portal(row):
		return RouteItem.MAIL_PORTAL
	if row < PaperMail.FIRST_LETTER_ROW or mail.wants_mail_step(row):
		return RouteItem.NONE
	if first_flight and intro_enemy_pending:
		return RouteItem.NONE
	var contract := GameState.flight_contract
	var on_mail_portal_route := contract.kind == Contract.Kind.PORTAL and not contract.completed
	if -roof_y >= next_portal and not on_mail_portal_route:
		return RouteItem.PORTAL
	if -roof_y >= next_local_boost and _boost_routes_ready():
		return RouteItem.LOCAL_BOOST
	if -roof_y >= next_pickup:
		return RouteItem.CHARGE
	return RouteItem.NONE


func _branch_start_x(guided: bool) -> float:
	var side := -1.0 if route_x >= 0.0 else 1.0
	var distance := random.randf_range(189.0, 199.0) if guided else random.randf_range(236.0, 260.0)
	return side * distance


func _delivery_x(side: float, guided := false) -> float:
	var outer_edge := 228.0 if guided else 260.0
	var distance := random.randf_range(136.0, 183.0) if random.randf() < 0.40 else random.randf_range(190.0, outer_edge)
	return side * distance


func _spawn_item_branch(item: RouteItem, at: Vector2, span: float, guided: bool) -> void:
	var contract := GameState.flight_contract
	var kind := RoofPlatform.Kind.SPRING if item == RouteItem.LETTER else RoofPlatform.Kind.NORMAL
	var landing := _add_roof(kind, at, span, true)
	match item:
		RouteItem.LETTER:
			var distance := 3 if guided else random.randi_range(3, 5)
			if GameState.biome_index == World.Place.HOLIDAY:
				distance = random.randi_range(3, 4)
			var opposite := -1.0 if at.x >= 0.0 else 1.0
			mail.place_letter(landing, row, _delivery_x(opposite, guided), distance)
		RouteItem.MAILBOX:
			mail.place_box(landing, row)
		RouteItem.CHARGE:
			next_pickup = -roof_y + 3000.0
			_add_pickup(at + Vector2(0, -59))
		RouteItem.LOCAL_BOOST:
			var frequent := contract.kind == Contract.Kind.RELICS and not contract.completed
			next_local_boost = -roof_y + (650.0 if frequent else random.randf_range(930.0, 1420.0))
			_add_pickup(at + Vector2(0, -59), true)
		RouteItem.PORTAL:
			next_portal = -roof_y + random.randf_range(3500.0, 5600.0)
			_add_portal(at + Vector2(0, -69))
		RouteItem.MAIL_PORTAL:
			next_portal = maxf(next_portal, -roof_y + 3500.0)
			mail.track_portal(_add_portal(at + Vector2(0, -69), contract.reward_world()))


func _roll_roof() -> RoofPlatform.Kind:
	var weights := weather.roof_weights()
	var roll := random.randf()
	var break_height_reached := not first_flight or map_floor_y - roof_y >= FIRST_FLIGHT_BREAK_HEIGHT
	var can_break := not previous_fork_was_breakable and break_height_reached
	previous_fork_was_breakable = roll >= weights.z and roll < weights.z + weights.y and can_break
	if roll < weights.z and _boost_routes_ready():
		return RoofPlatform.Kind.SPRING
	if previous_fork_was_breakable:
		return RoofPlatform.Kind.BREAKABLE
	if roll >= weights.z + weights.y and roll < weights.z + weights.y + weights.x:
		return RoofPlatform.Kind.MOVING
	return RoofPlatform.Kind.NORMAL


func _boost_routes_ready() -> bool:
	return not first_flight or map_floor_y - roof_y >= FIRST_FLIGHT_BOOST_HEIGHT


func _next_enemy(altitude: float) -> PaperWisp.Species:
	var options: Array[PaperWisp.Species] = [PaperWisp.Species.WISP, PaperWisp.Species.MOTH, PaperWisp.Species.BUD]
	if first_flight:
		altitude = (altitude - 650.0) * 0.76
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


func _set_roof_surface(roof: RoofPlatform) -> void:
	if weather.roof_weights().w > 0.0:
		roof.slick_roll = weather.random.randf()
		roof.set_slippery(roof.slick_roll < weather.slick_chance())


func _refresh_mail_steps() -> void:
	player.art.holiday_mail = mail.holiday_cargo
	player.art.carrying_mail = mail.carrying
	for roof in roofs:
		if roof.mail_route >= 0:
			roof.set_mail_open(mail.carrying and roof.mail_route == mail.route_id)


func _add_enemy(roof: RoofPlatform, species: PaperWisp.Species = PaperWisp.Species.WISP, can_roam := true) -> void:
	var enemy := WISP.instantiate() as PaperWisp
	world.add_child(enemy)
	var roam_seed := random.randi() if can_roam else -1
	enemy.place(roof, motion_multiplier, species, roam_seed)
	player.add_collision_exception_with(enemy)
	enemy.add_collision_exception_with(player)
	enemies.append(enemy)
	since_enemy = 0


func _add_portal(at: Vector2, destination := -1) -> ThemePortal:
	if destination == -1:
		var unseen: Array[int] = []
		var alternatives: Array[int] = []
		for index in GameState.run_world_count():
			if index == GameState.biome_index:
				continue
			if not visited_worlds.has(index):
				unseen.append(index)
			if index != previous_portal_world:
				alternatives.append(index)
		var choices := unseen if not unseen.is_empty() else alternatives
		if choices.is_empty():
			return null
		destination = choices[random.randi_range(0, choices.size() - 1)]
	if destination < 0 or destination >= GameState.run_world_count() or destination == GameState.biome_index:
		return null
	var portal := PORTAL.instantiate() as ThemePortal
	portal.destination = destination
	portal.position = at
	world.add_child(portal)
	portal.entered.connect(_on_portal_entered, CONNECT_DEFERRED)
	portals.append(portal)
	return portal


func _on_portal_entered(portal: ThemePortal) -> void:
	if dead or not is_instance_valid(portal) or not portals.has(portal):
		return
	var destination: int = portal.destination
	if destination < 0 or destination >= GameState.run_world_count() or destination == GameState.biome_index:
		return
	var contract := GameState.flight_contract
	var on_mail_portal_route := contract.kind == Contract.Kind.PORTAL and not contract.completed
	if on_mail_portal_route and (portal != mail.post_portal or not mail.carrying):
		if portal == mail.post_portal:
			hud.show_mail_status("Портал откроется с письмом", true)
		return
	for previous in portals:
		previous.queue_free()
	portals.clear()
	for pickup in pickups:
		pickup.queue_free()
	pickups.clear()
	for roof in roofs.duplicate():
		_reclaim_roof(roof)

	previous_portal_world = GameState.biome_index
	if visited_worlds.size() == GameState.run_world_count():
		visited_worlds.clear()
		visited_worlds.append(previous_portal_world)
	if not visited_worlds.has(destination):
		visited_worlds.append(destination)
	GameState.change_biome(destination)
	weather.enter_world(destination)
	first_flight = false
	safe_roof = null
	GameState.award(250)
	player.position.x = 0.0
	player.velocity.x = 0.0
	player.slip_time = 0.0
	player.launch()
	player.art.play(PaperArt.Gesture.PORTAL)
	map_floor_y = player.position.y + Courier.FEET + 6.0
	roof_y = map_floor_y
	row = 0
	since_enemy = 0
	route_x = 0.0
	recent_route_x.clear()
	gap_rhythm = -1
	same_gap_count = 0
	route_drift = 0.0
	previous_gap = 105
	previous_fork_was_breakable = false
	item_rejoin_row = -1
	for paper in thrown_letters:
		paper.queue_free()
	thrown_letters.clear()
	_cancel_queued_throw()
	hud.mail_pointer.hide()
	next_pickup = -map_floor_y + 900.0
	next_local_boost = -map_floor_y + 1120.0
	next_portal = -map_floor_y + random.randf_range(3000.0, 5200.0)
	var destination_side := -1.0 if portal.position.x > 0.0 else 1.0
	mail.start_map(_delivery_x(destination_side), random.randi_range(3, 4))
	_ensure_roofs()
	fx.burst(player.position, Color("#f0c7ff"), 2.0)
	hud.show_biome()


func _add_pickup(at: Vector2, local_boost := false) -> void:
	var pickup := CHARGE.instantiate() as LiftCharge
	pickup.biome = GameState.biome_index
	pickup.local_boost = local_boost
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
		if roof == safe_roof and _first_flight_protected():
			continue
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
	_record_objective(Contract.Kind.PATROL)
	fx.burst(enemy.position, enemy.pigment().lightened(0.16), 1.4)
	shake = SHAKE_DURATION
	_remove_enemy(enemy)


func _request_throw(screen_at := Vector2.INF, aim_radius := AIM_MOUSE_RADIUS) -> void:
	if dead or get_tree().paused or throw_requested or throw_cooldown > 0.0:
		return
	throw_requested = true
	if screen_at == Vector2.INF:
		nominated_enemy = selected_enemy
	else:
		_select_enemy(null)
		nominated_enemy = _enemy_at(screen_at, aim_radius)
	if player.art.uses_rounded_model():
		var aimed := nominated_enemy if _is_manual_target(nominated_enemy) else _aim_target()
		var direction := 0.0 if aimed == null else aimed.position.x - player.position.x
		throw_windup = player.art.prepare_throw(direction)
		if throw_windup > 0.0:
			throw_cooldown = THROW_COOLDOWN


func _cancel_queued_throw() -> void:
	if throw_requested and throw_windup > 0.0:
		throw_cooldown = 0.0
		player.art.cancel_throw_preparation()
	throw_requested = false
	throw_windup = 0.0
	nominated_enemy = null


func _advance_throws(delta: float) -> void:
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	throw_windup = maxf(0.0, throw_windup - delta)
	if throw_requested and is_zero_approx(throw_windup):
		var target := nominated_enemy
		if _is_manual_target(target):
			target.mark_aimed()
		else:
			target = _aim_target()
		var paper := ThrownLetter.new()
		world.add_child(paper)
		player.art.play(PaperArt.Gesture.THROW)
		var facing := player.art.visible_facing()
		var origin := player.position + Vector2(17.0 * facing, -10.0)
		if player.art.uses_rounded_model():
			origin = world.to_local(player.art.release_point())
		else:
			throw_cooldown = THROW_COOLDOWN
		paper.launch(origin, facing, target)
		AudioManager.cue(AudioManager.Cue.THROW)
		thrown_letters.append(paper)
		throw_requested = false
		nominated_enemy = null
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
				_record_objective(Contract.Kind.PATROL)
				_remove_enemy(struck)
		if struck != null or paper.age >= ThrownLetter.LIFETIME:
			paper.queue_free()
			thrown_letters.erase(paper)


func _is_manual_target(enemy: PaperWisp) -> bool:
	return (is_instance_valid(enemy) and not enemy.is_queued_for_deletion()
		and player.position.distance_squared_to(enemy.position) <= MANUAL_AIM_RANGE * MANUAL_AIM_RANGE
		and get_viewport_rect().has_point(get_canvas_transform() * enemy.global_position))


func _enemy_at(screen_at: Vector2, radius: float) -> PaperWisp:
	var best: PaperWisp
	var closest := radius * radius
	var canvas := get_canvas_transform()
	for enemy in enemies:
		var center := canvas * enemy.global_position
		var touch_distance := center.distance_squared_to(screen_at)
		if touch_distance <= closest and _is_manual_target(enemy):
			closest = touch_distance
			best = enemy
	return best


func _cycle_target(direction: int) -> void:
	if dead or get_tree().paused:
		return
	var candidates: Array[PaperWisp] = []
	for enemy in enemies:
		if _is_manual_target(enemy):
			candidates.append(enemy)
	if candidates.is_empty():
		_select_enemy(null)
		return
	# Порядок появления не меняется, когда враги пересекают траектории.
	var current := candidates.find(selected_enemy)
	if current < 0:
		var automatic := _aim_target()
		_select_enemy(automatic if automatic != null else candidates.front())
	else:
		_select_enemy(candidates[posmod(current + direction, candidates.size())])


func _select_enemy(enemy: PaperWisp) -> void:
	if is_instance_valid(selected_enemy):
		selected_enemy.set_aim_selected(false)
	selected_enemy = enemy
	if is_instance_valid(selected_enemy):
		selected_enemy.set_aim_selected(true)


func _teach_combat() -> void:
	if GameState.combat_tip_seen or mail.carrying:
		return
	var canvas := get_canvas_transform()
	var screen := get_viewport_rect()
	for enemy in enemies:
		if player.position.distance_squared_to(enemy.position) < 320.0 * 320.0 and screen.has_point(canvas * enemy.global_position):
			GameState.combat_tip_seen = hud.try_show_combat_hint()
			if GameState.combat_tip_seen and first_flight:
				combat_grace_until = elapsed + COMBAT_GRACE
			return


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
	if enemy == selected_enemy:
		_select_enemy(null)
	enemies.erase(enemy)
	enemy.hide()
	enemy.collision_layer = 0
	enemy.queue_free()


func _on_landed(roof: RoofPlatform) -> void:
	if _first_flight_protected() and roof.kind != RoofPlatform.Kind.BREAKABLE and roof.mail_route < 0:
		safe_roof = roof
	fx.burst(player.position + Vector2(0, Courier.FEET), roof.top_color().lightened(0.22))
	if roof.kind == RoofPlatform.Kind.SPRING:
		GameState.award(10)
		AudioManager.cue(AudioManager.Cue.SPRING)


func _on_boosted() -> void:
	fx.burst(player.position, Color("#fde047"), 2.0)
	shake = SHAKE_DURATION
	AudioManager.cue(AudioManager.Cue.LIFT)


func _on_pickup_entered(body: Node2D, pickup: LiftCharge) -> void:
	if dead or body != player or not pickups.has(pickup):
		return
	if pickup.local_boost:
		var style: Dictionary = World.WORLDS[pickup.biome]
		player.apply_local_boost(style["boost"])
		hud.show_location_notice("%s · %s" % [style["pickup"], World.BOOST_HINTS[style["boost"]]])
		_record_objective(Contract.Kind.RELICS)
	else:
		GameState.award(100, 1)
	player.art.play(PaperArt.Gesture.PICKUP)
	fx.burst(pickup.position, pickup.pigment(), 1.35)
	pickups.erase(pickup)
	pickup.hide()
	pickup.queue_free()


func _record_objective(kind: Contract.Kind, amount := 1) -> void:
	var contract := GameState.flight_contract
	if contract.record_objective(GameState.biome_index, kind, amount):
		GameState.claim_contract_reward()
		hud.show_contract_status(contract.status())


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


func _first_flight_protected() -> bool:
	return first_flight and (elapsed < FIRST_FLIGHT_GRACE or not GameState.combat_tip_seen or elapsed < combat_grace_until)


func _recover_first_flight() -> bool:
	if not _first_flight_protected() or not is_instance_valid(safe_roof) or not safe_roof.active:
		return false
	player.clear_touch()
	player.velocity = Vector2.ZERO
	player.boost_requested = false
	player.local_lift = false
	player.position = safe_roof.position - Vector2(0, Courier.FEET + 5.0)
	player.previous_position = player.position
	player.shield_grace = maxf(player.shield_grace, 1.15)
	player.launch()
	_cancel_queued_throw()
	_select_enemy(null)
	camera_goal = player.position.y - get_viewport_rect().size.y * 0.10
	camera.position.y = camera_goal
	camera.offset = Vector2.ZERO
	camera.force_update_scroll()
	_update_death_zone()
	_update_mail_pointer()
	fx.burst(player.position, Color("#c7eed6"), 1.2)
	AudioManager.cue(AudioManager.Cue.RECOVERY)
	hud.show_recovery()
	return true


func _update_mail_pointer() -> void:
	var destination := mail.delivery_target()
	if destination == null:
		hud.mail_pointer.hide()
		return
	var canvas := get_canvas_transform()
	hud.mail_pointer.point_to(canvas * player.global_position, canvas * destination.global_position)


func _end_run(reason: String) -> void:
	if dead:
		return
	dead = true
	player.clear_touch()
	GameState.finish_run(reason, $Sky.flight_altitude)
	SceneRouter.go(SceneRouter.RESULTS)


func _set_paused() -> void:
	if dead or SceneRouter.transitioning:
		return
	player.clear_touch()
	player.boost_requested = false
	_cancel_queued_throw()
	var paused := not get_tree().paused
	hud.show_pause(paused)
	get_tree().paused = paused


func _leave_run() -> void:
	dead = true
	GameState.finish_run()
	SceneRouter.go(SceneRouter.MENU)
