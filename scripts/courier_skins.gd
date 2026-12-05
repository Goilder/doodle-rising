extends RefCounted

const CLASSIC := "courier"
const CATALOG := {
	CLASSIC: {
		"name": "Курьер", "description": "Тёмная фуражка, хвойный мундир и терракотовый шарф.", "price": 0,
		"scarf": Color("#bd5638"), "coat": Color("#4d6c57"), "boots": Color("#e4b374"), "face": Color("#f5d399"),
	},
	"moon": {
		"name": "Луна", "description": "Сиреневый шарф и полумесяц для ночных рейсов.", "price": 18,
		"scarf": Color("#aea0d8"), "coat": Color("#939cc6"), "boots": Color("#686789"), "face": Color("#ecedff"),
	},
	"garden": {
		"name": "Сад", "description": "Лепестки сакуры и куртка цвета шалфея.", "price": 34,
		"scarf": Color("#db8fab"), "coat": Color("#81b49a"), "boots": Color("#63877b"), "face": Color("#fff0e8"),
	},
	"pilot": {
		"name": "Пилот", "description": "Медный шарф и очки для дальних маршрутов.", "price": 52,
		"scarf": Color("#c8815c"), "coat": Color("#7299ab"), "boots": Color("#675e75"), "face": Color("#ffe4bb"),
	},
	"breeze": {
		"name": "Бриз", "description": "Соломенная шляпа и полосатый морской шарф.", "price": -1,
		"scarf": Color("#eaa08b"), "coat": Color("#4aaea3"), "boots": Color("#776e68"), "face": Color("#fff1d2"),
	},
	"dew": {
		"name": "Росинка", "description": "Зелёный плащ со светящимся листком.", "price": -1,
		"scarf": Color("#b0dfad"), "coat": Color("#62a992"), "boots": Color("#486c74"), "face": Color("#e7f7d8"),
	},
	"brass": {
		"name": "Латунный вестник", "description": "Медная куртка и нашивка с шестерёнкой.", "price": -1,
		"scarf": Color("#d28061"), "coat": Color("#ac815e"), "boots": Color("#725c66"), "face": Color("#ffe8c8"),
	},
	"frost": {
		"name": "Северный курьер", "description": "Ушанка, тёплый воротник и ледяной шарф.", "price": -1,
		"scarf": Color("#81c5dc"), "coat": Color("#758bb8"), "boots": Color("#536380"), "face": Color("#eaf5fe"),
	},
	"stargazer": {
		"name": "Звездочёт", "description": "Сиреневый костюм с эмблемой звезды.", "price": -1,
		"scarf": Color("#c6a9ec"), "coat": Color("#8586cb"), "boots": Color("#5d528a"), "face": Color("#f4e7ff"),
	},
	"lantern": {
		"name": "Фонарщик", "description": "Тёплый наряд и золотая кисточка.", "price": -1,
		"scarf": Color("#eea291"), "coat": Color("#ad6b8c"), "boots": Color("#744c69"), "face": Color("#fff0d6"),
	},
}
