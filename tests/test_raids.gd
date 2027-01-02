extends RefCounted

const D = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	var run := D.new(1873)
	run.restore(1, [0], false, 100)
	var raid := run.raid
	raid.sites[0].total = 200
	run.game.hero_pos = raid.sites[0].at
	run.game.hero.health_floor = 1
	run.advance(0.1)
	run.advance(3.3)
	for step in 90:
		for foe in run.game.enemies:
			if foe.fighter.hp:
				foe.fighter.take_damage(999)
		run.advance(0.55)
		if raid.slot < 0:
			break
	check.call(raid.sent == 200 and raid.slot < 0, "Knochenflut mit 200 Skeletten und Hauptmann")
	for kind in 4:
		for flee in [true, false]:
			_trial(kind, flee, check)


func _trial(kind: int, flee: bool, check: Callable) -> void:
	var run := D.new(1873 + kind)
	run.restore(1, [0], false, 100)
	var raid = run.get("raid")
	check.call(raid != null, "Invasionen werden im Plan vorbereitet")
	if not raid:
		return
	var game := run.game
	var road := game.room.reach
	road.cleared = (1 << (14 + road.elites())) - 1
	road.prizes = road.cleared & ~16383
	var data: Dictionary = raid.sites[0]
	check.call(data.kind == kind and raid.sites.size() in [1,2,3], "Beispielseed")
	var start := run.ground().size()
	game.hero_pos = data.at
	game.hero.health_floor = 1
	var notices := []
	raid.notice.connect(func(message): notices.append(message))
	run.advance(0.01)
	run.advance(0)
	check.call(raid.slot == 0 and notices.is_empty(), "Kein Hinweis vor dem Erscheinen")
	run.advance(2.9)
	check.call(game.living() == 0, "Drei Sekunden Vorlauf")
	game.active_limit = 0
	run.advance(0.2)
	check.call(game.living() == 0 and raid.slot == 0, "Volles Feld")
	game.active_limit = 18
	run.advance(0.1)
	check.call(game.living() > 0, "Ankunft bei Platz")
	var ids := {}
	if flee:
		game.hero_pos = Vector2(59, 38)
		run.advance(0.1)
	else:
		for i in 150:
			for foe in game.enemies:
				if foe.fighter.hp:
					ids[foe.serial] = true
					foe.fighter.take_damage(999)
			run.advance(0.6)
			if raid.slot < 0:
				break
	check.call(raid.slot == -1 and not run.guarded(), "Ziel erreicht oder Rückzug")
	if kind == 0 and not flee:
		check.call(ids.size() == data.total, "Jede Reihe der Knochenflut")
	check.call(run.ground().size() == start + int(not flee), "Genau ein Fund beim Sieg")
	var clone := D.Dungeon.new(1873 + kind, 0).room(1).reach
	check.call(clone.restore(road.save()) and clone.get("events") == road.get("events"), "Abschluss gespeichert")
	game.hero_pos = data.at
	run.advance(0.1)
	check.call(raid.slot == -1, "Kein zweiter Beginn")
