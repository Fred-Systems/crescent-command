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
	UI.fill(self)
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.9)))
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll)
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll)
	var align: int = HORIZONTAL_ALIGNMENT_CENTER if not UI.compact() else HORIZONTAL_ALIGNMENT_LEFT

	var title: Label = UI.label("VICTORY" if won else "DEFEAT", UI.FONT_DISPLAY, UI.SUCCESS if won else UI.ERROR, align)
	content.add_child(title)
	var subtitle: Label = UI.label("The frontier remembers your command." if won else "Your network has fallen silent.", UI.FONT_BODY, UI.ON_SURFACE_VARIANT, align)
	content.add_child(subtitle)
	content.add_child(UI.spacer(UI.gap()))

	var summary: PanelContainer = UI.card()
	var sv: VBoxContainer = UI.box(true, maxi(2, UI.gap() / 2))
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(sv)
	content.add_child(summary)
	var lines: Array = [
		"Structures built: %d     Rivals destroyed: %d" % [int(stats.get("buildings_built", 0)), int(stats.get("enemies_destroyed", 0))],
		"Shots fired: %d     Ore mined: %s" % [int(stats.get("shots_fired", 0)), CC.format_number(float(stats.get("ore_mined", 0.0)))],
		"Mission time: %02d:%02d" % [int(float(stats.get("best_survival", 0.0))) / 60, int(float(stats.get("best_survival", 0.0))) % 60]
	]
	for line in lines:
		sv.add_child(UI.label(str(line), UI.FONT_BODY, UI.ON_SURFACE, align))
	if won and not reward.is_empty():
		var chunk: PanelContainer = UI.chip("REWARD  +%s flux  +%s ore  %s" % [
			str(reward.get("flux", 0)), str(reward.get("ore", 0)), str(reward.get("unlock", ""))
		], UI.TERTIARY)
		chunk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if not UI.compact() else Control.SIZE_EXPAND_FILL
		content.add_child(chunk)
	content.add_child(UI.spacer(UI.gap()))

	var row: BoxContainer = UI.adaptive_row()
	if not UI.compact():
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	var pair: float = (UI.content_width() - float(UI.gap() * 2)) / 3.0
	var replay: Button = UI.outlined_button("REPLAY", Vector2(pair, float(UI.touch_height())))
	replay.pressed.connect(func(): action.emit("replay"))
	row.add_child(replay)
	if won and level_index >= 0 and level_index + 1 < ContentDB.campaign.size():
		var next_b: Button = UI.filled_button("NEXT MISSION", Vector2(pair, float(UI.touch_height())), UI.SUCCESS)
		next_b.pressed.connect(func(): action.emit("next"))
		row.add_child(next_b)
	var menu: Button = UI.tonal_button("MAIN MENU", Vector2(pair, float(UI.touch_height())))
	menu.pressed.connect(func(): action.emit("menu"))
	row.add_child(menu)
	content.add_child(row)
	content.add_child(UI.spacer(UI.gap()))
