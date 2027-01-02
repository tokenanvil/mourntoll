extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const D = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	for site in [["", 0, "Skelettgrab"], ["grove", 0, "Spinnenkokon"], ["", 6, "Rattennest"],
			["", 2, "Dämonenportal"], ["", 40, "Vampirgruft"]]:
		var plan := D.Dungeon.new(1873, mini(2, site[1]), D.Dungeon.VERSION, site[0], site[1] if site[1] > 2 else 0)
		var room := plan.room(plan.reach_index())
		var nest = room.reach.get("nest")
		check.call(nest and nest.title == site[2], "Brutstätte am richtigen Ort")
		if not nest:
			return
		check.call(room.walkable(nest.at) and room.path(room.reach.centers[0], nest.at).size() > 0, "Zugang")
		var game := D.Encounter.new(room)
		game.setup(["gnome"], nest.at + Vector2.UP)
		game.hero_pos = nest.at
		var spells := D.Skills.new()
		spells.spells.append("ring")
		var magic := D.Magic.new(42)
		check.call(magic.cast("ring", game, spells).is_empty(), "Ring wirkt")
		magic.advance(3.0, game)
		check.call(nest.hp == 0, "Flächentreffer zerstören " + site[2])
	_test_clock(check)
	_checkpoint(check)


func _test_clock(check: Callable) -> void:
	var run := D.new(1873)
	run.restore(D.Dungeon.HUB, [0], false, 100)
	var road := run.game.room.reach
	road.cleared = 16383
	var nest = road.get("nest")
	var game := run.game
	game.hero_pos = nest.at
	game.hero.health_floor = 1
	run.advance(4.91)
	var warnings: Array = nest.points.duplicate()
	check.call(warnings.size() >= 3 and game.living() == 0, "Warnung vor der ersten Ankunft")
	run.advance(0)
	check.call(warnings == nest.points, "Pause")
	game.active_limit = 0
	run.advance(1.11)
	check.call(game.living() == 0, "Volles Feld")
	game.active_limit = 18
	run.advance(0.1)
	var alive := game.living()
	check.call(alive >= 3 and alive <= 6, "Nur eine Gruppe")
	for foe in game.enemies:
		check.call(foe.pos.distance_to(game.hero_pos) >= 3, "Freier Eintritt")
	game.hero_pos = road.centers[3]
	run.advance(6.1)
	check.call(game.living() == alive, "Entfernung stoppt Nachschub")
	game.hero_pos = nest.at
	for tick in 20:
		run.advance(0.5)
	check.call(game.living() == alive and nest.points.is_empty(), "Jedes Nest gibt nur einen Trupp frei")
	var restored := D.Dungeon.new(1873, 0).room(1).reach
	check.call(restored.restore(road.save()), "Intaktes Nest nach dem Schlüpfen laden")
	for tick in 20:
		restored.nest.advance(run, 0.5)
	check.call(game.living() == alive, "Auch nach dem Laden bleibt die Brut einmalig")
	run.advance(4.91)
	var before := run.ground().size()
	game.container_hit.emit(nest.at)
	game.container_hit.emit(nest.at)
	run.advance(1.2)
	game.container_hit.emit(nest.at)
	run.advance(1.2)
	check.call(nest.hp == 0 and game.living() == alive, "Zerstörung geht vor Nachschub")
	check.call(run.ground().size() == before + 1 and nest.paid, "Genau ein Fund")
	var copy := D.Dungeon.new(1873, 0).room(1).reach
	check.call(copy.restore(road.save()) and copy.get("nest").hp == 0 and copy.get("nest").paid,
		"Ruine und Ausgabe bleiben erhalten")


func _checkpoint(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(1, [0], false, 100)
	var room := run.game.room
	var nest := room.reach.nest
	room.reach.cleared = 16383
	run.game.hero_pos = nest.at
	var safe := Checkpoint.encode(trip)
	var old := safe.duplicate(true)
	old.version = 27
	old.level.floors[0].reach.nest = [48, false]
	var legacy := Checkpoint.decode(old)
	check.call(legacy and not legacy.run.game.room.reach.nest.hatched,
		"Eine alte intakte Brutstätte hat ihre Gruppe noch")
	old.level.floors[0].reach.nest.append(1)
	check.call(Checkpoint.decode(old) == null, "Nur ein Wahrheitswert darf das Schlüpfen markieren")
	run.game.wrath.charge = run.game.wrath.REQUIRED
	check.call(run.game.ring(), "Glockenschlag bereit")
	run.advance(0.1)
	check.call(not nest.hp and nest.paid, "Glockenzorn erreicht das Nest")
	var before := Checkpoint.decode(safe)
	check.call(before and before.run.game.room.reach.nest.hp == 48, "R vor dem Sieg")
	check.call(trip.portal().is_empty(), "Tor nach dem Kampf")
	var copy := Checkpoint.decode(JSON.parse_string(JSON.stringify(Checkpoint.encode(trip))))
	check.call(copy and copy.portal().is_empty() and not copy.run.game.room.reach.nest.hp
		and copy.run.ground().size() == run.ground().size(), "Ruine nach der Torreise")
	safe.level.floors[0].reach.nest = [48, true]
	check.call(Checkpoint.decode(safe) == null, "Keine Prämie für ein unzerstörtes Nest")
