extends RefCounted

const CLASSIC := "courier"
const CATALOG := {
	CLASSIC: {
		"name": "Курьер", "description": "Уютный шарф и мятная куртка.", "price": 0,
		"scarf": Color("#e6a18b"), "coat": Color("#a1c8b3"), "boots": Color("#747a9c"), "face": Color("#fff1da"),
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
}
