extends Control

signal match_started(config)
signal back

var mode: String = "skirmish"
var selected_map: String = "cradle_basin"
var detail: VBoxContainer = null
var enemy_box: VBoxContainer = null
var enemies: Array = []
var difficulty_option: OptionButton = null
var economy_option: OptionButton = null

func initialize(p_mode: String) -> void:
	mode = p_mode

func _ready() -> void:
	UI.fill(self)
	add_child(UI.background())
	add_child(UI.shade(Color(0.02, 0.03, 0.08, 0.82)))
	var top: float = UI.header_bar(self, "OPERATION SETUP  /  " + mode.to_upper(), func(): back.emit())
	var scroll: ScrollContainer = UI.scroll_view()
	UI.fill(scroll, UI.pad())
	add_child(scroll)
	var content: VBoxContainer = UI.scroll_content(scroll, 0.0)
	content.add_child(UI.spacer(int(top)))

	var body: BoxContainer = UI.adaptive_row(UI.gap() * 2)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var left: PanelContainer = UI.card()
	if not UI.compact():
		left.custom_minimum_size.x = 360.0
	body.add_child(left)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1 if UI.viewport_size().x < 480.0 else 2
	grid.add_theme_constant_override("hseparation", UI.gap())
	grid.add_theme_constant_override("vseparation", UI.gap())
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(grid)
	var ids: Array = ContentDB.map_ids()
	if mode == "tutorial":
		ids = ["cradle_basin"]
	selected_map = str(ids[0]) if not ids.is_empty() else "cradle_basin"
	for id in ids:
		var def: Dictionary = ContentDB.map_def(id)
		var size: Array = def.get("size", [0, 0])
		var b: Button = UI.tonal_button(
			"%s\n%s  %dx%d" % [str(def.get("name", id)), str(def.get("environment", "")), int(size[0]), int(size[1])],
			Vector2(150.0, float(maxi(64, UI.touch_height()))))
		b.pressed.connect(_select_map.bind(id))
		grid.add_child(b)

	var right: PanelContainer = UI.card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	detail = UI.box(true, UI.gap())
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(detail)
	enemy_box = UI.box(true, maxi(2, UI.gap() / 2))
	_select_map(selected_map)

func _difficulty_ids() -> Array:
	var list: Array = []
	for d in ContentDB.difficulties.values():
		list.append(str(d["id"]))
	return list

func _new_option() -> OptionButton:
	var o: OptionButton = OptionButton.new()
	o.add_theme_font_size_override("font_size", UI.font_size(UI.FONT_BODY))
	o.add_theme_color_override("font_color", UI.ON_SURFACE)
	o.add_theme_stylebox_override("normal", UI.style(UI.SURFACE_CONTAINER_HIGH, UI.OUTLINE, 20, 1, false))
	o.add_theme_stylebox_override("hover", UI.style(UI.SURFACE_CONTAINER_HIGH, UI.PRIMARY, 20, 1, false))
	o.add_theme_stylebox_override("pressed", UI.style(UI.PRIMARY_CONTAINER, UI.PRIMARY, 20, 1, false))
	o.custom_minimum_size = Vector2(minf(220.0, UI.content_width()), float(UI.touch_height()))
	return o

func _options(title: String, values: Array, default: String) -> OptionButton:
	var row: BoxContainer = UI.adaptive_row()
	var l: Label = UI.label(title, UI.FONT_BODY, UI.ON_SURFACE_VARIANT)
	if UI.compact():
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size.x = 180.0
	row.add_child(l)
	var o: OptionButton = _new_option()
	for v in values:
		o.add_item(str(v).capitalize())
		if str(v) == default:
			o.select(o.item_count - 1)
	row.add_child(o)
	detail.add_child(row)
	return o

func _select_map(id: String) -> void:
	selected_map = id
	for child in detail.get_children():
		child.queue_free()
	var def: Dictionary = ContentDB.map_def(id)
	detail.add_child(UI.section_title(str(def.get("name", id))))
	detail.add_child(UI.label(str(def.get("description", "")), UI.FONT_BODY))
	var size: Array = def.get("size", [0, 0])
	detail.add_child(UI.label("Terrain %dx%d   |   Starts %d   |   Threat %d" % [
		int(size[0]), int(size[1]), (def.get("starts", []) as Array).size(), int(def.get("difficulty", 1))
	], UI.FONT_LABEL, UI.ON_SURFACE_VARIANT))
	var obj: Dictionary = def.get("objective", {})
	detail.add_child(UI.label("Victory: " + str(obj.get("type", "annihilation")).to_upper() + "   " + str(obj.get("value", "")), UI.FONT_BODY, UI.TERTIARY))
	detail.add_child(UI.spacer(UI.gap()))
	difficulty_option = _options("AI DIFFICULTY", _difficulty_ids(), SettingsManager.difficulty)
	economy_option = _options("STARTING RESOURCES", ["standard", "rich", "lean"], "standard")
	detail.add_child(UI.label("OPPONENTS", UI.FONT_TITLE, UI.PRIMARY))
	var count_row: BoxContainer = UI.adaptive_row()
	var count: OptionButton = _new_option()
	count.add_item("1 opponent")
	count.add_item("2 opponents")
	count.add_item("3 opponents")
	count.select(0 if mode == "tutorial" else mini(1, maxi(0, (def.get("starts", []) as Array).size() - 1)))
	if (def.get("starts", []) as Array).size() < 3:
		count_item_disable(count, 2)
	count.item_selected.connect(func(_idx): _rebuild_enemies(count.selected + 1 if mode != "tutorial" else 1))
	count_row.add_child(count)
	detail.add_child(count_row)
	if mode == "tutorial":
		count.select(0)
	enemy_box = UI.box(true, maxi(2, UI.gap() / 2))
	_rebuild_enemies(count.selected + 1 if mode != "tutorial" else 1)
	var start_b: Button = UI.filled_button("BEGIN OPERATION", Vector2(260.0, float(UI.touch_height())), UI.SUCCESS)
	start_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	start_b.pressed.connect(_start)
	detail.add_child(start_b)

func count_item_disable(o: OptionButton, idx: int) -> void:
	o.set_item_disabled(idx, true)

func _rebuild_enemies(count: int) -> void:
	if enemy_box == null:
		return
	for c in enemy_box.get_children():
		c.queue_free()
	enemies = []
	var pids: Array = []
	for p in ContentDB.personalities.values():
		pids.append(str(p["id"]))
	for i in range(count):
		var row: BoxContainer = UI.adaptive_row()
		var l: Label = UI.label("RIVAL %d" % (i + 1), UI.FONT_BODY, UI.ON_SURFACE_VARIANT)
		if UI.compact():
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = 180.0
		row.add_child(l)
		var o: OptionButton = _new_option()
		for pid in pids:
			var pd: Dictionary = ContentDB.personalities[pid]
			o.add_item(str(pd.get("name", pid)))
		o.select(i % o.item_count)
		row.add_child(o)
		enemy_box.add_child(row)
		enemies.append(o)
	detail.add_child(enemy_box)

func _start() -> void:
	var players: Array = [{"human": true, "name": "Command"}]
	var pids: Array = []
	for p in ContentDB.personalities.values():
		pids.append(str(p["id"]))
	for i in range(enemies.size()):
		var o: OptionButton = enemies[i]
		var idx: int = o.selected
		var pid: String = pids[clampi(idx, 0, pids.size() - 1)]
		players.append({
			"human": false,
			"name": str(ContentDB.personalities[pid].get("name", "Rival")),
			"personality": pid,
			"difficulty": "cadet" if mode == "tutorial" else _difficulty_ids()[difficulty_option.selected]
		})
	var config: Dictionary = {
		"mode": mode,
		"map_id": selected_map,
		"players": players,
		"resources": economy_option.get_item_text(economy_option.selected).to_lower(),
		"difficulty": _difficulty_ids()[difficulty_option.selected]
	}
	if mode == "tutorial":
		config["tutorial"] = true
	SettingsManager.difficulty = config["difficulty"]
	SettingsManager.default_map = selected_map
	SettingsManager.save_settings()
	match_started.emit(config)
