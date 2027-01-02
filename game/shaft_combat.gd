extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Enemy = Encounter.Enemy
const Lane = preload("res://game/shaft_lane.gd")
const Trial = preload("res://game/shaft_trial.gd")
const TYPES := [
	["skeleton_pike", "Pfahlwache", "boss", "Pfahlzieher"],
	["skeleton_sword", "Zehntknecht", "boss", "Zehntner"],
	["gnome", "Formknecht", "boss", "Former"],
	["lancer", "Klopfer", "cantor", "Feldkantor"],
	["troll", "Lastträger", "troll", "Armabdruck"],
	["skeleton_pike", "Dollenwache", "boss", "Steuermann"],
	["skeleton_sword", "Schaber", "boss", "Zöllner"],
	["vampire", "Bürge", "vampire", "Käufer mit dem nassen Kopf"],
	["lancer", "Sielwache", "lancer", "Deichvogt"],
	["skeleton_sword", "Nachgänger", "boss", "Leere Schicht"],
]

var game: Encounter
var floor_no: int
var trial: Trial
var roles: Dictionary[Enemy, int] = {}
var reprisals: Array[Lane] = []
var remaining := 0.0
var side_used := false
var cover := Vector2.INF
var stone := Vector2.INF
var muffled := false
var threads: Dictionary[Enemy, Enemy] = {}
var echo: Lane
var _copyist: Enemy
var _echo_stone := false
var _source: Enemy


func _init(number: int, encounter: Encounter) -> void:
	floor_no = number
	game = encounter


static func elite_kind(level: int) -> String:
	return TYPES[level - 1][0]


static func boss_kind(level: int) -> String:
	return TYPES[level - 1][2]


func name_of(index: int) -> String:
	var foe := game.enemies[index]
	if trial:
		return TYPES[trial.level - 1][3]
	if roles.has(foe):
		return TYPES[roles[foe] - 1][1]
	return Enemy.NAMES[foe.kind]


func setup(elite_types: Array, boss: bool) -> void:
	threads.clear()
	roles.clear()
	_clear()
	trial = Trial.new(ceili(floor_no / 4.0), game) if boss else null
	stone = Vector2(1.02, 2.1) if 9 in elite_types else Vector2.INF
	cover = Vector2.INF
	if not boss and (side_used and floor_no in [2, 7, 10] or floor_no in [5, 6, 8] or 5 in elite_types):
		cover = Vector2(-2, 2)
	elif not boss and floor_no == 2:
		cover = Vector2(2, 2)
	elif not boss and floor_no in [4, 9, 11, 13, 14, 15, 16, 23, 25, 26, 28, 34]:
		cover = Vector2(-2, 2)
	var linked := false
	for i in game.enemies.size():
		var foe := game.enemies[i]
		var role: int = elite_types[i] if i < elite_types.size() else 0
		if foe.line or foe.kind in ["mage", "cantor"]:
			foe.cover = cover
		if floor_no == 15 and foe.kind == "gnome" and not game.chant_target():
			for singer in game.enemies:
				if singer.kind == "cantor" and singer.pos.distance_to(foe.pos) <= Enemy.CHANT_REACH:
					foe.receive_chant(singer, game.room)
					break
		if role == 0 or boss:
			continue
		roles[foe] = role
		foe.fighter.max_hp = 24
		foe.fighter.hp = foe.fighter.max_hp
		foe.fighter.damage = 15
		foe.fighter.windup = 1.1
		foe.fighter.reach = 3.25
		if role in [2, 3, 5, 7]:
			foe.line = true
			foe.radius = 0.62
			foe.cover = cover
		if role == 4:
			foe.wall_wave = true
			foe.radius = 0.6
		if role == 6:
			foe.radius = 0.72
		if role == 7 and floor_no == 26 and not linked:
			linked = true
			for other in game.enemies:
				if other.kind == "cantor":
					foe.receive_chant(other, game.room)
					break
		if role == 8:
			foe.fighter.max_hp = 36
			_bind(i, elite_types)
			continue
		if role == 10:
			foe.fighter.reach = foe.radius
			foe.fighter.damaged.connect(_interrupt_echo.bind(i))
			continue
		foe.struck.connect(_counter)
	if 10 in elite_types:
		for foe in game.enemies:
			if roles.get(foe, 0) != 10:
				foe.struck.connect(_remember)


func _counter(foe: Enemy) -> void:
	if not reprisals.is_empty():
		return
	_source = foe
	match roles[foe]:
		1: reprisals.append(Lane.new(foe.end, foe.center, foe.radius, foe.center))
		2:
			var side := foe.center.direction_to(foe.end).orthogonal() * 2.2
			for other in roles:
				if roles[other] == 2 and other != foe and other.fighter.hp > 0:
					_source = other
					break
			reprisals.append(Lane.new(foe.aim - side, foe.aim + side, 0.62, _source.pos))
		3: reprisals.append(Lane.new(foe.center, foe.end, foe.radius, foe.center))
		4:
			reprisals.append(Lane.new(foe.center, foe.end, foe.radius, foe.center))
			reprisals.append(Lane.new(foe.end, foe.center, foe.radius, foe.end))
		5:
			var lane := Lane.new(foe.center, foe.end, 0.86, foe.center)
			if lane.contains(cover):
				_source = null
				foe.fighter.interrupt()
				return
			reprisals.append(lane)
		6:
			var side := foe.center.direction_to(foe.end).orthogonal() * 1.24
			reprisals.append(Lane.new(foe.end + side, foe.center + side, 0.54, foe.center))
		7: reprisals.append(Lane.new(foe.end, foe.end + fold(foe) * 3.2, 0.63, foe.end))
		9:
			var offset := current_side(foe) * 1.02
			reprisals.append(Lane.new(foe.end + offset, foe.center + offset, 0.79, foe.center, 1.32))
	remaining = reprisals[0].duration
	game.extra_attack = true


func advance(delta: float) -> void:
	if game.finished():
		_clear()
		return
	if trial:
		trial.advance(delta)
		return
	for source: Enemy in threads.keys():
		var target := threads[source]
		if floor_no == 31 and threads.size() > 1 and target.fighter.hp == 0:
			# Nur nach dem Fall der Wache. Am Pfosten gelöste Fäden bleiben getrennt.
			_bind(game.enemies.find(source), [], true)
			target = threads[source]
		if (source.fighter.hp == 0 or target.fighter.hp == 0 or source.stagger > 0.0
				or source.fighter.interrupted or pin(source).distance_to(game.hero_pos) <= Trial.REACH):
			threads.erase(source)
	if echo:
		_advance_echo(delta)
		return
	if reprisals.is_empty():
		return
	if _source.fighter.hp == 0 or _source.stagger > 0.0:
		_clear()
		return
	remaining = move_toward(remaining, 0.0, delta)
	if remaining > 0.0:
		return
	var lane: Lane = reprisals.pop_front()
	var hit := lane.contains(game.hero_pos) and game.room.clear(lane.origin, game.hero_pos) and not _sheltered(lane)
	if hit:
		game.hero.take_damage(11, game.hero.is_protected(), lane.origin, &"trap")
	if attacker_role() == 5:
		_charge(lane, hit)
	if attacker_role() == 4 and floor_no == 14 and side_used and not muffled and not reprisals.is_empty():
		muffled = true
		reprisals.clear()
	if reprisals.is_empty():
		var current := attacker_role() == 9
		_clear()
		_copy(lane, current)
	else:
		remaining = reprisals[0].duration


func _sheltered(lane: Lane) -> bool:
	if attacker_role() == 9:
		return game.hero_pos.distance_to(stone) <= Trial.REACH
	if not cover.is_finite() or not _source.cover.is_finite():
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(cover, lane.origin, game.hero_pos)
	return nearest.distance_to(cover) < 0.95


func _clear() -> void:
	echo = null
	_copyist = null
	_source = null
	reprisals.clear()
	game.extra_attack = false
	remaining = 0.0


func attacker_role() -> int:
	return roles.get(_source, 0) if _source else 0


func hint() -> String:
	if game.finished():
		return ""
	if trial:
		return trial.hint
	if echo:
		return "Doppelkontur · Weiche quer aus oder triff den Nachgänger!"
	match attacker_role():
		2: return "Staub von der Seite · Hinter die Schütte!"
		3: return "Abdruck · Bleib draußen, bis die Rippen schließen."
		4: return "Zweite Welle · Hinter den Pfeiler!" if reprisals.size() == 2 else "Rücklauf · Seitlich bleiben!"
		5: return "Ansturm · Weiche gegen die Querstriche aus."
		6: return "Ruder kehrt außen zurück · Bleib am Drehzapfen."
		7: return "Quer zur Kreide · Bleib auf der Seite ohne Eselsohr."
		9: return "Rückstrom an den Zacken · Halte den Hochstein!"
	if not threads.is_empty() and not game.extra_attack:
		return "Faden · Zum Pfosten laufen oder den Bürgen treffen."
	return "Tau straff · Bleib neben der gekerbten Bahn." if game.extra_attack else ""


func _charge(lane: Lane, hit: bool) -> void:
	var side := lane.start.direction_to(lane.end).orthogonal() * 1.65
	for foe in game.enemies:
		if foe == _source or foe.fighter.hp == 0 or not foe.movable() or not lane.contains(foe.pos):
			continue
		if game.room.can_step(foe.pos, foe.pos + side) and game._spaced(foe, foe.pos + side):
			foe.pos += side
			foe.stagger_for(0.38)
	if hit and game.room.can_step(game.hero_pos, game.hero_pos + side):
		game.stop_actions()
		game.hero_pos += side
	if game.room.can_step(_source.pos, lane.end) and game._spaced(_source, lane.end):
		_source.pos = lane.end


func fold(foe: Enemy) -> Vector2:
	var next := 1
	for other in roles:
		if other == foe:
			break
		if roles[other] == 7:
			next *= -1
	return foe.center.direction_to(foe.end).orthogonal() * next


func _bind(index: int, elite_types: Array, relay := false) -> void:
	var source := game.enemies[index]
	var partner := -1
	# Nur Kampfteilnehmer können gebunden werden. Zeugen gehören zur Kulisse.
	for offset in range(1, game.enemies.size()):
		var other := (index + offset) % game.enemies.size()
		var target := game.enemies[other]
		var role: int = elite_types[other] if other < elite_types.size() else roles.get(target, 0)
		if role == 8 or target.fighter.hp == 0 or target in threads.values():
			continue
		if partner == -1:
			partner = other
		if (floor_no == 29 and target.kind == "skeleton_pike") or role == 10:
			partner = other
			break
	if partner < 0:
		return
	var guard := game.enemies[partner]
	threads[source] = guard
	if not relay:
		source.fighter.damaged.connect(_sever.bind(index))
	guard.fighter.damaged.connect(_feed.bind(index, partner))


func pin(source: Enemy) -> Vector2:
	var rank := 0
	for other in roles:
		if other == source:
			break
		if roles[other] == 8:
			rank += 1
	return Vector2.LEFT.rotated(rank * PI) * 2.45


func _sever(index: int) -> void:
	threads.erase(game.enemies[index])


func _feed(index: int, other: int) -> void:
	var source := game.enemies[index]
	if threads.get(source) == game.enemies[other] and source.fighter.hp > 0:
		source.fighter.hp = mini(source.fighter.max_hp, source.fighter.hp + 6)


func current_side(foe: Enemy) -> Vector2:
	return foe.center.direction_to(foe.end).orthogonal() * (-1.0 if foe.fighter.follow_up else 1.0)


func _remember(foe: Enemy) -> void:
	# Bei einer Schlagfolge kopiert der Nachgänger erst die letzte Bahn.
	if reprisals.is_empty():
		_copy(Lane.new(foe.center, foe.end if foe.line else foe.center, foe.radius, foe.pos, 1.0, foe.inner))


func _copy(lane: Lane, current := false) -> void:
	for other in roles:
		if roles[other] == 10 and other.fighter.hp > 0 and other.stagger == 0.0:
			_copyist = other
			_echo_stone = current
			echo = lane
			remaining = 1.0
			game.extra_attack = true
			return


func _interrupt_echo(index: int) -> void:
	if _copyist == game.enemies[index]:
		_clear()


func _advance_echo(delta: float) -> void:
	remaining = move_toward(remaining, 0.0, delta)
	if _copyist.fighter.hp == 0 or _copyist.stagger > 0 or _copyist.fighter.interrupted:
		_clear()
	elif is_zero_approx(remaining):
		var safe := _echo_stone and game.hero_pos.distance_to(stone) <= Trial.REACH
		if not safe and echo.contains(game.hero_pos) and game.room.clear(echo.origin, game.hero_pos):
			game.hero.take_damage(11, game.hero.is_protected(), echo.origin, &"trap")
		_clear()
