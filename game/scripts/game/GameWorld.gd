class_name GameWorld
extends Node

const PlayerStateS = preload("res://scripts/game/PlayerState.gd")
const BuildingStateS = preload("res://scripts/game/BuildingState.gd")
const ProjectileStateS = preload("res://scripts/game/ProjectileState.gd")
const HexMapS = preload("res://scripts/game/HexMap.gd")
const AIControllerS = preload("res://scripts/ai/AIController.gd")

var map: HexMap = null
var map_id: String = ""
var mode: String = "skirmish"
var players: Array = []
var buildings: Array = []
var grid: Dictionary = {}
var projectiles: Array = []
var ai_controllers: Array = []
var objective: Dictionary = {}
var elapsed: float = 0.0
var running: bool = false
var result: String = ""
var domination_holder: int = -1
var domination_time: float = 0.0
var domination_need: float = 1.0
var match_config: Dictionary = {}
var tick_timer: float = 0.0
var fog_timer: float = 0.0
var last_message: String = ""

func setup(config: Dictionary) -> void:
	match_config = config.duplicate(true)
	mode = str(config.get("mode", "skirmish"))
	map_id = str(config.get("map_id", "cradle_basin"))
	var def: Dictionary = ContentDB.map_def(map_id)
	if def.is_empty():
		def = ContentDB.map_def(ContentDB.map_ids()[0])
		map_id = str(def["id"])
	map = HexMapS.new()
	map.initialize(def)
	objective = (config.get("objective", def.get("objective", {})) as Dictionary).duplicate(true)
	domination_need = maxf(1.0, float(objective.get("target", 45)))
	players = []
	buildings = []
	grid = {}
	projectiles = []
	ai_controllers = []
	elapsed = 0.0
	running = true
	result = ""
	domination_time = 0.0
	var starts: Array = def.get("starts", [])
	var player_defs: Array = config.get("players", [
		{"human": true, "name": "Command"},
		{"human": false, "personality": "bastion", "difficulty": "veteran"}
	])
	for i in range(player_defs.size()):
		var pd: Dictionary = player_defs[i]
		var p: PlayerState = PlayerStateS.new()
		p.index = i
		p.is_human = bool(pd.get("human", i == 0))
		p.display_name = str(pd.get("name", "Player " + str(i + 1)))
		p.personality_id = str(pd.get("personality", "bastion"))
		p.difficulty_id = str(pd.get("difficulty", "veteran"))
		if not p.is_human:
			var diff: Dictionary = ContentDB.difficulties.get(p.difficulty_id, {})
			p.accuracy_mod = float(diff.get("accuracy_modifier", 1.0))
			p.aggression_mod = float(diff.get("aggression_modifier", 1.0))
			p.economy_efficiency = float(diff.get("economy_efficiency", 1.0))
		var start_q: int = 2
		var start_r: int = h_for_player(i)
		if i < starts.size():
			start_q = int(starts[i].get("q", start_q))
			start_r = int(starts[i].get("r", start_r))
		players.append(p)
		var hq_data: Dictionary = ContentDB.building("hq")
		add_building(i, "hq", start_q, start_r, 1, true)
		for b in get_player_buildings(i):
			map.reveal(b.q, b.r, int(b.prop("vision", 5)))
	for i in range(players.size()):
		var p: PlayerState = players[i]
		if not p.is_human:
			var ai = AIControllerS.new()
			ai.initialize(self, i, p.personality_id, p.difficulty_id)
			ai_controllers.append(ai)
	_events_ready()

func h_for_player(i: int) -> int:
	if map == null:
		return 5
	return clampi(map.h / 2 + (i % 2), 0, map.h - 1)

func _events_ready() -> void:
	pass

func _process(delta: float) -> void:
	if not running or map == null:
		return
	elapsed += delta
	delta = minf(delta, 0.1)
	for b in buildings:
		b.cooldown = maxf(0.0, b.cooldown - delta)
		b.disabled = maxf(0.0, b.disabled - delta)
		if b.burn > 0.0:
			b.burn = maxf(0.0, b.burn - delta)
			_damage(b, 5.0 * delta, true, 0.0, -1)
	for p in players:
		p.jam_time = maxf(0.0, p.jam_time - delta)
	tick_timer += delta
	if tick_timer >= 0.25:
		_production_tick(tick_timer)
		tick_timer = 0.0
	for ai in ai_controllers:
		ai.update(delta)
	_update_projectiles(delta)
	fog_timer += delta
	if fog_timer >= 0.35:
		_update_fog()
		fog_timer = 0.0
	_check_objective(delta)

func _production_tick(dt: float) -> void:
	for owner in range(players.size()):
		var p: PlayerState = players[owner]
		if not p.alive:
			continue
		var connected: Array = []
		for b in get_player_buildings(owner):
			if b.connected and b.disabled <= 0.0:
				connected.append(b)
		var flux_prod: float = 0.0
		var ore_prod: float = 0.0
		var draw: float = 0.0
		for b in connected:
			flux_prod += b.production_flux()
			draw += float(b.prop("energy", 0))
			var bonus: float = 1.0
			if map.is_ore(b.q, b.r) and (b.id == "regolith_harvester" or b.id == "helium_pump"):
				bonus = 2.0
			ore_prod += b.production_ore() * bonus
			if b.id == "solar_array" and map.environment == "frozen_moon":
				flux_prod -= b.production_flux() * 0.35
		var efficiency: float = p.economy_efficiency
		if flux_prod - draw < 0.0 and p.flux <= 0.0:
			efficiency *= 0.45
		p.add_flux((flux_prod - draw) * efficiency * dt)
		p.add_ore(ore_prod * efficiency * dt)
		for b in connected:
			if b.max_shield > 0.0:
				b.shield = mini(b.max_shield, b.shield + 9.0 * dt)
			if b.id == "repair_bay":
				for other in buildings:
					if other.owner == owner and CC.distance(b.q, b.r, other.q, other.r) <= 2 and other.health < other.max_health:
						other.health = mini(other.max_health, other.health + float(b.prop("repair_rate", 5)) * dt)
			if b.id == "research_lab":
				p.research += float(b.prop("research_rate", 1)) * dt
		Events.resources_changed.emit(owner)

func recompute_network(owner: int) -> void:
	for b in get_player_buildings(owner):
		b.connected = false
	var queue: Array = []
	for b in get_player_buildings(owner):
		if b.id == "hq":
			b.connected = true
			queue.append(b)
	var idx: int = 0
	while idx < queue.size():
		var current: BuildingState = queue[idx]
		idx += 1
		var reach: int = int(current.prop("link_range", 4))
		for other in get_player_buildings(owner):
			if other.connected:
				continue
			if CC.distance(current.q, current.r, other.q, other.r) <= reach:
				other.connected = true
				queue.append(other)
	Events.network_changed.emit(owner)

func in_network_range(owner: int, q: int, r: int) -> bool:
	for b in get_player_buildings(owner):
		if b.connected and b.disabled <= 0.0:
			if CC.distance(b.q, b.r, q, r) <= int(b.prop("build_range", 4)):
				return true
	return false

func can_build_at(owner: int, building_id: String, q: int, r: int) -> Dictionary:
	var data: Dictionary = ContentDB.building(building_id)
	if data.is_empty():
		return {"ok": false, "reason": "Unknown structure"}
	if not map.buildable(q, r):
		return {"ok": false, "reason": "Blocked terrain"}
	if grid.has(str(q) + "," + str(r)):
		return {"ok": false, "reason": "Tile occupied"}
	if not in_network_range(owner, q, r):
		return {"ok": false, "reason": "Outside network range"}
	var p: PlayerState = players[owner]
	if not p.can_afford(float(data.get("cost_ore", 0)), float(data.get("cost_flux", 0))):
		return {"ok": false, "reason": "Insufficient resources"}
	return {"ok": true, "reason": ""}

func launch_pod(owner: int, building_id: String, q: int, r: int) -> Dictionary:
	var check: Dictionary = can_build_at(owner, building_id, q, r)
	if not bool(check["ok"]):
		return check
	var data: Dictionary = ContentDB.building(building_id)
	var p: PlayerState = players[owner]
	p.spend(float(data.get("cost_ore", 0)), float(data.get("cost_flux", 0)))
	var origin: BuildingState = nearest_connected(owner, q, r)
	var pr: ProjectileState = ProjectileStateS.new()
	pr.kind = "pod"
	pr.owner = owner
	pr.from_q = origin.q if origin != null else q
	pr.from_r = origin.r if origin != null else r
	pr.to_q = q
	pr.to_r = r
	pr.start_pos = CC.hex_to_pixel(pr.from_q, pr.from_r)
	pr.end_pos = CC.hex_to_pixel(q, r)
	pr.pos = pr.start_pos
	pr.duration = 0.45 + 0.12 * float(CC.distance(pr.from_q, pr.from_r, q, r))
	if has_jump_gate(owner):
		pr.duration *= 0.5
	pr.arc_height = 70.0 + 12.0 * float(CC.distance(pr.from_q, pr.from_r, q, r))
	pr.building_id = building_id
	pr.color = p.color
	projectiles.append(pr)
	Events.projectile_launched.emit(pr)
	return {"ok": true, "reason": ""}

func has_jump_gate(owner: int) -> bool:
	for b in get_player_buildings(owner):
		if b.id == "jump_gate" and b.connected and b.disabled <= 0.0:
			return true
	return false

func nearest_connected(owner: int, q: int, r: int) -> BuildingState:
	var best: BuildingState = null
	var best_d: int = 9999
	for b in get_player_buildings(owner):
		if not b.connected:
			continue
		var d: int = CC.distance(b.q, b.r, q, r)
		if d < best_d:
			best_d = d
			best = b
	return best

func add_building(owner: int, building_id: String, q: int, r: int, level: int = 1, free: bool = false) -> BuildingState:
	if grid.has(str(q) + "," + str(r)):
		return null
	var data: Dictionary = ContentDB.building(building_id)
	if data.is_empty():
		return null
	var b: BuildingState = BuildingStateS.new()
	b.initialize(building_id, owner, q, r, data, level)
	buildings.append(b)
	grid[b.key()] = b
	if not free:
		players[owner].buildings_built += 1
	recompute_network(owner)
	for i in range(players.size()):
		if players[i].is_human:
			map.reveal(q, r, int(b.prop("vision", 3)))
	Events.building_added.emit(b)
	return b

func can_fire(b: BuildingState, weapon_id: String, tq: int, tr: int) -> Dictionary:
	if b == null or not b.connected or b.disabled > 0.0 or b.cooldown > 0.0:
		return {"ok": false, "reason": "System offline"}
	var w: Dictionary = ContentDB.weapon(weapon_id)
	if w.is_empty():
		return {"ok": false, "reason": "Unknown weapon"}
	var arsenal: Array = b.prop("weapons", [])
	if not arsenal.has(weapon_id):
		return {"ok": false, "reason": "Weapon unavailable"}
	var d: int = CC.distance(b.q, b.r, tq, tr)
	if d < int(w.get("range_min", 1)) or d > int(w.get("range_max", 5)):
		return {"ok": false, "reason": "Out of range"}
	var p: PlayerState = players[b.owner]
	if not p.can_afford(float(w.get("cost_ore", 0)), float(w.get("cost_flux", 0))):
		return {"ok": false, "reason": "Insufficient flux"}
	return {"ok": true, "reason": ""}

func fire(owner: int, weapon_id: String, from: BuildingState, tq: int, tr: int) -> Dictionary:
	if from == null or from.owner != owner:
		return {"ok": false, "reason": "Invalid launcher"}
	var check: Dictionary = can_fire(from, weapon_id, tq, tr)
	if not bool(check["ok"]):
		return check
	var w: Dictionary = ContentDB.weapon(weapon_id)
	var p: PlayerState = players[owner]
	p.spend(float(w.get("cost_ore", 0)), float(w.get("cost_flux", 0)))
	p.shots_fired += 1
	var pr: ProjectileState = ProjectileStateS.new()
	pr.kind = "weapon"
	pr.owner = owner
	pr.from_q = from.q
	pr.from_r = from.r
	pr.to_q = tq
	pr.to_r = tr
	pr.start_pos = CC.hex_to_pixel(from.q, from.r)
	pr.end_pos = CC.hex_to_pixel(tq, tr)
	pr.pos = pr.start_pos
	pr.duration = maxf(0.12, float(w.get("travel", 0.5)) * (0.6 + 0.06 * float(CC.distance(from.q, from.r, tq, tr))))
	pr.arc_height = 40.0 + 22.0 * float(CC.distance(from.q, from.r, tq, tr)) if str(w.get("category", "")) in ["artillery", "guided", "aoe", "strategic"] else 8.0
	pr.weapon_id = weapon_id
	pr.damage = float(w.get("damage", 0)) * from.damage_mult()
	pr.aoe = float(w.get("aoe", 0))
	pr.color = Color(str(w.get("color", "#ffffff")))
	pr.special = str(w.get("special", ""))
	pr.accuracy = float(w.get("accuracy", 1.0))
	pr.damage_mult = from.damage_mult()
	pr.target_key = str(tq) + "," + str(tr)
	from.cooldown = float(w.get("cooldown", 1.0)) * (1.0 - 0.1 * float(from.level - 1))
	from.last_fire = elapsed
	projectiles.append(pr)
	Events.projectile_launched.emit(pr)
	if p.is_human:
		AudioManager.play_sfx("missile" if str(w.get("category", "")) in ["guided", "strategic"] else "laser", 0.7)
	return {"ok": true, "reason": ""}

func _update_projectiles(delta: float) -> void:
	var to_remove: Array = []
	for pr in projectiles:
		if pr.dead:
			to_remove.append(pr)
			continue
		pr.update_position(delta)
		if pr.kind == "weapon" and not pr.intercepted:
			_try_intercept(pr)
		if pr.t >= 1.0:
			_impact(pr)
			pr.dead = true
			to_remove.append(pr)
	for pr in to_remove:
		projectiles.erase(pr)

func _try_intercept(pr: ProjectileState) -> void:
	var hx: Vector2i = CC.pixel_to_hex(pr.pos)
	for b in buildings:
		var w: Dictionary = ContentDB.weapon("flak_burst")
		if not b.connected or b.disabled > 0.0 or b.cooldown > 0.0:
			continue
		if b.owner == pr.owner:
			continue
		var arsenal: Array = b.prop("weapons", [])
		if not arsenal.has("flak_burst"):
			continue
		if CC.distance(b.q, b.r, hx.x, hx.y) > int(w.get("range_max", 6)):
			continue
		b.cooldown = 0.8
		var chance: float = 0.42 * float(w.get("accuracy", 0.8)) * players[b.owner].accuracy_mod
		if randf() < chance:
			pr.intercepted = true
			pr.dead = true
			Events.projectile_intercepted.emit(pr)
			Events.explosion.emit(hx.x, hx.y, 0, Color(1.0, 0.7, 0.3))
			AudioManager.play_sfx("shield", 0.5)
			return

func _impact(pr: ProjectileState) -> void:
	if pr.kind == "pod":
		add_building(pr.owner, pr.building_id, pr.to_q, pr.to_r, 1, false)
		Events.explosion.emit(pr.to_q, pr.to_r, 1, players[pr.owner].color)
		AudioManager.play_sfx("build", 0.8)
		return
	var w: Dictionary = ContentDB.weapon(pr.weapon_id)
	var owner_p: PlayerState = players[pr.owner]
	var accuracy: float = pr.accuracy * owner_p.accuracy_mod
	if owner_p.jam_time > 0.0:
		accuracy *= 0.6
	var tq: int = pr.to_q
	var tr: int = pr.to_r
	if randf() > accuracy:
		var dirs: Array = CC.neighbors(tq, tr)
		var d: Array = dirs[randi() % dirs.size()]
		tq = int(d[0])
		tr = int(d[1])
	var radius: int = int(roundf(pr.aoe))
	var special: String = pr.special
	if special == "cluster":
		for i in range(3):
			var nb: Array = CC.neighbors(pr.to_q, pr.to_r)
			var pick: Array = nb[randi() % nb.size()]
			_hit_area(int(pick[0]), int(pick[1]), 1, pr.damage * 0.5, pr, w)
		radius = 1
	_hit_area(tq, tr, radius, pr.damage, pr, w)
	if special == "emp" or special == "ion":
		for b in buildings:
			if b.owner != pr.owner and CC.distance(tq, tr, b.q, b.r) <= maxi(1, radius):
				b.disabled = maxf(b.disabled, float(w.get("emp", 2.0)))
	if special == "jam":
		var victim_owner: int = building_owner_at(tq, tr)
		if victim_owner >= 0 and victim_owner != pr.owner:
			players[victim_owner].jam_time = maxf(players[victim_owner].jam_time, 6.0)
	if special == "scan":
		map.reveal(tq, tr, 6)
		Events.fog_changed.emit()
	Events.explosion.emit(tq, tr, radius, pr.color)
	AudioManager.play_sfx("explosion", clampf(0.5 + float(pr.damage) / 250.0, 0.5, 1.0))

func building_owner_at(q: int, r: int) -> int:
	var b: BuildingState = grid.get(str(q) + "," + str(r))
	if b == null:
		return -1
	return b.owner

func _hit_area(q: int, r: int, radius: int, amount: float, pr: ProjectileState, w: Dictionary) -> void:
	var shield_mult: float = float(w.get("shield_damage", 0.2))
	var pierce: bool = pr.special == "pierce"
	for b in buildings:
		var d: int = CC.distance(q, r, b.q, b.r)
		if d > radius:
			continue
		var falloff: float = 1.0 - 0.22 * float(d)
		_damage(b, amount * falloff, pierce, shield_mult, pr.owner)
		if pr.special == "burn" and b.owner != pr.owner:
			b.burn = maxf(b.burn, 5.0)

func _damage(b: BuildingState, amount: float, ignore_shield: bool, shield_mult: float, source: int) -> void:
	if amount <= 0.0 or b == null:
		return
	if not ignore_shield and b.shield > 0.0 and shield_mult > 0.0:
		var shield_damage: float = amount * shield_mult
		var absorbed: float = mini(b.shield, shield_damage)
		b.shield -= absorbed
		amount -= absorbed / maxf(0.01, shield_mult)
	if amount > 0.0:
		b.health -= amount
	if b.health <= 0.0:
		_destroy(b, source)

func _destroy(b: BuildingState, source: int) -> void:
	if not buildings.has(b):
		return
	buildings.erase(b)
	grid.erase(b.key())
	if source >= 0 and source < players.size() and b.owner != source:
		players[source].kills += 1
	Events.building_destroyed.emit(b)
	Events.explosion.emit(b.q, b.r, 1, Color(1.0, 0.55, 0.2))
	AudioManager.play_sfx("explosion", 1.0)
	recompute_network(b.owner)
	if b.id == "hq":
		players[b.owner].alive = false

func _update_fog() -> void:
	map.clear_visibility()
	for b in buildings:
		if players[b.owner].is_human:
			map.reveal(b.q, b.r, int(b.prop("vision", 3)))
	Events.fog_changed.emit()

func _check_objective(delta: float) -> void:
	if not running:
		return
	if not players[0].alive:
		_end("defeat")
		return
	var kind: String = str(objective.get("type", "annihilation"))
	if kind == "sandbox":
		return
	if kind == "survival":
		if elapsed >= float(objective.get("value", 300)):
			_end("victory")
		return
	if kind == "domination":
		var need: int = maxi(1, int(objective.get("value", 8)))
		var held: int = 0
		for r in range(map.h):
			for q in range(map.w):
				if map.is_ore(q, r):
					var b: BuildingState = grid.get(str(q) + "," + str(r))
					if b != null and b.owner == 0:
						held += 1
					else:
						var found: bool = false
						for d in CC.neighbors(q, r):
							var nb: BuildingState = grid.get(str(d[0]) + "," + str(d[1]))
							if nb != null and nb.owner == 0:
								found = true
								break
						if found:
							held += 1
		if held >= need:
			domination_time += delta
			domination_holder = 0
			if domination_time >= domination_need:
				_end("victory")
		else:
			domination_time = maxf(0.0, domination_time - 0.2)
		return
	var enemies_alive: bool = false
	for i in range(1, players.size()):
		if players[i].alive:
			enemies_alive = true
	if not enemies_alive:
		_end("victory")

func _end(outcome: String) -> void:
	if not running:
		return
	running = false
	result = outcome
	AudioManager.play_music("victory" if outcome == "victory" else "defeat")
	Events.game_over.emit(outcome)

func force_end(outcome: String) -> void:
	_end(outcome)

func get_player_buildings(owner: int) -> Array:
	var out: Array = []
	for b in buildings:
		if b.owner == owner:
			out.append(b)
	return out

func building_at(q: int, r: int) -> BuildingState:
	return grid.get(str(q) + "," + str(r))

func count_buildings(owner: int, building_id: String) -> int:
	var n: int = 0
	for b in buildings:
		if b.owner == owner and b.id == building_id:
			n += 1
	return n

func available_weapons(b: BuildingState) -> Array:
	if b == null:
		return []
	return b.prop("weapons", [])

func can_upgrade(b: BuildingState) -> Dictionary:
	if b == null:
		return {"ok": false, "reason": "No selection"}
	if b.level >= int(b.prop("max_level", 3)):
		return {"ok": false, "reason": "Max level"}
	var p: PlayerState = players[b.owner]
	if not p.can_afford(b.upgrade_ore(), b.upgrade_flux()):
		return {"ok": false, "reason": "Insufficient resources"}
	return {"ok": true, "reason": ""}

func upgrade(b: BuildingState) -> Dictionary:
	var check: Dictionary = can_upgrade(b)
	if not bool(check["ok"]):
		return check
	var p: PlayerState = players[b.owner]
	p.spend(b.upgrade_ore(), b.upgrade_flux())
	b.level += 1
	var ratio: float = float(b.health) / float(b.max_health)
	b.max_health = b.health_for_level(b.level)
	b.health = b.max_health * ratio
	b.max_shield = float(b.prop("shield_hp", 0)) * (1.0 + 0.3 * float(b.level - 1))
	b.shield = b.max_shield
	recompute_network(b.owner)
	Events.building_added.emit(b)
	return {"ok": true, "reason": ""}

func sell_building(b: BuildingState) -> Dictionary:
	if b == null or b.id == "hq":
		return {"ok": false, "reason": "Cannot remove"}
	var data: Dictionary = b.data
	players[b.owner].refund(float(data.get("cost_ore", 0)) * 0.5, float(data.get("cost_flux", 0)) * 0.5)
	buildings.erase(b)
	grid.erase(b.key())
	recompute_network(b.owner)
	Events.building_destroyed.emit(b)
	return {"ok": true, "reason": ""}

func status_line(owner: int) -> String:
	var p: PlayerState = players[owner]
	var powered: int = 0
	for b in get_player_buildings(owner):
		if b.connected:
			powered += 1
	return "FLUX %s   ORE %s   LINKED %d   RESEARCH %s" % [CC.format_number(p.flux), CC.format_number(p.ore), powered, CC.format_number(p.research)]

func get_match_stats() -> Dictionary:
	var p: PlayerState = players[0]
	return {
		"buildings_built": p.buildings_built,
		"enemies_destroyed": p.kills,
		"shots_fired": p.shots_fired,
		"ore_mined": p.ore_mined,
		"best_survival": elapsed
	}

func serialize() -> Dictionary:
	var pdata: Array = []
	for p in players:
		pdata.append({
			"index": p.index, "name": p.display_name, "human": p.is_human,
			"personality": p.personality_id, "difficulty": p.difficulty_id,
			"flux": p.flux, "ore": p.ore, "research": p.research,
			"alive": p.alive, "kills": p.kills, "built": p.buildings_built,
			"shots": p.shots_fired, "mined": p.ore_mined
		})
	var bdata: Array = []
	for b in buildings:
		bdata.append({"id": b.id, "owner": b.owner, "q": b.q, "r": b.r,
			"level": b.level, "health": b.health, "shield": b.shield})
	return {
		"version": 1, "map_id": map_id, "mode": mode, "config": match_config,
		"elapsed": elapsed, "objective": objective, "players": pdata,
		"buildings": bdata, "domination_time": domination_time, "result": result
	}

func restore(data: Dictionary) -> void:
	setup(data.get("config", {}))
	elapsed = float(data.get("elapsed", 0.0))
	domination_time = float(data.get("domination_time", 0.0))
	grid.clear()
	buildings.clear()
	for bd in data.get("buildings", []):
		add_building(int(bd.get("owner", 0)), str(bd.get("id", "hq")),
			int(bd.get("q", 0)), int(bd.get("r", 0)), int(bd.get("level", 1)), true)
		var b: BuildingState = building_at(int(bd.get("q", 0)), int(bd.get("r", 0)))
		if b != null:
			b.health = float(bd.get("health", b.max_health))
			b.shield = float(bd.get("shield", 0.0))
	for pd in data.get("players", []):
		var idx: int = int(pd.get("index", -1))
		if idx < 0 or idx >= players.size():
			continue
		var p: PlayerState = players[idx]
		p.flux = float(pd.get("flux", p.flux))
		p.ore = float(pd.get("ore", p.ore))
		p.research = float(pd.get("research", 0.0))
		p.alive = bool(pd.get("alive", true))
		p.kills = int(pd.get("kills", 0))
		p.buildings_built = int(pd.get("built", 0))
		p.shots_fired = int(pd.get("shots", 0))
		p.ore_mined = float(pd.get("mined", 0.0))
	for owner in range(players.size()):
		recompute_network(owner)
	_update_fog()
	running = result.is_empty()
