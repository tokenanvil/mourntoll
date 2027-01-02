extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const Encounter = preload("res://game/encounter.gd")
const Magic = preload("res://game/magic.gd")
const Skills = preload("res://game/skills.gd")
const Spells = preload("res://game/spells.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Shop = preload("res://game/shop.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(13)
	var saved := Checkpoint.encode(trip)
	check.call(saved.get("spells") == ["heal", "portal"], "Heilung und Tor von Anfang an")
	check.call(Shop.new(Shop.GROCER).stock.any(func(item): return item.id == "mana"),
		"Enna bietet Manatränke an")
	trip.depart()
	check.call(not trip.run.cast_spell("fireball").is_empty() and trip.skills.mana == 100
		and not trip.run.game.alert, "Gesperrter Zauber verbraucht kein Mana und weckt niemanden")
	_books(trip, check)
	_chain(check)
	_healing(check)
	_lure(check)
	_lure_wave(check)
	_fire(check)
	_wall(check)
	_victory(check)
	_frost(check)
	_anchor(check)
	_anchor_lifetime(check)
	_both_lessons(check)
	_anchor_interactions(check)
	_steam(check)
	_marks(check)
	_mark_limits(check)
	_pressure(check)
	_intercepted(check)
	_portal(check)
	_empty_room(check)
	_save(check)


func _empty_room(check: Callable) -> void:
	var healed := Descent.new(1873)
	healed.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 50)
	healed.skills.gain(200)
	check.call(healed.skills.select("mend") and healed.cast().is_empty() and healed.game.hero.hp == 90
		and healed.skills.xp == 200 and healed.ground().is_empty(),
		"Wundsegen heilt ohne Gegner und ohne erneute Raumprämie")
	for id in ["ring", "frost", "wall", "fireball", "lure", "anchor"]:
		var run := Descent.new(1873)
		run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 70)
		run.skills.learn(id, ["fen", "frost"])
		var point := run.game.hero_pos + Vector2.RIGHT
		check.call(run.cast_spell(id, point).is_empty() and run.magic.active.size() == 1
			and run.skills.mana == 100 - Spells.COST[id] and not run.fighting(),
			"Zauber ohne Gegner im geräumten Eingang · " + id)
		if id == "anchor":
			run.game.hero_pos = point
			check.call(run.cast_spell(id).is_empty() and run.game.hero_pos == Dungeon.START,
				"Kostenlos zurück zum Reifanker außerhalb eines Kampfes")
		run.advance(0.1)
		check.call(not run.guarded() and run.ground().is_empty(), "Kein weiterer Sieg durch " + id)


func _books(trip: Journey, check: Callable) -> void:
	var learned := ["heal", "portal"]
	var expected := ["fireball", "ring", "wall", "frost"]
	for depth in 3:
		for index: int in [Dungeon.ENTRY, Dungeon.EXIT]:
			var run := trip.run
			# Hier prüfen wir das gezielte Lesen nach dem Laden.
			run.auto_supplies = false
			var books := run.ground().keys().filter(func(item): return item.slot == "book")
			check.call(books.is_empty(), "Kein Buch vor dem Tod eines Magiers")
			check.call(Pilgrim.fight(run), "Auch ohne Zauber ist der Raum zu schaffen")
			books = run.ground().keys().filter(func(item): return item.slot == "book")
			var mage := depth == 1 or (depth == 0 and index == Dungeon.EXIT) or (depth == 2 and index == Dungeon.ENTRY)
			check.call(books.size() == (1 if mage else 0), "Ein Buch je Magier auf Ebene %d, Raum %d" % [depth, index])
			if mage and books.size() == 1:
				var book: Loot = books[0]
				var id: String = expected.pop_front()
				check.call(book.id == "book_" + id and Checkpoint.encode(trip).spells == learned,
					"Zauber bleibt bis zum Lesen des richtigen Buches gesperrt")
				var state := Checkpoint.encode(trip)
				var duplicate := state.duplicate(true)
				var floor: Dictionary = duplicate.level.floors[depth]
				floor.ground.append(floor.ground.filter(func(row): return row.id == book.id)[0])
				check.call(not Checkpoint.decode(duplicate), "Ein Buch kann nur einmal auf dem Boden liegen")
				var known := state.duplicate(true)
				known.spells.append(id)
				check.call(not Checkpoint.decode(known), "Gelernte Zauber liegen nicht mehr am Boden")
				var misplaced := state.duplicate(true)
				var rows: Array = misplaced.level.floors[depth].ground
				rows.filter(func(row): return row.id == book.id)[0].id = "book_ring" if id != "ring" else "book_wall"
				check.call(not Checkpoint.decode(misplaced), "Falscher Fundort verworfen")
				trip = Checkpoint.decode(state)
				run = trip.run
				book = run.ground().keys().filter(func(item): return item.slot == "book")[0]
				# Nur das Buch aufnehmen, auch wenn ein Trank auf dem Weg liegt.
				run.auto_supplies = false
				var size := run.inventory.bag.size()
				run.collect(book)
				for tick in 720:
					run.advance(Pilgrim.STEP)
					if not run.ground().has(book):
						break
				learned.append(id)
				check.call(Checkpoint.encode(trip).spells == learned and not run.ground().has(book)
					and run.inventory.bag.size() == size, "Buch lehrt " + id + " und belegt kein Feld")
			if index == Dungeon.ENTRY:
				check.call(Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT), "Zum Ausgang")
			elif depth < 2:
				check.call(Pilgrim.visit(run, Descent.DOWN), "Nächste Ebene")
	check.call(expected.is_empty(), "Alle vier Bücher sind im selben Abstieg erreichbar")


func _healing(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart()
	var run := trip.run
	var hero := run.game.hero
	check.call(not run.cast_spell("heal").is_empty() and run.skills.mana == 100,
		"Volles Leben schützt den Manavorrat")
	hero.hp = 41
	run.skills.mana = 17
	check.call(not run.cast_spell("heal").is_empty() and hero.hp == 41 and run.skills.mana == 17,
		"Zu wenig Mana hat keine Wirkung")
	run.skills.mana = 18
	check.call(run.cast_spell("heal").is_empty() and hero.hp == 81 and run.skills.mana == 0
		and run.skills.energy == 100 and not run.game.alert, "Heilung nutzt nur Mana")
	var potion := Loot.make("mana")
	run.inventory.pickup(potion)
	check.call(not run.inventory.consume(potion, hero) and run.inventory.bag.has(potion),
		"Ein Manatrank kann nie als Heiltrank verbraucht werden")
	check.call(run.inventory.consume(potion, hero, run.skills) and hero.hp == 81
		and run.skills.mana == 45 and not run.inventory.bag.has(potion), "Ein Trank füllt 45 Mana auf")
	run.inventory.pickup(potion)
	run.skills.mana = 100
	check.call(not run.inventory.consume(potion, hero, run.skills) and run.inventory.bag.has(potion),
		"Bei vollem Mana bleibt der Manatrank erhalten")
	run.skills.mana = 99
	check.call(run.inventory.consume(potion, hero, run.skills) and run.skills.mana == 100,
		"Kein Mana oberhalb der Obergrenze")
	hero.hp = 0
	check.call(not run.cast_spell("heal").is_empty() and hero.hp == 0, "Keine Wiederbelebung nach dem Tod")


func _pair() -> Encounter:
	var game := Encounter.new()
	game.hero_pos = Vector2(-6, 1)
	game.setup(["troll", "troll"], Vector2(1, 1))
	game.enemies[0].pos = Vector2(0, 1)
	game.enemies[1].pos = Vector2(1, 1)
	return game


func _lure(check: Callable) -> void:
	var magic := Magic.new(13)
	var game := _pair()
	var skills := Skills.new()
	skills.learn("lure", ["fen"])
	check.call(magic.cast("lure", game, skills).is_empty() and not game.alert and skills.mana == 84,
		"Ein vorbereitetes Lockgeläut weckt niemanden")
	game.alert = true
	game.enemies[0].pos.x = 0.01
	magic.advance(0.1, game)
	check.call(magic.active.size() == 1 and magic.active[0].followers.is_empty(),
		"Bei 6,01 m bleiben die Gegner außerhalb des Echos")
	game.enemies[0].pos.x = 0.0
	magic.advance(0.1, game)
	check.call(magic.active.size() == 1 and magic.active[0].followers == [game.enemies[0]]
		and is_equal_approx(game.enemies[0].echo_remaining, 1.8), "Neu eintreffende Verfolger hören das Echo")
	magic.advance(2.0, game)
	game = _pair()
	game.alert = true
	game.enemies[0].pos.x = 0.0
	skills.mana = 15
	check.call(not magic.cast("lure", game, skills).is_empty() and skills.mana == 15,
		"15 Mana reichen für Lockgeläut nicht")
	skills.mana = 16
	check.call(magic.cast("lure", game, skills).is_empty() and skills.mana == 0,
		"Genau 6 m und 16 Mana reichen")
	if magic.active.is_empty():
		return
	skills.mana = 100
	check.call(not magic.cast("lure", game, skills).is_empty() and skills.mana == 100,
		"Nur ein Echo gleichzeitig")
	game.hero_pos = Vector2(-4, 4)
	game.advance(1.99)
	magic.advance(1.99, game)
	check.call(magic.active.size() == 1 and magic.active[0].center == Vector2(-6, 1)
		and game.warden_pos.y == 1 and game.enemies[1].pos.y > 1, "Das Echo bleibt nur für den nahen Troll stehen")
	game.advance(0.11)
	magic.advance(0.11, game)
	check.call(magic.active.is_empty() and magic.hits.is_empty() and game.warden.hp == 135
		and game.warden_pos.y > 1, "Nach zwei Sekunden verfolgt der Troll auch im langen Takt die Figur")
	check.call(game.warden_pos.is_equal_approx(Vector2(-3.8, 1).move_toward(game.hero_pos, 0.19)),
		"Nur die ersten zwei Sekunden zählen für den Weg zum Echo")


func _lure_wave(check: Callable) -> void:
	var run := Descent.new(1873)
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	run.skills.learn("lure", ["fen"])
	run.skills.learn("wall")
	var game := run.game
	game.hero_pos = Vector2.ZERO
	game.warden_pos = Vector2(0, -3)
	game.warden.hp = 1
	run.cast_spell("wall")
	run.advance(0.1)
	run.advance(1.0)
	game.hero_pos = Vector2.ZERO
	game.warden_pos = Vector2(0, -3)
	game.warden.hp = 1
	game.alert = true
	check.call(run.cast_spell("lure").is_empty() and run.cast_spell("wall").is_empty(),
		"Während des Lockgeläuts bleibt die Flammenwand verfügbar")
	run.advance(0.1)
	check.call(run.magic.active.size() == 1 and run.magic.active[0].id == "wall",
		"Schon mit dem letzten Treffer endet nur das Echo")
	run.advance(1.0)
	check.call(game.enemies[0].kind == "mage" and run.magic.active.is_empty() and run.skills.xp == 0,
		"Die nächste Welle beginnt ohne alte Ziele oder verfrühte Belohnung")


func _fire(check: Callable) -> void:
	var magic := Magic.new(51)
	var game := _pair()
	var centers: Array[Vector2] = []
	var origins: Array[Vector2] = []
	magic.burst.connect(func(at): centers.append(at))
	game.warden.health_lost.connect(func(_amount, at, cause, _dead):
		if cause == &"blast":
			origins.append(at))
	var skills := Skills.new()
	for id in Spells.BOOKS:
		check.call(skills.learn(id) and not skills.learn(id), "Einmaliges Lernen von " + id)
	check.call(magic.cast("fireball", game, skills).is_empty() and game.alert
		and skills.mana == 88 and game.warden.hp == 135, "Ein Feuerball fliegt zum Gegner")
	magic.advance(0.2, game)
	check.call(magic.hits.is_empty() and magic.active[0].center.x > -6, "Kein vorzeitiger Einschlag")
	magic.advance(0.3, game)
	check.call(magic.hits == [0, 1] and game.warden.hp == 101, "Explosion mit Flächenschaden")
	magic.advance(1, game)
	check.call(game.warden.hp == 101 and magic.active.is_empty(), "Explosion trifft nur einmal")
	check.call(centers.size() == 1 and origins == centers, "Eine Druckfront und Rückstoß vom selben Einschlag")
	game.hero_pos = Vector2(3, -2)
	game.enemies[0].pos = Vector2(4, -2)
	game.enemies[1].pos = Vector2(5, -2)
	check.call(not magic.cast("fireball", game, skills).is_empty()
		and not magic.cast("wall", game, skills).is_empty() and skills.mana == 88, "Deckung schützt vor Zielzaubern")
	game = _pair()
	game.hero_pos = Vector2(-2, 1)
	game.enemies[1].pos = Vector2(2, 1)
	check.call(magic.cast("ring", game, skills).is_empty()
		and not magic.cast("ring", game, skills).is_empty() and skills.mana == 68, "Nur ein Ring gleichzeitig")
	magic.advance(0.1, game)
	check.call(magic.hits == [0], "Nur Gegner im Nahbereich brennen")
	game.hero_pos = Vector2(1, 1)
	magic.advance(0.5, game)
	check.call(magic.hits == [0, 1] and game.warden.hp == 117, "Der Ring zieht mit und brennt weiter")
	magic.advance(3, game)
	check.call(magic.active.is_empty() and game.warden.hp == 81, "Exakt sechs Feuertreffer in drei Sekunden")
	game = _pair()
	game.enemies[1].pos = Vector2(0, 4)
	check.call(magic.cast("wall", game, skills).is_empty() and skills.mana == 38, "Flammenwand kostet 30 Mana")
	game.hero_pos = Vector2(-7, 2)
	magic.advance(0.1, game)
	check.call(magic.hits == [0, 1] and magic.active[0].center == Vector2(0, 1), "Breite Wand bleibt am Ziel")
	game.enemies[0].pos = Vector2(-3, 1)
	magic.advance(4.0, game)
	check.call(game.enemies[0].fighter.hp == 123 and game.enemies[1].fighter.hp == 39
		and magic.active.is_empty(), "Nur wer in der Fläche bleibt, erleidet den vollen Schaden")


func _wall(check: Callable) -> void:
	var magic := Magic.new(51)
	var game := _pair()
	var skills := Skills.new()
	skills.learn("wall")
	var end := Vector2(6, 1)
	skills.mana = 29
	check.call(not magic.cast("wall", game, skills, end).is_empty() and skills.mana == 29,
		"29 Mana reichen auch mit Bodenziel nicht")
	skills.mana = 30
	for point in [end + Vector2(0.01, 0), Vector2(-1, -1), Vector2(1, -3)]:
		check.call(not magic.cast("wall", game, skills, point).is_empty() and not game.alert
			and magic.active.is_empty() and skills.mana == 30, "Kein Einsatz außer Reichweite, im oder hinter dem Pfeiler")
	check.call(magic.cast("wall", game, skills, end).is_empty() and skills.mana == 0 and game.alert,
		"Ein leerer Zielpunkt in genau 12 m weckt die normale Welle")
	var wall := magic.active[0]
	check.call(wall.center == end and wall.axis == Vector2.RIGHT and wall.duration == 4,
		"Die Wand liegt quer zur Zielrichtung und bleibt vier Sekunden")
	skills.mana = 30
	magic.advance(3.99, game)
	check.call(not magic.cast("wall", game, skills, end).is_empty() and skills.mana == 30
		and magic.hits.is_empty(), "Kein zweiter Einsatz während des Brands")
	magic.advance(0.02, game)
	var center := Vector2(-1, 1)
	check.call(magic.cast("wall", game, skills, center).is_empty(), "Nach vier Sekunden ist der Platz frei")
	wall = magic.active[0]
	check.call(Magic.wall_contains(wall, center + Vector2(1.8, 4), game.room)
		and not Magic.wall_contains(wall, center + Vector2(1.81, 4), game.room)
		and not Magic.wall_contains(wall, center + Vector2(1.8, 4.01), game.room),
		"Brand reicht bis zum äußersten Eckpunkt der 8 × 3,6 m großen Wand")
	game.enemies[0].pos = Vector2(-1, -3)
	game.enemies[1].pos = Vector2(-1, 0)
	magic.advance(0.1, game)
	check.call(magic.hits.is_empty() and not Magic.wall_contains(wall, game.enemies[0].pos, game.room)
		and not Magic.wall_contains(wall, game.enemies[1].pos, game.room),
		"Deckung und unbetretbarer Rand am Pfeiler bleiben aus Brand und Treffer ausgespart")
	game.enemies[0].pos = Vector2(-1, 5)
	magic.advance(0.5, game)
	check.call(magic.hits == [0], "Troll kann in die brennende Fläche laufen")


func _victory(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	var prizes := []
	run.victory.connect(func(gold, xp, _detail): prizes.append([gold, xp]))
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	Pilgrim.gather_guards(run.game)
	run.cast()
	for tick in 65:
		run.advance(Pilgrim.STEP)
	check.call(run.game.enemies[0].kind == "mage" and run.ground().is_empty() and prizes.is_empty(),
		"Vor dem letzten Treffer gibt es weder Buch noch Raumprämie")
	run.skills.learn("ring")
	run.skills.mana = 20
	run.game.warden_pos = run.game.hero_pos
	run.game.warden.hp = 1
	check.call(run.cast_spell("ring").is_empty() and run.skills.mana == 0, "Ring verbraucht das letzte Mana")
	for tick in 240:
		run.advance(Pilgrim.STEP)
	check.call(not run.guarded() and prizes == [[8, 100]] and run.skills.mana == 15
		and run.ground().size() == 1 and run.ground().keys()[0].id == "book_fireball",
		"Auch anhaltendes Feuer gewährt genau einmal Buch, Mana, Gold und Erfahrung")
	for i in 24:
		run.inventory.pickup(Loot.make("tonic"))
	run.collect(run.ground().keys()[0])
	for tick in 180:
		run.advance(Pilgrim.STEP)
	check.call("fireball" in run.skills.spells and run.ground().is_empty()
		and run.inventory.free_cells() == 0, "Lesen mit vollem Rucksack")
	check.call(Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.ENTRY)
		and Pilgrim.visit(run, run.HOME), "Reguläre Rückreise nach dem Lesen")
	trip.return_home()
	check.call(trip.skills.mana == 100 and trip.choose_calling("ranger")
		and "fireball" in trip.skills.spells, "Heimkehr füllt Mana, Klassenwechsel erhält Zauber")


func _frost(check: Callable) -> void:
	var skills := Skills.new()
	skills.learn("frost")
	var game := _pair()
	game.hero_pos = Vector2(0, 1)
	var magic := Magic.new(13)
	var repeat := Magic.new(13)
	check.call(magic.cast("frost", game, skills).is_empty() and skills.mana == 76, "Frostschuss kostet 24 Mana")
	repeat.cast("frost", game, skills.copy())
	var paths := magic.active[0].paths
	check.call(paths.size() == 14 and repeat.active[0].paths == paths, "Gleicher Seed erzeugt dieselben 14 Eisblitze")
	var quadrants := {}
	var clear := true
	for path in paths:
		var ray := path[1] - path[0]
		quadrants[ray.sign()] = true
		for i in range(1, path.size()):
			clear = clear and game.room.clear(path[i - 1], path[i])
	check.call(clear and quadrants.size() == 4, "Blitze laufen in alle Richtungen und enden vor Wänden")
	game.warden.begin_attack()
	magic.advance(1.5, game)
	check.call(game.warden.phase == Encounter.Fighter.Phase.RECOVERY, "Frost unterbricht einen laufenden Angriff")
	check.call(game.warden.hp == 103 and magic.active.is_empty(), "Auch überlappende Blitze treffen nur einmal")
	magic.cast("frost", game, skills)
	check.call(magic.active[0].paths != paths, "Der nächste Schuss hat andere Bahnen")


func _portal(check: Callable) -> void:
	var trip := Journey.new(42)
	check.call(not trip.portal().is_empty() and trip.skills.mana == 100, "Kein Tor ohne Abstieg")
	trip.explore("fen")
	var run := trip.run
	run.attack()
	var enemy := run.game.warden
	check.call(trip.portal().is_empty() and trip.visiting and trip.skills.mana == 85
		and trip.portal().is_empty() and trip.active_run == run and run.game.warden == enemy,
		"Das Tor unterbricht einen Kampf und kehrt zur selben Wache zurück")
	check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB), "Sicherer Ort auf dem Nebenpfad")
	var anchor := run.game.hero_pos
	var seed_before := trip.seed_value
	trip.skills.mana = 14
	check.call(not trip.portal().is_empty() and trip.skills.mana == 14, "Ein Mana zu wenig fürs Tor")
	trip.skills.mana = 15
	run.travel(Dungeon.EXIT)
	check.call(trip.portal().is_empty() and trip.active_run == null and trip.skills.mana == 0
		and not trip.returned and trip.freed.is_empty(), "Besuch beendet den Nebenpfad nicht")
	check.call(not trip.explore("frost") and not trip.choose_calling("ranger"), "Kein zweiter paralleler Abstieg")
	var data := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(data)))
	check.call(restored and restored.visiting and restored.active_run == null, "Tor bleibt über das Laden offen")
	check.call(restored.portal().is_empty() and restored.active_run.current == Dungeon.HUB
		and restored.run.plan.expedition == "fen" and restored.seed_value == seed_before
		and restored.run.game.hero_pos.is_equal_approx(anchor) and restored.skills.mana == 0,
		"Kostenlos zurück an denselben Ort, auch ohne Mana")
	trip.portal()
	trip.run.advance(0.1)
	check.call(trip.run.current == Dungeon.HUB, "Kein automatischer Raumwechsel nach der Rückkehr")
	for bad in [null, 1, {}, {"x": "falsch", "y": 2}, {"x": 900, "y": -900}]:
		var broken := data.duplicate(true)
		broken.level.portal = bad
		check.call(not Checkpoint.decode(broken), "Ungültiges Tor abgewiesen")


func _save(check: Callable) -> void:
	var trip := Journey.new(14)
	trip.skills.mana = 36
	trip.skills.learn("wall")
	var data := Checkpoint.encode(trip)
	check.call(data.version == Checkpoint.VERSION and Checkpoint.decode(data).skills.spells == ["heal", "portal", "wall"],
		"Gelernte Zauber bleiben im Spielstand")
	for spells in [null, 5, [], ["portal"], ["heal", "portal", "wrong"], ["heal", "portal", 0],
			["heal", "portal", "heal"], ["heal", "portal", "wall", "wall"]]:
		var broken := data.duplicate(true)
		broken.spells = spells
		check.call(not Checkpoint.decode(broken), "Unbekannte, doppelte oder fehlende Zauber verworfen")
	data.version = 9
	data.erase("spells")
	var legacy := Checkpoint.decode(data)
	check.call(legacy.skills.spells == Spells.INITIAL and legacy.skills.mana == 36,
		"Bestehende Reise erhält die Startzauber und behält ihr Mana")
	check.call(not legacy.inventory.pickup(Loot.make("book_frost")) and not Loot.make("book_unknown"),
		"Bücher sind keine Ausrüstung und müssen bekannte Zauber enthalten")


func _anchor(check: Callable) -> void:
	var run := Descent.new(1873)
	run.game = Encounter.new()
	var game := run.game
	var origin := Vector2(-6, 1)
	game.hero_pos = origin
	run.skills.learn("anchor", ["frost"])
	run.skills.mana = 20
	check.call(run.cast_spell("anchor").is_empty() and run.skills.mana == 0
		and run.cast_spell("anchor").is_empty(), "Reifanker und Rückkehr vor dem ersten Angriff")
	game.alert = true
	run.skills.mana = 19
	check.call(not run.cast_spell("anchor").is_empty() and run.skills.mana == 19,
		"Zu wenig Mana für den ersten Einsatz")
	run.skills.mana = 20
	check.call(run.cast_spell("anchor").is_empty() and run.skills.mana == 0,
		"Reifanker kostet beim Setzen 20 Mana")
	game.hero_pos = Vector2(1.01, 1)
	run.attack()
	game.hold(Vector2.RIGHT)
	check.call(not run.cast_spell("anchor").is_empty() and game.attacking and game.holding,
		"Bei 7,01 m bleiben Angriff und Reifanker bestehen")
	game.hero_pos = Vector2(1, 1)
	game.warden_pos = Vector2(-3, 1)
	check.call(not run.cast_spell("anchor").is_empty(), "Eine Wache versperrt die Mitte des Rückwegs")
	game.warden_pos = origin
	check.call(not run.cast_spell("anchor").is_empty(), "Kein Landen auf der Wache")
	game.warden_pos = Vector2(2, 1)
	game.hero.begin_attack()
	game.hero.take_damage(8)
	run.skills.cooldown = 1.0
	run.inventory.gold += 12
	var gold := run.inventory.gold
	check.call(run.cast_spell("anchor").is_empty() and game.hero_pos == origin
		and run.skills.mana == 0 and not game.attacking and not game.holding
		and game.hero.phase == game.hero.Phase.IDLE, "Bei genau 7 m kostenlos zurück, Angriff endet")
	check.call(game.hero.hp == 92 and run.inventory.gold == gold and run.skills.cooldown == 1.0,
		"Reifanker erhält Schaden, Beute und Wartezeit")
	check.call(not run.cast_spell("anchor").is_empty(), "Nur eine kostenlose Rückkehr")
	game.hero_pos = Vector2(-3, -1)
	game.warden_pos = Vector2(6, 1)
	run.skills.mana = 20
	check.call(run.cast_spell("anchor").is_empty(), "Ein neuer Anker vor dem Pfeiler")
	game.hero_pos = Vector2(1, -1)
	check.call(not run.cast_spell("anchor").is_empty() and game.hero_pos == Vector2(1, -1),
		"Keine Rückkehr durch den Pfeiler oder um die Ecke")


func _both_lessons(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.returned = true
	trip.freed.assign(["frost", "fen"])
	trip.study("anchor")
	trip.study("lure")
	trip.assign_spell(0, "lure")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	trip.depart()
	var run := trip.run
	run.game = _pair()
	run.game.alert = true
	var origin := run.game.hero_pos
	check.call(run.cast_spell(run.inventory.action_at(7)).is_empty()
		and run.cast_spell(run.inventory.action_at(0)).is_empty() and run.skills.mana == 64,
		"Beide Unterrichtszauber wirken auf derselben Stelle")
	run.game.hero_pos += Vector2.DOWN
	check.call(run.cast_spell("anchor").is_empty() and run.game.hero_pos == origin
		and run.game.enemies[0].echo == origin and run.magic.active.size() == 1,
		"Rückkehr lässt Echo und Verfolger bestehen")
	run.game.hero.take_damage(999)
	run.advance(Pilgrim.STEP)
	check.call(not run.game.enemies[0].echo.is_finite() and run.magic.active.is_empty(),
		"Niederlage löst das verbliebene Echo auf")


func _anchor_lifetime(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	run.skills.learn("anchor", ["frost"])
	var game := run.game
	game.alert = true
	run.cast_spell("anchor")
	for i in 179:
		run.magic.advance(Pilgrim.STEP, game)
	check.call(is_equal_approx(run.magic.anchor_remaining(), Pilgrim.STEP), "Ein Takt bis zum Ablauf")
	run.magic.advance(Pilgrim.STEP, game)
	check.call(run.magic.anchor_remaining() == 0.0 and run.magic.active.is_empty(),
		"Nach genau drei Sekunden ist der Reifanker fort")
	Pilgrim.gather_guards(game)
	run.cast_spell("anchor")
	check.call(run.magic.anchor_remaining() == 3.0 and run.skills.mana == 60,
		"Nach Ablauf kostet ein neuer Anker wieder Mana")
	check.call(run.cast().is_empty() and run.magic.anchor_remaining() == 0.0
		and run.cast_spell("anchor").is_empty(), "In der Wellenpause lässt sich ein neuer Anker setzen")
	run.advance(1.0)
	check.call(is_equal_approx(run.magic.anchor_remaining(), 2.0) and run.game.warden.hp > 0,
		"Ein in der Pause gesetzter Anker behält seine Restzeit beim Eintreffen der nächsten Gruppe")


func _anchor_interactions(check: Callable) -> void:
	var run := Descent.new(1873)
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	run.skills.learn("anchor", ["frost"])
	var game := run.game
	game.alert = true
	game.hero_pos = Vector2(-2.25, 0)
	game.warden_pos = Vector2(6, 0)
	run.channel.ready = true
	run.cast_spell("anchor")
	game.hero_pos = Vector2(0, 0)
	check.call(run.pull_lever() and run.cast_spell("anchor").is_empty() and game.route.is_empty(),
		"Rückkehr bricht den Gang zum Hebel ab")
	run.advance(Pilgrim.STEP)
	check.call(run.channel.ready and not run.channel.warning, "Kein automatischer Guss am Landepunkt")
	var item := Loot.make("tonic")
	run.ground()[item] = Vector2(1, 0)
	run.cast_spell("anchor")
	run.collect(item)
	check.call(not game.route.is_empty() and run.cast_spell("anchor").is_empty(),
		"Rückkehr ist auch ohne Abstand erlaubt")
	run.advance(Pilgrim.STEP)
	check.call(run.ground().has(item) and game.route.is_empty(), "Der vorgemerkte Fund bleibt liegen")


func _steam(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.skills.learn("fireball")
	trip.skills.learn("frost")
	check.call(trip.choose_frost("steam"), "Beide Bücher schalten Dampfschlag frei")
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["vampire", "hound"], Vector2(4, 2))
	game.enemies[0].pos = Vector2(-3, 2)
	game.enemies[1].pos = Vector2(-3, 6)
	var magic := Magic.new(13)
	magic.cast("frost", game, trip.skills)
	magic.advance(0.25, game)
	var hound := game.enemies[1]
	var before := hound.fighter.hp
	hound.pos = Vector2(-3, 4)
	magic.cast("fireball", game, trip.skills)
	magic.advance(0.1, game)
	check.call(hound.pos == Vector2(-3, 6) and hound.fighter.hp == before and trip.skills.mana == 64,
		"Dampfschlag stößt einen Hetzer ohne weiteren Schaden zwei Meter zurück")
	magic.advance(0.1, game)
	check.call(hound.pos == Vector2(-3, 6), "Der Druckring stößt nur einmal")


func _marks(check: Callable) -> void:
	var game := _pair()
	var magic := Magic.new(13)
	var skills := Skills.new()
	skills.learn("frost")
	game.hero_pos = Vector2(0, 1)
	game.enemies[1].pos = game.hero_pos
	magic.cast("frost", game, skills)
	magic.advance(1.5, game)
	check.call(magic.frost.targets.is_empty(), "Die Grundform erzeugt keine Marken")
	skills.frost_form = "steel"
	magic.cast("frost", game, skills)
	magic.advance(0.05, game)
	check.call(magic.frost.targets == [0, 1] and game.enemies[1].fighter.hp == 71,
		"Zwei Ziele im ersten Schritt mit je einer Marke trotz überlappender Strahlen")
	skills.mana = 99
	magic.frost.advance(0.0, 0)
	check.call(skills.mana == 100 and magic.frost.targets.is_empty(),
		"Auch an der Managrenze verbraucht eine Einlösung alle Marken")
	magic.advance(1.4, game)
	game.enemies[1].pos = Vector2(6, 1)
	magic.cast("frost", game, skills)
	magic.advance(0.05, game)
	check.call(magic.frost.targets == [0], "Nur das nahe Ziel ist bereits markiert")
	magic.frost.advance(0.0, 0)
	game.enemies[1].pos = game.hero_pos
	magic.advance(1.35, game)
	check.call(game.enemies[1].fighter.hp == 39 and magic.frost.targets.is_empty(),
		"Spätere Strahlen treffen weiter, erzeugen nach der Einlösung aber keine Marke")
	game.enemies[0].fighter.hp = 135
	game.enemies[1].fighter.hp = 135
	game.enemies[1].pos = Vector2(6, 1)
	magic.cast("frost", game, skills)
	magic.advance(0.05, game)
	game.enemies[1].pos = game.hero_pos
	magic.advance(1.99, game)
	check.call(magic.frost.targets == [0, 1], "Marken reichen über das Ende der sichtbaren Strahlen hinaus")
	magic.advance(0.01, game)
	check.call(magic.frost.targets.is_empty(), "Beide Marken enden genau zwei Sekunden nach dem ersten Treffer")
	magic.cast("frost", game, skills)
	magic.advance(1.5, game)
	check.call(not magic.frost.targets.is_empty() and magic.cast("frost", game, skills).is_empty()
		and magic.frost.targets.is_empty(), "Neuer Frostschuss verwirft die vorigen Marken sofort")
	game.enemies[0].fighter.hp = 1
	magic.advance(0.05, game)
	check.call(magic.frost.targets == [1], "Nur überlebende Getroffene werden markiert")


func _pressure(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 1)
	var skills := Skills.new()
	skills.learn("frost")
	skills.learn("fireball")
	skills.frost_form = "steam"
	var magic := Magic.new(13)
	for entry in [["hound", 1.85, 0.0], ["gnome", 1.86, 2.0], ["hound", 4.0, 2.0],
			["hound", 4.01, 0.0], ["boss", 2.0, 0.0], ["owl", 2.0, 0.0], ["troll", 2.0, 0.0]]:
		game.setup(["vampire", entry[0]], Vector2(5, 1))
		game.warden_pos = Vector2(0, 1)
		var foe := game.enemies[1]
		var start := Vector2(entry[1], 1)
		foe.pos = start
		magic.frost.begin(skills)
		magic.frost.hit(0, 0, true)
		magic.frost.impact(0, game, game.warden_pos, Magic.BLAST)
		check.call(is_equal_approx(foe.pos.distance_to(start), entry[2]), "Stoßweite für %s bei %s m" % [entry[0], entry[1]])
	game.setup(["vampire", "hound"], Vector2(5, 1))
	var hound := game.enemies[1]
	hound.pos = Vector2(0, 3)
	hound.begin_attack(game.hero_pos, game.hero_pos, game.room)
	var warning := hound.center
	magic.frost.begin(skills)
	magic.frost.hit(0, 0, true)
	magic.frost.impact(0, game, Vector2(0, 1), Magic.BLAST)
	check.call(hound.pos == Vector2(0, 3) and hound.center == warning
		and hound.fighter.phase == Encounter.Fighter.Phase.WINDUP, "Kein Verschieben eines angekündigten Angriffs")
	hound.fighter.cancel_attack()
	hound.pos = Vector2(4.5, -2)
	magic.frost.begin(skills)
	magic.frost.hit(0, 0, true)
	magic.frost.impact(0, game, Vector2(2.5, -2), Magic.BLAST)
	check.call(hound.pos == Vector2(4.5, -2), "Deckung stoppt den Druckring")
	hound.pos = Vector2(2.5, -2)
	magic.frost.begin(skills)
	magic.frost.hit(0, 0, true)
	magic.frost.impact(0, game, Vector2(0.5, -2), Magic.BLAST)
	check.call(hound.pos.x < 3.2 and game.room.walkable(hound.pos), "Der Rückstoß geht nicht durch die Wand")
	var trip := Journey.new(1873)
	trip.explore("frost")
	game = trip.run.game
	game.setup(["vampire", "hound"], Vector2(6, -2))
	hound = game.enemies[1]
	hound.pos = Vector2(-1, 1)
	magic.frost.begin(skills)
	magic.frost.hit(0, 0, true)
	magic.frost.impact(0, game, Vector2(-1, 3.2), Magic.BLAST)
	check.call(hound.pos.y > 0 and hound.pos.y < 1 and game.room.walkable(hound.pos),
		"Die Spalte im Frostchor begrenzt den Stoß auf begehbaren Boden")


func _intercepted(check: Callable) -> void:
	var game := _pair()
	var magic := Magic.new(13)
	var skills := Skills.new()
	skills.learn("fireball")
	skills.learn("frost")
	skills.frost_form = "steam"
	game.attack(1)
	magic.frost.begin(skills)
	magic.frost.hit(1, 0, true)
	magic.cast("fireball", game, skills)
	magic.advance(0.5, game)
	check.call(magic.hits == [0, 1] and not magic.active[0].steam and magic.frost.targets == [1],
		"Der abgefangene Feuerball verbraucht keine Marke durch Explosionsschaden")
	magic.advance(0.4, game)
	magic.frost.hit(0, 0.9, true)
	magic.cast("fireball", game, skills)
	magic.advance(0.5, game)
	check.call(magic.active[0].steam and magic.frost.targets.is_empty(),
		"Ein markierter Abfänger löst als tatsächliches Aufprallziel den Druckring aus")


func _mark_limits(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var game := run.game
	var skills := run.skills
	skills.learn("frost")
	skills.learn("ring")
	skills.frost_form = "steel"
	game.setup(["troll"], Vector2(6, 1))
	game.warden_pos = game.hero_pos + Vector2.UP
	run.cast_spell("frost")
	run.advance(0.25)
	run.cast_spell("ring")
	game.wrath.charge = game.wrath.REQUIRED
	game.ring()
	run.advance(0.1)
	check.call(game.wrath.hits == [0] and run.magic.hits == [0] and skills.mana == 56
		and run.magic.frost.targets == [0], "Weder Glockenklang noch Brandschaden lösen Kalten Stahl aus")
	game.warden.hp = 1
	run.cast()
	check.call(run.magic.frost.targets.is_empty(), "Wellenende entfernt alle Marken sofort")
	run.advance(1.0)
	game.warden_pos = game.hero_pos + Vector2.UP
	run.cast_spell("frost")
	run.advance(0.2)
	check.call(run.magic.frost.targets == [0], "Eine neue Welle lässt sich wieder markieren")
	game.hero.hp = 1
	game.warden.phase = Encounter.Fighter.Phase.IDLE
	game.enemies[0].begin_attack(game.hero_pos, game.hero_pos, game.room)
	run.advance(game.warden.windup)
	check.call(run.finished() and run.magic.frost.targets.is_empty(), "Bei Niederlage verfallen die Marken")


func _chain(check: Callable) -> void:
	var run := Descent.new(1873)
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	var game := run.game
	var fire := game.powder
	check.call(fire != null, "Die Gießerei hat eine Pulverstrecke")
	if not fire:
		return
	game.hero_pos = fire.POINTS[0] + Vector2.LEFT * 2
	game.warden_pos = fire.POINTS[4] + Vector2.LEFT * 2
	var hp := game.warden.hp
	var detonations: Array[float] = []
	var timing := func(_point): detonations.append(fire.elapsed)
	fire.exploded.connect(timing)
	fire.light(0)
	fire.light(0)
	fire.advance(0.999, game)
	check.call(game.hero.hp == 100, "Das Fass warnt eine volle Sekunde")
	fire.advance(0.001, game)
	check.call(game.hero.hp == 92 and fire.burning(1), "Am Rand einmal Eigenschaden und brennendes Öl")
	fire.light(1)
	fire.advance(7.0, game)
	fire.exploded.disconnect(timing)
	check.call(detonations == [1.0, 3.5], "Eine Explosion je Fass im richtigen Moment, keine bei Öltakten")
	check.call(game.warden.hp == hp - 24 and fire.spent(4) and not fire.burning(1),
		"Ein langer Schritt führt die Kette bis zum zweiten Fass")
	fire.light(0)
	fire.advance(9, game)
	check.call(game.hero.hp == 92 and game.warden.hp == hp - 24, "Kein zweiter Durchlauf")
	run.restore(Dungeon.ENTRY, [], true, 100)
	game = run.game
	game.hero.pace = 0.9
	game.hero_pos = game.powder.POINTS[0]
	game.warden_pos = Vector2(8, -6)
	game.powder.light(0)
	run.move_to(game.hero_pos + Vector2.LEFT * 3)
	for tick in 60:
		run.advance(1.0 / 60)
	check.call(game.hero.hp == 100 and game.powder.spent(0),
		"Die Eisenwacht kann einer frischen Warnung zu Fuß entkommen")
	var blocked := Encounter.new(Encounter.Room.new(1, [], 1))
	var split := Encounter.Powder.new()
	split.light(0)
	split.advance(10, blocked)
	check.call(split.spent(0) and not split.spent(4), "Ein Fels unterbricht die Ölspur")
	for id in ["ring", "wall", "fireball"]:
		run.restore(Dungeon.ENTRY, [], true, 100)
		game = run.game
		fire = game.powder
		game.hero_pos = fire.POINTS[2] + Vector2.LEFT
		game.warden_pos = fire.POINTS[2]
		run.skills.learn(id)
		run.cast_spell(id)
		run.magic.advance(0.3, game)
		check.call(fire.burning(2), id + " zündet Öl")
		if id == "ring":
			game.hero_pos = fire.POINTS[2]
			hp = game.warden.hp
			fire.advance(3.0, game)
			check.call(game.hero.hp == 88 and game.warden.hp == maxi(0, hp - 24),
				"Sechs Öl-Treffer, kein Schaden durch benachbarte Segmente")
