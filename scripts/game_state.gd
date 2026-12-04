extends Node

signal biome_changed
signal appearance_changed

const SAVE_PATH := "user://save.cfg"
const DEFAULTS := {"master": 1.0, "music": 0.8, "sfx": 0.9, "control_scheme": 0, "quality": 0, "appearance": 0}
const BIOMES := ["Бумажный город", "Лунная оранжерея", "Медный закат"]

var settings := DEFAULTS.duplicate()
var best_score := 0
var total_runs := 0
var unlocked_skins := PackedStringArray(["courier"])
var current_biome := BIOMES[0]
var biome_index := 0
var score := 0
var max_height := 0.0
var bonuses := 0
var charge := 0
var boost_active := false
var new_record := false
var run_active := false


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	best_score = maxi(0, int(config.get_value("progress", "best_score", 0)))
	total_runs = maxi(0, int(config.get_value("progress", "total_runs", 0)))
	unlocked_skins = PackedStringArray(config.get_value("progress", "unlocked_skins", unlocked_skins))
	for key in DEFAULTS:
		var value: Variant = config.get_value("settings", key, DEFAULTS[key])
		if key in ["master", "music", "sfx"]:
			settings[key] = clampf(float(value), 0.0, 1.0)
		elif key == "appearance":
			settings[key] = clampi(int(value), 0, 1)
		else:
			settings[key] = clampi(int(value), 0, 2)


func is_light_theme() -> bool:
	return int(settings["appearance"]) == 1


func toggle_theme() -> void:
	settings["appearance"] = 0 if is_light_theme() else 1
	save_progress()
	appearance_changed.emit()


func start_run() -> void:
	change_biome(0)
	score = 0
	max_height = 0.0
	bonuses = 0
	charge = 0
	boost_active = false
	new_record = false
	run_active = true


func change_biome(index: int) -> void:
	biome_index = posmod(index, BIOMES.size())
	current_biome = BIOMES[biome_index]
	biome_changed.emit()


func update_height(height: float) -> void:
	max_height = maxf(max_height, height)
	score = floori(max_height / 10.0) + bonuses


func award(points: int, charges: int = 0) -> void:
	bonuses += points
	charge = mini(5, charge + charges)
	update_height(max_height)


func finish_run() -> void:
	if not run_active:
		return
	run_active = false
	boost_active = false
	total_runs += 1
	new_record = score > best_score
	best_score = maxi(best_score, score)
	save_progress()


func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "total_runs", total_runs)
	config.set_value("progress", "unlocked_skins", unlocked_skins)
	for key in settings:
		config.set_value("settings", key, settings[key])
	var result := config.save(SAVE_PATH)
	if result != OK:
		push_warning("Не удалось сохранить прогресс. Код ошибки %s." % result)
