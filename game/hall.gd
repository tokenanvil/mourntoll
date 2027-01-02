extends RefCounted

const Expedition = preload("res://game/expedition.gd")

# Die Stufen laufen an allen vier Seiten um das Podest. So gibt es auch
# auf dem Weg von hinten zum Tor keine senkrechte, begehbare Kante.
const RISE := 0.12
const RUN := 0.34
const STEPS := 7
const PIER_SIZE := Vector2(1.48, 1.48)
const WELL_SIZE := Vector2(2.9, 2.9)

const Bridge = preload("res://game/overpass.gd")
var bridge := false
var bounds: Rect2
var offset: int
var expedition := ""
var gaps: Array[Rect2] = []
var piers: Array[Rect2] = []
var wells: Array[Rect2] = []
var fittings: Array[Rect2] = []
var gate := Rect2()
var belfry := Rect2()
var final_arena := false
var treads: Array[AABB] = []
var crossing: Array[AABB] = []
var screens: Array[Rect2] = []
var fonts: Array[Rect2] = []
var stations: Array[Rect2] = []


func _init(size: Vector2, landing: Vector2, variant: int, chamber: bool,
		shift := 0, region := "", mirror := false) -> void:
	bounds = Rect2(-size * 0.5, size)
	offset = shift
	if landing.is_finite():
		_stairs(landing)
	if not region.is_empty():
		expedition = region
		if region in Expedition.IDS:
			gaps = Expedition.gaps(region, variant, mirror)
			for point in Expedition.pillars(region, variant, mirror):
				_pier(point)
		return
	if chamber:
		belfry = Rect2(-9.85, 0.75, 2.4, 4.5)
		_well(Vector2(7.6, -3.2))
	elif variant == 0:
		_well(Vector2(-7.9 - absi(offset) * 1.5, -0.75 + offset * 0.65))
	elif not landing.is_finite() and size.x >= 28:
		var side := 1 if variant == 2 else -1
		var point := Vector2(9.0 * side, 3.8 + offset * 1.1)
		_well(point)
		_well(-point)
	else:
		_well(Vector2((7.9 + offset * 0.8) * (-1 if variant == 2 else 1), 3.7))
	_colonnade(size * 0.5, variant)


func extend_aisles(size: Vector2) -> void:
	# Die inneren Bögen, Deckungen und Feuerstellen behalten ihren Maßstab.
	# Je zwei weitere Joche rahmen die neuen Seitenschiffe ein.
	bounds = Rect2(-size * 0.5, size)
	var outer := bounds.end - Vector2(4.5 - offset, 4.5 + offset)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var side := Vector2(x, z)
			_pier(side * outer)
			_pier(side * (outer - Vector2(8, 0)))
			_pier(side * (outer - Vector2(0, 7)))


func extend_shore(mirror: bool) -> void:
	# Die kürzere Seite wächst stärker. Der alte Weg zwischen den Inseln
	# bleibt frei, die neuen Ufer haben eigene Deckung und Untiefen.
	var scale := Vector2(1.5, 2) if bounds.size.x >= bounds.size.y else Vector2(2, 1.5)
	bounds = Rect2(bounds.position * scale, bounds.size * scale)
	var outer := bounds.end.floor() - Vector2(3, 4)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var side := Vector2(x, z)
			_pier(side * outer)
			if (x == z) != mirror:
				var center := side * (outer - Vector2(5, 0))
				gaps.append(Rect2(center - Vector2(3, 1), Vector2(6, 2)))
			else:
				_pier(side * (outer - Vector2(0, 6)))


func _stairs(landing: Vector2) -> void:
	gate = Rect2(landing - Vector2(1.55, 1.36), Vector2(3.1, 0.86))
	var top := Rect2(landing - Vector2(1.66, 1.48), Vector2(3.32, 2.28))
	for i in STEPS:
		var step := top.grow((STEPS - 1 - i) * RUN)
		treads.append(AABB(Vector3(step.position.x, i * RISE, step.position.y),
			Vector3(step.size.x, RISE, step.size.y)))


func _well(point: Vector2) -> void:
	wells.append(Rect2(point - WELL_SIZE * 0.5, WELL_SIZE))


func _colonnade(half: Vector2, variant: int) -> void:
	# Zwei Säulenreihen und ein breiter Querweg. Das Tor und seine Treppe
	# ersetzen die jeweils überlappenden Joche.
	var compact := wells.size() == 2 and half.y < 14
	var outer := half.x - 3.5 + offset * 1.2
	var back := half.y - (3.0 if compact else 3.5) - offset * 0.9
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			_pier(Vector2(outer * side, back * end))
			if compact:
				# Eine gemeinsame Reihe lässt den Weg zwischen den Brunnen frei.
				_pier(Vector2(outer * side, 3.5 * end))
				_pier(Vector2(5.2 * side, back * end))
			elif half.y >= 14:
				_pier(Vector2(outer * side, (4.0 + variant * 0.5) * end))
				_pier(Vector2((5.5 + variant * 0.6) * side, back * end))
				if wells.size() == 2:
					_pier(Vector2(5.2 * side, 6.8 * end))
	if variant == 0:
		_pier(Vector2(-4.5, -6.5))
		_pier(Vector2(7.5, 3.5))


func _pier(point: Vector2) -> void:
	var pier := Rect2(point - PIER_SIZE * 0.5, PIER_SIZE)
	if not treads.is_empty():
		var base := treads[0]
		var apron := Rect2(Vector2(base.position.x, base.position.z), Vector2(base.size.x, base.size.z))
		if apron.grow(0.9).intersects(pier):
			return
	for well in wells:
		if well.grow(1.2).intersects(pier):
			return
	piers.append(pier)


func blocks() -> Array[Rect2]:
	var result := piers + wells + gaps + fittings + screens + fonts + stations
	if gate.has_area():
		result.append(gate)
	if belfry.has_area():
		result.append(belfry)
	return result


func floor_height(point: Vector2) -> float:
	if bridge and Bridge.upper(point):
		return Bridge.height(point)
	var height := 0.0
	var steps := treads
	if not crossing.is_empty() and crossing[0].has_point(Vector3(point.x, 0, point.y)):
		steps = crossing
	for step in steps:
		if not step.has_point(Vector3(point.x, step.position.y, point.y)):
			break
		height = step.end.y
	return height
