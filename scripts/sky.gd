extends Node

const SKY_SHADER := preload("res://shaders/skybox_gradient.gdshader")
const CITY_ART := preload("res://scripts/city_layer.gd")
const LANDSCAPE := preload("res://scripts/flight_landscape.gd")
const LIGHT := preload("res://scripts/paper_light.gd")
const MOTE := preload("res://scripts/scenery_mote.gd")
const World := preload("res://scripts/world_style.gd")

static var grain_material: ShaderMaterial

@export var flight_view := false
var atmosphere_material := ShaderMaterial.new()
var scenery: Array[ColorRect] = []
var parallax_layers: Array[Parallax2D] = []
var landscape: LANDSCAPE
var motes: Array[MOTE] = []
var last_camera_y := INF
var entry_camera_y := INF
var flight_altitude := 0.0
var ambient_time := 0.0
var ambient_count := 0
var viewport_size := Vector2.ZERO


func _ready() -> void:
	var backdrop := CanvasLayer.new()
	backdrop.layer = -12
	add_child(backdrop)
	var city_canvas := CanvasLayer.new()
	city_canvas.layer = -11
	add_child(city_canvas)
	if flight_view:
		landscape = LANDSCAPE.new()
		backdrop.add_child(landscape)
		landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		var atmosphere := _cover(backdrop)
		atmosphere_material.shader = SKY_SHADER
		atmosphere.material = atmosphere_material
		_add_menu_scenery(city_canvas)
	for index in range(3):
		var mote := MOTE.new()
		mote.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		city_canvas.add_child(mote)
		motes.append(mote)
	GameState.biome_changed.connect(_change_world)
	GameState.appearance_changed.connect(_refresh_biome)
	GameState.graphics_changed.connect(_refresh_graphics)
	get_viewport().size_changed.connect(_resize_scenery)
	_resize_scenery()
	_refresh_biome()
	_refresh_graphics()


func _add_menu_scenery(city_canvas: CanvasLayer) -> void:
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


func _exit_tree() -> void:
	var viewport := get_viewport()
	if viewport != null and viewport.size_changed.is_connected(_resize_scenery):
		viewport.size_changed.disconnect(_resize_scenery)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.position.y != last_camera_y:
		last_camera_y = camera.position.y
		if flight_view:
			if is_inf(entry_camera_y):
				entry_camera_y = last_camera_y
			flight_altitude = maxf(0.0, entry_camera_y - last_camera_y)
			landscape.set_altitude(flight_altitude)
		else:
			for parallax in parallax_layers:
				parallax.scroll_offset.y = fposmod(-last_camera_y * parallax.scroll_scale.y, 1280.0)
	if ambient_count > 0:
		ambient_time += delta
		_move_motes()


func _move_motes() -> void:
	var altitude := flight_altitude if flight_view else (0.0 if is_inf(last_camera_y) else -last_camera_y)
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
		var detail := 0.40 if flight_view else 1.0
		mote.modulate.a = fade * detail * (0.46 if index == 2 else 0.61)


func _resize_scenery() -> void:
	viewport_size = get_viewport().get_visible_rect().size
	for index in scenery.size():
		scenery[index].size = viewport_size if index == 0 else Vector2(viewport_size.x, 1280)
		scenery[index].queue_redraw()
	_move_motes()


func _refresh_graphics() -> void:
	var quality := int(GameState.settings["quality"])
	var cinematic := bool(GameState.settings["cinematic_light"])
	if flight_view:
		landscape.set_graphics(quality, cinematic)
	else:
		atmosphere_material.set_shader_parameter("quality", quality)
		atmosphere_material.set_shader_parameter("drift", float(quality != 2))
		atmosphere_material.set_shader_parameter("cinematic", cinematic)
		if cinematic:
			atmosphere_material.set_shader_parameter("light_mask", LIGHT.atmosphere())
		var grain := _paper_grain() if quality < 2 else null
		for art in scenery:
			art.material = grain
	ambient_count = [3, 2, 0][quality]
	for index in motes.size():
		motes[index].visible = index < ambient_count
	_move_motes()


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


func _change_world() -> void:
	entry_camera_y = INF
	last_camera_y = INF
	flight_altitude = 0.0
	if flight_view:
		landscape.set_altitude(0.0)
	_refresh_biome()


func _refresh_biome() -> void:
	var daylight := GameState.is_light_theme()
	if flight_view:
		landscape.set_appearance(GameState.biome_index, daylight)
	else:
		var world: Dictionary = World.WORLDS[GameState.biome_index]
		atmosphere_material.set_shader_parameter("biome_tint", world["sky"])
		atmosphere_material.set_shader_parameter("daylight", daylight)
		var color: Color = world["light"]
		atmosphere_material.set_shader_parameter("light_tint", Vector3(color.r, color.g, color.b))
		for art in scenery:
			art.queue_redraw()
	for mote in motes:
		mote.set_appearance(GameState.biome_index, daylight)
