class_name PlayerState
extends RefCounted

var index: int = 0
var display_name: String = "Command"
var color: Color = Color(0.3, 0.8, 1.0)
var is_human: bool = true
var personality_id: String = ""
var difficulty_id: String = "veteran"
var flux: float = 180.0
var ore: float = 160.0
var max_flux: float = 2500.0
var max_ore: float = 2500.0
var research: float = 0.0
var alive: bool = true
var kills: int = 0
var buildings_built: int = 0
var shots_fired: int = 0
var ore_mined: float = 0.0
var accuracy_mod: float = 1.0
var aggression_mod: float = 1.0
var economy_efficiency: float = 1.0
var jam_time: float = 0.0
var last_attacked: float = -999.0

func can_afford(ore_cost: float, flux_cost: float) -> bool:
	return ore >= ore_cost and flux >= flux_cost

func spend(ore_cost: float, flux_cost: float) -> bool:
	if not can_afford(ore_cost, flux_cost):
		return false
	ore -= ore_cost
	flux -= flux_cost
	return true

func refund(ore_cost: float, flux_cost: float) -> void:
	ore = mini(ore + ore_cost, max_ore)
	flux = mini(flux + flux_cost, max_flux)

func add_flux(amount: float) -> void:
	flux = clampf(flux + amount, 0.0, max_flux)

func add_ore(amount: float) -> void:
	ore = clampf(ore + amount, 0.0, max_ore)
	if amount > 0.0:
		ore_mined += amount
