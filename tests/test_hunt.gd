extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = Descent.Dungeon
const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")


func run(check: Callable) -> void:
	_pressure(check)
	_rats(check)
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
		var old := Dungeon.new(1873, (n - 1) % 4, Dungeon.OPEN, "", n)
		var before := old.room(old.reach_index())
		var expected := 0
		for pack in Descent.Hunt.new(before).packs:
			expected += pack.kinds.size()
		expected = roundi(1.5 * expected) + roundi(1.5 * Descent.Finale.new(before.reach, Vector2.ZERO).total)
		var total := Descent.Finale.new(hall.reach, Vector2.ZERO).total
		for index in range(0, 12, 2):
			var count := 0
			for wave in Descent.ShaftWaves.new(n, index, 1873).groups:
				count += wave.kinds.size()
			expected += roundi(1.5 * count)
			for wave in Descent.ShaftWaves.new(n, index, 1873, true).groups:
				total += wave.kinds.size()
		for pack in a.packs:
			total += pack.kinds.size()
			check.call(hall.walkable(pack.at), "Erreichbarer Posten %d" % n)
		if n in [1, 20, 40]:
			print("Ebene ", n, " · ", total, " feste Wachen, Rudel und Finale")
		check.call(total == expected, "Besetzung der Ebene %d mit Rundung je Raum" % n)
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
	_distribution(check)
	_retreat(check)
	_visible_posts(check)


func _rats(check: Callable) -> void:
	var run := Descent.new(1873, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.VERSION, "", null, 2)
	run.depth = 1
	run.restore(run.plan.reach_index(), [0], false, 100)
	var pack := run.hunt.packs[9]
	run.game.hero.health_floor = 1
	run.game.hero_pos = pack.at + Vector2.RIGHT * 10
	run.game.move_to(pack.at)
	for step in 120:
		run.advance(1.0 / 60)
	var posts := run.hunt.posts(9)
	var outer := posts.filter(func(p): return p.distance_to(pack.at) >= 5 and run.game.room.can_step(pack.at, p))
	check.call(posts.size() == 14 and outer.size() >= 8, "Das Rudel steht verteilt auf erreichbaren Außenposten")
	check.call(run.shaft_floor() == 6 and pack.kinds.size() == 84 and run.game.living() == 14,
		"Mäusegänge mit 14 aktiven Verfolgern")
	run.hunt.wake(8)
	for step in 10:
		run.advance(0.4)
	check.call(run.game.living() == 14, "Ein zweites Rudel überschreitet die gemeinsame Grenze nicht")
	var ids := {}
	var peak := 0
	for tick in 60:
		peak = maxi(peak, run.game.living())
		for foe in run.game.enemies:
			if foe.pack == 9:
				ids[foe.serial] = true
			if foe.fighter.hp:
				foe.fighter.take_damage(999)
		run.advance(0.4)
		if not run.guarded():
			break
	check.call(peak == 14 and ids.size() == 84 and not run.guarded(),
		"Auch zusammen mit dem Nachbarrudel kommen alle 84 Gegner in kleineren Trupps an")


func _pressure(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.HUB, [0], false, 100)
	var game := run.game
	game.hero_pos = Vector2(-48, -12)
	var posts := [game.hero_pos + Vector2.LEFT * 1.4, game.hero_pos + Vector2.RIGHT * 1.4]
	var kinds := ["skeleton_pike", "skeleton_pike"]
	for i in 6:
		kinds.append("skeleton_sword")
		posts.append(game.hero_pos + Vector2(i * 1.5 - 4, 6))
	game.setup(kinds, Vector2.ZERO, posts)
	var first := game.enemies[1]
	var second := game.enemies[0]
	first.begin_attack(game.hero_pos, game.hero_pos, game.room)
	first.fighter.advance_attack(0.55, null, false)
	game._prepare_enemies(0.01)
	check.call(second.fighter.phase == second.Fighter.Phase.IDLE, "Kein zweiter Schlag innerhalb von 0,65 s")
	first.fighter.advance_attack(0.15, null, false)
	game._prepare_enemies(0.01)
	check.call(second.fighter.phase == second.Fighter.Phase.WINDUP and game.parry_target() == 1,
		"Zweite Flanke holt aus, der frühere Einschlag bleibt parierbar")
	first.fighter.interrupt()
	check.call(game.parry_target() == 0, "Nach Unterbrechung rückt der andere Angreifer nach")
	second.fighter.advance_attack(0.7, null, false)
	first.fighter.phase = first.Fighter.Phase.IDLE
	var trapped := game.hero_pos - Vector2(2.5, 0.45)
	var open_floor := game.room.bounds
	game.room.bounds = Rect2(trapped, Vector2(5, 0.9))
	game._prepare_enemies(0.01)
	check.call(first.fighter.phase == first.Fighter.Phase.IDLE, "Im schmalen Gang bleibt der zweite Angriff aus")
	game.room.bounds = open_floor
	second.fighter.advance_attack(0.4, null, false)
	game._prepare_enemies(0.01)
	check.call(first.fighter.phase == first.Fighter.Phase.WINDUP, "Der nächste Hieb beginnt in der Erholung")


func _distribution(check: Callable) -> void:
	for seed_value in [42, 1873, 32107]:
		_pack(check, seed_value)


func _pack(check: Callable, value: int) -> void:
	var run := Descent.new(value)
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	var game := run.game
	var hunt := run.hunt
	game.hero_pos = hunt.packs[0].at
	var total: int = hunt.packs[0].kinds.size()
	var posts := hunt.posts(0)
	var first := roundi(total * 0.6)
	check.call(posts.size() == first,
		"Die wartenden Gegner haben vor dem Alarm feste Plätze")
	var rising := 0
	for tick in 80:
		var before := game.living()
		run.advance(0.01)
		for i in range(before, game.living()):
			rising += int(game.enemies[i].emergence > 0)
	check.call(game.living() == first and rising == 0 and hunt.reserves() == total - first,
		"Vor dem ersten Sieg bleibt die Ablösung in der Reserve")
	for foe in game.enemies:
		foe.fighter.take_damage(999)
	for step in 3:
		run.advance(0.36)
	check.call(game.enemies.size() == total and game.living() == total - first,
		"Die übrigen Wachen übernehmen das Revier")


func _retreat(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	var site: Vector2 = run.hunt.packs[0].at
	var total: int = run.hunt.packs[0].kinds.size()
	run.game.hero_pos = site
	run.advance(0.1)
	var fallen := run.game.enemies[0].serial
	run.game.enemies[0].fighter.take_damage(999)
	run._enter(Dungeon.ENTRY, Dungeon.START, run.game.hero)
	var saved := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(JSON.parse_string(JSON.stringify(saved)))
	check.call(restored != null, "Ein Rückzug mit Teilsieg bleibt ladbar")
	if not restored:
		return
	run = restored.run
	run._enter(Dungeon.HUB, site, run.game.hero)
	for tick in 3:
		run.advance(0.4)
	check.call(run.game.living() + run.hunt.reserves() == total - 1
		and run.game.enemies.all(func(foe): return foe.serial != fallen),
		"Nach einem Rückzug bleiben nur die Überlebenden des Rudels")
	for invalid in [[-1], [total], [fallen, fallen], [0.5], "0"]:
		saved.level.floors[0].reach.fallen = invalid
		check.call(Checkpoint.decode(saved) == null, "Ungültige Gegnerkennung wird abgelehnt")


func _visible_posts(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	var road := preload("res://art/road.gd").new()
	road.build(run.hunt)
	var pack := run.hunt.packs[0]
	run.game.hero_pos = pack.at
	road.sync(run, 0)
	var count := roundi(pack.kinds.size() * 0.6)
	for j in count:
		var figure = road.sentries.get(Vector2i(0, j))
		check.call(figure and figure.visible and figure.kind == pack.kinds[j],
			"Jede wartende Wache ist vor dem ersten Angriff sichtbar")
	var tree: SceneTree = Engine.get_main_loop()
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	var second := road.sentries[Vector2i(0, 1)]
	var point := second.position + Vector3.UP * 0.6
	camera.look_at_from_position(point + Vector3(0, 10, 4), point)
	var scene := {"descent": run, "game": run.game, "camera": camera}
	check.call(road.select(scene, camera.unproject_position(point)) and run.game.target_index == 1,
		"Ein Klick auf die zweite Wache greift genau diese an")
	camera.free()
	run.advance(0.36)
	road.sync(run, 0.01)
	check.call(road.sentries.keys().all(func(key): return key.x != 0),
		"Die aktiven Kämpfer ersetzen ihre wartenden Figuren")
	road.free()


func _returning_packs(check: Callable) -> void:
	for seed_value in [42, 1873, 32107]:
		var run := Descent.new(seed_value)
		run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 90)
		var game := run.game
		var road := game.room.reach
		road.cleared = (1 << (15 + road.elites())) - 1
		road.prizes = ((1 << (14 + road.elites())) - 1) & ~16383
		var cleared := road.cleared
		for i in [4, 3, 4]:
			game.hero_pos = road.centers[i]
			run.advance(10.0)
			check.call(not game.living() and run.exits_open() and not run.fighting()
				and road.cleared == cleared and game.hero.hp == 90 and run.ground().is_empty(),
				"Geräumte Bezirke bleiben auch nach längerem Warten frei")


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
		check.call(alive <= 14 and (step != 0 or game.active_limit == 14), "Gemeinsame Grenze für alle Rudel")
		if ids.size() == 600:
			break
	check.call(ids.size() == 600 and game.scored_ids.size() == 600 and not game.living(), "600 verschiedene besiegbare Gegner")
