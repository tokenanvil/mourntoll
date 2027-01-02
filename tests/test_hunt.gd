extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = Descent.Dungeon


func run(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.HUB, [0], false, 70)
	var hunt = run.get("hunt")
	check.call(hunt != null, "Reviere haben eine eigene Besetzung")
	if not hunt:
		return
	for n in range(1, 41):
		var spot := Dungeon.new(1873, (n - 1) % 4, Dungeon.VERSION, "", n)
		var hall := spot.room(spot.reach_index())
		var a = hunt.get_script().new(hall)
		var b = hunt.get_script().new(hall)
		check.call(a.packs == b.packs, "Gleiche Ausgangspositionen und Arten %d" % n)
		var total := 45 + n * 3 + Descent.Finale.new(hall.reach, Vector2.ZERO).total
		for pack in a.packs:
			total += pack.kinds.size()
			check.call(hall.walkable(pack.at), "Erreichbarer Posten %d" % n)
		if n in [1, 20, 40]:
			print("Ebene ", n, " · ", total, " feste Wachen, Rudel und Finale")
		check.call(total <= 600 and (n < 20 or total >= 200), "Besetzung der Ebene %d" % n)
	var game := run.game
	game.hero_pos = hunt.packs[0].at
	run.advance(0.1)
	check.call(run.fighting() and hunt.active.size() == 1, "Ein einzelnes Revier wacht auf")
	var first := game.enemies[0]
	first.fighter.take_damage(3)
	var hp := first.fighter.hp
	game.hero_pos = hunt.packs[1].at
	run.advance(0.5)
	check.call(first in game.enemies and first.fighter.hp == hp and hunt.active.size() >= 2,
		"Zwei Reviere ohne Zielverlust oder Heilung")
	var ids := {}
	for step in 90:
		for foe in game.enemies:
			if foe.fighter.hp:
				check.call(not ids.has(foe.get("serial")), "Eine Ankunft je Kennung")
				ids[foe.get("serial")] = true
				foe.fighter.take_damage(999)
		run.advance(0.5)
		if not run.guarded():
			break
	check.call(not run.fighting() and game.room.reach.get("cleared") & 3 == 3,
		"Auch nach einem Flächentreffer rücken alle nach")
	var hp_after := game.hero.hp
	game.hero_pos = hunt.packs[0].at
	run.advance(0.1)
	check.call(not run.guarded() and hp_after == game.hero.hp, "Rückkehr zahlt nicht noch einmal")
	_load_test(check)
	_approach(check)
	_returning_packs(check)
	_overlap(check)


func _overlap(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 90)
	var game := run.game
	var road := game.room.reach
	game.hero_pos = road.centers[0]
	road.cleared = 1
	run.advance(3.1)
	var first := game.enemies[0]
	check.call(run.patrol.active and game.living() == 8, "Ein Trupp im schon geräumten Bezirk")
	game.hero_pos = road.centers[1]
	run.advance(0.01)
	check.call(first in game.enemies and game.living() > 8 and game.living() <= game.active_limit
		and run.hunt.active.has(1), "Das nächste Revier ergänzt den Trupp und erhält die bisherigen Ziele")


func _returning_packs(check: Callable) -> void:
	for seed_value in [42, 1873, 32107]:
		var run := Descent.new(seed_value)
		run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 90)
		var game := run.game
		var road := game.room.reach
		road.cleared = (1 << (14 + road.elites())) - 1
		road.prizes = road.cleared & ~16383
		var cleared := road.cleared
		var point := road.centers[4]
		game.hero_pos = point
		for visit in 2:
			game.active_limit = 0
			run.advance(6.0)
			check.call(not game.living(), "Kein Nachrücken über die Figurengrenze")
			game.active_limit = 8
			for tick in 360:
				run.advance(1.0 / 60)
				if game.living():
					break
			check.call(game.living() == 8 and run.exits_open() and run.fighting(),
				"Auch im geräumten Bezirk erscheinen acht Gegner beim Besuch %d" % visit)
			for foe in game.enemies:
				if not foe.fighter.hp:
					continue
				check.call(foe.pos.distance_to(point) >= 3 and game.room.can_step(point, foe.pos),
					"Jeder neue Gegner hat Abstand und einen freien Weg")
				foe.fighter.take_damage(999)
			run.advance(0.01)
			check.call(not run.guarded() and road.cleared == cleared and game.hero.hp == 90
				and run.ground().is_empty(), "Wiederkehrende Gruppen verändern weder Prämien noch Revierfortschritt")
			game.hero_pos = road.centers[3]
			run.advance(0.1)
			game.hero_pos = point


func _approach(check: Callable) -> void:
	# Bis zum Bogen endet der Weg vom letzten Sieg nach knapp sechs Sekunden.
	# Einschließlich des neuen Abschnitts sollen es weniger als zehn bleiben.
	for pair in [[Dungeon.ENTRY, Dungeon.EXIT], [Dungeon.ENTRY, Dungeon.CACHE], [Dungeon.CACHE, Dungeon.EXIT]]:
		var trial := Descent.new(1873)
		trial.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.CACHE], false, 100, pair[0])
		check.call(not trial.guarded() and trial.travel(pair[1]), "Sicherer Start am Bogen")
		for tick in 240:
			trial.advance(1.0 / 60)
			if trial.game.alert:
				break
		check.call(trial.game.alert and trial.game.living() > 0 and trial.current == Dungeon.HUB,
			"Feindkontakt binnen vier Laufsekunden an der Wegscheide %s" % [pair])


func _load_test(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.HUB, [0], false, 70)
	var hunt = run.get("hunt")
	var game := run.game
	hunt.packs.clear()
	game.room.reach.set("cleared", 0)
	var kinds := []
	kinds.resize(100)
	kinds.fill("skeleton_sword")
	for i in 6:
		hunt.call("add", game.hero_pos, kinds, "line")
		hunt.call("wake", i)
	var ids := {}
	for step in 500:
		run.advance(0.5)
		var alive := 0
		for foe in game.enemies:
			# Der große Schlag kann Nachrücker bereits im ersten Takt treffen.
			ids[foe.serial] = true
			if not foe.fighter.hp:
				continue
			alive += 1
			foe.fighter.take_damage(999)
		check.call(alive <= 18, "Gemeinsame Grenze")
		if ids.size() == 600:
			break
	check.call(ids.size() == 600 and game.scored_ids.size() == 600 and not game.living(), "600 verschiedene besiegbare Gegner")
