extends Control

signal slot_chosen(slot, is_load)
signal back

var is_load: bool = true

func initialize(p_is_load: bool) -> void:
	is_load = p_is_load

func _ready() -> void:
	UI.fill(self)
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.88)))
	var top: float = UI.header_bar(self, "LOAD GAME" if is_load else "SAVE GAME", func(): back.emit())
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))
	for slot in range(1, SaveSystem.SLOTS + 1):
		var info: Dictionary = SaveSystem.slot_info(slot)
		var text: String = ""
		if bool(info.get("empty", true)):
			text = "SLOT %d  -  EMPTY" % slot
		else:
			text = "SLOT %d  -  %s\n%s  (%02d:%02d)" % [
				slot, str(info.get("name", "?")), str(info.get("date", "")),
				int(info.get("time", 0)) / 60, int(info.get("time", 0)) % 60
			]
		var b: Button = UI.tonal_button(text, Vector2(UI.action_width(), float(maxi(74, UI.touch_height()))))
		if is_load and bool(info.get("empty", true)):
			b.disabled = true
		b.pressed.connect(func(): slot_chosen.emit(slot, is_load))
		content.add_child(b)
	content.add_child(UI.spacer(UI.gap()))
	var back_b: Button = UI.filled_button("BACK", Vector2(UI.action_width(), float(UI.touch_height())))
	back_b.pressed.connect(func(): back.emit())
	content.add_child(back_b)
	content.add_child(UI.spacer(UI.gap()))
