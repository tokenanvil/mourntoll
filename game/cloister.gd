extends RefCounted

const Room = preload("res://game/room.gd")
const Hall = preload("res://game/hall.gd")
const FONT := Vector2(2.9, 2.9)
const STATION := Vector2(2.4, 1.5)
const OUTER := 3.8
const INNER := 9.0
const WIDTH := 1.4
const STEPS := 5


static func arrange(room: Room, value: int) -> void:
	var hall := room.hall
	if room.reach:
		for p in [Vector2(-59, -39), Vector2(59, 39), Vector2(-59, 13), Vector2(59, -13)]:
			_place(room, p, FONT if absf(p.y) > 30 else STATION)
	else:
		_galleries(room, value)
		# Die Geräte im Schacht und die Glocke beanspruchen den Hallenkern.
		if not hall.final_arena and not room.pillars.is_empty() and hall.bounds.size.x >= 56:
			_place(room, Vector2(6.7, -6.8), FONT)
			_place(room, Vector2(-2, 8.6), STATION)
		for sign_x: int in [-1, 1]:
			var p := Vector2(hall.bounds.end.x - 6.4, 9.2) * sign_x
			_place(room, p, FONT if sign_x == 1 else STATION)
			_place(room, Vector2(-9.5, hall.bounds.end.y - 6.4) * sign_x, STATION)
		# Für den Brunnen eine freie Ecknische wählen. Keine Truhe, Wache
		# oder Tür braucht dafür vom vorgegebenen Platz zu weichen.
		for i in 4:
			if not hall.fonts.is_empty():
				break
			var corner := Vector2.ONE.rotated((value + i) % 4 * PI / 2).round()
			_place(room, corner * (hall.bounds.end - Vector2(8, 8)), FONT)
	room.rebuild()


static func _galleries(room: Room, value: int) -> void:
	var hall := room.hall
	var half := hall.bounds.end
	var turn := 1 if value % 2 else -1
	for i in hall.wells.size():
		var well := hall.wells[i]
		if hall.gate.intersects(well):
			# Die Rücktreppe im zweiten Schacht braucht die linke Nische.
			hall.wells[i].position.x = -well.end.x
		elif half.x == 20:
			# In kleinen Kammern liegt der alte Brunnen sonst direkt am Knick.
			hall.wells[i].position.x = signf(well.get_center().x) * 7.6 - Hall.WELL_SIZE.x * 0.5
	for axis: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var along := axis.orthogonal() * turn
		var distance := half.dot(axis.abs())
		var span := half.dot(along.abs())
		var length := minf(span - 6.0, span * 0.62)
		var origin := axis * (distance - OUTER)
		_screen(hall, origin, along, length)
		# Ein kurzer Rücksprung an der Wand trennt die Eckverstecke vom
		# direkten Weg zwischen zwei im rechten Winkel liegenden Türen.
		var elbow := origin + along * (length - WIDTH * 0.5) + axis * (OUTER + WIDTH * 0.5) * 0.5
		# Ein Zentimeter Fuge zum Außenmauerwerk auf beiden Achsen.
		var size := axis.abs() * (OUTER - WIDTH * 0.5 - 0.02) + along.abs() * WIDTH
		hall.screens.append(Rect2(elbow - size * 0.5, size))
		_screen(hall, axis * (distance - INNER), -along, span - 12.5)
	# In der ersten Kehre steigt der Weg quer zur Tür an. Alle vier Ränder
	# sind gestuft, auch wenn man vom Seitenschiff aus auf das Podest läuft.
	var door := Vector2(room.doors.front()) if not room.doors.is_empty() else Vector2.UP
	var center := door * (half - Vector2.ONE * (INNER + OUTER) * 0.5)
	var extent := door.abs() * 3.76 + door.orthogonal().abs() * 11.6
	for i in STEPS:
		var size := extent - Vector2.ONE * (2 * i * Hall.RUN)
		var corner := center - size * 0.5
		hall.crossing.append(AABB(Vector3(corner.x, i * Hall.RISE, corner.y),
			Vector3(size.x, Hall.RISE, size.y)))
	var reserved := hall.screens.duplicate()
	reserved.append(Rect2(center - extent * 0.5, extent))
	for pier in hall.piers.duplicate():
		if reserved.any(func(rect: Rect2): return rect.grow(1.3).intersects(pier)):
			hall.piers.erase(pier)


static func _screen(hall: Hall, origin: Vector2, axis: Vector2, length: float) -> void:
	var start := origin - axis * 2.65
	var end := origin + axis * length
	var half_width := axis.orthogonal().abs() * WIDTH * 0.5
	hall.screens.append(Rect2(start.min(end) - half_width, (end - start).abs() + half_width * 2))


static func _place(room: Room, center: Vector2, size: Vector2) -> void:
	var rect := Rect2(center - size * 0.5, size)
	var hall := room.hall
	for step in hall.treads + hall.crossing:
		if Rect2(Vector2(step.position.x, step.position.z), Vector2(step.size.x, step.size.z)).intersects(rect.grow(1.0)):
			return
	for block in room.obstacles():
		if block.intersects(rect.grow(1.0)):
			return
	if size == FONT:
		hall.fonts.append(rect)
	else:
		hall.stations.append(rect)
