extends Node2D

const GameWorldS = preload("res://scripts/game/GameWorld.gd")
const MapViewS = preload("res://scripts/game/MapView.gd")
const HudS = preload("res://scripts/ui/HUD.gd")
const MainMenuS = preload("res://scripts/ui/MainMenu.gd")
const CampaignS = preload("res://scripts/ui/CampaignScreen.gd")
const SetupS = preload("res://scripts/ui/SetupScreen.gd")
const PauseS = preload("res://scripts/ui/PauseMenu.gd")
const SettingsS = preload("res://scripts/ui/SettingsScreen.gd")
const SaveLoadS = preload("res://scripts/ui/SaveLoadScreen.gd")
const ResultS = preload("res://scripts/ui/ResultScreen.gd")
const TutorialS = preload("res://scripts/ui/TutorialOverlay.gd")
const StatsS = preload("res://scripts/ui/StatsScreen.gd")

var ui_layer: CanvasLayer = null
var view = null
var world = null
var hud = null
var screen: Control = null
var overlay: Control = null
var current_config: Dictionary = {}
var current_level: int = -1
var paused: bool = false

func _ready() -> void:
	AudioManager.play_music("menu_theme")
	view = MapViewS.new()
	add_child(view)
	view.visible = false
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	show_menu()

func _clear_screen() -> void:
	if screen != null and is_instance_valid(screen):
		screen.queue_free()
	screen = null
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null

func show_menu() -> void:
	_clear_screen()
	if hud != null and is_instance_valid(hud):
		hud.queue_free()
	hud = null
	if world != null and is_instance_valid(world):
		world.set_process(false)
		if Events.game_over.is_connected(_on_game_over):
			Events.game_over.disconnect(_on_game_over)
		world.queue_free()
	world = null
	view.world = null
	view.visible = false
	paused = false
	AudioManager.play_music("menu_theme")
	var m: Control = MainMenuS.new()
	screen = m
	ui_layer.add_child(m)
	m.start_campaign.connect(show_campaign)
	m.start_setup.connect(show_setup)
	m.continue_campaign.connect(_continue_campaign)
	m.load_game.connect(func(): show_save_load(true))
	m.open_settings.connect(func(): show_settings(false))
	m.open_stats.connect(show_stats)
	m.quit_game.connect(_quit)

func show_campaign() -> void:
	_clear_screen()
	var c: Control = CampaignS.new()
	screen = c
	ui_layer.add_child(c)
	c.back.connect(show_menu)
	c.level_selected.connect(start_campaign_level)

func show_stats() -> void:
	var prev: Control = screen
	overlay = StatsS.new()
	ui_layer.add_child(overlay)
	overlay.back.connect(func():
		overlay.queue_free()
		overlay = null
		if prev == screen and screen != null:
			screen.show())

func show_setup(mode: String) -> void:
	_clear_screen()
	var s: Control = SetupS.new()
	s.initialize(mode)
	screen = s
	ui_layer.add_child(s)
	s.back.connect(show_menu)
	s.match_started.connect(start_match)

func show_settings(from_game: bool) -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	var s: Control = SettingsS.new()
	overlay = s
	ui_layer.add_child(s)
	s.back.connect(func():
		s.queue_free()
		overlay = null
		if from_game and paused:
			_show_pause())

func show_save_load(is_load: bool) -> void:
	var s: Control = SaveLoadS.new()
	s.initialize(is_load)
	screen = s
	ui_layer.add_child(s)
	s.back.connect(func():
		if world != null and is_instance_valid(world):
			_resume_game()
		else:
			show_menu())
	s.slot_chosen.connect(_slot_chosen)

func _slot_chosen(slot: int, is_load: bool) -> void:
	if is_load:
		var data: Dictionary = SaveSystem.load_slot(slot)
		if data.is_empty():
			return
		_start_from_save(data)
	else:
		if world != null and is_instance_valid(world):
			SaveSystem.save_slot(slot, world)
			if hud != null:
				hud.message("Mission saved to slot " + str(slot))
		_clear_screen()
		_resume_game()

func _continue_campaign() -> void:
	var idx: int = clampi(Progression.campaign_progress, 0, ContentDB.campaign.size() - 1)
	start_campaign_level(idx)

func _campaign_config(level_index: int) -> Dictionary:
	var level: Dictionary = ContentDB.campaign[level_index]
	var players: Array = [{"human": true, "name": "Command"}]
	for e in level.get("enemies", []):
		players.append({
			"human": false,
			"name": str(e.get("personality", "Rival")),
			"personality": str(e.get("personality", "bastion")),
			"difficulty": str(e.get("difficulty", "veteran"))
		})
	var def: Dictionary = ContentDB.map_def(str(level.get("map", "")))
	var objective: Dictionary = def.get("objective", {}).duplicate(true)
	var goals: Array = level.get("objectives", [])
	if not goals.is_empty():
		var goal: Dictionary = goals[0]
		var t: String = str(goal.get("type", "destroy_hq"))
		objective["type"] = "annihilation" if t == "destroy_hq" else t
		objective["value"] = int(goal.get("target", objective.get("value", 1)))
	return {
		"mode": "campaign", "map_id": str(level.get("map", "")),
		"players": players, "objective": objective,
		"campaign_level": level_index, "resources": "standard"
	}

func start_campaign_level(index: int) -> void:
	if index < 0 or index >= ContentDB.campaign.size():
		return
	current_level = index
	start_match(_campaign_config(index))

func start_match(config: Dictionary) -> void:
	_clear_screen()
	if world != null and is_instance_valid(world):
		world.set_process(false)
		world.queue_free()
	if Events.game_over.is_connected(_on_game_over):
		Events.game_over.disconnect(_on_game_over)
	current_config = config.duplicate(true)
	current_level = int(config.get("campaign_level", -1))
	world = GameWorldS.new()
	add_child(world)
	world.setup(current_config)
	_apply_starting_resources(current_config)
	view.world = world
	view.visible = true
	view.bind(world)
	hud = HudS.new()
	ui_layer.add_child(hud)
	hud.sandbox = current_config.get("mode") == "sandbox"
	hud.bind(world, view, hud.sandbox)
	hud.build_requested.connect(_build_requested)
	hud.fire_requested.connect(_fire_requested)
	hud.select_requested.connect(func(b): hud.set_selection(b))
	hud.mode_cancelled.connect(func(): pass)
	hud.pause_requested.connect(_pause_game)
	hud.upgrade_requested.connect(func(b): _notify(world.upgrade(b)))
	hud.sell_requested.connect(func(b): _notify(world.sell_building(b)))
	hud.focus_requested.connect(func(q, r): view.focus_on(q, r))
	view.tile_tapped.connect(_tile_tapped)
	Events.game_over.connect(_on_game_over)
	AudioManager.play_music("battle_theme")
	var steps: Array = []
	if bool(config.get("tutorial", false)):
		steps = ["Tap a hex near your Command Core, then choose a structure from the bottom menu.",
			"Deploy a Regolith Harvester on a gold ore tile for steady income.",
			"Power your network with a Solar Array, then extend it with Cable Nodes.",
			"Select a turret, choose a weapon, and tap a target in range.",
			"Destroy the rival Command Core to win. Your network must stay connected."]
	elif current_level >= 0:
		steps = ContentDB.campaign[current_level].get("tutorial_steps", [])
	if not steps.is_empty():
		var t: Control = TutorialS.new()
		t.initialize(steps)
		overlay = t
		ui_layer.add_child(t)
		t.closed.connect(func():
			t.queue_free()
			overlay = null)

func _apply_starting_resources(config: Dictionary) -> void:
	var kind: String = str(config.get("resources", "standard"))
	var mult: float = 1.0
	if kind == "rich":
		mult = 2.0
	elif kind == "lean":
		mult = 0.65
	if mult == 1.0:
		return
	for p in world.players:
		p.flux *= mult
		p.ore *= mult

func _notify(res: Dictionary) -> void:
	if hud != null:
		hud.message(str(res.get("reason", "")) if not bool(res.get("ok", false)) else "Order executed", not bool(res.get("ok", false)))

func _tile_tapped(q: int, r: int) -> void:
	if paused or hud == null:
		return
	hud.on_tile(q, r)

func _build_requested(id: String, q: int, r: int) -> void:
	if world == null or not world.running:
		return
	var res: Dictionary = world.launch_pod(0, id, q, r)
	if bool(res["ok"]):
		hud.message("Pod launched: " + str(ContentDB.building(id).get("name", id)))
		AudioManager.play_sfx("launch")
		hud.cancel_mode()
	else:
		hud.message(str(res["reason"]), true)

func _fire_requested(weapon_id: String, launcher, q: int, r: int) -> void:
	if world == null or not world.running:
		return
	var res: Dictionary = world.fire(0, weapon_id, launcher, q, r)
	if bool(res["ok"]):
		hud.message("Firing: " + str(ContentDB.weapon(weapon_id).get("name", weapon_id)))
		hud.cancel_mode()
	else:
		hud.message(str(res["reason"]), true)

func _pause_game() -> void:
	if world == null or paused:
		return
	paused = true
	world.set_process(false)
	_show_pause()

func _show_pause() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	var p: Control = PauseS.new()
	overlay = p
	ui_layer.add_child(p)
	p.resume.connect(_resume_game)
	p.save.connect(func(): show_save_load(false))
	p.load.connect(func(): show_save_load(true))
	p.settings.connect(func(): show_settings(true))
	p.quit.connect(show_menu)

func _resume_game() -> void:
	paused = false
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	if world != null and is_instance_valid(world):
		world.set_process(true)

func _start_from_save(data: Dictionary) -> void:
	_clear_screen()
	if hud != null and is_instance_valid(hud):
		hud.queue_free()
	if world != null and is_instance_valid(world):
		world.set_process(false)
		world.queue_free()
	if Events.game_over.is_connected(_on_game_over):
		Events.game_over.disconnect(_on_game_over)
	world = GameWorldS.new()
	add_child(world)
	world.restore(data)
	current_config = data.get("config", {})
	current_level = int(current_config.get("campaign_level", -1))
	view.world = world
	view.visible = true
	view.bind(world)
	hud = HudS.new()
	ui_layer.add_child(hud)
	hud.sandbox = current_config.get("mode") == "sandbox"
	hud.bind(world, view, hud.sandbox)
	_reconnect_hud()
	Events.game_over.connect(_on_game_over)
	AudioManager.play_music("battle_theme")
	_resume_game()

func _reconnect_hud() -> void:
	hud.build_requested.connect(_build_requested)
	hud.fire_requested.connect(_fire_requested)
	hud.select_requested.connect(func(b): hud.set_selection(b))
	hud.pause_requested.connect(_pause_game)
	hud.upgrade_requested.connect(func(b): _notify(world.upgrade(b)))
	hud.sell_requested.connect(func(b): _notify(world.sell_building(b)))
	hud.focus_requested.connect(func(q, r): view.focus_on(q, r))

func _on_game_over(outcome: String) -> void:
	if world == null:
		return
	var won: bool = outcome == "victory"
	Progression.record_result(won, world.get_match_stats())
	var reward: Dictionary = {}
	if won and current_level >= 0 and current_level < ContentDB.campaign.size():
		var level: Dictionary = ContentDB.campaign[current_level]
		reward = level.get("reward", {}).duplicate(true)
		Progression.unlock(str(reward.get("unlock", "")))
		Progression.advance_campaign(current_level)
		Progression.stats["campaign_wins"] = int(Progression.stats.get("campaign_wins", 0)) + 1
		Progression.save_progress()
	var r: Control = ResultS.new()
	r.initialize(won, world.get_match_stats(), current_level, reward)
	overlay = r
	ui_layer.add_child(r)
	r.action.connect(_result_action)

func _result_action(name: String) -> void:
	match name:
		"replay":
			if current_level >= 0:
				start_campaign_level(current_level)
			else:
				start_match(current_config)
		"next":
			var next_idx: int = current_level + 1
			if next_idx < ContentDB.campaign.size():
				start_campaign_level(next_idx)
			else:
				show_menu()
		"menu":
			show_menu()

func _quit() -> void:
	get_tree().quit()
