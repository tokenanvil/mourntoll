extends "res://art/dialog.gd"

signal confirmed(action: String)

const Arena = preload("res://game/arena.gd")
const FRAME := Vector2(700, 394)
var _action_id := ""
var _lines: Array[String] = []


func _ready() -> void:
	super()
	_action("Confirm", "", Vector2(284, 54), _confirm)
	_action("Back", "Zurück   [Esc]", Vector2(220, 54), close)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var start := ((size - FRAME) * 0.5).round()
	$Confirm.position = start + Vector2(73, 300)
	$Back.position = start + Vector2(400, 300)
	queue_redraw()


func open(action: String, arena: Arena = null, drops := 0) -> void:
	_action_id = action
	_lines.clear()
	if action == "start":
		$Confirm.text = "In die Arena"
		_lines.append("Der Brunnen kennt den Hieb des Erzgießers.")
		_lines.append("Jede Welle bringt Gold. Jede fünfte ruft seinen Schatten ohne Tafel.")
		_lines.append("Bosse lassen Ausrüstung fallen. Beim ersten ist sie zu 25 % selten.")
		_lines.append("Nach jeder Welle kannst du mit deiner Beute ins Dorf zurück.")
	else:
		$Confirm.text = "Zum Dorf" if action == "leave" else "Weiter zu Welle %d" % (arena.wave + 1)
		if drops > 0:
			_lines.append("Du lässt alle Bodenfunde zurück (%d)." % drops)
			_lines.append("Mit Esc kannst du vorher deinen Rucksack ordnen.")
	$Confirm.accessibility_description = " ".join(_lines)
	_present()
	if drops > 0:
		$Back.grab_focus()
	else:
		$Confirm.grab_focus()
	queue_redraw()


func _confirm() -> void:
	if visible:
		close()
		confirmed.emit(_action_id)


func close() -> void:
	_dismiss()


func _draw() -> void:
	_draw_dialog(Rect2(((size - FRAME) * 0.5).round(), FRAME), "Monsteransturm", true)
	for i in _lines.size():
		var y := 144 + (4 - _lines.size()) * 17 + 36 * i
		draw_string(BODY, Vector2(0, y), _lines[i], HORIZONTAL_ALIGNMENT_CENTER,
			FRAME.x, 18, GOLD if i == 0 else PAPER)
