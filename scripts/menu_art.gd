extends Control

const ROOF := preload("res://scenes/objects/platform_base.tscn")
const PAPER_LIGHT := Color("#f4d1a2")
const SPARKLES := [Vector2(-117, 81), Vector2(118, 167), Vector2(105, 50), Vector2(-85, 187)]

var courier := PaperArt.new()
var roof: RoofPlatform
var featured := false
var age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var animate := int(GameState.settings["quality"]) != 2
	if not featured:
		roof = ROOF.instantiate() as RoofPlatform
		roof.position.y = 238.0
		roof.scale = Vector2(1.13, 1.02)
		add_child(roof)
	courier.preview_standing = true
	add_child(courier)
	courier.set_process(animate)
	courier.scale = Vector2.ONE * (2.95 if featured else 1.78)
	set_skin(GameState.equipped_skin)
	resized.connect(_center_art)
	GameState.appearance_changed.connect(queue_redraw)
	_center_art()


func set_skin(id: String) -> void:
	courier.skin_id = id
	var rounded := courier.uses_rounded_model()
	if rounded:
		courier.position.y = 149.0 if featured else roof.position.y - courier.pivot.position.y * courier.scale.y
		courier.wind = 0.0
		courier.climb = 0.0
		courier.set_flight(0.0, false)
		courier.rotation = 0.0
	else:
		courier.position.y = 130.0
		courier.wind = 270.0
		courier.climb = 0.62
		courier.set_flight(-0.62, false)
		courier.rotation = -0.13
	set_process(courier.is_processing() and not rounded)


func _center_art() -> void:
	courier.position.x = size.x * 0.5 + 6.0
	if roof != null:
		roof.position.x = size.x * 0.5
	queue_redraw()


func _process(delta: float) -> void:
	age = fposmod(age + delta, TAU * 5.0)
	courier.position.y = 130.0 + sin(age * 2.0) * 9.0
	courier.rotation = -0.13 + sin(age * 1.4) * 0.042


func _draw() -> void:
	if featured:
		return
	var middle := size.x * 0.5
	var daylight := GameState.is_light_theme()
	var halo := Color("#c18058") if daylight else PAPER_LIGHT
	for ring in 3:
		draw_circle(Vector2(middle + 13.0, 130.0), 121.0 - ring * 13.0, Color(halo, 0.06), true, -1.0, true)
	var sparkle := Color("#9b624c9e") if daylight else Color("#f4d1a2b9")
	for point: Vector2 in SPARKLES:
		var at := point + Vector2(middle, 0.0)
		draw_line(at + Vector2(-4, 0), at + Vector2(4, 0), sparkle, 1.5, true)
		draw_line(at + Vector2(0, -4), at + Vector2(0, 4), sparkle, 1.5, true)
