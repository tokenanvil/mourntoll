extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Inventory = preload("res://game/inventory.gd")
const Skills = preload("res://game/skills.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const WAVES := [
	{Dungeon.ENTRY: [[
		"skeleton_sword", "skeleton_sword", "skeleton_pike", "skeleton_pike",
		"skeleton_axe", "skeleton_axe",
	]], Dungeon.EXIT: [["skeleton_pike"], ["mage"]]},
	{Dungeon.ENTRY: [["archer", "lancer"], ["mage"], ["gnome"]],
		Dungeon.EXIT: [["cantor", "gnome"], ["mage"], ["troll"]]},
	{Dungeon.ENTRY: [["stalker"], ["hound"], ["mage"], ["vampire"]],
		Dungeon.EXIT: [["skeleton_axe", "gnome"], ["skeleton_sword", "lancer", "archer"]]},
]


func run(check: Callable) -> void:
	_arrivals(check)
	_arena(check)
	_formations(check)
	_last_blast(check)
	_horde(check)
	_skeletons(check)
	_gate_guards(check)
	_gate_squads(check)
	_escape(check)
	_gate_timing(check)
	for veteran in [false, true]:
		var trip := Journey.new(1874)
		trip.returned = veteran
		trip.depart()
		for depth in WAVES.size():
			_room(trip.run, WAVES[depth][Dungeon.ENTRY], check)
			check.call(Pilgrim.visit(trip.run, Dungeon.HUB) and Pilgrim.visit(trip.run, Dungeon.EXIT),
				"Nach dem letzten Sieg öffnet sich der Weg zum Ausgang")
			_room(trip.run, WAVES[depth][Dungeon.EXIT], check)
			if depth + 1 < WAVES.size():
				check.call(Pilgrim.visit(trip.run, Descent.DOWN), "Abstieg nach dem letzten Sieg")
	_intermission(check)
	_defense(check)
	_choir(check)
	_pour(check)
	_pour_timing(check)
	_attempts(check)
	await _scene(check)


func _formations(check: Callable) -> void:
	var run := Descent.new(1873)
	var game := run.game
	game.setup(["skeleton_axe", "skeleton_axe"], Vector2.ZERO, [Vector2(-4, -1), Vector2(-2, -1)])
	game.hero_pos = Vector2(-4, 2)
	game.advance(Pilgrim.STEP)
	var shooters := game.enemies.filter(func(e): return e.fighter.phase == Fighter.Phase.WINDUP)
	check.call(shooters.size() == 2, "Zwei Hornschützen geben eine Salve ab")
	if shooters.size() == 2:
		check.call(shooters[0].contains(game.hero_pos) and not shooters[1].contains(game.hero_pos),
			"Nur eine Schussbahn deckt den Standort ab")
	for kind in ["gnome", "vampire"]:
		game.setup([kind], Vector2.ZERO, [Vector2(-4, -1)])
		game.advance(0.1)
		check.call(game.warden_pos.y > -0.5, "Sprung oder Sturzflug für " + kind)
	game.setup(["troll", "gnome"], Vector2.ZERO, [Vector2(-4, -1), Vector2(-4, 0.1)])
	game.advance(0.1)
	check.call(absf(game.enemies[1].pos.x + 4) > 0.1, "Troll drängt kleinere Gegner zur Seite")
	for depth in [1, 2]:
		run.depth = depth
		run.restore(Dungeon.ENTRY, [], true, 100)
		run._wave = run._waves.size() - 1
		run._setup_wave()
		run.game.alert = true
		check.call(run.game.living() == 20 and run.game.reserve == 28, "20 von 48 Gegnern warten im Raum")
		for i in 7:
			var start := run.game.enemies.size()
			for foe in run.game.enemies.slice(start - 4):
				foe.fighter.take_damage(999)
			run.game._reinforce(1.0)
			check.call(run.game.living() == 20, "Nur vier freie Plätze werden nachbesetzt")
		check.call(run.game.enemies.size() == 48 and run.game.reserve == 0
			and run.game.enemies[0].fighter.max_hp > run.game.enemies[1].fighter.max_hp,
			"Volle Stärke der Wache und 47 Begleiter auf Ebene %d" % (depth + 1))
		var kinds := run.game.enemies.slice(1).map(func(foe): return foe.kind)
		check.call((kinds.count("archer") == 4 and kinds.count("gnome") == 12) if depth == 1
			else (kinds.count("vampire") == 8 and kinds.count("hound") == 8),
			"31 Kreaturen verstärken die 16 Begleiter jeder Halle")


func _horde(check: Callable) -> void:
	for version in [1, 2, Dungeon.VERSION]:
		var run := Descent.new(42, Inventory.new(), Skills.new(), version)
		var game := run.game
		var positions: Array[Vector2] = []
		for foe in game.enemies:
			check.call(not game.room.path(game.hero_pos, foe.pos).is_empty()
				and positions.all(func(p: Vector2): return p.distance_to(foe.pos) >= 1.6),
				"Jeder Gegner hat einen eigenen erreichbaren Platz am Eingang")
			var hp := 15 if foe.kind == "skeleton_pike" else 12
			if foe.creature:
				hp = foe.fighter.max_hp
			check.call(foe.fighter.hp == hp and foe.fighter.max_hp == hp and hp <= game.hero.damage,
				"%s hat am Eingang %d Leben und fällt mit einem Treffer der Startklinge" % [foe.kind, hp])
			positions.append(foe.pos)
		run.advance(1.0)
		check.call(positions.size() == (23 if game.room.hall else 6) and not game.alert, "Die Eingangsgruppe wartet")
		check.call(game.reserve == (31 if game.room.hall else 0), "In der großen Halle rücken 31 Gegner nach")
		_charge(run, positions, check)


func _charge(run: Descent, positions: Array[Vector2], check: Callable) -> void:
	var game := run.game
	run.attack(0)
	var closest := INF
	var warnings := 0
	var reversal := false
	var steps := PackedVector2Array()
	steps.resize(game.enemies.size())
	for tick in 240:
		run.advance(Pilgrim.STEP)
		var active := 0
		var occupied: Array[Vector2] = []
		for i in game.enemies.size():
			var foe := game.enemies[i]
			if i == positions.size():
				positions.append(foe.pos)
				steps.append(Vector2.ZERO)
			var step := positions[i].direction_to(foe.pos)
			if step.dot(steps[i]) < -0.75:
				reversal = true
			steps[i] = step
			positions[i] = foe.pos
			if foe.fighter.hp == 0:
				continue
			if foe.fighter.phase == Fighter.Phase.WINDUP:
				active += 1
			for point in occupied:
				closest = minf(closest, point.distance_to(foe.pos))
			occupied.append(foe.pos)
		warnings = maxi(warnings, active)
	check.call(not reversal, "Die hintere Reihe pendelt bei blockiertem Weg nicht hin und her")
	if game.room.hall:
		var living := game.enemies.filter(func(e): return e.fighter.hp > 0)
		check.call(game.enemies.size() + game.reserve == 54 and living.size() <= 23 and game.reserve > 0,
			"Von 54 Gegnern greifen höchstens 23 gleichzeitig an")
		check.call(living.all(func(e): return not game.room.path(game.hero_pos, e.pos).is_empty()),
			"Alle Nachzügler erreichen den Pilger")
	check.call(warnings == 1 and closest >= 0.8, "Ansturm mit Abstand und einer Warnung zugleich")
	check.call(run.guarded() and run.ground().is_empty() and run.skills.xp == 0,
		"Ein einzelner Angriff räumt den Eingang nicht")


func _skeletons(check: Callable) -> void:
	var first := {}
	for value in [1872, 1873, 1874, 999999999]:
		var trip := Journey.new(value)
		trip.depart()
		var run := trip.run
		check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB)
			and Pilgrim.visit(run, Dungeon.EXIT), "Schacht für Seed %d erreichbar" % value)
		var guard := run.game.enemies[0].kind
		check.call(run.game.warden.hp > run.game.hero.damage,
			"Die einzelne Wache am Glockenschacht übersteht einen Treffer der Startklinge")
		first[guard] = true
		var restored := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(restored.run.game.enemies[0].kind == guard, "Gleiche Wache nach dem Laden")
		var guards := [guard]
		for depth in 2:
			check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Descent.DOWN)
				and Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB)
				and Pilgrim.visit(run, Dungeon.EXIT), "Glockentor über Ebene %d" % (depth + 1))
		for wave in run._roster():
			guards.append(wave[0])
		guards.sort()
		check.call(guards == ["skeleton_axe", "skeleton_pike", "skeleton_sword"],
			"Alle drei Skelettwachen pro Abstieg, Seed %d" % value)
	check.call(first.size() == 3, "Die erste Skelettwache wechselt mit dem Seed")


func _room(run: Descent, waves: Array, check: Callable) -> void:
	var game := run.game
	var gold := run.inventory.gold
	for wave in waves:
		var kinds := game.enemies.slice(0, wave.size()).map(func(foe): return foe.kind)
		check.call(kinds == wave, "Angekündigte Gegnerfolge auf Ebene %d" % (run.depth + 1))
		check.call(run.guarded() and not run.travel(Dungeon.HUB), "Ein Kampf sperrt die Tür")
		if game.enemies.size() == 2:
			run.attack(1)
			check.call(game.target_index == 1, "Das angeklickte zweite Ziel wird ausgewählt")
		for i in wave.size():
			var foe := game.enemies[game.target_index]
			foe.fighter.hp = 1
			game.hero_pos = foe.pos
			run.skills.reset()
			check.call(run.cast().is_empty(), "Tödliche Fähigkeit trifft das gewählte Ziel")
			if i + 1 < game.enemies.size():
				check.call(run.guarded() and game.alert and run.inventory.gold == gold,
					"Teilsieg beendet den Kampf nicht")
		if game.reserve:
			var total := game.enemies.size() + game.reserve
			check.call(run.guarded() and run.fighting() and run.inventory.gold == gold
				and not run.travel(Dungeon.HUB), "Ein früher Sieg über die Wache lässt die Reserve nachrücken")
			var won := Pilgrim.fight(run, false, true)
			var regular := game.enemies.filter(func(foe): return not foe.from_corner)
			check.call(won and regular.size() == total and game.reserve == 0,
				"Auch nach tödlichem Wuchtstoß erscheinen und kämpfen alle Begleiter")
		if run.guarded():
			check.call(run.inventory.gold == gold and not run.travel(Dungeon.HUB),
				"Keine Prämie oder offene Tür zwischen den Wellen")
			for tick in 90:
				run.advance(Pilgrim.STEP)
	check.call(not run.guarded() and run.inventory.gold == gold + 8 + 4 * run.depth,
		"Nur eine Raumprämie nach der letzten Welle")


func _second_entry(trip: Journey) -> bool:
	trip.depart()
	var run := trip.run
	return (Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT)
		and Pilgrim.fight(run) and Pilgrim.visit(run, Descent.DOWN))


func _choir(check: Callable) -> void:
	for version in range(1, Dungeon.VERSION + 1):
		var run := Descent.new(42, Inventory.new(), Skills.new(), version)
		run.depth = 1
		run.restore(Dungeon.EXIT, [], true, 100)
		var lead := ["cantor", "gnome"] if version >= 3 else ["cantor"]
		check.call(run._roster() == [lead, ["mage"], ["troll"]], "Das Paar erscheint nur im großen Schacht")
	var frost := Descent.new(42, Inventory.new(), Skills.new(), Dungeon.VERSION, "frost")
	check.call(frost._roster() == [["lancer"], ["cantor"]], "Im Frostchor singt der Kantor allein")
	var trip := Journey.new(1873)
	check.call(_second_entry(trip) and Pilgrim.fight(trip.run) and Pilgrim.visit(trip.run, Dungeon.HUB)
		and Pilgrim.visit(trip.run, Dungeon.EXIT), "Reise zum zweiten Glockenschacht")
	var run := trip.run
	var game := run.game
	if game.enemies.size() != 2:
		check.call(false, "Dem Kantor steht ein Grubengnom bei")
		return
	var safe := Checkpoint.encode(trip)
	check.call(not game.horde and game.warden.hp == 68 and game.warden.damage == 28
		and game.enemies[1].fighter.max_hp == 12 and game.enemies[1].fighter.damage == 21,
		"Der Kantor behält sein Profil, der Gnom das der Trollreserve")
	game.enemies[1].fighter.take_damage(99)
	game.hero.take_damage(99)
	run.advance(Pilgrim.STEP)
	check.call(run.guarded() and game.hero.hp == 1 and game.warden.hp == 68,
		"Kein Wellenwechsel oder Heilen nach dem ersten Sieg")
	game.hero.take_damage(1)
	var restart := Checkpoint.decode(safe)
	run = restart.run
	game = run.game
	game.enemies[1].fighter.take_damage(5)
	check.call(game.warden.hp == 68 and game.enemies[1].fighter.hp == 9,
		"Nach einem Neustart singen beide wieder zusammen")
	run._wave = 1
	run._setup_wave()
	game.warden.take_damage(99)
	check.call(game.enemies.size() == 1 and game.enemies[0].kind == "mage"
		and run.ground().keys()[0].id == "book_wall", "Der Magier behält das Buch der Flammenwand")
	run._wave = 2
	run._setup_wave()
	check.call(game.living() == 7 and game.reserve == 10, "Sieben Gegner warten, zehn steigen beim Troll auf")
	for group in 3:
		for foe in game.enemies.slice(-4):
			foe.fighter.take_damage(999)
		game._reinforce(2.0)
	var kinds := game.enemies.map(func(foe): return foe.kind)
	check.call(kinds.count("archer") == 2 and kinds.count("gnome") == 14 and game.enemies.size() + 3 == 20,
		"Zwei Schützen und vierzehn Gnome bleiben beim Troll, zusammen zwanzig Gegner im Raum")


func _defense(check: Callable) -> void:
	for choice in ["free", "normal", "hard"]:
		var trip := Journey.new(13)
		trip.completed = true
		trip.returned = true
		if choice == "free":
			trip.depart()
		else:
			trip.accept("defend", choice == "hard")
		var run := trip.run
		for floor_state in run.floors:
			floor_state.visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
		run.depth = 2
		run.restore(Dungeon.EXIT, run.visited, true, 100)
		var safe := Checkpoint.encode(trip)
		var waves := run._waves
		check.call(waves.size() == (2 if choice == "free" else 3) and waves.front() != waves.back(),
			"Verteidigung mit wechselnden Gruppen · " + choice)
		var gold := trip.inventory.gold
		for wave in waves.size():
			run.game.hero.hp = 35
			run.game._reinforce(1.0)
			for foe in run.game.enemies:
				foe.fighter.take_damage(foe.fighter.hp)
			run._finish_wave()
			if wave == waves.size() - 1:
				break
			for i in 61:
				run.advance(Pilgrim.STEP)
			check.call(run.game.hero.hp == (67 if choice == "hard" else 100)
				and trip.inventory.gold == gold, "Erholung und ausstehende Belohnung · " + choice)
			if choice != "free":
				check.call(run.game.alert and run.game.warden_pos.y * (-1 if wave == 0 else 1) > 0,
					"Verstärkung stürmt abwechselnd von beiden Enden des Ofengangs heran")
				var retry := Checkpoint.decode(safe)
				check.call(retry and not retry.run.contract.done and retry.run._wave == 0
					and retry.run._waves == waves and retry.inventory.gold == gold, "Neustart vor der ersten Welle")
		if choice != "free":
			var restored := Checkpoint.decode(Checkpoint.encode(trip))
			check.call(restored and restored.run.contract.done and not restored.run.guarded()
				and restored.run.contract.risk == (choice == "hard"), "Verteidigung abgeschlossen und gesichert")
			if restored:
				gold = restored.inventory.gold
				restored.run.returned = true
				restored.return_home()
				check.call(restored.inventory.gold == gold + Descent.Contract.GOLD and restored.completed,
					"Heimkehr zahlt den Auftrag aus")


func _intermission(check: Callable) -> void:
	for version in [1, 2]:
		var legacy := Descent.new(42, Inventory.new(), Skills.new(), version)
		legacy.depth = 1
		legacy.restore(Dungeon.ENTRY, [], true, 100)
		check.call(legacy._roster() == [["archer"], ["lancer"], ["mage"], ["gnome"]],
			"Auf kleinen Altkarten bleiben die beiden Wachen getrennt")
	var trip := Journey.new(42)
	check.call(_second_entry(trip), "Die zweite Ebene ist erreichbar")
	var run := trip.run
	var game := run.game
	var start := game.hero_pos
	if game.enemies.size() != 2:
		check.call(false, "Die Wachen teilen sich eine Welle")
		return
	game.hero.hp = 35
	game.enemies[0].pos = start + Vector2.RIGHT
	game.enemies[1].pos = start + Vector2.RIGHT * 2
	for foe in game.enemies:
		foe.fighter.hp = 1
	check.call(run.cast().is_empty() and game.enemies.all(func(foe): return foe.fighter.hp == 0)
		and game.hero.hp == 35 and run.guarded(), "Ein Wuchtstoß besiegt beide vor der Gruppenpause")
	var item := Loot.make("tonic")
	var goal := Vector2(6.5, 1)
	run.ground()[item] = goal
	run.collect(item)
	for tick in 68:
		run.advance(Pilgrim.STEP)
	check.call(game.hero.phase == Fighter.Phase.IDLE and game.hero_pos != start
		and game.hero.hp == 100 and game.enemies[0].kind == "mage",
		"Die Figur läuft während der Pause weiter und erholt sich vor dem Magier")
	check.call(run.ground().has(item) and not game.route.is_empty() and game.route[-1] == goal,
		"Die nächste Welle erhält den Laufweg und erlaubt keine Aufnahme aus der Ferne")


func _scene(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-waves-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	check.call(_second_entry(scene.journey), "Die Szene startet vor dem Schützen")
	scene._begin()
	scene._save()
	var saved := FileAccess.get_file_as_string(scene.store.path)
	scene.game.hero_pos = scene.descent.plan.stairs(Dungeon.ENTRY)
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT * 2.8
	scene._physics_process(Pilgrim.STEP)
	check.call(scene._warning == scene.game.enemies[0] and not scene.threat.visible,
		"Der Schütze auf der Treppe holt ohne Schusslinie am Boden aus")
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT
	scene.game.warden.hp = 1
	scene.game.hero.hp = 10
	scene._cast()
	for tick in 62:
		scene._physics_process(Pilgrim.STEP)
	check.call(scene.warden.kind == "lancer" and scene.game.hero.hp == 10
		and scene.descent.fighting(), "Keine Heilung nach dem ersten Sieg, während der Gratspieß weiter wartet")
	scene._portal()
	check.call(scene.in_village() and scene.journey.visiting
		and FileAccess.get_file_as_string(scene.store.path) == saved, "Das Tor erhält den sicheren Stand im Kampf")
	scene._portal()
	check.call(scene.warden.kind == "lancer" and scene.game.hero.hp == 10, "Die Wache wartet bei der Rückkehr")
	scene._save()
	check.call(not saved.is_empty() and FileAccess.get_file_as_string(scene.store.path) == saved,
		"Keine Teilsiege im Spielstand")
	scene.game.hero.take_damage(10)
	var restart := InputEventKey.new()
	restart.pressed = true
	restart.keycode = KEY_R
	scene._input(restart)
	check.call(scene.game.enemies.size() == 2 and not scene.game.alert and scene.game.hero.hp == 100
		and scene.game.enemies.all(func(foe): return foe.fighter.hp == foe.fighter.max_hp),
		"R holt beide Wachposten und die Spielfigur unversehrt zurück")
	scene.game.hero.hp = 10
	for foe in scene.game.enemies:
		foe.pos = scene.game.hero_pos + Vector2.RIGHT
		foe.fighter.hp = 1
	scene._cast()
	for tick in 62:
		scene._physics_process(Pilgrim.STEP)
	check.call(scene.warden.kind == "mage" and scene.hero._recoil == 0.0 and scene.game.hero.hp == 100,
		"Die Heilung nach dem Paar löst keine Trefferreaktion aus")
	DirAccess.remove_absolute(scene.store.path)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _vampire(trip: Journey) -> Descent:
	var run := trip.run
	run._wave = 3
	run._setup_wave()
	return run


func _pour(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.choose_calling("sentinel")
	trip.depart()
	var run := trip.run
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 130)
	var channel := run.channel
	check.call(channel != null, "Die Rinne ist schon vor dem Vampir sichtbar")
	if not channel:
		return
	check.call(not run.pull_lever(), "Vor der Vampirwelle bleibt der Hebel gesperrt")
	_vampire(trip)
	var game := run.game
	game.wrath.charge = 8
	game.ring()
	run.advance(0.5)
	check.call(channel.ready and run.pull_lever(), "Glockenklang verbraucht den Hebel nicht")
	run.move_to(Dungeon.START)
	run.advance(0.7)
	check.call(channel.ready, "Ein anderer Laufbefehl bricht den Gang zum Hebel ab")
	game.hero_pos = channel.LEVER
	run.pull_lever()
	run.advance(Pilgrim.STEP)
	check.call(channel.warning and not run.pull_lever(), "Nur eine Auslösung pro Versuch")
	var area: Rect2 = channel.AREA
	var positions := [area.position, area.end, area.get_center(), area.end + Vector2.RIGHT * 0.01]
	game.setup(["vampire"], Vector2.ZERO)
	game.warden_pos = positions[0]
	for point in positions.slice(1):
		game._add_enemy("vampire", point)
	game.hero_pos = area.get_center()
	var full := game.warden.hp
	channel.advance(1.649, game)
	check.call(channel.warning and game.hero.hp == 130 and game.warden.hp == full, "1,65 Sekunden Vorwarnung")
	channel.advance(2.0, game)
	channel.advance(2.0, game)
	check.call(not channel.warning and game.hero.hp == 121 and game.hits == [0, 1, 2]
		and game.enemies.slice(0, 3).all(func(foe): return foe.fighter.hp == full - 19)
		and game.enemies[3].fighter.hp == full and not run.pull_lever(),
		"Auch im langen Schritt genau ein Treffer je Figur einschließlich beider Ränder")
	# Die langsamste Klasse kann aus der Mitte laufen.
	run.restore(Dungeon.ENTRY, [], true, 130)
	_vampire(trip)
	game = run.game
	channel = run.channel
	game.hero_pos = channel.LEVER
	run.pull_lever()
	run.advance(Pilgrim.STEP)
	game.hero_pos = area.get_center()
	run.move_to(game.hero_pos + Vector2.RIGHT * (area.size.x * 0.5 + 0.5))
	for i in 30:
		run.advance(Pilgrim.STEP)
	check.call(game.hero.pace == 0.9 and not channel.contains(game.hero_pos) and channel.warning,
		"Die Eisenwacht verlässt den Streifen zu Fuß vor der Schmelze")


func _pour_timing(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	_vampire(trip)
	var game := run.game
	game.hero_pos = Vector2.ZERO
	game.warden_pos = Vector2.UP
	game.enemies.resize(1)
	game.reserve = 0
	game.warden.windup = 4.0
	run.channel.pull()
	run.channel.remaining = 0.01
	run.move_to(Vector2.RIGHT * 2)
	run.advance(0.5)
	check.call(game.hero.hp == 91 and game.hero_pos == Vector2.RIGHT * 2 and game.hits == [0],
		"Ein langer Schritt wertet den Standort beim Guss aus und läuft danach weiter")

	run.restore(Dungeon.ENTRY, [], true, 100)
	_vampire(trip)
	game = run.game
	game.enemies.resize(1)
	game.reserve = 0
	game.hero_pos = Vector2(1.6, 0)
	game.warden_pos = Vector2(2.6, 0)
	game._add_enemy("vampire", Vector2(0.7, 0))
	run.channel.pull()
	run.channel.remaining = 0.01
	run.attack(0)
	run.advance(game.hero.windup + 0.05)
	check.call(game.hits == [1, 0], "Erst den Gusstreffer anzeigen, dann den späteren Waffentreffer")

	for early in [true, false]:
		run.restore(Dungeon.ENTRY, [], true, 100)
		_vampire(trip)
		game = run.game
		game.hero_pos = Vector2.ZERO
		game.warden_pos = Vector2.UP
		game.enemies.resize(1)
		game.reserve = 0
		game.hero.hp = 9
		game.warden.hp = 1
		run.channel.pull()
		run.attack(0)
		run.advance(game.hero.windup - 0.06)
		run.channel.remaining = 0.1 if early else 0.01
		run.advance(0.2)
		check.call(not run.channel.warning and game.warden.hp == 0 and run.finished() != early,
			"Früherer Sieg löscht die Warnung, früherer Guss entscheidet die Niederlage")


func _attempts(check: Callable) -> void:
	var trip := Journey.new(1873)
	if not _second_entry(trip):
		check.call(false, "Abstieg zum Salzstollen")
		return
	var run := trip.run
	check.call(Pilgrim.fight(run) and Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT)
		and Pilgrim.fight(run) and Pilgrim.visit(run, Descent.DOWN), "Abstieg in die Glutgießerei")
	if not run.channel:
		return
	var safe := Checkpoint.encode(trip)
	_vampire(trip)
	var game := run.game
	game.hero_pos = run.channel.LEVER
	run.pull_lever()
	run.advance(Pilgrim.STEP)
	game.enemies.resize(1)
	game.reserve = 0
	game.hero.hp = 9
	game.warden.hp = 19
	game.warden_pos = Vector2.ZERO
	game.hero_pos = Vector2.RIGHT
	game.warden.windup = 4.0
	var gold := run.inventory.gold
	run.advance(1.65)
	check.call(run.finished() and game.warden.hp == 0 and run.inventory.gold == gold
		and run.ground().is_empty(), "Gleichzeitiger Tod ist eine Niederlage ohne Prämie")
	trip = Checkpoint.decode(safe)
	run = _vampire(trip)
	game = run.game
	game.hero_pos = run.channel.LEVER
	check.call(run.pull_lever(), "Der neue Versuch gibt den Hebel wieder frei")
	run.advance(Pilgrim.STEP)
	game.enemies.resize(1)
	game.reserve = 0
	game.warden_pos = game.hero_pos + Vector2.RIGHT
	game.warden.hp = 1
	run.cast()
	check.call(not run.guarded() and not run.channel.warning and not run.pull_lever()
		and trip.portal().is_empty(), "Ein Sieg während der Warnung kühlt die Rinne sofort ab")
	var restored := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(restored != null and restored.portal().is_empty() and not restored.run.pull_lever()
		and not restored.run.channel.warning, "Nach Torbesuch und Laden bleibt die Rinne kalt")


func _gate(value: int, completed: bool, generator := Dungeon.VERSION) -> Journey:
	var trip := Journey.new(value)
	trip.choose_calling("sentinel")
	trip.completed = completed
	trip.depart(generator)
	for state in trip.run.floors:
		state.visited.assign([Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT])
	trip.run.depth = 2
	trip.run.restore(Dungeon.EXIT, trip.run.visited, true, 130)
	return trip


func _roll(run: Descent) -> Array:
	var item := run._reward()
	return [item.id, item.affix, item.bonus] if item else []


func _gate_guards(check: Callable) -> void:
	var variants := {}
	for value in 128:
		var first := _gate(value, false).run
		var trip := _gate(value, true)
		var run := trip.run
		var guard := run.game.enemies[0]
		var form := guard.resonance
		if form not in ["step", "hollow"]:
			check.call(false, "Die erste Wache am Glockentor trägt eine Eigenschaft")
			return
		variants[guard.kind + form] = true
		check.call(first._roster() == run._roster() and first.game.enemies[0].resonance.is_empty()
			and run.game.enemies[1].resonance.is_empty() and run._waves.size() == 2,
			"Nur die erste Skelettwache nach dem Abschluss ändert sich · %d" % value)
		var loaded := Checkpoint.decode(Checkpoint.encode(trip))
		check.call(loaded and loaded.run.game.enemies[0].resonance == form
			and _roll(loaded.run) == _roll(first) and _roll(run) == _roll(first),
			"Laden erhält die Eigenschaft und den ursprünglichen Beutewurf · %d" % value)
		run._wave = 1
		run._setup_wave()
		check.call(run.game.enemies.all(func(foe): return foe.resonance.is_empty()),
			"Die zweite Gruppe erhält keinen Nachschlag · %d" % value)
	check.call(variants.size() == 6, "Beide Eigenschaften kommen mit allen drei Waffen vor")
	for generator in range(1, 6):
		var old := _gate(1873, true, generator)
		var saved := Checkpoint.decode(Checkpoint.encode(old))
		check.call(saved and saved.run.game.enemies[0].resonance.is_empty(), "Alte Karten bleiben unverändert")
	var run := _gate(1873, true).run
	for depth in 2:
		run.depth = depth
		run.restore(Dungeon.EXIT, [], true, 130)
		check.call(run.game.enemies[0].resonance.is_empty(), "Am Schacht bleibt die Wache unverändert")


func _gate_squads(check: Callable) -> void:
	var groups := {}
	var separated := true
	var replay := true
	for value in 128:
		var trip := _gate(value, false)
		var run := trip.run
		var old := _gate(value, false, 6).run
		var original := old._waves
		var roster := run._waves
		var loaded := Checkpoint.decode(Checkpoint.encode(trip))
		replay = replay and loaded and loaded.run._waves == roster and _roll(loaded.run) == _roll(run)
		# Generator 7 änderte die Wachen, erst Generator 8 auch die Waffenzusätze.
		var previous := _gate(value, false, 7).run
		replay = replay and previous._waves == roster and _roll(old) == _roll(previous)
		replay = replay and _roll(old).is_empty() == _roll(run).is_empty()
		replay = replay and original[0] == roster[0] and original[1] == [roster[1][0], "vampire"]
		groups[roster[1].slice(1)] = true
		run._wave = 1
		run._setup_wave()
		var game := run.game
		for i in game.enemies.size():
			var foe := game.enemies[i]
			separated = separated and not game.room.path(game.hero_pos, foe.pos).is_empty()
			for j in i:
				separated = separated and foe.pos.distance_to(game.enemies[j].pos) >= 2.0
		if game.enemies.size() == 3:
			_crossfire_escape(run, check)
	check.call(groups.size() == 3 and groups.has(["hound"]) and groups.has(["lancer"])
		and groups.has(["lancer", "archer"]), "Am Tor wechseln zwei Paare und ein Trio")
	check.call(replay and separated, "128 Seeds mit getrennten Startpunkten und stabiler Wache und Beute")
	for value in [13, 1873, 29]:
		for rear_first in [false, true]:
			var attempt := _gate(value, false).run
			check.call(Pilgrim.fight(attempt, rear_first), "Beide Zielreihenfolgen sind spielbar · %d" % value)
		var trip := _gate(value, false)
		var run := trip.run
		run.skills.gain(Skills.MAX_XP - 1)
		run.inventory.gold = Inventory.MAX_GOLD - 2
		var safe := Checkpoint.encode(trip)
		var award := _roll(run)
		if value == 29:
			check.call(award.is_empty(), "Auch das Trio kann ohne Bodenfund enden")
		var victories := []
		run.victory.connect(func(gold, xp, _detail): victories.append([gold, xp]))
		for wave in run._waves:
			check.call(victories.is_empty() and run.guarded(), "Vor der letzten Gruppe keine Prämie")
			run.game._reinforce(1.0)
			for i in run.game.enemies.size():
				run.game.hero_pos = run.game.warden_pos
				run.game.warden.hp = 1
				run.skills.reset()
				check.call(run.cast().is_empty(), "Gruppenmitglied besiegt")
			for tick in 68:
				run.advance(Pilgrim.STEP)
		var drops := run.ground().keys()
		check.call(victories == [[2, 1]] and drops.size() == int(not award.is_empty()),
			"Eine gedeckelte Raumprämie und höchstens ein Fund")
		# Für den Vergleich beim zweiten Besuch bleibt eine gewürfelte Flasche liegen.
		run.auto_supplies = false
		check.call(Pilgrim.visit(run, Dungeon.HUB) and Pilgrim.visit(run, Dungeon.EXIT)
			and not run.guarded() and victories.size() == 1 and run.ground().keys() == drops,
			"Bei erneutem Besuch bleibt auch ein leerer Wurf leer")
		var restart := Checkpoint.decode(safe)
		check.call(restart and restart.run._waves == run._roster() and restart.run._wave == 0
			and restart.run.guarded(), "Neustart beginnt mit der ersten Gruppe und demselben Aufgebot")


func _crossfire_escape(run: Descent, check: Callable) -> void:
	var game := run.game
	game.hero_pos = Vector2.ZERO
	game.enemies[0].pos = Vector2(-1, -6)
	var spear := game.enemies[1]
	spear.pos = Vector2(0, -2.35)
	var bow := game.enemies[2]
	bow.pos = Vector2(1.7, -3.2)
	var hp := game.hero.hp
	# Erst nach 0,35 s reagieren. Zu Fuß reicht ein einzelner Klick.
	for tick in 21:
		run.advance(Pilgrim.STEP)
	var escape := Vector2.LEFT * 1.8
	check.call(spear.threatens(game.hero_pos, game.room) and not bow.contains(game.hero_pos)
		and bow.fighter.phase == Fighter.Phase.WINDUP and not spear.contains(escape)
		and not bow.contains(escape) and run.move_to(escape),
		"Der zweite Angriff sperrt eine Flanke, ein gemeinsamer Ausweg bleibt frei")
	for tick in 41:
		run.advance(Pilgrim.STEP)
	check.call(game.hero_pos.is_equal_approx(escape) and game.hero.hp == hp,
		"Die Eisenwacht entkommt beiden Angriffen zu Fuß")


func _escape(check: Callable) -> void:
	for value in 128:
		var run := _gate(value, true).run
		var game := run.game
		var foe := game.enemies[0]
		game.hero_pos = Vector2.UP * 1.7
		foe.pos = Vector2.ZERO
		run.advance(foe.fighter.windup)
		var hp := game.hero.hp
		var exit := Vector2.UP * 3.2 if foe.resonance == "step" else Vector2.UP
		check.call(game.hero.pace == 0.9 and run.move_to(exit),
			"Freier Ausweichweg für die Eisenwacht · %d" % value)
		for tick in 51:
			run.advance(Pilgrim.STEP)
		check.call(game.hero_pos.is_equal_approx(exit) and game.hero.hp == hp and foe.aftershock == 0.0,
			"Die Eisenwacht erreicht zu Fuß den sicheren Ort · %d" % value)


func _gate_timing(check: Callable) -> void:
	for rest in [0.4, 0.1]:
		var gate := _gate(1872, true).run
		gate.game.hero_pos = Vector2.UP
		gate.game.warden_pos = Vector2.ZERO
		gate.advance(gate.game.warden.windup - rest)
		check.call(gate.game.parry(), "Beide Paraden am Tor sind möglich")
		gate.advance(rest)
		check.call(gate.game.hero.counter and gate.game.enemies[0].aftershock == 0.0,
			"Auch die perfekte Parade verhindert den Nachschlag")
	for value in [1872, 1873]:
		var run := _gate(value, true).run
		var game := run.game
		game.hero_pos = Vector2.UP * 1.7
		game.warden_pos = Vector2.ZERO
		run.advance(game.warden.windup + 0.84)
		var hp := game.hero.hp
		var exit := Vector2.UP * 3.2
		run.move_to(exit)
		run.advance(0.5)
		check.call(game.hero.hp == hp - 9 and game.hero_pos.is_equal_approx(exit),
			"Zehn Millisekunden vor dem Nachschlag ist der Laufbefehl zu spät")
		run = _gate(value, true).run
		var gold := run.inventory.gold
		check.call(Pilgrim.fight(run) and run.inventory.gold == gold + 16 and run.skills.xp == 100
			and Pilgrim.visit(run, Dungeon.CHAMBER) and run.completed and not run.guarded(),
			"Eine Raumprämie für beide Paare, der Erzgießer bleibt besiegt")


func _last_blast(check: Callable) -> void:
	var run := Descent.new(1873)
	run.depth = 2
	run.restore(Dungeon.ENTRY, [], true, 100)
	var fire := run.game.powder
	if not fire:
		return
	var gold := run.inventory.gold
	run._waves = [["stalker"]]
	run.game.hero.hp = 8
	run.game.warden.hp = 24
	run.game.warden_pos = fire.POINTS[0]
	run.game.hero_pos = run.game.warden_pos + Vector2.LEFT
	fire.light(0)
	fire.advance(0.99, run.game)
	run.advance(0.01)
	check.call(run.finished() and run.game.warden.hp == 0 and run.inventory.gold == gold,
		"Gleichzeitiger Tod durch Pulver beendet den Lauf ohne Siegprämie")


func _arena(check: Callable) -> void:
	for wave in [9, 10, 11, 15]:
		var trial := Journey.new(1873)
		trial.enter_arena(wave)
		var match_run := trial.run
		for i in 200:
			match_run.advance(1.0 / 60.0)
		var limit := 1 if wave % 5 == 0 else (11 if wave == 9 else 14)
		check.call(match_run.game.living() == limit and (wave != 11 or match_run.game.reserve == 12),
			"Volle Arena vor dem ersten Sieg · Welle %d" % wave)
	var trip := Journey.new(1873)
	var before := Checkpoint.encode(trip)
	check.call(trip.enter_arena() and not trip.enter_arena(), "Nur ein Ansturm zur selben Zeit")
	var run := trip.run
	var bosses := 0
	var largest := 0
	var active := 0
	for wave in range(1, 101):
		var game := run.game
		var arena := run.arena
		var boss := wave % 5 == 0
		if boss:
			bosses += 1
		var gold := trip.inventory.gold
		var valid: bool = arena.wave == wave and arena.boss() == boss and run.connections().is_empty()
		var count: int = arena.total()
		if wave <= 4:
			valid = valid and count == 4 + 2 * wave
		var seen := 0
		for group in 40:
			if arena.resting:
				break
			var living := 0
			for enemy in game.enemies:
				if enemy.fighter.hp > 0:
					living += 1
					valid = valid and not game.room.path(game.hero_pos, enemy.pos).is_empty()
					valid = valid and enemy.kind == arena.kind(seen)
					seen += 1
					enemy.fighter.take_damage(99999)
			active = maxi(active, living)
			if game.reserve > 0:
				valid = valid and run.guarded()
			run.advance(0.95)
		valid = valid and seen == count and arena.resting and not run.guarded() and trip.inventory.gold > gold
		check.call(valid, "Alle Gruppen erreichbar und einmal bezahlt · Welle %d" % wave)
		if not valid:
			return
		var paid := trip.inventory.gold
		run.advance(2.0)
		var data := Checkpoint.encode(trip)
		largest = maxi(largest, JSON.stringify(data).length())
		var again := Checkpoint.decode(data)
		check.call(again and again.run.arena.resting and again.inventory.gold == paid
			and again.run.ground().size() == (1 if boss else 0), "Laden nach der Auszahlung · %d" % wave)
		if wave < 100:
			trip.skills.mana = 70
			game.hero.hp = 1
			check.call(run.next_wave(true) and not run.next_wave(true) and trip.skills.mana == 85
				and run.game.hero.hp == run.game.hero.max_hp and trip.skills.energy == Skills.MAX_ENERGY,
				"Einmalige Erholung für Welle %d" % (wave + 1))
	check.call(bosses == 20 and active <= 14 and largest < 4096,
		"100 Wellen, 20 Bosse, höchstens 14 aktive Gegner, kompakter Spielstand")
	check.call(trip.leave_arena(true) and trip.run == null, "Freiwilliger Ausstieg")
	before.gold = trip.inventory.gold
	check.call(Checkpoint.encode(trip) == before, "Dorf und nächster Abstieg bleiben unverändert")


func _arrivals(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.enter_arena(21)
	var run := trip.run
	var game := run.game
	var arena := run.arena
	var reserve := game.reserve
	run.advance(0.01)
	var announced := arena.arrivals.duplicate()
	check.call(not announced.is_empty() and not trip.leave_arena(true), "Ankündigung während der laufenden Welle")
	run.advance(0.89)
	check.call(game.reserve == reserve, "Keine Verstärkung vor Ablauf der Wartezeit")
	game.hero_pos = announced[0]
	run.advance(0.02)
	var safe := true
	for foe in game.enemies.slice(7):
		safe = safe and foe.pos in announced and foe.pos.distance_to(game.hero_pos) >= 3.0
	check.call(safe and game.reserve < reserve and game.enemies.size() <= arena.CAP,
		"Nur angekündigte, immer noch sichere Punkte bei höchstens 14 Angreifern")
