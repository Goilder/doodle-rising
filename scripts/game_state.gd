extends Node

signal biome_changed
signal appearance_changed
signal graphics_changed

const SAVE_PATH := "user://save.cfg"
const SKINS := preload("res://scripts/courier_skins.gd")
const THROW_ACTION := &"throw_letter"
const POINTS_PER_STAMP := 90
const STAMPS_PER_DELIVERY := 3
const DEFAULTS := {
	"master": 1.0, "music": 0.8, "sfx": 0.9, "control_scheme": 0,
	"quality": 0, "appearance": 0, "cinematic_light": false,
}
const BIOMES := ["Бумажный город", "Лунная оранжерея", "Медный закат"]

var settings := DEFAULTS.duplicate()
var best_score := 0
var total_runs := 0
var unlocked_skins := PackedStringArray([SKINS.CLASSIC])
var equipped_skin := SKINS.CLASSIC
var stamps := 0
var earned_stamps := 0
var current_biome := BIOMES[0]
var biome_index := 0
var score := 0
var max_height := 0.0
var bonuses := 0
var delivered_letters := 0
var charge := 0
var boost_active := false
var new_record := false
var run_active := false


func _ready() -> void:
	_register_throw_action()
	if OS.has_feature("mobile") or OS.has_feature("web"):
		Engine.max_fps = 60
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	best_score = maxi(0, int(config.get_value("progress", "best_score", 0)))
	total_runs = maxi(0, int(config.get_value("progress", "total_runs", 0)))
	unlocked_skins = PackedStringArray(config.get_value("progress", "unlocked_skins", unlocked_skins))
	if not unlocked_skins.has(SKINS.CLASSIC):
		unlocked_skins.append(SKINS.CLASSIC)
	var saved_skin := str(config.get_value("progress", "equipped_skin", SKINS.CLASSIC))
	if SKINS.CATALOG.has(saved_skin) and unlocked_skins.has(saved_skin):
		equipped_skin = saved_skin
	stamps = maxi(0, int(config.get_value("progress", "stamps", 0)))
	for key in DEFAULTS:
		var value: Variant = config.get_value("settings", key, DEFAULTS[key])
		if key in ["master", "music", "sfx"]:
			settings[key] = clampf(float(value), 0.0, 1.0)
		elif key == "appearance":
			settings[key] = clampi(int(value), 0, 1)
		elif key == "cinematic_light":
			settings[key] = bool(value)
		else:
			settings[key] = clampi(int(value), 0, 2)


func _register_throw_action() -> void:
	# Старые версии проекта назначали пробел на «Взлёт».
	for event in InputMap.action_get_events(&"activate_boost"):
		if event is InputEventKey and (event.physical_keycode == KEY_SPACE or event.keycode == KEY_SPACE):
			InputMap.action_erase_event(&"activate_boost", event)
	if InputMap.has_action(THROW_ACTION):
		return
	InputMap.add_action(THROW_ACTION)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.device = -1
	InputMap.action_add_event(THROW_ACTION, key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.device = -1
	InputMap.action_add_event(THROW_ACTION, pad)


func is_light_theme() -> bool:
	return int(settings["appearance"]) == 1


func toggle_theme() -> void:
	settings["appearance"] = 0 if is_light_theme() else 1
	save_progress()
	appearance_changed.emit()


func set_quality(quality: int) -> void:
	settings["quality"] = clampi(quality, 0, 2)
	save_progress()
	graphics_changed.emit()


func toggle_cinematic_light() -> void:
	settings["cinematic_light"] = not settings["cinematic_light"]
	save_progress()
	graphics_changed.emit()


func start_run() -> void:
	change_biome(0)
	score = 0
	max_height = 0.0
	bonuses = 0
	delivered_letters = 0
	earned_stamps = 0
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
	earned_stamps = floori(float(score) / POINTS_PER_STAMP) + delivered_letters * STAMPS_PER_DELIVERY
	stamps += earned_stamps
	save_progress()


func select_skin(id: String) -> Error:
	if not SKINS.CATALOG.has(id):
		return ERR_INVALID_PARAMETER
	if equipped_skin == id:
		return OK
	var was_owned := unlocked_skins.has(id)
	var price := 0 if was_owned else int(SKINS.CATALOG[id]["price"])
	if stamps < price:
		return ERR_UNAVAILABLE
	var previous_skin := equipped_skin
	if not was_owned:
		unlocked_skins.append(id)
	stamps -= price
	equipped_skin = id
	var result := save_progress()
	if result != OK:
		equipped_skin = previous_skin
		stamps += price
		if not was_owned:
			unlocked_skins.remove_at(unlocked_skins.find(id))
	return result


func save_progress() -> Error:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "total_runs", total_runs)
	config.set_value("progress", "unlocked_skins", unlocked_skins)
	config.set_value("progress", "equipped_skin", equipped_skin)
	config.set_value("progress", "stamps", stamps)
	for key in settings:
		config.set_value("settings", key, settings[key])
	var result := config.save(SAVE_PATH)
	if result != OK:
		push_warning("Не удалось сохранить прогресс. Код ошибки %s." % result)
	return result
