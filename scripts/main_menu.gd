extends Node

const HERO := preload("res://scripts/menu_art.gd")


func _ready() -> void:
	var root := FlightUI.layer(self)
	var column := FlightUI.layout(root, Vector2(450, 0), 11)
	column.add_child(FlightUI.label(GameState.current_biome.to_upper(), 24, FlightUI.PEACH, true))
	FlightUI.space(column, 9)
	var title := FlightUI.label("DOODLE\nRISING", 91, FlightUI.CREAM, true)
	title.add_theme_constant_override("line_spacing", -19)
	column.add_child(title)
	var hero := Control.new()
	hero.set_script(HERO)
	hero.custom_minimum_size.y = 305
	column.add_child(hero)
	column.add_child(FlightUI.button("Играть", func() -> void: SceneRouter.go(SceneRouter.GAME), true))
	column.add_child(FlightUI.button("Настройки", func() -> void: SceneRouter.go(SceneRouter.SETTINGS)))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		column.add_child(FlightUI.button("Выход", _quit))
	FlightUI.space(column, 15)
	column.add_child(FlightUI.label("РЕКОРД  %s" % GameState.best_score, 22, FlightUI.SOFT, true))


func _quit() -> void:
	get_tree().quit()
