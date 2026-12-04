class_name ThemePortal
extends Area2D

signal entered(portal: ThemePortal)

const LIGHT := preload("res://scripts/paper_light.gd")
const World := preload("res://scripts/world_style.gd")

var age := 0.0
var destination := 1


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	age += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is Courier:
		entered.emit(self)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.88)
	var pulse := 1.0 + sin(age * 3.2) * 0.08
	var tint: Color = World.WORLDS[destination]["light"]
	if GameState.settings["cinematic_light"]:
		var radius := Vector2.ONE * (78.0 * pulse)
		draw_texture_rect(LIGHT.gradient(), Rect2(-radius, radius * 2.0), false, Color(tint, 0.44))
	else:
		draw_circle(Vector2.ZERO, 48.0 * pulse, Color(tint, 0.10), true, -1.0, true)
	draw_arc(Vector2.ZERO, 34.0 * pulse, age, age + TAU * 0.78, 40, Color(tint, 0.75), 5.0, true)
	draw_arc(Vector2.ZERO, 24.0, -age * 1.4, -age * 1.4 + TAU * 0.64, 32, Color("#fff1d2"), 2.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(14,0),Vector2(0,14),Vector2(-14,0)]), Color(tint,0.82))
