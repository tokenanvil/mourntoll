extends "res://art/dialog.gd"

signal changed
signal closed
signal read_requested(title: String, pages: Dictionary)

const ItemLore = preload("res://art/item_lore.gd")
const Journey = preload("res://game/journey.gd")
const Inventory = preload("res://game/inventory.gd")
const Spells = preload("res://game/spells.gd")
const FRAME := Vector2(1080, 682)

var _trip: Journey
var _choices: Dictionary[String, Button] = {}
var _keys: Dictionary[int, Button] = {}
var _back: Button
var _forms: Button
var _notes: Button
var _frost := preload("res://art/frost_panel.gd").new()
var _selected := ""
var _message := ""


func _ready() -> void:
	super()
	_back = _action("Back", "Zurück   [Esc]", Vector2(172, 46), close)
	for id: String in Spells.BOOKS + Spells.LESSONS.keys() + Spells.INITIAL:
		_choices[id] = _action(id, "", Vector2(166, 43), _select.bind(id))
	for key: int in Inventory.KEYS:
		_keys[key] = _action("Place%d" % key, "", Vector2(194, 44), assign.bind(key))
		_keys[key].clip_text = true
		for state in ["normal", "hover", "pressed", "disabled"]:
			_keys[key].get_theme_stylebox(state).content_margin_left = 32
		_keys[key].draw.connect(_draw_key.bind(key))
		_keys[key].add_theme_font_size_override("font_size", 16)
	_forms = _action("Forms", "Frostformen", Vector2(168, 46), _open_forms)
	_notes = _action("Notes", "Randnotizen", Vector2(180, 46), _read_notes)
	_frost.name = "FrostPanel"
	add_child(_frost)
	_frost.closed.connect(_back_to_book)
	_frost.changed.connect(changed.emit)
	resized.connect(_layout)
	_layout()


func _origin() -> Vector2:
	return _panel_origin(FRAME)


func _layout() -> void:
	var start := _origin()
	_back.position = start + Vector2(864, 38)
	_forms.position = start + Vector2(684, 38)
	_notes.position = start + Vector2(492, 38)
	var y := 145
	for id in _choices:
		_choices[id].position = start + Vector2(862, y)
		y += 50
	for key in _keys:
		var i := Inventory.KEYS.find(key)
		_keys[key].position = start + Vector2(43 + (i % 5) * 200, 550 + floori(i / 5.0) * 48)
	queue_redraw()


func open(trip: Journey, selected := "") -> void:
	_trip = trip
	_selected = ""
	_message = "Zauber wählen, dann unten einen Platz anklicken oder eine Ziffer von 1 bis 0 drücken."
	_present()
	_refresh()
	if not selected and trip.skills.spells == Spells.INITIAL:
		_back.grab_focus()
	elif selected:
		_select(selected)
	else:
		_back.find_next_valid_focus().grab_focus()


func _read_notes() -> void:
	read_requested.emit("Randnotizen", ItemLore.notes(_trip.skills.spells, _selected))


func _open_forms() -> void:
	if _trip.run or "frost" not in _trip.skills.spells:
		return
	_selected = ""
	for button in get_children():
		if button is Button:
			button.hide()
	_frost.open(_trip)
	queue_redraw()


func _back_to_book(place: String) -> void:
	for button in get_children():
		if button is Button:
			button.show()
	_message = "Aktive Frostform · " + Spells.FROST_FORMS[_trip.skills.frost_form]
	_refresh()
	if place:
		_select(place)
	else:
		_forms.grab_focus()


func close() -> void:
	if _frost.visible:
		_frost.close()
		return
	_dismiss()
	_trip = null
	closed.emit()


func _select(id: String) -> void:
	if id not in _trip.skills.spells:
		return
	_selected = id
	_message = "Wähle für %s einen Platz oder drücke die passende Ziffer." % Spells.NAMES[id]
	if _trip.inventory.action_key(id) < 0 and not Inventory.KEYS.any(_trip.inventory.empty_key):
		_message = "Leiste voll · Wähle einen Platz für %s. Die bisherige Belegung wird ersetzt." % Spells.NAMES[id]
	_refresh()
	_keys[Inventory.KEYS.front()].grab_focus()


func assign(key: int) -> void:
	if not _selected or not _trip.assign_spell(key, _selected):
		return
	var id := _selected
	_message = "%s liegt jetzt auf [%d]." % [Spells.NAMES[id], key]
	_selected = ""
	_refresh()
	_choices[id].grab_focus()
	changed.emit()


func _refresh() -> void:
	var skills := _trip.skills
	var focus: Array[Button] = [_back]
	for id in _choices:
		var button := _choices[id]
		var key := _trip.inventory.action_key(id)
		var known := id in skills.spells
		button.disabled = not known
		button.text = "Buch fehlt" if not known else ("Gelernt" if key < 0 else "Platz [%d]" % key)
		if not known and id in Spells.LESSONS:
			button.text = "Bei " + Spells.LESSONS[id].teacher
		if id == _selected:
			button.text = "Ausgewählt"
		button.accessibility_name = "%s · %d Mana · %s · %s" % [
			Spells.NAMES[id], Spells.COST[id], button.text, _hint(id)]
		if not button.disabled:
			focus.append(button)
	for key in _keys:
		var pack := _trip.inventory
		var id := pack.action_at(key)
		var button := _keys[key]
		var label: String = Spells.NAMES.get(id, Inventory.Loot.NAMES.get(id, "Frei"))
		if key in pack.shortcuts:
			label = pack.shortcuts[key].title
		elif id == Inventory.BASE:
			label = "Grundwaffe"
		button.add_theme_font_override("font", item_font(pack.shortcuts.get(key)))
		button.text = label
		button.tooltip_text = "[%d]  %s" % [key, label]
		button.accessibility_name = button.tooltip_text
		button.disabled = _selected.is_empty()
		if not button.disabled:
			focus.append(button)
	_forms.visible = "frost" in skills.spells
	_forms.disabled = _trip.run != null
	_forms.accessibility_name = "Frostformen · " + Spells.FROST_FORMS[skills.frost_form]
	if _forms.visible and not _forms.disabled:
		focus.append(_forms)
	_notes.accessibility_name = "Randnotizen · " + Spells.NAMES[_selected] if _selected else (
		"Randnotizen der gelernten Zauber")
	focus.append(_notes)
	for i in focus.size():
		var button := focus[i]
		button.focus_next = button.get_path_to(focus[(i + 1) % focus.size()])
		button.focus_previous = button.get_path_to(focus[i - 1])
	queue_redraw()


func _draw_key(key: int) -> void:
	var button := _keys[key]
	button.draw_string(BODY, Vector2(6, 27), "[%d]" % key, HORIZONTAL_ALIGNMENT_CENTER, 28, 16, MUTED)


func _hint(id: String) -> String:
	return Spells.HINTS[id] % Spells.HEAL if id == "heal" else Spells.HINTS[id]


func _draw() -> void:
	if not _trip or _frost.visible:
		return
	_draw_dialog(Rect2(_origin(), FRAME), "Kampfzauber")
	var font := BODY
	draw_string(font, Vector2(44, 128), _message, HORIZONTAL_ALIGNMENT_LEFT, 992, 18, PAPER)
	var y := 142
	for id in _choices:
		var chosen := id == _selected
		var tint := MINT if chosen else (GOLD if id in _trip.skills.spells else MUTED)
		inset(self, Rect2(36, y, 1008, 48), chosen)
		draw_string(_heading, Vector2(54, y + 32), Spells.NAMES[id], HORIZONTAL_ALIGNMENT_LEFT, 193, 23, tint)
		var cost := "%d Mana" % Spells.COST[id]
		if id in Spells.LESSONS and id not in _trip.skills.spells:
			cost += "   ·   Nach der Rettung · " + Spells.LESSONS[id].guardian
		if id == "frost" and id in _trip.skills.spells:
			cost += "   ·   " + Spells.FROST_FORMS[_trip.skills.frost_form]
		draw_string(font, Vector2(252, y + 19), cost, HORIZONTAL_ALIGNMENT_LEFT, 580, 16, tint)
		draw_string(font, Vector2(252, y + 39), _hint(id), HORIZONTAL_ALIGNMENT_LEFT, 592, 16, PAPER)
		y += 50
	draw_string(font, Vector2(44, 661), "Rechtsklick wirkt den gewählten Zauber. Ein rechter Doppelklick löst den geladenen Glockenklang aus.",
		HORIZONTAL_ALIGNMENT_LEFT, 992, 17, MUTED)
