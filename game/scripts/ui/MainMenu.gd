extends Control

signal start_campaign
signal start_setup(mode)
signal continue_campaign
signal load_game
signal open_settings
signal open_stats
signal quit_game

func _place(node: Control) -> void:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL if UI.compact() else Control.SIZE_SHRINK_CENTER

func _ready() -> void:
	UI.fill(self)
	add_child(UI.background())
	add_child(UI.shade(Color(0.02, 0.03, 0.08, 0.68)))
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll)
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll)

	var logo_w: float = clampf(minf(520.0 * UI.scale_factor(), UI.content_width()), 180.0, 560.0)
	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.custom_minimum_size = Vector2(logo_w, logo_w * 0.5)
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(logo)
	content.add_child(logo)

	var align: int = HORIZONTAL_ALIGNMENT_CENTER if not UI.compact() else HORIZONTAL_ALIGNMENT_LEFT
	var tag: Label = UI.label("EXPAND  /  CONNECT  /  CONQUER", UI.FONT_BODY, UI.TERTIARY, align)
	_place(tag)
	content.add_child(tag)
	content.add_child(UI.spacer(UI.gap()))

	var entries: Array = [
		["CAMPAIGN", "campaign"], ["SKIRMISH", "skirmish"],
		["CUSTOM GAME", "custom"], ["SANDBOX", "sandbox"], ["TUTORIAL", "tutorial"]
	]
	for i in range(entries.size()):
		var entry: Array = entries[i]
		var mode: String = str(entry[1])
		var b: Button = UI.filled_button(str(entry[0])) if i == 0 else UI.tonal_button(str(entry[0]))
		b.pressed.connect(func():
			if mode == "campaign":
				start_campaign.emit()
			else:
				start_setup.emit(mode))
		_place(b)
		content.add_child(b)

	var half: float = (UI.content_width() - float(UI.gap())) * 0.5
	var pair_size: Vector2 = Vector2(half, float(UI.touch_height()))
	var cont: Button = UI.outlined_button("CONTINUE", pair_size)
	cont.pressed.connect(func(): continue_campaign.emit())
	var load_b: Button = UI.outlined_button("LOAD GAME", pair_size)
	load_b.pressed.connect(func(): load_game.emit())
	var row: BoxContainer = UI.adaptive_row()
	if not UI.compact():
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(cont)
	row.add_child(load_b)
	_place(row)
	content.add_child(row)

	var set_b: Button = UI.text_button("SETTINGS", pair_size)
	set_b.pressed.connect(func(): open_settings.emit())
	var stat_b: Button = UI.text_button("STATISTICS", pair_size)
	stat_b.pressed.connect(func(): open_stats.emit())
	var row2: BoxContainer = UI.adaptive_row()
	if not UI.compact():
		row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_child(set_b)
	row2.add_child(stat_b)
	_place(row2)
	content.add_child(row2)

	content.add_child(UI.spacer(UI.gap()))
	var version: Label = UI.label("Crescent Command v1.0.0  -  original lunar strategy", UI.FONT_LABEL, UI.ON_SURFACE_VARIANT, align)
	_place(version)
	content.add_child(version)
	var quit_b: Button = UI.text_button("QUIT", Vector2(UI.action_width() * 0.5, float(UI.touch_height())), UI.ERROR)
	quit_b.pressed.connect(func(): quit_game.emit())
	_place(quit_b)
	content.add_child(quit_b)
	content.add_child(UI.spacer(UI.gap()))
