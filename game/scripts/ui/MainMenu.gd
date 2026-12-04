extends Control

signal start_campaign
signal start_setup(mode)
signal continue_campaign
signal load_game
signal open_settings
signal open_stats
signal quit_game

func _ready() -> void:
	add_child(UI.background())
	add_child(UI.shade(Color(0.02, 0.03, 0.08, 0.62)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var vbox: VBoxContainer = UI.box(true, 10)
	vbox.custom_minimum_size = Vector2(520, 0)
	center.add_child(vbox)
	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.custom_minimum_size = Vector2(560, 240)
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(logo)
	var tag: Label = UI.label("EXPAND  /  CONNECT  /  CONQUER", 18, UI.WARM, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(tag)
	vbox.add_child(UI.label(" ", 8))
	var entries: Array = [
		["CAMPAIGN", "campaign"], ["SKIRMISH", "skirmish"],
		["CUSTOM GAME", "custom"], ["SANDBOX", "sandbox"], ["TUTORIAL", "tutorial"]
	]
	for entry in entries:
		var b: Button = UI.button(str(entry[0]), Vector2(400, 52))
		var mode: String = str(entry[1])
		b.pressed.connect(func():
			if mode == "campaign":
				start_campaign.emit()
			else:
				start_setup.emit(mode))
		vbox.add_child(b)
	var row: HBoxContainer = UI.box(false, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var cont: Button = UI.button("CONTINUE", Vector2(190, 46))
	cont.pressed.connect(func(): continue_campaign.emit())
	var load_b: Button = UI.button("LOAD GAME", Vector2(190, 46))
	load_b.pressed.connect(func(): load_game.emit())
	row.add_child(cont)
	row.add_child(load_b)
	vbox.add_child(row)
	var row2: HBoxContainer = UI.box(false, 10)
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	var set_b: Button = UI.button("SETTINGS", Vector2(190, 44))
	set_b.pressed.connect(func(): open_settings.emit())
	var stat_b: Button = UI.button("STATISTICS", Vector2(190, 44))
	stat_b.pressed.connect(func(): open_stats.emit())
	row2.add_child(set_b)
	row2.add_child(stat_b)
	vbox.add_child(row2)
	var version: Label = UI.label("Crescent Command v1.0.0  -  original lunar strategy", 13, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(version)
