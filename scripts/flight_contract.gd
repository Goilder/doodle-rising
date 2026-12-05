extends RefCounted

const World := preload("res://scripts/world_style.gd")

enum Kind { NONE, FIRST_LETTER, EXPRESS, PORTAL, STREAK, PATROL, HEIGHT, RELICS }

const EXPRESS_SECONDS := 12
const STREAK_GOAL := 2
const PATROL_GOAL := 4
const HEIGHT_GOAL := 1500
const RELIC_GOAL := 3
const BRIEFS := {
	Kind.FIRST_LETTER: {"title": "Первое письмо", "begin": World.Place.CITY},
	Kind.EXPRESS: {"title": "Экспресс", "task": "Доставь письмо за 12 секунд после подбора.",
		"begin": World.Place.CITY, "opens": World.Place.BEACH, "skin": "breeze"},
	Kind.PORTAL: {"title": "Между мирами", "task": "Забери письмо на пляже и доставь его через портал в Лунную оранжерею.",
		"begin": World.Place.BEACH, "opens": World.Place.GREENHOUSE, "skin": "dew"},
	Kind.STREAK: {"title": "Почтовая эстафета", "task": "Доставь два письма подряд без пропусков.",
		"begin": World.Place.GREENHOUSE, "opens": World.Place.COPPER, "skin": "brass"},
	Kind.PATROL: {"title": "Чистый маршрут", "task": "Победи четырёх врагов в Медном закате.",
		"begin": World.Place.COPPER, "opens": World.Place.FROST, "skin": "frost"},
	Kind.HEIGHT: {"title": "Выше сияния", "task": "Поднимись на 1500 единиц над стартом на Северных льдинах.",
		"begin": World.Place.FROST, "opens": World.Place.OBSERVATORY, "skin": "stargazer"},
	Kind.RELICS: {"title": "Орбитальная коллекция", "task": "Собери три звёздных оберега за один полёт.",
		"begin": World.Place.OBSERVATORY, "opens": World.Place.GROVE, "skin": "lantern"},
}

var kind: Kind
var completed := false
var streak := 0
var progress := 0


func _init(type: Kind = Kind.NONE) -> void:
	kind = type


func title() -> String:
	return BRIEFS[kind]["title"] if kind != Kind.NONE else ""


func reward_world() -> int:
	return BRIEFS[kind].get("opens", -1) if kind != Kind.NONE else -1


func reward_skin() -> String:
	return BRIEFS[kind].get("skin", "") if kind != Kind.NONE else ""


func record_delivery(seconds: float, crossed_portal: bool) -> void:
	if completed:
		return
	match kind:
		Kind.FIRST_LETTER:
			completed = true
		Kind.EXPRESS:
			completed = seconds <= EXPRESS_SECONDS
		Kind.PORTAL:
			completed = crossed_portal
		Kind.STREAK:
			streak += 1
			completed = streak >= STREAK_GOAL


func record_miss() -> void:
	if not completed:
		streak = 0


func record_objective(world: int, objective: Kind, amount := 1) -> bool:
	if kind != objective or completed or BRIEFS[kind]["begin"] != world:
		return false
	var target: int = {Kind.PATROL: PATROL_GOAL, Kind.HEIGHT: HEIGHT_GOAL, Kind.RELICS: RELIC_GOAL}[objective]
	var next := clampi(amount if objective == Kind.HEIGHT else progress + amount, progress, target)
	if next == progress:
		return false
	progress = next
	completed = progress == target
	return true


func status(seconds_left := -1) -> String:
	if completed:
		return "%s · Выполнено" % title()
	match kind:
		Kind.EXPRESS:
			if seconds_left == 0:
				return "Экспресс · Срок вышел"
			if seconds_left > 0:
				return "Экспресс · %d с" % seconds_left
		Kind.STREAK:
			return "%s · %d/%d" % [title(), streak, STREAK_GOAL]
		Kind.PATROL:
			return "%s · %d/%d" % [title(), progress, PATROL_GOAL]
		Kind.HEIGHT:
			return "%s · %d/%d" % [title(), progress, HEIGHT_GOAL]
		Kind.RELICS:
			return "%s · %d/%d" % [title(), progress, RELIC_GOAL]
	return title()
