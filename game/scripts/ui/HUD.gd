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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _build() -> void:
	var top: PanelContainer = UI.panel(Color(0.03, 0.06, 0.11, 0.93))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 8
	top.offset_bottom = 62
	add_child(top)
	var top_row: HBoxContainer = UI.box(false, 14)
	top.add_child(top_row)
	flux_label = UI.label("FLUX", 18, Color(1.0, 0.82, 0.25))
	ore_label = UI.label("ORE", 18, Color(0.95, 0.68, 0.4))
	power_label = UI.label("NETWORK", 17, UI.ACCENT)
	objective_label = UI.label("OBJECTIVE", 16, UI.TEXT)
	time_label = UI.label("00:00", 17, UI.MUTED)
	for l in [flux_label, ore_label, power_label, objective_label, time_label]:
		top_row.add_child(l)
	var pause_b: Button = UI.button("| |", Vector2(58, 40))
	pause_b.pressed.connect(func(): pause_requested.emit())
	top_row.add_child(pause_b)
	var bottom: PanelContainer = UI.panel(Color(0.03, 0.06, 0.11, 0.94))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_right = -10
	bottom.offset_top = -186
	bottom.offset_bottom = -8
	add_child(bottom)
	var bv: VBoxContainer = UI.box(true, 4)
	bottom.add_child(bv)
	mode_label = UI.label("SELECT a hex to inspect. Choose a structure to deploy.", 15, UI.WARM)
	bv.add_child(mode_label)
	var rows: HBoxContainer = UI.box(false, 12)
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bv.add_child(rows)
	var build_scroll: ScrollContainer = ScrollContainer.new()
	build_scroll.custom_minimum_size = Vector2(520, 105)
	var build_row: HBoxContainer = UI.box(false, 6)
	build_scroll.add_child(build_row)
	build_buttons = {}
	for id in ContentDB.building_ids():
		var data: Dictionary = ContentDB.building(id)
		var b: Button = UI.button("%s\n%dO %dF" % [str(data.get("name", id)), int(data.get("cost_ore", 0)), int(data.get("cost_flux", 0))], Vector2(132, 82), CC.category_color(str(data.get("category", ""))))
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(enter_build_mode.bind(id))
		build_row.add_child(b)
		build_buttons[id] = b
	rows.add_child(build_scroll)
	var weapon_scroll: ScrollContainer = ScrollContainer.new()
	weapon_scroll.custom_minimum_size = Vector2(480, 105)
	var weapon_row: HBoxContainer = UI.box(false, 6)
	weapon_scroll.add_child(weapon_row)
	weapon_buttons = {}
	for id in ContentDB.weapon_ids():
		var data: Dictionary = ContentDB.weapon(id)
		var b: Button = UI.button("%s\n%dF" % [str(data.get("name", id)), int(data.get("cost_flux", 0))], Vector2(122, 82), Color(str(data.get("color", "#ffffff"))))
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(enter_weapon_mode.bind(id))
		weapon_row.add_child(b)
		weapon_buttons[id] = b
	rows.add_child(weapon_scroll)
	var right: PanelContainer = UI.panel(Color(0.03, 0.06, 0.11, 0.93))
	right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right.offset_left = -272
	right.offset_right = -10
	right.offset_top = -130
	right.offset_bottom = 78
	add_child(right)
	var rv: VBoxContainer = UI.box(true, 8)
	right.add_child(rv)
	rv.add_child(UI.label("TACTICAL MAP", 14, UI.MUTED))
	minimap = MinimapS.new()
	rv.add_child(minimap)
	info_box = UI.box(true, 5)
	rv.add_child(info_box)
	message_label = UI.label("", 17, UI.WARM, HORIZONTAL_ALIGNMENT_CENTER)
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_label.offset_top = 72
	message_label.offset_bottom = 108
	message_label.offset_left = 80
	message_label.offset_right = -300
	add_child(message_label)
	var cancel: Button = UI.button("CANCEL MODE", Vector2(150, 40), UI.RED)
	cancel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	cancel.offset_left = 10
	cancel.offset_top = -20
	cancel.offset_bottom = 20
	cancel.pressed.connect(func(): cancel_mode())
	add_child(cancel)

func bind(p_world, p_view, p_sandbox: bool = false) -> void:
	world = p_world
	view = p_view
	sandbox = p_sandbox
	if minimap != null:
		minimap.initialize(world, view)
		minimap.minimap_tapped.connect(func(q, r): focus_requested.emit(q, r))
	refresh()

func _process(delta: float) -> void:
	refresh_timer += delta
	if refresh_timer >= 0.2:
		refresh_timer = 0.0
		refresh()
	if minimap != null and world != null:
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
		if id == placement_id:
			b.modulate = Color(1.0, 0.95, 0.5)
	for id in weapon_buttons.keys():
		var data: Dictionary = ContentDB.weapon(id)
		var b: Button = weapon_buttons[id]
		var available: bool = sandbox or Progression.has_unlock(id) or int(data.get("unlock", 0)) <= 1
		if launcher != null:
			available = available and world.available_weapons(launcher).has(id)
		b.disabled = not available
		b.modulate = Color(1, 1, 1) if available else Color(0.45, 0.48, 0.55)
		if id == weapon_id:
			b.modulate = Color(1.0, 0.95, 0.5)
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
	if info_box == null:
		return
	for c in info_box.get_children():
		c.queue_free()
	if selected == null:
		info_box.add_child(UI.label("No structure selected", 15, UI.MUTED))
		info_box.add_child(UI.label("Tap one of your buildings to inspect it.", 13, UI.MUTED))
		return
	if not world.buildings.has(selected):
		selected = null
		return
	var data: Dictionary = selected.data
	info_box.add_child(UI.label(str(data.get("name", selected.id)), 19, UI.ACCENT))
	var status: String = "ONLINE" if selected.connected else "UNLINKED"
	if selected.disabled > 0.0:
		status = "DISRUPTED"
	info_box.add_child(UI.label("Lv%d  %s  HP %d/%d" % [selected.level, status, int(selected.health), int(selected.max_health)], 14, UI.GREEN if selected.connected else UI.RED))
	info_box.add_child(UI.label("+" + CC.format_number(selected.production_flux()) + " flux/s   +" + CC.format_number(selected.production_ore()) + " ore/s", 13, UI.MUTED))
	var arsenal: Array = world.available_weapons(selected)
	if not arsenal.is_empty():
		var names: Array = []
		for wid in arsenal:
			names.append(str(ContentDB.weapon(wid).get("name", wid)))
		info_box.add_child(UI.label("Arms: " + ", ".join(names), 12, UI.WARM))
	var row: HBoxContainer = UI.box(false, 6)
	var up: Button = UI.button("UPGRADE", Vector2(115, 38), UI.GREEN)
	up.disabled = not bool(world.can_upgrade(selected)["ok"])
	up.pressed.connect(func(): upgrade_requested.emit(selected))
	var sell: Button = UI.button("RECYCLE", Vector2(112, 38), UI.RED)
	sell.disabled = selected.id == "hq"
	sell.pressed.connect(func(): sell_requested.emit(selected))
	row.add_child(up)
	row.add_child(sell)
	info_box.add_child(row)

func enter_build_mode(id: String) -> void:
	placement_id = id
	weapon_id = ""
	launcher = null
	if view != null:
		view.placement_id = id
		view.targeting = {}
	mode_label.text = "DEPLOY %s - tap a highlighted hex (CANCEL to exit)" % str(ContentDB.building(id).get("name", id))

func enter_weapon_mode(id: String) -> void:
	if launcher == null:
		message("Select a structure with this weapon first", true)
		return
	weapon_id = id
	placement_id = ""
	if view != null:
		view.placement_id = ""
		view.targeting = {"building": launcher, "weapon": id}
	mode_label.text = "TARGET %s - tap a hex in range" % str(ContentDB.weapon(id).get("name", id))

func cancel_mode() -> void:
	placement_id = ""
	weapon_id = ""
	launcher = null
	if view != null:
		view.placement_id = ""
		view.targeting = {}
	mode_label.text = "SELECT a hex to inspect. Choose a structure to deploy."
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
	message_label.add_theme_color_override("font_color", UI.RED if warn else UI.WARM)
