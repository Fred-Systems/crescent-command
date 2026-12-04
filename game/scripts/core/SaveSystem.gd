class_name SaveSystem
extends RefCounted

const DIR: String = "user://saves/"
const SLOTS: int = 3

static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)

static func path(slot: int) -> String:
	return DIR + "slot_" + str(slot) + ".json"

static func save_slot(slot: int, world) -> bool:
	if slot < 1 or slot > SLOTS or world == null:
		return false
	_ensure_dir()
	var data: Dictionary = world.serialize()
	data["saved_at"] = Time.get_datetime_string_from_system()
	data["version"] = 1
	var f: FileAccess = FileAccess.open(path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	return true

static func load_slot(slot: int) -> Dictionary:
	if slot < 1 or slot > SLOTS or not FileAccess.file_exists(path(slot)):
		return {}
	var f: FileAccess = FileAccess.open(path(slot), FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	return {}

static func slot_info(slot: int) -> Dictionary:
	var d: Dictionary = load_slot(slot)
	if d.is_empty():
		return {"empty": true}
	var def: Dictionary = ContentDB.map_def(str(d.get("map_id", "")))
	return {
		"empty": false,
		"name": str(def.get("name", d.get("map_id", "Unknown"))),
		"date": str(d.get("saved_at", "")),
		"time": int(float(d.get("elapsed", 0.0)))
	}

static func delete_slot(slot: int) -> void:
	if FileAccess.file_exists(path(slot)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot)))
