extends Node

const LANDSCAPE := preload("res://scripts/flight_landscape.gd")
const MOTE := preload("res://scripts/scenery_mote.gd")
const World := preload("res://scripts/world_style.gd")

@export var flight_view := false
@export var result_view := false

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
	landscape = LANDSCAPE.new()
	backdrop.add_child(landscape)
	landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landscape.set_interface_backdrop(not flight_view)
	if result_view:
		landscape.set_altitude(GameState.finished_backdrop_altitude)
	if flight_view:
		var ambient := CanvasLayer.new()
		ambient.layer = -11
		add_child(ambient)
		for index in 3:
			var mote := MOTE.new()
			mote.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			ambient.add_child(mote)
			motes.append(mote)
		GameState.biome_changed.connect(_change_world)
		get_viewport().size_changed.connect(_resize_scenery)
		_resize_scenery()
	GameState.appearance_changed.connect(_refresh_biome)
	GameState.graphics_changed.connect(_refresh_graphics)
	_refresh_biome()
	_refresh_graphics()
	set_process(flight_view)


func _exit_tree() -> void:
	var viewport := get_viewport()
	if viewport != null and viewport.size_changed.is_connected(_resize_scenery):
		viewport.size_changed.disconnect(_resize_scenery)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.position.y != last_camera_y:
		last_camera_y = camera.position.y
		if is_inf(entry_camera_y):
			entry_camera_y = last_camera_y
		flight_altitude = maxf(0.0, entry_camera_y - last_camera_y)
		landscape.set_altitude(flight_altitude)
	if ambient_count > 0:
		ambient_time += delta
		_move_motes()


func _move_motes() -> void:
	for index in ambient_count:
		var mote := motes[index]
		var side := -1.0 if index == 0 else 1.0
		var pass_time := ambient_time * (0.026 + index * 0.005) + index * 0.34 + 0.19
		var progress := fposmod(pass_time + flight_altitude * 0.00026, 1.0)
		var glide := sin(pass_time * TAU)
		var base_x := 0.5 + side * 0.33
		if index == 2:
			base_x = lerpf(0.24, 0.79, progress)
		mote.position = viewport_size * Vector2(base_x + glide * 0.043, progress * 1.1 - 0.05)
		mote.rotation = glide * 0.18 + side * -0.13
		mote.scale = Vector2(side, 1.0) * (0.74 + index * 0.10)
		var fade := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.84, 1.0, progress))
		mote.modulate.a = fade * 0.40 * (0.46 if index == 2 else 0.61)


func _resize_scenery() -> void:
	viewport_size = get_viewport().get_visible_rect().size
	_move_motes()


func _refresh_graphics() -> void:
	var quality := int(GameState.settings["quality"])
	var cinematic := bool(GameState.settings["cinematic_light"])
	landscape.set_graphics(quality if flight_view else 2, cinematic and flight_view)
	if flight_view:
		ambient_count = [3, 2, 0][quality]
		for index in motes.size():
			motes[index].visible = index < ambient_count
		_move_motes()


func _change_world() -> void:
	entry_camera_y = INF
	last_camera_y = INF
	flight_altitude = 0.0
	landscape.set_altitude(0.0)
	_refresh_biome()


func _refresh_biome() -> void:
	var daylight := GameState.is_light_theme()
	var place := GameState.biome_index if flight_view or result_view else int(World.Place.CITY)
	landscape.set_appearance(place, daylight)
	for mote in motes:
		mote.set_appearance(place, daylight)
