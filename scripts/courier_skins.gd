extends RefCounted

const CLASSIC := "courier"
const ACTION_POSES := ["rise", "glide", "land", "throw_ready", "throw_release"]
const CATALOG := {
	CLASSIC: {
		"name": "Курьер", "description": "Тёмная фуражка, хвойный мундир и терракотовый шарф.", "price": 0,
		"poses": "rounded",
	},
	"moon": {
		"name": "Луна", "description": "Сиреневый шарф и полумесяц для ночных рейсов.", "price": 18,
	},
	"garden": {
		"name": "Сад", "description": "Лепестки сакуры и куртка цвета шалфея.", "price": 34,
	},
	"pilot": {
		"name": "Пилот", "description": "Медный шарф и очки для дальних маршрутов.", "price": 52,
	},
	"breeze": {
		"name": "Бриз", "description": "Соломенная шляпа и полосатый морской шарф.", "price": -1,
	},
	"dew": {
		"name": "Росинка", "description": "Мятный мундир и листок на фуражке.", "price": -1,
	},
	"brass": {
		"name": "Латунный вестник", "description": "Медная куртка и нашивка с шестерёнкой.", "price": -1,
	},
	"frost": {
		"name": "Северный курьер", "description": "Ушанка, тёплый воротник и ледяной шарф.", "price": -1,
	},
	"stargazer": {
		"name": "Звездочёт", "description": "Сиреневый костюм с эмблемой звезды.", "price": -1,
	},
	"lantern": {
		"name": "Фонарщик", "description": "Тёплый наряд и золотая кисточка.", "price": -1,
	},
	"santa": {
		"name": "Санта-курьер", "description": "Красная шубка, мягкий колпак и хвойный шарф.", "price": -1,
		"poses": "santa_motion",
		"idle_eyes": Vector4(0.502, 0.323, 0.624, 0.307), "idle_paw": Vector4(0.717, 0.704, 0.145, 0.22),
		"release_hand": Vector2(33.0, -52.0),
	},
	"elf": {
		"name": "Помощник Санты", "description": "Зелёный наряд, полосатый шарф и колокольчик.", "price": -1,
		"poses": "elf_motion",
		"idle_eyes": Vector4(0.489, 0.337, 0.609, 0.323), "idle_paw": Vector4(0.707, 0.706, 0.145, 0.22),
		"release_hand": Vector2(32.0, -53.0),
	},
}


static func portrait(id: String) -> Texture2D:
	var key := id if CATALOG.has(id) else CLASSIC
	return load("res://ui/courier/%s.webp" % key) as Texture2D


static func pose_frames(id: String) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	var skin: Dictionary = CATALOG.get(id, {})
	var folder: String = skin.get("poses", "")
	if folder.is_empty():
		return frames
	var path := "res://ui/courier/%s/" % folder
	frames.append(portrait(id) if id == CLASSIC else load(path + "idle.webp") as Texture2D)
	for pose: String in ACTION_POSES:
		frames.append(load(path + pose + ".webp") as Texture2D)
	return frames
