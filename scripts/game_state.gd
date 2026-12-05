extends Node

signal biome_changed
signal appearance_changed
signal graphics_changed
signal stamps_awarded

const SAVE_PATH := "user://save.cfg"
const SKINS := preload("res://scripts/courier_skins.gd")
const Contract := preload("res://scripts/flight_contract.gd")
const World := preload("res://scripts/world_style.gd")
const Holiday := preload("res://scripts/holiday_season.gd")
const THROW_ACTION := &"throw_letter"
const POINTS_PER_STAMP := 500
const DEFAULTS := {
	"master": 1.0, "music": 0.8, "sfx": 0.9, "control_scheme": 0,
	"quality": 0, "appearance": 0, "cinematic_light": false,
}

var settings := DEFAULTS.duplicate()
var best_score := 0
var total_runs := 0
var unlocked_skins := PackedStringArray([SKINS.CLASSIC])
var unlocked_worlds := PackedStringArray(["city"])
var equipped_skin := SKINS.CLASSIC
var stamps := 0
var earned_stamps := 0
var current_biome: String = World.WORLDS[World.Place.CITY]["name"]
var biome_index := 0
var score := 0
var max_height := 0.0
var bonuses := 0
var delivered_letters := 0
var holiday_letters := 0
var run_holiday_letters := 0
var run_holiday_rewards := PackedStringArray()
var holiday_world_available := false
var charge := 0
var boost_active := false
var new_record := false
var run_active := false
var first_delivery_done := false
var combat_tip_seen := false
var selected_contract := Contract.Kind.NONE
var selected_world: int = World.Place.CITY
var flight_contract := Contract.new()
var finish_reason := ""
var finished_backdrop_altitude := 0.0
var new_world := -1
var new_skin := ""


func _ready() -> void:
	_register_throw_action()
	if OS.has_feature("mobile") or OS.has_feature("web"):
		Engine.max_fps = 60
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	best_score = maxi(0, int(config.get_value("progress", "best_score", 0)))
	total_runs = maxi(0, int(config.get_value("progress", "total_runs", 0)))
	first_delivery_done = bool(config.get_value("progress", "first_delivery_done", false))
	holiday_letters = maxi(0, int(config.get_value("progress", "holiday_letters", 0)))
	combat_tip_seen = bool(config.get_value("progress", "combat_tip_seen", false))
	unlocked_skins = PackedStringArray(config.get_value("progress", "unlocked_skins", unlocked_skins))
	if not unlocked_skins.has(SKINS.CLASSIC):
		unlocked_skins.append(SKINS.CLASSIC)
	var saved_worlds := PackedStringArray(config.get_value("progress", "unlocked_worlds", unlocked_worlds))
	for index in World.PERMANENT_COUNT:
		var id: String = World.WORLDS[index]["id"]
		if saved_worlds.has(id) and not unlocked_worlds.has(id):
			unlocked_worlds.append(id)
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
	holiday_world_available = Holiday.is_open()
	var kind := selected_contract if can_start_contract(selected_contract) else Contract.Kind.NONE
	var seasonal_start := selected_world == World.Place.HOLIDAY and holiday_world_available
	var start := selected_world if seasonal_start or is_world_unlocked(selected_world) else int(World.Place.CITY)
	if kind == Contract.Kind.NONE and start == World.Place.CITY and not first_delivery_done:
		kind = Contract.Kind.FIRST_LETTER
	if kind != Contract.Kind.NONE:
		start = int(Contract.BRIEFS[kind]["begin"])
	flight_contract = Contract.new(kind)
	finish_reason = ""
	finished_backdrop_altitude = 0.0
	new_world = -1
	new_skin = ""
	change_biome(start)
	score = 0
	max_height = 0.0
	bonuses = 0
	delivered_letters = 0
	run_holiday_letters = 0
	run_holiday_rewards.clear()
	earned_stamps = 0
	charge = 0
	boost_active = false
	new_record = false
	run_active = true


func change_biome(index: int) -> void:
	if index < 0 or index >= run_world_count():
		return
	biome_index = index
	current_biome = World.WORLDS[biome_index]["name"]
	biome_changed.emit()


func run_world_count() -> int:
	return World.WORLDS.size() if holiday_world_available else World.PERMANENT_COUNT


func is_world_unlocked(index: int) -> bool:
	return index >= 0 and index < World.PERMANENT_COUNT and unlocked_worlds.has(World.WORLDS[index]["id"])


func can_start_contract(kind: Contract.Kind) -> bool:
	return Contract.BRIEFS.has(kind) and is_world_unlocked(Contract.BRIEFS[kind]["begin"])


func claim_contract_reward() -> void:
	if not flight_contract.completed:
		return
	var destination := flight_contract.reward_world()
	var skin := flight_contract.reward_skin()
	var changed := false
	if destination >= 0 and not is_world_unlocked(destination):
		unlocked_worlds.append(World.WORLDS[destination]["id"])
		new_world = destination
		changed = true
	if not skin.is_empty() and not unlocked_skins.has(skin):
		unlocked_skins.append(skin)
		new_skin = skin
		changed = true
	if changed:
		save_progress()


func record_holiday_delivery() -> String:
	if not holiday_world_available or not run_active:
		return ""
	holiday_letters += 1
	run_holiday_letters += 1
	var reward := ""
	for skin: String in Holiday.REWARDS:
		if holiday_letters >= Holiday.REWARDS[skin] and not unlocked_skins.has(skin):
			unlocked_skins.append(skin)
			run_holiday_rewards.append(skin)
			reward = skin
	save_progress()
	return reward


func update_height(height: float) -> void:
	max_height = maxf(max_height, height)
	score = floori(max_height / 10.0) + bonuses


func award(points: int, charges: int = 0) -> void:
	bonuses += points
	charge = mini(5, charge + charges)
	update_height(max_height)


func finish_run(reason := "", backdrop_altitude := 0.0) -> void:
	if not run_active:
		return
	run_active = false
	finish_reason = reason
	finished_backdrop_altitude = backdrop_altitude
	boost_active = false
	total_runs += 1
	new_record = score > best_score
	best_score = maxi(best_score, score)
	claim_contract_reward()
	earned_stamps = floori(float(score) / POINTS_PER_STAMP)
	stamps += earned_stamps
	save_progress()
	if earned_stamps > 0:
		stamps_awarded.emit()


func select_skin(id: String) -> Error:
	if not SKINS.CATALOG.has(id):
		return ERR_INVALID_PARAMETER
	if equipped_skin == id:
		return OK
	var was_owned := unlocked_skins.has(id)
	var price := 0 if was_owned else int(SKINS.CATALOG[id]["price"])
	if price < 0 or stamps < price:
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
	config.set_value("progress", "first_delivery_done", first_delivery_done)
	config.set_value("progress", "holiday_letters", holiday_letters)
	config.set_value("progress", "combat_tip_seen", combat_tip_seen)
	config.set_value("progress", "unlocked_skins", unlocked_skins)
	config.set_value("progress", "unlocked_worlds", unlocked_worlds)
	config.set_value("progress", "equipped_skin", equipped_skin)
	config.set_value("progress", "stamps", stamps)
	for key in settings:
		config.set_value("settings", key, settings[key])
	var result := config.save(SAVE_PATH)
	if result != OK:
		push_warning("Не удалось сохранить прогресс. Код ошибки %s." % result)
	return result
