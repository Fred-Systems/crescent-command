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
	UI.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp: Vector2 = UI.viewport_size()
	var w: float = clampf(minf(680.0 * UI.scale_factor(), vp.x - 2.0 * UI.pad()), 240.0, 680.0)
	var h: float = clampf(vp.y * 0.58, 150.0, 300.0)
	var p: PanelContainer = UI.card(UI.SURFACE_CONTAINER, UI.PRIMARY_CONTAINER)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.offset_left = -w * 0.5
	p.offset_right = w * 0.5
	p.offset_top = clampf(vp.y * 0.08, 8.0, 64.0)
	p.offset_bottom = p.offset_top + h
	add_child(p)
	var v: VBoxContainer = UI.box(true, UI.gap())
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(v)
	var head: HBoxContainer = UI.box(false, UI.gap())
	counter = UI.label("MISSION BRIEFING", UI.FONT_BODY, UI.PRIMARY)
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(counter)
	var skip_b: Button = UI.text_button("SKIP", Vector2(96.0, float(UI.touch_height())), UI.ERROR)
	skip_b.pressed.connect(func(): closed.emit())
	head.add_child(skip_b)
	v.add_child(head)

	var scroll: ScrollContainer = UI.scroll_view()
	scroll.custom_minimum_size.y = float(maxi(48, int(h * 0.4)))
	v.add_child(scroll)
	var sv: VBoxContainer = UI.scroll_content(scroll, 0.0)
	label = UI.label("", UI.FONT_BODY, UI.ON_SURFACE)
	sv.add_child(label)

	var row: BoxContainer = UI.adaptive_row()
	var next_b: Button = UI.filled_button("NEXT", Vector2(140.0, float(UI.touch_height())), UI.SUCCESS)
	next_b.pressed.connect(_next)
	var close_b: Button = UI.outlined_button("CLOSE", Vector2(140.0, float(UI.touch_height())))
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
