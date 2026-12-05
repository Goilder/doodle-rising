extends CanvasLayer

const MENU := "res://scenes/main_menu.tscn"
const GAME := "res://scenes/game.tscn"
const RESULTS := "res://scenes/game_over.tscn"
const SETTINGS := "res://scenes/settings.tscn"
const SHOP := "res://scenes/shop.tscn"
const CONTRACTS := "res://scenes/contracts.tscn"
const HOLIDAY := "res://scenes/holiday_event.tscn"
const HELP := "res://scenes/flight_help.tscn"
const PRIVACY := "res://scenes/privacy.tscn"

var cover := ColorRect.new()
var transitioning := false
var shop_return := MENU
var holiday_return := MENU
var routes_return := MENU
var routes_place := -1


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover.modulate.a = 0.0
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open_shop(previous := MENU) -> void:
	if not transitioning:
		shop_return = previous
		go(SHOP)


func open_holiday(previous := MENU) -> void:
	if not transitioning:
		holiday_return = previous
		go(HOLIDAY)


func open_routes(place := -1, previous := MENU) -> void:
	if not transitioning:
		routes_place = place
		routes_return = previous
		go(CONTRACTS)


func go(scene: String) -> void:
	if transitioning:
		return
	transitioning = true
	cover.color = Color(FlightUI.DAY_PAPER if GameState.is_light_theme() else FlightUI.NIGHT_PAPER, 1.0)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	await create_tween().tween_property(cover, "modulate:a", 1.0, 0.18).finished
	var tree := get_tree()
	var previous := tree.current_scene.get_instance_id()
	if tree.change_scene_to_file(scene) == OK:
		tree.paused = false
		while tree.current_scene == null or tree.current_scene.get_instance_id() == previous:
			await tree.process_frame
	await create_tween().tween_property(cover, "modulate:a", 0.0, 0.25).finished
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false
