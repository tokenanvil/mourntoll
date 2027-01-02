extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Fighter = preload("res://game/fighter.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Loot = preload("res://game/loot.gd")
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	_contracts(check)
	_return_route(check)
	_detour(check)
	_full_bag(check)
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	check.call(not run.travel(Dungeon.HUB), "Die Horde bewacht den Weg zur Wegscheide")
	check.call(Pilgrim.fight(run), "Die Horde lässt sich mit der Startwaffe besiegen")
	check.call(run.ground().size() == 1, "Genau ein Fund nach dem Sieg über die Horde")
	var blade: Loot = run.ground().keys()[0]
	var base := run.game.hero.damage
	run.collect(blade)
	run.move_to(Dungeon.START)
	_wait(run)
	check.call(run.ground().has(blade) and run.inventory.bag.is_empty(),
		"Ein Bodenklick bricht die Aufnahme ab")
	run.collect(blade)
	_wait(run)
	check.call(run.inventory.bag.has(blade) and run.ground().is_empty(), "Aufnahme bei Ankunft")
	run.inventory.equip(blade)
	run.apply_gear()
	check.call(run.game.hero.damage == base + blade.damage, "Die Klinge erhöht den echten Schaden")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.CACHE, check)
	check.call(run.ground().size() == 1, "Die Seitenkammer hält einen Fund bereit")
	var mail: Loot = run.ground().keys()[0]
	run.collect(mail)
	_wait(run)
	check.call(run.inventory.equip(mail), "Die Rüstung lässt sich erreichen und anlegen")
	run.apply_gear()
	check.call(run.game.hero.max_hp == 124 and run.game.hero.hp <= 100,
		"Das Ringhemd bei Seed 1873 erhöht zunächst nur das Maximum")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.ENTRY, check)
	check.call(run.ground().is_empty() and not run.guarded(), "Kein neuer Wurf bei Rückkehr")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.EXIT, check)
	check.call(run.game.hero.damage == base + blade.damage, "Bonus bleibt beim Raumwechsel einfach")
	check.call(run.game.hero.hp == 124, "Zu Beginn des zweiten Kampfs ist das Leben aufgefüllt")
	check.call(_fight(run) == 5, "Der Zweihänder verkürzt den zweiten Kampf auf fünf Treffer")
	check.call(Pilgrim.fight(run) and run.ground().size() == 1
		and run.ground().keys()[0].id == "book_fireball",
		"Seed 1873 lässt neben dem Zauberbuch den gewöhnlichen Wurf leer")
	_visit(run, Dungeon.HUB, check)
	_visit(run, Dungeon.ENTRY, check)
	_visit(run, Descent.HOME, check)
	check.call(run.returned and run.inventory.equipped.has(Loot.WEAPON), "Rückkehr mit Waffe")
	trip.return_home()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip.run == null and trip.returned and trip.seed_value == 1874
		and trip.skills.xp == 200 and trip.inventory.gold == 46, "Dorf nach zwei Siegen gespeichert")
	trip.depart()
	var next := trip.run
	var safe := Checkpoint.encode(trip)
	check.call(next.plan.cells != run.plan.cells and next.game.hero.damage == base + blade.damage,
		"Andere Ebene mit derselben Ausrüstung")
	var carried: Loot = next.inventory.equipped[Loot.WEAPON]
	next.inventory.drop(carried)
	next.apply_gear()
	next.drop(carried)
	# Ohne Gegenwehr kann die Horde auch den zusätzlichen Schutz überwinden.
	next.move_to(Vector2(1, 0))
	for i in 900:
		next.advance(1.0 / 60)
	check.call(next.game.hero.hp == 0, "Ein weiterer Abstieg kann mit einer Niederlage enden")
	var again := Checkpoint.decode(safe).run
	check.call(again.game.hero.hp == again.game.hero.max_hp and again.guarded()
		and again.ground().is_empty() and again.game.hero.damage == base + blade.damage
		and again.game.hero.max_hp == 124 and again.inventory.equipped.size() == 2,
		"Neustart setzt den Abstieg zurück und bewahrt nur mitgebrachte Ausrüstung")


func _full_bag(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var safe := Checkpoint.encode(trip)
	var run := trip.run
	Pilgrim.fight(run)
	var blade: Loot = run.ground().keys()[0]
	for i in 12:
		run.inventory.pickup(Loot.make("bronze"))
	run.collect(blade)
	_wait(run)
	check.call(run.ground().has(blade) and run.inventory.bag.size() == 12,
		"Volles Inventar lässt den Fund am Boden")
	var retry := Checkpoint.decode(safe).run
	check.call(retry.inventory.bag.is_empty() and retry.ground().is_empty(),
		"Neustart entfernt ungesicherte Funde und den alten Raumzustand")
	Pilgrim.fight(retry)
	var replay: Loot = retry.ground().keys()[0]
	check.call(blade != replay and blade.id == replay.id and blade.damage == replay.damage,
		"Neuladen reproduziert den Fund als eigene Instanz")


func _fight(run: Descent) -> int:
	var game := run.game
	var hits := 0
	run.attack()
	for i in 1800:
		if game.finished():
			break
		if game.attacking and game.warden.phase == Fighter.Phase.WINDUP and game.warden.progress() > 0.44:
			var retreat := game.warden_pos.direction_to(game.hero_pos) * 2.5
			if not run.move_to(game.hero_pos + retreat):
				run.move_to(game.hero_pos + retreat.orthogonal())
		elif not game.attacking and game.warden.phase == Fighter.Phase.RECOVERY:
			run.attack()
		var before := game.warden.hp
		run.advance(1.0 / 60)
		if game.warden.hp < before:
			hits += 1
	return hits if game.warden.hp == 0 else -1


func _contracts(check: Callable) -> void:
	var trip := Journey.new(42)
	check.call(not trip.accept("recover") and not trip.accept("defend", true) and not trip.run,
		"Vor dem ersten Sieg gibt es keine Aufträge")
	trip.completed = true
	trip.returned = true
	check.call(not trip.accept("recover", true) and not trip.accept("unknown")
		and trip.accept("recover") and not trip.accept("defend"), "Nur eine gültige Aufgabe je Abstieg")
	var run := trip.run
	var gold := trip.inventory.gold
	check.call(not run.recover() and not run.contract.done, "Die Form liegt nicht am Eingang")
	run.returned = true
	trip.return_home()
	check.call(trip.inventory.gold == gold and not trip.pending and trip.completed and not trip.run,
		"Eine frühe Heimkehr bricht den Auftrag ohne Lohn ab")
	var wins := 0
	for seed_value in 1000:
		var normal := Descent.Contract.new("defend", false).prize(seed_value)
		var hard := Descent.Contract.new("defend", true).prize(seed_value)
		if hard and not normal:
			wins += 1
		if normal and not hard:
			check.call(false, "Erschwernis erhält jeden gewöhnlichen Gewinn")
	check.call(wins > 200 and wins < 500, "Mehr Stollenechos bei halber Erholung")
	for value in 100:
		if Descent.Contract.new("recover", false).prize(value):
			trip.seed_value = value
			break
	for i in 24:
		trip.inventory.pickup(Loot.make("tonic"))
	trip.accept("recover")
	run = trip.run
	for floor_state in run.floors:
		floor_state.visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	run.depth = 2
	run.restore(Dungeon.CACHE, run.visited, false, 100)
	check.call(run.recover() and run.move_to(run.game.hero_pos), "Bergung lässt sich abbrechen")
	_wait(run)
	check.call(not run.contract.done and run.recover(), "Ein neuer Anlauf führt zur Form")
	_wait(run)
	check.call(run.contract.done and not run.recover(), "Die Form hat einen eigenen Platz und wird einmal geborgen")
	check.call(trip.portal().is_empty() and trip.visiting and not trip.pending
		and trip.inventory.gold == gold, "Das Zaubertor liefert die Form nicht vorzeitig ab")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.run.contract.done and loaded.completed, "Bergung übersteht das Laden")
	if not loaded:
		return
	check.call(loaded.visiting and loaded.portal().is_empty() and not loaded.run.mold.is_finite(),
		"Die Rückkehr durchs Tor bewahrt den Fortschritt ohne zweite Form")
	loaded.run.returned = true
	loaded.return_home()
	loaded.return_home()
	check.call(loaded.inventory.gold == gold + Descent.Contract.GOLD and loaded.pending == "recover"
		and not loaded.claim() and not loaded.accept("defend"), "Ein Lohn, der Fund wartet bei voller Tasche")
	loaded = Checkpoint.decode(Checkpoint.encode(loaded))
	loaded.depart()
	loaded = Checkpoint.decode(Checkpoint.encode(loaded))
	check.call(loaded.run and not loaded.run.contract and not loaded.claim(),
		"Während eines freien Abstiegs wartet der Fund im Dorf")
	loaded.run.returned = true
	loaded.return_home()
	check.call(loaded.pending == "recover" and loaded.inventory.gold == gold + Descent.Contract.GOLD,
		"Die zweite Heimkehr bewahrt den Fund ohne doppelte Goldprämie")
	for potion in loaded.inventory.bag.keys():
		loaded.inventory.drop(potion)
	check.call(loaded.claim() and not loaded.claim() and loaded.inventory.bag.size() == 1
		and loaded.inventory.bag.keys()[0].title == "Blutguss", "Bei der Treppe nur einmal abholen")
	loaded.depart()
	check.call(loaded.run.completed and not loaded.run.contract, "Freier Abstieg mit stiller Glocke")


func _return_route(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.completed = true
	trip.returned = true
	trip.accept("recover")
	var run := trip.run
	for floor_state in run.floors:
		floor_state.visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	run.depth = 2
	run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	check.call(run.guide() == Dungeon.CACHE and Pilgrim.visit(run, run.guide()) and run.recover(),
		"Die Bergung führt zum Umweg statt zur Torwache")
	_wait(run)
	trip.inventory.gold = trip.inventory.MAX_GOLD - 1
	for target in [Dungeon.HUB, Dungeon.ENTRY, Descent.UP, Dungeon.HUB, Dungeon.ENTRY,
			Descent.UP, Dungeon.HUB, Dungeon.ENTRY, Descent.HOME]:
		check.call(run.guide() == target and target in run.connections() and Pilgrim.visit(run, target),
			"Das Licht führt nach der Bergung über besuchte Räume heim · %d" % target)
	check.call(Dungeon.EXIT not in run.floors.back().visited, "Die Bergung braucht keinen Kampf am Tor")
	trip.return_home()
	check.call(not trip.run and trip.inventory.gold == trip.inventory.MAX_GOLD,
		"Auch an der Goldgrenze bleibt die Heimkehr möglich")


func _detour(check: Callable) -> void:
	for seed_value in [12, 13, 14]:
		var trip := Journey.new(seed_value)
		trip.completed = true
		trip.returned = true
		trip.accept("recover")
		var run := trip.run
		run.depth = 2
		run.restore(Dungeon.CHAMBER, [Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT], false, 100)
		for target in [Dungeon.EXIT, Dungeon.HUB, Dungeon.CACHE]:
			check.call(run.guide() == target and Pilgrim.visit(run, target),
				"Auch hinter der Torwache weist das Licht zur fehlenden Form")
		var found := run.guide() == Descent.MOLD
		check.call(found and run.threshold(run.guide()) == run.mold, "Licht auf die Form statt zur Wache")
		for done in [false, true]:
			if done:
				run.recover()
				_wait(run)
			for step in 3:
				if run.current == Dungeon.ARCH or not Pilgrim.visit(run, run.forward()):
					break
			check.call(run.current == Dungeon.ARCH, "Abzweig in der Bogenhalle erreicht")
			for step in 3:
				if run.current == Dungeon.CACHE or not Pilgrim.visit(run, run.guide()):
					break
			check.call(run.current == Dungeon.CACHE and run.contract.done == done,
				"Von der Bogenhalle führt das Licht auf jedem Plan über die Grabkammer")


func _wait(run: Descent) -> void:
	for i in 420:
		run.advance(1.0 / 60)
		if run.game.route.is_empty():
			break


func _visit(run: Descent, destination: int, check: Callable) -> void:
	Pilgrim.visit(run, destination)
	check.call(run.returned if destination == Descent.HOME else run.current == destination,
		"Reise zum Ziel %d" % destination)
