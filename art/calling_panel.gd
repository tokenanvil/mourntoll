extends "res://art/dialog.gd"

signal chosen(id: String)

const Portrait = preload("res://art/portrait.gd")
const Calling = preload("res://game/calling.gd")
const Figure = preload("res://art/figure.gd")
const Skills = preload("res://game/skills.gd")
const FRAME := Vector2(1080, 680)
const WIDTH := 312
const SPACING := 338
const PORTRAIT := Vector2(270, 230)
const TINT := {"pilgrim": Color("71cde0"), "sentinel": Color("ed8962"), "ranger": Color("99df85")}
const HINT := {
	"pilgrim": ["Schwert · normal", "Drängt Gegner zurück", "und öffnet einen Fluchtweg."],
	"sentinel": ["Hammer · langsam", "Stoppt Angriffe ringsum", "und heilt dich beim Treffer."],
	"ranger": ["Pike · flink", "Schießt Dornen durch", "eine ganze Gegnergruppe."],
}

var _buttons: Dictionary[String, Button] = {}
var _portraits: Dictionary[String, SubViewport] = {}
var _back: Button
var _current := ""


func _ready() -> void:
	super()
	_back = _action("Close", "Zurück   [Esc]", Vector2(160, 46), close)
	for id: String in Calling.PROFILES:
		var button := _action(id, "", Vector2(252, 50), _choose.bind(id))
		_buttons[id] = button
		button.focus_entered.connect(queue_redraw)
		button.focus_exited.connect(queue_redraw)
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
	resized.connect(_layout)
	_layout()


func open(current: String) -> void:
	_current = current
	_present()
	for id in _buttons:
		var button := _buttons[id]
		button.text = "Gewählt" if current == id else "Wählen"
		button.accessibility_name = "%s. %s. %d Leben. %s. %s %s %s" % [Calling.NAMES[id],
			HINT[id][0], Calling.PROFILES[id].life, Skills.NAMES[Calling.PROFILES[id].skill],
			HINT[id][1], HINT[id][2], button.text]
		if not _portraits.has(id):
			_portraits[id] = _portrait(id)
	_buttons[current].grab_focus()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	for id in _buttons:
		var x := _buttons[id].position.x - 30
		if Rect2(x, _origin().y + 129, WIDTH, 500).has_point(event.position):
			accept_event()
			_choose(id)
			return


func close() -> void:
	_dismiss()


func _choose(id: String) -> void:
	close()
	if _current != id:
		chosen.emit(id)


func _origin() -> Vector2:
	return _panel_origin(FRAME)


func _layout() -> void:
	_back.position = _origin() + Vector2(876, 38)
	var x := 76
	for button in _buttons.values():
		button.position = _origin() + Vector2(x, 555)
		x += SPACING
	queue_redraw()


func _draw() -> void:
	_draw_dialog(Rect2(_origin(), FRAME), "Klasse wählen")
	var x := 46
	for id in _buttons:
		_card(id, x)
		x += SPACING
	_center("Im Dorf kannst du jederzeit wechseln. Beute, angelegte Ausrüstung und Erfahrung bleiben erhalten.",
		540, 656, 17, MUTED)


func _card(id: String, x: int) -> void:
	var profile: Dictionary = Calling.PROFILES[id]
	var tint: Color = TINT[id]
	var center := x + WIDTH / 2.0
	var card := Rect2(x, 129, WIDTH, 500)
	var button := _buttons[id]
	inset(self, card, button.has_focus() or button.is_hovered())
	Tracery.window(self, Rect2(x + 33, 143, WIDTH - 66, 234), tint.darkened(0.35))
	var at := Vector2(center, 261)
	if _portraits.has(id):
		draw_texture_rect(_portraits[id].get_texture(), Rect2(at - PORTRAIT * 0.5, PORTRAIT), false)
	_center(Calling.NAMES[id], center, 411, 34, tint, _heading)
	_center("%d Leben · %s" % [profile.life, HINT[id][0]], center, 442, 17, PAPER)
	_center(Skills.NAMES[profile.skill], center, 478, 21, GOLD, _serif)
	_center(HINT[id][1], center, 506, 17, PAPER)
	_center(HINT[id][2], center, 529, 17, PAPER)


func _center(label: String, x: float, y: float, height: int, color: Color,
		font: Font = BODY) -> void:
	draw_string(font, Vector2(x - 512, y), label, HORIZONTAL_ALIGNMENT_CENTER, 1024, height, color)


# Die drei Modelle werden nur beim ersten Öffnen gerendert. Keine weiteren
# Kameras oder Lichtquellen arbeiten während des Abstiegs mit.
func _portrait(id: String) -> SubViewport:
	var model := Figure.new(false)
	model.set_calling(id)
	model.equip(Calling.PROFILES[id].weapon, "")
	model.rotation.y = PI + {"pilgrim": 0.72, "sentinel": -0.52, "ranger": -0.06}[id]
	model.pose(0.0, false, -1.0, -1.0, false)
	return Portrait.render(self, model, Vector2i(PORTRAIT * 2), TINT[id], 2.45, 1.04, 0.73)
