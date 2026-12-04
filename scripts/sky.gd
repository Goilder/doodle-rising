extends Node

const SKY_SHADER := preload("res://shaders/skybox_gradient.gdshader")
const VIGNETTE_SHADER := preload("res://shaders/vignette_glow.gdshader")
const CITY_ART := preload("res://scripts/city_layer.gd")

var atmosphere_material := ShaderMaterial.new()
var scenery: Array[ColorRect] = []


func _ready() -> void:
	var quality := int(GameState.settings["quality"])
	var backdrop := CanvasLayer.new()
	backdrop.layer = -12
	add_child(backdrop)
	var atmosphere := _cover(backdrop)
	atmosphere_material.shader = SKY_SHADER
	atmosphere_material.set_shader_parameter("drift", float(quality != 2))
	atmosphere.material = atmosphere_material

	var city_canvas := CanvasLayer.new()
	city_canvas.layer = -11
	add_child(city_canvas)
	for index in 3:
		var parallax := Parallax2D.new()
		parallax.scroll_scale = Vector2(0.07, [0.12, 0.25, 0.40][index])
		parallax.ignore_camera_scroll = true
		parallax.repeat_size = Vector2(0, 1280)
		parallax.repeat_times = 2
		city_canvas.add_child(parallax)
		var art := ColorRect.new()
		art.set_script(CITY_ART)
		art.layer_index = index
		if quality < 2:
			art.material = _paper_grain()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parallax.add_child(art)
		scenery.append(art)
	GameState.biome_changed.connect(_refresh_biome)
	GameState.appearance_changed.connect(_refresh_biome)
	_refresh_biome()

	var shade_canvas := CanvasLayer.new()
	shade_canvas.layer = 2
	add_child(shade_canvas)
	var shade := _cover(shade_canvas)
	shade.material = ShaderMaterial.new()
	shade.material.shader = VIGNETTE_SHADER
	if quality == 0:
		var glow := _cover(shade_canvas)
		var material_glow := ShaderMaterial.new()
		var glow_shader := Shader.new()
		glow_shader.code = """
shader_type canvas_item;
render_mode unshaded, blend_add;
void fragment() {
	vec2 p = (SCREEN_UV - vec2(0.73, 0.39)) * vec2(1.0, 1.62);
	float glow = exp(-12.0 * dot(p, p));
	COLOR = vec4(0.20, 0.085, 0.063, glow * 0.20);
}
"""
		material_glow.shader = glow_shader
		glow.material = material_glow


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	var city_canvas := get_child(1)
	for index in city_canvas.get_child_count():
		var parallax := city_canvas.get_child(index) as Parallax2D
		var art := parallax.get_child(0) as ColorRect
		var viewport_size := get_viewport().get_visible_rect().size
		var layer_size := Vector2(viewport_size.x, 1280)
		if art.size != layer_size:
			art.size = layer_size
			art.queue_redraw()
		if camera != null:
			parallax.scroll_offset.y = fposmod(-camera.position.y * parallax.scroll_scale.y, 1280.0)


func _paper_grain() -> ShaderMaterial:
	var material_grain := ShaderMaterial.new()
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
	material_grain.shader = shader_grain
	return material_grain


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
	for art in scenery:
		art.queue_redraw()
