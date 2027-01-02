extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = Descent.Dungeon
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Crypt = preload("res://art/crypt.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart(Dungeon.OPEN)
	var old := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(old and _count(old.run) == 36 and old.run.game.room.hall.screens.is_empty(),
		"Generator 12 behält Grundriss und Wache")
	trip = Journey.new(1873)
	trip.depart()
	check.call(_count(trip.run) == 54, "54 Gegner statt 36 am Eingang")
	for depth in 3:
		_models(depth, check)
		for index in [Dungeon.ENTRY, Dungeon.EXIT]:
			var previous := _guards(old.run, depth, index)
			check.call(_guards(trip.run, depth, index) == roundi(1.5 * previous),
				"Gesamte Wache mit allen Ablösungen · Ebene %d, Raum %d" % [depth, index])
	for number in range(1, 41):
		var floor_plan := Dungeon.new(1873, (number - 1) % 4, Dungeon.VERSION, "", number)
		var entrance := floor_plan.room(Dungeon.ENTRY)
		var stair := floor_plan.stairs(Dungeon.ENTRY)
		check.call(not entrance.path(entrance.arrival(entrance.doors[0]), stair).is_empty(),
			"Zugang zur Rücktreppe im zweiten Schacht · %d" % number)
	for value in [13, 42, 1873, 2828]:
		for depth in 3:
			var plan := Dungeon.new(value, depth)
			for index in [Dungeon.ENTRY, Dungeon.EXIT, Dungeon.CACHE]:
				_passage(plan, index, check)
			_packs(value, depth, check)
	trip.run.depth = 1
	trip.run.restore(Dungeon.ARCH, [], false, 100)
	check.call(trip.run.game.living() == 6 and trip.run.game.reserve == 3,
		"Die neun Wachen im Durchgang teilen sich in sechs Posten und drei Nachzügler")


func _count(run: Descent) -> int:
	return run.game.living() + run.game.reserve


func _guards(run: Descent, depth: int, index: int) -> int:
	run.depth = depth
	run.restore(index, [], true, 100)
	var count := _count(run)
	for wave in range(1, run._waves.size()):
		run._wave = wave
		run._setup_wave()
		count += _count(run)
	return count


func _models(depth: int, check: Callable) -> void:
	var plan := Dungeon.new(1873, depth)
	var room := plan.room(Dungeon.ENTRY)
	var hall := room.hall
	var crypt := Crypt.new()
	crypt.build(room, 1873, plan.stairs(Dungeon.ENTRY), false, depth)
	var part: String = ["Votive", "SaltCart", "Smelter"][depth]
	check.call(crypt.has_node(part) and crypt.has_node("Fountain/Streams"),
		"Brunnen mit Wasserstrahlen und Aufbau für die jeweilige Ebene")
	check.call(hall.crossing.size() == 5, "Fünf begehbare Stufen in der Kehre")
	var direction := Vector3(12, 9.8, 12)
	for step in hall.crossing:
		var point := Vector2(step.position.x + 0.17, step.get_center().z)
		var ground := point - Vector2(direction.x, direction.z) * step.end.y / direction.y
		check.call(room.walkable(point) and is_equal_approx(hall.floor_height(point), step.end.y)
			and crypt.pick_floor(ground, direction).is_equal_approx(point),
			"Schritt und Mausklick treffen dieselbe Stufe")
	if not hall.fonts.is_empty():
		var p := hall.fonts[0].get_center()
		crypt.reveal([Vector3(p.x - 2, 0, p.y - 2)], direction)
		check.call(not crypt.get_node("Fountain").visible, "Brunnen und Wasser geben den Blick frei")
		crypt.reveal([], direction)
		check.call(crypt.get_node("Fountain").visible, "Brunnen kehrt nach dem Vorbeigehen zurück")
	crypt.free()


func _packs(value: int, depth: int, check: Callable) -> void:
	var before := 0
	var after := 0
	for pack in Descent.Hunt.new(Dungeon.new(value, depth, Dungeon.OPEN).room(Dungeon.HUB)).packs:
		before += pack.kinds.size()
	for pack in Descent.Hunt.new(Dungeon.new(value, depth).room(Dungeon.HUB)).packs:
		after += pack.kinds.size()
	check.call(after == roundi(1.5 * before), "Die Wegscheide zählt die Hälfte mehr feste Gegner")


func _passage(plan: Dungeon, index: int, check: Callable) -> void:
	var room := plan.room(index)
	var goal := plan.stairs(index) if index != Dungeon.CACHE else Dungeon.CACHE_LOOT
	for door in room.doors:
		var start := room.arrival(door)
		var path := room.path(start, goal)
		check.call(not room.clear(start, Vector2.ZERO) and path.size() >= 3 and path[-1] == goal,
			"Mehrere Biegungen bis zum Ziel · %d / %d / %s" % [plan.seed_value, index, door])
		var here := start
		for point in path:
			check.call(room.can_step(here, point), "Jeder Abschnitt lässt Platz für die Figur")
			here = point
