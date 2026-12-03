extends Control

const ROOF := preload("res://scenes/objects/platform_base.tscn")
const SPRING := preload("res://scenes/objects/platform_spring.tscn")

var courier := PaperArt.new()
var roofs := Node2D.new()
var age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(roofs)
	var roof := ROOF.instantiate() as RoofPlatform
	roof.position = Vector2(-24, 268)
	roof.scale = Vector2(1.09, 1.09)
	roofs.add_child(roof)
	var spring := SPRING.instantiate() as RoofPlatform
	spring.position = Vector2(176, 199)
	spring.scale = Vector2(0.35, 0.55)
	roofs.add_child(spring)
	add_child(courier)
	courier.scale = Vector2(2.07, 2.07)
	courier.wind = 260.0
	courier.lift = 0.65
	courier.rotation = -0.13
	resized.connect(_position_art)
	_position_art()
	set_process(int(GameState.settings["quality"]) != 2)


func _process(delta: float) -> void:
	age += delta
	courier.position.y = 153.0 + sin(age * 2.0) * 8.0
	courier.rotation = -0.13 + sin(age * 1.4) * 0.042


func _position_art() -> void:
	roofs.position.x = size.x * 0.5
	courier.position = Vector2(roofs.position.x - 12, 153)
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 151)
	draw_circle(center, 133, Color("#293850"), true, -1.0, true)
	draw_circle(center, 111, Color("#e5ab91"), true, -1.0, true)
	draw_circle(center + Vector2(-10, -6), 99, Color("#efbe9e"), true, -1.0, true)
	draw_arc(center, 133, -2.94, 1.17, 72, Color("#a57579"), 1.4, true)
	draw_arc(center, 152, -0.32, 1.96, 65, Color("#536378"), 1.25, true)

	for offset in [Vector2(-166, -45), Vector2(150, -74), Vector2(113, -121), Vector2(-171, 49)]:
		var point: Vector2 = center + offset
		draw_line(point + Vector2(-6, 0), point + Vector2(6, 0), FlightUI.PEACH, 1.6, true)
		draw_line(point + Vector2(0, -6), point + Vector2(0, 6), FlightUI.PEACH, 1.6, true)
	for index in 3:
		var start := center + Vector2(-72.0 + index * 24.0, 90 + index * 4.0)
		draw_line(start, start + Vector2(16, -24), FlightUI.MINT, 2.0, true)
