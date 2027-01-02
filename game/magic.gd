extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Enemy = preload("res://game/enemy.gd")
const FrostMarks = preload("res://game/frost_marks.gd")
const Room = preload("res://game/room.gd")
const Skills = preload("res://game/skills.gd")
const Spells = preload("res://game/spells.gd")

const REACH := 12.0
const BALL_SPEED := 14.0
const BLAST := 1.85
const RADIUS := 2.65
const WALL_HALF_WIDTH := 4.0
const WALL_HALF_DEPTH := 1.8
const INTERVAL := 0.5
const STEPS := 20
const RAYS := 14
const FROST_TIME := 1.0
const FROST_WIDTH := 0.65
const LURE_REACH := 6.0
const LURE_LIMIT := 3
const ANCHOR_REACH := 7.0
const ANCHOR_TIME := 3.0

signal burst(point: Vector2)


# Spielregel und Darstellung benutzen dieselben Punkte und dieselbe Zeit.
class Effect:
	var id: String
	var age := 0.0
	var duration := 0.0
	var origin: Vector2
	var center: Vector2
	var axis: Vector2
	var paths: Array[PackedVector2Array] = []
	var struck: Array[int] = []
	var followers: Array[Enemy] = []
	var waiting := false
	var fading := false
	var step := 0
	var ticks := 0
	var steam := false


var frost := FrostMarks.new()
var active: Array[Effect] = []
var hits: Array[int] = []
var _rng := RandomNumberGenerator.new()


func _init(value: int) -> void:
	_rng.seed = value


func _anchor() -> Effect:
	for spell in active:
		if spell.id == "anchor":
			return spell
	return null


func anchor_remaining() -> float:
	var anchor := _anchor()
	return anchor.duration - anchor.age if anchor else 0.0


func end_wave() -> void:
	# Flammen und Geschosse dürfen noch ausklingen, Ziele dieser Welle verfallen.
	frost.clear()
	for spell in active:
		spell.fading = true
	var index := active.find_custom(func(spell): return spell.id == "lure")
	if index >= 0:
		_update_lure(active[index], true)
		active.remove_at(index)
	var anchor := _anchor()
	if anchor:
		active.erase(anchor)


func next_group() -> void:
	# Ein während der Pause gewirkter Zauber behält seine Restzeit.
	hits.clear()
	active = active.filter(func(spell): return not spell.fading)
	for spell in active:
		spell.struck.clear()


func unavailable(id: String, game: Encounter, skills: Skills) -> String:
	if id not in skills.spells or id not in Spells.COST:
		if id in Spells.LESSONS:
			return "Lerne den Zauber bei %s im Dorf." % Spells.LESSONS[id].teacher
		return "Finde zuerst das Zauberbuch eines teuflischen Magiers."
	if id == "anchor":
		var anchor := _anchor()
		if anchor:
			return _recall_error(game, anchor.center)
	if skills.mana < Spells.COST[id]:
		return "Du brauchst %d Mana." % Spells.COST[id]
	if id == "portal" or game.hero.hp <= 0:
		return "Dieser Zauber ist hier nicht verfügbar."
	if active.any(func(spell): return spell.id == id):
		return "Dieser Zauber wirkt noch."
	return ""


static func _recall_error(game: Encounter, point: Vector2) -> String:
	if game.hero_pos.distance_to(point) > ANCHOR_REACH:
		return "Reifanker außer Reichweite · höchstens %d m" % ANCHOR_REACH
	if not game.room.can_step(game.hero_pos, point):
		return "Rückweg zum Reifanker versperrt."
	for foe in game.enemies:
		if foe.fighter.hp == 0:
			continue
		var closest := point if point == game.hero_pos else Geometry2D.get_closest_point_to_segment(
			foe.pos, game.hero_pos, point)
		if foe.pos.distance_to(closest) < 2.0 * Room.RADIUS:
			return "Rückweg zum Reifanker versperrt."
	return ""


static func wall_error(game: Encounter, point: Vector2) -> String:
	if not point.is_finite() or Room.Bridge.flat(game.hero_pos).distance_to(Room.Bridge.flat(point)) > REACH:
		return "Außer Reichweite · höchstens %d m" % REACH
	if not game.room.walkable(point):
		return "Kein freier Boden"
	if not game.room.clear(game.hero_pos, point):
		return "Ziel hinter Deckung"
	return ""


static func direction(origin: Vector2, target: Vector2) -> Vector2:
	var axis := Room.Bridge.flat(origin).direction_to(Room.Bridge.flat(target))
	return Vector2.RIGHT if axis.is_zero_approx() else axis


static func wall_contains(spell: Effect, point: Vector2, room: Room) -> bool:
	var offset := point - spell.center
	# Auch die äußersten Flammen liegen nach einer Drehung noch auf der Kante.
	return (absf(spell.axis.dot(offset)) <= WALL_HALF_DEPTH + 0.00001
		and absf(spell.axis.cross(offset)) <= WALL_HALF_WIDTH + 0.00001
		and room.walkable(point) and room.clear(spell.center, point))


func cast(id: String, game: Encounter, skills: Skills, point := Vector2.INF) -> String:
	var failure := unavailable(id, game, skills)
	if failure:
		return failure
	if id == "anchor":
		var anchor := _anchor()
		if anchor:
			game.stop_actions()
			game.hero_pos = anchor.center
			active.erase(anchor)
			return ""
	var spell := Effect.new()
	spell.id = id
	spell.origin = game.hero_pos
	spell.center = spell.origin
	if id == "anchor":
		spell.duration = ANCHOR_TIME
	elif id == "heal":
		if game.hero.hp == game.hero.max_hp:
			return "Dein Leben ist schon voll."
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + Spells.HEAL)
		spell.duration = 0.8
	elif id == "lure":
		spell.duration = 2.0
		_lure(spell, game)
		spell.waiting = spell.followers.is_empty()
	else:
		if id in ["fireball", "wall"]:
			var aimed := id == "wall" and point != Vector2.INF
			if aimed:
				failure = wall_error(game, point)
				if failure:
					return failure
			var target := point if aimed else _target(game)
			if id == "fireball" and not target.is_finite() and game.room.reach and game.room.reach.nest:
				var nest := game.room.reach.nest
				if nest.hp and game.hero_pos.distance_to(nest.at) <= REACH and game.room.clear(game.hero_pos, nest.at):
					target = nest.at
			if id == "fireball" and not target.is_finite() and point.is_finite():
				target = Room.Bridge.flat(game.hero_pos).move_toward(Room.Bridge.flat(point), REACH)
				if Room.Bridge.upper(point):
					target += Room.Bridge.SHIFT
				if not game.room.clear(game.hero_pos, target):
					return "Ziel hinter Deckung"
			if not target.is_finite():
				return "Kein freies Ziel in %d m Reichweite." % REACH
			spell.axis = direction(spell.origin, target)
			if id == "fireball":
				if game.room.reach and Room.Bridge.upper(spell.origin) != Room.Bridge.upper(target):
					spell.origin = Room.Bridge.flat(spell.origin) + (Room.Bridge.SHIFT if Room.Bridge.upper(target) else Vector2.ZERO)
					spell.center = spell.origin
				spell.duration = spell.origin.distance_to(target) / BALL_SPEED + 0.32
			else:
				spell.center = target
				spell.duration = 4.0
		elif id == "ring":
			spell.duration = 3.0
		else:
			frost.begin(skills)
			spell.duration = FROST_TIME + 0.4
			_branch(spell, game)
		if game.warden.hp > 0:
			game.alert_group()
	skills.mana -= Spells.COST[id]
	active.append(spell)
	return ""


func _lure(spell: Effect, game: Encounter) -> void:
	if not game.alert:
		return
	var candidates: Array[int] = []
	for i in game.enemies.size():
		var foe := game.enemies[i]
		var distance := spell.center.distance_to(foe.pos)
		if distance <= LURE_REACH and foe.can_follow_echo(distance) and game.room.clear(spell.center, foe.pos):
			candidates.append(i)
	candidates.sort_custom(func(a: int, b: int):
		var left := spell.center.distance_squared_to(game.enemies[a].pos)
		var right := spell.center.distance_squared_to(game.enemies[b].pos)
		return a < b if left == right else left < right)
	for index in candidates.slice(0, LURE_LIMIT):
		var foe := game.enemies[index]
		foe.deceived = true
		foe.echo = spell.center
		foe.echo_remaining = spell.duration - spell.age
		spell.followers.append(foe)


func _update_lure(spell: Effect, finished: bool) -> void:
	for i in range(spell.followers.size() - 1, -1, -1):
		var foe := spell.followers[i]
		if finished or foe.fighter.hp == 0 or not foe.echo.is_finite():
			foe.echo = Vector2.INF
			spell.followers.remove_at(i)
		else:
			foe.echo_remaining = spell.duration - spell.age


func _target(game: Encounter) -> Vector2:
	# Beim Angriff gilt das ausgewählte Ziel, sonst der nächste sichtbare Gegner.
	var best := REACH
	var point := Vector2.INF
	for foe in game.enemies:
		if foe.fighter.hp <= 0 or (game.attacking and foe.fighter != game.warden):
			continue
		var distance := Room.Bridge.flat(game.hero_pos).distance_to(Room.Bridge.flat(foe.pos))
		if distance <= best and game.room.clear(game.hero_pos, foe.pos):
			point = foe.pos
			best = distance
	return point


func _branch(spell: Effect, game: Encounter) -> void:
	var first := _rng.randf_range(0, TAU)
	for i in RAYS:
		var axis := Vector2.from_angle(first + i * TAU / RAYS)
		var path := PackedVector2Array([spell.origin])
		var bend := _rng.randf_range(-PI, PI)
		for j in STEPS:
			bend += _rng.randf_range(0.52, 1.12)
			var angle := sin(bend) * 0.66 + _rng.randf_range(-0.24, 0.24)
			var point := path[-1] + axis.rotated(angle) * 0.44
			if not game.room.clear(path[-1], point):
				break
			path.append(point)
		spell.paths.append(path)


func advance(delta: float, game: Encounter) -> void:
	hits.clear()
	frost.advance(delta, game.weapon_hit)
	for i in range(active.size() - 1, -1, -1):
		var spell := active[i]
		spell.age = minf(spell.duration, spell.age + delta)
		match spell.id:
			"fireball": _fireball(spell, game)
			"ring", "wall": _burn(spell, game)
			"frost": _freeze(spell, game)
			"lure":
				if spell.waiting and spell.age < spell.duration:
					_lure(spell, game)
					spell.waiting = spell.followers.is_empty()
				_update_lure(spell, is_equal_approx(spell.age, spell.duration))
				if not spell.waiting and spell.followers.is_empty():
					spell.age = spell.duration
			"anchor":
				if is_zero_approx(spell.duration - spell.age):
					spell.age = spell.duration
		if spell.age >= spell.duration:
			active.remove_at(i)


func _fireball(spell: Effect, game: Encounter) -> void:
	if spell.ticks:
		return
	var flight := spell.duration - 0.32
	var next := spell.origin + spell.axis * BALL_SPEED * minf(flight, spell.age)
	# Die Kugel explodiert am ersten Gegner auf der Bahn oder am Zielpunkt.
	var nearest := INF
	var point := next
	var direct := -1
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp <= 0:
			continue
		var hit := next if spell.center == next else Geometry2D.get_closest_point_to_segment(foe.pos, spell.center, next)
		if hit.distance_to(foe.pos) <= 0.5 and spell.center.distance_to(hit) < nearest:
			if game.room.clear(hit, foe.pos):
				nearest = spell.center.distance_to(hit)
				point = hit
				direct = i
	spell.center = point
	if spell.age < flight and is_inf(nearest):
		return
	spell.ticks = 1
	spell.duration = spell.age + 0.32
	if direct >= 0 and game.enemies[direct].mirror:
		if game.room.clear(point, game.hero_pos):
			game.hero.take_damage(9, game.hero.is_protected(), point, &"blast")
		return
	burst.emit(point)
	var ward := game.chant_target()
	if game.powder:
		for i in Encounter.Powder.POINTS.size():
			var site: Vector2 = Encounter.Powder.POINTS[i]
			if point.distance_to(site) <= BLAST and game.room.clear(point, site):
				game.powder.light(i)
	if game.room.reach:
		var chain := game.room.reach.chain
		for i in [chain.KEG, chain.OIL, chain.POWDER]:
			var site: Vector2 = chain.START[i]
			if point.distance_to(site) <= BLAST and game.room.clear(point, site):
				chain.trigger(i)
	if game.room.reach and game.room.reach.nest:
		var nest := game.room.reach.nest
		if point.distance_to(nest.at) <= BLAST and game.room.clear(point, nest.at):
			nest.hit(34)
	spell.steam = frost.impact(direct, game, point, BLAST)
	for i in game.enemies.size():
		var foe := game.enemies[i]
		var distance := point.distance_to(foe.pos)
		if (distance <= BLAST or is_equal_approx(distance, BLAST)) and game.room.clear(point, foe.pos):
			_hit(game, i, 34, ward, point, &"blast")


func _burn(spell: Effect, game: Encounter) -> void:
	if spell.id == "ring":
		spell.center = game.hero_pos
	if game.powder:
		for i in Encounter.Powder.OIL:
			var site: Vector2 = Encounter.Powder.POINTS[i]
			if spell.id == "wall":
				if wall_contains(spell, site, game.room):
					game.powder.light(i)
			elif site.distance_to(spell.center) <= RADIUS and game.room.clear(spell.center, site):
				game.powder.light(i)
	while spell.ticks * INTERVAL < spell.age:
		spell.ticks += 1
		if game.room.reach and game.room.reach.nest:
			var nest := game.room.reach.nest
			if spell.id == "wall" and wall_contains(spell, nest.at, game.room):
				nest.hit(12)
			elif spell.id == "ring" and spell.center.distance_to(nest.at) <= RADIUS and game.room.clear(spell.center, nest.at):
				nest.hit(9)
		var ward := game.chant_target()
		for i in game.enemies.size():
			var foe := game.enemies[i]
			if spell.id == "wall":
				if wall_contains(spell, foe.pos, game.room):
					_hit(game, i, 12, ward, spell.center)
			elif foe.pos.distance_to(spell.center) <= RADIUS and game.room.clear(spell.center, foe.pos):
				_hit(game, i, 9, ward, spell.center)


func _freeze(spell: Effect, game: Encounter) -> void:
	# Auch bei langen Frames jede durchlaufene Strecke genau einmal prüfen.
	var limit := mini(STEPS, floori(spell.age * STEPS / FROST_TIME))
	while spell.step < limit:
		spell.step += 1
		var ward := game.chant_target()
		for path in spell.paths:
			if path.size() <= spell.step:
				continue
			for i in game.enemies.size():
				var foe := game.enemies[i]
				if foe.fighter.hp <= 0 or i in spell.struck:
					continue
				var point := Geometry2D.get_closest_point_to_segment(foe.pos,
					path[spell.step - 1], path[spell.step])
				if point.distance_to(foe.pos) <= FROST_WIDTH and game.room.clear(point, foe.pos):
					spell.struck.append(i)
					foe.fighter.interrupt()
					_hit(game, i, 32, ward, spell.origin, &"frost")
					frost.hit(i, spell.step * FROST_TIME / STEPS, foe.fighter.hp > 0)


func _hit(game: Encounter, i: int, damage: int, ward: Enemy, origin: Vector2, cause: StringName = &"fire") -> void:
	var foe := game.enemies[i]
	var fire := cause != &"frost"
	if foe.fighter.hp > 0:
		if fire and foe.kind in ["frost_serpent", "root_elder"]:
			damage *= 2
		elif fire and foe.kind in ["slag_boar", "ash_drake"]:
			damage = ceili(damage * 0.5)
		foe.fighter.take_damage(damage, foe == ward, origin, cause)
		if i not in hits:
			hits.append(i)
