extends Node

const EFFECT_POOL_SIZE := 6
const EVENING_ROUTE := preload("res://audio/evening-route.wav")
const EFFECTS: Array[AudioStream] = [
	preload("res://audio/spring.wav"),
	preload("res://audio/throw.wav"),
	preload("res://audio/delivery.wav"),
	preload("res://audio/lift.wav"),
	preload("res://audio/stamp.wav"),
	preload("res://audio/recovery.wav"),
]

enum Cue { SPRING, THROW, DELIVERY, LIFT, STAMP, RECOVERY }

var music_player := AudioStreamPlayer.new()
var effects: Array[AudioStreamPlayer] = []
var next_player := 0
var background_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")
	music_player.bus = &"Music"
	music_player.volume_db = -10.0
	add_child(music_player)
	for index in EFFECT_POOL_SIZE:
		var sound := AudioStreamPlayer.new()
		sound.bus = &"SFX"
		add_child(sound)
		effects.append(sound)
	apply_settings()
	GameState.stamps_awarded.connect(func() -> void: cue(Cue.STAMP))
	set_process_input(OS.has_feature("web"))
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		_start_music()


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_start_music()
		set_process_input(false)


func _start_music() -> void:
	if background_paused or music_player.stream != null:
		return
	var track := EVENING_ROUTE.duplicate() as AudioStreamWAV
	track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	track.loop_end = roundi(track.get_length() * track.mix_rate)
	play_music(track)


func set_background_paused(paused: bool) -> void:
	background_paused = paused
	music_player.stream_paused = paused
	if not paused and not is_processing_input() and DisplayServer.get_name() != "headless":
		_start_music()


func cue(effect: Cue) -> void:
	play_effect(EFFECTS[effect])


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
