extends Node

var buildings: Dictionary = {}
var weapons: Dictionary = {}
var maps: Dictionary = {}
var campaign: Array = []
var personalities: Dictionary = {}
var difficulties: Dictionary = {}

func _ready() -> void:
	buildings = _load_index("res://data/buildings.json", "buildings")
	weapons = _load_index("res://data/weapons.json", "weapons")
	personalities = _load_index("res://data/ai_personalities.json", "personalities")
	difficulties = _load_index("res://data/difficulties.json", "difficulties")
	var camp: Dictionary = _load_json("res://data/campaign.json")
	if camp.has("levels"):
		campaign = camp["levels"]
	_load_maps()

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("ContentDB: missing " + path)
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("ContentDB: cannot open " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	push_error("ContentDB: invalid JSON " + path)
	return {}

func _load_index(path: String, key: String) -> Dictionary:
	var data: Dictionary = _load_json(path)
	var out: Dictionary = {}
	if not data.has(key):
		return out
	for item in data[key]:
		if item is Dictionary and item.has("id"):
			out[item["id"]] = item
	return out

func _load_maps() -> void:
	var dir: DirAccess = DirAccess.open("res://maps")
	if dir == null:
		push_error("ContentDB: missing maps directory")
		return
	for filename in dir.get_files():
		if not filename.ends_with(".json"):
			continue
		var data: Dictionary = _load_json("res://maps/" + filename)
		if data.has("id"):
			maps[data["id"]] = data

func building(id: String) -> Dictionary:
	return buildings.get(id, {})

func weapon(id: String) -> Dictionary:
	return weapons.get(id, {})

func map_def(id: String) -> Dictionary:
	return maps.get(id, {})

func map_ids() -> Array:
	var ids: Array = maps.keys()
	ids.sort()
	return ids

func building_ids() -> Array:
	var ids: Array = buildings.keys()
	ids.sort()
	return ids

func weapon_ids() -> Array:
	var ids: Array = weapons.keys()
	ids.sort()
	return ids
