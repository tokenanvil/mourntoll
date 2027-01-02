extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Room = preload("res://game/room.gd")
signal exploded(point: Vector2)

const POINTS := [Vector2(2.3, -3), Vector2(2.3, -1.5), Vector2(2.3, 0), Vector2(2.3, 1.5), Vector2(2.3, 3)]
const CASKS := [0, 4]
const OIL := [1, 2, 3]
const SIZE := Vector2(1.25, 1.5)
const RADIUS := 2.0
const FUSE := 1.0
const INTERVAL := 0.5
const TICKS := 6

var elapsed := 0.0
var _next: Array[float] = [INF, INF, INF, INF, INF]
var _ticks: Array[int] = [0, 0, 0, 0, 0]


func burning(index: int) -> bool:
	return is_finite(_next[index])


func spent(index: int) -> bool:
	return not burning(index) and _ticks[index] > 0


func light(index: int) -> void:
	if not burning(index) and not spent(index):
		_next[index] = elapsed + (FUSE if index in CASKS else INTERVAL)


func progress(index: int) -> float:
	var step := FUSE if index in CASKS else INTERVAL
	return clampf(1.0 - (_next[index] - elapsed) / step, 0.0, 1.0)


func advance(delta: float, game: Encounter) -> void:
	# Ereignisse auch bei langen Takten in zeitlicher Reihenfolge abarbeiten.
	var end := elapsed + delta
	while true:
		var due: float = _next.min()
		if is_inf(due) or due > end + 0.000001:
			break
		elapsed = due
		var i := _next.find(due)
		_damage(i, game)
		if i in CASKS:
			exploded.emit(POINTS[i])
		_ticks[i] += 1
		_next[i] = INF if i in CASKS or _ticks[i] == TICKS else due + INTERVAL
		for neighbor in [i - 1, i + 1]:
			if neighbor >= 0 and neighbor < POINTS.size() and game.room.clear(POINTS[i], POINTS[neighbor]):
				light(neighbor)
	elapsed = end


func _contains(i: int, point: Vector2, room: Room) -> bool:
	if not room.clear(POINTS[i], point):
		return false
	if i in CASKS:
		return point.distance_to(POINTS[i]) <= RADIUS
	# Nur eines der beiden angrenzenden Segmente enthält die gemeinsame Kante.
	return Rect2(POINTS[i] - SIZE * 0.5, SIZE).has_point(point)


func _damage(i: int, game: Encounter) -> void:
	var ward := game.chant_target()
	var cause: StringName = &"blast" if i in CASKS else &"fire"
	if _contains(i, game.hero_pos, game.room):
		game.hero.take_damage(8 if i in CASKS else 2, game.hero.is_protected(), POINTS[i], cause)
	for j in game.enemies.size():
		var foe := game.enemies[j]
		if foe.fighter.hp > 0 and _contains(i, foe.pos, game.room):
			foe.fighter.take_damage(24 if i in CASKS else 4, foe == ward, POINTS[i], cause)
			if j not in game.hits:
				game.hits.append(j)
