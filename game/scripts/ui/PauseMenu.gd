extends Control

signal resume
signal save
signal load
signal settings
signal quit

func _ready() -> void:
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.82)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var box: VBoxContainer = UI.box(true, 12)
	box.custom_minimum_size = Vector2(340, 0)
	center.add_child(box)
	box.add_child(UI.label("PAUSED", 32, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	var entries: Array = [["RESUME", "resume"], ["SAVE GAME", "save"], ["LOAD GAME", "load"], ["SETTINGS", "settings"], ["ABANDON MISSION", "quit"]]
	for e in entries:
		var b: Button = UI.button(str(e[0]), Vector2(320, 50))
		b.pressed.connect(func(): emit_signal(str(e[1])))
		box.add_child(b)
