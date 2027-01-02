extends RefCounted

const ACTIONS := ["Feuerausbruch", "Schattensprung", "Lebensraub", "Totenruf"]
const TITLES := ["Raban der Blinde", "Ilva Rußhand", "Marek Bleizahn", "Asta Kaltblick", "Brun Dorn"]
const WARNING := 1.4
const FIRE := 3.4
const DRAIN := 7.0

var name: String
var primary: int
var secondary: int
var current := -1
var point := Vector2.INF
var remaining := 0.0
var rest := 1.5
var corpse := -1
var _broken := false


func _init(title: String, first: int, second: int) -> void:
	name = title
	primary = first
	secondary = second


func power(foe) -> int:
	if secondary >= 0 and foe.fighter.hp * 2 <= foe.fighter.max_hp:
		return secondary
	return primary


func cancel() -> void:
	if remaining > 0:
		_broken = true


func prepare(game, foe) -> void:
	current = power(foe)
	point = foe.pos
	corpse = -1
	_broken = false
	if current == 1:
		point = Vector2.INF
		for i in 12:
			var mark: Vector2 = game.hero_pos + Vector2.from_angle(i * TAU / 12) * 2.2
			if game.room.can_step(game.hero_pos, mark) and game.room.clear(foe.pos, mark) and game._spaced(foe, mark):
				point = mark
				break
		if not point.is_finite():
			rest = 1.0
			return
	elif current == 3:
		for i in game.enemies.size():
			var dead = game.enemies[i]
			if dead.fighter.hp or dead.chief or dead.revived or dead.pack != foe.pack or dead.kind == "boss":
				continue
			if dead.pos.distance_to(foe.pos) <= 11 and game.room.clear(foe.pos, dead.pos):
				corpse = i
				point = dead.pos
				break
		if corpse < 0:
			rest = 1.0
			return
	remaining = WARNING
	foe.stationary = true


func advance(game, foe, delta: float) -> void:
	rest = maxf(0, rest - delta)
	if remaining <= 0:
		return
	remaining = maxf(0, remaining - delta)
	if remaining > 0 and not _broken and foe.fighter.hp:
		return
	foe.stationary = false
	remaining = 0
	rest = 4.0
	if _broken or not foe.fighter.hp or not game.hero.hp:
		return
	match current:
		0:
			if point.distance_to(game.hero_pos) <= FIRE and game.room.clear(point, game.hero_pos):
				game.hero.take_damage(22, game.hero.is_protected(), point, &"fire")
		1:
			if game.room.walkable(point) and game._spaced(foe, point):
				foe.pos = point
				foe.waypoint = Vector2.INF
				foe.stagger = 0.75
		2:
			if foe.pos.distance_to(game.hero_pos) <= DRAIN and game.room.clear(foe.pos, game.hero_pos):
				var stolen: int = game.hero.take_damage(16, game.hero.is_protected(), foe.pos, &"drain")
				foe.fighter.hp = mini(foe.fighter.max_hp, foe.fighter.hp + stolen)
		3:
			var dead = game.enemies[corpse]
			if game.living() >= game.active_limit or dead.revived or dead.fighter.hp:
				return
			dead.revived = true
			game._add_enemy(dead.kind, point, true)
			var risen = game.enemies.back()
			risen.pack = dead.pack
			risen.serial = dead.serial
			risen.revived = true
			risen.emergence = 0.32
