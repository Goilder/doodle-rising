extends Node

const SKY_SHADER := preload("res://shaders/skybox_gradient.gdshader")
const CITY_ART := preload("res://scripts/city_layer.gd")
const LIGHT := preload("res://scripts/paper_light.gd")

static var grain_material: ShaderMaterial

var atmosphere_material := ShaderMaterial.new()
var scenery: Array[ColorRect] = []
var parallax_layers: Array[Parallax2D] = []
var last_camera_y := INF


func _ready() -> void:
	var backdrop := CanvasLayer.new()
	backdrop.layer = -12
	add_child(backdrop)
	var atmosphere := _cover(backdrop)
	atmosphere_material.shader = SKY_SHADER
	atmosphere.material = atmosphere_material

	var city_canvas := CanvasLayer.new()
	city_canvas.layer = -11
	add_child(city_canvas)
	for index in 3:
		var layer: Node = city_canvas
		if index > 0:
			var parallax := Parallax2D.new()
			parallax.scroll_scale = Vector2(0.0, 0.25 if index == 1 else 0.40)
			parallax.ignore_camera_scroll = true
			parallax.repeat_size = Vector2(0, 1280)
			parallax.repeat_times = 2
			city_canvas.add_child(parallax)
			parallax_layers.append(parallax)
			layer = parallax
		var art := ColorRect.new()
		art.set_script(CITY_ART)
		art.layer_index = index
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(art)
		scenery.append(art)
	GameState.biome_changed.connect(_refresh_biome)
	GameState.appearance_changed.connect(_refresh_biome)
	GameState.graphics_changed.connect(_refresh_graphics)
	get_viewport().size_changed.connect(_resize_scenery)
	_resize_scenery()
	_refresh_biome()
	_refresh_graphics()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or camera.position.y == last_camera_y:
		return
	last_camera_y = camera.position.y
	for parallax in parallax_layers:
		parallax.scroll_offset.y = fposmod(-last_camera_y * parallax.scroll_scale.y, 1280.0)


func _resize_scenery() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	scenery[0].size = viewport_size
	for index in range(1, scenery.size()):
		scenery[index].size = Vector2(viewport_size.x, 1280)
	for art in scenery:
		art.queue_redraw()


func _refresh_graphics() -> void:
	var quality := int(GameState.settings["quality"])
	var cinematic := bool(GameState.settings["cinematic_light"])
	atmosphere_material.set_shader_parameter("quality", quality)
	atmosphere_material.set_shader_parameter("drift", float(quality != 2))
	atmosphere_material.set_shader_parameter("cinematic", cinematic)
	if cinematic:
		atmosphere_material.set_shader_parameter("light_mask", LIGHT.atmosphere())
	var grain := _paper_grain() if quality < 2 else null
	for art in scenery:
		art.material = grain


static func _paper_grain() -> ShaderMaterial:
	if grain_material == null:
		var shader_grain := Shader.new()
		shader_grain.code = """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 pixel = floor(FRAGCOORD.xy);
	float grain = fract(sin(dot(pixel, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR.rgb *= 0.97 + grain * 0.06;
}
"""
		grain_material = ShaderMaterial.new()
		grain_material.shader = shader_grain
	return grain_material


func _cover(canvas: CanvasLayer) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect

func _refresh_biome() -> void:
	var tint: Vector3 = [
		Vector3(1.0, 1.0, 1.0), Vector3(0.69, 0.94, 1.34), Vector3(1.29, 0.86, 0.69)
	][GameState.biome_index]
	atmosphere_material.set_shader_parameter("biome_tint", tint)
	atmosphere_material.set_shader_parameter("daylight", GameState.is_light_theme())
	var color: Color = LIGHT.TINTS[GameState.biome_index]
	atmosphere_material.set_shader_parameter("light_tint", Vector3(color.r, color.g, color.b))
	for art in scenery:
		art.queue_redraw()
