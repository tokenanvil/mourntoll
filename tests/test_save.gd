extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const SaveStore = preload("res://game/save_store.gd")
const Journey = preload("res://game/journey.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Mill = Dungeon.Mill
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.spoke = true
	trip.inventory.gold = 81
	var sword := Loot.make("bronze", "sharp", 3)
	trip.inventory.pickup(sword)
	trip.inventory.equip(sword)
	var cap := Loot.make("cap", "lined", 6)
	trip.inventory.pickup(cap)
	trip.inventory.equip(cap)
	var potion := Loot.make("tonic")
	trip.inventory.pickup(potion)
	trip.inventory.move_item(potion, Vector2i(3, 1))
	var data := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(data)
	check.call(restored.run == null and restored.seed_value == 42 and restored.spoke
		and restored.inventory.damage() == 23 and restored.inventory.gold == 81,
		"Dorf mit Gespräch, seltenem Schwert und Geld wiederhergestellt")
	check.call(restored.inventory.bag.values() == [Vector2i(3, 1)]
		and restored.inventory.bag.keys()[0].id == "tonic", "Gegenstand und Rasterposition bleiben erhalten")
	_bad_records(data, check)
	_arena_save(check)
	_auto_pickup(check)
	_powder(check)
	_second_skill(check)
	_named_weapon(check)
	_contract(check)
	_grips(check)
	_spell_bar(check)
	_lesson("lure", "fen", check)
	_lesson("anchor", "frost", check)
	_frost_form(check)
	_files(data, check)
	_old_levels(data, check)
	_old_generator(check)
	_routes(check)
	_corners(check)
	_tomb(check)
	_keepsakes(check)
	_old_junction(check)
	_side_paths(check)
	for bank: String in Mill.BANKS:
		_mill(bank, check)
	_bad_levels(check)
	_finale(check)
	_inscriptions(check)
	_journey(trip, check)


func _contract(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.completed = true
	trip.returned = true
	var old := Checkpoint.encode(trip)
	old.version = 15
	old.spell_bar = old.quick_bar.slice(6)
	old.erase("secondary")
	old.erase("specialization")
	old.erase("inscriptions")
	trip = Checkpoint.decode(old)
	check.call(trip and trip.accept("defend", true), "Abgeschlossenes Altprofil kann das Risiko wählen")
	var data := Checkpoint.encode(trip)
	var saved := Checkpoint.decode(data)
	check.call(saved and saved.run.contract.id == "defend" and saved.run.contract.risk
		and not saved.run.contract.done, "Wahl und Risiko gespeichert")
	for pair in [["id", "other"], ["id", "recover"], ["done", true], ["done", 0], ["risk", "yes"]]:
		var broken := data.duplicate(true)
		broken.level.contract[pair[0]] = pair[1]
		check.call(not Checkpoint.decode(broken), "Fehlerhafter Auftrag abgewiesen · " + pair[0])
	for pair in [["pending", "recover"], ["pending", 1], ["completed", false], ["version", 19]]:
		var broken := data.duplicate(true)
		broken[pair[0]] = pair[1]
		check.call(not Checkpoint.decode(broken), "Widersprüchliche Auszahlung abgewiesen · " + pair[0])
	var broken := data.duplicate(true)
	broken.level.generator = 9
	check.call(not Checkpoint.decode(broken), "Ein alter Abstieg erhält keinen Auftrag")
	broken.level.generator = data.level.generator
	broken.level.contract = {"id": "recover", "risk": false, "done": true}
	check.call(not Checkpoint.decode(broken), "Keine geborgene Form vor dem Kammerbesuch")
	broken.level.contract = null
	check.call(not Checkpoint.decode(broken), "Fehlende Auftragsdaten abgewiesen")
	broken.level = null
	broken.pending = "defend"
	for pair in [["pending", "wrong"], ["version", 19], ["returned", false], ["completed", false]]:
		var invalid := broken.duplicate(true)
		invalid[pair[0]] = pair[1]
		check.call(not Checkpoint.decode(invalid), "Ungültiger Fund an der Treppe · " + pair[0])


func _named_weapon(check: Callable) -> void:
	var trip := Journey.new(42)
	var item := Loot.make("dirk", "echo")
	if not item:
		check.call(false, "Einzelstück wird erzeugt")
		return
	trip.inventory.pickup(item)
	trip.inventory.equip(item)
	trip.depart()
	var data := Checkpoint.encode(trip)
	var loaded := Checkpoint.decode(data)
	check.call(loaded and loaded.inventory.equipped.weapon.title == "Stollenecho"
		and loaded.inventory.equipped.weapon.damage == 3, "Einzelstück mit Grundschaden geladen")
	for pair in [["id", "maul"], ["affix", "bloodcast"], ["bonus", 1], ["grip", "short"]]:
		var broken := data.duplicate(true)
		broken.items[0][pair[0]] = pair[1]
		check.call(not Checkpoint.decode(broken), "Falsches Einzelstück abgewiesen · " + pair[0])
	data.version = 16
	data.spell_bar = data.quick_bar.slice(6)
	data.level.generator = 7
	check.call(not Checkpoint.decode(data), "Alte Version kennt keine Einzelstücke")


func _routes(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.depart()
	var data := Checkpoint.encode(trip)
	check.call(data.version >= 18 and data.level.generator >= 9, "Eigene Version für Wege und neue Raum-IDs")
	for place in ["secret", "arch"]:
		var invalid := data.duplicate(true)
		invalid.level.floors[0].visited.append(place)
		check.call(not Checkpoint.decode(invalid), "Keine fremde Wegvariante in der Vorkrypta · " + place)
	for depth in [1, 2]:
		trip = Journey.new(13)
		trip.depart()
		for i in depth:
			trip.run.floors[i].visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
		trip.run.depth = depth
		trip.run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
		var run := trip.run
		var before := Checkpoint.encode(trip)
		check.call(run.has_seam and not run.travel(Dungeon.SECRET) and run.travel(run.SEAM)
			and run.move_to(run.game.hero_pos) and run.has_seam, "Ein abgebrochener Klick öffnet keine Kammer")
		for fault in ["version", "via", "secret", "ground"]:
			var broken := before.duplicate(true)
			var floor_data: Dictionary = broken.level.floors[depth]
			match fault:
				"version": broken.version = 17
				"via": broken.level.via = "entry"
				"secret": floor_data.visited = ["entry", "junction", "secret", "tomb"]
				"ground": floor_data.ground[0].place = "secret"
			check.call(not Checkpoint.decode(broken), "Fremde Raumdaten abweisen · " + fault)
		check.call(Pilgrim.visit(run, run.SEAM) and run.current == Dungeon.SECRET and run.ground().size() == 1,
			"Der Lichtspalt öffnet die Kammer mit genau einem Fund")
		var opened := Checkpoint.encode(trip)
		trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(opened)))
		run = trip.run
		check.call(run.ground().size() == 1 and run.plan.passages.revealed and Checkpoint.encode(trip) == opened,
			"Die offene Kammer und der Fund bleiben nach dem Laden erhalten")
		run.collect(run.ground().keys()[0])
		_wait(trip)
		trip = Checkpoint.decode(Checkpoint.encode(trip))
		run = trip.run
		check.call(Pilgrim.visit(run, Dungeon.CACHE) and not run.has_seam and Pilgrim.visit(run, Dungeon.SECRET)
			and run.ground().is_empty() and Pilgrim.visit(run, Dungeon.CACHE), "Kein zweiter Fund nach der Rückkehr")
		for step in 4:
			if run.current == Dungeon.EXIT:
				break
			check.call(Pilgrim.visit(run, run.forward()), "Die Glocke führt vom Umweg zum Tor")
		var gate := Checkpoint.encode(trip)
		var loaded := Checkpoint.decode(gate)
		check.call(gate.level.via == "arch" and loaded.run.guarded() and loaded.run.game.hero_pos == run.game.hero_pos
			and loaded.run._waves == run._waves, "Nach dem Neustart kommt die Wache weiterhin von der Seite")


func _corners(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart(Dungeon.LARGE_ROOMS)
	var data := Checkpoint.encode(trip)
	check.call(data.version >= 21 and data.level.floors[0].get("corners") == {},
		"Ein neuer Abstieg beginnt ohne erkundete Ecken")
	data.level.guarded = false
	data.level.depth = 1
	data.level.floors[0].visited = ["entry", "junction", "shaft"]
	data.level.floors[1].visited = ["entry"]
	data.level.floors[0].corners = {"entry": 1, "shaft": 15}
	data.level.floors[1].corners = {"entry": 10}
	var path := "user://corners-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := SaveStore.new(path)
	check.call(store.write(data), "Erkundete Ecken speichern")
	var restored := store.read()
	check.call(restored and restored.run.floors[1].corners.get(Dungeon.ENTRY) == 10
		and Checkpoint.encode(restored) == data,
		"Die Ecken gleichnamiger Räume bleiben auf jeder Ebene getrennt erhalten")
	var legacy := data.duplicate(true)
	for state in legacy.level.floors:
		state.erase("corners")
	check.call(not store.write(legacy) and Checkpoint.encode(store.read()) == data,
		"Fehlende Eckendaten im aktuellen Format ersetzen den gültigen Spielstand nicht")
	DirAccess.remove_absolute(path)
	legacy.version = 20
	legacy.spell_bar = legacy.quick_bar.slice(6)
	restored = Checkpoint.decode(legacy)
	check.call(restored and Checkpoint.encode(restored).level.floors.all(
		func(state): return state.get("corners") == {}), "Version 20 beginnt ohne erkundete Ecken")
	for invalid in [null, [], 1, {0: 1}, {"unknown": 1}, {"shaft": 1}, {"entry": 0},
			{"entry": 16}, {"entry": -1}, {"entry": 1.5}, {"entry": true}, {"entry": "1"}]:
		var broken := data.duplicate(true)
		broken.level.floors[1].corners = invalid
		check.call(not Checkpoint.decode(broken),
			"Ungültige Ecken oder unbesuchter Raum abgewiesen · " + str(invalid))


func _inscriptions(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.depart()
	var data := Checkpoint.encode(trip)
	check.call(data.has("inscriptions"), "Neue Profile führen ein Verzeichnis der Vermissten")
	if not data.has("inscriptions"):
		return
	data.inscriptions = ["candle"]
	check.call(not Checkpoint.decode(data), "Vor dem ersten Sieg ist der erste Fund unerreichbar")
	data.level.guarded = false
	trip = Checkpoint.decode(data)
	check.call(trip and Checkpoint.encode(trip).inscriptions == ["candle"], "Gefundene Spur bleibt erhalten")
	for invalid in [null, {}, 1, [1], ["unknown"], ["candle", "candle"], ["chain"]]:
		data.inscriptions = invalid
		check.call(not Checkpoint.decode(data), "Nur gültige, erreichbare, eindeutige Spuren zulassen")
	data.erase("inscriptions")
	check.call(not Checkpoint.decode(data), "Fehlendes Verzeichnis in neuen Profilen erkennen")
	data.version = 15
	data.spell_bar = data.quick_bar.slice(6)
	data.level.generator = 6
	trip = Checkpoint.decode(data)
	check.call(trip and Checkpoint.encode(trip).inscriptions.is_empty(), "Alte Profile beginnen ohne Spuren")
	data.version = 18
	data.spell_bar = data.quick_bar.slice(6)
	data.level.generator = 9
	trip = Checkpoint.decode(data)
	check.call(trip and trip.run.plan.version == 9 and trip.run.inscription().is_empty(),
		"Die bisherigen Wegenetze bleiben ohne Platten und neue Arena spielbar")
	data.level.generator = Dungeon.FINAL_ARENA
	check.call(not Checkpoint.decode(data), "Alte Speicherformate können die neue Arena nicht vorwegnehmen")
	data.version = Checkpoint.VERSION
	data.inscriptions = Descent.INSCRIPTIONS.duplicate()
	data.level.depth = 2
	data.level.room = "chamber"
	data.level.guarded = true
	for floor in data.level.floors:
		floor.visited = ["entry", "junction", "shaft"]
	data.level.floors[2].visited.append("chamber")
	trip = Checkpoint.decode(data)
	check.call(trip and trip.run.game.toll and not trip.run.game.toll.second
		and trip.run.inscriptions == Descent.INSCRIPTIONS, "Alle Spuren an der intakten Kammer wiederherstellen")
	var before := trip.inventory.gold
	check.call(Pilgrim.fight(trip.run), "Sieg nach erneutem Laden möglich")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip and trip.completed and not trip.run.guarded() and not trip.run.game.toll
		and trip.inventory.gold == before + 32, "Nach dem Sieg bleiben Welle und zweite Prämie aus")


func _lesson(id: String, region: String, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	check.call(not trip.study(id) and not trip.skills.learn(id), "Kein Unterricht ohne Hüter und kein Lehrbuch")
	trip.freed.append(region)
	var old := Checkpoint.encode(trip)
	old.version = 10
	old.erase("spell_bar")
	trip = Checkpoint.decode(old)
	trip.depart()
	check.call(not trip.study(id) and trip.portal().is_empty() and not trip.study(id),
		"Weder unterwegs noch beim Torbesuch lernen")
	trip = Checkpoint.decode(old)
	var gold := trip.inventory.gold
	check.call(trip.study(id) and not trip.study(id) and trip.inventory.gold == gold
		and trip.inventory.action_at(7) == id, "Altprofil erhält einmal kostenlosen Unterricht und einen freien Platz")
	trip.depart()
	var data := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(data)
	check.call(restored and restored.inventory.action_at(7) == id, "Unterricht beim Laden im Gewölbe bewahren")
	var forged := data.duplicate(true)
	forged.freed.clear()
	check.call(not Checkpoint.decode(forged), "Unterricht setzt den passenden Hüter voraus")
	data.level.floors[0].ground.append({"id": "book_" + id, "affix": "", "bonus": 0, "place": "entry", "x": 0, "y": 0})
	check.call(not Loot.make("book_" + id) and not Checkpoint.decode(data), "Kein Buchfund für Unterricht")


func _spell_bar(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.skills.learn("wall")
	trip.skills.learn("ring")
	var old := Checkpoint.encode(trip)
	old.version = 10
	old.erase("spell_bar")
	var migrated := Checkpoint.decode(old)
	check.call(migrated and migrated.inventory.actions.slice(6) == ["", "ring", "wall", ""],
		"Version 10 behält die bisherigen Tasten unabhängig von der Lesereihenfolge")
	trip.assign_spell(0, "wall")
	var data := Checkpoint.encode(trip)
	var path := "user://spell-bar-%d.json" % Time.get_ticks_usec()
	var store := SaveStore.new(path)
	check.call(store.write(data), "Zauberbelegung speichern")
	var saved := FileAccess.get_file_as_string(path)
	for bar in [null, {}, [], ["ring", "wall", ""], ["wall", "wall", "", ""], ["wall", 9, "", ""],
			["", "unknown", "ring", ""], ["ring", "", "frost", ""], ["wall", "", "", ""], ["heal", "", "wall", ""]]:
		var broken := data.duplicate(true)
		broken.version = 23
		broken.spell_bar = bar
		broken.erase("quick_bar")
		check.call(not Checkpoint.decode(broken) and not store.write(broken)
			and FileAccess.get_file_as_string(path) == saved, "Fehlerhafte Zauberplätze ersetzen keinen Spielstand")
	for change in [null, [], {}, ["tonic"], data.quick_bar + [""]]:
		var broken := data.duplicate(true)
		broken.quick_bar = change
		check.call(not Checkpoint.decode(broken), "Eine Leiste hat genau zehn Plätze")
	for change in [null, 1, false, [], "dirk", "ring", "frost", "missing", "base"]:
		var broken := data.duplicate(true)
		broken.quick_bar = JSON.parse_string(JSON.stringify(data.quick_bar))
		broken.quick_bar[1] = change
		check.call(not store.write(broken) and FileAccess.get_file_as_string(path) == saved,
			"Ungültige, doppelte oder ungelernte Belegung verworfen")
	var prior := data.duplicate(true)
	prior.version = 23
	prior.spell_bar = prior.quick_bar.slice(6)
	prior.erase("quick_bar")
	prior.items = [{"id": "dirk", "place": "bag", "x": 1, "y": 2, "bonus": 0, "affix": "", "quick": 4}]
	var legacy := Checkpoint.decode(prior)
	check.call(legacy and legacy.inventory.shortcuts[4].id == "dirk"
		and legacy.inventory.actions.slice(6) == prior.spell_bar and legacy.inventory.action_key("portal") == 3,
		"Version 23 erhält Waffe und Zauberplätze und legt das Tor auf einen freien Platz")
	prior.spells.append("fireball")
	prior.spells.append("frost")
	prior.spell_bar.assign(["frost", "ring", "fireball", "wall"])
	for key in [2, 3]:
		var row: Dictionary = prior.items[0].duplicate()
		row.x = key
		row.quick = key
		prior.items.append(row)
	legacy = Checkpoint.decode(prior)
	check.call(legacy and not Inventory.KEYS.any(legacy.inventory.empty_key)
		and legacy.inventory.actions.slice(6) == prior.spell_bar
		and legacy.inventory.bag.size() == 3 and legacy.inventory.action_key("portal") == -1
		and legacy.skills.spells == prior.spells and legacy.assign_spell(0, "portal")
		and Checkpoint.decode(Checkpoint.encode(legacy)).inventory.action_at(0) == "portal",
		"Volle alte Leiste behält alle zehn Plätze, das Tor bleibt frei zuweisbar")
	check.call(store.read().inventory.actions.slice(6) == ["", "ring", "", "wall"], "Die gültige Belegung bleibt lesbar")
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _old_levels(data: Dictionary, check: Callable) -> void:
	for version in [1, 2]:
		var old := data.duplicate(true)
		old.version = version
		old.erase("completed")
		old.xp = 200
		old.active = "banish"
		if version == 1:
			old.erase("active")
			old.erase("spoke")
		old.level = {
			"generator": 1, "room": "shaft", "guarded": false, "hp": 62,
			"visited": ["entry", "junction", "tomb", "shaft"],
			"ground": [{"place": "entry", "id": "tonic", "affix": "", "bonus": 0, "x": -4.0, "y": 2.0}],
		}
		var trip := Checkpoint.decode(old)
		check.call(trip != null and trip.run.current == Dungeon.EXIT and not trip.run.guarded()
			and trip.run.game.hero.hp == 62 and trip.inventory.gold == 81 and trip.skills.xp == 200
			and trip.skills.active == ("smash" if version == 1 else "banish") and trip.spoke == (version == 2),
			"Version %d erhält Raum, Lebenspunkte, Gespräch und Fortschritt" % version)
		var saved := Checkpoint.encode(trip)
		check.call(saved.version == Checkpoint.VERSION and not saved.completed
			and saved.level.depth == 0 and saved.level.floors.size() == 3,
			"Version %d wird auf der ersten von drei Ebenen fortgesetzt" % version)
		check.call(saved.level.floors[0].ground == old.level.ground
			and saved.level.floors[1].ground.size() == 1 and saved.level.floors[2].ground.size() == 1,
			"Nur neue Ebenen erhalten neue Funde")
		if version == 2:
			_return_trip(trip, check)


func _tomb(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var data := Checkpoint.encode(trip)
	check.call(data.version == Checkpoint.VERSION and data.level.generator == Dungeon.VERSION and data.level.has("tomb")
		and data.get("keepsakes") == [], "Neue Hauptabstiege speichern Aufgabe und Andenken")
	if not data.level.has("tomb"):
		return
	var legacy := data.duplicate(true)
	legacy.version = 12
	legacy.spell_bar = legacy.quick_bar.slice(6)
	legacy.level.generator = 5
	legacy.level.erase("tomb")
	legacy.erase("keepsakes")
	var old := Checkpoint.decode(legacy)
	check.call(old and old.run.plan.story == null and not Checkpoint.encode(old).level.has("tomb"),
		"Laufender Generator 5 behält die bisherige Grabkammer")
	legacy.level.tomb = data.level.tomb
	check.call(not Checkpoint.decode(legacy), "Frühere Grundrisse enthalten keine Aufgabe")
	legacy.level.generator = 6
	check.call(not Checkpoint.decode(legacy), "Frühere Spielstände kennen Generator 6 noch nicht")
	var missing := data.duplicate(true)
	missing.level.erase("tomb")
	check.call(not Checkpoint.decode(missing), "Fehlende Aufgabe auf einem neuen Grundriss abweisen")
	for record in [null, [], {}, {"id":"rill", "progress":0, "solved":false},
			{"id":"niche", "progress":1, "solved":false}, {"id":"niche", "progress":0, "solved":true}]:
		var broken := data.duplicate(true)
		broken.level.tomb = record
		check.call(not Checkpoint.decode(broken), "Falsche Variante, Fortschritt ohne Besuch und falsche Lösung abweisen")
	for prizes in [null, {}, [1], ["unknown"], ["rill", "rill"], ["niche"]]:
		var broken := data.duplicate(true)
		broken.returned = not (prizes is Array and prizes == ["niche"])
		broken.keepsakes = prizes
		check.call(not Checkpoint.decode(broken), "Keine fremden, doppelten oder verfrühten Andenken")
	trip.run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	data = Checkpoint.encode(trip)
	for progress in [-1, 0.5, 4, "1", false, 3]:
		var broken := data.duplicate(true)
		broken.level.tomb.progress = progress
		check.call(not Checkpoint.decode(broken), "Unmögliche Spiegelstellung verwerfen")
	data.level.tomb.progress = 1
	trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(data)))
	check.call(trip and Checkpoint.encode(trip) == data, "Erster Spiegel bleibt beim Laden erhalten")
	var deeper := data.duplicate(true)
	deeper.level.depth = 1
	deeper.level.room = "entry"
	deeper.level.floors[0].visited.append("shaft")
	deeper.level.floors[1].visited = ["entry"]
	var salt := Checkpoint.decode(deeper)
	check.call(salt and salt.run.plan.story == null and Checkpoint.encode(salt).level.tomb == data.level.tomb,
		"Im Salzstollen bleibt der Fortschritt der Vorkrypta gespeichert")
	var water := data.duplicate(true)
	water.seed = 1874
	check.call(not Checkpoint.decode(water), "Die Variante muss zum Seed passen")
	water.level.tomb = {"id": "rill", "progress": 2, "solved": false}
	check.call(not Checkpoint.decode(water), "Die Rinne kennt keinen zweiten Spiegel")
	var path := "user://tomb-%d.json" % Time.get_ticks_usec()
	var store := SaveStore.new(path)
	check.call(store.write(data), "Gültige Spiegelstellung sichern")
	for field in ["solved", "progress", "id"]:
		var broken := data.duplicate(true)
		broken.level.tomb.erase(field)
		check.call(not store.write(broken) and Checkpoint.encode(store.read()) == data,
			"Fehlendes Feld %s ersetzt keinen gültigen Zwischenstand" % field)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _keepsakes(check: Callable) -> void:
	var trip := Journey.new(42)
	for index in 3:
		trip.depart()
		var run := trip.run
		run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
		var story := run.plan.story
		check.call(run.investigate(story.controls()[0]) and run.move_to(Dungeon.CACHE_LOOT),
			"Ein neuer Laufbefehl bricht die Bedienung ab")
		run.advance(5.0)
		check.call(story.progress == 0 and not run.guarded(), "Freier Zugang zur Rüstung")
		for control in story.controls():
			check.call(run.investigate(control), "Erreichbares Bedienelement in der Grabkammer")
			for tick in 240:
				run.advance(Pilgrim.STEP)
		check.call(story.solved() and trip.keepsakes.size() == mini(index, 2),
			"Die Lösung bleibt bis zur Heimkehr in der Kammer")
		check.call(Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.CACHE)
			and run.plan.story.solved() and not run.investigate(story.controls()[0]), "Keine zweite Lösung")
		check.call(trip.portal().is_empty() and trip.return_home().is_empty()
			and trip.keepsakes.size() == mini(index, 2), "Ein Torbesuch bringt kein Andenken")
		trip = Checkpoint.decode(Checkpoint.encode(trip))
		check.call(trip and trip.visiting and trip.portal().is_empty() and trip.run.plan.story.solved(),
			"Die Lösung bleibt auch beim Laden mit offenem Tor bestehen")
		check.call(Pilgrim.visit(trip.run, Dungeon.HUB) and Pilgrim.visit(trip.run, Dungeon.ENTRY)
			and Pilgrim.visit(trip.run, trip.run.HOME), "Regulär aus der Vorkrypta heimkehren")
		trip.return_home()
		trip = Checkpoint.decode(Checkpoint.encode(trip))
		check.call(trip and trip.keepsakes.size() == mini(index + 1, 2) and story.id in trip.keepsakes
			and not trip.completed and trip.freed.is_empty(), "Jedes Andenken bleibt genau einmal neben dem anderen")


func _old_generator(check: Callable) -> void:
	var trip := Journey.new(12)
	trip.depart()
	var data := Checkpoint.encode(trip)
	check.call(data.level.generator == Dungeon.VERSION and Dungeon.VERSION >= 4,
		"Neue Abstiege verwenden die aktuelle Deckung")
	var hall := data.duplicate(true)
	hall.level.floors[0].ground.push_front({
		"place": "entry", "id": "tonic", "affix": "", "bonus": 0, "x": 12.0, "y": 0.0,
	})
	var restored := Checkpoint.decode(hall)
	check.call(restored != null and Checkpoint.encode(restored) == hall,
		"Ein Fund im neuen Seitenschiff bleibt nach dem Laden erhalten")
	hall.level.generator = 3
	hall.level.erase("tomb")
	restored = Checkpoint.decode(hall)
	check.call(restored != null and Checkpoint.encode(restored) == hall
		and restored.run.game.room.hall.wells[0].get_center().is_equal_approx(Vector2(-7.9, -0.75)),
		"Generator 3 behält seine festen Brunnen und Bodenfunde")
	hall.level.generator = 2
	check.call(Checkpoint.decode(hall) == null, "Der Fund liegt außerhalb der alten Raumgrenze")
	hall.level.floors[0].ground[0].x = 6.0
	restored = Checkpoint.decode(hall)
	check.call(restored != null and Checkpoint.encode(restored) == hall
		and not restored.run.game.room.walkable(Vector2(12, 0)),
		"Generator 2 behält Raumgrenzen und Fundorte bis zur Rückkehr ins Dorf")
	data.level.generator = 1
	data.level.erase("tomb")
	data.level.depth = 1
	data.level.floors[0].visited = ["entry", "junction", "shaft"]
	data.level.floors[1].visited = ["entry"]
	# Im alten Salzstollen frei, im neuen liegt hier ein Fels.
	data.level.floors[1].ground.push_front({
		"place": "entry", "id": "tonic", "affix": "", "bonus": 0, "x": -4.0, "y": -2.0,
	})
	var old := Checkpoint.decode(data)
	check.call(old != null and old.run.game.room.walls.size() == 2 and Checkpoint.encode(old) == data,
		"Generator 1 behält Trennwand, Bodenfund und Versionsnummer beim erneuten Speichern")
	data.level.generator = 2
	check.call(Checkpoint.decode(data) == null, "Generator 2 weist den Fund im Fels zurück")


func _old_junction(check: Callable) -> void:
	for version in [3, 4]:
		var trip := Journey.new(1873)
		trip.depart(version)
		trip.run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
		trip.run.ground()[Loot.make("tonic")] = Vector2(18, 0)
		var saved := Checkpoint.encode(trip)
		var restored := Checkpoint.decode(saved)
		check.call(restored and restored.run.game.room.bounds.size == Vector2(40, 32)
			and Checkpoint.encode(restored) == saved, "Alte Wegscheide mit Randfund in Generator %d" % version)
		saved.level.generator = 5
		check.call(not Checkpoint.decode(saved), "Auf der kürzeren Wegscheide liegt der Fund außerhalb")


func _return_trip(trip: Journey, check: Callable) -> void:
	var run := trip.run
	check.call(Pilgrim.visit(run, run.DOWN), "Abstieg aus dem alten Spielstand")
	trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(Checkpoint.encode(trip))))
	run = trip.run
	check.call(run.depth == 1 and run.guarded(), "Die zweite Ebene startet bewacht")
	check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT)
		and Pilgrim.fight(run) and Pilgrim.visit(run, run.DOWN), "Der Abstieg erreicht die dritte Ebene")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	run = trip.run
	check.call(run.depth == 2 and run.guarded() and Pilgrim.fight(run), "Neustart am dritten Eingang")
	run.drop(Loot.make("tonic_large"))
	var before := Checkpoint.encode(trip)
	check.call(Pilgrim.visit(run, run.UP) and Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.ENTRY)
		and Pilgrim.visit(run, run.UP), "Rückweg durch die geräumte zweite Ebene")
	var back := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(back.run.depth == 0 and not back.run.guarded() and back.inventory.gold == before.gold
		and back.skills.xp == before.xp and Checkpoint.encode(back).level.floors == before.level.floors,
		"Rückweg und Laden erhalten alle Funde und Siege ohne weitere Prämie")


func _bad_levels(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart()
	var data := Checkpoint.encode(trip)
	for pair in [["generator", 0], ["generator", 1.5], ["generator", Dungeon.VERSION + 1],
			["depth", -1], ["depth", 0.5], ["depth", 3], ["depth", 1], ["floors", []],
			["floors", [null, null, null]], ["floors", {}], ["room", "junction"]]:
		var broken := data.duplicate(true)
		broken.level[pair[0]] = pair[1]
		check.call(Checkpoint.decode(broken) == null, "Ungültige Ebenendaten für %s" % pair[0])
	for rooms in [["entry", "entry"], ["shaft"], ["entry", "tomb"]]:
		var broken := data.duplicate(true)
		broken.level.guarded = false
		broken.level.floors[0].visited = ["entry", "junction", "shaft"]
		broken.level.floors[1].visited = rooms
		check.call(Checkpoint.decode(broken) == null, "Unmögliche Besuche auf Ebene zwei für %s" % [rooms])
	var skipped := data.duplicate(true)
	skipped.level.room = "shaft"
	skipped.level.floors[0].visited = ["entry", "junction", "shaft"]
	skipped.level.floors[1].visited = ["entry"]
	check.call(Checkpoint.decode(skipped) == null, "Ein bewachter Schacht sperrt tiefere Ebenen")
	var invalid := data.duplicate(true)
	invalid.level.floors[2].ground[0].x = 100
	check.call(Checkpoint.decode(invalid) == null, "Auch entfernte Ebenen prüfen die Fundposition")
	invalid.level.floors[2].ground = []
	for i in 65:
		invalid.level.floors[2].ground.append(data.level.floors[2].ground[0])
	check.call(Checkpoint.decode(invalid) == null, "Zu viele Bodenfunde auf einer Ebene")


func _finale(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart()
	var old := Checkpoint.encode(trip)
	old.version = 3
	old.level.generator = 1
	old.level.erase("tomb")
	old.erase("completed")
	old.level.depth = 2
	old.level.room = "shaft"
	old.level.guarded = false
	for state in old.level.floors:
		state.visited = ["entry", "junction", "shaft"]
	trip = Checkpoint.decode(old)
	var gate := Checkpoint.encode(trip)
	check.call(gate.version == Checkpoint.VERSION and not gate.completed and gate.level == old.level,
		"Version 3 bleibt am geöffneten Glockentor mit allen Funden und offenem Auftrag")
	check.call(Pilgrim.visit(trip.run, Dungeon.CHAMBER), "Der alte Spielstand führt in die Glockenkammer")
	var chamber := Checkpoint.encode(trip)
	_bad_finale(chamber, check)
	trip = Checkpoint.decode(chamber)
	check.call(trip != null and trip.run.guarded() and not trip.run.game.alert,
		"Vor dem letzten Kampf wird die Kammer sicher wiederhergestellt")
	if not trip:
		return
	trip.run.game.warden_pos = trip.run.game.hero_pos + Vector2.UP
	trip.run.game.warden.hp = 1
	check.call(trip.run.cast().is_empty() and not trip.run.guarded(), "Der letzte Schlag befreit die Kammer")
	trip.run.drop(Loot.make("tonic_large"))
	var won := Checkpoint.encode(trip)
	trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(won, "", true, true)))
	check.call(won.completed and won.gold == gate.gold + 32 and not trip.run.guarded() and Checkpoint.encode(trip) == won,
		"Der Sieg mit Bodenfunden und einmaliger Belohnung übersteht das Laden")
	trip.run.auto_supplies = false
	check.call(Pilgrim.visit(trip.run, Dungeon.EXIT), "Nach dem Sieg ist der Weg zum Glockentor frei")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	trip.run.auto_supplies = false
	check.call(Pilgrim.visit(trip.run, Dungeon.CHAMBER) and not trip.run.guarded()
		and trip.inventory.gold == won.gold and trip.run.ground().size() == 1,
		"Wiederbesuch nach dem Laden erhält den Fund und vergibt die Prämie kein zweites Mal")
	check.call(Pilgrim.visit(trip.run, trip.run.HOME), "Nach dem Sieg ist die Rückkehr möglich")
	trip.return_home()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip.run == null and trip.returned and trip.completed,
		"Das Dorf behält den Abschluss")
	trip.depart()
	check.call(Checkpoint.encode(trip).level.generator == Dungeon.VERSION, "Nach der Rückkehr gilt der neue Generator")
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip.run.completed and trip.run.guarded() and trip.inventory.gold == won.gold,
		"Beim nächsten Abstieg bleibt der einmalige Sieg trotz unbesuchter Kammer gültig")


func _bad_finale(chamber: Dictionary, check: Callable) -> void:
	for key in ["completed", "upper", "item", "gate", "alive", "unguarded", "left", "old"]:
		var broken := chamber.duplicate(true)
		var level: Dictionary = broken.level
		match key:
			"completed": broken.erase("completed")
			"upper": level.floors[0].visited.append("chamber")
			"item": level.floors[1].ground[0].place = "chamber"
			"gate": level.floors[2].visited.erase("shaft")
			"alive": broken.completed = true
			"unguarded": level.guarded = false
			"left": level.room = "shaft"
			"old": broken.version = 3
		check.call(Checkpoint.decode(broken) == null, "Ungültiger Kammerzustand %s" % key)


func _journey(trip: Journey, check: Callable) -> void:
	trip.depart()
	var run := trip.run
	var spawn := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(spawn.run.guarded() and spawn.run.game.hero.damage == 23, "Bewachter Eingang beim Laden")
	for step in 10:
		for foe in run.game.enemies.slice(1):
			foe.fighter.take_damage(foe.fighter.hp)
		if not run.game.reserve:
			break
		run.game._reinforce(1.0)
	check.call(run.game.enemies.size() == 54 and run.game.living() == 1, "Letzte Wache nach allen Ablösungen")
	run.game.warden_pos = run.game.hero_pos + Vector2.UP
	run.game.warden.hp = 1
	check.call(run.cast().is_empty() and not run.guarded(), "Aktive Fähigkeit kann einen Kampf gewinnen")
	for i in 30:
		run.advance(1.0 / 60)
	check.call(run.skills.xp == 100 and run.inventory.gold == 89 and run.ground().size() == 1,
		"Auch der letzte Treffer mit Q löst genau einen Wurf und eine Belohnung aus")
	var record := Checkpoint.encode(trip)
	var replay := Checkpoint.decode(record)
	check.call(not replay.run.guarded() and replay.run.ground().size() == 1
		and replay.skills.xp == 100 and replay.inventory.gold == 89,
		"Laden vervielfacht weder Funde noch Erfahrung oder Geld")
	replay.run.collect(replay.run.ground().keys()[0])
	_wait(replay)
	replay.run.travel(Dungeon.HUB)
	_wait(replay)
	var hub := Checkpoint.decode(Checkpoint.encode(replay))
	check.call(hub.run.current == Dungeon.HUB and hub.inventory.bag.size() == 2,
		"Raumwechsel erhält den Fund")
	hub.run.travel(Dungeon.ENTRY)
	_wait(hub)
	check.call(not hub.run.guarded() and hub.run.ground().is_empty()
		and hub.inventory.gold == 89, "Wiederbesuch ohne neue Belohnung")
	record.level.room = "elsewhere"
	check.call(Checkpoint.decode(record) == null, "Unbekannter Raum wird abgewiesen")


func _wait(trip: Journey) -> void:
	for i in 900:
		trip.run.advance(1.0 / 60)
		if trip.run.game.route.is_empty():
			break


func _bad_records(data: Dictionary, check: Callable) -> void:
	for pair in [["gold", -1], ["gold", 2.5], ["gold", "30"], ["xp", 9999999],
			["active", "unknown"], ["seed", true], ["version", Checkpoint.VERSION + 1], ["quest", "other"], ["completed", 1]]:
		var broken := data.duplicate(true)
		broken[pair[0]] = pair[1]
		check.call(Checkpoint.decode(broken) == null, "Ungültiges Feld %s zurückgewiesen" % pair[0])
	var overlap := data.duplicate(true)
	overlap.items.append(overlap.items.back())
	check.call(Checkpoint.decode(overlap) == null, "Doppelt belegter Platz ist ungültig")
	var unknown := data.duplicate(true)
	unknown.items[0].id = "bogus"
	check.call(Checkpoint.decode(unknown) == null, "Unbekannte Gegenstände verhindern Teilladen")
	var old := data.duplicate(true)
	old.version = 1
	old.erase("completed")
	old.erase("active")
	old.erase("spoke")
	var migrated := Checkpoint.decode(old)
	check.call(migrated.skills.active == "smash" and not migrated.spoke
		and migrated.inventory.gold == data.gold, "Version 1 wird ohne Geldverlust migriert")


func _files(data: Dictionary, check: Callable) -> void:
	var path := "user://test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := SaveStore.new(path)
	check.call(store.read() == null and store.message.is_empty(), "Leerer Testordner ohne Fehler")
	check.call(store.write(data), "Erster Speicherpunkt")
	_loaded_village(path, check)
	# Ein Verzeichnis am temporären Pfad simuliert einen fehlgeschlagenen Schreibzugriff.
	DirAccess.make_dir_absolute(path + ".tmp")
	check.call(not store.write(data) and not store.message.is_empty()
		and store.read().inventory.gold == 81, "Bei Schreibfehler bleibt der letzte Stand lesbar")
	DirAccess.remove_absolute(path + ".tmp")
	_write(path + ".tmp", "{")
	check.call(SaveStore.new(path).read().inventory.gold == 81, "Abgebrochene Datei wird ignoriert")
	var second := data.duplicate(true)
	second.gold = 90
	check.call(store.write(second) and SaveStore.new(path).read().inventory.gold == 90, "Zweiter Speicherpunkt")
	_write(path, "{")
	var recovered := store.read()
	check.call(recovered.inventory.gold == 81 and not store.message.is_empty(),
		"Beschädigte Datei lädt die vorige Sicherung mit Hinweis")
	check.call(store.write(second) and store.read().inventory.gold == 90, "Sichern nach Wiederherstellung")
	var future := '{"version":99,"future":true}'
	_write(path + ".bak", future)
	store.read()
	check.call(store.locked and not store.message.is_empty()
		and not store.write(data) and FileAccess.get_file_as_string(path + ".bak") == future,
		"Neuere Sicherung ist schon im Startmenü geschützt")
	_write(path + ".bak", JSON.stringify(data))
	var newer_plan := '{"version":2,"level":{"generator":42}}'
	_write(path, newer_plan)
	store.read()
	check.call(store.locked and not store.write(data) and FileAccess.get_file_as_string(path) == newer_plan,
		"Neuere Generatorversion wird auch bei gültiger Sicherung geschützt")
	_write(path, future)
	check.call(store.read() == null and store.locked and not store.write(data)
		and FileAccess.get_file_as_string(path) == future, "Neuere Fassung wird niemals überschrieben")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _loaded_village(path: String, check: Callable) -> void:
	var duel := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	duel.store.path = path
	duel.sound.levels.path = path + ".audio"
	tree.root.add_child(duel)
	duel.sound.muted = true
	duel._continue()
	check.call(duel.in_village() and duel.hero.weapon_id == "bronze" and duel.hero.armor_id == "cap"
		and duel.hero._weapon.is_visible_in_tree() and duel.hero._worn.is_visible_in_tree(),
		"Fortsetzen im Dorf zeigt die seltene Bronzeklinge und die gefütterte Kappe")
	duel.sound.stop()
	duel.free()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _frost_form(check: Callable) -> void:
	var trip := Journey.new(1873)
	var data := Checkpoint.encode(trip)
	check.call(data.get("frost_form") == "base", "Neue Reisen beginnen mit dem normalen Frostschuss")
	var incomplete := data.duplicate(true)
	incomplete.erase("frost_form")
	check.call(not Checkpoint.decode(incomplete), "Aktuelle Spielstände benötigen die Frostform")
	for value in [null, 1, [], "unknown", "steel", "steam"]:
		var broken := data.duplicate(true)
		broken.frost_form = value
		check.call(not Checkpoint.decode(broken), "Keine ungültigen Frostformen oder Formen ohne Buch")
	trip.skills.learn("frost")
	data = Checkpoint.encode(trip)
	data.frost_form = "steam"
	check.call(not Checkpoint.decode(data), "Dampfschlag setzt das Feuerballbuch voraus")
	trip.skills.learn("fireball")
	data = Checkpoint.encode(trip)
	data.frost_form = "steam"
	var loaded := Checkpoint.decode(data)
	check.call(loaded and loaded.choose_calling("ranger") and Checkpoint.encode(loaded).get("frost_form") == "steam"
		and loaded.skills.spells == trip.skills.spells, "Klassenwechsel erhält Bücher und Frostform")
	data.version = 11
	data.spell_bar = data.quick_bar.slice(6)
	data.erase("frost_form")
	var old := Checkpoint.decode(data)
	check.call(old and old.skills.spells == trip.skills.spells and Checkpoint.encode(old).get("frost_form") == "base",
		"Version 11 behält beide Bücher und erhält die Grundform")
	trip.returned = true
	trip.freed.assign(["fen", "frost"])
	trip.study("lure")
	trip.study("anchor")
	trip.assign_spell(7, "anchor")
	data = Checkpoint.encode(trip)
	data.version = 11
	data.spell_bar = data.quick_bar.slice(6)
	data.erase("frost_form")
	old = Checkpoint.decode(data)
	check.call(old and old.skills.frost_form == "base" and old.inventory.actions.slice(6) == trip.inventory.actions.slice(6)
		and old.skills.spells == trip.skills.spells, "Migration übernimmt auch Unterricht und getauschte Tasten")


func _grips(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	trip.inventory.pickup(Loot.make("cleaver"))
	trip.inventory.pickup(Loot.make("cleaver"))
	var data := Checkpoint.encode(trip)
	var old := data.duplicate(true)
	old.version = 13
	old.spell_bar = old.quick_bar.slice(6)
	var loaded := Checkpoint.decode(old)
	check.call(loaded and is_equal_approx(loaded.inventory.shortcuts[2].reach(), 1.45),
		"Altprofile erhalten die ursprüngliche Balance")
	data.items[0].grip = "long"
	loaded = Checkpoint.decode(data)
	check.call(loaded and is_equal_approx(loaded.inventory.shortcuts[2].reach(), 1.70)
		and is_equal_approx(loaded.inventory.shortcuts[3].reach(), 1.45)
		and Checkpoint.encode(loaded) == data, "Nur der erste der beiden Spalter trägt den langen Griff")
	for grip in [1, null, [], "unknown", "", "base"]:
		var broken := data.duplicate(true)
		broken.items[0].grip = grip
		check.call(not Checkpoint.decode(broken), "Unbekannter oder ungültiger Griff wird abgewiesen")
	var rare := data.duplicate(true)
	rare.items[0].affix = "sharp"
	rare.items[0].bonus = 3
	check.call(not Checkpoint.decode(rare), "Kein Griff an seltenen Waffen")
	data.returned = false
	check.call(not Checkpoint.decode(data), "Kein Griff vor der ersten Heimkehr")
	data.returned = true
	data.version = 13
	data.spell_bar = data.quick_bar.slice(6)
	check.call(not Checkpoint.decode(data), "Alte Versionen dürfen keinen Griff einschleusen")
	for id in ["pike", "cap", "tonic", "book_frost", "unknown"]:
		var forged := Checkpoint.encode(trip)
		forged.items[0].id = id
		forged.items[0].grip = "short"
		check.call(not Checkpoint.decode(forged), "Kein Griff an " + id)
	trip = loaded
	var first := trip.inventory.shortcuts[2]
	trip.inventory.equip(first)
	trip.depart()
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	check.call(trip and is_equal_approx(trip.run.game.hero.reach, 1.70)
		and trip.inventory.equipped[Loot.WEAPON] == trip.inventory.shortcuts[2],
		"Nach dem Laden kämpft die Figur mit dem angelegten langen Spalter")
	first = trip.inventory.shortcuts[2]
	trip.inventory.unequip(first)
	trip.inventory.drop(first)
	trip.run.drop(first)
	data = Checkpoint.encode(trip)
	trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(data)))
	var ground: Array = data.level.floors[0].ground
	var row: Dictionary = ground.filter(func(found): return found.has("grip")).front()
	row.place = "junction"
	check.call(not Checkpoint.decode(data), "Kein umgebauter Fund in einem unbesuchten Raum")
	row.place = "entry"
	row.grip = "other"
	check.call(not Checkpoint.decode(data), "Auch Bodenfunde prüfen den Griff")
	first = trip.run.ground().keys().back()
	trip.run.collect(first)
	for tick in 60:
		trip.run.advance(1.0 / 60.0)
	check.call(first.grip == "long" and trip.inventory.shortcuts.get(2) == first
		and trip.inventory.shortcuts[3].grip == "base", "Abwurf, Laden und Wiederaufnahme behalten den Griff")


func _side_paths(check: Callable) -> void:
	for region: String in Dungeon.Expedition.IDS:
		var trip := Journey.new(42)
		trip.returned = true
		trip.freed.assign(["fen", "frost"])
		trip.explore(region)
		var old := Checkpoint.encode(trip)
		old.version = 12
		old.spell_bar = old.quick_bar.slice(6)
		old.level.generator = 3
		var loaded := Checkpoint.decode(old)
		check.call(loaded and not loaded.run.plan.mill and Checkpoint.encode(loaded).level == old.level,
			"Generator 3 behält den alten Ausflug nach " + region)
		old.level.mill = {"bank": "west", "released": false}
		check.call(not Checkpoint.decode(old), "Kein Wehr auf alten Nebenpfaden")


func _mill(bank: String, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	trip.completed = bank == Mill.EAST
	trip.freed.append("fen")
	if not trip.explore(Mill.ID):
		check.call(false, "Mit dem Moorhirsch ins Schöpfwerk")
		return
	var start := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(start)
	check.call(restored and not restored.run.plan.mill.bank and not restored.run.plan.mill.released,
		"Vor dem Wehr sind beide Rinnen voll und das Rad steht")
	start.level.mill.bank = bank
	check.call(not Checkpoint.decode(start), "Keine Uferwahl vor dem Besuch des Wehrs")
	var run := trip.run
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	run.game.hero_pos = Mill.WEIR
	check.call(run.choose_bank(bank), "Wahl am Wehr · " + bank)
	var chosen := Checkpoint.encode(trip)
	restored = Checkpoint.decode(chosen)
	check.call(restored and restored.run.plan.mill.bank == bank and not restored.run.use_mill(),
		"Nach dem Laden lässt sich das Wehr nicht erneut stellen")
	chosen.level.mill.released = true
	check.call(not Checkpoint.decode(chosen), "Kein freies Rad vor dem Maschinenraum")
	if not Pilgrim.visit(run, Dungeon.EXIT) or not trip.portal().is_empty():
		check.call(false, "Torbesuch vor dem Kampf · " + bank)
		return
	var guarded := Checkpoint.encode(trip)
	_bad_mill(guarded, check)
	trip = Checkpoint.decode(JSON.parse_string(JSON.stringify(guarded, "", true, true)))
	var kind := "lancer" if bank == Mill.WEST else "archer"
	check.call(trip and trip.visiting and not trip.mill_open() and trip.portal().is_empty()
		and trip.run.plan.mill.bank == bank and trip.run.game.enemies[0].kind == kind
		and trip.run.game.hero_pos.is_equal_approx(run.game.hero_pos) and trip.run.guarded(),
		"Torbesuch und Laden erhalten Rückkehrpunkt, Ufer und Wache · " + bank)
	if not trip or not Pilgrim.fight(trip.run):
		check.call(false, "Sieg nach der Rückkehr durchs Tor · " + bank)
		return
	_wheel(trip, bank, check)


func _wheel(trip: Journey, bank: String, check: Callable) -> void:
	var shore := Vector2(-5.2 if bank == Mill.WEST else 5.2, 0.75)
	check.call(trip.run.move_to(shore), "Zum trockenen Ufer nach dem Sieg")
	_wait(trip)
	check.call(trip.portal().is_empty(), "Das zweite Tor öffnet vor der Radsperre")
	var saved := Checkpoint.encode(trip)
	trip = Checkpoint.decode(saved)
	check.call(trip and trip.visiting and trip.portal().is_empty() and not trip.run.guarded()
		and trip.run.game.hero_pos.is_equal_approx(shore) and trip.run.ground().is_empty()
		and trip.run.use_mill(), "Das trockene Ufer bleibt Zielpunkt und die Sperre lässt sich lösen")
	saved.level.portal.x = -shore.x
	check.call(not Checkpoint.decode(saved), "Kein Tor am gefluteten Ufer · " + bank)
	if not trip:
		return
	for tick in 600:
		trip.run.advance(Pilgrim.STEP)
		if trip.run.plan.mill.released:
			break
	var released := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(released)
	if not restored or not restored.run.plan.mill.released or restored.run.ground().size() != 1:
		check.call(false, "Gelöstes Rad und Fund wiederhergestellt · " + bank)
		return
	check.call(not restored.run.use_mill() and restored.run.ground().keys()[0].slot == Loot.WEAPON
		and restored.completed == (bank == Mill.EAST) and restored.freed == ["fen"],
		"Eine einzige Waffe ohne Änderung an Auftrag oder Hütern")
	var item: Dictionary = released.level.floors[0].ground[0]
	item.x = -shore.x
	item.y = shore.y
	check.call(not Checkpoint.decode(released), "Kein Fund am gefluteten Ufer")
	check.call(Pilgrim.visit(restored.run, Dungeon.CACHE), "Der Rücksteg öffnet mit dem Rad")
	var bridge := Checkpoint.encode(restored)
	var back := Checkpoint.decode(bridge)
	check.call(back and back.run.game.room.walkable(back.run.game.hero_pos)
		and Pilgrim.visit(back.run, Dungeon.ENTRY), "Begehbarer Rücksteg nach dem Laden")
	bridge.level.mill.released = false
	check.call(not Checkpoint.decode(bridge), "Kein Rücksteg bei gesperrtem Rad")


func _bad_mill(guarded: Dictionary, check: Callable) -> void:
	var path := "user://mill-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := SaveStore.new(path)
	check.call(store.write(guarded), "Torbesuch vor dem Rad sichern")
	var original := FileAccess.get_file_as_string(path)
	for key in ["old", "generator", "missing", "type", "bank", "empty", "flag", "released",
			"no_stag", "extra_guardian", "order", "unvisited"]:
		var broken := guarded.duplicate(true)
		var level: Dictionary = broken.level
		match key:
			"old": broken.version = 14
			"generator": level.generator = 3
			"missing": level.erase("mill")
			"type": level.mill = []
			"bank": level.mill.bank = "north"
			"empty": level.mill.bank = ""
			"flag": level.mill.released = 1
			"released": level.mill.released = true
			"no_stag": broken.freed.clear()
			"extra_guardian": broken.freed.append(Mill.ID)
			"order": level.floors[0].visited = ["entry", "shaft", "junction"]
			"unvisited":
				level.floors[0].ground.append({"place": "tomb", "id": "tonic", "affix": "",
					"bonus": 0, "x": 0, "y": 2})
		check.call(not Checkpoint.decode(broken) and not store.write(broken)
			and FileAccess.get_file_as_string(path) == original,
			"Unmöglicher Schöpfwerkstand ersetzt keine gültige Datei · " + key)
	DirAccess.remove_absolute(path)


func _second_skill(check: Callable) -> void:
	var trip := Journey.new(1873)
	var start := Checkpoint.encode(trip)
	check.call(start.get("secondary") == "" and start.get("specialization") == "",
		"Neue Reise ohne zweiten Platz und ohne Spezialisierung")
	start.secondary = "banish"
	check.call(not Checkpoint.decode(start), "Keine gesperrte Fähigkeit auf W")
	trip.skills.gain(500)
	trip.skills.select("judgment")
	var old := Checkpoint.encode(trip)
	old.version = 15
	old.spell_bar = old.quick_bar.slice(6)
	old.erase("secondary")
	old.erase("specialization")
	var loaded := Checkpoint.decode(old)
	var upgraded := Checkpoint.encode(loaded)
	check.call(loaded.skills.active == "judgment" and upgraded.get("secondary") == "banish"
		and upgraded.get("specialization") == "", "Version 15 behält Urteil auf Q und erhält Bannschlag auf W")
	old.active = "banish"
	loaded = Checkpoint.decode(old)
	check.call(Checkpoint.encode(loaded).get("secondary") == "smash", "Kein doppelter Bannschlag bei Migration")
	var data := Checkpoint.encode(trip)
	data.active = "throw"
	data.secondary = "drain"
	data.specialization = "harvest"
	loaded = Checkpoint.decode(data)
	check.call(loaded and Checkpoint.encode(loaded) == data, "Beide Plätze und Spezialisierung bleiben erhalten")
	for key in ["secondary", "specialization"]:
		var missing := data.duplicate(true)
		missing.erase(key)
		check.call(not Checkpoint.decode(missing), "Fehlende Auswahl verworfen · " + key)
		for value in [null, 1, [], true, "unknown", "throw", "bastion"]:
			var malformed := data.duplicate(true)
			malformed[key] = value
			check.call(not Checkpoint.decode(malformed), "Ungültige Auswahl verworfen · " + key)
	data.secondary = ""
	check.call(not Checkpoint.decode(data), "Kein leerer zweiter Platz ab Stufe 2")
	data.secondary = "banish"
	data.xp = 300
	check.call(not Checkpoint.decode(data), "Entzug muss für die Spezialisierung erlernt sein")


func _auto_pickup(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var at := trip.run.game.hero_pos
	trip.run.ground()[Loot.make("tonic")] = at + Vector2.RIGHT
	var before := Checkpoint.encode(trip)
	trip.run.move_to(at + Vector2.RIGHT)
	trip.run.advance(0.2)
	var after := Checkpoint.decode(Checkpoint.encode(trip))
	trip.run.game.hero.take_damage(999)
	var retry := Checkpoint.decode(before)
	check.call(after.inventory.tonics("tonic").size() == 1 and after.run.ground().is_empty()
		and retry.inventory.bag.is_empty() and retry.run.ground().size() == 1,
		"Ein Trank am sicheren Speicherpunkt oder im Rucksack, auch beim Wiederholen")


func _powder(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	for depth in 2:
		run.floors[depth].visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	var fresh := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(fresh != null and fresh.run.game.powder != null, "Vor dem Kampf sind beide Fässer da")
	run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	var cleared := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(cleared != null and cleared.run.game.powder == null, "Kein Feuer in der geräumten Halle")


func _arena_save(check: Callable) -> void:
	var trip := Journey.new(2828)
	var old := Checkpoint.encode(trip)
	old.version = 22
	old.spell_bar = old.quick_bar.slice(6)
	check.call(Checkpoint.decode(old) != null, "Dorf vor Einführung des Ansturms")
	trip.enter_arena(10)
	var before := Checkpoint.encode(trip)
	var replay := Checkpoint.decode(before)
	check.call(replay and replay.run.arena.wave == 10 and not replay.run.arena.resting
		and replay.run.guarded() and replay.run.game.warden.hp == trip.run.game.warden.hp,
		"Neuladen vor dem zweiten Boss")
	trip.run.game.hero.take_damage(999)
	trip.run.game.warden.take_damage(9999)
	trip.run.advance(1.0)
	check.call(trip.inventory.gold == before.gold and trip.run.ground().is_empty(),
		"Kein Fund bei gleichzeitigem Tod")
	var path := "user://test-arena-%d.json" % Time.get_ticks_usec()
	var store := SaveStore.new(path)
	check.call(store.write(before), "Gültiger Arena-Startpunkt gespeichert")
	for field in [{"wave": 0}, {"wave": 2.5}, {"wave": -1}, {"resting": 1}, {"hp": 9999},
			{"ground": [false]}, {"ground": [{"id": "book_ring"}]}]:
		var bad := before.duplicate(true)
		bad.arena.merge(field, true)
		check.call(not Checkpoint.decode(bad) and not store.write(bad) and store.read().run.arena.wave == 10,
			"Ungültige Arena beschädigt den letzten Stand nicht · " + str(field.keys()))
	DirAccess.remove_absolute(path)
