extends Control

signal back

func _ready() -> void:
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.86)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var p: PanelContainer = UI.panel()
	p.custom_minimum_size = Vector2(560, 0)
	center.add_child(p)
	var v: VBoxContainer = UI.box(true, 10)
	p.add_child(v)
	v.add_child(UI.label("COMMAND RECORD", 28, UI.ACCENT))
	var s: Dictionary = Progression.stats
	var pairs: Array = [
		["Missions played", str(s.get("games_played", 0))],
		["Victories", str(s.get("wins", 0))],
		["Defeats", str(s.get("losses", 0))],
		["Structures built", str(s.get("buildings_built", 0))],
		["Rivals destroyed", str(s.get("enemies_destroyed", 0))],
		["Shots fired", str(s.get("shots_fired", 0))],
		["Ore mined", CC.format_number(float(s.get("ore_mined", 0.0)))],
		["Campaign progress", "%d / 12" % int(Progression.campaign_progress)]
	]
	for pair in pairs:
		var row: HBoxContainer = UI.box(false, 8)
		var l: Label = UI.label(str(pair[0]), 16, UI.MUTED)
		l.custom_minimum_size = Vector2(220, 0)
		var r: Label = UI.label(str(pair[1]), 16, UI.TEXT)
		row.add_child(l)
		row.add_child(r)
		v.add_child(row)
	v.add_child(UI.label("ACHIEVEMENTS  %d/6" % Progression.achievement_count(), 20, UI.WARM))
	var ach: Dictionary = {
		"first_blood": "First Blood - destroy a rival core",
		"architect": "Architect - build 25 structures",
		"veteran": "Veteran - win 5 missions",
		"commander": "Commander - win 15 missions",
		"prospector": "Prospector - mine 5000 ore",
		"campaign_hero": "Campaign Hero - complete all operations"
	}
	for key in ach.keys():
		var got: bool = Progression.achievements.has(key)
		v.add_child(UI.label(("  [X] " if got else "  [ ] ") + str(ach[key]), 15, UI.GREEN if got else UI.MUTED))
	var back_b: Button = UI.button("BACK", Vector2(180, 46))
	back_b.pressed.connect(func(): back.emit())
	v.add_child(back_b)
