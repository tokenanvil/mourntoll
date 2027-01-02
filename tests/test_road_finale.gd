extends RefCounted

const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(1, [0], false, 100)
	run.game.hero_pos = run.threshold(2)
	run.travel(2)
	run.advance(0.01)
	check.call(run.finale != null, "Vor der Torwache beginnt der Ansturm")
	if not run.finale:
		return
	var before := Checkpoint.encode(trip)
	var gold := run.inventory.gold
	var start := run.game.hero_pos
	check.call(not run.exits_open() and run.guarded(), "Nur die Ziele des Finales öffnen das Tor")
	check.call(run.game.active_limit == 11, "Die beiden Linien teilen sich höchstens elf Plätze")
	var loaded := Checkpoint.decode(before)
	check.call(loaded and loaded.run.finale and loaded.run.game.hero_pos == start, "Sicherer Startpunkt")
	var invalid := before.duplicate(true)
	invalid.level.guarded = false
	check.call(not Checkpoint.decode(invalid), "Ansturm ohne bewachtes Tor ablehnen")
	invalid = before.duplicate(true)
	invalid.level.floors[0].reach.siege = 1
	check.call(not Checkpoint.decode(invalid), "Ungültige Phase ablehnen")
	var ids := {}
	for step in 320:
		if not run.finale:
			break
		for foe in run.game.enemies:
			if foe.fighter.hp:
				check.call(not ids.has(foe.serial), "Jede Wache kommt genau einmal")
				ids[foe.serial] = true
				foe.fighter.take_damage(999)
		run.advance(0.25)
	check.call(not run.finale and run.current == 2 and run.guarded() and run.inventory.gold == gold,
		"Tor offen, Raumprämie bleibt bei der bisherigen Wache")
	check.call(ids.size() == 36, "Festungssturm umfasst beide Verteidigungslinien")
	loaded = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and not loaded.run.finale and loaded.run.guarded(), "Neustart direkt vor der Wache")
	_retry(before, check)
	_spear(check)
	for calling: String in Journey.Calling.PROFILES:
		_rats(calling, false, check)
		_rats(calling, true, check)


func _retry(before: Dictionary, check: Callable) -> void:
	var trip := Checkpoint.decode(before)
	var run := trip.run
	for tick in 3600:
		if run.finale.wave == 1:
			break
		Pilgrim.press(run, tick)
		run.advance(Pilgrim.STEP)
	check.call(run.finale.wave == 1 and run.game.streak >= 1, "Übergang zur zweiten Linie")
	run.game.hero.take_damage(999)
	var retry := Checkpoint.decode(before).run
	check.call(run.finished() and retry.finale.wave == 0 and retry.finale.sent == 1
		and not retry.game.streak and not retry.fighting(), "Nach dem Phasenwechsel wieder am sicheren Anfang")


func _assault(trip: Journey, level: int) -> Journey.Descent:
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = level - 1
	trip.enter_shaft()
	var run := trip.run
	run.depth = 1
	var idx := run.plan.reach_index()
	run.visited.append(idx)
	run.plan.room(idx).reach.siege = true
	run._enter(run.ShaftPlan.LAST, Vector2.ZERO, run.game.hero)
	return run


func _spear(check: Callable) -> void:
	var trip := Journey.new(1873)
	var spear := Journey.Descent.Loot.make("pelias")
	trip.inventory.pickup(spear)
	trip.inventory.equip(spear)
	var run := _assault(trip, 8)
	check.call(run.game.hero.weapon == spear and run.shaft_floor() == 30, "Achills Speer vor dem Ansturm")
	check.call(Pilgrim.breakthrough(run) and run.game.hero.weapon == spear and run.game.hero.hp > 0,
		"Der Pilger erreicht auch mit Achills Speer die Wache auf Ebene 30")


func _rats(calling: String, interrupt: bool, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.choose_calling(calling)
	var run := _assault(trip, 2)
	var game := run.game
	check.call(Pilgrim.breakthrough(run, Pilgrim.STEP, interrupt), "Mäusegänge mit Grundausstattung · " + calling)
	check.call(game.scored_ids.size() == 168 and game.wrath.automatic == (0 if interrupt else 1)
		and (interrupt or game.streak == 168) and not run.game.streak,
		"168 Siege mit und ohne automatischen Schlag · " + calling)
