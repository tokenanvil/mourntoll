extends Button

const Dialog = preload("res://art/dialog.gd")
const GOLD := Dialog.GOLD

var skill_id := ""
var caption := ""
var muted := false
var _fill := 0.0
var _ready_to_cast := false


func configure() -> void:
	Dialog.style_button(self)
	if name == &"Restart":
		return
	if size.x <= 54:
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_theme_font_size_override("font_size", 13)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var key := get_theme_stylebox(state)
			key.content_margin_left = 4
			key.content_margin_bottom = 24
		describe({"I": "Inventar", "K": "Fähigkeiten", "Esc": "Pause"}.get(text, ""))
		return
	# Die Symbole liegen in der linken Innenkante und lassen die echte
	# Beschriftung für Tastaturbedienung und Vorlesefunktionen stehen.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var panel := get_theme_stylebox(state)
		panel.content_margin_left = 28
		panel.content_margin_right = 4


func describe(title: String, help := "") -> void:
	caption = title
	tooltip_text = "%s [%s]" % [title, text] + ("\n" + help if help else "")
	accessibility_name = tooltip_text


func charge(id: String, progress: float, usable: bool) -> void:
	if skill_id != id or _fill != progress or _ready_to_cast != usable:
		skill_id = id
		_fill = progress
		_ready_to_cast = usable
		queue_redraw()


func _draw() -> void:
	var p := Vector2(17, size.y * 0.5)
	if size.x <= 54:
		p = Vector2(27, 27)
	draw_set_transform(p)
	match name:
		&"Bag":
			draw_arc(Vector2(0, -4), 4, PI, TAU, 12, GOLD, 1.5, true)
			draw_rect(Rect2(-8, -4, 16, 11), GOLD, false, 1.5, true)
			_line([Vector2(-8, -3), Vector2(0, 2), Vector2(8, -3)])
			draw_circle(Vector2(0, 2), 1.7, GOLD)
		&"Skills":
			for i in 4:
				draw_set_transform(p, i * PI / 2.0)
				_line([Vector2(-3, -3), Vector2(0, -10), Vector2(3, -3)])
			draw_circle(Vector2.ZERO, 1.8, GOLD)
		&"Pause":
			for x in [-4, 4]:
				draw_line(Vector2(x, -7), Vector2(x, 7), GOLD, 3.0, true)
		&"Sound":
			_line([Vector2(-8, -3), Vector2(-5, -3), Vector2(0, -7), Vector2(0, 7),
				Vector2(-5, 3), Vector2(-8, 3), Vector2(-8, -3)])
			if muted:
				for y in [-3, 3]:
					_line([Vector2(3, y), Vector2(9, -y)])
			else:
				for radius in [4, 8]:
					draw_arc(Vector2.ZERO, radius, -0.75, 0.75, 12, GOLD, 1.5, true)
		&"Calling":
			_line([Vector2(0, 9), Vector2(-7, 2), Vector2(-8, -6), Vector2(0, -8),
				Vector2(8, -6), Vector2(7, 2), Vector2(0, 9)])
			_line([Vector2(0, -8), Vector2(0, 9)])
		&"Wrath":
			_line([Vector2(-8, 5), Vector2(-5, 1), Vector2(-4, -4), Vector2(0, -7),
				Vector2(4, -4), Vector2(5, 1), Vector2(8, 5), Vector2(-8, 5)])
			draw_circle(Vector2(0, 8), 1.8, Dialog.MINT)
		&"Cast", &"CastSecond":
			draw_set_transform(size * 0.5)
			var tint := Dialog.MINT if _ready_to_cast else GOLD
			draw_circle(Vector2.ZERO, 19, Dialog.BASE)
			draw_arc(Vector2.ZERO, 17, -PI / 2, TAU - PI / 2, 36, Dialog.EDGE, 2.5, true)
			if _fill > 0.0:
				draw_arc(Vector2.ZERO, 17, -PI / 2, TAU * _fill - PI / 2, 36, tint, 2.5, true)
			_emblem()
			if _ready_to_cast:
				draw_circle(Vector2(13, 11), 8, Dialog.BASE)
				draw_polyline(PackedVector2Array([Vector2(8, 11), Vector2(12, 15), Vector2(19, 7)]),
					Dialog.MINT, 3.0, true)


func _emblem() -> void:
	match skill_id:
		"smash":
			for x in [-9, -2, 5]:
				_line([Vector2(x, -7), Vector2(x + 5, 0), Vector2(x, 7)])
		"banish":
			for signum in [-1, 1]:
				var ray := Vector2(8, signum * 8)
				draw_line(-ray, ray, GOLD, 3.0, true)
			draw_circle(Vector2.ZERO, 4, Dialog.PAPER, false, 1.6, true)
		"mend":
			for axis in [Vector2.RIGHT, Vector2.UP]:
				draw_line(-axis * 10, axis * 10, GOLD, 5.0)
		"throw":
			draw_colored_polygon(PackedVector2Array([Vector2(-5, 5), Vector2(10, -10),
				Vector2(6, 3), Vector2(-1, 7)]), GOLD)
			_line([Vector2(-11, 0), Vector2(-2, -9)])
			_line([Vector2(-6, 10), Vector2(0, 10)])
		"drain":
			draw_circle(Vector2(0, 3), 7, GOLD)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -11), Vector2(6, 0), Vector2(-6, 0)]), GOLD)
			draw_arc(Vector2(0, 3), 4, 1.7, PI, 12, Dialog.BASE, 2, true)
		"judgment":
			draw_set_transform(size * 0.5, 0.61)
			draw_rect(Rect2(-10, -9, 20, 8), GOLD)
			draw_rect(Rect2(-2, -1, 4, 13), GOLD)
			draw_set_transform(size * 0.5)
		"bastion":
			_line([Vector2(-9, -8), Vector2(0, -10), Vector2(9, -8), Vector2(7, 4),
				Vector2(0, 11), Vector2(-7, 4), Vector2(-9, -8)])
			draw_line(Vector2(0, -6), Vector2(0, 6), GOLD, 3)
		"briar":
			for i in [-1, 0, 1]:
				var tip := Vector2(10 * i, -10 + absi(i) * 6)
				_line([Vector2(0, 10), tip, tip + Vector2(0, 5)])
				draw_circle(tip, 2, GOLD)


func _line(points: PackedVector2Array) -> void:
	draw_polyline(points, GOLD, 1.5, true)
