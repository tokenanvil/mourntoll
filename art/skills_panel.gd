extends "res://art/dialog.gd"

signal changed
signal closed
signal read_requested(title: String, pages: Dictionary)

const Skills = preload("res://game/skills.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const FRAME := Vector2(1080, 682)

var _skills: Skills
var _choices: Dictionary[String, Button] = {}
var _seconds: Dictionary[String, Button] = {}
var _specialize: Button
var training := preload("res://art/specialization_panel.gd").new()
var _back: Button
var _trip: Journey
var _spells: Button
var book := preload("res://art/spell_panel.gd").new()


func _ready() -> void:
	super()
	_back = _action("Close", "Zurück   [K]", Vector2(160, 46), close)
	for id: String in Skills.ACTIONS:
		_choices[id] = _action(id, "", Vector2(96, 46), _choose.bind(id, false))
		_seconds[id] = _action("Second_" + id, "", Vector2(96, 46), _choose.bind(id, true))
	_specialize = _action("Specialize", "Spezialisierung", Vector2(185, 46), _open_training)
	training.name = "SpecializationPanel"
	add_child(training)
	training.closed.connect(_back_to_skills.bind(_specialize))
	training.changed.connect(changed.emit)
	_spells = _action("Spells", "Kampfzauber", Vector2(168, 46), open_book)
	book.name = "SpellPanel"
	add_child(book)
	book.closed.connect(_back_to_skills.bind(_spells))
	book.changed.connect(changed.emit)
	book.read_requested.connect(read_requested.emit)
	resized.connect(_layout)
	_layout()


func _origin() -> Vector2:
	return _panel_origin(FRAME)


func _row(id: String) -> float:
	return 158.0 + (Skills.ACTIONS[id].level - 1) * 76.0


func _layout() -> void:
	_back.position = _origin() + Vector2(876, 38)
	_spells.position = _origin() + Vector2(696, 38)
	_specialize.position = _origin() + Vector2(499, 38)
	for id in _choices:
		_choices[id].position = _origin() + Vector2(832, _row(id) + 12)
		_seconds[id].position = _origin() + Vector2(940, _row(id) + 12)
	queue_redraw()


func open(skills: Skills, trip: Journey = null, second := false) -> void:
	_skills = skills
	_trip = trip
	_present()
	_refresh()
	if second and skills.secondary:
		_seconds[skills.secondary].grab_focus()
	else:
		_choices[skills.active].grab_focus()


func open_book(selected := "") -> void:
	if not _trip:
		return
	_hide_choices()
	book.open(_trip, selected)


func _hide_choices() -> void:
	for button in get_children():
		if button is Button:
			button.hide()
	queue_redraw()


func _open_training() -> void:
	_hide_choices()
	training.open(_trip)


func _back_to_skills(previous: Button) -> void:
	_back.show()
	_refresh()
	previous.grab_focus()


func close() -> void:
	if book.visible:
		book.close()
		return
	if training.visible:
		training.close()
		return
	_dismiss()
	_skills = null
	_trip = null
	closed.emit()


func _choose(id: String, second: bool) -> void:
	var previous := _skills.secondary if second else _skills.active
	if id != previous and _skills.select(id, second):
		_refresh()
		changed.emit()


func _refresh() -> void:
	var order: Array[Button] = [_back]
	for second in [false, true]:
		var slot := "Platz 2" if second else "Platz 1"
		var current := _skills.secondary if second else _skills.active
		for id in _choices:
			var button := _seconds[id] if second else _choices[id]
			button.visible = Skills.available(id, _skills.calling)
			if not button.visible:
				continue
			button.disabled = not Skills.valid_selection(_skills.xp, id, _skills.calling) or not current
			button.mouse_default_cursor_shape = CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
			if button.disabled:
				button.text = "Stufe %d" % maxi(Skills.ACTIONS[id].level, 2 if second else 1)
			else:
				button.text = "Aktiv" if current == id else slot
				order.append(button)
			var action := slot + " aktiv" if current == id else button.text
			button.accessibility_name = "%s. %s %s. %s" % [
				Skills.NAMES[id], Skills.effect(id), Skills.details(id), action]
	for button in [_specialize, _spells]:
		button.visible = _trip != null
		if button.visible:
			order.append(button)
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])
	queue_redraw()


func _draw() -> void:
	if not _skills or book.visible or training.visible:
		return
	_draw_dialog(Rect2(_origin(), FRAME), "Fähigkeiten")
	var rank := _skills.level()
	var progress := "Höchste Stufe" if _skills.xp == Skills.MAX_XP else (
		"%d / %d EP" % [_skills.xp, rank * Skills.XP_STEP])
	_text(281, 70, "%s   ·   Stufe %d" % [Skills.Calling.NAMES[_skills.calling], rank], 18, PAPER)
	_text(44, 136, "Wähle für jeden Platz eine Fähigkeit. Aktive Fähigkeiten tauschen die Plätze.", 18, PAPER)
	_text(853, 136, progress, 18, GOLD)
	for id in _choices:
		if _choices[id].visible:
			_draw_skill(id)
	var note := "%d Kraft pro Sekunde   ·   Gemeinsame Wartezeit %d s" % [Skills.REGEN, Skills.WAIT]
	var weapon: Loot = _trip.inventory.equipped.get(Loot.WEAPON) if _trip else null
	if weapon and weapon.effect():
		_item_line(Vector2(44, 646), weapon, " · " + weapon.effect(), 17, MUTED)
	else:
		_text(44, 646, note, 17, MUTED)
	var path := _skills.specialization
	_text(650, 646, "Spezialisierung   ·   " + (Skills.SPECIALIZATIONS[path].name if path else "Keine"), 17, MINT)


func _draw_skill(id: String) -> void:
	var y := _row(id)
	var selected := id in [_skills.active, _skills.secondary]
	var color := MINT if selected else (MUTED if _choices[id].disabled else GOLD)
	var row := Rect2(36, y, 1008, 70)
	inset(self, row, selected)
	var center := Vector2(75, y + 35)
	var diamond := PackedVector2Array([Vector2(0, -22), Vector2(22, 0), Vector2(0, 22),
		Vector2(-22, 0), Vector2(0, -22)])
	draw_polyline(Transform2D(0.0, center) * diamond, color, 1.5, true)
	_text(69, y + 42, str(Skills.ACTIONS[id].level), 20, color, _serif)
	_text(116, y + 28, Skills.NAMES[id], 27, color, _heading)
	_text(116, y + 54, Skills.effect(id), 17, PAPER)
	_text(571, y + 28, Skills.details(id), 18, color)


func _text(x: float, y: float, text: String, height: int, color: Color,
		font: Font = BODY) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
