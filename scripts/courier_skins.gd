extends RefCounted

const CLASSIC := "courier"
const CATALOG := {
	CLASSIC: {
		"name": "Курьер", "description": "Тёмная фуражка, хвойный мундир и терракотовый шарф.", "price": 0,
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
}


static func portrait(id: String) -> Texture2D:
	var key := id if CATALOG.has(id) else CLASSIC
	return load("res://ui/courier/%s.webp" % key) as Texture2D
