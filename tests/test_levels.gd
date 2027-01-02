extends RefCounted

const Levels = preload("res://audio/levels.gd")


func run(check: Callable) -> void:
	var path := "user://test-levels-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var levels := Levels.new(path)
	check.call(levels.load_settings() and not FileAccess.file_exists(path)
		and levels.master == 1.0 and levels.music == 0.65 and levels.effects == 1.0 and not levels.muted,
		"Ein erster Start verwendet die Standardlautstärken und schreibt nichts")
	levels.master = 0.25
	levels.music = 0.0
	levels.effects = 0.75
	levels.muted = true
	check.call(levels.get("blood") == true and levels.get("numbers") == true, "Trefferbild an beim ersten Start")
	levels.set("blood", false)
	levels.set("numbers", false)
	check.call(levels.save_settings() and not FileAccess.file_exists(path + ".tmp"),
		"Nach dem Speichern ist die temporäre Datei aufgeräumt")
	var saved := FileAccess.get_file_as_string(path)
	var other := Levels.new(path)
	check.call(other.load_settings() and other.master == 0.25 and other.music == 0.0
		and other.effects == 0.75 and other.muted, "Stummschalten bewahrt die drei unabhängigen Pegel")
	check.call(other.get("blood") == false and other.get("numbers") == false, "Reduziertes Trefferbild bleibt erhalten")
	other.master = 2.0
	other.music = -0.5
	other.effects = NAN
	check.call(other.master == 1.0 and other.music == 0.0 and other.effects == 0.75,
		"Direkte Eingaben bleiben im gültigen Bereich")
	DirAccess.make_dir_absolute(path + ".tmp")
	check.call(not other.save_settings() and FileAccess.get_file_as_string(path) == saved,
		"Ein Schreibfehler lässt die bisherige Einstellung intakt")
	DirAccess.remove_absolute(path + ".tmp")
	other.muted = false
	check.call(other.save_settings() and levels.load_settings() and not levels.muted
		and levels.master == 1.0, "Nach dem Fehler ist erneutes Speichern möglich")
	_bad_files(path, saved, check)
	var old: Dictionary = JSON.parse_string(saved)
	old.erase("bright")
	old.erase("shake")
	old.erase("blood")
	old.erase("numbers")
	_write(path, JSON.stringify(old))
	check.call(other.load_settings() and other.bright and other.shake and other.muted,
		"Frühere Tondateien erhalten beide Standardschalter")
	check.call(other.get("blood") == true and other.get("numbers") == true, "Auch ältere Dateien erlauben Trefferbilder")
	old.shake = "nein"
	old.bright = 1
	_write(path, JSON.stringify(old))
	check.call(other.load_settings() and not other.shake and not other.bright and other.muted,
		"Fehlerhafte Schalter aktivieren keine intensiven Effekte")
	DirAccess.remove_absolute(path)


func _bad_files(path: String, saved: String, check: Callable) -> void:
	var levels := Levels.new(path)
	levels.master = 0.5
	for pair in [["master", 1.01], ["music", -1], ["effects", "1"], ["master", null],
			["music", true], ["muted", 0], ["version", "1"]]:
		var broken: Dictionary = JSON.parse_string(saved)
		broken[pair[0]] = pair[1]
		_write(path, JSON.stringify(broken))
		check.call(not levels.load_settings() and levels.master == 0.5 and levels.music == 0.65
			and levels.effects == 1.0 and not levels.muted, "Defektes Feld %s verhindert Teilladen" % pair[0])
	for text in ["{", "[]", '{"version":1}']:
		_write(path, text)
		check.call(not levels.load_settings(), "Unvollständige Toneinstellungen sind ungültig")
	check.call(levels.save_settings(), "Neue Einstellungen ersetzen eine beschädigte Datei")
	for protected in ['{"version":2,"future":true}', " ".repeat(8192)]:
		_write(path, protected)
		check.call(not levels.load_settings() and not Levels.new(path).save_settings()
			and FileAccess.get_file_as_string(path) == protected, "Neuere oder zu große Datei bleibt geschützt")


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
