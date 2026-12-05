extends ColorRect

const World := preload("res://scripts/world_style.gd")
const PAPER_SHADER := preload("res://shaders/flight_paper.gdshader")
const CITY := "res://ui/menu/paper-city-menu.jpg"
const WORLDS := "res://ui/worlds/"

var paper := ShaderMaterial.new()
var illustration: Texture2D
var place := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.shader = PAPER_SHADER
	material = paper
	resized.connect(_fit_illustration)


func set_appearance(index: int, daylight: bool) -> void:
	if place != index:
		var path := CITY if index == World.Place.CITY else WORLDS + str(World.WORLDS[index]["id"]) + ".jpg"
		illustration = load(path) as Texture2D
		place = index
		paper.set_shader_parameter("illustration", illustration)
		_fit_illustration()
	var style: Dictionary = World.WORLDS[index]
	var tint: Color = style["ink"]
	var sunlight: Color = style["light"]
	var haze := tint.lerp(Color("#ded0bb") if daylight else Color("#354251"), 0.70)
	paper.set_shader_parameter("haze", Vector3(haze.r, haze.g, haze.b))
	paper.set_shader_parameter("sunlight", Vector3(sunlight.r, sunlight.g, sunlight.b))
	paper.set_shader_parameter("daylight", daylight)


func set_graphics(quality: int, cinematic: bool) -> void:
	paper.set_shader_parameter("mist_enabled", quality != 2)
	paper.set_shader_parameter("cinematic", cinematic)


func set_interface_backdrop(enabled: bool) -> void:
	paper.set_shader_parameter("interface_backdrop", enabled)


func set_altitude(altitude: float) -> void:
	var ascent := 1.0 - exp(-altitude / 4700.0)
	var slow_mist := fposmod(altitude * 0.00015 + 0.17, 1.44) - 0.22
	var fast_mist := fposmod(altitude * 0.00032 + 0.88, 1.52) - 0.26
	paper.set_shader_parameter("ascent", ascent)
	paper.set_shader_parameter("mist_heights", Vector2(slow_mist, fast_mist))


func _fit_illustration() -> void:
	if illustration == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var aspect := size.aspect() / (float(illustration.get_width()) / illustration.get_height())
	paper.set_shader_parameter("cover", Vector2(minf(1.0, aspect), minf(1.0, 1.0 / aspect)))
