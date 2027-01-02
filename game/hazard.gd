extends RefCounted

signal primed(point: Vector2)

const Encounter = preload("res://game/encounter.gd")
const Expedition = preload("res://game/expedition.gd")
const WARNING := 1.65
const RESET := 3.2
const DAMAGE := 9
const FOE_DAMAGE := 19

var cross: bool
var line: bool
var radius: float
var start: Vector2
var end: Vector2
var across_start: Vector2
var across_end: Vector2
var warning := false
var progress: float:
	get: return 1.0 - _time / WARNING if warning else 0.0
var _time := 1.25
var _axis := Vector2.RIGHT


func _init(region: String) -> void:
	cross = region == Expedition.GROVE
	line = region == Expedition.FROST or cross
	radius = 0.79 if cross else (1.05 if line else 2.15)


func contains(point: Vector2) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(point, start, end) if line else start
	if point.distance_squared_to(closest) <= radius * radius:
		return true
	if not cross:
		return false
	closest = Geometry2D.get_closest_point_to_segment(point, across_start, across_end)
	return point.distance_squared_to(closest) <= radius * radius


# Einmal angekündigte Gefahren bleiben an Ort und Stelle. Auch Gegner
# können hineingelockt werden. Der Schrein schützt nur die Spielfigur.
func advance(delta: float, game: Encounter, warded: bool) -> bool:
	if game.finished() or not (warning or game.alert):
		return false
	_time = move_toward(_time, 0.0, delta)
	if _time > 0.0:
		return false
	if not warning:
		var reach := _axis * 4.5 if line else Vector2.ZERO
		start = game.hero_pos - reach
		end = game.hero_pos + reach
		if cross:
			across_start = game.hero_pos - reach.orthogonal()
			across_end = game.hero_pos + reach.orthogonal()
			_axis = _axis.rotated(PI / 4.0)
		else:
			_axis = _axis.orthogonal()
		warning = true
		_time = WARNING
		if not warded:
			primed.emit(game.hero_pos)
		return false
	warning = false
	_time = RESET
	var ward := game.chant_target()
	if not warded and contains(game.hero_pos):
		game.hero.take_damage(DAMAGE, game.hero.is_protected(), start, &"trap")
	if game.hero.hp > 0:
		for i in game.enemies.size():
			var foe := game.enemies[i]
			if foe.fighter.hp > 0 and contains(foe.pos):
				foe.fighter.take_damage(FOE_DAMAGE, foe == ward, start, &"trap")
				if i not in game.hits:
					game.hits.append(i)
	return true
