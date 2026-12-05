extends Control

signal resume
signal save
signal load
signal settings
signal quit

func _ready() -> void:
	UI.fill(self)
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.86)))
	var top: float = UI.header_bar(self, "PAUSED", func(): resume.emit(), "RESUME")
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))

	var entries: Array = [
		["SAVE GAME", "save", UI.PRIMARY_CONTAINER],
		["LOAD GAME", "load", UI.PRIMARY_CONTAINER],
		["SETTINGS", "settings", UI.PRIMARY_CONTAINER],
		["ABANDON MISSION", "quit", UI.ERROR]
	]
	for i in range(entries.size()):
		var entry: Array = entries[i]
		var b: Button = UI.filled_button(str(entry[0]), Vector2(UI.action_width(), float(UI.touch_height())), entry[2]) if i == entries.size() - 1 else UI.tonal_button(str(entry[0]), Vector2(UI.action_width(), float(UI.touch_height())), entry[2])
		b.pressed.connect(func(): emit_signal(str(entry[1])))
		content.add_child(b)
	content.add_child(UI.spacer(UI.gap()))
