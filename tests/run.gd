extends SceneTree

var checks := 0
var failures := 0


# Ein GDScript-Laufzeitfehler beendet oft nur die betroffene Funktion.
# Auch dann muss der Prozess einen Fehlerstatus an die Shell liefern.
class ErrorLog extends Logger:
	var failed := false

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_reason: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind != ERROR_TYPE_WARNING:
			failed = true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := ErrorLog.new()
	OS.add_logger(errors)
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: Script = load("res://tests/" + file)
		if suite == null or not suite.can_instantiate():
			check(false, file + " konnte nicht geladen werden")
			continue
		var before := checks
		await suite.new().run(check)
		check(checks > before, file + " führte keine Prüfung aus")
	if checks == 0:
		check(false, "Keine Tests gefunden")
	# Die letzten gestoppten Stimmen gibt der Mixer asynchron frei.
	await create_timer(0.5).timeout
	OS.remove_logger(errors)
	if errors.failed:
		check(false, "Godot meldet Laufzeit- oder Ladefehler")
	print("%d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FEHLER  ", description)
