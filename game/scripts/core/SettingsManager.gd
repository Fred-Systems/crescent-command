extends Node

const SAVE_PATH: String = "user://settings.cfg"

var music_volume: float = 0.65
var sfx_volume: float = 0.8
var ui_volume: float = 0.7
var vibration: bool = true
var show_grid: bool = true
var show_fog: bool = true
var zoom_sensitivity: float = 1.0
var difficulty: String = "veteran"
var default_map: String = "cradle_basin"

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	ui_volume = float(cfg.get_value("audio", "ui", ui_volume))
	vibration = bool(cfg.get_value("input", "vibration", vibration))
	show_grid = bool(cfg.get_value("display", "grid", show_grid))
	show_fog = bool(cfg.get_value("display", "fog", show_fog))
	zoom_sensitivity = float(cfg.get_value("input", "zoom", zoom_sensitivity))
	difficulty = str(cfg.get_value("game", "difficulty", difficulty))
	default_map = str(cfg.get_value("game", "map", default_map))

func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("input", "vibration", vibration)
	cfg.set_value("input", "zoom", zoom_sensitivity)
	cfg.set_value("display", "grid", show_grid)
	cfg.set_value("display", "fog", show_fog)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("game", "map", default_map)
	cfg.save(SAVE_PATH)

func volume_db(kind: String) -> float:
	var v: float = 0.7
	match kind:
		"music": v = music_volume
		"sfx": v = sfx_volume
		"ui": v = ui_volume
	if v <= 0.01:
		return -80.0
	return linear_to_db(clampf(v, 0.01, 1.0))
