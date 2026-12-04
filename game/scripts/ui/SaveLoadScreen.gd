extends Control

signal slot_chosen(slot, is_load)
signal back

var is_load: bool = true

func initialize(p_is_load: bool) -> void:
	is_load = p_is_load

func _ready() -> void:
	add_child(UI.shade(Color(0.01, 0.02, 0.05, 0.86)))
	var center: CenterContainer = CenterContainer.new()
	UI.fill(center)
	add_child(center)
	var p: PanelContainer = UI.panel()
	p.custom_minimum_size = Vector2(480, 0)
	center.add_child(p)
	var v: VBoxContainer = UI.box(true, 12)
	p.add_child(v)
	v.add_child(UI.label("LOAD GAME" if is_load else "SAVE GAME", 28, UI.ACCENT))
	for slot in range(1, SaveSystem.SLOTS + 1):
		var info: Dictionary = SaveSystem.slot_info(slot)
		var text: String = ""
		if bool(info.get("empty", true)):
			text = "SLOT %d  -  EMPTY" % slot
		else:
			text = "SLOT %d  -  %s\n%s  (%02d:%02d)" % [slot, str(info.get("name", "?")), str(info.get("date", "")), int(info.get("time", 0)) / 60, int(info.get("time", 0)) % 60]
		var b: Button = UI.button(text, Vector2(420, 74))
		if is_load and bool(info.get("empty", true)):
			b.disabled = true
		b.pressed.connect(func(): slot_chosen.emit(slot, is_load))
		v.add_child(b)
	var back_b: Button = UI.button("BACK", Vector2(200, 46))
	back_b.pressed.connect(func(): back.emit())
	v.add_child(back_b)
