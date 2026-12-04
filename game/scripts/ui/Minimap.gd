extends Control

signal minimap_tapped(q, r)

var world = null
var view = null

func initialize(p_world, p_view) -> void:
	world = p_world
	view = p_view
	custom_minimum_size = Vector2(230, 150)
	queue_redraw()

func _draw() -> void:
	var s: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.04, 0.08))
	if world == null or world.map == null:
		return
	var m = world.map
	var cw: float = s.x / float(m.w)
	var ch: float = s.y / float(m.h)
	for r in range(m.h):
		for q in range(m.w):
			var explored: bool = not SettingsManager.show_fog or m.is_explored(q, r)
			var col: Color = CC.hex_color(m.tile(q, r))
			if not explored:
				col = Color(0.03, 0.05, 0.09)
			elif m.tile(q, r) == "O":
				col = Color(0.95, 0.75, 0.32)
			draw_rect(Rect2(Vector2(float(q) * cw, float(r) * ch), Vector2(cw + 0.6, ch + 0.6)), col)
	for b in world.buildings:
		if SettingsManager.show_fog and not m.is_visible(b.q, b.r) and b.owner != 0:
			continue
		var p: Vector2 = Vector2((float(b.q) + 0.5) * cw, (float(b.r) + 0.5) * ch)
		draw_circle(p, maxf(2.2, minf(cw, ch) * 0.5), world.players[b.owner].color)
	if view != null:
		var vp: Vector2 = view.get_viewport_rect().size
		var a: Vector2i = CC.pixel_to_hex(view.screen_to_world(Vector2.ZERO))
		var b: Vector2i = CC.pixel_to_hex(view.screen_to_world(vp))
		var rect: Rect2 = Rect2(Vector2(float(mini(a.x, b.x)) * cw, float(mini(a.y, b.y)) * ch),
			Vector2(float(absi(a.x - b.x) + 1) * cw, float(absi(a.y - b.y) + 1) * ch))
		draw_rect(rect, Color(1.0, 1.0, 1.0, 0.08), false, 1.5)

func _gui_input(event: InputEvent) -> void:
	if world == null or world.map == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_emit(get_local_mouse_position())
	elif event is InputEventScreenTouch and event.pressed:
		_emit(event.position)

func _emit(pos: Vector2) -> void:
	var m = world.map
	var q: int = clampi(int(pos.x / size.x * float(m.w)), 0, m.w - 1)
	var r: int = clampi(int(pos.y / size.y * float(m.h)), 0, m.h - 1)
	minimap_tapped.emit(q, r)
	queue_redraw()
