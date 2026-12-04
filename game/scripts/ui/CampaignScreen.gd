extends Control

signal level_selected(index)
signal back

var detail: VBoxContainer = null

func _ready() -> void:
	add_child(UI.background())
	add_child(UI.shade(Color(0.02, 0.03, 0.08, 0.78)))
	var root: VBoxContainer = UI.box(true, 10)
	UI.fill(root, 24)
	add_child(root)
	var head: HBoxContainer = UI.box(false, 12)
	var back_b: Button = UI.button("< BACK", Vector2(130, 46))
	back_b.pressed.connect(func(): back.emit())
	head.add_child(back_b)
	head.add_child(UI.label("CAMPAIGN  /  TWELVE OPERATIONS", 26, UI.ACCENT))
	root.add_child(head)
	var body: HBoxContainer = UI.box(false, 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var left: PanelContainer = UI.panel()
	left.custom_minimum_size = Vector2(330, 0)
	body.add_child(left)
	var list: VBoxContainer = UI.box(true, 6)
	left.add_child(list)
	for i in range(ContentDB.campaign.size()):
		var level: Dictionary = ContentDB.campaign[i]
		var locked: bool = i > Progression.campaign_progress
		var b: Button = UI.button("%02d  %s%s" % [i + 1, str(level.get("name", "Operation")), "  [LOCKED]" if locked else ""], Vector2(300, 44), UI.WARM if locked else UI.ACCENT)
		b.disabled = locked
		var idx: int = i
		b.pressed.connect(func(): _show_detail(idx))
		list.add_child(b)
	detail = UI.box(true, 10)
	var right: PanelContainer = UI.panel()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(detail)
	body.add_child(right)
	_show_detail(mini(Progression.campaign_progress, ContentDB.campaign.size() - 1))

func _show_detail(index: int) -> void:
	if detail == null or index >= ContentDB.campaign.size():
		return
	for c in detail.get_children():
		c.queue_free()
	var level: Dictionary = ContentDB.campaign[index]
	detail.add_child(UI.label("OPERATION %02d: %s" % [index + 1, str(level.get("name", ""))], 26, UI.ACCENT))
	detail.add_child(UI.label("Map: %s" % str(ContentDB.map_def(str(level.get("map", ""))).get("name", "Unknown")), 17, UI.MUTED))
	detail.add_child(UI.label(str(level.get("briefing", "")), 17))
	detail.add_child(UI.label(" ", 8))
	var goals: Array = level.get("objectives", [])
	for o in goals:
		detail.add_child(UI.label("OBJECTIVE: " + str(o.get("description", "")), 17, UI.WARM))
	detail.add_child(UI.label(" ", 8))
	var reward: Dictionary = level.get("reward", {})
	detail.add_child(UI.label("REWARD  +%s flux   +%s ore   %s" % [
		str(reward.get("flux", 0)), str(reward.get("ore", 0)),
		("unlock " + str(reward.get("unlock"))) if not str(reward.get("unlock", "")).is_empty() else ""
	], 16, UI.GREEN))
	detail.add_child(UI.label("HINT: " + str(level.get("hint", "")), 15, UI.MUTED))
	var play: Button = UI.button("DEPLOY", Vector2(220, 52), UI.GREEN)
	play.pressed.connect(func(): level_selected.emit(index))
	detail.add_child(play)
