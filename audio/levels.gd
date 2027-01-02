extends RefCounted

const VERSION := 1
const LIMIT := 4096

var path: String
var master := 1.0:
	set(value):
		if is_finite(value):
			master = clampf(value, 0.0, 1.0)
var music := 0.65:
	set(value):
		if is_finite(value):
			music = clampf(value, 0.0, 1.0)
var effects := 1.0:
	set(value):
		if is_finite(value):
			effects = clampf(value, 0.0, 1.0)
var muted := false
var shake := true
var bright := true
var blood := true
var numbers := true
var auto_supplies := true
var auto_gear := false
var _locked := false


func _init(file_path := "user://audio.json") -> void:
	path = file_path


func load_settings() -> bool:
	if not FileAccess.file_exists(path):
		return not DirAccess.dir_exists_absolute(path)
	var data := _read()
	if not _number(data.get("version")) or data.version != VERSION or not data.get("muted") is bool:
		return false
	for key in ["master", "music", "effects"]:
		var value: Variant = data.get(key)
		if not _number(value) or value < 0 or value > 1:
			return false
	master = data.master
	music = data.music
	effects = data.effects
	muted = data.muted
	# Die optionalen Schalter fehlen bei älteren Einstellungen.
	shake = data.get("shake", true) if data.get("shake", true) is bool else false
	auto_supplies = data.get("auto_supplies", true) if data.get("auto_supplies", true) is bool else true
	auto_gear = data.get("auto_gear") is bool and data.auto_gear
	bright = data.get("bright", true) if data.get("bright", true) is bool else false
	blood = data.get("blood", true) if data.get("blood", true) is bool else false
	numbers = data.get("numbers", true) if data.get("numbers", true) is bool else false
	return true


func save_settings() -> bool:
	# Die Datei kann seit dem Laden von einer neueren Fassung ersetzt worden sein.
	_read()
	if _locked:
		return false
	var text := JSON.stringify({"version": VERSION, "master": master, "music": music,
		"effects": effects, "muted": muted, "shake": shake, "bright": bright,
		"blood": blood, "numbers": numbers,
		"auto_supplies": auto_supplies, "auto_gear": auto_gear}, "", true, true)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	var stored := file.store_string(text)
	file.flush()
	stored = stored and file.get_error() == OK
	file.close()
	if stored and FileAccess.get_file_as_string(temp) == text and DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false


func _read() -> Dictionary:
	_locked = DirAccess.dir_exists_absolute(path)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > LIMIT:
		_locked = true
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var version: Variant = json.data.get("version")
	_locked = _number(version) and version > VERSION
	return json.data


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)
