extends RefCounted

const Journey = preload("res://game/journey.gd")
const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")


func run(check: Callable) -> void:
	_finishers(check)
	_dagger(check)
	_steering(check)
	_chain(check)
	_rhythm(check)
	_rush_tempo(check)
	_steel(check)
	_around_wall(check)
	for id in ["bronze", "greatsword", "hatchet", "maul", "dirk", "pike"]:
		var game := Encounter.new()
		game.hero_pos = Vector2(-4, 2)
		var points := [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2(1.9, 0), Vector2(4, 0)]
		var kinds := []
		for i in points.size():
			points[i] += game.hero_pos
			kinds.append("skeleton_sword")
		game.setup(kinds, Vector2.ZERO, points)
		game.hero.set_attack(20, Loot.STRIKES[id])
		game.hero.begin_attack()
		game._advance_strike(game.hero.windup)
		var dead := []
		for i in points.size():
			if game.enemies[i].fighter.hp == 0:
				dead.append(i)
		var expected := {"bronze": [0, 1], "greatsword": [0, 1, 2, 3], "hatchet": [0, 1],
			"maul": [0, 1, 2], "dirk": [0], "pike": [0, 3]}
		check.call(dead == expected[id], "%s trifft die passende Fläche, getroffen %s" % [id, dead])
		check.call(game.warden.hp > 0, "Das neue Ziel überlebt den Hieb")
	var blocked := Encounter.new()
	blocked.hero_pos = Vector2(2.7, -2)
	blocked.setup(["skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[Vector2(2.7, -3), Vector2(4.3, -2)])
	blocked.hero.set_attack(20, Loot.STRIKES.greatsword)
	blocked.hero.begin_attack()
	blocked._advance_strike(1.0)
	check.call(blocked.warden.hp > 0, "Der Rundumschlag endet an der Wand")


func _rhythm(check: Callable) -> void:
	for hz: int in [30, 60, 120]:
		var game := Encounter.new()
		game.warden_pos = game.hero_pos + Vector2.UP
		game.warden.hp = 1000
		game.warden.damage = 0
		game.attack()
		game.hold(Vector2.UP)
		var uninterrupted := true
		var accurate := true
		var count := 0
		for i in 5 * hz:
			game.advance(1.0 / hz)
			uninterrupted = uninterrupted and game.hero.phase != Encounter.Fighter.Phase.IDLE
			if not game.hits.is_empty():
				var expected := game.hero.windup + count * (game.hero.windup + game.hero.recovery)
				var elapsed := float(i + 1) / hz
				accurate = accurate and elapsed >= expected - 0.00001 and elapsed < expected + 1.0 / hz
				count += 1
		check.call(uninterrupted and accurate and count == 6,
			"Die Schlagfolge bleibt ohne Leerbild und Taktverlust bei %d Hz" % hz)


func _around_wall(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(2.7, -3)
	game.setup(["skeleton_pike", "skeleton_sword"], Vector2.ZERO,
		[Vector2(4.3, -3), Vector2(2.7, -4.64)])
	game.hold(Vector2(1, -1))
	game.advance(1.0 / 60)
	check.call(game.target_index == 1 and game.hero.phase == Encounter.Fighter.Phase.WINDUP,
		"Die freie Wache in Reichweite hat Vorrang vor dem Umweg um die Mauer")
	game.release()
	game.attack(0)
	game.advance(1.0 / 60)
	check.call(game.target_index == 0 and game.hero_pos.y > -3, "Ein Klick wählt auch den Umweg")
	game.attack(1)
	game.hold(Vector2.UP)
	game.warden.take_damage(100)
	game.advance(1.0 / 60)
	check.call(game.target_index == 0 and game.attacking, "Das letzte Ziel bleibt um die Ecke erreichbar")


func _chain(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_sword", "skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[Vector2(-3, 2), Vector2(-5, 2), Vector2(-2, 2)])
	game.hero.set_attack(20, Loot.STRIKES.dirk)
	game.attack(0)
	game.hold(Vector2.RIGHT)
	game.advance(0.15)
	var start := game.hero_pos
	game.advance(1.0 / 60)
	check.call(game.attacking and game.target_index == 2, "Beim Halten zählt die Angriffsrichtung")
	check.call(game.hero_pos.x > start.x and game.hero.phase == Encounter.Fighter.Phase.RECOVERY,
		"Beim Halten läuft die Figur nach dem Treffer schon während der Erholung zum nächsten Ziel")
	game.release()
	var before := game.hero_pos
	game.attack(2)
	game.advance(1.0 / 60)
	check.call(game.hero_pos.x > before.x and game.hero.phase == Encounter.Fighter.Phase.RECOVERY,
		"Auch ein einzelner Klick setzt die Verfolgung ohne Wartezeit fort")
	for i in 60:
		game.advance(1.0 / 60)
	check.call(not game.attacking and game.warden.hp > 0, "Loslassen beendet den Zielwechsel")
	game.hold(Vector2.LEFT)
	game.move_to(Vector2(-4, 3))
	game.advance(0.1)
	check.call(not game.attacking and not game.route.is_empty(), "Laufen hat Vorrang")
	game = Encounter.new()
	game.warden_pos = game.hero_pos + Vector2.UP
	game.attack()
	game.hold(Vector2.UP)
	for step in [1, 2, 3, 4, 1]:
		game.advance(game.hero.windup)
		check.call(game.combo == step, "Kombo erreicht Schritt %d" % step)
		game.advance(game.hero.recovery)


func _steel(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.skills.learn("frost")
	check.call(trip.choose_frost("steel"), "Kalter Stahl benötigt nur das Frostbuch")
	trip.depart()
	var run := trip.run
	var game := Encounter.new()
	run.game = game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["troll", "troll"], Vector2(4, 2))
	game.enemies[0].pos = Vector2(0, 2)
	game.enemies[1].pos = Vector2(-3, 2)
	game.hero.set_attack(10, Loot.STRIKES.greatsword)
	run.cast_spell("frost")
	run.magic.advance(0.25, game)
	check.call(run.magic.frost.targets == [1], "Nur das Nebenziel trägt vor dem ersten Schlag eine Raute")
	game.enemies[0].pos = Vector2(-4, 3)
	run.attack(0)
	run.advance(game.hero.windup)
	check.call(game.hits == [0, 1] and run.skills.mana == 76,
		"Ein markiertes Nebenziel spendet beim Streiftreffer kein Mana")
	run.advance(game.hero.recovery)
	run.attack(1)
	run.advance(game.hero.windup)
	check.call(not game.hits.is_empty() and game.hits[0] == 1 and run.skills.mana == 84
		and run.magic.frost.targets.is_empty(), "Kalter Stahl gibt beim Haupttreffer acht Mana")


func _steering(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_sword", "skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[Vector2(-3, 2), Vector2(-2, 2), Vector2(-5, 2)])
	game.steering = true
	for i in 100:
		game.steer(Vector2(1, 2), 1.0 / 60)
		game.advance(1.0 / 60)
	check.call(game.enemies[0].fighter.hp == 0 and game.enemies[1].fighter.hp == 0
		and game.enemies[2].fighter.hp > 0, "Nur die Wachen in Laufrichtung angreifen")
	game.steer(Vector2(-7, 2), 0.2)
	game.advance(0.01)
	game.release()
	check.call(not game.attacking and game.route.is_empty(), "Loslassen beendet die Bodenverfolgung")


func _finishers(check: Callable) -> void:
	for id in [""] + Loot.STRIKES.keys():
		var game := Encounter.new()
		game.hero_pos = Vector2(-4, 2)
		game.setup(["gnome", "gnome", "gnome", "gnome"], Vector2.ZERO,
			[Vector2(-3, 2), Vector2(-5, 2), Vector2(-4, 3), Vector2(-1.6, 2)])
		for foe in game.enemies:
			foe.fighter.hp = 500
		game.hero.set_attack(17, Loot.STRIKES.get(id, Encounter.Fighter.HERO))
		game.attack()
		game.hold(Vector2.RIGHT)
		for step in 3:
			game._approach_target(0.0)
			game._advance_strike(game.hero.windup)
			game.hero.advance_attack(game.hero.recovery, game.warden, false)
		var hp := game.warden.hp
		game.hits.clear()
		game._approach_target(0.0)
		game._advance_strike(game.hero.windup)
		check.call(game.combo == 4 and hp - game.warden.hp == 34 and game.hero.sequence == 0,
			"Doppelter Schaden genau einmal auch bei ungeradem Grundwert " + id)
		match game.hero.technique:
			Loot.Move.SPIN:
				check.call(game.weapon_contacts == game.hits.size(), "Nur direkt getroffene Gegner zählen zum Wirbel")
				check.call(game.hits == ([0, 1, 2, 3] if id in ["greatsword", "balmung", "gram", "excalibur"] else [0, 1, 2]),
					"Wirbel und erweiterte Druckwelle " + id)
			Loot.Move.LUNGE:
				check.call(game.hits == [0], "Sechs Stiche bleiben am Hauptziel")
			Loot.Move.THRUST:
				check.call(game.hits == [0, 3] if game.hero.reach >= 2.4 else game.hits == [0],
					"Nur die Reihe vor der Spitze " + id)
			Loot.Move.LEAP:
				check.call(game.enemies[1].stagger > 0, "Hammer betäubt die hintere Wache " + id)
			Loot.Move.SWEEP:
				check.call(game.enemies[1].pos.x < -5.0, "Axt schleudert leichte Wachen " + id)


func _dagger(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["gnome", "gnome"], Vector2.ZERO, [Vector2(-3, 2), Vector2(-4, 3)])
	game.hero.set_attack(17, Loot.STRIKES.dirk)
	var signals := []
	game.warden.damaged.connect(func(): signals.append(true))
	game.warden.hp = 7
	game.attack()
	game.hold(Vector2.RIGHT)
	game.hero.sequence = 3
	game.advance(0.15)
	check.call(game.wrath.charge == 1 and game.warden.hp == 12 and signals.size() == 2,
		"Nach zwei tödlichen Teiltreffern verfällt der Rest der Dolchfolge")
	game.hero.sequence = 3
	game.hero.set_attack(20, Loot.STRIKES.bronze)
	check.call(game.hero.sequence == 0, "Ein Waffenwechsel verwirft den Abschluss")
	var fx := preload("res://art/battle_effects.gd").new()
	for move in Loot.Move.values():
		fx.finish_strike(Vector3.ZERO, Vector3.RIGHT, move, 1.5, false)
		fx.advance(0.1)
		check.call(fx.mesh.get_surface_count() == 1, "Schlagspur für Technik %s" % move)
		fx.advance(0.3)
	fx.free()


func _rush_tempo(check: Callable) -> void:
	for hz: int in [30, 60, 120]:
		for bonus: int in [0, 15, 30]:
			var game := Encounter.new()
			game.hero.set_attack(20, Loot.STRIKES.cleaver)
			game.warden_pos = game.hero_pos + Vector2.UP
			game.warden.hp = 1000
			game.warden.damage = 0
			game.warden.windup = 10.0
			for i in bonus / 3:
				_kill_extra(game)
			game.attack()
			game.hold(Vector2.UP)
			var hits := 0
			var accurate := true
			for tick in hz * 6:
				if tick == 2 * hz and bonus > 0:
					_kill_extra(game)
				game.advance(1.0 / hz)
				if not game.hits.is_empty():
					var at := (game.hero.windup + hits * 0.8) / (1.0 + bonus * 0.01)
					accurate = accurate and tick + 1 == ceili(at * hz - 0.00001)
					hits += 1
					if hits == 6:
						break
			check.call(accurate and hits == 6, "Fünf Abstände mit +%d Prozent bei %d Hz" % [bonus, hz])


func _kill_extra(game: Encounter) -> void:
	game._add_enemy("gnome", Vector2(6, 6))
	game.enemies.back().fighter.take_damage(999)
