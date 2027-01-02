extends Control

signal restart
signal arena_requested(action: String)
signal bag_requested
signal sound_requested
signal skills_requested
signal cast_requested(second: bool)
signal heal_requested
signal wrath_requested
signal calling_requested
signal pause_requested
signal quick_requested(key: int)
signal read_requested(title: String, pages: Dictionary)

const ActionButton = preload("res://art/action_button.gd")
const Globe = preload("res://art/globe.gd")
const Spells = preload("res://game/spells.gd")
const Magic = preload("res://game/magic.gd")
const QuickSlot = preload("res://art/quick_slot.gd")
const Inventory = preload("res://game/inventory.gd")
const Skills = preload("res://game/skills.gd")
const State = Skills.State
const Dialog = preload("res://art/dialog.gd")
const Tracery = Dialog.Tracery
const Village = preload("res://art/village.gd")
const Journey = preload("res://game/journey.gd")
const ShaftBook = preload("res://game/shaft_book.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Story = preload("res://game/tomb_story.gd")
const Inscription = preload("res://art/inscription.gd")
const Lore = preload("res://art/lore.gd")
const Loot = preload("res://game/loot.gd")
const ShaftProps = preload("res://art/shaft_props.gd")
const Expedition = preload("res://game/expedition.gd")
const REGIONS := {Expedition.FEN: "Erlenbruch", Expedition.FROST: "Frostchor",
	Expedition.GROVE: "Nachtwald", Dungeon.Mill.ID: "Schöpfwerk"}
const FLOORS := ["Vorkrypta", "Salzstollen", "Glutgießerei"]
const TECHNIQUES := ["Klingenwirbel", "Tiefstich", "Sichelhieb", "Sprungschlag", "Fächerstoß"]

const Enemy = preload("res://game/enemy.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const GOLD := Dialog.GOLD
const PAPER := Dialog.PAPER
const INK := Color("080b12e8")
const BLOOD := Color("c23e34")
const MINT := Dialog.MINT
const NOTICE_SIZE := 20
const NOTICE_PADDING := 58
const BAR_WIDTH := 540
const KEY_SIZE := Vector2(46, 46)
const TIP_WIDTH := 346
const SIDE_PANEL_HEIGHT := 302
const PARRY_HEIGHT := 2.22
const ENEMY_BAR := Rect2(-110, -63, 220, 91)

var _game: Encounter
var _camera: Camera3D
var _serif: Font
var _heading: Font
var _button: Button
var _next_wave: Button
var _leave: Button
var _sound: ActionButton
var _bag: ActionButton
var _skills: ActionButton
var _cast: ActionButton
var _second: ActionButton
var aim_hint := ""
var rejected_wall := Vector2.INF
var _wrath: Button
var _calling: Button
var _pause: ActionButton
@onready var _heal := Button.new()
@onready var _read := Button.new()
@onready var _life := Globe.new("Life")
@onready var _mana := Globe.new("Mana")
@onready var _backdrop := Control.new()
var _conversation := false
var _blocked := false
var _quick: Array[QuickSlot] = []
var _journey: Journey
var save_failed := false:
	set(value):
		if save_failed != value:
			save_failed = value
			queue_redraw()
var _run: Descent
var _targets := {}
var _enemy_bars: Array[Rect2] = []
var _alerts: Array[Rect2] = []
var numbers: Array[Dictionary] = []
var _distant_enemies: Dictionary[int, Rect2] = {}
var _notice_until := 0
var _message := ""
var _message_width := 0.0
var _changed := 0
var _rang := 0
var _shade := GradientTexture2D.new()
var _miss := Vector2.ZERO
var _until := 0
var _idle_position := Vector2.INF
var _idle_projection := Vector2.INF
var _idle_size := 0.0
var _cursor := Vector2.INF


func _ready() -> void:
	theme = Dialog.INTERFACE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_serif = get_theme_font("font", "Button")
	_heading = Dialog.BODY
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("04060900"), Color("04060900"), Color("04060958")]
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 1.0)
	_shade.width = 512
	_shade.height = 512
	_backdrop.show_behind_parent = true
	_backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_rail)
	add_child(_backdrop)
	_life.show_behind_parent = true
	_mana.show_behind_parent = true
	add_child(_life)
	add_child(_mana)
	_button = _control("Restart", "Erneut versuchen   [R]", Vector2(268, 52))
	_button.pressed.connect(func(): restart.emit())
	_read.name = "Read"
	_read.text = "Lesen   [L]"
	_read.accessibility_name = "Lesen mit L"
	_read.position = Vector2(78, 60)
	_read.size = Vector2(148, 44)
	Dialog.style_button(_read)
	_read.pressed.connect(read_here)
	add_child(_read)
	_next_wave = Button.new()
	_leave = Button.new()
	_next_wave.name = "NextWave"
	_next_wave.text = "Weiter   [N]"
	_next_wave.pressed.connect(func(): arena_requested.emit("next"))
	_leave.name = "LeaveArena"
	_leave.text = "Zurück ins Dorf   [D]"
	_leave.pressed.connect(func(): arena_requested.emit("leave"))
	for button in [_next_wave, _leave]:
		Dialog.style_button(button)
		button.size = Vector2(220, 48)
		button.hide()
		add_child(button)
	_bag = _control("Bag", "I", KEY_SIZE)
	_bag.pressed.connect(func(): bag_requested.emit())
	_skills = _control("Skills", "K", KEY_SIZE)
	_skills.pressed.connect(func(): skills_requested.emit())
	_sound = _control("Sound", "T", KEY_SIZE)
	_sound.pressed.connect(func(): sound_requested.emit())
	_pause = _control("Pause", "Esc", KEY_SIZE)
	_pause.pressed.connect(func(): pause_requested.emit())
	_cast = _control("Cast", "", Vector2(54, 46))
	_cast.pressed.connect(cast_requested.emit.bind(false))
	_second = _control("CastSecond", "", _cast.size)
	_second.pressed.connect(cast_requested.emit.bind(true))
	_second.hide()
	_heal.name = "Heal"
	_heal.text = "Heilung · %d Mana" % Spells.COST.heal
	_heal.tooltip_text = "Bis zu %d Leben heilen · Klick oder Leertaste" % Spells.HEAL
	_heal.accessibility_description = _heal.tooltip_text
	_heal.size = Vector2(192, 46)
	Dialog.style_button(_heal)
	_heal.pressed.connect(heal_requested.emit)
	add_child(_heal)
	_wrath = _control("Wrath", "Glockenklang · 2× rechts", Vector2(231, 44))
	_wrath.add_theme_font_size_override("font_size", 16)
	_wrath.tooltip_text = "Glockenklang mit einem rechten Doppelklick oder hier per Klick auslösen."
	_wrath.accessibility_name = _wrath.tooltip_text
	_wrath.pressed.connect(func(): wrath_requested.emit())
	_calling = _control("Calling", "", Vector2(111, 46))
	_calling.add_theme_font_size_override("font_size", 16)
	_calling.pressed.connect(func(): calling_requested.emit())
	_wrath.hide()
	set_muted(false)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_button.position = (size - _button.size) * 0.5 + Vector2.DOWN * 96
	_next_wave.position = Vector2(size.x * 0.5 - 230, 32)
	_leave.position = Vector2(size.x * 0.5 + 10, 32)
	if _run and _run.arena and _run.finished():
		_button.position.x -= 121
		_leave.position = _button.position + Vector2(286, 2)
	var bottom := Vector2(size.x * 0.5, size.y)
	var compact := _blocked and not _conversation
	var unit := 0.77 if _run else 0.75
	var offset := 112.0 if _run else 96.0
	if _conversation:
		unit = Tracery.unit(size)
		offset = 122 * unit
	elif compact:
		unit = 0.54
		offset = 50
	var row := bottom - Vector2(0, offset)
	for i in _quick.size():
		var slot := _quick[i]
		slot.size = Vector2.ONE * 96 * unit
		slot.position = row + Vector2(-480 + i * 108.5, 0) * unit - slot.size * 0.5
		slot.conversation = _conversation
		slot.queue_redraw()
	for orb in [_life, _mana]:
		orb.size = Vector2.ONE * 126 * unit
		orb.position = row + Vector2(-641 if orb == _life else 640, 0) * unit - orb.size * 0.5
	_wrath.position = bottom + Vector2(-565, -248)
	var cursor := bottom + Vector2(-502, -48)
	for button in [_bag, _skills, _cast, _second]:
		button.position = cursor
		cursor.x += button.size.x + 7
	_calling.position = bottom + Vector2(-626, -48)
	_sound.position = bottom + Vector2(403, -48)
	_heal.position = _sound.position - Vector2(_heal.size.x + 7, 0)
	_pause.position = bottom + Vector2(456, -48)
	_backdrop.queue_redraw()
	queue_redraw()


func _control(key: String, caption: String, dimensions: Vector2) -> ActionButton:
	var button := ActionButton.new()
	button.name = key
	button.text = caption
	button.size = dimensions
	button.configure()
	add_child(button)
	return button


func reset(journey: Journey, game: Encounter, camera: Camera3D) -> void:
	numbers.clear()
	_idle_position = Vector2.INF
	_journey = journey
	_run = journey.active_run
	_game = game
	_camera = camera
	_targets.clear()
	_distant_enemies.clear()
	_button.hide()
	_next_wave.hide()
	_leave.hide()
	_wrath.hide()
	_pause.show()
	_sound.show()
	_bag.show()
	_skills.show()
	_show_actions()
	_calling.visible = _run == null
	_calling.tooltip_text = "Klasse nach der Heimkehr wechseln" if journey.visiting else "Klasse wechseln"
	_calling.text = "Klasse [C]"
	_calling.tooltip_text += " · " + Journey.Calling.NAMES[journey.inventory.calling]
	# Nach den Dialogen einfügen, damit die Plätze auch beim Belegen erreichbar sind.
	if _quick.is_empty():
		for key: int in Inventory.KEYS:
			var slot := QuickSlot.new(key)
			add_child(slot)
			slot.pressed.connect(quick_requested.emit.bind(key))
			_quick.append(slot)
		_layout()
	block_controls(false)
	refresh_quick()
	_until = 0
	_rang = 0
	_notice_until = 0
	_changed = Time.get_ticks_msec()


func _show_actions() -> void:
	_read.visible = not _reading_title().is_empty()
	_read.position.y = 92 if _run and (_run.guardian_bonus > 0 or _run.channel) else 60
	var resting := _run != null and _run.arena != null and _run.arena.resting
	_next_wave.visible = resting
	_leave.visible = resting
	_cast.visible = _run != null and not _run.finished()
	_heal.visible = _cast.visible
	var dual := _cast.visible and not _journey.skills.secondary.is_empty()
	if _second.visible != dual:
		_second.visible = dual
		_layout()


func _reading_title() -> String:
	if _run:
		return Lore.room_title(_run)
	if _near_lamp():
		return "Westlaterne"
	if _game.hero_pos.distance_to(Village.SEXTON) < 1.8:
		return "Bei den Gräbern"
	return "Namenstafel" if _journey.completed else "Am Brunnen"


func read_here() -> void:
	var title := _reading_title()
	if title.is_empty() or _read.focus_mode == FOCUS_NONE:
		return
	if _run:
		read_requested.emit(title, Lore.room(_run))
	elif _near_lamp():
		read_requested.emit(title, Lore.bridge(_journey.completed))
	elif _game.hero_pos.distance_to(Village.SEXTON) < 1.8:
		read_requested.emit(title, Lore.resident("Ivo", _journey))
	else:
		read_requested.emit(title, Lore.well(_journey))


func set_muted(muted: bool) -> void:
	_sound.muted = muted
	_sound.describe("Stumm" if muted else "Ton", "Lautstärke einstellen · M schaltet den Ton ein oder aus")
	_sound.queue_redraw()


func refresh_quick() -> void:
	var remaining := _anchor_time()
	for slot in _quick:
		slot.refresh(_journey, remaining)
	queue_redraw()


func _anchor_time() -> float:
	return _run.magic.anchor_remaining() if _run else 0.0


func block_controls(blocked: bool, assigning := false, conversation := false) -> void:
	_blocked = blocked
	_conversation = conversation
	for action in [_bag, _skills, _sound, _pause]:
		action.visible = not blocked
	_calling.visible = not blocked and not _run
	if blocked:
		for action in [_read, _cast, _second, _heal, _wrath]:
			action.hide()
	elif _journey:
		_show_actions()
	_layout()
	_next_wave.disabled = blocked
	_leave.disabled = blocked
	for button in [_bag, _skills, _cast, _second, _heal, _wrath, _sound, _pause, _calling, _read]:
		button.focus_mode = FOCUS_NONE if blocked else FOCUS_ALL
	# Die Leiste liegt zum Belegen über den Dialogen und erhält deren Schatten separat.
	var tint := Color("b1c1cd") if blocked and not assigning and not conversation else Color.WHITE
	for slot in _quick:
		slot.modulate = tint
		slot.focus_mode = FOCUS_NONE if blocked else FOCUS_ALL
		slot.disabled = blocked and not assigning


func notice(message: String, duration := 2600) -> void:
	_message = message
	_message_width = _serif.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTICE_SIZE).x
	_notice_until = Time.get_ticks_msec() + duration
	queue_redraw()


func ring() -> void:
	_rang = Time.get_ticks_msec()
	queue_redraw()


func _over_side_panel(left: float, right: float, bottom: float) -> bool:
	return bottom >= size.y - SIDE_PANEL_HEIGHT and (
		left <= _wrath.get_rect().end.x + 10 or right >= size.x * 0.5 + 277)


func over_hud(cursor: Vector2) -> bool:
	if cursor.y >= size.y - (182 if _run else 134) or (cursor.y < 158 and (cursor.x <= 320 or cursor.x >= size.x - 280)):
		return true
	if _run and _run.channel and cursor.x <= 320 and cursor.y < 174:
		return true
	if _alerts.any(func(r: Rect2): return r.has_point(cursor)):
		return true
	if _wrath.visible and _wrath.get_rect().has_point(cursor):
		return true
	if _run and _over_side_panel(cursor.x, cursor.x, cursor.y):
		return true
	if _run and cursor.y >= size.y - 254 and absf(cursor.x - size.x * 0.5) <= 265:
		return true
	return target_at(cursor) != null or _enemy_bars.any(func(r: Rect2): return r.has_point(cursor))


func target_at(cursor: Vector2) -> Variant:
	var closest: Loot
	if _run:
		# In der Hallenübersicht liegen kleine Funde dicht vor den Türen.
		var distance := clampf(0.65 * size.y / _camera.size, 12, 42)
		for item: Loot in _run.ground():
			var point: Vector2 = _run.ground()[item]
			if _game.room.reach and Encounter.Room.Bridge.hidden(point, _game.hero_pos):
				continue
			var center := _screen(point, 0.25)
			var offset := cursor.distance_to(center)
			if offset < distance:
				closest = item
				distance = offset
		# Ein direkter Treffer hat Vorrang vor dem dahinterliegenden Modell.
		if closest and distance < 20.0:
			return closest
	for target in _targets:
		if _targets[target].has_point(cursor):
			return target
	if not _run:
		return null
	if _run.current == Dungeon.CACHE and _run.plan.story and not _run.plan.story.solved():
		for point in _run.plan.story.controls():
			var top := _screen(point, 1.15 if point == Story.WEDGE else 2.15)
			if cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor, _screen(point), top)) <= 28:
				return point
	if _run.channel and _run.channel.ready:
		var base := _screen(Descent.Channel.LEVER)
		var grip := _screen(Descent.Channel.LEVER, 1.1)
		if cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor, base, grip)) <= 22:
			return _run.channel
	if not _run.inscription().is_empty() and _plate_rect().has_point(cursor):
		return _run.inscription()
	if _run.mold.is_finite() and cursor.distance_to(_screen(_run.mold, 0.6)) <= 32:
		return Descent.MOLD
	if closest:
		return closest
	if not _run.guarded() and _run.has_seam and cursor.distance_to(_screen(_run.threshold(Descent.SEAM))) <= 44:
		return Descent.SEAM
	if _run.exits_open():
		var radius := clampf(1.1 * size.y / _camera.size, 22, 64)
		for index in _run.connections():
			var point := _run.threshold(index)
			var arch := Geometry2D.get_closest_point_to_segment(cursor, _screen(point), _screen(point, 2.0))
			if cursor.distance_to(arch) <= radius:
				return index
	return null


func distant_enemy_at(cursor: Vector2) -> int:
	for index in _distant_enemies:
		if _game.room.reach and Encounter.Room.Bridge.hidden(_game.enemies[index].pos, _game.hero_pos):
			continue
		if _distant_enemies[index].has_point(cursor):
			return index
	return -1


func _screen(point: Vector2, height := 0.0) -> Vector2:
	if _run and _game.room.hall:
		height += _game.room.hall.floor_height(point)
		if _game.room.reach:
			point = Encounter.Room.Bridge.flat(point)
	return _camera.unproject_position(Vector3(point.x, height, point.y))


func reject(point: Vector2) -> void:
	_miss = point
	_until = Time.get_ticks_msec() + 400
	queue_redraw()


func refresh_view() -> void:
	# Die interpolierte Kamera kann der letzten Bewegung um ein Bild folgen.
	if (_idle_position != _game.hero_pos or _cursor != get_local_mouse_position()
			or _idle_size != _camera.size or _idle_projection != _screen(Vector2.ZERO)
			or (_run and not _waiting())):
		queue_redraw()


func _waiting() -> bool:
	# Vor dem ersten Alarm bleiben die Wachen an ihren Posten. Während
	# der Kampf-, Ziel- und Zeitanzeigen weiterhin jedes Bild zeichnen.
	return (_run.guarded() and not _run.fighting() and not _run.finished()
		and _game.route.is_empty()
		and not _run.hazard and not _run.channel and _run.magic.active.is_empty()
		and _run.skills.cooldown == 0.0 and _run.skills.energy == Skills.MAX_ENERGY
		and _run.ground().is_empty() and aim_hint.is_empty())


func _draw() -> void:
	if not _journey:
		return
	var now := Time.get_ticks_msec()
	_idle_position = Vector2.INF
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
	_life.fill("Leben", _game.hero.hp, _game.hero.max_hp)
	_mana.fill("Mana", _journey.skills.mana, Skills.MAX_MANA)
	if _blocked and not (_run and _run.finished()):
		return
	var remaining := _anchor_time()
	for slot in _quick:
		slot.update_magic(_journey, remaining)
	if rejected_wall.is_finite():
		_invalid_wall()
	if _run and _game.wrath.elapsed < _game.wrath.DURATION and _game.hero.hp > 0:
		var phase := _game.wrath.elapsed / _game.wrath.DURATION
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.018, 0.075, 0.32 * sin(PI * phase)))
	if not _run or not _run.finished():
		_show_actions()
	_title()
	_player()
	if _run and _run.finished():
		_outcome()
		return
	_targets.clear()
	_enemy_bars.clear()
	_alerts.clear()
	_distant_enemies.clear()
	if not _run:
		_village()
	else:
		_map()
		if _run.hunt:
			_road_warnings()
		if _run.guarded():
			_enemy()
		_landmarks()
		if not numbers.is_empty():
			_draw_numbers()
	if save_failed:
		var x := size.x - 178 if _run and not _run.shaft_story and _run.current == Dungeon.CHAMBER and _run.completed else size.x * 0.5
		_text(Vector2(x, 40), "Nicht gespeichert", 19, Color("ffac8c"))
	if aim_hint:
		_banner(aim_hint + "   ·   Esc abbrechen", 528, 220)
	elif now < _notice_until:
		_banner(_message, _message_width + NOTICE_PADDING, _notice_height())
	if now - _changed < 230:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.65 * (1.0 - (now - _changed) / 230.0)))
	if now < _until:
		for d in [Vector2(9, 9), Vector2(-9, 9)]:
			draw_line(_miss - d, _miss + d, PAPER, 3, true)
	if not _run or _waiting():
		# Erst das Bild nach der letzten Animation behalten, damit weder
		# ein Fehlklick noch die letzte Glockenwelle stehen bleibt.
		var changing := (not _game.route.is_empty() or now < _until or now < _notice_until
			or now - _changed < 230 or (_rang > 0 and now - _rang < 1800))
		_idle_position = Vector2.INF if changing else _game.hero_pos
		_idle_projection = _screen(Vector2.ZERO)
		_idle_size = _camera.size
		_cursor = get_local_mouse_position()


func record_damage(foe: Enemy, amount: int, selected: bool) -> void:
	var id := foe.get_instance_id()
	for entry in numbers:
		if entry.id == id and entry.age <= 0.12:
			entry.amount += amount
			entry.age = 0.0
			entry.at = foe.pos
			entry.selected = selected
			return
	if numbers.size() == 6:
		var oldest := -1
		for i in numbers.size():
			if not numbers[i].selected and (oldest < 0 or numbers[i].age > numbers[oldest].age):
				oldest = i
		if oldest < 0 and not selected:
			return
		numbers.remove_at(maxi(oldest, 0))
	numbers.append({"id": id, "at": foe.pos, "amount": amount, "age": 0.0, "selected": selected})


func advance_numbers(delta: float) -> void:
	if numbers.is_empty():
		return
	for i in range(numbers.size() - 1, -1, -1):
		numbers[i].age += delta
		if numbers[i].age >= 0.6:
			numbers.remove_at(i)
	queue_redraw()


func _draw_numbers() -> void:
	var used := _alerts + _enemy_bars
	used.append(Rect2(_screen(_game.hero_pos, PARRY_HEIGHT) - Vector2(32, 24), Vector2(64, 48)))
	if _game.target_index >= 0 and _game.target_index < _game.enemies.size():
		var mark := _screen(_game.enemies[_game.target_index].pos, 2.3)
		used.append(Rect2(mark - Vector2(40, 15), Vector2(80, 30)))
	for priority in [true, false]:
		for entry in numbers:
			if entry.selected != priority:
				continue
			var head := _screen(entry.at, 2.3) - Vector2(0, 27 + 54 * entry.age)
			for offset in [Vector2.ZERO, Vector2.UP * 26, Vector2(44, -15), Vector2(-44, -15)]:
				var pos: Vector2 = head + offset
				var box := Rect2(pos - Vector2(24, 13), Vector2(48, 26))
				if pos.y < 48 or pos.y > _playfield_bottom() - 16 or used.any(box.intersects):
					continue
				used.append(box)
				var alpha := 1.0 - smoothstep(0.35, 0.6, entry.age)
				_text(pos + Vector2.DOWN * 7, str(entry.amount), 19, Color(GOLD if priority else PAPER, alpha))
				break


func _invalid_wall() -> void:
	var axis := Magic.direction(_game.hero_pos, rejected_wall)
	var side := axis.orthogonal() * Magic.WALL_HALF_WIDTH
	var depth := axis * Magic.WALL_HALF_DEPTH
	var corners := [side + depth, side - depth, -side - depth, -side + depth]
	for i in 4:
		var a := _screen(rejected_wall + corners[i - 1])
		var b := _screen(rejected_wall + corners[i])
		draw_dashed_line(a, b, INK, 6, 12, true, true)
		draw_dashed_line(a, b, PAPER, 3, 12, true, true)
	var p := _screen(rejected_wall)
	draw_circle(p, 18, INK)
	for d in [Vector2(9, 9), Vector2(-9, 9)]:
		draw_line(p - d, p + d, PAPER, 3, true)


# Nur der Spielstand im Startmenü nennt den zuletzt besuchten Ort.
func place(run: Descent) -> String:
	if run.shaft_story:
		return "%02d · %s" % [run.shaft_floor(), ShaftBook.floor_name(run.shaft_floor())]
	if run.arena:
		return "Monsteransturm  ·  Welle %d" % run.arena.wave
	if not run.plan.expedition.is_empty():
		return REGIONS[run.plan.expedition]
	if run.current == Dungeon.CHAMBER:
		return "Glockenkammer"
	return "%d  ·  %s" % [run.depth + 1, FLOORS[run.depth]]


func _near_lamp() -> bool:
	return _game.hero_pos.distance_to(Village.WEST_LAMP) < 1.7 or _game.hero_pos.distance_to(Village.MILLER) < 1.6


func _title() -> void:
	var p := Vector2(152, 38)
	Tracery.bevel(self, Rect2(12, -20, 280, 138), 18, INK, Color("0b161dd9"), Color.TRANSPARENT)
	_text(p, "Stufe %d   ·   %d Gold" % [
		_journey.skills.level(), _journey.inventory.gold], 20, GOLD, _serif)
	if _run and _run.channel and not _run.finished():
		var channel := _run.channel
		if channel.ready:
			_text(p + Vector2(0, 28), "Schmelze · einmal auslösbar", 16, GOLD)
			_text(p + Vector2(0, 49), "Schaden an dir %d · an Gegnern %d" % [
				Descent.Hazard.DAMAGE, Descent.Hazard.FOE_DAMAGE], 15, PAPER)
		elif channel.warning:
			var time := ("%.1f s" % (ceilf(channel.remaining * 10) / 10)).replace(".", ",")
			_text(p + Vector2(0, 28), "Schmelze in " + time, 17, GOLD)
			_text(p + Vector2(0, 49), "Raus aus dem Streifen!", 17, PAPER)
	if _run and _run.guardian_bonus > 0:
		var count := _run.guardian_bonus
		var reward := "+%d Gold" % count
		var detail := " ohne Treffer" if _run.guarded() else " erhalten"
		_text(p + Vector2(0, 28), reward + detail, 15, MINT)
	elif _run and _second.visible and not _run.channel:
		_attack_status(p + Vector2.DOWN * 28)


func _village() -> void:
	Tracery.bevel(self, Rect2(size.x - 406, -20, 388, 138), 18, INK, Color("0b161dd9"), Color.TRANSPARENT)
	Tracery.divider(self, Vector2(size.x - 212, 58), 161)
	var p := Vector2(size.x - 212, 48)
	if _journey.visiting:
		_text(p, "Tor geöffnet", 28, GOLD, _heading)
		_text(p + Vector2(0, 30), "Rückkehr mit Rechtsklick", 17, MINT)
	elif _journey.shaft_cleared >= 10:
		_text(p, "Die Schicht ist übergeben", 28, GOLD, _heading)
		_text(p + Vector2(0, 30), "Das Rad schöpft. Jons Land bleibt Wasser.", 17, PAPER)
		_text(p + Vector2(0, 57), "Frühschicht · Jara und Odo · Sonntag frei", 17, MINT)
	elif _journey.completed:
		_text(p, "Die Glocke schweigt", 28, GOLD, _heading)
		_text(p + Vector2(0, 30), "Die vier Toten ruhen. Die Eimer stehen.", 17, PAPER)
		_text(p + Vector2(0, 57), "Die Äcker laufen voll. Wir schöpfen jetzt.", 17, MINT)
	else:
		_text(p, "Finde die Quelle des Läutens", 28, GOLD, _heading)
		_text(p + Vector2(0, 30), "Der Glockenstuhl ist leer.", 17, PAPER)
		_text(p + Vector2(0, 57), "Der Klang kommt von unten.", 17, MINT)
	# Die Klickflächen liegen auf den Modellen. Kein Text über dem Dorf.
	for point: Vector2 in Village.TARGETS:
		var base := Village.landmark(point)
		if point == Village.STAIRS:
			var top := _screen(base, 0.73) if _journey.completed else _screen(base - Village.Paths.FRONT, 2.87)
			var bottom := _screen(point)
			var width := bottom.distance_to(_screen(point + Village.Paths.EAST * 1.28))
			_targets[point] = Rect2(top, bottom - top).abs().grow_individual(width, 5, width, 12)
		else:
			var height := 1.57 if point in [Village.FEN, Village.FROST, Village.WEST_LAMP] else 1.86
			_body(point, base, 0.0, height, 0.46)
	if not _journey.visiting:
		_body("arena", Village.ARENA, 0.0, 0.63, 0.65)
	if _journey.completed:
		var front := Village.landmark(Village.STAIRS) + Village.Paths.FRONT * Village.PLAQUE.z
		_body("tablet", front, Village.PLAQUE.y - 0.34, Village.PLAQUE.y + 0.34, 1.06)
	if _journey.shaft_open():
		_body("shaft", Village.BOARD, 1.08, 1.93, 1.06)
	if _journey.shaft_cleared and not _journey.visiting:
		_body("shaft_log", Village.BOARD, 0.21, 0.98, 0.85)
	var view := Rect2(Vector2.ZERO, size)
	for key in _targets.keys():
		if not view.intersects(_targets[key]):
			_targets.erase(key)
	var action := _village_action(target_at(get_local_mouse_position()))
	if not action.is_empty():
		_text(Vector2(roundf(size.x * 0.5) + 460, size.y - 164), action, 19, GOLD, _serif)


func _body(key: Variant, base: Vector2, low: float, high: float, radius: float) -> void:
	var edge := Village.Paths.EAST * radius
	var upper := _screen(base - edge, high)
	var lower := _screen(base + edge, low)
	_targets[key] = Rect2(upper, lower - upper).abs()


func _village_action(key: Variant) -> String:
	match key:
		Village.SMITH: return "Schmied Raban"
		Village.MERCHANT: return "Krämerin Enna"
		Village.MILLER: return "Müllerin Jara"
		Village.SEXTON: return "Totengräber Ivo"
		Village.RESIDENT: return "Laternenwart Odo"
	return ""


func _arena_status() -> void:
	var arena := _run.arena
	var p := Vector2(size.x - 156, 42)
	Tracery.bevel(self, Rect2(size.x - 296, -20, 280, 141), 18, INK, Dialog.BASE, Dialog.EDGE)
	var text := "%d aktiv" % _game.living()
	if arena.resting:
		text = "Zeit zum Ausrüsten"
	elif arena.boss():
		text = "Schatten des Erzgießers"
	_text(p, text, 19, PAPER)
	_text(p + Vector2.DOWN * 27, "Welle %d" % arena.wave, 17, GOLD)
	var chance := "Bossfund  ·  %d %% selten" % arena.chance(arena.resting)
	if arena.boss() and not arena.resting:
		chance = "Jetzt  ·  %d %% selten" % arena.chance()
	_text(p + Vector2.DOWN * 52, chance, 16, MINT)


func _invasion(raid: Descent.Raid) -> void:
	var p := Vector2(size.x * 0.5, 108)
	var title: String = raid.NAMES[raid.kind]
	var note: String = raid.OBJECTIVES[raid.kind]
	var plate := Rect2(p - Vector2(158, 22), Vector2(316, 52))
	Tracery.bevel(self, plate, 8, INK, Dialog.BASE, Dialog.EDGE)
	_text(p, title, 19, GOLD)
	_text(p + Vector2.DOWN * 20, note, 16, PAPER)
	var badge := p + Vector2(-133, 4)
	draw_arc(badge, 15, -PI / 2, TAU - PI / 2, 32, GOLD, 2, true)
	match raid.kind:
		0:
			for i in 3:
				draw_rect(Rect2(badge + Vector2(-8, -8 + 6 * i), Vector2(16, 3)), PAPER)
		1:
			draw_circle(badge, 10, PAPER)
			draw_circle(badge + Vector2(5,-3), 9, Dialog.BASE)
		2:
			draw_circle(badge + Vector2.DOWN * 4, 6, PAPER)
			for i in 3:
				draw_circle(badge + Vector2(-7 + 7 * i, -4 - 3 * (i % 2)), 2.5, PAPER)
		3:
			draw_polyline(PackedVector2Array([badge + Vector2(-9, 6), badge + Vector2(0, -9),
				badge + Vector2(9, 6)]), PAPER, 3)


func _traps(chain: Descent.Dungeon.Room.Reach.Chain) -> void:
	for i in chain.START.size():
		if chain.spent(i):
			continue
		if not is_finite(chain.due[i]):
			if i < chain.HANDLES.size() and _game.hero_pos.distance_to(chain.HANDLES[i]) < 9:
				var tag := _screen(chain.HANDLES[i], 1.75)
				_text(tag, chain.TITLES[i], 15, PAPER)
			continue
		if i == chain.WALL:
			continue
		var shape := chain.footprint(i)
		var radial := i in [chain.KEG, chain.POWDER, chain.LAMP]
		var progress := chain.progress(i)
		var edge := PackedVector2Array()
		for j in 32:
			var axis := Vector2.from_angle(j * TAU / 32)
			if not radial:
				axis /= maxf(absf(axis.x), absf(axis.y))
			edge.append(_screen(shape.get_center() + axis * shape.size * 0.5, 0.1))
		draw_colored_polygon(edge, Color(GOLD, 0.23 + progress * 0.3))
		edge.append(edge[0])
		draw_polyline(edge, INK, 5)
		draw_polyline(edge, PAPER, 2)
		for j in range(1, 16, 2):
			draw_line(edge[j], edge[32 - j], PAPER if j < progress * 16 else INK, 2)
		if i in [chain.CART, chain.LAVA]:
			var end: Vector2 = Vector2(34, 10) if i == chain.LAVA else chain.START[chain.POWDER]
			var tip := _screen(end)
			var start := _screen(shape.get_center())
			var ray := start.direction_to(tip) * 9
			draw_line(start, tip, GOLD, 3)
			draw_polyline(PackedVector2Array([tip - ray + ray.orthogonal(), tip, tip - ray - ray.orthogonal()]), PAPER, 3)


func _road_warnings() -> void:
	_traps(_game.room.reach.chain)
	if _run.finale:
		if _game.warden.hp == 0:
			return
		var battle := _run.finale
		var title := "%s · %d" % [battle.NAMES[battle.mode], battle.wave + 1]
		var origin := Vector2(size.x * 0.5, 136 if save_failed else 96)
		_text(origin, title, 19, GOLD)
		_text(origin + Vector2.DOWN * 22, battle.AIM[battle.mode], 16, PAPER)
		return
	for vault in _game.room.reach.secrets:
		if vault.state == vault.HIDDEN or _game.hero_pos.distance_to(vault.chest) > 14:
			continue
		var text: String = ["", "Verriegelt", "Truhe öffnen", "Geborgen"][vault.state]
		if vault.state == vault.OPEN and _run.hunt.active.has(vault.slot):
			var count := 0
			for enemy in _game.enemies:
				if enemy.fighter.hp and enemy.pack == vault.slot:
					count += 1
			if count > 0:
				text = "%d Wachen" % count
		var tag := _screen(vault.chest, 1.6).clamp(Vector2(143, 125), size - Vector2(143, 152))
		_text(tag, vault.NAMES[vault.kind] + " · " + text, 15, PAPER)
	if _run.raid.slot >= 0 and _run.raid.sent > 0:
		_invasion(_run.raid)
	var road := _game.room.reach
	for foe in _game.enemies:
		if foe.chief and foe.fighter.hp:
			_chief(foe)
	var nest := road.nest
	if nest and nest.hp > 0 and nest.at.distance_to(_game.hero_pos) < 21:
		var p := _screen(nest.at, 1.9)
		var hp := "%s · %d" % [nest.title, nest.hp]
		_text(p, hp, 16, PAPER)
		_meter(p + Vector2.DOWN * 7, 114, 4, float(nest.hp) / nest.HEALTH, GOLD)


func _chief(foe: Enemy) -> void:
	var chief := foe.chief
	var badge := _screen(foe.pos, 3.6)
	var crown := PackedVector2Array([badge + Vector2(-12, -6), badge + Vector2(-6, 0),
		badge + Vector2(0, -11), badge + Vector2(6, 0), badge + Vector2(12, -6),
		badge + Vector2(9, 5), badge + Vector2(-9, 5), badge + Vector2(-12, -6)])
	draw_colored_polygon(crown, INK)
	draw_polyline(crown, GOLD, 2, true)
	if not chief.remaining:
		return
	var p := _screen(chief.point)
	if chief.current == 2:
		var end := _screen(_game.hero_pos, 0.9)
		draw_line(p, end, INK, 7)
		draw_dashed_line(p, end, PAPER, 3, 10)
	if chief.current == 3:
		draw_line(p + Vector2.LEFT * 11, p + Vector2.RIGHT * 11, PAPER, 3)
		draw_line(p + Vector2.UP * 14, p + Vector2.DOWN * 8, PAPER, 3)
	_text(badge + Vector2.UP * 21, chief.ACTIONS[chief.current], 17, PAPER)
	_ground_ring(chief.point, chief.FIRE if chief.current == 0 else 0.9, 1.0 - chief.remaining / chief.WARNING)


func _ground_ring(at: Vector2, width: float, progress: float) -> void:
	var last := _screen(at + Vector2.RIGHT * width)
	for i in range(1, 41):
		var next := _screen(at + Vector2.from_angle(i * TAU / 40) * width)
		if i % 2 or i <= progress * 40:
			draw_line(last, next, INK, 6, true)
			draw_line(last, next, PAPER if i > progress * 40 else GOLD, 3, true)
		last = next


func _road_map() -> void:
	var road := _game.room.reach
	var center := Vector2(size.x - 137, 221)
	Tracery.bevel(self, Rect2(center.x - 123, center.y - 59, 246, 139), 12, INK, Color(Dialog.BASE, 0.95), Dialog.EDGE)
	for i in road.centers.size():
		if not road.seen & (1 << i):
			continue
		var origin := _road_point(center, road.centers[i])
		for other: int in [i - 3, i + 3, i - 1, i + 1]:
			if other < 0 or other > 5 or (i + other == 5 and abs(i - other) == 1):
				continue
			draw_line(origin, _road_point(center, road.centers[other]), PAPER, 1.5)
		draw_circle(origin, 4, GOLD)
	for vault in road.secrets:
		if vault.state:
			var p := _road_point(center, vault.grip)
			draw_line(_road_point(center, road.centers[road.zone(vault.at)]), p, GOLD, 1.5)
			_diamond(p, 5, MINT if vault.state >= vault.WON else PAPER)
			if vault.state == vault.TAKEN:
				draw_line(p - Vector2.ONE * 4, p + Vector2.ONE * 4, INK, 2)
	if road.chain.spent(road.Chain.WALL):
		draw_line(_road_point(center, Vector2(13, 42)), _road_point(center, Vector2(35, 42)), MINT, 3)
	if road.seen & 2:
		var west := _road_point(center, Encounter.Room.Bridge.WEST)
		var east := _road_point(center, Encounter.Room.Bridge.EAST)
		draw_line(west, east, INK, 5)
		draw_line(west, east, GOLD, 2)
		for end in [west, east]:
			for step in 3:
				draw_line(end + Vector2(step * 2 - 3, 1 - step), end + Vector2(step * 2 - 3, -3 - step), MINT, 1.5)
	if road.opened:
		draw_line(_road_point(center, Vector2(-40, 0)), _road_point(center, Vector2(40, 0)), MINT, 2)
	for dest in _run.connections():
		var p := _road_point(center, _run.threshold(dest))
		var shape := PackedVector2Array([p + Vector2.UP * 6, p + Vector2(6, 4)])
		if dest < Descent.HOME:
			shape.append(p + Vector2.DOWN * 8)
		shape.append(p + Vector2(-6, 4))
		shape.append(shape[0])
		draw_polyline(shape, PAPER, 1.7, true)
	for i in road.events.size():
		if road.events[i] > 0:
			var spot := _road_point(center, _run.raid.sites[i].at)
			if road.events[i] >= 2:
				_diamond(spot, 5, MINT)
			else:
				draw_line(spot - Vector2.ONE * 4, spot + Vector2.ONE * 4, PAPER, 2)
	var here := _road_point(center, _game.hero_pos)
	draw_circle(here, 6, INK)
	draw_arc(here, 6, 0, TAU, 20, PAPER, 2)
	var status := "Querweg offen" if road.opened else "3 Bezirke öffnen den Querweg"
	if _run.hunt and _game.warden.hp > 0:
		status = "%d aktiv" % _game.living()
	_text(center + Vector2.DOWN * 68, status, 15, PAPER)


func _road_point(center: Vector2, point: Vector2) -> Vector2:
	point = Encounter.Room.Bridge.flat(point)
	return center + Vector2(point.x - point.y, (point.x + point.y) * 0.5) * 0.86


func _map() -> void:
	if _game.room.reach:
		_road_map()
	if _run.arena:
		_arena_status()
		return
	if _run.shaft_story:
		_shaft_map()
		return
	if _run.current == Dungeon.CHAMBER:
		if _run.completed:
			_finale()
		else:
			# Unter dem Zähler kann das helle Gitter der Gussrinne durchlaufen.
			Tracery.bevel(self, Rect2(size.x - 315, 12, 274, 87 if _game.toll else 58),
				10, INK, Color(Dialog.BASE, 0.95), Dialog.EDGE)
			_text(Vector2(size.x - 178, 53), "Die Namen im Erz", 28, GOLD, _heading)
			if _game.toll:
				_text(Vector2(size.x - 178, 81), "Spuren · %d von 4 gelesen" % _run.inscriptions.size(), 17, PAPER)
		return
	var center := Vector2(size.x - 134, 56)
	Tracery.bevel(self, Rect2(center.x - 115, -20, 230, 151), 19, Color("080b12ba"), Color("080b1200"), Color.TRANSPARENT)
	var plan := _run.plan
	if plan.version >= 9 and plan.expedition.is_empty():
		_chart(center + Vector2.UP * 4)
	else:
		_fixed_map(center)
	_text(center + Vector2(0, 67), "Seed %d  ·  v%d" % [_journey.seed_value, plan.version], 15, PAPER)
	if _run.warded:
		_text(center + Vector2(0, 94), "✧  Schreinschutz", 16, MINT)
	elif plan.mill and plan.mill.bank:
		var bank := "West" if plan.mill.bank == Dungeon.Mill.WEST else "Ost"
		_text(center + Vector2(0, 94), bank + " trocken" + (" · Rad frei" if plan.mill.released else ""), 16, MINT)


func _shaft_map() -> void:
	var center := Vector2(size.x - 137, 56)
	Tracery.bevel(self, Rect2(center.x - 123, 6, 246, 119), 12, INK, Color(Dialog.BASE, 0.95), Dialog.EDGE)
	_chart(center)
	_text(center + Vector2(0, 60), "Ebene %d von %d" % [_run.shaft_floor(), ShaftBook.FLOORS.size()], 17, PAPER)
	var hint := ""
	if _run.shaft_combat and _run._delay <= 0.0:
		hint = _run.shaft_combat.hint()
	elif not _run.guarded() and _run.current in Descent.ShaftStory.HALLS:
		hint = _run.shaft_story.objective(_run.shaft_floor(), _run.current)
	if not hint:
		return
	var point := Vector2(size.x * 0.5, 110 if _run.guarded() else 52)
	var width := minf(620, size.x - 610)
	var font_size := 19
	while font_size > 13 and _serif.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	var panel := Rect2(point - Vector2(width * 0.5 + 15, 25), Vector2(width + 30, 39))
	Tracery.bevel(self, panel, 10, INK, Dialog.BASE, Dialog.BRASS)
	_text(point, hint, font_size, GOLD, _serif)


func _chart(center: Vector2) -> void:
	var plan := _run.plan
	var edges := plan.chart(_run.visited)
	var points: Dictionary[int, Vector2] = {}
	var area := Rect2()
	for pair in edges:
		for index: int in [pair.x, pair.y]:
			var axis := plan.cell(index) - plan.cell(Dungeon.HUB)
			var point := Vector2(axis.x - axis.y, axis.x + axis.y)
			area = area.expand(point)
			points[index] = point
	var stride := Vector2(45, 56 / maxf(area.size.y, 2))
	if plan.shaft:
		stride = Vector2(187 / maxf(area.size.x, 4), 71 / maxf(area.size.y, 3))
	for index in points:
		points[index] = center + (points[index] - area.get_center()) * stride
	for pair in edges:
		var open := _run.exits_open() and _run.current in [pair.x, pair.y]
		if open and plan.shaft:
			open = (pair.x if pair.y == _run.current else pair.y) in _run.connections()
		_map_link(points[pair.x], points[pair.y], open)
	for index in points:
		_map_room(index, points[index], true, area.size.y >= 4)


func _fixed_map(center: Vector2) -> void:
	var plan := _run.plan
	var points := PackedVector2Array()
	var open_exits := _run.exits_open()
	# Zuerst die Wege zeichnen, damit sie unter den Rauten enden.
	for index in plan.cells.size():
		var axis := plan.cells[index] - plan.cells[Dungeon.HUB]
		var point := center + Vector2(axis.x - axis.y, axis.x + axis.y) * Vector2(44, 24)
		points.append(point)
		if plan.mill:
			points[index] += Vector2(0, 24)
		elif index != Dungeon.HUB:
			_map_link(center, point, open_exits and _run.current in [Dungeon.HUB, index])
	if plan.mill:
		for i in points.size():
			var j := (i + 1) % points.size()
			var open := plan.mill.released if Dungeon.CACHE in [i, j] else (i == Dungeon.ENTRY or plan.mill.bank != "")
			_map_link(points[i], points[j], open and open_exits)
	for index in points.size():
		_map_room(index, points[index], false)


func _map_room(index: int, point: Vector2, charted: bool, compact := false) -> void:
	var visited := index in _run.visited
	var fill := GOLD if visited else Dialog.MUTED
	var radius := 12.0 if compact else 14.0
	if _run.shaft_story:
		radius = 8.0
	if index == _run.current:
		fill = MINT
		draw_circle(point, radius + 3, Dialog.BASE, true, -1, true)
		draw_arc(point, radius + 1, 0, TAU, 36, PAPER, 2.5, true)
	_diamond(point, radius, Dialog.BASE)
	_diamond(point, radius - 3, fill)
	if not visited:
		_diamond(point, radius - 6, Dialog.BASE)
	if charted and visited and index in [Dungeon.ENTRY, Descent.ShaftPlan.LAST if _run.shaft_story else Dungeon.EXIT]:
		var sign_step := -1 if index == Dungeon.ENTRY else 1
		var steps := PackedVector2Array()
		for i in range(-1, 2):
			var start := point + Vector2(i * 3, i * 3 * sign_step)
			steps.append(start - Vector2(1.5, 0))
			steps.append(start + Vector2(1.5, 0))
		draw_polyline(steps, Dialog.BASE, 2.0, true)
	elif visited and index == Dungeon.EXIT:
		draw_circle(point, 3.5, Dialog.BASE, true, -1, true)


func _map_link(from: Vector2, to: Vector2, accessible: bool) -> void:
	draw_line(from, to, INK, 7, true)
	if accessible:
		draw_line(from, to, GOLD, 3.5, true)
	else:
		draw_dashed_line(from.move_toward(to, 10), to.move_toward(from, 10), Dialog.MUTED, 2, 5, true, true)


func _finale() -> void:
	var p := Vector2(size.x * 0.5, 68)
	var plate := Rect2(p - Vector2(330, 53), Vector2(660, 119))
	Tracery.bevel(self, plate, 12, Tracery.WINE, Dialog.BASE, Dialog.BRASS)
	_text(p + Vector2(0, -16), "Ketil, Erzgießer und letzter Glöckner", 30, GOLD, Dialog.INSCRIPTION)
	_text(p + Vector2(0, 15), "Er starb, als er zur Ablösung der vier an der Winde läutete.", 18, PAPER)
	for i in Descent.INSCRIPTIONS.size():
		var id: String = Descent.INSCRIPTIONS[i]
		var spot := p + Vector2((i - 1.5) * 156, 43)
		var cuts := PackedVector2Array()
		for cut: Vector2 in Inscription.CUTS[id]:
			cuts.append(spot + Vector2(-62, -6) + cut * 2.45)
		draw_polyline(cuts, GOLD, 2.25, true)
		_text(spot + Vector2.RIGHT * 10, Inscription.nameplate(id), 17, PAPER, Dialog.INSCRIPTION)


func _wave_bottom() -> float:
	# Am unteren Rand bleibt der Bogen oberhalb der Hinweise zur Aufgabe.
	return minf(size.y - 195.0, _playfield_bottom() - 3.0)


func _wave_angle(y: float, radius: float) -> float:
	return asin(clampf((_wave_bottom() - y) / radius, 0.0, 1.0))


func _waves(source: Vector2) -> void:
	var elapsed := (Time.get_ticks_msec() - _rang) / 1000.0
	if _rang > 0 and elapsed < 1.8:
		var point := _screen(source).clamp(Vector2.ONE * 35, Vector2(size.x - 35, _wave_bottom()))
		var wave := GOLD
		wave.a = 1.0 - elapsed / 1.8
		for start: float in [14, 23]:
			var radius := start + elapsed * 42
			var angle := _wave_angle(point.y, radius)
			draw_arc(point, radius, PI - angle, TAU + angle, 48, wave, 2.5, true)


func _landmarks() -> void:
	if _game.toll and _game.toll.remaining > 0:
		_waves(_game.toll.source)
	if _game.powder:
		for i in Encounter.Powder.CASKS:
			if not _game.powder.spent(i):
				_body(Encounter.Powder.POINTS[i], Encounter.Powder.POINTS[i], 0.0, 1.1, 0.43)
			if _game.powder.burning(i):
				_text(_screen(Encounter.Powder.POINTS[i], 1.95), "Weg vom Fass!", 19, GOLD)
	if _run.guarded():
		return
	if _run.plan.mill and _run.forward() == Descent.MILL_DEVICE:
		var center := _game.room.hall.belfry.get_center()
		_body(Descent.MILL_DEVICE, center, 0.0, 2.8, 1.9)
	if _run.shaft_story:
		var controls := _run.shaft_controls()
		for i in controls.size():
			var tool := controls[i]
			if tool.active:
				_body(Descent.SHAFT_CONTROL + i, tool.point + ShaftProps.MODEL_OFFSET, -0.5, 2.2, 1.2)
		if _run.shortcut() != Descent.NONE:
			_body(Descent.SHORTCUT, ShaftProps.MODEL_OFFSET, -0.5, 2.2, 1.2)


func _plate_rect() -> Rect2:
	var center := _screen(_run.inscription_point(), 0.34)
	var width := maxf(24, size.y * 0.86 / _camera.size)
	return Rect2(center - Vector2.ONE * (width * 0.5), Vector2.ONE * width)


func _offscreen(point: Vector2) -> bool:
	return (_run == null or _game.room.hall != null) and (point.x < 10 or point.x > size.x - 10
		or point.y < 130 or point.y > _playfield_bottom())


func _arrow(rect: Rect2, point: Vector2, color: Color) -> void:
	var axis := _screen(_game.hero_pos).direction_to(point)
	var side := 1 if axis.x > 0 else -1
	var center := rect.get_center() + Vector2.RIGHT * side * (rect.size.x / 2 - 17)
	var tip := center + axis * 8
	var tail := center - axis * 6
	var wing := axis.orthogonal() * 6
	draw_colored_polygon(PackedVector2Array([tail - wing, tip, tail + wing, center - axis * 3]), color)


func _banner(message: String, width: float, height: float) -> void:
	var center := Vector2(size.x * 0.5, size.y - height)
	var box := Rect2(center - Vector2(width * 0.5, 28), Vector2(width, 42))
	Tracery.bevel(self, box, 13, Dialog.HEADER, Dialog.BASE, Dialog.BRASS, 1.5)
	for x: float in [box.position.x + 14, box.end.x - 14]:
		Tracery.gem(self, Vector2(x, box.get_center().y), 5, GOLD)
	_text(center, message, NOTICE_SIZE, PAPER, _serif)


func _notice_height() -> float:
	# Glockenklang sitzt links neben der zentrierten Leiste, auch im Breitbild.
	if _message_width + NOTICE_PADDING <= BAR_WIDTH:
		return 220
	# Lange Meldungen stehen oberhalb von Paradefenster und Blutrausch.
	return 303


func _playfield_bottom() -> float:
	# Die Meldung über der Aktionsleiste darf keine Gegneranzeigen verdecken.
	if aim_hint:
		return size.y - 254
	return size.y - (_notice_height() + 34 if Time.get_ticks_msec() < _notice_until else 192)


func _rail() -> void:
	var top := 178.0 if _run else 134.0
	if _blocked:
		top = 227 * Tracery.unit(size) if _conversation else 90.0
	if _conversation:
		var texture_size := Tracery.MIST.get_size()
		var start := Vector2.DOWN * texture_size.y * Tracery.MIST_SPLIT
		_backdrop.draw_texture_rect_region(Tracery.MIST, Rect2(0, size.y - top, size.x, top),
			Rect2(start, texture_size - start))
	else:
		Tracery.mist(_backdrop, Rect2(0, size.y - top, size.x, top), 36)
	var left := _life.get_rect().get_center()
	var right := _mana.get_rect().get_center()
	if _quick.is_empty():
		return
	var unit := _quick[0].size.x / 96.0
	for side: int in [-1, 1]:
		var orb := left if side == -1 else right
		var sprig := Transform2D(0.0, Vector2(-side, 1) * unit, 0.0, orb)
		_backdrop.draw_polyline(sprig * PackedVector2Array([Vector2(62, 16), Vector2(69, 4),
			Vector2(76, -1), Vector2(86, 0), Vector2(94, -4), Vector2(102, 1)]), Dialog.BRASS, 1.4, true)
		_backdrop.draw_polyline(sprig * PackedVector2Array([Vector2(75, 0), Vector2(86, -5),
			Vector2(90, -10)]), GOLD, 1, true)
	_backdrop.draw_line(left + Vector2.RIGHT * 70 * unit, right - Vector2.RIGHT * 70 * unit,
		Dialog.BRASS, 1, true)
	for i in _quick.size() - 1:
		var point := _quick[i].get_rect().get_center().lerp(_quick[i + 1].get_rect().get_center(), 0.5)
		Tracery.gem(_backdrop, point, 2.4, GOLD)


func _player() -> void:
	var center := Vector2(roundf(size.x * 0.5), size.y)
	_resource(_life, "Leben", _game.hero.hp, _game.hero.max_hp)
	_resource(_mana, "Mana", _journey.skills.mana, Skills.MAX_MANA)
	var combat := _run != null and _run.guarded() and not _run.finished()
	_wrath_status(combat)
	if _run and _run.finished():
		return
	var line := center + Vector2.UP * (184 if _run else 12)
	if _run:
		var energy_at := line - Vector2(351, 2)
		_skill_status(energy_at)
		_meter(energy_at + Vector2.DOWN * 10, 230, 4, _journey.skills.energy / Skills.MAX_ENERGY, GOLD)
		_text(line + Vector2.LEFT * 115, _cast.caption, 14, PAPER)
		if _second.visible:
			_text(line + Vector2.RIGHT * 74, _second.caption, 14, PAPER)
		else:
			_attack_status(line + Vector2.RIGHT * 74)
		_text(line + Vector2.RIGHT * 312, "Zauber · Rechtsklick", 14, MINT)
	else:
		_text(line - Vector2(260, 0), Journey.Calling.NAMES[_journey.inventory.calling], 18, GOLD, _serif)
		_attack_status(line)
		_text(line + Vector2.RIGHT * 260, "Zauber · Rechtsklick", 17, PAPER, _serif)
	if not _run:
		return
	_tips(center + Vector2(460, -237))


func _resource(orb: Globe, title: String, current: int, maximum: int) -> void:
	var center := orb.get_rect().get_center()
	_text(center + Vector2.UP * 5, title, 17, PAPER, _serif)
	_text(center + Vector2.DOWN * 16, "%d / %d" % [current, maximum], 15, PAPER)


func _wrath_status(combat: bool) -> void:
	var wrath := _game.wrath
	_wrath.visible = _run != null and not _run.finished() and wrath.charge == wrath.REQUIRED
	if _game.room.reach and _game.streak:
		var at := _wrath.position + Vector2(115, -54)
		# Ein bereits ausgelöster Schlag behält seine Stärke bis zum Ende.
		var radius := wrath.radius if wrath.power == 120 else wrath.reach()
		var damage := wrath.power if wrath.power == 120 else wrath.damage()
		_text(at, "%d Siege · %d m · %d Schaden" % [_game.streak, radius, damage], 16, GOLD)
	if combat and _game.rush_bonus() > 0:
		var rush := Rect2(_wrath.position - Vector2(0, 38), Vector2(_wrath.size.x, 36))
		Dialog.inset(self, rush)
		_text(rush.get_center() + Vector2.DOWN * 4, "»  Blutrausch  +%d %%" % _game.rush_bonus(), 17, PAPER)
		_meter(rush.get_center() + Vector2.DOWN * 13, 217, 3,
			maxf(0, _game.rush_remaining) / Encounter.RUSH_TIME, GOLD)
	if _run and not _run.finished() and wrath.charge > 0 and not _wrath.visible:
		var label := "Glockenklang   %d/%d" % [wrath.charge, wrath.REQUIRED]
		var center := _wrath.position + _wrath.size * 0.5
		Dialog.inset(self, _wrath.get_rect())
		_text(center + Vector2.DOWN * 5, label, 17, GOLD)
		var start := _wrath.position + Vector2.DOWN * 41
		draw_line(start, start + Vector2.RIGHT * 231 * wrath.remaining / wrath.INTERVAL, GOLD, 3)


func _attack_status(at: Vector2) -> void:
	var action := "Angriff" if _game.attacking else "Schlagbereit"
	if _game.guarding:
		action = "Parade"
	elif _game.hero.counter:
		action = "Pfeil zurück" if _game.reflecting() else "Konter"
	elif _game.hero.follow_up and _game.hero.phase != Fighter.Phase.IDLE:
		action = TECHNIQUES[_game.hero.technique]
	elif _game.hero.phase == Fighter.Phase.RECOVERY:
		action = "Erholung"
	elif not _game.route.is_empty():
		action = "In Bewegung"
	if _game.effects.bound > 0.0:
		action = "Festgehalten"
	elif _game.effects.poison > 0.0:
		action = "Vergiftet"
	elif _game.effects.pace() < 1.0:
		action = "Verlangsamt"
	elif _game.effects.jammed > 0.0:
		action = "Schild verklemmt"
	elif _game.effects.scent > 0.0:
		action = "Rattenspur"
	_text(at, "%d Schaden · %s" % [_game.hero.damage, action], 14, GOLD)


func _tips(right: Vector2) -> void:
	var combat := _run.guarded()
	if not combat and not (_run.arena or _run.contract or _run.shaft_story):
		return
	var parry := _game.parry_target() if combat else -1
	if not combat or not _game.alert or parry >= 0 or _run.patrol:
		var margin := 52 if parry >= 0 else 25
		var plaque := Rect2(right - Vector2(TIP_WIDTH * 0.5, margin), Vector2(TIP_WIDTH, margin + 39))
		Tracery.bevel(self, plaque, 9, Dialog.HEADER, Dialog.BASE, Dialog.EDGE)
	if _run.arena and _run.arena.resting:
		_text(right, "Weiter mit vollem Leben und Kraft", 17, GOLD)
		_text(right + Vector2.DOWN * 26, "Bis zu +%d Mana" % Descent.Arena.MANA, 17, PAPER)
	elif _run.patrol:
		if parry >= 0:
			_combat_tip(right, parry)
		else:
			_text(right, "Die Ausgänge bleiben offen.", 18, GOLD)
			_text(right + Vector2.DOWN * 26, "Kämpfe oder lauf weiter.", 16, PAPER)
	elif _run.shaft_story and not combat:
		var title := "Schicht %d" % _run.shaft_story.level
		if _run.shaft_story.level == 1:
			title = "%d von 12 Schwellen" % _run.shaft_story.thresholds()
		elif _run.shaft_story.level == 6:
			title = "%d von 40 Plätzen" % _run.shaft_story.tied()
		elif _run.shaft_story.level == 8:
			title = "%d von 40 Riemen" % _run.shaft_story.released()
		var action := "Mausrad · Übersicht"
		if _run.shaft_story.objective(_run.shaft_floor(), _run.current):
			action = "Klicken oder [E] für den nächsten Griff"
		_text(right, title, 17, GOLD)
		_text(right + Vector2.DOWN * 26, action, 15, PAPER)
	elif _run.contract and not _run.guarded():
		var title := "Verteidigung" if _run.contract.id == Descent.Contract.DEFEND else "Bergung"
		_text(right, title, 19, GOLD)
		_text(right + Vector2(0, 26), _run.contract.hint(), 16, PAPER)
	else:
		_combat_tip(right, parry)


func _skill_status(at: Vector2) -> void:
	var skill := _journey.skills
	var state := skill.readiness(_game)
	var hint := _action_status(_cast, skill.active, state)
	var ink := MINT if state == State.READY else GOLD
	if skill.secondary:
		var second := skill.readiness(_game, true)
		_action_status(_second, skill.secondary, second)
		if second == State.READY and state != State.READY:
			hint = "Platz 2 bereit"
			ink = MINT
	if skill.mark_time() > 0:
		var next: String = Skills.SPECIALIZATIONS[skill.specialization].next
		hint = ("%s · %.1f s" % [Skills.NAMES[next], ceilf(skill.mark_time() * 10) / 10]).replace(".", ",")
		ink = MINT
	_text(at, "%d Kraft   ·   %s" % [int(skill.energy), hint], 16, ink)


func _action_status(button: ActionButton, id: String, state: State) -> String:
	var skill := _journey.skills
	var cost: int = Skills.ACTIONS[id].cost
	var fill := 1.0 - skill.cooldown / Skills.WAIT if state == State.COOLDOWN else minf(1.0, skill.energy / cost)
	var ready := state == State.READY
	button.charge(id, 1.0 if ready else fill, ready)
	var hint := "Bereit"
	match state:
		State.INACTIVE: hint = "Kein Ziel"
		State.LOCKED: hint = "Gesperrt"
		State.COOLDOWN:
			var seconds := ceilf(skill.cooldown * 10) / 10.0
			hint = ("Noch %.1f s" % seconds).replace(".", ",")
		State.ENERGY:
			var missing := cost - int(skill.energy)
			hint = "1 fehlt" if missing == 1 else "%d fehlen" % missing
		State.RANGE: hint = "Näher heran"
		State.COVER: hint = "Sicht versperrt"
		State.WINDUP: hint = "Warte auf Ausholen"
		State.RECOVERY: hint = "Warte auf Erholung"
		State.FULL: hint = "Leben voll"
	var detail := "%d" % cost
	if ready and skill.mark_time() > 0:
		detail = "Jetzt!"
	elif state == State.COOLDOWN:
		detail = hint.trim_prefix("Noch ")
	elif state == State.ENERGY:
		detail = "−%d" % (cost - int(skill.energy))
	var caption := "%s · %s" % [Skills.NAMES[id], detail]
	var lines := PackedStringArray([Skills.NAMES[id] + " · " + Skills.details(id), Skills.effect(id)])
	var weapon: Loot = _journey.inventory.equipped.get(Loot.WEAPON)
	if weapon and Loot.TRAITS.get(_game.hero.weapon_affix, {}).get("skill", "") == id:
		lines.append(weapon.effect())
	lines.append(hint + " · Zum Einsetzen anklicken · Übersicht [K]")
	button.caption = caption
	button.tooltip_text = "\n".join(lines)
	button.accessibility_name = caption + "\n" + button.tooltip_text
	return hint


func _trap_first() -> bool:
	var hazard := _run.hazard
	if not hazard or not hazard.warning:
		return false
	var remaining := (1.0 - hazard.progress) * hazard.WARNING
	for foe in _game.enemies:
		if foe.fighter.phase == Fighter.Phase.WINDUP:
			if _run.warded or (1.0 - foe.fighter.progress()) * foe.fighter.windup <= remaining:
				return false
	return true


func _combat_tip(right: Vector2, index: int) -> void:
	# Der Ausweichtext einer Salve oder Falle darf die Parade nicht verdecken.
	if index >= 0:
		_parry_hint(right, _game.enemies[index])
	var toll := _game.toll
	if toll and toll.busy():
		if toll.remaining > 0.0:
			var title := "Doppelschlag  %d/2" % toll.beat if toll.beat else "Nachhall"
			var time := ("%.1f" % (ceilf(toll.remaining * 10) / 10)).replace(".", ",")
			_text(right, title + "  ·  " + time + " s", 18, GOLD)
			var hint := "Hinter die Gussform oder hinaus!"
			if not toll.exposed(_game.hero_pos):
				hint = "Außer Reichweite" if _game.hero_pos.distance_to(toll.source) >= toll.RADIUS else "In Deckung"
			_text(right + Vector2(0, 26), hint, 18, PAPER)
		else:
			_text(right, "Nachhall verklungen", 18, GOLD)
			_text(right + Vector2(0, 26), "Jetzt kontern!", 18, MINT)
		return
	if _trap_first():
		var title := "Eisspur" if _run.hazard.line else "Dornenkreis"
		var hint := "Locke Gegner ins Zeichen." if _run.warded else "Verlasse die Markierung!"
		if _run.hazard.cross:
			title = "Sporenkreuz"
			if not _run.warded:
				hint = "Zwischen die Linien!"
		_text(right, title + ("  ·  Geschützt" if _run.warded else ""), 18, GOLD)
		_text(right + Vector2(0, 26), hint, 18, PAPER)
		return
	if _game.warden.hp == 0:
		return
	if _game.squad and _game.enemies.filter(func(e): return e.fighter.phase == Fighter.Phase.WINDUP).size() > 1:
		_text(right, "Spieß und Pfeil", 18, GOLD)
		_text(right + Vector2(0, 26), "Weiche beiden Bahnen aus.", 18, PAPER)
		return
	for foe in _game.enemies:
		if foe.aftershock > 0.0 and foe.fighter.phase != Fighter.Phase.WINDUP:
			var time := ("%.1f" % (ceilf(foe.aftershock * 10) / 10)).replace(".", ",")
			_text(right, "2 · Nachschlag in %s s" % time, 18, GOLD)
			_text(right + Vector2(0, 26), _escape_hint(foe), 18, PAPER)
			return
		if foe.volley and foe.fighter.phase == Fighter.Phase.WINDUP:
			_text(right, "Pfeilsalve", 18, GOLD)
			_text(right + Vector2(0, 26), "Weiche beiden Pfeilen seitlich aus.", 18, PAPER)
			return
	for foe in _game.enemies:
		if foe.fighter.phase != Fighter.Phase.WINDUP:
			continue
		if index >= 0 and foe != _game.enemies[index]:
			continue
		var hint := "Weiche seitlich aus." if foe.line else "Verlasse den Kreis."
		match foe.kind:
			"ash_drake": hint = "Geh unter einen Flügel."
			"chain_penitent": hint = "Geh dicht an die Kettenhand."
			"black_knight": hint = "Umgehe den Schild."
			"plague_reeve", "thorn_widow", "wick_mother": hint = "Ein Hieb unterbricht den Angriff."
			"bog_toad", "salt_scorpion", "slag_boar", "shaft_bat": hint = "Seitlich ausweichen, dann kontern."
			"archer", "skeleton_axe": hint = "Weiche dem Pfeil seitlich aus."
			"lancer", "skeleton_pike": hint = "Geh dem Spieß aus der Bahn."
			"cantor": hint = "Im inneren Kreis bist du sicher."
			"mage": hint = "Verlasse den Höllenkreis."
			"stalker": hint = "Wechsle die Laufrichtung."
			"hound", "gnome": hint = "Geh einen Schritt zurück."
			"vampire": hint = "Raus aus dem Blutkreis."
			"stag": hint = "Weiche dem Geweih seitlich aus." if foe.line else "Weg von den Hufen!"
			"moth": hint = "Verlasse beide Augenflecken."
			"owl": hint = "Unter den Flügeln ist es sicher." if foe.inner > 0 else "Verlasse den Frostkreis."
			"boss": hint = "Weiche seitlich aus." if foe.line else "Verlasse den Kreis."
		if _run.shaft_combat and foe.line:
			hint = "Weiche seitlich aus."
		if foe.parryable() and foe.threatens(_game.hero_pos, _game.room):
			if _game.guarding:
				hint = "In Deckung"
			elif foe.parry_attempted:
				hint = "Parade verpasst · Ausweichen!"
			elif foe.parry_open():
				hint = "Jetzt parieren!  [F]"
		var title := _enemy_name(foe) + " holt aus"
		if foe.aftershock > 0.0:
			title = "1 · Angriff    2 · " + ("Kreis" if foe.resonance == "step" else "Ring")
		_text(right, title, 18, GOLD)
		_text(right + Vector2(0, 26), hint, 18, PAPER)
		return
	if _game.hero.counter:
		_text(right, "Perfekt!" if _game.hero.perfect_counter else "Pariert!", 20, MINT)
		var reply: String = "Pfeil zurück" if _game.reflecting() else TECHNIQUES[_game.hero.technique]
		var factor := ("%.1f" % _game.hero.counter_factor()).replace(".", ",")
		_text(right + Vector2(0, 26), reply + "   ·   " + factor + "× Schaden", 17, PAPER)
		return
	if _game.sentries and _game.enemies[_game.target_index].waiting:
		if _game.alert:
			_text(right, _enemy_name(_game.enemies[_game.target_index]) + " wartet", 18, GOLD)
			_text(right + Vector2(0, 26), "Zum Angriff anklicken", 17, PAPER)
		else:
			_text(right, "Zwei Wachposten", 18, GOLD)
			_text(right + Vector2(0, 26), "Nutze die Felsen als Deckung.", 17, PAPER)
		return
	var protected := _game.chant_target()
	if protected:
		_text(right, "Kantor schützt den " + _enemy_name(protected), 18, GOLD)
		_text(right + Vector2(0, 26), "Trenne sie an einem Pfeiler.", 17, PAPER)
		return
	var guard := _game.enemies[0]
	if guard.fighter.hp > 0 and not guard.resonance.is_empty():
		_text(right, "Nach dem Angriff", 18, GOLD)
		_text(right + Vector2(0, 26), _escape_hint(guard), 18, PAPER)
		return
	if not _game.alert:
		_text(right, "Gegner zum Angriff anklicken", 18, PAPER)
		_text(right + Vector2(0, 26), "Parade · Mausrad drücken oder [F]", 17, PAPER)


func _escape_hint(foe: Enemy) -> String:
	return "Verlasse den markierten Kreis!" if foe.resonance == "step" else "In die Mitte oder aus dem Ring!"


func _parry_hint(right: Vector2, foe: Enemy) -> void:
	var start := right - Vector2(126, 38)
	var length := 252.0
	var window := length * minf(1.0, Enemy.PARRY_WINDOW / foe.fighter.windup)
	var perfect := length * Enemy.PERFECT_WINDOW / foe.fighter.windup
	var zone := start + Vector2.RIGHT * (length - window)
	draw_rect(Rect2(start - Vector2(4, 4), Vector2(length + 8, 15)), INK)
	draw_rect(Rect2(start, Vector2(length, 7)), Color("62554a"))
	draw_rect(Rect2(zone, Vector2(window, 7)), MINT)
	var end := start + Vector2.RIGHT * length
	draw_rect(Rect2(end - Vector2(perfect, 3), Vector2(perfect, 13)), INK)
	draw_rect(Rect2(end - Vector2(perfect, 3), Vector2(perfect, 13)), GOLD, false, 2.0)
	draw_line(zone + Vector2.UP * 4, zone + Vector2.DOWN * 11, PAPER, 2)
	var cursor := start + Vector2(length * foe.fighter.progress(), 3.5)
	_diamond(cursor, 10, INK)
	_diamond(cursor, 7, PAPER)
	if not foe.parry_open():
		return
	var mark := _screen(_game.hero_pos, PARRY_HEIGHT)
	draw_circle(mark, 17, INK)
	draw_circle(mark, 15, MINT, false, 2.0, true)
	if foe.parry_open(Enemy.PERFECT_WINDOW):
		draw_circle(mark, 19, GOLD, false, 2.0, true)
	_text(mark + Vector2.DOWN * 7, "F", 20, PAPER)


func _bar_height(kind: String) -> float:
	if kind in ["hound", "gnome"]:
		return 1.8
	if kind in ["stag", "owl", "moth"]:
		return 4.65
	return 3.8 if kind in ["boss", "troll"] else 3.1


# Reserviere die Fläche bis zum F über dem Kopf. Der Balken endet
# 28 Pixel unter seinem Anker, der Kreis beginnt 17 über der Marke.
func _bar_y(p: Vector2, head: Vector2, feet: float, half_width: float) -> float:
	var gap := absf(p.x - head.x) - half_width
	var lift := (1.0 - smoothstep(30, 130, gap)) * (1.0 - smoothstep(68, 168, p.y - feet))
	var y := lerpf(p.y, minf(p.y, head.y - 48), lift)
	return clampf(y, 116.0 if save_failed else 76.0, _playfield_bottom() - 28)


func _bar_positions() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var head := _screen(_game.hero_pos, PARRY_HEIGHT)
	var feet := _screen(_game.hero_pos).y
	for foe in _game.enemies:
		var height := _bar_height(foe.kind)
		if foe.kind == "troll" and foe.fighter.phase == Fighter.Phase.WINDUP:
			height += 1.0
		var p := _screen(foe.pos, height) + Vector2.UP * 14
		p.y = _bar_y(p, head, feet, 110)
		points.append(p)
	var pair := points.size() >= 2 and _game.enemies[0].fighter.hp > 0 and _game.enemies[1].fighter.hp > 0
	var left := 0 if pair and points[0].x < points[1].x else 1
	# Erst Platz für Titel und Karte lassen, dann den verbleibenden Abstand prüfen.
	for i in points.size():
		points[i].x = clampf(points[i].x, _bar_left(points[i].y), _bar_right(points[i].y))
	# Bei nahen Gegnern würden übereinander gestapelte Balken den größeren verdecken.
	if pair and absf(points[0].x - points[1].x) < 225 and absf(points[0].y - points[1].y) < 230:
		var y := minf(points[0].y, points[1].y)
		var center := (points[0].x + points[1].x) * 0.5
		y = _bar_y(Vector2(center, y), head, feet, 223)
		center = clampf(center, _bar_left(y) + 113, _bar_right(y) - 113)
		points[left] = Vector2(center - 113, y)
		points[1 - left] = Vector2(center + 113, y)
	return points


func _bar_left(y: float) -> float:
	return 390.0 if y < 184 else 114.0


func _bar_right(y: float) -> float:
	if _game.room.reach and y < 320:
		return size.x - 330
	var top := 124 if not _run.shaft_story and _run.current == Dungeon.CHAMBER else 210
	return size.x - (330 if y < top else 114)


# Die Wachen behalten ihre Anzeigen und Klickziele. Für jeden weiteren
# Gegner erst seitlich ausweichen, bei vollen Reihen nach oben oder unten.
func _ambush_bar(p: Vector2) -> Vector2:
	var head := _screen(_game.hero_pos, PARRY_HEIGHT)
	var keep := Rect2(head - Vector2(24, 18), Vector2(48, 50))
	for row: int in [0, -1, 1, -2, 2, -3, 3]:
		var y := p.y + row * (ENEMY_BAR.size.y + 5)
		if y < (116 if save_failed else 76) or y > _playfield_bottom() - 28:
			continue
		var left := _bar_left(y)
		var right := _bar_right(y)
		var best := Vector2.INF
		var candidates := PackedFloat32Array([clampf(p.x, left, right)])
		for bar in _enemy_bars:
			candidates.append(bar.position.x - ENEMY_BAR.end.x - 6)
			candidates.append(bar.end.x - ENEMY_BAR.position.x + 6)
		for x in candidates:
			if x < left or x > right or absf(x - p.x) >= absf(best.x - p.x):
				continue
			var rect := Rect2(Vector2(x, y) + ENEMY_BAR.position, ENEMY_BAR.size)
			if not keep.intersects(rect) and not _enemy_bars.any(rect.intersects):
				best = Vector2(x, y)
		if best.is_finite():
			return best
	return p


func _frost_mark(at: Vector2) -> void:
	# Zwei versetzte Hälften unterscheiden die Marke auch ohne Farbe vom Ziel.
	for side: int in [-1, 1]:
		var edge := at + Vector2(side * 11, -side * 2)
		for y: int in [-1, 1]:
			var tip := at + Vector2(side * 3, y * 10 - side * 2)
			draw_line(edge, tip, INK, 7, true)
			draw_line(edge, tip, Color("a9f6ff"), 3, true)


func _skill_mark(at: Vector2) -> void:
	var skill := _journey.skills
	var counter := skill.specialization == "counter"
	var color := MINT if counter else Color("ff9c89")
	var progress: float = skill.mark_time() / Skills.SPECIALIZATIONS[skill.specialization].window
	draw_circle(at, 14, INK)
	draw_arc(at, 12, -PI / 2, TAU * progress - PI / 2, 28, color, 2.5, true)
	if counter:
		for side in [-1, 1]:
			var ray := Vector2(side * 5, 5)
			draw_line(at - ray, at + ray, PAPER, 3, true)
	else:
		draw_circle(at + Vector2.DOWN * 3, 5, color)
		draw_colored_polygon(PackedVector2Array([at + Vector2.UP * 8, at + Vector2(-5, 3),
			at + Vector2(5, 3)]), color)


func _horde() -> void:
	var count := 0 if _run.arena else _game.reserve
	for i in _game.enemies.size():
		var foe := _game.enemies[i]
		if foe.fighter.hp == 0:
			continue
		count += 1
		var selected := i == _game.target_index
		var warning := foe.fighter.phase == Fighter.Phase.WINDUP
		var frozen := i in _run.magic.frost.targets
		var marked := _journey.skills.marked == foe.fighter and _journey.skills.mark_time() > 0
		if not (selected or warning or frozen or marked) or _offscreen(_screen(foe.pos, 1.0)):
			continue
		var mark := _screen(foe.pos, 2.3)
		if marked:
			_skill_mark(mark + Vector2.RIGHT * 27)
		if frozen:
			_frost_mark(mark + Vector2.LEFT * 27 if selected or warning else mark)
		if selected:
			_diamond(mark, 10, INK)
			_diamond(mark, 8, GOLD)
			_diamond(mark, 4, INK)
		if warning:
			var alert := mark + Vector2.UP * (24 if selected else 6)
			_alerts.append(Rect2(alert - Vector2(15, 15), Vector2(30, 30)))
			draw_circle(alert, 13, INK)
			draw_circle(alert, 12, GOLD, false, 1.5, true)
			_text(alert + Vector2.DOWN * 7, "!", 21, PAPER)
	# Die gemeinsame Anzeige versperrt auch im Gedränge keine Klickziele.
	var target := _game.enemies[_game.target_index]
	var center := Vector2(size.x * 0.5, 83 if save_failed else 43)
	var panel := Rect2(center - Vector2(152, 34), Vector2(304, 70))
	_enemy_bars.append(panel)
	Tracery.bevel(self, panel, 9, Color(Dialog.HEADER, 0.95), Dialog.BASE, Dialog.BRASS)
	var body := _screen(target.pos, 1.0)
	if _offscreen(body):
		_distant_enemies[_game.target_index] = panel
		_arrow(panel, body, GOLD)
	var title := "Verlieshorde" if _game.enemies[0].kind.begins_with("skeleton") else "Ansturm"
	if _run.finale:
		title = "Ansturm"
	elif _run.shaft_waves:
		title = "Gruppe %d" % (_run._wave + 1)
	if _game.ambushed:
		title = "Hinterhalt"
	elif _run.patrol:
		title = "Streiftrupp"
	elif _run.arena:
		title = "Welle %d" % _run.arena.wave
	if target.chief:
		var chief := target.chief
		var active := chief.current if chief.remaining > 0 else chief.power(target)
		_text(center + Vector2.UP * 8, chief.ACTIONS[active], 21, GOLD, _heading)
	else:
		_text(center + Vector2.UP * 8, "%s   ·   %d übrig" % [title, count], 22, GOLD, _heading)
	_health(center + Vector2.DOWN * 3, 248, 6, target.fighter, BLOOD)
	_text(center + Vector2(-60, 28), _enemy_name(target), 16, PAPER)
	_text(center + Vector2(82, 28), _score(target.fighter), 15, PAPER)


func _squad() -> void:
	# Behalte auch bei einem Ausfall die Nummern und Klickziele der übrigen Wachen.
	var count := _game.squad_members.size()
	var marks: Array[Vector2] = [_screen(_game.hero_pos, PARRY_HEIGHT)]
	for i in count:
		var foe := _game.enemies[i]
		if foe.fighter.hp == 0:
			continue
		var selected := i == _game.target_index
		var center := Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * 184, 100 if save_failed else 60)
		var panel := Rect2(center - Vector2(89, 38), Vector2(178, 76))
		_enemy_bars.append(panel)
		_distant_enemies[i] = panel
		Tracery.bevel(self, panel, 10, Tracery.WINE if selected else Tracery.IRON,
			INK, GOLD if selected else Dialog.BRASS, 2 if selected else 1)
		if selected:
			_diamond(center + Vector2.DOWN * 39, 8, GOLD)
		_text(center + Vector2.UP * 12, "%d · %s" % [i + 1, Enemy.NAMES[foe.kind]], 17, PAPER)
		_health(center, 138, 7, foe.fighter, BLOOD)
		if _journey.skills.marked == foe.fighter and _journey.skills.mark_time() > 0:
			_skill_mark(center + Vector2(70, 19))
		var state := _score(foe.fighter)
		if foe.fighter.phase == Fighter.Phase.WINDUP:
			state = "!   Holt aus   !"
		_text(center + Vector2.DOWN * 28, state, 16, PAPER)
		var body := _screen(foe.pos, 1.0)
		var mark := _screen(foe.pos, _bar_height(foe.kind) * 0.84)
		while marks.any(func(p): return mark.distance_to(p) < 40):
			mark.y -= 40
		if _offscreen(body) or mark.y < panel.end.y + 25:
			_arrow(Rect2(center + Vector2(-85, 7), Vector2(170, 28)), body, GOLD)
			continue
		marks.append(mark)
		_alerts.append(Rect2(mark - Vector2(20, 20), Vector2(40, 40)))
		if i in _run.magic.frost.targets:
			_frost_mark(mark + Vector2.LEFT * 32)
		if selected:
			_diamond(mark, 21, GOLD)
			_diamond(mark, 18, INK)
		else:
			draw_circle(mark, 13, INK)
			draw_circle(mark, 13, PAPER, false, 1, true)
		_text(mark + Vector2.DOWN * 6, str(i + 1), 17, PAPER)


func _enemy_name(foe: Enemy) -> String:
	if foe.chief:
		return foe.chief.name
	if _run.shaft_combat:
		return _run.shaft_combat.name_of(_game.enemies.find(foe))
	return "Gießerschatten" if _run.arena and foe.kind == "boss" else Enemy.NAMES[foe.kind]


func _enemy() -> void:
	if _game.warden.hp == 0:
		return
	if _game.squad:
		_squad()
		if not _game.ambushed:
			return
	var thread := _chant_thread()
	if not thread.is_empty():
		draw_polyline(thread, INK, 5, true)
		draw_polyline(thread, MINT, 2, true)
		for i in [0, 6, 12]:
			_diamond(thread[i], 6, INK)
			_diamond(thread[i], 4, MINT)
	if _game.horde:
		_horde()
		return
	var points := _bar_positions()
	for i in _game.enemies.size():
		var foe := _game.enemies[i]
		var enemy := foe.fighter
		if enemy.hp == 0 or (_game.squad and not foe.from_corner):
			continue
		var p := _ambush_bar(points[i]) if foe.from_corner else points[i]
		_enemy_bars.append(Rect2(p + ENEMY_BAR.position, ENEMY_BAR.size))
		var body := _screen(foe.pos, _bar_height(foe.kind) * 0.4)
		if _offscreen(body):
			var handle := Rect2(p - Vector2(110, 48), Vector2(220, 60))
			_distant_enemies[i] = handle
			Tracery.bevel(self, handle, 9, Tracery.IRON, INK, Dialog.EDGE)
			_arrow(handle, body, GOLD)
		var message := _enemy_name(foe)
		var color := PAPER
		if enemy.phase == Fighter.Phase.WINDUP:
			message = "!  Ausweichen  !"
			color = Color("ffbf76")
			if foe.parryable() and foe.threatens(_game.hero_pos, _game.room):
				if _game.guarding:
					message = "Parade"
				elif not foe.parry_attempted and foe.parry_open():
					message = "Parade  [F]"
		elif foe.aftershock > 0.0:
			message = "Nachschlag!"
			color = GOLD
		elif enemy.phase == Fighter.Phase.RECOVERY:
			message = "Erschöpft"
			color = MINT
		if i == _game.target_index and _game.enemies.size() > 1:
			_diamond(p + Vector2(0, 18), 6, GOLD)
		_text(p + Vector2(0, -35), message, 22, color, _serif)
		_health(p, 154, 9, enemy, BLOOD)
		if _journey.skills.marked == enemy and _journey.skills.mark_time() > 0:
			_skill_mark(p + Vector2(64, 18))
		if i in _run.magic.frost.targets:
			_frost_mark(p + Vector2.LEFT * 94)
		if not foe.resonance.is_empty():
			var badge := p + Vector2.RIGHT * 94
			draw_circle(badge, 13, INK)
			draw_circle(badge, 10, PAPER, false, 2, true)
			if foe.resonance == "step":
				draw_circle(badge, 6, PAPER)
			else:
				draw_circle(badge, 6, PAPER, false, 2, true)
		_text(p + Vector2(0, -12), _enemy_score(foe), 15, PAPER)


func _chant_thread() -> PackedVector2Array:
	var points := PackedVector2Array()
	var gnome := _game.chant_target()
	if not gnome:
		return points
	# Der Faden verläuft auf Schulterhöhe. Die Ringgrenzen bleiben am Boden frei.
	var source := _screen(gnome.cantor.pos, 1.65)
	var end := _screen(gnome.pos, 0.94)
	var rise := clampf(source.distance_to(end) * 0.18, 12, 34)
	for i in 13:
		var t := i / 12.0
		points.append(source.lerp(end, t) + Vector2.UP * (4 * rise * t * (1 - t)))
	return points


func _enemy_score(foe: Enemy) -> String:
	var score := _score(foe.fighter)
	if not foe.resonance.is_empty():
		return ("Schrittfänger" if foe.resonance == "step" else "Hohlklang") + "   ·   " + score
	if _game.sentries:
		return ("Wartet" if foe.waiting else "Alarm") + "   ·   " + score
	if foe.fighter.is_protected():
		return "Geschützt   ·   " + score
	return score


func _score(actor: Fighter) -> String:
	return "%d / %d" % [actor.hp, actor.max_hp]


func _health(center: Vector2, width: float, height: float, actor: Fighter, color: Color) -> void:
	_meter(center, width, height, float(actor.hp) / actor.max_hp, color)


func _meter(center: Vector2, width: float, height: float, fraction: float, color: Color) -> void:
	var bar := Rect2(center - Vector2(width, height) * 0.5, Vector2(width, height))
	draw_rect(bar.grow(4), INK)
	draw_rect(bar.grow(2), Dialog.BRASS, false, 1)
	bar.size.x *= fraction
	draw_rect(bar, color.darkened(0.36))
	draw_rect(Rect2(bar.position, bar.size * Vector2(1, 0.7)), color)
	draw_rect(Rect2(bar.position, bar.size * Vector2(1, 0.2)), color.lightened(0.43))
	for side in [-1, 1]:
		Tracery.gem(self, center + Vector2(side * (width * 0.5 + 6), 0), 5, GOLD)


func defeat() -> void:
	for control in [_bag, _sound, _skills, _cast, _second, _heal, _wrath, _pause, _read]:
		control.hide()
	block_controls(true)
	_button.show()
	if _run.arena:
		_leave.show()
		_leave.disabled = false
		_layout()
	_button.grab_focus()


func _outcome() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Dialog.SHADE)
	var center := size * 0.5
	Dialog.frame(self, Rect2(center - Vector2(304, 171), Vector2(608, 342)))
	_text(center + Vector2(0, -64), "Niederlage", 46, GOLD, _heading)
	Tracery.divider(self, center + Vector2(0, -39), 220)
	_text(center, "Du startest wieder vor diesem Kampf.", 22, PAPER)
	_text(center + Vector2(0, 38), "Seed %d    ·    %d Schaden    ·    %d Leben" % [
		_journey.seed_value, _game.hero.damage, _game.hero.max_hp], 18, GOLD)


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP * radius, p + Vector2.RIGHT * radius,
		p + Vector2.DOWN * radius, p + Vector2.LEFT * radius]), color)


func _text(center: Vector2, content: String, height: int, color: Color,
		font: Font = Dialog.BODY) -> void:
	var start := (center - Vector2(620, 0)).round()
	draw_string_outline(font, start, content, HORIZONTAL_ALIGNMENT_CENTER, 1240, height, 5, Color(INK, color.a))
	draw_string(font, start, content, HORIZONTAL_ALIGNMENT_CENTER, 1240, height, color)
