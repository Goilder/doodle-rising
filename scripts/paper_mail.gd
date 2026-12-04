extends Node2D

signal status_changed(message: String, transient: bool)
signal delivered(at: Vector2)

const Marker := preload("res://scripts/mail_marker.gd")
const FIRST_LETTER_ROW := 5
const BOX_DISTANCE := 3
const DELIVERY_POINTS := 150
const DELIVERY_CHARGE := 2

var letter_row := FIRST_LETTER_ROW
var box_row := -1
var carrying := false
var next_spawn_row := 0
var letter: Marker
var box: Marker
var letter_hint_shown := false


func wants_letter(row: int) -> bool:
	return row == letter_row


func wants_box(row: int) -> bool:
	return row == box_row


func defer_row(row: int) -> void:
	if wants_letter(row):
		letter_row += 1
	if wants_box(row):
		box_row += 1


func place_letter(roof: RoofPlatform, row: int) -> void:
	letter_row = -1
	box_row = row + BOX_DISTANCE
	letter = _add_marker(roof.position + Vector2(0, -49), false)
	letter.body_entered.connect(_take_letter.bind(letter), CONNECT_DEFERRED)


func place_box(roof: RoofPlatform, row: int) -> void:
	box_row = -1
	box = _add_marker(roof.position + Vector2(0, -32), true)
	box.accepting = carrying
	box.body_entered.connect(_deliver.bind(box, row), CONNECT_DEFERRED)


func _add_marker(at: Vector2, postbox: bool) -> Marker:
	var marker := Marker.new()
	marker.is_box = postbox
	marker.position = at
	add_child(marker)
	return marker


func _take_letter(body: Node2D, marker: Marker) -> void:
	if not GameState.run_active or not body is Courier or marker != letter:
		return
	letter.queue_free()
	letter = null
	carrying = true
	if box != null:
		box.accepting = true
	status_changed.emit("Письмо в пути · Найди ящик", false)


func _deliver(body: Node2D, marker: Marker, row: int) -> void:
	if not GameState.run_active or not body is Courier or not carrying or marker != box:
		return
	var at := box.position
	var added_charge := mini(5 - GameState.charge, DELIVERY_CHARGE)
	GameState.award(DELIVERY_POINTS, DELIVERY_CHARGE)
	GameState.delivered_letters += 1
	_clear_markers()
	carrying = false
	letter_row = maxi(next_spawn_row + 1, row + 9)
	var message := "Доставлено · +%d очков" % DELIVERY_POINTS
	if added_charge > 0:
		message += " · +%d к заряду" % added_charge
	status_changed.emit(message, true)
	delivered.emit(at)


func advance(player_y: float, bottom: float, next_row: int) -> void:
	next_spawn_row = next_row
	if letter != null:
		if letter.position.y > bottom:
			letter.queue_free()
			letter = null
			status_changed.emit("", false)
		elif not letter_hint_shown and player_y - letter.position.y < 395.0:
			letter_hint_shown = true
			status_changed.emit("Письмо на боковой крыше", false)
	if box != null and (box.position.y > bottom or player_y < box.position.y - 245.0):
		var missed_delivery := carrying
		_clear_markers()
		carrying = false
		letter_row = next_row + 3
		status_changed.emit("Ящик пропущен" if missed_delivery else "", missed_delivery)


func start_map() -> void:
	_clear_markers()
	next_spawn_row = 0
	if carrying:
		letter_row = -1
		box_row = 3
		status_changed.emit("Письмо в пути · Ящик на новой карте", false)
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
	letter_hint_shown = false
