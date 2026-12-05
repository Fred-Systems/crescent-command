extends Control

signal build_requested(id, q, r)
signal fire_requested(weapon_id, launcher, q, r)
signal select_requested(building)
signal mode_cancelled
signal pause_requested
signal upgrade_requested(building)
signal sell_requested(building)
signal focus_requested(q, r)

const MinimapS = preload("res://scripts/ui/Minimap.gd")

const C_SURFACE := Color(0x10 / 255.0, 0x13 / 255.0, 0x1A / 255.0)
const C_CONTAINER := Color(0x1B / 255.0, 0x20 / 255.0, 0x2B / 255.0)
const C_HIGH := Color(0x25 / 255.0, 0x2C / 255.0, 0x39 / 255.0)
const C_PRIMARY := Color(0x79 / 255.0, 0xD7 / 255.0, 0xFF / 255.0)
const C_ON_PRIMARY := Color(0x0B / 255.0, 0x17 / 255.0, 0x20 / 255.0)
const C_PRIMARY_CONTAINER := Color(0x2B / 255.0, 0x6E / 255.0, 0x8F / 255.0)
const C_SECONDARY := Color(0xB7 / 255.0, 0xC9 / 255.0, 0xD6 / 255.0)
const C_TERTIARY := Color(0xFF / 255.0, 0xC4 / 255.0, 0x6B / 255.0)
const C_ERROR := Color(0xFF / 255.0, 0x8A / 255.0, 0x80 / 255.0)
const C_ON_SURFACE := Color(0xE8 / 255.0, 0xEE / 255.0, 0xF5 / 255.0)
const C_ON_VARIANT := Color(0xA8 / 255.0, 0xB6 / 255.0, 0xC6 / 255.0)
const C_OUTLINE := Color(0x3A / 255.0, 0x48 / 255.0, 0x5A / 255.0)

var world = null
var view = null
var sandbox: bool = false
var selected: BuildingState = null
var placement_id: String = ""
var weapon_id: String = ""
var launcher: BuildingState = null
var flux_label: Label = null
var ore_label: Label = null
var power_label: Label = null
var objective_label: Label = null
var time_label: Label = null
var mode_label: Label = null
var message_label: Label = null
var info_box: VBoxContainer = null
var build_buttons: Dictionary = {}
var weapon_buttons: Dictionary = {}
var minimap = null
var refresh_timer: float = 0.0

var compact: bool = false
var tiny: bool = false
var ui_scale: float = 1.0
var touch_h: float = 44.0
var pad: float = 8.0
var top_bar: Panel = null
var stats_scroll: ScrollContainer = null
var stats_row: HBoxContainer = null
var pause_b: Button = null
var cancel_b: Button = null
var bottom_bar: Panel = null
var build_scroll: ScrollContainer = null
var weapon_scroll: ScrollContainer = null
var build_row: HBoxContainer = null
var weapon_row: HBoxContainer = null
var segmented: HBoxContainer = null
var build_tab: Button = null
var weapon_tab: Button = null
var palette_tab: int = 0
var tactical_toggle: Button = null
var tactical_panel: Panel = null
var tactical_scroll: ScrollContainer = null
var tactical_content: VBoxContainer = null
var info_title: Label = null
var info_status: Label = null
var info_rates: Label = null
var info_weapons: Label = null
var upgrade_b: Button = null
var sell_b: Button = null
var tactical_open: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	resized.connect(_resized)
	_resized()

func fs(base: int) -> int:
	return maxi(13, int(round(float(base) * ui_scale)))

func m3_style(bg: Color, border: Color, radius: int, width: int = 1, shadow: bool = false) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	if width > 0:
		s.border_color = border
		s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	if shadow:
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
		s.shadow_size = 4
		s.shadow_offset = Vector2(0.0, 2.0)
	return s

func m3_card() -> Panel:
	var p: Panel = Panel.new()
	p.add_theme_stylebox_override("panel", m3_style(Color(C_CONTAINER.r, C_CONTAINER.g, C_CONTAINER.b, 0.96), C_OUTLINE, 28, 1, true))
	return p

func m3_label(text: String, base: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.set_meta("base_fs", base)
	l.add_theme_font_size_override("font_size", fs(base))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func m3_button(text: String, min_size: Vector2, variant: String = "tonal", accent: Color = C_PRIMARY) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.set_meta("base_fs", 13)
	b.add_theme_font_size_override("font_size", fs(13))
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var font_color: Color = C_ON_SURFACE
	match variant:
		"filled":
			normal = m3_style(C_PRIMARY, C_PRIMARY, 20, 0)
			hover = m3_style(Color(0.55, 0.88, 1.0), C_PRIMARY, 20, 0)
			pressed = m3_style(C_SECONDARY, C_SECONDARY, 20, 0)
			font_color = C_ON_PRIMARY
		"error":
			normal = m3_style(Color(0.36, 0.16, 0.17, 0.95), C_ERROR, 20, 1)
			hover = m3_style(Color(0.46, 0.21, 0.22, 0.98), C_ERROR, 20, 1)
			pressed = m3_style(Color(0.55, 0.27, 0.28, 1.0), C_ERROR, 20, 1)
			font_color = C_ERROR
		"outlined":
			normal = m3_style(Color(C_SURFACE.r, C_SURFACE.g, C_SURFACE.b, 0.7), C_OUTLINE, 20, 1)
			hover = m3_style(C_HIGH, accent, 20, 1)
			pressed = m3_style(C_PRIMARY_CONTAINER, accent, 20, 1)
			font_color = accent
		_:
			normal = m3_style(C_PRIMARY_CONTAINER, C_PRIMARY_CONTAINER, 20, 0)
			hover = m3_style(Color(0.20, 0.47, 0.60), C_PRIMARY, 20, 0)
			pressed = m3_style(Color(0.16, 0.38, 0.50), C_PRIMARY, 20, 0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", m3_style(Color(0.10, 0.12, 0.16, 0.55), C_OUTLINE, 20, 1))
	b.add_theme_color_override("font_color", font_color)
	b.add_theme_color_override("font_hover_color", C_ON_SURFACE)
	b.add_theme_color_override("font_pressed_color", C_ON_SURFACE)
	b.add_theme_color_override("font_disabled_color", Color(C_ON_VARIANT.r, C_ON_VARIANT.g, C_ON_VARIANT.b, 0.5))
	return b

func m3_chip_style(accent: Color, active: bool, hover: bool = false) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = C_PRIMARY_CONTAINER if active else C_HIGH
	if hover and not active:
		bg = Color(C_HIGH.r + 0.04, C_HIGH.g + 0.05, C_HIGH.b + 0.06)
	s.bg_color = bg
	s.border_color = C_PRIMARY if active else C_OUTLINE
	s.set_border_width_all(1)
	s.set_corner_radius_all(999)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s

func m3_chip(text: String, accent: Color) -> Button:
	var b: Button = Button.new()
	b.text = "● " + text
	b.set_meta("base_fs", 13)
	b.set_meta("accent", accent)
	b.set_meta("active", false)
	b.custom_minimum_size = Vector2(maxf(88.0, float(text.length()) * 8.4 + 46.0), touch_h)
	b.add_theme_font_size_override("font_size", fs(13))
	b.add_theme_color_override("font_color", C_ON_VARIANT)
	b.add_theme_color_override("font_hover_color", C_ON_SURFACE)
	b.add_theme_color_override("font_pressed_color", C_ON_PRIMARY)
	b.add_theme_color_override("font_disabled_color", Color(C_ON_VARIANT.r, C_ON_VARIANT.g, C_ON_VARIANT.b, 0.35))
	b.add_theme_stylebox_override("normal", m3_chip_style(accent, false))
	b.add_theme_stylebox_override("hover", m3_chip_style(accent, false, true))
	b.add_theme_stylebox_override("pressed", m3_chip_style(accent, true))
	b.add_theme_stylebox_override("disabled", m3_style(Color(0.08, 0.10, 0.13, 0.55), C_OUTLINE, 999, 1))
	return b

func set_chip_active(b: Button, active: bool) -> void:
	if bool(b.get_meta("active", false)) == active:
		return
	b.set_meta("active", active)
	var accent: Color = b.get_meta("accent", C_PRIMARY)
	var sb: StyleBoxFlat = m3_chip_style(accent, active)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", C_ON_SURFACE if active else C_ON_VARIANT)

func m3_scroll(vertical: bool = false) -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if vertical else ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if vertical else ScrollContainer.SCROLL_MODE_DISABLED
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(C_ON_VARIANT.r, C_ON_VARIANT.g, C_ON_VARIANT.b, 0.22)
	sb.set_corner_radius_all(999)
	sc.add_theme_stylebox_override("h_scroll", sb)
	sc.add_theme_stylebox_override("v_scroll", sb)
	return sc

func add_stat(text: String, color: Color) -> Label:
	var l: Label = m3_label(text, 13, color)
	var cp: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(C_CONTAINER.r, C_CONTAINER.g, C_CONTAINER.b, 0.92)
	sb.border_color = C_OUTLINE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	cp.add_theme_stylebox_override("panel", sb)
	cp.add_child(l)
	stats_row.add_child(cp)
	return l

func _build() -> void:
	top_bar = m3_card()
	add_child(top_bar)
	stats_scroll = m3_scroll()
	stats_row = UI.box(false, 6)
	stats_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_scroll.add_child(stats_row)
	top_bar.add_child(stats_scroll)
	flux_label = add_stat("FLUX", C_TERTIARY)
	ore_label = add_stat("ORE", Color(0.93, 0.72, 0.48))
	power_label = add_stat("NETWORK", C_PRIMARY)
	objective_label = add_stat("OBJECTIVE", C_SECONDARY)
	time_label = add_stat("00:00", C_ON_VARIANT)
	pause_b = m3_button("II", Vector2(44.0, 44.0), "outlined", C_ON_VARIANT)
	pause_b.pressed.connect(func(): pause_requested.emit())
	top_bar.add_child(pause_b)
	cancel_b = m3_button("CANCEL", Vector2(100.0, 44.0), "error", C_ERROR)
	cancel_b.pressed.connect(func(): cancel_mode())
	cancel_b.visible = false
	top_bar.add_child(cancel_b)

	message_label = m3_label("", 14, C_TERTIARY, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(message_label)

	bottom_bar = m3_card()
	add_child(bottom_bar)
	mode_label = m3_label("SELECT a hex to inspect. Choose a structure to deploy.", 13, C_SECONDARY)
	bottom_bar.add_child(mode_label)
	segmented = UI.box(false, 6)
	build_tab = m3_button("BUILD", Vector2(96.0, 44.0), "filled", C_ON_PRIMARY)
	build_tab.pressed.connect(func(): _set_palette_tab(0))
	weapon_tab = m3_button("WEAPONS", Vector2(96.0, 44.0), "outlined", C_PRIMARY)
	weapon_tab.pressed.connect(func(): _set_palette_tab(1))
	segmented.add_child(build_tab)
	segmented.add_child(weapon_tab)
	bottom_bar.add_child(segmented)

	build_scroll = m3_scroll()
	build_row = UI.box(false, 6)
	build_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_scroll.add_child(build_row)
	bottom_bar.add_child(build_scroll)
	build_buttons = {}
	for id in ContentDB.building_ids():
		var data: Dictionary = ContentDB.building(id)
		var cost: String = "%dO %dF" % [int(data.get("cost_ore", 0)), int(data.get("cost_flux", 0))]
		var b: Button = m3_chip(str(data.get("name", id)) + "  " + cost, CC.category_color(str(data.get("category", ""))))
		b.pressed.connect(enter_build_mode.bind(id))
		build_row.add_child(b)
		build_buttons[id] = b

	weapon_scroll = m3_scroll()
	weapon_row = UI.box(false, 6)
	weapon_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	weapon_scroll.add_child(weapon_row)
	bottom_bar.add_child(weapon_scroll)
	weapon_buttons = {}
	for id in ContentDB.weapon_ids():
		var data: Dictionary = ContentDB.weapon(id)
		var cost: String = "%dF" % int(data.get("cost_flux", 0))
		var b: Button = m3_chip(str(data.get("name", id)) + "  " + cost, Color(str(data.get("color", "#79D7FF"))))
		b.pressed.connect(enter_weapon_mode.bind(id))
		weapon_row.add_child(b)
		weapon_buttons[id] = b

	tactical_toggle = m3_button("TACTICAL", Vector2(112.0, 44.0), "tonal", C_PRIMARY)
	tactical_toggle.pressed.connect(func(): _toggle_tactical())
	add_child(tactical_toggle)

	tactical_panel = m3_card()
	add_child(tactical_panel)
	tactical_scroll = m3_scroll(true)
	tactical_panel.add_child(tactical_scroll)
	tactical_content = UI.box(true, 8)
	tactical_scroll.add_child(tactical_content)
	tactical_content.add_child(m3_label("TACTICAL MAP", 13, C_ON_VARIANT))
	minimap = MinimapS.new()
	minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactical_content.add_child(minimap)
	info_box = UI.box(true, 6)
	tactical_content.add_child(info_box)
	info_title = m3_label("", 20, C_PRIMARY)
	info_status = m3_label("", 13, C_ON_VARIANT)
	info_rates = m3_label("", 13, C_SECONDARY)
	info_weapons = m3_label("", 13, C_TERTIARY)
	info_box.add_child(info_title)
	info_box.add_child(info_status)
	info_box.add_child(info_rates)
	info_box.add_child(info_weapons)
	var actions: HBoxContainer = UI.box(false, 6)
	upgrade_b = m3_button("UPGRADE", Vector2(104.0, 44.0), "tonal", C_PRIMARY)
	upgrade_b.pressed.connect(func():
		if selected != null:
			upgrade_requested.emit(selected))
	sell_b = m3_button("RECYCLE", Vector2(104.0, 44.0), "error", C_ERROR)
	sell_b.pressed.connect(func():
		if selected != null:
			sell_requested.emit(selected))
	actions.add_child(upgrade_b)
	actions.add_child(sell_b)
	info_box.add_child(actions)

func _place(c: Control, x: float, y: float, cw: float, ch: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + maxf(0.0, cw)
	c.offset_bottom = y + maxf(0.0, ch)

func _apply_fonts(node: Node) -> void:
	for c in node.get_children():
		if c is Label or c is Button:
			var base: int = int(c.get_meta("base_fs", 13))
			c.add_theme_font_size_override("font_size", fs(base))
		_apply_fonts(c)

func _resized() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	compact = vp.x < 900.0 or vp.y < 520.0
	tiny = vp.x < 760.0 or vp.y < 450.0
	ui_scale = clampf(minf(vp.x / 1280.0, vp.y / 720.0), 0.62, 1.15)
	touch_h = maxf(44.0, roundf(48.0 * ui_scale))
	pad = maxf(6.0, roundf(8.0 * ui_scale))
	_apply_fonts(self)
	_apply_layout(vp.x, vp.y)

func _sync_layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	_apply_layout(vp.x, vp.y)

func _apply_layout(w: float, h: float) -> void:
	if top_bar == null:
		return
	var cancel_active: bool = not placement_id.is_empty() or (not weapon_id.is_empty() and launcher != null)
	cancel_b.visible = cancel_active
	var top_h: float = 2.0 * pad + touch_h
	var pause_w: float = touch_h
	var cancel_w: float = maxf(touch_h, 100.0 * ui_scale)
	_place(top_bar, pad, pad, w - 2.0 * pad, top_h)
	var inner_w: float = w - 4.0 * pad
	var actions_w: float = pause_w + (cancel_w + pad if cancel_active else 0.0)
	var stats_w: float = maxf(60.0, inner_w - actions_w - pad)
	_place(stats_scroll, pad, pad, stats_w, touch_h)
	stats_scroll.custom_minimum_size = Vector2(40.0, touch_h)
	var cx: float = pad + stats_w + pad
	if cancel_active:
		_place(cancel_b, cx, pad, cancel_w, touch_h)
		cx += cancel_w + pad
	_place(pause_b, cx, pad, pause_w, touch_h)

	var row_h: float = maxf(touch_h, roundf(52.0 * ui_scale))
	var hint_h: float = maxf(16.0, roundf(18.0 * ui_scale))
	var bottom_h: float = pad * 3.0 + touch_h * 2.0 if tiny else pad * 4.0 + hint_h + row_h * 2.0
	var tac_w: float = 0.0
	if not compact:
		tac_w = clampf(w * 0.24, 240.0, 340.0)
	var bottom_w: float = w - 2.0 * pad - (tac_w + pad if not compact else 0.0)
	_place(bottom_bar, pad, h - pad - bottom_h, bottom_w, bottom_h)
	var bw: float = bottom_w - 2.0 * pad
	mode_label.visible = not tiny
	var y: float = pad
	if not tiny:
		_place(mode_label, pad, pad, bw, hint_h)
		y += hint_h + pad
	segmented.visible = tiny
	if tiny:
		_place(segmented, pad, y, minf(bw, 220.0 * ui_scale + 80.0), touch_h)
		y += touch_h + pad
	_set_palette_tab(palette_tab)
	_place(build_scroll, pad, y, bw, row_h)
	_place(weapon_scroll, pad, y, bw, row_h)
	build_scroll.custom_minimum_size = Vector2(40.0, row_h)
	weapon_scroll.custom_minimum_size = Vector2(40.0, row_h)

	var toggle_w: float = maxf(112.0, 124.0 * ui_scale)
	var panel_w: float
	var panel_h: float
	if compact:
		_place(tactical_toggle, w - pad - toggle_w, top_h + 2.0 * pad, toggle_w, touch_h)
		tactical_toggle.visible = true
		panel_w = clampf(w * 0.5, 200.0, minf(360.0, w - 2.0 * pad))
		var sheet_y: float = top_h + 3.0 * pad + touch_h
		panel_h = maxf(110.0, h - pad - bottom_h - sheet_y)
		_place(tactical_panel, w - pad - panel_w, sheet_y, panel_w, panel_h)
		tactical_panel.visible = tactical_open
		_place(message_label, pad, top_h + 2.0 * pad, maxf(80.0, w - 2.0 * pad - toggle_w - pad), touch_h)
	else:
		tactical_toggle.visible = false
		panel_w = tac_w
		panel_h = maxf(140.0, h - top_h - bottom_h - 3.0 * pad)
		_place(tactical_panel, w - pad - panel_w, top_h + 2.0 * pad, panel_w, panel_h)
		tactical_panel.visible = true
		_place(message_label, pad, top_h + 2.0 * pad, maxf(80.0, w - tac_w - 3.0 * pad), touch_h)
	_place(tactical_scroll, 4.0, 4.0, panel_w - 8.0, panel_h - 8.0)
	var inner: float = panel_w - 2.0 * pad - 12.0
	var mm_w: float = maxf(120.0, inner)
	var mm_h: float = clampf(minf(mm_w * 0.55, panel_h * 0.5), 72.0, 150.0)
	minimap.custom_minimum_size = Vector2(mm_w, mm_h)
	upgrade_b.custom_minimum_size = Vector2(maxf(96.0, 104.0 * ui_scale), touch_h)
	sell_b.custom_minimum_size = Vector2(maxf(96.0, 104.0 * ui_scale), touch_h)

func _set_palette_tab(idx: int) -> void:
	palette_tab = idx
	build_scroll.visible = not tiny or idx == 0
	weapon_scroll.visible = not tiny or idx == 1
	var b_sel: bool = idx == 0
	build_tab.add_theme_stylebox_override("normal", m3_style(C_PRIMARY_CONTAINER if b_sel else C_CONTAINER, C_PRIMARY if b_sel else C_OUTLINE, 20, 1))
	weapon_tab.add_theme_stylebox_override("normal", m3_style(C_PRIMARY_CONTAINER if not b_sel else C_CONTAINER, C_PRIMARY if not b_sel else C_OUTLINE, 20, 1))
	build_tab.add_theme_color_override("font_color", C_ON_SURFACE if b_sel else C_ON_VARIANT)
	weapon_tab.add_theme_color_override("font_color", C_ON_SURFACE if not b_sel else C_ON_VARIANT)

func _toggle_tactical() -> void:
	tactical_open = not tactical_open
	tactical_panel.visible = tactical_open

func bind(p_world, p_view, p_sandbox: bool = false) -> void:
	world = p_world
	view = p_view
	sandbox = p_sandbox
	if minimap != null:
		minimap.initialize(world, view)
		if not minimap.minimap_tapped.is_connected(_on_minimap_tapped):
			minimap.minimap_tapped.connect(_on_minimap_tapped)
	refresh()
	_sync_layout()

func _on_minimap_tapped(q, r) -> void:
	focus_requested.emit(q, r)

func _process(delta: float) -> void:
	refresh_timer += delta
	if refresh_timer >= 0.2:
		refresh_timer = 0.0
		refresh()
	if minimap != null and world != null and minimap.is_visible_in_tree():
		minimap.queue_redraw()

func refresh() -> void:
	if world == null or world.players.is_empty():
		return
	var p: PlayerState = world.players[0]
	flux_label.text = "FLUX %s (+%s/s)" % [CC.format_number(p.flux), CC.format_number(_net_flux(p))]
	ore_label.text = "ORE %s (+%s/s)" % [CC.format_number(p.ore), CC.format_number(_ore_rate(p))]
	var linked: int = 0
	var total: int = 0
	for b in world.get_player_buildings(0):
		total += 1
		if b.connected:
			linked += 1
	power_label.text = "NETWORK %d/%d" % [linked, total]
	var obj: Dictionary = world.objective
	objective_label.text = "OBJECTIVE %s  %s" % [str(obj.get("type", "?")).to_upper(), _objective_progress()]
	var mins: int = int(world.elapsed) / 60
	var secs: int = int(world.elapsed) % 60
	time_label.text = "%02d:%02d" % [mins, secs]
	for id in build_buttons.keys():
		var data: Dictionary = ContentDB.building(id)
		var b: Button = build_buttons[id]
		var unlocked: bool = sandbox or Progression.has_unlock(id) or int(data.get("unlock", 0)) <= 1
		b.disabled = not unlocked
		b.modulate = Color(1, 1, 1) if unlocked else Color(0.45, 0.48, 0.55)
		set_chip_active(b, id == placement_id)
	for id in weapon_buttons.keys():
		var data: Dictionary = ContentDB.weapon(id)
		var b: Button = weapon_buttons[id]
		var available: bool = sandbox or Progression.has_unlock(id) or int(data.get("unlock", 0)) <= 1
		if launcher != null:
			available = available and world.available_weapons(launcher).has(id)
		b.disabled = not available
		b.modulate = Color(1, 1, 1) if available else Color(0.45, 0.48, 0.55)
		set_chip_active(b, id == weapon_id)
	_refresh_info()

func _net_flux(p: PlayerState) -> float:
	var net: float = 0.0
	for b in world.get_player_buildings(0):
		if b.connected:
			net += b.production_flux() - float(b.prop("energy", 0))
	return net * p.economy_efficiency

func _ore_rate(p: PlayerState) -> float:
	var net: float = 0.0
	for b in world.get_player_buildings(0):
		if b.connected:
			var bonus: float = 2.0 if world.map.is_ore(b.q, b.r) and (b.id == "regolith_harvester" or b.id == "helium_pump") else 1.0
			net += b.production_ore() * bonus
	return net * p.economy_efficiency

func _objective_progress() -> String:
	var kind: String = str(world.objective.get("type", ""))
	if kind == "domination":
		return "hold %s nodes %s/%ss" % [str(world.objective.get("value", 0)), str(int(world.domination_time)), str(int(world.domination_need))]
	if kind == "survival":
		return "survive %ss" % str(int(float(world.objective.get("value", 0)) - world.elapsed))
	if kind == "sandbox":
		return "free play"
	var alive: int = 0
	for i in range(1, world.players.size()):
		if world.players[i].alive:
			alive += 1
	return "raiders remaining: %d" % alive

func _refresh_info() -> void:
	if world == null:
		return
	if selected == null or not world.buildings.has(selected):
		selected = null
		info_title.text = "No selection"
		info_status.text = "Tap one of your buildings to inspect it."
		info_status.add_theme_color_override("font_color", C_ON_VARIANT)
		info_rates.text = ""
		info_weapons.text = ""
		upgrade_b.disabled = true
		sell_b.disabled = true
		return
	var data: Dictionary = selected.data
	info_title.text = str(data.get("name", selected.id))
	var status: String = "ONLINE" if selected.connected else "UNLINKED"
	if selected.disabled > 0.0:
		status = "DISRUPTED"
	info_status.text = "Lv%d  %s  HP %d/%d" % [selected.level, status, int(selected.health), int(selected.max_health)]
	info_status.add_theme_color_override("font_color", C_PRIMARY if selected.connected else C_ERROR)
	info_rates.text = "+" + CC.format_number(selected.production_flux()) + " flux/s   +" + CC.format_number(selected.production_ore()) + " ore/s"
	var arsenal: Array = world.available_weapons(selected)
	if arsenal.is_empty():
		info_weapons.text = ""
	else:
		var names: Array = []
		for wid in arsenal:
			names.append(str(ContentDB.weapon(wid).get("name", wid)))
		info_weapons.text = "ARMS  " + ", ".join(names)
	upgrade_b.disabled = not bool(world.can_upgrade(selected)["ok"])
	sell_b.disabled = selected.id == "hq"

func _mode_text(text: String) -> void:
	mode_label.text = text
	if tiny:
		message(text)

func enter_build_mode(id: String) -> void:
	placement_id = id
	weapon_id = ""
	launcher = null
	if view != null:
		view.placement_id = id
		view.targeting = {}
	_mode_text("DEPLOY %s - tap a highlighted hex" % str(ContentDB.building(id).get("name", id)))
	_sync_layout()

func enter_weapon_mode(id: String) -> void:
	if launcher == null:
		message("Select a structure with this weapon first", true)
		return
	weapon_id = id
	placement_id = ""
	if view != null:
		view.placement_id = ""
		view.targeting = {"building": launcher, "weapon": id}
	_mode_text("TARGET %s - tap a hex in range" % str(ContentDB.weapon(id).get("name", id)))
	_sync_layout()

func cancel_mode() -> void:
	placement_id = ""
	weapon_id = ""
	launcher = null
	if view != null:
		view.placement_id = ""
		view.targeting = {}
	_mode_text("SELECT a hex to inspect. Choose a structure to deploy.")
	_sync_layout()
	mode_cancelled.emit()

func on_tile(q: int, r: int) -> void:
	if world == null:
		return
	if not placement_id.is_empty():
		build_requested.emit(placement_id, q, r)
		return
	if not weapon_id.is_empty() and launcher != null:
		fire_requested.emit(weapon_id, launcher, q, r)
		return
	var b: BuildingState = world.building_at(q, r)
	if b != null:
		select_requested.emit(b)
		if not world.available_weapons(b).is_empty():
			launcher = b
			refresh()

func set_selection(b: BuildingState) -> void:
	selected = b
	if b != null and view != null:
		view.selected_key = b.key()
	elif view != null:
		view.selected_key = ""
	refresh()

func message(text: String, warn: bool = false) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", C_ERROR if warn else C_TERTIARY)
