extends RefCounted

# A completed exit, not a save of a live fight. Only plain JSON crosses scenes.
const Run := preload("res://scripts/ChamberRun.gd")
const DEFAULT_PATH := "user://chamber-exit-v1.json"
const VERSION := 1
const MAX_BYTES := 16384

var path: String


func _init(location := DEFAULT_PATH) -> void:
	path = location


func _integer(value: Variant, low: int, high: int) -> bool:
	# JSON decodes numbers as floats.
	if not (value is int or value is float):
		return false
	return value >= low and value <= high and value == floor(value)


func _valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("escaped") != true:
		return false
	if value.get("route") not in ["combat", "lock"] or not _integer(value.get("guard_hp"), 0, Run.GUARD_HP):
		return false
	if value.route == "combat" and value.guard_hp != 0:
		return false
	var rows = value.get("history")
	if not rows is Array or rows.size() < 1 or rows.size() > Run.HOSTS.size():
		return false
	for i in rows.size():
		var row = rows[i]
		if not row is Dictionary or row.get("host") != Run.HOSTS[i]:
			return false
		if not _integer(row.get("hp"), 0, Run.MAX_HP) or not _integer(row.get("hits"), 0, Run.GUARD_HP):
			return false
		if not _integer(row.get("cancelled"), 0, 2147483647):
			return false
		if i == rows.size() - 1:
			if row.get("fate") != "escaped" or row.hp < 1 or value.get("carrier") != row.host:
				return false
		elif row.get("fate") not in ["harvested", "lost"] or (row.hp == 0) != (row.fate == "lost"):
			return false
	var learned: bool = rows[0].fate == "harvested"
	return value.get("vane_memory") == learned and value.get("attack") == (Run.EMPOWERED if learned else Run.BASE)


func _read(file_name: String) -> Dictionary:
	if not FileAccess.file_exists(file_name):
		return {}
	var file := FileAccess.open(file_name, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var data = parser.data
	if not data is Dictionary or data.get("version") != VERSION or not _valid(data.get("exit")):
		return {}
	return data.exit


func latest() -> Dictionary:
	return _read(path)


func save_exit(report: Dictionary) -> Error:
	if not _valid(report):
		return ERR_INVALID_DATA
	var pending := path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "exit": report}, "  "))
	file.close()
	if _read(pending).is_empty():
		DirAccess.remove_absolute(pending)
		return ERR_FILE_CANT_WRITE
	var result := DirAccess.rename_absolute(pending, path)
	if result != OK:
		DirAccess.remove_absolute(pending)
	return result
