extends Control

signal back

func _ready() -> void:
	UI.fill(self)
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.88)))
	var top: float = UI.header_bar(self, "COMMAND RECORD", func(): back.emit())
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))

	var stats_card: PanelContainer = UI.card()
	var sv: VBoxContainer = UI.box(true, maxi(2, UI.gap() / 2))
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_card.add_child(sv)
	content.add_child(stats_card)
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
		var row: BoxContainer = UI.adaptive_row()
		var l: Label = UI.label(str(pair[0]), UI.FONT_BODY, UI.ON_SURFACE_VARIANT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var r: Label = UI.label(str(pair[1]), UI.FONT_BODY, UI.ON_SURFACE)
		row.add_child(r)
		sv.add_child(row)

	content.add_child(UI.section_title("ACHIEVEMENTS  %d/6" % Progression.achievement_count()))
	var ach_card: PanelContainer = UI.card()
	var av: VBoxContainer = UI.box(true, maxi(2, UI.gap() / 2))
	av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_card.add_child(av)
	content.add_child(ach_card)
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
		av.add_child(UI.label(("  [X] " if got else "  [ ] ") + str(ach[key]), UI.FONT_LABEL, UI.SUCCESS if got else UI.ON_SURFACE_VARIANT))
	var back_b: Button = UI.filled_button("BACK", Vector2(UI.action_width(), float(UI.touch_height())))
	back_b.pressed.connect(func(): back.emit())
	content.add_child(back_b)
	content.add_child(UI.spacer(UI.gap()))
