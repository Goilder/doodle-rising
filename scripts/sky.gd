extends Node

const SKY_SHADER := preload("res://shaders/skybox_gradient.gdshader")
const CITY_ART := preload("res://scripts/city_layer.gd")
const LIGHT := preload("res://scripts/paper_light.gd")
const MOTE := preload("res://scripts/scenery_mote.gd")
const World := preload("res://scripts/world_style.gd")

static var grain_material: ShaderMaterial

@export var flight_view := false
var atmosphere_material := ShaderMaterial.new()
var scenery: Array[ColorRect] = []
var parallax_layers: Array[Parallax2D] = []
var motes: Array[MOTE] = []
var last_camera_y := INF
var ambient_time := 0.0
var ambient_count := 0
var viewport_size := Vector2.ZERO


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
	for index in range(3):
		var mote := MOTE.new()
		mote.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		city_canvas.add_child(mote)
		motes.append(mote)
	GameState.biome_changed.connect(_refresh_biome)
	GameState.appearance_changed.connect(_refresh_biome)
	GameState.graphics_changed.connect(_refresh_graphics)
	get_viewport().size_changed.connect(_resize_scenery)
	_resize_scenery()
	_refresh_biome()
	_refresh_graphics()


func _exit_tree() -> void:
	var viewport := get_viewport()
	if viewport != null and viewport.size_changed.is_connected(_resize_scenery):
		viewport.size_changed.disconnect(_resize_scenery)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.position.y != last_camera_y:
		last_camera_y = camera.position.y
		for parallax in parallax_layers:
			parallax.scroll_offset.y = fposmod(-last_camera_y * parallax.scroll_scale.y, 1280.0)
	if ambient_count > 0:
		ambient_time += delta
		var altitude := -camera.position.y if camera != null else 0.0
		_move_motes(altitude)


func _move_motes(altitude: float) -> void:
	for index in ambient_count:
		var mote := motes[index]
		var side := -1.0 if index == 0 else 1.0
		var pass_time := ambient_time * (0.026 + index * 0.005) + index * 0.34 + 0.19
		var progress := fposmod(pass_time + altitude * 0.00026, 1.0)
		var glide := sin(pass_time * TAU)
		var base_x := 0.5 + side * 0.33
		if index == 2:
			base_x = lerpf(0.24, 0.79, progress)
		mote.position = viewport_size * Vector2(base_x + glide * 0.043, progress * 1.1 - 0.05)
		mote.rotation = glide * 0.18 + side * -0.13
		mote.scale = Vector2(side, 1.0) * (0.74 + index * 0.10)
		var fade := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.84, 1.0, progress))
		var detail := 0.45 if flight_view else 1.0
		mote.modulate.a = fade * detail * (0.46 if index == 2 else 0.61)


func _resize_scenery() -> void:
	viewport_size = get_viewport().get_visible_rect().size
	scenery[0].size = viewport_size
	for index in range(1, scenery.size()):
		scenery[index].size = Vector2(viewport_size.x, 1280)
	for art in scenery:
		art.queue_redraw()
	_move_motes(0.0 if is_inf(last_camera_y) else -last_camera_y)


func _refresh_graphics() -> void:
	var quality := int(GameState.settings["quality"])
	var cinematic := bool(GameState.settings["cinematic_light"])
	atmosphere_material.set_shader_parameter("quality", quality)
	atmosphere_material.set_shader_parameter("drift", float(quality != 2))
	atmosphere_material.set_shader_parameter("cinematic", cinematic)
	atmosphere_material.set_shader_parameter("flight_focus", 1.0 if flight_view else 0.0)
	if cinematic:
		atmosphere_material.set_shader_parameter("light_mask", LIGHT.atmosphere())
	var grain := _paper_grain() if quality < 2 else null
	for art in scenery:
		art.material = grain
		art.modulate.a = 0.62 if flight_view else 1.0
	ambient_count = [3, 2, 0][quality]
	for index in motes.size():
		motes[index].visible = index < ambient_count
	_move_motes(0.0 if is_inf(last_camera_y) else -last_camera_y)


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
	var world: Dictionary = World.WORLDS[GameState.biome_index]
	atmosphere_material.set_shader_parameter("biome_tint", world["sky"])
	atmosphere_material.set_shader_parameter("daylight", GameState.is_light_theme())
	var color: Color = world["light"]
	atmosphere_material.set_shader_parameter("light_tint", Vector3(color.r, color.g, color.b))
	for art in scenery:
		art.queue_redraw()
	for mote in motes:
		mote.set_appearance(GameState.biome_index, GameState.is_light_theme())
