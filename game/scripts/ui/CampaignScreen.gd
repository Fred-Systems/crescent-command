extends Control

signal level_selected(index)
signal back

var detail: VBoxContainer = null

func _ready() -> void:
	UI.fill(self)
	add_child(UI.background())
	add_child(UI.shade(Color(0.02, 0.03, 0.08, 0.8)))
	var top: float = UI.header_bar(self, "CAMPAIGN  /  TWELVE OPERATIONS", func(): back.emit())
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))

	var body: BoxContainer = UI.adaptive_row(UI.gap() * 2)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var left: PanelContainer = UI.card()
	if not UI.compact():
		left.custom_minimum_size.x = 330.0
	body.add_child(left)
	var list: VBoxContainer = UI.box(true, maxi(2, UI.gap() / 2))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(list)
	for i in range(ContentDB.campaign.size()):
		var level: Dictionary = ContentDB.campaign[i]
		var locked: bool = i > Progression.campaign_progress
		var b: Button = UI.tonal_button(
			"%02d  %s%s" % [i + 1, str(level.get("name", "Operation")), "  [LOCKED]" if locked else ""],
			Vector2(160.0, float(UI.touch_height())),
			UI.TERTIARY if locked else UI.PRIMARY_CONTAINER)
		b.disabled = locked
		var idx: int = i
		b.pressed.connect(func(): _show_detail(idx))
		list.add_child(b)

	var right: PanelContainer = UI.card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	detail = UI.box(true, UI.gap())
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(detail)
	_show_detail(mini(Progression.campaign_progress, ContentDB.campaign.size() - 1))

func _show_detail(index: int) -> void:
	if detail == null or index >= ContentDB.campaign.size():
		return
	for c in detail.get_children():
		c.queue_free()
	var level: Dictionary = ContentDB.campaign[index]
	detail.add_child(UI.section_title("OPERATION %02d: %s" % [index + 1, str(level.get("name", ""))]))
	detail.add_child(UI.label("Map: %s" % str(ContentDB.map_def(str(level.get("map", ""))).get("name", "Unknown")), UI.FONT_BODY, UI.ON_SURFACE_VARIANT))
	detail.add_child(UI.label(str(level.get("briefing", "")), UI.FONT_BODY))
	var goals: Array = level.get("objectives", [])
	for o in goals:
		detail.add_child(UI.label("OBJECTIVE: " + str(o.get("description", "")), UI.FONT_BODY, UI.TERTIARY))
	detail.add_child(UI.spacer(UI.gap()))
	var reward: Dictionary = level.get("reward", {})
	var unlock: String = str(reward.get("unlock", ""))
	detail.add_child(UI.label("REWARD  +%s flux   +%s ore   %s" % [
		str(reward.get("flux", 0)), str(reward.get("ore", 0)),
		("unlock " + unlock) if not unlock.is_empty() else ""
	], UI.FONT_BODY, UI.SUCCESS))
	detail.add_child(UI.label("HINT: " + str(level.get("hint", "")), UI.FONT_LABEL, UI.ON_SURFACE_VARIANT))
	detail.add_child(UI.spacer(UI.gap()))
	var play: Button = UI.filled_button("DEPLOY", Vector2(240.0, float(UI.touch_height())), UI.SUCCESS)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	play.pressed.connect(func(): level_selected.emit(index))
	detail.add_child(play)
