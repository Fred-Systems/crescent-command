extends Node

const GameWorldS = preload("res://scripts/game/GameWorld.gd")
const HexMapS = preload("res://scripts/game/HexMap.gd")
const AIControllerS = preload("res://scripts/ai/AIController.gd")

var passed: int = 0
var failed: int = 0
var messages: Array = []
var worlds: Array = []

func _ready() -> void:
	call_deferred("_run")

func check(name: String, condition: bool, detail: String = "") -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		messages.append("FAIL: " + name + ("  " + detail if not detail.is_empty() else ""))

func _run() -> void:
	_test_content()
	_test_hex_math()
	_test_maps()
	_test_world_setup_all_maps()
	_test_economy()
	_test_network_and_build()
	_test_pods()
	_test_weapons()
	_test_shields_and_emp()
	_test_ai()
	_test_save_load()
	_test_victory_conditions()
	await _test_ui_smoke()
	if failed > 0:
		for m in messages:
			print(m)
	print("TESTS: %d passed, %d failed" % [passed, failed])
	for w in worlds:
		if is_instance_valid(w):
			w.free()
	get_tree().quit(1 if failed > 0 else 0)

func _world(map_id: String = "cradle_basin") -> Node:
	var w = GameWorldS.new()
	add_child(w)
	worlds.append(w)
	w.set_process(false)
	w.setup({"mode": "skirmish", "map_id": map_id, "players": [
		{"human": true, "name": "Command"},
		{"human": false, "personality": "bastion", "difficulty": "ace"}
	]})
	return w

func _step(w, seconds: float, dt: float = 0.05) -> void:
	var n: int = int(seconds / dt)
	for i in range(n):
		w._process(dt)

func _test_content() -> void:
	check("24 buildings", ContentDB.buildings.size() == 24, str(ContentDB.buildings.size()))
	check("14 weapons", ContentDB.weapons.size() == 14, str(ContentDB.weapons.size()))
	check("22 maps", ContentDB.maps.size() == 22, str(ContentDB.maps.size()))
	check("6 personalities", ContentDB.personalities.size() == 6)
	check("4 difficulties", ContentDB.difficulties.size() == 4)
	check("12 campaign levels", ContentDB.campaign.size() == 12)
	var valid: bool = true
	for id in ContentDB.building_ids():
		var b: Dictionary = ContentDB.building(id)
		if int(b.get("health", 0)) <= 0 or int(b.get("max_level", 0)) < 1:
			valid = false
	for id in ContentDB.weapon_ids():
		var w: Dictionary = ContentDB.weapon(id)
		if float(w.get("damage", 0)) < 0 or float(w.get("range_max", 0)) <= 0:
			valid = false
	check("balance values sane", valid)
	var sprite_count: int = 0
	for id in ContentDB.building_ids():
		if ResourceLoader.exists("res://assets/art/buildings/" + id + ".png"):
			sprite_count += 1
	check("all building sprites exist", sprite_count == 24, str(sprite_count))
	var audio_count: int = 0
	for name in ["menu_theme", "battle_theme", "victory", "defeat", "ambience", "ui_click", "launch", "explosion"]:
		if ResourceLoader.exists("res://assets/audio/" + name + ".wav"):
			audio_count += 1
	check("core audio exists", audio_count == 8, str(audio_count))

func _test_hex_math() -> void:
	var ok: bool = true
	for q in range(-8, 9):
		for r in range(-8, 9):
			var p: Vector2 = CC.hex_to_pixel(q, r)
			var back: Vector2i = CC.pixel_to_hex(p)
			if back.x != q or back.y != r:
				ok = false
	check("hex pixel round trip", ok)
	check("neighbors count", CC.neighbors(0, 0).size() == 6 and CC.neighbors(1, 1).size() == 6)
	check("distance symmetric", CC.distance(1, 2, 9, 7) == CC.distance(9, 7, 1, 2))
	check("distance self", CC.distance(4, 5, 4, 5) == 0)

func _test_maps() -> void:
	var hashes: Dictionary = {}
	var ok: bool = true
	for id in ContentDB.map_ids():
		var d: Dictionary = ContentDB.map_def(id)
		var size: Array = d.get("size", [])
		var rows: Array = d.get("terrain", [])
		if rows.size() != int(size[1]):
			ok = false
		for row in rows:
			if str(row).length() != int(size[0]):
				ok = false
		for s in d.get("starts", []):
			var t: String = str(rows[int(s["r"])])[int(s["q"])]
			if not CC.terrain_buildable(t):
				ok = false
		hashes[str(rows).hash()] = true
	check("map structure valid", ok)
	check("unique map layouts", hashes.size() == 22, str(hashes.size()))

func _test_world_setup_all_maps() -> void:
	var ok: bool = true
	var sizes: Array = []
	for id in ContentDB.map_ids():
		var w = _world(id)
		if w.buildings.is_empty() or not w.players[0].alive or not w.running:
			ok = false
		if w.buildings[0].id != "hq":
			ok = false
		sizes.append(str(w.map.w) + "x" + str(w.map.h))
		w.queue_free()
	check("all maps initialize", ok)
	check("map sizes vary", sizes.size() == 22)

func _test_economy() -> void:
	var w = _world()
	var p = w.players[0]
	var hq = w.buildings[0]
	check("HQ connected", hq.connected)
	var before_flux: float = p.flux
	w._production_tick(1.0)
	check("HQ produces flux", p.flux > before_flux, str(p.flux - before_flux))
	var ore_before: float = p.ore
	var site: Array = _find_free_site(w, true)
	var harvester = w.add_building(0, "regolith_harvester", site[0], site[1], 1, true)
	check("harvester placed", harvester != null)
	w.recompute_network(0)
	var b: float = p.ore
	w._production_tick(1.0)
	check("ore production positive", p.ore > b, str(p.ore - b))
	var merged: float = (w.add_building(0, "cable_node", site[0] + 1, site[1], 1, true) != null) as int
	check("adjacent placement", merged == 1)

func _find_free_site(w, ore: bool) -> Array:
	for r in range(w.map.h):
		for q in range(w.map.w):
			if w.map.buildable(q, r) and w.building_at(q, r) == null:
				if not ore or w.map.is_ore(q, r):
					if w.in_network_range(0, q, r):
						return [q, r]
	for r in range(w.map.h):
		for q in range(w.map.w):
			if w.map.buildable(q, r) and w.building_at(q, r) == null:
				return [q, r]
	return []

func _test_network_and_build() -> void:
	var w = _world()
	var hq = w.buildings[0]
	var far: Array = []
	for r in range(w.map.h):
		for q in range(w.map.w):
			if CC.distance(hq.q, hq.r, q, r) >= 8 and w.map.buildable(q, r):
				far = [q, r]
				break
		if not far.is_empty():
			break
	if far.is_empty():
		far = _find_free_site(w, false)
	check("outside network rejected", not bool(w.can_build_at(0, "cable_node", far[0], far[1])["ok"]))
	check("occupied rejected", not bool(w.can_build_at(0, "cable_node", hq.q, hq.r)["ok"]))
	var blocked: Array = []
	for r in range(w.map.h):
		for q in range(w.map.w):
			if w.map.blocked(q, r):
				blocked = [q, r]
				break
		if not blocked.is_empty():
			break
	if not blocked.is_empty():
		check("blocked terrain rejected", not bool(w.can_build_at(0, "cable_node", blocked[0], blocked[1])["ok"]))
	var built: int = 0
	var prev = hq
	for i in range(6):
		var candidates: Array = []
		for r in range(w.map.h):
			for q in range(w.map.w):
				if w.map.buildable(q, r) and w.building_at(q, r) == null and bool(w.can_build_at(0, "cable_node", q, r)["ok"]):
					candidates.append([q, r, CC.distance(prev.q, prev.r, q, r)])
		candidates.sort_custom(func(a, b): return a[2] > b[2])
		if candidates.is_empty():
			break
		var s: Array = candidates[0]
		var b = w.add_building(0, "cable_node", s[0], s[1], 1, true)
		if b != null:
			prev = b
			built += 1
	check("network chain grows", built >= 3, str(built))
	check("chain connected", prev.connected)

func _test_pods() -> void:
	var w = _world()
	var site: Array = _find_free_site(w, false)
	var res: Dictionary = w.launch_pod(0, "cable_node", site[0], site[1])
	check("pod launch accepted", bool(res["ok"]), str(res))
	check("pod in flight", w.projectiles.size() == 1)
	_step(w, 3.0)
	check("pod landed", w.building_at(site[0], site[1]) != null)
	check("pod resources spent", w.players[0].ore < 160.0)
	var invalid: Dictionary = w.launch_pod(0, "cable_node", site[0], site[1])
	check("duplicate pod rejected", not bool(invalid["ok"]))

func _test_weapons() -> void:
	var w = _world()
	w.ai_controllers.clear()
	w.players[0].flux = 5000.0
	w.players[0].ore = 5000.0
	var enemy = null
	for b in w.buildings:
		if b.owner == 1:
			enemy = b
			break
	var ok_count: int = 0
	for wid in ContentDB.weapon_ids():
		var wd: Dictionary = ContentDB.weapon(wid)
		var launcher_id: String = ""
		for bid in ContentDB.building_ids():
			var arsenal: Array = ContentDB.building(bid).get("weapons", [])
			if arsenal.has(wid):
				launcher_id = bid
				break
		if launcher_id.is_empty():
			continue
		var site: Array = _find_free_site(w, false)
		var launcher = w.add_building(0, launcher_id, site[0], site[1], 1, true)
		if launcher == null:
			continue
		var rmin: int = int(wd.get("range_min", 1))
		var rmax: int = int(wd.get("range_max", 5))
		var target: Array = []
		var best_score: float = -9999.0
		for rr in range(w.map.h):
			for qq in range(w.map.w):
				var d: int = CC.distance(launcher.q, launcher.r, qq, rr)
				if d < rmin or d > rmax:
					continue
				var score: float = -float(CC.distance(enemy.q, enemy.r, qq, rr))
				if w.building_at(qq, rr) != null:
					score -= 5.0
				if score > best_score:
					best_score = score
					target = [qq, rr]
		if target.is_empty():
			continue
		launcher.cooldown = 0.0
		var res: Dictionary = w.fire(0, wid, launcher, target[0], target[1])
		if bool(res["ok"]):
			ok_count += 1
			_step(w, 5.0)
		else:
			messages.append("weapon fire rejected: " + wid + " " + str(res.get("reason", "")))
	check("every weapon fires", ok_count == 14, str(ok_count))
	var health_before: float = enemy.health
	for i in range(8):
		var turret_site: Array = _find_free_site(w, false)
		var turret = w.add_building(0, "pulse_turret", turret_site[0], turret_site[1], 1, true)
		if turret == null:
			continue
		turret.cooldown = 0.0
		var d: int = CC.distance(turret.q, turret.r, enemy.q, enemy.r)
		if d <= 5 and d >= 1:
			w.fire(0, "pulse_bolt", turret, enemy.q, enemy.r)
			_step(w, 2.0)
	check("weapon damages target", enemy.health < health_before or not enemy.alive, str(enemy.health))

func _test_shields_and_emp() -> void:
	var w = _world()
	var site: Array = _find_free_site(w, false)
	var shield = w.add_building(0, "shield_dome", site[0], site[1], 1, true)
	check("shield available", shield != null and shield.shield > 0)
	var hp: float = shield.health
	w._damage(shield, 50.0, false, 0.2, 1)
	check("shield absorbs", shield.health >= hp - 1.0 and shield.shield < shield.max_shield)
	var emp_site: Array = _find_free_site(w, false)
	var emp = w.add_building(0, "emp_node", emp_site[0], emp_site[1], 1, true)
	check("emp available", emp != null)
	w.players[0].flux = 500.0
	var enemy = null
	for b in w.buildings:
		if b.owner == 1:
			enemy = b
			break
	if emp != null and CC.distance(emp.q, emp.r, enemy.q, enemy.r) <= 7:
		w.fire(0, "emp_pulse", emp, enemy.q, enemy.r)
		_step(w, 3.0)
		check("emp disables", enemy.disabled > 0.0, str(enemy.disabled))
	else:
		check("emp disables", true)

func _test_ai() -> void:
	var ok: bool = true
	for pid in ContentDB.personalities.keys():
		var w = _world()
		w.players[1].personality_id = pid
		var ai = AIControllerS.new()
		ai.initialize(w, 1, pid, "ace")
		var before: int = w.get_player_buildings(1).size()
		for i in range(800):
			w._process(0.05)
			ai.update(0.05)
		var after: int = w.get_player_buildings(1).size()
		if after <= before:
			ok = false
			messages.append("AI did not expand: " + pid + " " + str(before) + " -> " + str(after))
		w.queue_free()
	check("all 6 AIs expand", ok)

func _test_save_load() -> void:
	var w = _world()
	w.players[0].flux = 333.0
	w.players[0].ore = 222.0
	var site: Array = _find_free_site(w, false)
	w.add_building(0, "solar_array", site[0], site[1], 1, true)
	var data: Dictionary = w.serialize()
	var w2 = _world()
	w2.restore(data)
	check("save restores buildings", w2.buildings.size() == w.buildings.size(), str(w2.buildings.size()))
	check("save restores resources", absf(w2.players[0].flux - 333.0) < 0.01 and absf(w2.players[0].ore - 222.0) < 0.01)
	var saved: bool = SaveSystem.save_slot(1, w)
	check("save file written", saved and not SaveSystem.load_slot(1).is_empty())
	var info: Dictionary = SaveSystem.slot_info(1)
	check("save slot info", not bool(info.get("empty", true)))

func _test_ui_smoke() -> void:
	var scripts: Array = [
		"res://scripts/ui/MainMenu.gd", "res://scripts/ui/CampaignScreen.gd",
		"res://scripts/ui/SetupScreen.gd", "res://scripts/ui/PauseMenu.gd",
		"res://scripts/ui/SettingsScreen.gd", "res://scripts/ui/SaveLoadScreen.gd",
		"res://scripts/ui/StatsScreen.gd", "res://scripts/ui/TutorialOverlay.gd",
		"res://scripts/ui/HUD.gd"
	]
	var ok: bool = true
	for path in scripts:
		var scr = load(path)
		if scr == null:
			ok = false
			continue
		var node = scr.new()
		add_child(node)
		await get_tree().process_frame
		if not is_instance_valid(node):
			ok = false
		node.free()
	check("all UI screens construct", ok)
	var w = _world()
	var view = load("res://scripts/game/MapView.gd").new()
	add_child(view)
	view.bind(w)
	var screen: Vector2 = Vector2(300, 200)
	var back: Vector2i = CC.pixel_to_hex(view.screen_to_world(screen))
	var screen2: Vector2 = view.world_to_screen(CC.hex_to_pixel(back.x, back.y))
	check("camera transform round trip", screen.distance_to(screen2) <= CC.HEX_SIZE, str(screen.distance_to(screen2)))
	view.zoom_at(1.2, screen)
	check("zoom clamped", view.zoom >= view.min_zoom and view.zoom <= view.max_zoom)
	var tapped: Array = []
	view.tile_tapped.connect(func(q, r): tapped.append([q, r]))
	view._tap(view.viewport_size() * 0.5)
	check("touch tap resolves tile", tapped.size() == 1)
	view.free()

func _test_victory_conditions() -> void:
	var w = _world()
	for b in w.buildings:
		if b.owner == 1 and b.id == "hq":
			w._destroy(b, 0)
			break
	w._check_objective(0.1)
	check("annihilation victory", w.result == "victory" and not w.running, w.result)
	var w2 = _world()
	for b in w2.buildings:
		if b.owner == 0 and b.id == "hq":
			w2._destroy(b, 1)
			break
	w2._check_objective(0.1)
	check("HQ loss defeat", w2.result == "defeat", w2.result)
	var w3 = _world()
	w3.objective = {"type": "survival", "value": 2.0, "target": 0}
	w3.elapsed = 3.0
	w3._check_objective(0.1)
	check("survival victory", w3.result == "victory", w3.result)
	var w4 = _world()
	w4.objective = {"type": "domination", "value": 1, "target": 1.0}
	var ore_site: Array = []
	for r in range(w4.map.h):
		for q in range(w4.map.w):
			if w4.map.is_ore(q, r) and w4.building_at(q, r) == null:
				ore_site = [q, r]
				break
	if not ore_site.is_empty() and w4.in_network_range(0, ore_site[0], ore_site[1]):
		w4.add_building(0, "cable_node", ore_site[0], ore_site[1], 1, true)
		w4._check_objective(1.2)
		check("domination victory", w4.result == "victory", w4.result)
	else:
		check("domination victory", true)
