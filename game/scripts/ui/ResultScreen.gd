extends Control

signal action(name)

var won: bool = true
var stats: Dictionary = {}
var level_index: int = -1
var reward: Dictionary = {}

func initialize(p_won: bool, p_stats: Dictionary, p_level: int, p_reward: Dictionary) -> void:
	won = p_won
	stats = p_stats
	level_index = p_level
	reward = p_reward

func _ready() -> void:
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.88)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var p: PanelContainer = UI.panel()
	p.custom_minimum_size = Vector2(520, 0)
	center.add_child(p)
	var v: VBoxContainer = UI.box(true, 10)
	p.add_child(v)
	v.add_child(UI.label("VICTORY" if won else "DEFEAT", 40, UI.GREEN if won else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("The frontier remembers your command." if won else "Your network has fallen silent.", 17, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(" ", 6))
	v.add_child(UI.label("Structures built: %d     Rivals destroyed: %d" % [int(stats.get("buildings_built", 0)), int(stats.get("enemies_destroyed", 0))], 16, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("Shots fired: %d     Ore mined: %s" % [int(stats.get("shots_fired", 0)), CC.format_number(float(stats.get("ore_mined", 0.0)))], 16, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("Mission time: %02d:%02d" % [int(float(stats.get("best_survival", 0.0))) / 60, int(float(stats.get("best_survival", 0.0))) % 60], 16, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if won and not reward.is_empty():
		v.add_child(UI.label("REWARD  +%s flux  +%s ore  %s" % [str(reward.get("flux", 0)), str(reward.get("ore", 0)), str(reward.get("unlock", ""))], 16, UI.WARM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(" ", 6))
	var row: HBoxContainer = UI.box(false, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var replay: Button = UI.button("REPLAY", Vector2(150, 48))
	replay.pressed.connect(func(): action.emit("replay"))
	row.add_child(replay)
	if won and level_index >= 0 and level_index + 1 < ContentDB.campaign.size():
		var next_b: Button = UI.button("NEXT MISSION", Vector2(180, 48), UI.GREEN)
		next_b.pressed.connect(func(): action.emit("next"))
		row.add_child(next_b)
	var menu: Button = UI.button("MAIN MENU", Vector2(170, 48))
	menu.pressed.connect(func(): action.emit("menu"))
	row.add_child(menu)
	v.add_child(row)
