extends RefCounted

const D = preload("res://game/descent.gd")
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	trip.run.restore(1, [0], false, 100)
	var room := trip.run.game.room
	var chain = room.reach.get("chain")
	check.call(chain != null, "Gezielte Auslöser in den sechs Bezirken")
	if not chain:
		return
	_command(check)
	var small := _trial(check, 0.02)
	var large := _trial(check, 9.0)
	check.call(small == large, "Gleiche Schäden, Reihenfolge und Durchbrüche")
	var game := trip.run.game
	var impacts: Array[int] = []
	chain.impact.connect(func(_at, source := -1): impacts.append(source))
	game.hero_pos = Vector2(9, 43)
	game.container_hit.emit(Vector2(9, 42))
	check.call(not room.can_step(Vector2(22, 42), Vector2(27, 42)), "Der Durchbruch beginnt geschlossen")
	chain.advance(trip.run, 4)
	check.call(impacts.count(chain.CART) == 6 and impacts.count(chain.POWDER) == 1
		and impacts.count(chain.WALL) == 1, "Lore, Explosion und Durchbruch für die Darstellung unterscheiden")
	check.call(room.can_step(Vector2(22, 42), Vector2(27, 42)) and game.hero.hp == 100,
		"Lore sprengt die Wand und lässt einen seitlichen Fluchtweg")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.run.game.room.clear(Vector2(22, 42), Vector2(27, 42)),
		"Nach Laden bleibt der Durchbruch passierbar")
	var plan := D.Dungeon.new(1873, 1)
	var blocked := plan.room(1)
	blocked.reach.walls.append(Rect2(-35.5, 7, 0.5, 4))
	blocked.rebuild()
	trip.run.game.room = blocked
	chain = blocked.reach.get("chain")
	chain.trigger(1)
	chain.advance(trip.run, 9)
	check.call(not chain.spent(5), "Kein Überspringen auf das Öl durch Deckung")


func _trial(check: Callable, delta: float) -> Array:
	var run := D.new(1873)
	run.restore(1, [0], false, 100)
	var game := run.game
	var chain = game.room.reach.get("chain")
	var targets: Array[Vector2] = [Vector2(-39,-10), Vector2(-36,9), Vector2(-33,9),
		Vector2(16,42), Vector2(21.5,42), Vector2(40,10), Vector2(0,-84)]
	var kinds := []
	kinds.resize(targets.size())
	kinds.fill("archer")
	game.setup(kinds, Vector2.ZERO, targets)
	for foe in game.enemies:
		foe.fighter.hp = 100
	game.hero_pos = Vector2(40, 10)
	for id in 4:
		check.call(chain.trigger(id) and not chain.trigger(id), "Ein Auslöser pro Objekt")
	chain.advance(run, 0)
	check.call(not chain.used and game.hero.hp == 100, "Pause während der Warnung")
	for i in ceili(9 / delta):
		chain.advance(run, delta)
	var health := game.enemies.map(func(foe): return foe.fighter.hp)
	check.call(chain.used == 255 and game.hero.hp < 100 and health[6] == 100, "Alle fünf Reaktionen und Ketten")
	check.call(health.slice(0, 6).all(func(hp): return hp < 100), "Streifen, Fall, Öl, beide Fässer, Lore und Lava")
	check.call(game.enemies[3].pos.x > 16, "Die Lore stößt Gegner zurück")
	return [health, game.hero.hp, chain.used]

func _command(check: Callable) -> void:
	var run := D.new(1874)
	run.restore(1, [0], false, 100)
	var game := run.game
	var chain := game.room.reach.chain
	var grip: Vector2 = chain.HANDLES[chain.LAMP]
	game.hero_pos = grip + Vector2.UP
	game.container = grip
	game.advance(0.01)
	run.move_to(grip + Vector2.LEFT)
	run.advance(1.0)
	check.call(not chain.busy() and not chain.used, "Neuer Laufbefehl bricht den Hieb ab")
	game.hero_pos = grip + Vector2.UP
	game.container = grip
	for i in 200:
		run.advance(0.02)
		if chain.busy():
			break
	check.call(chain.busy() and run.fighting(), "Waffenhieb löst Leuchter aus und schützt den letzten Stand")
	chain.advance(run, 6)
	check.call(chain.spent(chain.KEG) and game.hero.hp == 100, "Sicher an der Haltekette")
	var spells := D.Magic.new(1874)
	var aim: Vector2 = chain.START[chain.POWDER]
	game.hero_pos = aim + Vector2.LEFT * 5
	game.setup(["archer"], aim, [aim])
	run.skills.spells.append("fireball")
	check.call(spells.cast("fireball", game, run.skills).is_empty(), "Gezielter Feuerball am Fass")
	spells.advance(1.0, game)
	chain.advance(run, 2)
	check.call(chain.spent(chain.WALL) and not chain.spent(chain.CART), "Fass öffnet Mauer auch ohne Lore")
