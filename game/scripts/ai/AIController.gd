extends RefCounted

const PlayerStateS = preload("res://scripts/game/PlayerState.gd")

var world = null
var owner: int = 0
var personality_id: String = "bastion"
var difficulty_id: String = "veteran"
var personality: Dictionary = {}
var difficulty: Dictionary = {}
var weights: Dictionary = {}
var preferred_buildings: Array = []
var preferred_weapons: Array = []
var timer: float = 0.0
var interval: float = 2.0
var reaction_delay: float = 1.0
var risk_tolerance: float = 0.5
var last_action: String = ""

func initialize(p_world, p_owner: int, p_personality: String, p_difficulty: String) -> void:
	world = p_world
	owner = p_owner
	personality_id = p_personality
	difficulty_id = p_difficulty
	personality = ContentDB.personalities.get(p_personality, ContentDB.personalities.values()[0] if ContentDB.personalities.size() > 0 else {})
	difficulty = ContentDB.difficulties.get(p_difficulty, {})
	weights = personality.get("weights", {})
	preferred_buildings = personality.get("preferred_buildings", [])
	preferred_weapons = personality.get("preferred_weapons", [])
	reaction_delay = float(personality.get("reaction_delay", 1.0))
	risk_tolerance = float(personality.get("risk_tolerance", 0.5))
	interval = float(difficulty.get("decision_interval", 2.0)) + reaction_delay * 0.15
	timer = reaction_delay + randf() * interval

func update(delta: float) -> void:
	if world == null or not world.running:
		return
	if owner >= world.players.size() or not world.players[owner].alive:
		return
	timer -= delta
	if timer > 0.0:
		return
	timer = interval * randf_range(0.82, 1.18)
	_decide()

func _w(key: String) -> float:
	return maxf(0.05, float(weights.get(key, 0.5)))

func _decide() -> void:
	var p: PlayerState = world.players[owner]
	var own: Array = world.get_player_buildings(owner)
	if own.is_empty():
		return
	var enemies: Array = []
	for b in world.buildings:
		if b.owner != owner and world.players[b.owner].alive:
			enemies.append(b)
	var threats: Array = []
	for b in own:
		for e in enemies:
			if CC.distance(b.q, b.r, e.q, e.r) <= 7:
				threats.append(e)
				break
	var economy_score: float = _w("economy") * (2.2 if p.flux < 90.0 else 0.8)
	var expand_score: float = _w("expand") * (1.6 if p.ore > 80.0 else 0.5)
	var defense_score: float = _w("defense") * (2.0 if not threats.is_empty() else 0.5)
	var attack_score: float = _w("attack") * p.aggression_mod * (1.7 if not enemies.is_empty() else 0.1)
	var research_score: float = _w("research") * (0.9 if world.count_buildings(owner, "research_lab") < 1 and p.ore > 150.0 else 0.1)
	var scores: Array = [economy_score, expand_score, defense_score, attack_score, research_score]
	var total: float = 0.0
	for s in scores:
		total += s
	var roll: float = randf() * total
	var acc: float = 0.0
	var choice: int = 4
	for i in range(scores.size()):
		acc += scores[i]
		if roll <= acc:
			choice = i
			break
	var ok: bool = false
	match choice:
		0: ok = _build_economy()
		1: ok = _build_expansion()
		2: ok = _build_defense()
		3: ok = _attack(enemies)
		4: ok = _build_research()
	if not ok:
		_attack(enemies)
		if not _build_expansion():
			_build_economy()

func _tech_cap() -> int:
	var def: Dictionary = ContentDB.map_def(world.map_id)
	return clampi(int(def.get("difficulty", 2)) + 1, 1, 5)

func _allowed(id: String) -> bool:
	var data: Dictionary = ContentDB.building(id)
	return not data.is_empty() and int(data.get("unlock", 0)) <= _tech_cap()

func _pick_building(candidates: Array) -> String:
	for id in preferred_buildings:
		if candidates.has(id) and _allowed(id):
			return id
	var affordable: Array = []
	for id in candidates:
		if not _allowed(id):
			continue
		var data: Dictionary = ContentDB.building(id)
		var p: PlayerState = world.players[owner]
		if p.can_afford(float(data.get("cost_ore", 0)), float(data.get("cost_flux", 0)) + 12.0):
			affordable.append(id)
	if affordable.is_empty():
		return ""
	return affordable[randi() % affordable.size()]

func _best_site(target_q: int, target_r: int, prefer_ore: bool) -> Array:
	var candidates: Array = []
	var m = world.map
	for r in range(m.h):
		for q in range(m.w):
			if not m.buildable(q, r) or world.building_at(q, r) != null:
				continue
			if not world.in_network_range(owner, q, r):
				continue
			var score: float = float(CC.distance(q, r, target_q, target_r))
			if prefer_ore and m.is_ore(q, r):
				score -= 8.0
			candidates.append([q, r, score])
	if candidates.is_empty():
		return []
	candidates.sort_custom(func(a, b): return a[2] < b[2])
	var top: Array = candidates.slice(0, maxi(1, mini(5, candidates.size())))
	var pick: Array = top[randi() % top.size()]
	return [int(pick[0]), int(pick[1])]

func _nearest_enemy(enemies: Array) -> BuildingState:
	var own: Array = world.get_player_buildings(owner)
	if own.is_empty():
		return null
	var hq: BuildingState = null
	for b in own:
		if b.id == "hq":
			hq = b
			break
	var source: BuildingState = hq if hq != null else own[0]
	var best: BuildingState = null
	var best_d: int = 9999
	for e in enemies:
		var d: int = CC.distance(source.q, source.r, e.q, e.r)
		if d < best_d:
			best_d = d
			best = e
	return best

func _build_economy() -> bool:
	var p: PlayerState = world.players[owner]
	var candidate_ids: Array = ["solar_array", "helium_pump", "rtg_generator", "fusion_core"]
	var id: String = _pick_building(candidate_ids)
	if id.is_empty():
		return false
	var enemy: BuildingState = _nearest_enemy(_enemy_list())
	var tq: int = enemy.q if enemy != null else 2
	var tr: int = enemy.r if enemy != null else 2
	var site: Array = _best_site(tq, tr, id == "helium_pump")
	if site.is_empty():
		return false
	return bool(world.launch_pod(owner, id, site[0], site[1])["ok"])

func _build_expansion() -> bool:
	var ore_site: Array = _find_ore_frontier()
	if not ore_site.is_empty():
		var id: String = _pick_building(["helium_pump", "regolith_harvester"] if world.map.environment == "frozen_moon" else ["regolith_harvester", "helium_pump"])
		if id.is_empty():
			return false
		return bool(world.launch_pod(owner, id, ore_site[0], ore_site[1])["ok"])
	return _extend_network()

func _extend_network() -> bool:
	var ore: Array = _nearest_ore_tile()
	if ore.is_empty():
		return false
	var site: Array = _best_site(ore[0], ore[1], false)
	if site.is_empty():
		return false
	var id: String = _pick_building(["microwave_relay", "cable_node"])
	if id.is_empty():
		return false
	return bool(world.launch_pod(owner, id, site[0], site[1])["ok"])

func _nearest_ore_tile() -> Array:
	var m = world.map
	var best: Array = []
	var best_d: int = 9999
	var own: Array = world.get_player_buildings(owner)
	for r in range(m.h):
		for q in range(m.w):
			if not m.is_ore(q, r) or world.building_at(q, r) != null:
				continue
			for b in own:
				var d: int = CC.distance(b.q, b.r, q, r)
				if d < best_d:
					best_d = d
					best = [q, r]
	return best

func _find_ore_frontier() -> Array:
	var m = world.map
	var best: Array = []
	var best_score: float = -9999.0
	for r in range(m.h):
		for q in range(m.w):
			if not m.is_ore(q, r) or world.building_at(q, r) != null:
				continue
			if not world.in_network_range(owner, q, r):
				continue
			var score: float = 12.0 + randf() * 2.0
			for b in world.get_player_buildings(owner):
				if b.connected:
					score -= float(CC.distance(b.q, b.r, q, r)) * 0.1
			if score > best_score:
				best_score = score
				best = [q, r]
	return best

func _build_defense() -> bool:
	var ids: Array = ["pulse_turret", "point_defense", "shield_dome", "laser_battery"]
	var id: String = _pick_building(ids)
	if id.is_empty():
		return false
	var threats: Array = _enemy_list()
	var target: BuildingState = _nearest_enemy(threats)
	var tq: int = target.q if target != null else 2
	var tr: int = target.r if target != null else 2
	var site: Array = _best_site(tq, tr, false)
	if site.is_empty():
		return false
	return bool(world.launch_pod(owner, id, site[0], site[1])["ok"])

func _build_research() -> bool:
	var id: String = _pick_building(["research_lab", "command_relay", "radar_array"])
	if id.is_empty():
		return false
	var site: Array = _best_site(2, 2, false)
	if site.is_empty():
		return false
	return bool(world.launch_pod(owner, id, site[0], site[1])["ok"])

func _enemy_list() -> Array:
	var out: Array = []
	for b in world.buildings:
		if b.owner != owner and world.players[b.owner].alive:
			out.append(b)
	return out

func _attack(enemies: Array) -> bool:
	if enemies.is_empty():
		return false
	var own: Array = world.get_player_buildings(owner)
	var fired: bool = false
	for b in own:
		if b.cooldown > 0.0 or not b.connected or b.disabled > 0.0:
			continue
		var arsenal: Array = world.available_weapons(b)
		if arsenal.is_empty():
			continue
		var vid: String = ""
		for w in preferred_weapons:
			if arsenal.has(w):
				vid = w
				break
		if vid.is_empty():
			vid = arsenal[0]
		var wdata: Dictionary = ContentDB.weapon(vid)
		var max_range: int = int(wdata.get("range_max", 5))
		var target: BuildingState = null
		var best_score: float = -9999.0
		for e in enemies:
			var d: int = CC.distance(b.q, b.r, e.q, e.r)
			if d > max_range or d < int(wdata.get("range_min", 1)):
				continue
			var value: float = 20.0 if e.id == "hq" else 10.0
			value += (1.0 - float(e.health) / maxf(1.0, float(e.max_health))) * 4.0
			value -= float(d) * 0.3
			if e.shield > 0.0 and wdata.get("shield_damage", 0.2) < 0.3:
				value -= risk_tolerance * 6.0
			if value > best_score:
				best_score = value
				target = e
		if target != null:
			var res: Dictionary = world.fire(owner, vid, b, target.q, target.r)
			if bool(res["ok"]):
				fired = true
				break
	return fired

func decision_summary() -> String:
	return "personality=" + personality_id + " difficulty=" + difficulty_id + " last=" + last_action
