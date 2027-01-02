extends "res://art/dialog.gd"

signal sound_requested
signal changed

const FRAME := Vector2(448, 500)
const BUTTON := Vector2(320, 40)
const Levels = preload("res://audio/levels.gd")

var _resume: Button
var _sound: Button
var _shake: Button
var _light: Button
var _blood: Button
var _numbers: Button
var _supplies: Button
var _gear: Button
var settings: Levels


func _ready() -> void:
	super()
	_resume = _action("Resume", "Fortsetzen   [Esc]", BUTTON, close)
	_sound = _action("Sound", "Lautstärke   [T]", BUTTON, func(): sound_requested.emit())
	_shake = _action("Shake", "", BUTTON, _toggle.bind("shake"))
	_light = _action("Light", "", BUTTON, _toggle.bind("bright"))
	_blood = _action("Blood", "", BUTTON, _toggle.bind("blood"))
	_numbers = _action("Numbers", "", BUTTON, _toggle.bind("numbers"))
	_supplies = _action("Supplies", "", BUTTON, _toggle.bind("auto_supplies"))
	_gear = _action("Gear", "", BUTTON, _toggle.bind("auto_gear"))
	var buttons := [_resume, _sound, _shake, _light, _blood, _numbers, _supplies, _gear]
	for i in buttons.size():
		buttons[i].focus_next = buttons[i].get_path_to(buttons[(i + 1) % buttons.size()])
		buttons[i].focus_previous = buttons[i].get_path_to(buttons[i - 1])
	resized.connect(_layout)
	_layout()


func _toggle(key: String) -> void:
	settings.set(key, not settings.get(key))
	_labels()
	changed.emit()


func _labels() -> void:
	_supplies.text = "Tränke & Bücher sammeln · " + ("An" if settings.auto_supplies else "Aus")
	_gear.text = "Ausrüstung sammeln · " + ("An" if settings.auto_gear else "Aus")
	_shake.text = "Kamerabeben   ·   " + ("An" if settings.shake else "Aus")
	_light.text = "Kampflicht   ·   " + ("Stark" if settings.bright else "Gedämpft")
	_blood.text = "Blut   ·   " + ("An" if settings.blood else "Aus")
	_numbers.text = "Trefferzahlen   ·   " + ("An" if settings.numbers else "Aus")


func open() -> void:
	_labels()
	_present()
	_resume.grab_focus()


func close() -> void:
	_dismiss()


func _layout() -> void:
	var at := ((size - FRAME) * 0.5).round() + Vector2(64, 120)
	for button in [_resume, _sound, _shake, _light, _blood, _numbers, _supplies, _gear]:
		button.position = at
		at.y += 45


func _draw() -> void:
	_draw_dialog(Rect2(((size - FRAME) * 0.5).round(), FRAME), "Pause", true)
