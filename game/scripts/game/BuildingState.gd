class_name BuildingState
extends RefCounted

var id: String = ""
var owner: int = 0
var q: int = 0
var r: int = 0
var level: int = 1
var health: float = 100.0
var max_health: float = 100.0
var shield: float = 0.0
var max_shield: float = 0.0
var cooldown: float = 0.0
var disabled: float = 0.0
var burn: float = 0.0
var connected: bool = false
var last_fire: float = -99.0
var data: Dictionary = {}

func initialize(p_id: String, p_owner: int, p_q: int, p_r: int, p_data: Dictionary, p_level: int = 1) -> void:
	id = p_id
	owner = p_owner
	q = p_q
	r = p_r
	data = p_data
	level = clampi(p_level, 1, maxi(1, int(data.get("max_level", 3))))
	max_health = health_for_level(level)
	health = max_health
	max_shield = float(data.get("shield_hp", 0)) * (1.0 + 0.3 * float(level - 1))
	shield = max_shield

func health_for_level(p_level: int) -> float:
	return float(data.get("health", 100)) * (1.0 + 0.35 * float(maxi(0, p_level - 1)))

func prop(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, fallback)

func production_flux() -> float:
	return float(data.get("prod_flux", 0)) * pow(1.4, float(level - 1))

func production_ore() -> float:
	return float(data.get("prod_ore", 0)) * pow(1.4, float(level - 1))

func damage_mult() -> float:
	return float(data.get("damage_mult", 1.0)) * (1.0 + 0.25 * float(level - 1))

func upgrade_ore() -> float:
	return float(data.get("upgrade_ore", 60)) * float(level)

func upgrade_flux() -> float:
	return float(data.get("upgrade_flux", 40)) * float(level)

func key() -> String:
	return str(q) + "," + str(r)
