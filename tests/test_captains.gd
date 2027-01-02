extends RefCounted

const D = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	var run := D.new(1873)
	run.restore(1, [0], false, 100)
	var hunt := run.hunt
	check.call(hunt.packs.size() > 14, "Eigene Elitegruppen")
	if hunt.packs.size() == 14:
		return
	for n in range(1, 41):
		var plan := D.Dungeon.new(1873, 0, D.Dungeon.VERSION, "", n)
		var room := plan.room(plan.reach_index())
		var roster := D.Hunt.new(room)
		var elites := roster.packs.filter(func(pack): return pack.role == "elite")
		var bosses := elites.filter(func(pack): return pack.second >= 0)
		check.call(elites.size() == 5 and bosses.size() == 2, "Unveränderte Anführer %d" % n)
		for group in elites:
			check.call(group.kinds.size() in range(16, 22) and room.walkable(group.at), "Erreichbares Rudel")
	var game := run.game
	game.room.reach.cleared = 16383
	game.hero_pos = hunt.packs[14].at
	run.advance(0.1)
	var chief = game.enemies[0].get("chief")
	check.call(chief != null, "Die erste Wache führt")
	if not chief:
		return
	var foe := game.enemies[0]
	game.hero.health_floor = 1
	var center := game.hero_pos
	foe.pos = center + Vector2.UP
	for first in 4:
		for second in 4:
			if second == first:
				continue
			chief.primary = first
			chief.secondary = second
			foe.fighter.hp = foe.fighter.max_hp
			check.call(chief.call("power", foe) == first, "Erste Eigenschaft")
			foe.fighter.hp = 20
			check.call(chief.call("power", foe) == second, "Wechsel bei halber Kraft")
	chief.secondary = -1
	chief.primary = 2
	var hp := foe.fighter.hp
	game.hero.hp = 6
	chief.call("prepare", game, foe)
	chief.call("advance", game, foe, 1.6)
	check.call(game.hero.hp == 1 and foe.fighter.hp == hp + 5, "Tatsächlich entzogene Kraft")
	chief.primary = 0
	game.hero.hp = 50
	chief.call("prepare", game, foe)
	foe.fighter.interrupt()
	chief.call("advance", game, foe, 1.6)
	check.call(game.hero.hp == 50, "Unterbrechung")
	chief.primary = 1
	chief.call("prepare", game, foe)
	var target: Vector2 = chief.point
	chief.call("advance", game, foe, 1.6)
	check.call(foe.pos == target and not foe.pos.is_equal_approx(game.hero_pos), "Angekündigter Wechsel")
	var dead := game.enemies[1]
	dead.fighter.take_damage(999)
	var score := game.streak
	chief.primary = 3
	chief.call("prepare", game, foe)
	chief.call("advance", game, foe, 1.6)
	check.call(game.enemies.back().get("revived") == true, "Totenruf")
	game.enemies.back().fighter.take_damage(999)
	check.call(game.streak == score, "Tote zählen nur einmal")
	var size := run.ground().size()
	for i in 12:
		for actor in game.enemies:
			actor.fighter.take_damage(999)
		run.advance(0.45)
	check.call(run.ground().size() == size + 1 and not run.guarded(), "Ein Gruppenfund")
