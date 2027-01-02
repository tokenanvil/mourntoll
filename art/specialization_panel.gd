extends "res://art/dialog.gd"

signal changed
signal closed

const Journey = preload("res://game/journey.gd")
const Skills = Journey.Skills
const FRAME := Vector2(1080, 682)

var _trip: Journey
var _choices: Dictionary[String, Button] = {}
var _back: Button


func _ready() -> void:
	super()
	_back = _action("Back", "Zurück   [Esc]", Vector2(172, 46), close)
	for id: String in Skills.SPECIALIZATIONS:
		_choices[id] = _action(id, "", Vector2(189, 50), _choose.bind(id))
	_choices[""] = _action("None", "", Vector2(189, 50), _choose.bind(""))
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var start := _panel_origin(FRAME)
	_back.position = start + Vector2(864, 38)
	var y := 210
	for id in _choices:
		_choices[id].position = start + Vector2(840, y)
		y += 159
	queue_redraw()


func open(trip: Journey) -> void:
	_trip = trip
	_present()
	for id in _choices:
		var current := id == trip.skills.specialization
		var button := _choices[id]
		button.disabled = current or trip.run != null or not trip.skills.permits_specialization(id)
		button.mouse_default_cursor_shape = CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
		button.text = "Aktiv" if current else "Wählen"
		if not trip.skills.permits_specialization(id):
			button.text = "Ab Stufe %d" % Skills.ACTIONS[Skills.SPECIALIZATIONS[id].next].level
		elif trip.run and not current:
			button.text = "Nur im Dorf"
		button.accessibility_name = " ".join(_lines(id)) + " · " + button.text
	_back.grab_focus()
	queue_redraw()


func close() -> void:
	_dismiss()
	_trip = null
	closed.emit()


func _choose(id: String) -> void:
	if _trip and _trip.specialize(id):
		changed.emit()
		close()


func _lines(id: String) -> PackedStringArray:
	if not id:
		return ["Keine Spezialisierung", "Deine Auswahl bleibt erhalten. Es gilt die gemeinsame Wartezeit."]
	var spec: Dictionary = Skills.SPECIALIZATIONS[id]
	var first: Dictionary = Skills.ACTIONS[spec.first]
	var next: Dictionary = Skills.ACTIONS[spec.next]
	var cost := "%s  ·  %d Kraft      %s  ·  %d Kraft" % [
		Skills.NAMES[spec.first], first.cost, Skills.NAMES[spec.next], next.cost]
	var seconds := ("%.1f" % spec.window).replace(".", ",")
	var reach := ("%.1f" % next.reach).replace(".", ",")
	var detail := "Unterbrich das Ausholen des Hauptziels. Während es sich erholt, kannst du"
	var finish := "sofort mit Urteil nachsetzen (höchstens %s s, bis %s m)." % [seconds, reach]
	if id == "harvest":
		detail = "Der Wurf markiert das Hauptziel für %s s. Geh auf %s m heran." % [seconds, reach]
		finish = "Entzug fügt ihm %d mehr Schaden zu und heilt bis zu %d Leben." % [
			Skills.DRAIN_BONUS, next.power + Skills.DRAIN_BONUS]
	return [spec.name, cost, detail, finish]


func _draw() -> void:
	if not _trip:
		return
	_draw_dialog(Rect2(_panel_origin(FRAME), FRAME), "Spezialisierung")
	_line(46, 136, "Beide Fähigkeiten erscheinen in der Leiste. Du kannst sie jederzeit neu zuordnen.", 18, PAPER)
	var y := 158
	for id in _choices:
		var active := id == _trip.skills.specialization
		var row := Rect2(36, y, 1008, 151 if id else 105)
		inset(self, row, active)
		var lines := _lines(id)
		_line(58, y + 34, lines[0], 28, MINT if active else GOLD, _heading)
		for i in range(1, lines.size()):
			_line(58, y + 43 + 29 * i, lines[i], 18, PAPER if i == 1 else MUTED)
		y += 159
	var note := "Nur einmal pro Trefferfolge entfällt die Wartezeit. Beide Fähigkeiten kosten weiterhin Kraft."
	if _trip.run:
		note = "Kehre regulär ins Dorf zurück, um die Spezialisierung zu ändern."
	_line(46, 639, note, 18, GOLD)


func _line(x: float, y: float, caption: String, height: int, color: Color,
		font: Font = BODY) -> void:
	draw_string(font, Vector2(x, y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
