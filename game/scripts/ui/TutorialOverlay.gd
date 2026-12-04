extends Control

signal closed

var steps: Array = []
var index: int = 0
var label: Label = null
var counter: Label = null

func initialize(p_steps: Array) -> void:
	steps = p_steps
	index = 0

func _ready() -> void:
	var p: PanelContainer = UI.panel()
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.offset_left = -340
	p.offset_right = 340
	p.offset_top = 96
	p.offset_bottom = 210
	add_child(p)
	var v: VBoxContainer = UI.box(true, 6)
	p.add_child(v)
	counter = UI.label("MISSION BRIEFING", 15, UI.ACCENT)
	v.add_child(counter)
	label = UI.label("", 17, UI.TEXT)
	v.add_child(label)
	var row: HBoxContainer = UI.box(false, 10)
	var next_b: Button = UI.button("NEXT", Vector2(130, 38), UI.GREEN)
	next_b.pressed.connect(_next)
	var close_b: Button = UI.button("SKIP", Vector2(110, 38))
	close_b.pressed.connect(func(): closed.emit())
	row.add_child(next_b)
	row.add_child(close_b)
	v.add_child(row)
	_update()

func _next() -> void:
	if steps.is_empty() or index >= steps.size() - 1:
		closed.emit()
		return
	index += 1
	_update()

func _update() -> void:
	if label == null:
		return
	label.text = str(steps[index]) if not steps.is_empty() else "Build your network. Protect your command core. Destroy the enemy."
	counter.text = "BRIEFING %d/%d" % [index + 1, maxi(1, steps.size())]
