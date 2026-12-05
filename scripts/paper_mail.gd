extends Node2D

signal status_changed(message: String, transient: bool)
signal contract_status_changed(message: String)
signal delivered(at: Vector2)
signal cargo_changed
signal holiday_skin_earned(id: String)

const Marker := preload("res://scripts/mail_marker.gd")
const Contract := preload("res://scripts/flight_contract.gd")
const World := preload("res://scripts/world_style.gd")
const Holiday := preload("res://scripts/holiday_season.gd")
const FIRST_LETTER_ROW := 5
const DELIVERY_POINTS := 150
const DELIVERY_CHARGE := 2
const DELIVERY_OVERSHOOT := 360.0

var letter_row := FIRST_LETTER_ROW
var box_row := -1
var portal_row := -1
var carrying := false
var holiday_cargo := false
var crossed_portal := false
var carried_seconds := 0.0
var last_seconds_left := -1
var next_spawn_row := 0
var letter: Marker
var box: Marker
var post_portal: ThemePortal
var letter_hint_shown := false
var route_id := 0
var route_start := -1
var route_end := -1
var route_from_x := 0.0
var destination_x := 0.0


func wants_letter(row: int) -> bool:
	return row == letter_row


func wants_box(row: int) -> bool:
	return row == box_row


func wants_portal(row: int) -> bool:
	return row == portal_row


func wants_mail_step(row: int) -> bool:
	return row > route_start and row < route_end


func step_x(row: int) -> float:
	var progress := inverse_lerp(float(route_start), float(route_end), float(row))
	return lerpf(route_from_x, destination_x, progress)


func defer_row(row: int) -> void:
	if wants_letter(row):
		letter_row += 1
	if wants_box(row):
		box_row += 1
		route_end = box_row
	if wants_portal(row):
		portal_row += 1
		route_end = portal_row


func place_letter(roof: RoofPlatform, row: int, target_x: float, distance: int) -> void:
	letter_row = -1
	route_id += 1
	route_start = row
	route_end = row + distance
	route_from_x = roof.position.x
	destination_x = target_x
	var contract := GameState.flight_contract
	if contract.kind == Contract.Kind.PORTAL and not contract.completed:
		portal_row = route_end
	else:
		box_row = route_end
	letter = _add_marker(roof.position + Vector2(0, -49), false)
	letter.body_entered.connect(_take_letter.bind(letter), CONNECT_DEFERRED)


func place_box(roof: RoofPlatform, row: int) -> void:
	box_row = -1
	box = _add_marker(roof.position + Vector2(0, -32), true)
	box.accepting = carrying
	box.body_entered.connect(_deliver.bind(box, row), CONNECT_DEFERRED)


func track_portal(portal: ThemePortal) -> void:
	portal_row = -1
	post_portal = portal


func delivery_target() -> Node2D:
	if not carrying:
		return null
	if is_instance_valid(post_portal):
		return post_portal
	return box


func _add_marker(at: Vector2, postbox: bool) -> Marker:
	var marker := Marker.new()
	marker.is_box = postbox
	marker.biome = GameState.biome_index
	marker.festive = GameState.biome_index == World.Place.HOLIDAY or (postbox and holiday_cargo)
	marker.position = at
	add_child(marker)
	return marker


func _take_letter(body: Node2D, marker: Marker) -> void:
	if not GameState.run_active or not body is Courier or marker != letter:
		return
	holiday_cargo = marker.festive
	letter.queue_free()
	letter = null
	carrying = true
	cargo_changed.emit()
	(body as Courier).art.play(PaperArt.Gesture.PICKUP)
	crossed_portal = false
	carried_seconds = 0.0
	if box != null:
		box.accepting = true
	var use_portal := portal_row >= 0 or is_instance_valid(post_portal)
	if holiday_cargo:
		if box != null:
			box.festive = true
			box.queue_redraw()
		status_changed.emit("Праздничное письмо · К ящику", false)
	else:
		status_changed.emit("Письмо у курьера · К порталу" if use_portal else "Письмо у курьера · К ящику", false)
	_refresh_contract()


func _deliver(body: Node2D, marker: Marker, row: int) -> void:
	if not GameState.run_active or not body is Courier or not carrying or marker != box:
		return
	var at := box.position
	(body as Courier).art.play(PaperArt.Gesture.DELIVER)
	var added_charge := mini(5 - GameState.charge, DELIVERY_CHARGE)
	GameState.award(DELIVERY_POINTS, DELIVERY_CHARGE)
	GameState.delivered_letters += 1
	GameState.first_delivery_done = true
	GameState.flight_contract.record_delivery(carried_seconds, crossed_portal)
	GameState.claim_contract_reward()
	var festive_delivery := holiday_cargo
	if festive_delivery:
		var reward := GameState.record_holiday_delivery()
		if not reward.is_empty():
			holiday_skin_earned.emit(reward)
	_clear_markers()
	carrying = false
	holiday_cargo = false
	cargo_changed.emit()
	var rest_rows := 6 if GameState.biome_index == World.Place.HOLIDAY else 9
	letter_row = maxi(next_spawn_row + 1, row + rest_rows)
	var message := "Доставлено · +%d очков" % DELIVERY_POINTS
	if festive_delivery:
		var progress := mini(GameState.holiday_letters, Holiday.FINAL_GOAL)
		message = "Новогодняя почта · %d/%d" % [progress, Holiday.FINAL_GOAL] if GameState.holiday_letters <= Holiday.FINAL_GOAL else "Праздничное письмо доставлено"
	elif added_charge > 0:
		message += " · +%d к заряду" % added_charge
	status_changed.emit(message, true)
	_refresh_contract(true)
	delivered.emit(at)


func advance(player_y: float, bottom: float, next_row: int, delta: float) -> void:
	next_spawn_row = next_row
	if carrying:
		carried_seconds += delta
		_refresh_contract()
	if letter != null:
		if letter.position.y > bottom:
			letter.queue_free()
			letter = null
			status_changed.emit("", false)
		elif not letter_hint_shown and player_y - letter.position.y < 395.0:
			letter_hint_shown = true
			status_changed.emit("Праздничное письмо на боковой крыше" if letter.festive else "Письмо откроет боковой путь", false)
	if box != null and (box.position.y > bottom or player_y < box.position.y - DELIVERY_OVERSHOOT):
		_miss_delivery("Ящик пропущен")
	elif is_instance_valid(post_portal) and (post_portal.position.y > bottom or player_y < post_portal.position.y - DELIVERY_OVERSHOOT):
		_miss_delivery("Портал пропущен")


func _miss_delivery(message: String) -> void:
	var contract := GameState.flight_contract
	if box != null and carrying and crossed_portal and contract.kind == Contract.Kind.PORTAL and not contract.completed:
		destination_x = -box.position.x
		box.queue_free()
		box = null
		box_row = next_spawn_row + 2
		route_id += 1
		route_start = next_spawn_row
		route_end = box_row
		route_from_x = -destination_x
		cargo_changed.emit()
		status_changed.emit("Письмо у курьера · Следующий ящик выше", true)
		return
	var had_letter := carrying
	_clear_markers()
	carrying = false
	holiday_cargo = false
	cargo_changed.emit()
	letter_row = next_spawn_row + 3
	contract.record_miss()
	status_changed.emit(message if had_letter else "", had_letter)
	_refresh_contract(true)


func _refresh_contract(force := false) -> void:
	var contract := GameState.flight_contract
	var seconds_left := -1
	if carrying and contract.kind == Contract.Kind.EXPRESS and not contract.completed:
		seconds_left = maxi(0, ceili(Contract.EXPRESS_SECONDS - carried_seconds))
	if force or seconds_left != last_seconds_left:
		last_seconds_left = seconds_left
		contract_status_changed.emit(contract.status(seconds_left))


func start_map(box_x: float, distance: int) -> void:
	_clear_markers()
	next_spawn_row = 0
	if carrying:
		crossed_portal = true
		letter_row = -1
		box_row = distance
		route_id += 1
		route_start = 0
		route_end = box_row
		destination_x = box_x
		status_changed.emit("Праздничное письмо · К ящику" if holiday_cargo else "Письмо у курьера · К ящику", false)
	else:
		letter_row = FIRST_LETTER_ROW
		status_changed.emit("", false)


func _clear_markers() -> void:
	if letter != null:
		letter.queue_free()
	if box != null:
		box.queue_free()
	letter = null
	box = null
	box_row = -1
	post_portal = null
	portal_row = -1
	letter_hint_shown = false
	route_start = -1
	route_end = -1
	route_from_x = 0.0
	destination_x = 0.0
