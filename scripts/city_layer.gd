extends ColorRect

const SOFT := preload("res://scripts/soft_shape.gd")
const LIGHT := preload("res://scripts/paper_light.gd")
const World := preload("res://scripts/world_style.gd")
const NIGHT := [
	[Color("#657596"), Color("#435374"), Color("#e6bc8b")],
	[Color("#7396a1"), Color("#3d626e"), Color("#a5e5c4")],
	[Color("#9b7287"), Color("#66516b"), Color("#f7bc8d")],
]
const DAY := [
	[Color("#708299"), Color("#576b86"), Color("#fff1c3")],
	[Color("#679382"), Color("#4c7a77"), Color("#edfed8")],
	[Color("#bb8674"), Color("#936978"), Color("#fff0bc")],
]

var layer_index := 0
var haze: Texture2D
var paper: Color
var shade: Color
var lamp: Color


func _ready() -> void:
	color = Color.TRANSPARENT
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	haze = LIGHT.gradient()


func _draw() -> void:
	if size.x <= 0.0:
		return
	var biome := GameState.biome_index
	var style: Dictionary = World.WORLDS[biome]
	paper = style["ink"]
	shade = paper.darkened(0.24)
	lamp = style["light"]
	if biome < DAY.size():
		var colors: Array = (DAY if GameState.is_light_theme() else NIGHT)[biome]
		paper = colors[0]
		shade = colors[1]
		lamp = colors[2]
	var random := RandomNumberGenerator.new()
	random.seed = 75421 + layer_index
	match layer_index:
		0:
			_draw_sky_lantern(size * LIGHT.SOURCE, biome)
		1:
			_draw_distant_layers(random)
		2:
			_draw_landmarks(random, biome)


func _draw_sky_lantern(point: Vector2, biome: int) -> void:
	var light: Color = World.WORLDS[biome]["light"]
	_mist(point, Vector2(192, 172), Color(light, 0.31))
	_mist(point, Vector2(105, 105), Color(light, 0.39))
	draw_circle(point, 66.0, Color(light, 0.47), true, -1.0, true)
	draw_arc(point, 76.0, 3.25, 6.12, 44, Color(light, 0.35), 1.4, true)
	draw_arc(point, 88.0, 0.25, 2.67, 44, Color(light, 0.23), 1.3, true)
	if biome == 1:
		draw_arc(point + Vector2(11, -7), 52.0, 0.38, 3.59, 38, Color(lamp, 0.39), 2.2, true)
		for offset: Vector2 in [Vector2(-30, 2), Vector2(28, -18), Vector2(16, 29)]:
			draw_circle(point + offset, 2.1, Color(lamp, 0.63), true, -1.0, true)
	if biome == 2:
		for offset in [-19.0, 2.0, 24.0]:
			var middle := point + Vector2(0, offset)
			draw_line(middle + Vector2(-49, 0), middle + Vector2(49, 0), Color(lamp, 0.23), 2.4, true)
	match biome:
		World.Place.BEACH:
			for index in 5:
				var y := 55.0 + index * 36.0
				var width := 48.0 + index * 12.0
				_mist(point + Vector2(-20 - index * 9.0, y), Vector2(width, 10), Color(lamp, 0.20))
		World.Place.FROST:
			for index in 3:
				_mist(Vector2(size.x * (0.25 + 0.25 * index), size.y * (0.18 + 0.04 * index)),
					Vector2(183, 41), Color("#71e4c7").lerp(light, 0.25 * index) * Color(1, 1, 1, 0.28))
		World.Place.OBSERVATORY:
			draw_set_transform(point, -0.29, Vector2(1.0, 0.41))
			draw_arc(Vector2.ZERO, 114, 0, TAU, 48, Color(lamp, 0.40), 2.0, true)
			draw_arc(Vector2.ZERO, 131, PI * 0.35, TAU * 0.89, 46, Color(lamp, 0.23), 1.8, true)
			draw_set_transform(Vector2.ZERO)
		World.Place.GROVE:
			for index in 6:
				var t := float(index)
				var candle := point + Vector2(-t * 64.0, 78.0 + sin(t) * 28.0)
				_mist(candle, Vector2(38, 42), Color(lamp, 0.32))
				draw_circle(candle, 3.8, Color(lamp, 0.75), true, -1.0, true)


func _draw_distant_layers(random: RandomNumberGenerator) -> void:
	for index in 6:
		var side := 1.0 if index % 2 == 0 else -1.0
		var x := 0.0 if side > 0.0 else size.x
		var height := 122.0 + index * 190.0 + random.randf_range(-32.0, 32.0)
		var reach := minf(296.0, size.x * 0.34) * random.randf_range(0.82, 1.08)
		_mist(Vector2(x + side * reach * 0.37, height - 31), Vector2(reach * 0.87, 48), Color(lamp, 0.105))
		draw_set_transform(Vector2(x, height), 0.0, Vector2(side, 1.0))
		_sheet([Vector2(-82, -105), Vector2(16, -100), Vector2(reach * 0.31, -42),
			Vector2(reach * 0.62, -53), Vector2(reach, 20), Vector2(reach * 0.50, 49),
			Vector2(57, 91), Vector2(-82, 77)], Color(paper, 0.19), 29.0)
		_sheet([Vector2(-71, -15), Vector2(41, 12), Vector2(reach * 0.66, 3),
			Vector2(reach * 0.83, 25), Vector2(reach * 0.45, 59), Vector2(-71, 102)], Color(shade, 0.16), 28.0)
	draw_set_transform(Vector2.ZERO)


func _draw_landmarks(random: RandomNumberGenerator, biome: int) -> void:
	for index in 8:
		var side := 1.0 if index % 2 == 0 else -1.0
		var x := size.x * (0.075 if side > 0.0 else 0.925) + random.randf_range(-35.0, 35.0)
		var y := 115.0 + index * 155.0 + random.randf_range(-35.0, 35.0)
		var width := random.randf_range(70.0, 137.0)
		var height := random.randf_range(126.0, 208.0)
		draw_set_transform(Vector2(x, y), 0.0, Vector2(side, 1.0))
		match biome:
			World.Place.GREENHOUSE:
				_draw_greenhouse(width, height)
			World.Place.COPPER:
				_draw_cliff(width, height)
			World.Place.BEACH:
				_draw_beach(width, height, index)
			World.Place.FROST:
				_draw_frost(width, height)
			World.Place.OBSERVATORY:
				_draw_station(width, height)
			World.Place.GROVE:
				_draw_grove(width, height, index)
			_:
				_draw_tower(width, height, index)
	draw_set_transform(Vector2.ZERO)


func _draw_tower(width: float, height: float, index: int) -> void:
	var left := Vector2(-width * 0.56, 22)
	var peak := Vector2(-width * 0.14, -17)
	var right := Vector2(width * 0.60, 19)
	var joint := Vector2(width * 0.18, 42)
	var down := Vector2(0, height)
	_sheet([left, peak, right, joint], Color(paper.lightened(0.19), 0.37), 9.0)
	_sheet([left, joint, joint + down, left + down], Color(paper, 0.38), 9.0)
	_sheet([joint, right, right + down, joint + down], Color(shade, 0.48), 9.0)
	draw_line(peak, right, Color(lamp, 0.42), 1.7, true)
	for floor_index in range(1, 5):
		var y := 40.0 + floor_index * height * 0.16
		for column in 2:
			if (index + floor_index + column * 2) % 4 == 0:
				continue
			var x := left.x + width * (0.21 + column * 0.24)
			draw_line(Vector2(x, y + column * 5), Vector2(x, y + 8.0 + column * 5), Color(lamp, 0.56), 3.0, true)
	if index % 3 == 0:
		var mast := peak + Vector2(9, -38)
		draw_line(peak, mast, Color(lamp, 0.42), 2.0, true)
		_sheet([mast, mast + Vector2(30, 6), mast + Vector2(1, 16)], Color(lamp, 0.46), 3.0)
		draw_arc(Vector2(right.x + 19.0, 75.0), 26.0, 0.27, 1.85, 16, Color(lamp, 0.28), 1.7, true)


func _draw_greenhouse(width: float, height: float) -> void:
	var radius := width * 0.70
	var foot := Vector2(5, height * 0.60)
	for index in 3:
		var stem := foot + Vector2(index * width * 0.25 - width * 0.33, -10)
		var tip := stem + Vector2(width * (0.34 - 0.20 * index), -height * (0.50 + index * 0.12))
		draw_line(stem, tip, Color(lamp, 0.33), 2.3, true)
		_sheet([stem, stem.lerp(tip, 0.46) + Vector2(-23, -5), tip,
			stem.lerp(tip, 0.58) + Vector2(29, -7)], Color(paper, 0.38), 13.0)
		draw_circle(tip, 2.5, Color(lamp, 0.55), true, -1.0, true)
	var arch := foot + Vector2(0, -height * 0.48)
	_mist(arch, Vector2(radius, height * 0.45), Color(lamp, 0.18))
	draw_arc(arch, radius, PI, TAU, 30, Color(paper.lightened(0.32), 0.53), 2.0, true)
	for x in [-0.60, 0.0, 0.60]:
		var rib := Vector2(x * radius, 0.0)
		var top := arch + rib - Vector2(0, sqrt(1.0 - x * x) * radius)
		draw_line(top, foot + rib, Color(lamp, 0.21), 1.5, true)
	_sheet([foot + Vector2(-radius, 0), foot + Vector2(radius, 0),
		foot + Vector2(radius * 0.72, 30), foot + Vector2(-radius * 0.85, 37)], Color(shade, 0.49), 10.0)
	draw_line(foot - Vector2(radius, 0), foot + Vector2(radius, 0), Color(lamp, 0.42), 2.0, true)


func _draw_cliff(width: float, height: float) -> void:
	var ridge := Vector2(width * 0.24, -23.0)
	var ledge := Vector2(width * 0.81, height * 0.19)
	_sheet([Vector2(-width, -5), Vector2(-width * 0.34, -35), ridge, ledge,
		Vector2(width * 0.35, height * 0.49), Vector2(width * 0.61, height * 0.76),
		Vector2(-width, height)], Color(paper, 0.39), 19.0)
	_sheet([Vector2(-width, 12), ridge, Vector2(width * 0.05, height * 0.29),
		Vector2(width * 0.35, height * 0.49), Vector2(-width * 0.28, height)], Color(shade, 0.46), 16.0)
	draw_line(ridge, ledge, Color(lamp, 0.48), 2.1, true)
	for index in 4:
		var step := Vector2(index * 16.0, index * 12.0)
		draw_line(ridge + step - Vector2(width * 0.38, -9), ridge + step + Vector2(7, 11),
			Color(lamp, 0.35), 1.7, true)
	_mist(ledge + Vector2(-6, -2), Vector2(39, 29), Color(lamp, 0.26))


func _draw_beach(width: float, height: float, index: int) -> void:
	var center := Vector2(8, height * 0.31)
	SOFT.ellipse(self, center + Vector2(0, 35), Vector2(width * 0.94, 29), Color(paper, 0.37))
	SOFT.ellipse(self, center + Vector2(0, 22), Vector2(width * 0.83, 24), Color(lamp, 0.38))
	draw_arc(center + Vector2(25, 30), width * 0.74, 0.1, 2.55, 25, Color(lamp, 0.52), 2.2, true)
	var trunk := center + Vector2(-17, 16)
	var top := trunk + Vector2(44, -height * 0.71)
	draw_polyline(PackedVector2Array([trunk, trunk.lerp(top, 0.43) - Vector2(11, 0), top]), Color(shade, 0.61), 7.0, true)
	for direction in [-1, 1]:
		for span in [0.53, 0.78]:
			var tip := top + Vector2(direction * width * span, 27 + span * 26)
			_sheet([top, top.lerp(tip, 0.46) - Vector2(0, 20), tip,
				top.lerp(tip, 0.54) + Vector2(0, 9)], Color(paper.darkened(0.18), 0.56), 12.0)
	if index % 3 == 0:
		draw_arc(center + Vector2(width * 0.67, -10), 22, PI, TAU, 23, Color(lamp, 0.55), 2.2, true)


func _draw_frost(width: float, height: float) -> void:
	var crest := Vector2(width * 0.16, -height * 0.63)
	_sheet([Vector2(-width * 0.88, 52), crest, Vector2(width * 0.76, 49),
		Vector2(width * 0.48, height * 0.72), Vector2(-width * 0.70, height * 0.59)], Color(paper, 0.44), 8.0)
	_sheet([crest, Vector2(width * 0.24, 47), Vector2(width * 0.48, height * 0.72),
		Vector2(width * 0.76, 49)], Color(shade, 0.44), 7.0)
	_sheet([crest, Vector2(-width * 0.28, 12), Vector2(width * 0.22, 0), Vector2(width * 0.47, 21)], Color(lamp, 0.64), 7.0)
	for index in range(4):
		var at := crest + Vector2(index * 16.0 - 20.0, 88.0 + index * 21.0)
		draw_line(at, at + Vector2(-23, 24), Color(lamp, 0.50), 1.7, true)


func _draw_station(width: float, height: float) -> void:
	var dome := Vector2(6, -height * 0.17)
	var radius := width * 0.62
	draw_circle(dome, radius, Color(paper, 0.32), true, -1.0, true)
	draw_arc(dome, radius, PI, TAU, 28, Color(lamp, 0.64), 2.0, true)
	draw_line(dome - Vector2(radius, 0), dome + Vector2(radius, 0), Color(lamp, 0.55), 2.1, true)
	_sheet([dome - Vector2(radius, -14), dome + Vector2(radius, 14),
		Vector2(width * 0.44, height * 0.39), Vector2(-width * 0.45, height * 0.49)], Color(shade, 0.54), 13.0)
	for index in 3:
		draw_circle(Vector2(width * (index * 0.27 - 0.27), height * 0.13), 4.0, Color(lamp, 0.60), true, -1.0, true)
	var mast := dome + Vector2(28, -radius - 15)
	draw_line(dome + Vector2(18, -radius + 7), mast, Color(lamp, 0.59), 2.0, true)
	draw_circle(mast, 4.0, Color(lamp, 0.66), true, -1.0, true)
	_mist(mast, Vector2(30, 30), Color(lamp, 0.29))


func _draw_grove(width: float, height: float, index: int) -> void:
	var trunk := Vector2(-width * 0.24, height * 0.48)
	var crown := Vector2(22, -height * 0.44)
	draw_polyline(PackedVector2Array([trunk, trunk.lerp(crown, 0.48) - Vector2(15, 0), crown]), Color(shade, 0.58), 10.0, true)
	for branch in [-1.0, 1.0]:
		var end := crown + Vector2(branch * width * 0.38, height * 0.20)
		draw_line(trunk.lerp(crown, 0.66), end, Color(shade, 0.57), 4.0, true)
		SOFT.ellipse(self, end - Vector2(0, 22), Vector2(width * 0.54, height * 0.29), Color(paper, 0.41))
		var lantern := end + Vector2(branch * 10, 28 + index % 3 * 4)
		draw_line(end, lantern, Color(lamp, 0.52), 1.5, true)
		_mist(lantern, Vector2(29, 34), Color(lamp, 0.49))
		SOFT.ellipse(self, lantern, Vector2(7, 9), Color(lamp, 0.68))


func _mist(center: Vector2, radius: Vector2, color_core: Color) -> void:
	draw_texture_rect(haze, Rect2(center - radius, radius * 2.0), false, color_core)


func _sheet(corners: Array[Vector2], color: Color, radius: float) -> void:
	SOFT.fill(self, SOFT.rounded(corners, radius), color)
