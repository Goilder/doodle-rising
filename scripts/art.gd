class_name PaperArt
extends Node2D

const SOFT := preload("res://scripts/soft_shape.gd")
const INK := Color("#4c485b")
const SKINS := preload("res://scripts/courier_skins.gd")
const TOON := preload("res://shaders/toon_outline.gdshader")
const LIGHT := preload("res://scripts/paper_light.gd")

var facing := 1.0
var wind := 0.0
var skin_id := SKINS.CLASSIC:
	set(value):
		skin_id = value
		queue_redraw()


func _ready() -> void:
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	material = toon
	GameState.graphics_changed.connect(_refresh_light)
	GameState.biome_changed.connect(_refresh_light)
	_refresh_light()


func _refresh_light() -> void:
	var toon := material as ShaderMaterial
	var color: Color = LIGHT.TINTS[GameState.biome_index]
	toon.set_shader_parameter("cinematic", bool(GameState.settings["cinematic_light"]))
	toon.set_shader_parameter("light_tint", Vector3(color.r, color.g, color.b))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var tail := clampf(wind * facing * 0.020, -11.0, 11.0)
	var palette: Dictionary = SKINS.CATALOG[skin_id]
	var scarf: Color = palette["scarf"]
	var coat: Color = palette["coat"]
	var boots: Color = palette["boots"]
	var face: Color = palette["face"]
	SOFT.fill(self, SOFT.rounded([Vector2(-13, 1), Vector2(-30, 2), Vector2(-46, 22 + tail),
		Vector2(-36, 27 + tail), Vector2(-19, 17), Vector2(-10, 14)], 11.0), scarf)
	SOFT.ellipse(self, Vector2(-14, 28), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(14, 28), Vector2(11, 6), boots)
	SOFT.ellipse(self, Vector2(1, 15), Vector2(24, 15), coat.darkened(0.13))
	SOFT.ellipse(self, Vector2(2, 12), Vector2(22, 14), coat)
	SOFT.ellipse(self, Vector2(11, 18), Vector2(10, 8), Color("#eacba8"))
	draw_line(Vector2(5, 16), Vector2(11, 20), Color("#bf967c"), 1.4, true)
	draw_line(Vector2(11, 20), Vector2(17, 15), Color("#bf967c"), 1.4, true)
	SOFT.ellipse(self, Vector2(3, -18), Vector2(33, 29), face.darkened(0.16))
	SOFT.ellipse(self, Vector2(5, -21), Vector2(32, 27), face)
	SOFT.ellipse(self, Vector2(-7, -39), Vector2(13, 5), Color("#fff9eb"))
	SOFT.ellipse(self, Vector2(8, 2), Vector2(24, 6), scarf)
	draw_line(Vector2(-11, -44), Vector2(-15, -54), Color("#967765"), 2.6, true)
	draw_circle(Vector2(-16, -55), 4.5, Color("#f0c879"), true, -1.0, true)
	for x in [9.0, 23.0]:
		SOFT.ellipse(self, Vector2(x, -21), Vector2(2.6, 3.6), INK)
	SOFT.ellipse(self, Vector2(27, -13), Vector2(4, 2.2), Color("#ecb4a1"))
	draw_arc(Vector2(16, -14), 3.9, 0.18, 2.65, 12, INK, 1.55, true)
	_draw_accessory(face)
	draw_set_transform(Vector2.ZERO)


func _draw_accessory(face: Color) -> void:
	match skin_id:
		"moon":
			draw_circle(Vector2(-11, -32), 8.0, Color("#bd9fdd"), true, -1.0, true)
			draw_circle(Vector2(-7, -35), 6.5, face, true, -1.0, true)
		"garden":
			var flower := Vector2(-14, -33)
			for index in 5:
				var tip := flower + Vector2.from_angle(index * TAU / 5.0) * 5.0
				draw_circle(tip, 4.1, Color("#e3a2b9"), true, -1.0, true)
			draw_circle(flower, 3.2, Color("#ffe3a2"), true, -1.0, true)
		"pilot":
			var leather := Color("#80594f")
			draw_line(Vector2(-29, -29), Vector2(32, -32), leather, 4.0, true)
			for x in [5.0, 22.0]:
				SOFT.ellipse(self, Vector2(x, -32), Vector2(9, 6), leather)
				SOFT.ellipse(self, Vector2(x, -32), Vector2(6.6, 4), Color("#bfd9de"))
