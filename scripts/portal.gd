class_name ThemePortal
extends Area2D

signal entered(portal: ThemePortal)

const World := preload("res://scripts/world_style.gd")
const ART := preload("res://ui/worlds/postal-portal.webp")
const GLOW := preload("res://shaders/portal_glow.gdshader")
const ART_HEIGHT := 101.0

var destination: int = World.Place.GREENHOUSE:
	set(value):
		destination = value
		if is_node_ready():
			_refresh_destination()
var aperture := ShaderMaterial.new()
var caption := PanelContainer.new()
var caption_text: Label


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var doorway := Sprite2D.new()
	doorway.texture = ART
	doorway.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	doorway.scale = Vector2.ONE * (ART_HEIGHT / float(ART.get_height()))
	doorway.position.y = -4.0
	aperture.shader = GLOW
	doorway.material = aperture
	add_child(doorway)

	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.theme_type_variation = FlightUI.BADGE
	add_child(caption)
	caption_text = FlightUI.label("", FlightUI.Text.CAPTION, FlightUI.CREAM, true)
	caption.add_child(caption_text)
	caption.resized.connect(_place_caption)
	get_viewport().size_changed.connect(_place_caption)
	GameState.graphics_changed.connect(_refresh_motion)
	GameState.appearance_changed.connect(_refresh_theme)
	_refresh_motion()
	_refresh_theme()
	_refresh_destination()


func _refresh_destination() -> void:
	var world: Dictionary = World.WORLDS[destination]
	caption_text.text = world["name"]
	caption.reset_size()
	var tint: Color = world["light"]
	aperture.set_shader_parameter("destination_tint", Vector3(tint.r, tint.g, tint.b))
	_place_caption()


func _place_caption() -> void:
	if not is_inside_tree():
		return
	var half_width := caption.size.x * 0.5
	var limit := maxf(0.0, get_viewport_rect().size.x * 0.5 - half_width - 12.0)
	caption.position = Vector2(-half_width + clampf(position.x, -limit, limit) - position.x,
		-ART_HEIGHT * 0.5 - caption.size.y - 7.0)


func _refresh_motion() -> void:
	aperture.set_shader_parameter("animated", int(GameState.settings["quality"]) < 2)


func _refresh_theme() -> void:
	caption.theme = FlightUI.appearance_theme()


func _on_body_entered(body: Node2D) -> void:
	if body is Courier:
		entered.emit(self)
