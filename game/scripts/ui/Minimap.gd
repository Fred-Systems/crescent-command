extends Control

signal minimap_tapped(q, r)

const M3_SURFACE := Color(0x10 / 255.0, 0x13 / 255.0, 0x1A / 255.0)
const M3_CONTAINER := Color(0x1B / 255.0, 0x20 / 255.0, 0x2B / 255.0)
const M3_HIGH := Color(0x25 / 255.0, 0x2C / 255.0, 0x39 / 255.0)
const M3_PRIMARY := Color(0x79 / 255.0, 0xD7 / 255.0, 0xFF / 255.0)
const M3_PRIMARY_CONTAINER := Color(0x2B / 255.0, 0x6E / 255.0, 0x8F / 255.0)
const M3_TERTIARY := Color(0xFF / 255.0, 0xC4 / 255.0, 0x6B / 255.0)
const M3_ERROR := Color(0xFF / 255.0, 0x8A / 255.0, 0x80 / 255.0)
const M3_ON_VARIANT := Color(0xA8 / 255.0, 0xB6 / 255.0, 0xC6 / 255.0)

var world = null
var view = null

func initialize(p_world, p_view) -> void:
	world = p_world
	view = p_view
	custom_minimum_size = Vector2(200.0, 110.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _tile_color(tile: String) -> Color:
	match tile:
		"P": return M3_HIGH
		"O": return Color(0.55, 0.43, 0.18)
		"C": return Color(0.07, 0.09, 0.13)
		"R": return Color(0.30, 0.35, 0.42)
		"I": return Color(0.20, 0.40, 0.50)
		"L": return Color(0.45, 0.18, 0.18)
		"F": return Color(0.12, 0.27, 0.35)
		"X": return Color(0.22, 0.19, 0.28)
	return M3_CONTAINER

func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, s), M3_SURFACE)
	if world == null or world.map == null:
		return
	var m = world.map
	var cw: float = s.x / float(m.w)
	var ch: float = s.y / float(m.h)
	for r in range(m.h):
		for q in range(m.w):
			var explored: bool = not SettingsManager.show_fog or m.is_explored(q, r)
			var col: Color = _tile_color(m.tile(q, r))
			if not explored:
				col = Color(0.05, 0.07, 0.11)
			draw_rect(Rect2(Vector2(float(q) * cw, float(r) * ch), Vector2(cw + 0.6, ch + 0.6)), col)
	for b in world.buildings:
		if SettingsManager.show_fog and not m.is_visible(b.q, b.r) and b.owner != 0:
			continue
		var p: Vector2 = Vector2((float(b.q) + 0.5) * cw, (float(b.r) + 0.5) * ch)
		var rad: float = maxf(2.0, minf(cw, ch) * 0.45)
		draw_circle(p, rad + 1.5, Color(0.0, 0.0, 0.0, 0.55))
		draw_circle(p, rad, world.players[b.owner].color)
	if view != null:
		var vp: Vector2 = view.get_viewport_rect().size
		var a: Vector2i = CC.pixel_to_hex(view.screen_to_world(Vector2.ZERO))
		var b: Vector2i = CC.pixel_to_hex(view.screen_to_world(vp))
		var rect: Rect2 = Rect2(Vector2(float(mini(a.x, b.x)) * cw, float(mini(a.y, b.y)) * ch),
			Vector2(float(absi(a.x - b.x) + 1) * cw, float(absi(a.y - b.y) + 1) * ch))
		draw_rect(rect, Color(M3_PRIMARY.r, M3_PRIMARY.g, M3_PRIMARY.b, 0.10), false, 2.0)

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
