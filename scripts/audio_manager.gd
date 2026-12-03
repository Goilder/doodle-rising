extends Node

const EFFECT_POOL_SIZE := 6

var music_player := AudioStreamPlayer.new()
var effects: Array[AudioStreamPlayer] = []
var next_player := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")
	music_player.bus = &"Music"
	add_child(music_player)
	for index in EFFECT_POOL_SIZE:
		var sound := AudioStreamPlayer.new()
		sound.bus = &"SFX"
		add_child(sound)
		effects.append(sound)
	apply_settings()


func apply_settings() -> void:
	for bus in [&"Master", &"Music", &"SFX"]:
		var index := AudioServer.get_bus_index(bus)
		var level := float(GameState.settings[String(bus).to_lower()])
		AudioServer.set_bus_mute(index, level <= 0.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))


func play_music(stream: AudioStream) -> void:
	if music_player.stream == stream:
		return
	music_player.stop()
	music_player.stream = stream
	if stream != null:
		music_player.play()


func play_effect(stream: AudioStream) -> void:
	if stream == null:
		return
	var sound := effects[next_player]
	next_player = (next_player + 1) % effects.size()
	sound.stream = stream
	sound.play()
