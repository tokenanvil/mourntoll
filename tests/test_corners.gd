extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
	_explore(check)
	_active_wave(check)
	_intermission(check)
	_boss(check)
	_stairs(check)
	_regions(check)
	await _scene(check)


func _explore(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart(Dungeon.LARGE_ROOMS)
	var run := trip.run
	run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	var room := run.game.room
	var corner := room.bounds.position + Vector2.ONE
	var gold := run.inventory.gold
	var xp := run.skills.xp
	var wins := []
	run.victory.connect(func(_gold, _xp, _text): wins.append(true))
	check.call(run.move_to(corner), "Der Pilger kann die erste Ecke zu Fuß erreichen")
	run.advance(Pilgrim.STEP)
	check.call(not run.guarded(), "Ein Klick auf die Ecke allein löst keinen Hinterhalt aus")
	for i in 480:
		run.advance(Pilgrim.STEP)
		if run.guarded():
			break
	check.call(run.fighting() and run.game.enemies.size() == 2 and not run.travel(Dungeon.ENTRY)
		and trip.portal().is_empty() and trip.portal().is_empty(),
		"Der Hinterhalt sperrt die Ausgänge, das Zaubertor bleibt nutzbar")
	if not run.guarded():
		return
	var first := run.game.enemies[0]
	var second := run.game.enemies[1]
	check.call(first.pos.distance_to(second.pos) >= run.game.HORDE_SPACING,
		"Die beiden Gegner erscheinen mit Abstand zueinander")
	for foe in run.game.enemies:
		check.call(foe.emergence == 0 and foe.pos.distance_to(run.game.hero_pos) >= 2.5
			and room.can_step(run.game.hero_pos, foe.pos), "Die Kreaturen stehen sofort auf freiem Boden")
	run.advance(0.1)
	check.call(run.game.enemies.size() == 2 and run.game.enemies[0] == first,
		"Die gerade betretene Ecke ersetzt keine lebenden Gegner")
	check.call(Pilgrim.fight(run), "Der Hinterhalt ist mit der Startwaffe besiegbar")
	check.call(wins.is_empty() and run.inventory.gold == gold and run.skills.xp == xp
		and run.ground().is_empty(), "Ein Hinterhalt zahlt keine weitere Raumprämie aus")
	var saved := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(saved != null, "Nach dem Hinterhalt bleibt die Reise ladbar")
	if not saved:
		return
	run = saved.run
	run.game.hero_pos = corner
	run.advance(Pilgrim.STEP)
	check.call(not run.guarded(), "Die erste Ecke bleibt nach dem Laden frei")
	run.game.hero_pos = -corner
	run.advance(Pilgrim.STEP)
	check.call(run.fighting(), "Eine zweite Ecke desselben Raums hat eigene Gegner")


func _active_wave(check: Callable) -> void:
	var run := Descent.new(42)
	var game := run.game
	var original := game.enemies.duplicate()
	game.hero.hp = 63
	game.hero_pos = game.room.bounds.position + Vector2.ONE
	run.advance(Pilgrim.STEP)
	check.call(game.living() == 23 and not game.ambushed, "Die volle Eingangswache hält den Hinterhalt zurück")
	for foe in game.enemies.slice(-2):
		foe.fighter.take_damage(999)
	run.advance(Pilgrim.STEP)
	check.call(game.enemies.size() == original.size() + 2 and game.enemies[0] == original[0]
		and game.hero.hp == 63 and game.living() == 23 and game.reserve == 31,
		"Der Hinterhalt besetzt zwei freie Plätze ohne Heilung oder Wellenwechsel")
	run = Descent.new(42)
	run.depth = 1
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	game = run.game
	game.hero_pos = game.room.bounds.end - Vector2.ONE
	var gnome := game.chant_target()
	run.advance(Pilgrim.STEP)
	check.call(gnome != null and game.chant_target() == gnome and game.enemies.size() == 4,
		"Auch mit weiteren Gegnern schützt der Kantor seinen Gnom")


func _stairs(check: Callable) -> void:
	for seed_value in [13, 42, 1873]:
		var run := Descent.new(seed_value)
		run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
		run.game.hero_pos = run.plan.stairs(Dungeon.ENTRY)
		run.advance(Pilgrim.STEP)
		check.call(not run.guarded(), "Am Treppenabsatz wartet kein Hinterhalt für Seed %d" % seed_value)


func _intermission(check: Callable) -> void:
	var run := Descent.new(13)
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var game := run.game
	Pilgrim.gather_guards(game)
	check.call(run.cast().is_empty() and run._delay > 0, "Nach der ersten Wache folgt die Wellenpause")
	var corner := game.room.bounds.position + Vector2.ONE
	game.hero_pos = corner
	run.advance(0.1)
	game.hero_pos += Vector2.RIGHT * 4.5
	run.advance(0.91)
	check.call(game.enemies[0].kind == "mage" and game.enemies.size() == 3
		and game.enemies[1].pos.distance_to(corner) < 4.2 and game.enemies[2].pos.distance_to(corner) < 4.2,
		"Die in der Pause entdeckte Gruppe erscheint mit der Welle an der ursprünglichen Ecke")


func _boss(check: Callable) -> void:
	var run := Descent.new(13)
	run.depth = 2
	run.restore(Dungeon.CHAMBER, [], true, 100)
	var game := run.game
	var boss := game.warden
	game.hero_pos = game.room.bounds.end - Vector2.ONE
	run.advance(Pilgrim.STEP)
	run.attack(1)
	boss.take_damage(106)
	check.call(game.warden != boss and game.toll.busy(),
		"Auch beim Zielwechsel zum Hinterhalt löst der verletzte Erzgießer den Nachhall aus")
	boss.take_damage(200)
	check.call(not game.toll.busy() and run.guarded() and not run.completed,
		"Der Nachhall endet mit dem Erzgießer, seine Begleiter bleiben im Kampf")


func _regions(check: Callable) -> void:
	for region: String in ["", "fen", "frost", "grove", "mill"]:
		var run := Descent.new(13, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.VERSION, region)
		run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
		var room := run.game.room
		for side in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var point: Vector2 = side * (room.bounds.size * 0.5 - Vector2.ONE)
			if not room.walkable(point):
				continue
			run.game.hero_pos = point
			run.advance(Pilgrim.STEP)
			check.call(run.fighting() and run.game.enemies.all(func(foe):
				return room.can_step(point, foe.pos)), "Erreichbarer Hinterhalt bei %s in %s" % [point, region])
			if run.guarded():
				run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var path := "user://test-ambush-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene.descent.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	scene._begin()
	scene._save()
	var corner := scene.game.room.bounds.position + Vector2.ONE
	var before := FileAccess.get_file_as_string(path)
	var gold := scene.journey.inventory.gold
	scene.game.hero_pos = corner
	scene._physics_process(Pilgrim.STEP)
	scene._save()
	check.call(scene._figures.size() == 2 and scene.warden.visible and scene.warden.position.y >= 0
		and FileAccess.get_file_as_string(path) == before,
		"Der Gegner ist sofort sichtbar und der sichere Spielstand bleibt bestehen")
	scene.game.hero.take_damage(1000)
	scene._restart()
	scene.game.hero_pos = corner
	scene._physics_process(Pilgrim.STEP)
	check.call(scene.descent.fighting(), "Nach einer Niederlage kann die Gruppe erneut entdeckt werden")
	for foe in scene.game.enemies:
		foe.pos = corner + Vector2.RIGHT
		foe.fighter.hp = 1
	scene._cast()
	var saved := scene.store.read()
	check.call(not scene.descent.guarded() and saved and saved.run.floors[0].corners.get(Dungeon.ENTRY) == 1
		and saved.inventory.gold == gold, "Der sofortige Sieg mit Q sichert nur die erkundete Ecke")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
