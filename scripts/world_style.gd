extends RefCounted

enum Place { CITY, GREENHOUSE, COPPER, BEACH, FROST, OBSERVATORY, GROVE, HOLIDAY }
enum Boost { TAILWIND, LIFT, SHIELD }

const PERMANENT_COUNT := int(Place.HOLIDAY)
const BOOST_HINTS := ["Боковое ускорение", "Подброс вверх", "Щит на одно столкновение"]

# Shared materials for the scene, gameplay objects and the location picker.
const WORLDS: Array[Dictionary] = [
	{"id": "city", "name": "Бумажный город", "detail": "Крыши почтовых башен и бумажные самолётики.",
		"gap": Vector2i(112, 152), "surface": Color("#b2d8c6"), "edge": Color("#80aa9c"),
		"accent": Color("#df9d8a"), "light": Color("#ffe1b3"), "sky": Vector3.ONE,
		"ink": Color("#667a9a"), "boost": Boost.TAILWIND, "pickup": "Попутное письмо"},
	{"id": "greenhouse", "name": "Лунная оранжерея", "detail": "Стеклянные купола, листья и светящиеся семена.",
		"gap": Vector2i(108, 145), "surface": Color("#9fcdb2"), "edge": Color("#5d9684"),
		"accent": Color("#c1eaa6"), "light": Color("#cfe8ff"), "sky": Vector3(0.69, 0.94, 1.34),
		"ink": Color("#588e85"), "boost": Boost.LIFT, "pickup": "Пушистое семечко"},
	{"id": "copper", "name": "Медный закат", "detail": "Слоистые каньоны, заклёпки и медные змеи.",
		"gap": Vector2i(116, 156), "surface": Color("#dda777"), "edge": Color("#a56d59"),
		"accent": Color("#e7a067"), "light": Color("#ffd199"), "sky": Vector3(1.29, 0.86, 0.69),
		"ink": Color("#9d6b73"), "boost": Boost.SHIELD, "pickup": "Медный оберег"},
	{"id": "beach", "name": "Приливный пляж", "detail": "Песчаные косы, полосатые буи и почта в ракушках.",
		"gap": Vector2i(101, 144), "surface": Color("#f0d7a1"), "edge": Color("#ba9261"),
		"accent": Color("#2fb7ac"), "light": Color("#ffe9a8"), "sky": Vector3(0.73, 1.24, 1.28),
		"ink": Color("#70b7bb"), "boost": Boost.TAILWIND, "pickup": "Морской ветер"},
	{"id": "frost", "name": "Северные льдины", "detail": "Снег, бирюзовое сияние и прозрачные льдины.",
		"gap": Vector2i(107, 151), "surface": Color("#cbe6f5"), "edge": Color("#81accb"),
		"accent": Color("#62bad2"), "light": Color("#bcf7f0"), "sky": Vector3(0.68, 1.08, 1.36),
		"ink": Color("#8ab8dd"), "boost": Boost.LIFT, "pickup": "Ледяное перо"},
	{"id": "observatory", "name": "Звёздная станция", "detail": "Орбитальные площадки, купола и бумажные кометы.",
		"gap": Vector2i(110, 150), "surface": Color("#c0b9e8"), "edge": Color("#8276b6"),
		"accent": Color("#c99be8"), "light": Color("#e5c4ff"), "sky": Vector3(0.93, 0.80, 1.42),
		"ink": Color("#9e86ce"), "boost": Boost.SHIELD, "pickup": "Звёздный оберег"},
	{"id": "grove", "name": "Сад фонарей", "detail": "Розовые кроны, ветви и свет бумажных фонарей.",
		"gap": Vector2i(104, 149), "surface": Color("#e8afbd"), "edge": Color("#a97793"),
		"accent": Color("#eaa2a8"), "light": Color("#ffd5ad"), "sky": Vector3(1.19, 0.87, 1.07),
		"ink": Color("#b783a1"), "boost": Boost.TAILWIND, "pickup": "Танец лепестков"},
	{"id": "holiday", "name": "Почта Санты", "detail": "Заснеженные крыши, гирлянды и письма с золотыми печатями.",
		"gap": Vector2i(106, 149), "surface": Color("#d6e8d5"), "edge": Color("#779688"),
		"accent": Color("#b34e58"), "light": Color("#ffe0a2"), "sky": Vector3(0.94, 1.04, 1.20),
		"ink": Color("#75839d"), "boost": Boost.LIFT, "pickup": "Подарок Санты"},
]


static func illustration_path(place: int) -> String:
	if place == Place.CITY:
		return "res://ui/menu/paper-city-menu.jpg"
	return "res://ui/worlds/%s.jpg" % WORLDS[place]["id"]
