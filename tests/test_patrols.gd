extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	_repeated(check)
	_crossing(check)
	_blocked(check)
	_encounters(check)
	_actions(check)
	_quiet(check)
	_regions(check)
	_narrow_paths(check)
	await _scene(check)


func _junction(value := 1873) -> Journey:
	var trip := Journey.new(value)
	trip.depart(Dungeon.LARGE_ROOMS)
	trip.run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	return trip


func _wait(run: Descent, seconds: float) -> void:
	for i in roundi(seconds * 60):
		run.advance(Pilgrim.STEP)


func _repeated(check: Callable) -> void:
	var trip := _junction()
	var run := trip.run
	var gold := trip.inventory.gold
	var xp := trip.skills.xp
	var wins := []
	run.victory.connect(func(_gold, _xp, _text): wins.append(true))
	var previous := []
	var start := run.game.hero_pos
	for round_index in 3:
		run.game.hero_pos = start
		_wait(run, 3.05 if round_index == 0 else 5.05)
		var points := run.game.enemies.map(func(foe): return foe.pos)
		check.call(run.fighting() and run.patrol.active and points.size() == 6 and points != previous,
			"Sechs Gegner erscheinen ohne Vorlauf aus wechselnden Richtungen")
		for i in points.size():
			var point: Vector2 = points[i]
			check.call(run.game.enemies[i].emergence > 0 and point.distance_to(run.game.hero_pos) >= 3.0
				and run.game.room.can_step(run.game.hero_pos, point)
				and points.slice(0, i).all(func(other): return point.distance_to(other) >= 2.0),
				"Freier, erreichbarer Platz mit Abstand zum Pilger und zum Trupp")
		previous = points
		check.call(run.floors[0].corners.is_empty(), "Der Trupp verbraucht kein Versteck")
		check.call(Pilgrim.fight(run), "Streiftrupp mit der Startwaffe besiegbar")
		check.call(wins.is_empty() and trip.inventory.gold == gold and trip.skills.xp == xp
			and run.ground().is_empty(),
			"Keine doppelte Prämie")
		check.call(Checkpoint.decode(Checkpoint.encode(trip)) != null, "Nach jedem Sieg ist der Raum ladbar")


func _crossing(check: Callable) -> void:
	var run := _junction().run
	check.call(run.travel(Dungeon.EXIT), "Freier Weg zum Schacht")
	_wait(run, 3.1)
	check.call(run.fighting() and not run.game.route.is_empty(), "Der Trupp erscheint auf dem Weg zum Schacht")
	var direction := run.game.hero_pos.direction_to(run.threshold(Dungeon.EXIT))
	check.call(run.game.enemies.any(func(foe): return direction.dot(foe.pos - run.game.hero_pos) > 0),
		"Ein Streiftrupp ist auch beim Durchlaufen auf der vorderen Flanke zu sehen")
	_wait(run, 3.1)
	check.call(run.current == Dungeon.EXIT and not run.fighting() and run.game.enemies.size() == 1,
		"Ein laufender Wechsel endet vor der regulären Schachtwache")
	run = _junction().run
	run.game.hero.hp = 63
	_wait(run, 4.2)
	check.call(run.fighting() and run.game.hero.hp == 63, "Der Trupp erfrischt den Pilger nicht")
	check.call(run.fighting() and Pilgrim.visit(run, Dungeon.ENTRY), "Auch nach dem Auftauchen ist Rückzug möglich")
	check.call(not run.fighting() and not run.patrol.active,
		"Keine Verfolger im nächsten Raum")


func _blocked(check: Callable) -> void:
	var run := _junction().run
	var replay := _junction().run
	_wait(run, 3.1)
	_wait(replay, 3.1)
	var points := run.game.enemies.map(func(foe): return foe.pos)
	check.call(points == replay.game.enemies.map(func(foe): return foe.pos),
		"Gleicher Seed und Weg wählen dieselben Zugänge")
	var blocked := _junction().run
	blocked.containers.append_array(points)
	_wait(blocked, 3.1)
	check.call(blocked.fighting() and blocked.game.enemies.all(func(foe): return foe.pos not in points),
		"Ein Trupp weicht besetzten Stellen aus")


func _encounters(check: Callable) -> void:
	var run := _junction().run
	_wait(run, 2.9)
	var corner := run.game.room.bounds.position + Vector2.ONE
	run.game.hero_pos = corner
	_wait(run, 1.5)
	check.call(not run.patrol.active and run.game.ambushed and not run.exits_open()
		and run.game.enemies.size() == 2, "Ein Eckhinterhalt hat Vorrang vor dem Trupp")
	run = _junction().run
	_wait(run, 4.2)
	var foe := run.game.enemies[0]
	run.game.hero_pos = corner
	run.advance(Pilgrim.STEP)
	check.call(run.game.enemies.size() == 8 and run.game.enemies[0] == foe and not run.patrol.active
		and not run.travel(Dungeon.ENTRY), "Verfolger bleiben beim Eckhinterhalt erhalten, die Tür schließt")
	run = _junction().run
	_wait(run, 4.2)
	run.game.hero.hp = 1
	_wait(run, 30)
	check.call(run.finished() and run.game.hero.hp == 0 and run.game.enemies.size() == 6,
		"Der Trupp greift an und nach einer Niederlage kommt kein weiterer")


func _actions(check: Callable) -> void:
	var trip := _junction()
	var run := trip.run
	_wait(run, 2.9)
	check.call(run.read_inscription(), "Die Inschrift bleibt vor dem Erscheinen anwählbar")
	for i in 600:
		run.advance(Pilgrim.STEP)
		if not run.inscriptions.is_empty():
			break
	check.call(not run.fighting() and run.inscriptions == ["ladle"],
		"Ein angefangener Weg zur Inschrift wird nicht unterbrochen")
	run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	_wait(run, 25.0)
	check.call(not run.guarded(), "Ungestört am Rätsel arbeiten")
	run = _junction().run
	run.game.steering = true
	var target := run.threshold(Dungeon.EXIT)
	for i in 252:
		run.game.steer(target, Pilgrim.STEP)
		run.advance(Pilgrim.STEP)
	check.call(run.fighting() and run.game.steering and run.game.holding and not run.game.route.is_empty(),
		"Die gehaltene Maustaste steuert den Pilger auch beim Auftauchen")


func _quiet(check: Callable) -> void:
	var run := Descent.new(1873)
	_wait(run, 15.0)
	check.call(run.game.enemies.size() == 6 and not run.fighting(), "Kein Trupp vor der wartenden Eingangswache")
	check.call(Pilgrim.fight(run), "Zunächst die Eingangshorde besiegen")
	var gold := run.inventory.gold
	var items := run.ground().keys()
	_wait(run, 4.9)
	check.call(not run.guarded(), "Nach dem Raumkampf bleibt Zeit zum Sammeln")
	_wait(run, 1.4)
	check.call(run.fighting() and Pilgrim.fight(run) and run.inventory.gold == gold and run.ground().keys() == items,
		"Später erscheint eine weitere Gruppe, der ursprüngliche Fund bleibt einmalig")
	var old := Journey.new(42)
	old.depart(10)
	old.run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	_wait(old.run, 15.0)
	check.call(not old.run.guarded(), "Begonnene alte Abstiege behalten ihre Begegnungen")
	var arena := Journey.new(13)
	arena.enter_arena(4, true)
	_wait(arena.run, 15.0)
	check.call(not arena.run.guarded() and arena.run.arena.resting, "Die Wellenpause in der Arena bleibt sicher")
	run.depth = 2
	run.completed = true
	run.restore(Dungeon.CHAMBER, [Dungeon.CHAMBER], false, 100)
	_wait(run, 15.0)
	check.call(not run.guarded(), "In der befreiten Glockenkammer herrscht Ruhe")


func _regions(check: Callable) -> void:
	for region: String in ["fen", "frost", "grove", "mill"]:
		var run := Descent.new(13, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.LARGE_ROOMS, region)
		run.restore(Dungeon.HUB, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
		_wait(run, 4.2)
		check.call(run.fighting() and run.game.enemies.all(func(foe):
			return foe.kind in run._ambushers() and run.game.room.can_step(run.game.hero_pos, foe.pos)),
			"Einheimische Gegner bleiben auf trockenem Grund im Gebiet " + region)


func _narrow_paths(check: Callable) -> void:
	var run := Descent.new(38, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.VERSION, Dungeon.Mill.ID)
	run.plan.set_bank(Dungeon.Mill.WEST)
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT], false, 100)
	_narrow_site(run, Vector2(-4.93, 2.51), check)
	run = Descent.new(263, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.VERSION, "grove")
	run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	_narrow_site(run, Vector2(-7.81, -1.21), check)


func _narrow_site(run: Descent, point: Vector2, check: Callable) -> void:
	check.call(not run.game.room.path(run.game.hero_pos, point).is_empty(), "Engstelle erreichbar in " + run.plan.expedition)
	run.game.hero_pos = point
	_wait(run, 5.1)
	check.call(run.fighting() and run.game.enemies.all(func(foe):
		return (foe.pos.distance_to(point) >= 3.0
			and run.game.room.can_step(point, foe.pos))),
		"Freie Zugänge an der Engstelle in " + run.plan.expedition)


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-patrol-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	viewport.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey = _junction()
	scene._begin()
	scene._save()
	var before := FileAccess.get_file_as_string(path)
	scene._physics_process(2.0)
	scene._open_pause()
	scene._physics_process(12.0)
	scene.pause_menu.close()
	scene._physics_process(0.9)
	check.call(not scene.descent.guarded(), "Die Pause hält den Streiftrupp an")
	scene._physics_process(0.25)
	scene.game.hero.hp -= 1
	scene._save()
	await tree.process_frame
	await tree.process_frame
	var hud := scene.get_node("HUD")
	scene._overview = 1.0
	scene._resize()
	scene._update_view(0.0)
	var door: Vector2 = hud._screen(scene.descent.threshold(Dungeon.EXIT))
	check.call(scene.descent.fighting() and scene._figures.size() == 6 and scene.warden.visible
		and scene.warden.position.y < 0 and hud.target_at(door) == Dungeon.EXIT
		and not before.is_empty() and FileAccess.get_file_as_string(path) == before,
		"Figuren steigen sichtbar auf, der Durchgang und der sichere Spielstand bleiben erhalten")
	if hud.target_at(door) == Dungeon.EXIT:
		_click(viewport, door)
		scene._overview = 0.0
		scene._resize()
		for tick in 600:
			scene._physics_process(Pilgrim.STEP)
			if scene.descent.current == Dungeon.EXIT:
				break
		await tree.process_frame
		await tree.process_frame
		var saved := Checkpoint.decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
		check.call(saved and saved.run and saved.run.current == Dungeon.EXIT and saved.run.guarded()
			and not saved.run.fighting() and not saved.run.patrol.active,
			"Nach der Flucht ist der Schacht mit seiner regulären Wache gespeichert")
		if hud._distant_enemies.has(0):
			_click(viewport, hud._distant_enemies[0].get_center())
		check.call(scene.game.attacking and scene.game.target_index == 0,
			"Ein Klick auf den Lebensbalken erreicht die Wache außerhalb des Bildes")
	scene.sound.stop()
	viewport.queue_free()
	await tree.process_frame
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _click(viewport: SubViewport, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	viewport.push_input(event, true)
	event.pressed = false
	viewport.push_input(event, true)
