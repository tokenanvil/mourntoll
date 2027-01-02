extends RefCounted

const Powder = preload("res://game/powder.gd")
const Hazard = preload("res://game/hazard.gd")
const Channel = preload("res://game/channel.gd")

enum { PILLAR, LAMP, CART, LAVA, WALL, OIL, KEG, POWDER }
const CRACK := Rect2(23, 40, 2, 4)
const BASE := Rect2(-46.5, -10.6, 1.2, 1.2)
const HANDLES := [Vector2(-44.5, -10), Vector2(-40, 9), Vector2(9, 42), Vector2(44, 10),
	Vector2(22.5, 42)]
const TITLES := ["Sockel", "Kette", "Bremskeil", "Verschluss", "Mauerriss"]
const START := [Vector2(-44.5,-10), Vector2(-36,9), Vector2(9,42), Vector2(43,10),
	Vector2(22.5,42), Vector2(-34.5,9), Vector2(-33,9), Vector2(21.5,42)]
const DELAY := [1.35, 1.2, 1.0, Hazard.WARNING, 0.3, Powder.INTERVAL, Powder.FUSE, Powder.FUSE]
const HERO := [12, 10, 7, Hazard.DAMAGE, 0, 2, 8, 8]
const FOES := [52, 48, 36, Hazard.FOE_DAMAGE, 0, 4, 24, 24]
const STEPS := [1, 1, 6, 5, 1, Powder.TICKS, 1, 1]
const WIDTH := [1.25, 2.0, 1.0, 1.25, 0.0, 0.75, Powder.RADIUS, Powder.RADIUS]

signal impact(at: Vector2, source: int)
var used := 0
var time := 0.0
var due: Array[float] = [INF, INF, INF, INF, INF, INF, INF, INF]
var tick: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var pushed := {}
var clipped := false


func spent(id: int) -> bool:
	return (used & (1 << id)) != 0


func busy() -> bool:
	return is_finite(due.min())


func trigger(id: int) -> bool:
	if id < 0 or id >= START.size() or spent(id) or is_finite(due[id]):
		return false
	due[id] = time + DELAY[id]
	return true


func progress(id: int) -> float:
	var length: float = DELAY[id] if not tick[id] else interval(id)
	return clampf(1.0 - (due[id] - time) / length, 0, 1)


func interval(id: int) -> float:
	if id == LAVA:
		return Channel.COOLING
	return 0.22 if id == CART else Powder.INTERVAL


func center(id: int) -> Vector2:
	var point: Vector2 = START[id]
	if id == CART:
		point.x += tick[id] * 2.1 + 1.05
	if id == LAVA:
		point.x -= tick[id] * 2.0
	return point


func footprint(id: int) -> Rect2:
	var extent := Vector2.ONE * float(WIDTH[id])
	if id == PILLAR:
		return Rect2(START[id] - Vector2.DOWN * extent.y, Vector2(9, 2 * extent.y))
	if id == CART:
		extent.x = 1.05
	if id == LAVA:
		extent.x = 1.0
	return Rect2(center(id) - extent, extent * 2)


func touches(id: int, point: Vector2, room) -> bool:
	if id in [LAMP, KEG, POWDER]:
		if point.distance_to(center(id)) > WIDTH[id]:
			return false
	elif not footprint(id).has_point(point):
		return false
	return room.clear(START[id], point)


func _strike(id: int, game) -> void:
	var cause: StringName = &"trap"
	if id in [KEG, POWDER]:
		cause = &"blast"
	elif id in [OIL, LAVA]:
		cause = &"fire"
	if (id != CART or not clipped) and touches(id, game.hero_pos, game.room):
		game.hero.take_damage(HERO[id], game.hero.is_protected(), center(id), cause)
		if id == CART:
			clipped = true
	var ward = game.chant_target()
	for i in game.enemies.size():
		var foe = game.enemies[i]
		if not foe.fighter.hp or not touches(id, foe.pos, game.room):
			continue
		if id == CART:
			if pushed.has(foe.get_instance_id()):
				continue
			pushed[foe.get_instance_id()] = true
			var target: Vector2 = foe.pos + Vector2.RIGHT * 1.2
			if game.room.can_step(foe.pos, target):
				foe.pos = target
				foe.waypoint = Vector2.INF
			foe.stagger_for(0.35)
		foe.fighter.take_damage(FOES[id], foe == ward, center(id), cause)
		if i not in game.hits:
			game.hits.append(i)


func _resolve(id: int, run) -> void:
	var room = run.game.room
	if id != WALL:
		_strike(id, run.game)
	impact.emit(center(id), id)
	tick[id] += 1
	var next := -1
	if id == LAMP:
		next = OIL
	elif id == OIL and tick[id] == 1:
		next = KEG
	elif id == CART and tick[id] == STEPS[id]:
		next = POWDER
		pushed.clear()
	elif id == POWDER:
		next = WALL
	if next >= 0 and room.clear(START[id], START[next]):
		trigger(next)
	if tick[id] < STEPS[id]:
		due[id] = time + interval(id)
		return
	due[id] = INF
	used |= 1 << id
	if id in [WALL, PILLAR]:
		room.rebuild()
		for foe in run.game.enemies:
			foe.waypoint = Vector2.INF
		if run.game.route.size():
			run.game.route = room.path(run.game.hero_pos, run.game.route[-1])
		run.explored.emit()


func advance(run, delta: float) -> void:
	if not busy():
		return
	var end := time + delta
	# Bei Gleichstand entscheidet die feste Reihenfolge der Bauteile.
	while due.min() <= end + 0.000001:
		time = due.min()
		_resolve(due.find(time), run)
	time = end
	if not busy() and run.game.hero.hp:
		run.explored.emit()
