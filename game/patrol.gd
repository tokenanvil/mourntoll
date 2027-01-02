extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const FIRST := 3.0
const REST := 5.0
const DIRECTIONS := 16
const MIN_DISTANCE := 3.0
const SPACING := 2.0
const GROUP := 6
const OPEN_GROUP := 8

var remaining := REST
var active := false
var _sector: int


func _init(value: int, passage: bool) -> void:
	_sector = posmod(value, DIRECTIONS)
	if passage:
		remaining = FIRST


func rest() -> void:
	active = false
	remaining = REST


func defer_arrival() -> void:
	remaining = maxf(remaining, FIRST)


func advance(delta: float, game: Encounter, allowed: Callable) -> Array[Vector2]:
	remaining = move_toward(remaining, 0.0, delta)
	if remaining > 0.0 or delta <= 0.0:
		return []
	var count := mini(OPEN_GROUP if game.room.reach else GROUP, game.active_limit - game.living())
	if count <= 0:
		return []
	var points: Array[Vector2] = []
	var axis := Vector2.from_angle(_sector * TAU / DIRECTIONS)
	_sector = (_sector + 7) % DIRECTIONS
	if not game.route.is_empty() and not game.hero_pos.is_equal_approx(game.route[0]):
		axis = game.hero_pos.direction_to(game.route[0])
	# Zuerst vor dem Pilger, dann abwechselnd auf beiden Flanken und im Rücken.
	# In Engstellen ergänzen die inneren Ringe die freien Plätze.
	for radius: float in [7.0, 5.0, MIN_DISTANCE + 0.25]:
		for i in DIRECTIONS:
			var point := game.hero_pos + axis.rotated(i * 5 * TAU / DIRECTIONS) * radius
			if not game.room.can_step(game.hero_pos, point) or not allowed.call(point):
				continue
			if points.any(func(other): return point.distance_to(other) < SPACING):
				continue
			points.append(point)
			if points.size() == count:
				active = true
				return points
	active = not points.is_empty()
	remaining = 1.0
	return points
