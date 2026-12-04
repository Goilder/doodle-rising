extends Control

const ROOF := preload("res://scenes/objects/platform_base.tscn")

var courier := PaperArt.new()
var age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var animate := int(GameState.settings["quality"]) != 2
	var roof := ROOF.instantiate() as RoofPlatform
	roof.position = Vector2(225, 238)
	roof.scale = Vector2(1.13, 1.02)
	add_child(roof)
	add_child(courier)
	courier.set_process(animate)
	set_process(animate)
	courier.skin_id = GameState.equipped_skin
	courier.position = Vector2(size.x * 0.5 - 4.0, 130)
	resized.connect(_center_art)
	courier.scale = Vector2(1.60, 1.60)
	courier.wind = 270.0
	courier.rotation = -0.16


func _center_art() -> void:
	courier.position.x = size.x * 0.5 - 4.0
	get_child(0).position.x = size.x * 0.5
	queue_redraw()


func _process(delta: float) -> void:
	age = fposmod(age + delta, TAU * 5.0)
	courier.position.y = 130.0 + sin(age * 2.0) * 9.0
	courier.rotation = -0.13 + sin(age * 1.4) * 0.042


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 150)
	draw_circle(center, 112.0, Color(0.73, 0.84, 0.89, 0.055), true, -1.0, true)
	draw_arc(center, 121, -2.94, 1.29, 66, Color(0.91, 0.83, 0.77, 0.25), 1.3, true)
	draw_arc(center, 133, 0.28, 2.59, 49, Color(0.83, 0.86, 0.84, 0.16), 1.3, true)
	for point in [Vector2(103, 91), Vector2(335, 195), Vector2(313, 45), Vector2(121, 206), Vector2(274, 68)]:
		draw_line(point + Vector2(-5, 0), point + Vector2(5, 0), Color("#eac5aa"), 1.3, true)
		draw_line(point + Vector2(0, -5), point + Vector2(0, 5), Color("#eac5aa"), 1.3, true)
	draw_line(Vector2(161, 197), Vector2(177, 174), Color(0.69, 0.94, 0.85, 0.48), 2.0, true)
	draw_line(Vector2(181, 207), Vector2(197, 181), Color(0.69, 0.94, 0.85, 0.68), 2.0, true)
	draw_line(Vector2(206, 211), Vector2(215, 187), Color(0.99, 0.75, 0.59, 0.59), 2.0, true)
