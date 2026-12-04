extends Node2D

signal tile_tapped(q, r)
signal camera_moved

var world = null
var camera: Vector2 = Vector2.ZERO
var zoom: float = 1.0
var min_zoom: float = 0.45
var max_zoom: float = 2.2
var selected_key: String = ""
var hover_key: String = ""
var placement_id: String = ""
var targeting: Dictionary = {}
var effects: Array = []
var textures: Dictionary = {}
var building_textures: Dictionary = {}
var projectile_textures: Dictionary = {}
var touches: Dictionary = {}
var touch_start: Dictionary = {}
var touch_travel: Dictionary = {}
var pinch_distance: float = 0.0
var mouse_down: bool = false
var mouse_start: Vector2 = Vector2.ZERO
var mouse_travel: float = 0.0
var star_texture = null
var pod_texture = null
var time: float = 0.0

func _ready() -> void:
	set_process(true)
	Events.explosion.connect(_on_explosion)
	star_texture = load("res://assets/art/space_bg.png")
	pod_texture = load("res://assets/art/pod.png")
	for kind in ["plain", "ore", "crater", "ridge", "ice", "lava", "industrial", "ruins"]:
		textures[kind] = load("res://assets/art/terrain_" + kind + ".png")
	for id in ContentDB.building_ids():
		var path: String = "res://assets/art/buildings/" + id + ".png"
		if ResourceLoader.exists(path):
			building_textures[id] = load(path)
	for kind in ["bolt", "shell", "missile", "plasma", "emp", "probe", "nova", "flak"]:
		projectile_textures[kind] = load("res://assets/art/proj_" + kind + ".png")

func bind(p_world) -> void:
	world = p_world
	effects.clear()
	selected_key = ""
	placement_id = ""
	targeting = {}
	if world != null and world.players.size() > 0:
		var hq = null
		for b in world.buildings:
			if b.owner == 0 and b.id == "hq":
				hq = b
				break
		if hq != null:
			camera = CC.hex_to_pixel(hq.q, hq.r)
	zoom = clampf(1.0, min_zoom, max_zoom)
	queue_redraw()

func _process(delta: float) -> void:
	time += delta
	var expired: Array = []
	for e in effects:
		e["t"] += delta
		if e["t"] >= e["life"]:
			expired.append(e)
	for e in expired:
		effects.erase(e)
	if not expired.is_empty() or world != null:
		queue_redraw()

func _on_explosion(q: int, r: int, radius: int, color: Color) -> void:
	effects.append({"q": q, "r": r, "radius": radius, "color": color, "t": 0.0, "life": 0.75})

func viewport_size() -> Vector2:
	return get_viewport_rect().size

func screen_to_world(screen: Vector2) -> Vector2:
	return (screen - viewport_size() * 0.5) / zoom + camera

func world_to_screen(pos: Vector2) -> Vector2:
	return (pos - camera) * zoom + viewport_size() * 0.5

func clamp_camera() -> void:
	if world == null or world.map == null:
		return
	var extent: Vector2 = CC.hex_to_pixel(world.map.w, world.map.h)
	var margin: Vector2 = Vector2(220.0, 220.0)
	camera.x = clampf(camera.x, -margin.x, extent.x + margin.x)
	camera.y = clampf(camera.y, -margin.y, extent.y + margin.y)
	camera_moved.emit()

func zoom_at(factor: float, screen: Vector2) -> void:
	var before: Vector2 = screen_to_world(screen)
	zoom = clampf(zoom * factor * SettingsManager.zoom_sensitivity, min_zoom, max_zoom)
	var after: Vector2 = screen_to_world(screen)
	camera += before - after
	clamp_camera()
	queue_redraw()

func focus_on(q: int, r: int) -> void:
	camera = CC.hex_to_pixel(q, r)
	clamp_camera()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if world == null or not visible:
		return
	if event is InputEventScreenTouch:
		var et: InputEventScreenTouch = event
		if et.pressed:
			touches[et.index] = et.position
			touch_start[et.index] = et.position
			touch_travel[et.index] = 0.0
			if touches.size() == 2:
				pinch_distance = _pinch_dist()
		else:
			var travel: float = float(touch_travel.get(et.index, 0.0))
			if travel < 16.0 and touches.size() == 1 and touches.has(et.index):
				_tap(et.position)
			touches.erase(et.index)
			touch_start.erase(et.index)
			touch_travel.erase(et.index)
			pinch_distance = 0.0
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var ed: InputEventScreenDrag = event
		if touches.has(ed.index):
			var old: Vector2 = touches[ed.index]
			touches[ed.index] = ed.position
			touch_travel[ed.index] = float(touch_travel.get(ed.index, 0.0)) + old.distance_to(ed.position)
			if touches.size() >= 2:
				var d: float = _pinch_dist()
				if pinch_distance > 1.0:
					var mid: Vector2 = _pinch_mid()
					zoom_at(d / pinch_distance, mid)
				pinch_distance = d
			elif touches.size() == 1:
				_pan(-ed.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_at(1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_at(0.89, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				mouse_down = true
				mouse_start = mb.position
				mouse_travel = 0.0
			else:
				if mouse_travel < 12.0:
					_tap(mb.position)
				mouse_down = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			mouse_down = mb.pressed
			mouse_start = mb.position
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		var h: Vector2i = CC.pixel_to_hex(screen_to_world(mm.position))
		var new_key: String = str(h.x) + "," + str(h.y)
		if new_key != hover_key:
			hover_key = new_key
			queue_redraw()
		if mouse_down:
			mouse_travel += mm.relative.length()
			_pan(-mm.relative)

func _pinch_dist() -> float:
	var keys: Array = touches.keys()
	if keys.size() < 2:
		return 0.0
	return float(touches[keys[0]].distance_to(touches[keys[1]]))

func _pinch_mid() -> Vector2:
	var keys: Array = touches.keys()
	if keys.size() < 2:
		return viewport_size() * 0.5
	return (touches[keys[0]] + touches[keys[1]]) * 0.5

func _pan(delta: Vector2) -> void:
	camera -= delta / zoom
	clamp_camera()
	queue_redraw()

func _tap(screen: Vector2) -> void:
	var h: Vector2i = CC.pixel_to_hex(screen_to_world(screen))
	if world != null and world.map != null and world.map.in_bounds(h.x, h.y):
		tile_tapped.emit(h.x, h.y)

func _draw() -> void:
	if world == null or world.map == null:
		return
	var m = world.map
	var vp: Vector2 = viewport_size()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.018, 0.025, 0.05))
	if star_texture != null:
		draw_texture_rect(star_texture, Rect2(Vector2.ZERO, vp), true, Color(0.35, 0.4, 0.6, 0.35))
	var offset: Vector2 = vp * 0.5 - camera * zoom
	draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	var tl: Vector2i = CC.pixel_to_hex(screen_to_world(Vector2.ZERO))
	var br: Vector2i = CC.pixel_to_hex(screen_to_world(vp))
	var qmin: int = maxi(0, mini(tl.x, br.x) - 3)
	var qmax: int = mini(m.w - 1, maxi(tl.x, br.x) + 3)
	var rmin: int = maxi(0, mini(tl.y, br.y) - 3)
	var rmax: int = mini(m.h - 1, maxi(tl.y, br.y) + 3)
	for r in range(rmin, rmax + 1):
		for q in range(qmin, qmax + 1):
			_draw_tile(q, r)
	if SettingsManager.show_grid:
		_draw_network()
	_draw_buildings(qmin, qmax, rmin, rmax)
	_draw_projectiles()
	_draw_effects()
	_draw_overlay(qmin, qmax, rmin, rmax)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _tile_texture(tile: String):
	match tile:
		"O": return textures["ore"]
		"C": return textures["crater"]
		"R": return textures["ridge"]
		"I": return textures["ice"]
		"L": return textures["lava"]
		"F": return textures["industrial"]
		"X": return textures["ruins"]
	return textures["plain"]

func _draw_tile(q: int, r: int) -> void:
	var m = world.map
	var visible: bool = SettingsManager.show_fog and m.is_visible(q, r)
	var explored: bool = SettingsManager.show_fog and m.is_explored(q, r)
	if SettingsManager.show_fog and not visible and not explored:
		return
	var pos: Vector2 = CC.hex_to_pixel(q, r)
	var tex = _tile_texture(m.tile(q, r))
	var mod: Color = Color.WHITE
	if not visible:
		mod = Color(0.28, 0.34, 0.46, 1.0)
	elif (q + r) % 2 == 0:
		mod = Color(0.94, 0.96, 1.0)
	if tex != null:
		draw_texture_rect(tex, Rect2(pos - Vector2(48, 42), Vector2(96, 84)), false, mod)
	if not visible and explored:
		draw_rect(Rect2(pos - Vector2(4, 4), Vector2(8, 8)), Color(0.4, 0.5, 0.6, 0.25))

func _draw_network() -> void:
	for owner in range(world.players.size()):
		var col: Color = world.players[owner].color
		var own: Array = world.get_player_buildings(owner)
		for b in own:
			if not b.connected:
				continue
			var p0: Vector2 = CC.hex_to_pixel(b.q, b.r)
			var links: int = 0
			for other in own:
				if other == b or not other.connected:
					continue
				var d: int = CC.distance(b.q, b.r, other.q, other.r)
				if d <= int(b.prop("link_range", 4)) and d > 0:
					var p1: Vector2 = CC.hex_to_pixel(other.q, other.r)
					var alpha: float = 0.12 + 0.07 * sin(time * 2.0 + float(b.q) * 0.4)
					draw_line(p0, p1, Color(col.r, col.g, col.b, alpha), 2.0 / maxf(0.5, zoom), true)
					links += 1
					if links >= 3:
						break

func _draw_buildings(qmin: int, qmax: int, rmin: int, rmax: int) -> void:
	for b in world.buildings:
		if b.q < qmin or b.q > qmax or b.r < rmin or b.r > rmax:
			continue
		if SettingsManager.show_fog and not world.map.is_visible(b.q, b.r) and world.players[b.owner].is_human == false:
			continue
		var pos: Vector2 = CC.hex_to_pixel(b.q, b.r)
		var tex = building_textures.get(b.id)
		var owner_col: Color = world.players[b.owner].color
		var mod: Color = owner_col.lerp(Color.WHITE, 0.62)
		if b.disabled > 0.0:
			mod = mod.lerp(Color(0.4, 0.4, 0.45), 0.6)
		if tex != null:
			draw_texture_rect(tex, Rect2(pos - Vector2(48, 48), Vector2(96, 96)), false, mod)
		else:
			draw_circle(pos, 26.0, mod)
		if b.health < b.max_health:
			var frac: float = clampf(b.health / b.max_health, 0.0, 1.0)
			draw_rect(Rect2(pos - Vector2(28, -32), Vector2(56, 5)), Color(0.06, 0.08, 0.12, 0.85))
			draw_rect(Rect2(pos - Vector2(28, -32), Vector2(56 * frac, 5)), Color(0.3 + 0.7 * (1.0 - frac), 0.85, 0.45))
		if b.level > 1:
			for i in range(mini(3, b.level - 1)):
				draw_circle(pos + Vector2(-12.0 + float(i) * 12.0, 36.0), 3.0, Color(1.0, 0.82, 0.3))
		if b.shield > 0.0:
			draw_arc(pos, 0.0, TAU, 32, 40.0, Color(0.35, 0.85, 1.0, 0.55), 2.0)
		if b.key() == selected_key:
			draw_arc(pos, 0.0, TAU, 6, 46.0, Color(1.0, 0.9, 0.4, 0.95), 3.0)
			draw_arc(pos, time * 1.6, time * 1.6 + 1.8, 16, 52.0, Color(1.0, 0.95, 0.6, 0.7), 2.0)

func _projectile_texture(pr) -> String:
	if pr.kind == "pod":
		return "pod"
	var w: Dictionary = ContentDB.weapon(pr.weapon_id)
	match str(w.get("category", "direct")):
		"artillery": return "shell"
		"guided": return "missile"
		"aoe": return "plasma"
		"ew": return "emp"
		"support": return "probe"
		"strategic": return "nova"
		"defense": return "flak"
	return "bolt"

func _draw_projectiles() -> void:
	for pr in world.projectiles:
		if pr.dead:
			continue
		var from: Vector2 = pr.start_pos
		var to: Vector2 = pr.pos
		var col: Color = pr.color
		col.a = 0.35
		draw_line(from, to, col, 2.0 / maxf(0.5, zoom))
		var tex = pod_texture if pr.kind == "pod" else projectile_textures.get(_projectile_texture(pr))
		if tex != null:
			draw_texture_rect(tex, Rect2(pr.pos - Vector2(16, 16), Vector2(32, 32)), false, Color.WHITE)
		else:
			draw_circle(pr.pos, 8.0, pr.color)

func _draw_effects() -> void:
	for e in effects:
		var pos: Vector2 = CC.hex_to_pixel(int(e["q"]), int(e["r"]))
		var t: float = float(e["t"]) / float(e["life"])
		var radius: float = 12.0 + 70.0 * t * (1.0 + float(e["radius"]) * 0.35)
		var col: Color = e["color"]
		draw_arc(pos, 0.0, TAU, 32, radius, Color(col.r, col.g, col.b, (1.0 - t) * 0.8), 3.0 * (1.0 - t) + 0.5)
		for i in range(6):
			var ang: float = float(i) * TAU / 6.0 + float(e["q"]) * 0.7
			var d: float = radius * (0.6 + 0.4 * sin(float(i) * 2.1))
			var pp: Vector2 = pos + Vector2(cos(ang), sin(ang)) * d
			draw_circle(pp, 3.5 * (1.0 - t) + 0.5, Color(col.r, col.g, col.b, 1.0 - t))

func _draw_overlay(qmin: int, qmax: int, rmin: int, rmax: int) -> void:
	var m = world.map
	if not placement_id.is_empty() and world.players.size() > 0:
		var data: Dictionary = ContentDB.building(placement_id)
		for r in range(rmin, rmax + 1):
			for q in range(qmin, qmax + 1):
				if not m.buildable(q, r) or world.building_at(q, r) != null:
					continue
				var ok: bool = world.can_build_at(0, placement_id, q, r)["ok"]
				var pos: Vector2 = CC.hex_to_pixel(q, r)
				var col: Color = Color(0.25, 1.0, 0.55, 0.30) if ok else Color(1.0, 0.3, 0.35, 0.14)
				draw_arc(pos, 0.0, TAU, 6, 42.0, col, 2.0)
		var hv: Vector2i = CC.pixel_to_hex(screen_to_world(get_viewport_rect().size * 0.5))
		if m.in_bounds(hv.x, hv.y) and not data.is_empty():
			var tex = building_textures.get(placement_id)
			var pp: Vector2 = CC.hex_to_pixel(hv.x, hv.y)
			if tex != null:
				draw_texture_rect(tex, Rect2(pp - Vector2(48, 48), Vector2(96, 96)), false, Color(1.0, 1.0, 1.0, 0.55))
	if not targeting.is_empty():
		var launcher = targeting.get("building")
		var wid: String = str(targeting.get("weapon", ""))
		if launcher != null and ContentDB.weapon(wid).size() > 0:
			var w: Dictionary = ContentDB.weapon(wid)
			var pos: Vector2 = CC.hex_to_pixel(launcher.q, launcher.r)
			var radius: float = float(w.get("range_max", 5)) * CC.HEX_SIZE * 1.5
			draw_arc(pos, 0.0, TAU, 64, radius, Color(1.0, 0.7, 0.25, 0.5), 2.0)
			var hv: Vector2i = CC.pixel_to_hex(screen_to_world(get_viewport_rect().size * 0.5))
			if m.in_bounds(hv.x, hv.y):
				var tp: Vector2 = CC.hex_to_pixel(hv.x, hv.y)
				draw_arc(tp, 0.0, TAU, 6, 44.0, Color(1.0, 0.4, 0.3, 0.85), 3.0)
