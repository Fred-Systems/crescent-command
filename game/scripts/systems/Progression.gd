extends Node

const SAVE_PATH: String = "user://progression.cfg"

var stats: Dictionary = {}
var achievements: Dictionary = {}
var unlocked: Array = []
var campaign_progress: int = 0

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		_defaults()
		return
	stats = cfg.get_value("player", "stats", {}).duplicate(true)
	achievements = cfg.get_value("player", "achievements", {}).duplicate(true)
	unlocked = cfg.get_value("player", "unlocked", []).duplicate(true)
	campaign_progress = int(cfg.get_value("player", "campaign", 0))
	_defaults(true)

func _defaults(preserve: bool = false) -> void:
	var base: Dictionary = {
		"games_played": 0, "wins": 0, "losses": 0, "buildings_built": 0,
		"enemies_destroyed": 0, "shots_fired": 0, "ore_mined": 0.0,
		"best_survival": 0.0, "campaign_wins": 0
	}
	for k in base.keys():
		if not preserve or not stats.has(k):
			stats[k] = base[k]
	if unlocked.is_empty():
		unlocked = ["hq", "solar_array", "rtg_generator", "regolith_harvester",
			"cable_node", "pulse_turret", "point_defense", "mortar_emplacement",
			"radar_array", "pulse_bolt", "mortar_shell", "flak_burst", "spy_probe"]

func save_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("player", "stats", stats)
	cfg.set_value("player", "achievements", achievements)
	cfg.set_value("player", "unlocked", unlocked)
	cfg.set_value("player", "campaign", campaign_progress)
	cfg.save(SAVE_PATH)

func has_unlock(id: String) -> bool:
	return id.is_empty() or unlocked.has(id)

func unlock(id: String) -> bool:
	if id.is_empty() or unlocked.has(id):
		return false
	unlocked.append(id)
	save_progress()
	Events.stats_changed.emit()
	return true

func record_result(won: bool, match_stats: Dictionary) -> void:
	stats["games_played"] = int(stats.get("games_played", 0)) + 1
	if won:
		stats["wins"] = int(stats.get("wins", 0)) + 1
	else:
		stats["losses"] = int(stats.get("losses", 0)) + 1
	for k in match_stats.keys():
		if k == "ore_mined" or k == "best_survival":
			stats[k] = float(stats.get(k, 0.0)) + float(match_stats[k])
		else:
			stats[k] = int(stats.get(k, 0)) + int(match_stats[k])
	_check_achievements()
	save_progress()
	Events.stats_changed.emit()

func advance_campaign(level_index: int) -> void:
	if level_index + 1 > campaign_progress:
		campaign_progress = mini(level_index + 1, 12)
		save_progress()

func _check_achievements() -> void:
	var checks: Dictionary = {
		"first_blood": int(stats.get("enemies_destroyed", 0)) >= 1,
		"architect": int(stats.get("buildings_built", 0)) >= 25,
		"veteran": int(stats.get("wins", 0)) >= 5,
		"commander": int(stats.get("wins", 0)) >= 15,
		"prospector": float(stats.get("ore_mined", 0.0)) >= 5000.0,
		"campaign_hero": int(stats.get("campaign_wins", 0)) >= 12
	}
	for k in checks.keys():
		if checks[k] and not achievements.has(k):
			achievements[k] = true

func achievement_count() -> int:
	return achievements.size()
