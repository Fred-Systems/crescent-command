extends Node

const AUDIO_DIR: String = "res://assets/audio/"
const MAX_SFX_PLAYERS: int = 10

var streams: Dictionary = {}
var sfx_players: Array = []
var sfx_index: int = 0
var music_player: AudioStreamPlayer = null
var current_music: String = ""

func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("UI")
	for i in range(MAX_SFX_PLAYERS):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	_apply_volumes()

func _ensure_bus(name: String) -> void:
	if AudioServer.get_bus_index(name) >= 0:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, name)
	AudioServer.set_bus_send(idx, "Master")

func _apply_volumes() -> void:
	for bus_name in ["Music", "SFX", "UI"]:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx < 0:
			continue
		var kind: String = bus_name.to_lower()
		AudioServer.set_bus_volume_db(idx, SettingsManager.volume_db(kind))

func apply_settings() -> void:
	_apply_volumes()

func _stream(name: String) -> AudioStream:
	if streams.has(name):
		return streams[name]
	var path: String = AUDIO_DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	streams[name] = s
	return s

func play_sfx(name: String, volume_scale: float = 1.0, ui: bool = false) -> void:
	var s: AudioStream = _stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer = sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % sfx_players.size()
	p.stream = s
	p.bus = "UI" if ui else "SFX"
	p.volume_db = linear_to_db(clampf(volume_scale, 0.05, 1.0)) + (6.0 if ui else 0.0)
	p.play()

func play_music(name: String) -> void:
	if current_music == name and music_player.playing:
		return
	var s: AudioStream = _stream(name)
	if s == null:
		return
	current_music = name
	music_player.stream = s
	music_player.play()

func stop_music() -> void:
	music_player.stop()
	current_music = ""
