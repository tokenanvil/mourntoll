extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Journey = preload("res://game/journey.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	_once(check)
	_crossing(check)
	_encounters(check)
	_actions(check)
	_quiet(check)
	_regions(check)
	await _scene(check)


func _junction(value := 1873) -> Journey:
	var trip := Journey.new(value)
	trip.depart(Dungeon.LARGE_ROOMS)
	trip.run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	return trip


func _wait(run: Descent, seconds: float) -> void:
	for i in roundi(seconds * 60):
		run.advance(Pilgrim.STEP)


func _once(check: Callable) -> void:
	var trip := _junction()
	var run := trip.run
	var game := run.game
	var gold := trip.inventory.gold
	var xp := trip.skills.xp
	var loot := run.ground().keys()
	var points := game.enemies.map(func(foe): return foe.pos)
	_wait(run, 15.0)
	check.call(not run.fighting() and run.exits_open() and game.living() == 4 and game.reserve == 2,
		"Vier von sechs Wachen warten ohne Zeitlimit im Durchgang")
	var replay := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(replay and replay.run.game.enemies.map(func(foe): return foe.pos) == points,
		"Beim Laden vor dem Kampf stehen dieselben Wachen an ihren Plätzen")
	for i in points.size():
		var point: Vector2 = points[i]
		check.call(not game.room.path(game.hero_pos, point).is_empty()
			and points.slice(0, i).all(func(other): return point.distance_to(other) >= 2.0),
			"Freier, erreichbarer Platz mit Abstand zum Trupp")
	game.alert_group()
	_wait(run, 0.45)
	check.call(game.living() == 6 and game.enemies.filter(func(e): return e.emergence > 0).size() == 2,
		"Erst bei Alarm steigen die beiden übrigen Wachen auf")
	check.call(Pilgrim.fight(run), "Streiftrupp mit der Startwaffe besiegbar")
	_wait(run, 30)
	check.call(not run.guarded() and trip.inventory.gold == gold and trip.skills.xp == xp
		and run.ground().keys() == loot and run.floors[0].corners.is_empty(),
		"Keine zweite Gruppe, keine doppelte Prämie, kein verbrauchtes Versteck")
	replay = Checkpoint.decode(Checkpoint.encode(trip))
	if replay:
		_wait(replay.run, 15)
	check.call(replay and not replay.run.guarded(), "Nach dem Laden bleibt der Durchgang frei")
	check.call(Pilgrim.visit(run, Dungeon.ENTRY) and Pilgrim.visit(run, Dungeon.HUB), "Hin- und Rückweg")
	_wait(run, 15)
	check.call(not run.guarded(), "Beim erneuten Betreten erscheint kein zweiter Trupp")


func _crossing(check: Callable) -> void:
	var run := _junction().run
	run.game.hero.hp = 63
	run.attack(0)
	_wait(run, 0.6)
	check.call(run.fighting() and run.game.hero.hp == 63, "Der Trupp erfrischt den Pilger nicht")
	check.call(Pilgrim.visit(run, Dungeon.ENTRY) and not run.guarded(), "Rückzug ohne Verfolger")
	check.call(Pilgrim.visit(run, Dungeon.HUB) and not run.guarded(), "Kein neuer Trupp nach der Flucht")


func _encounters(check: Callable) -> void:
	var run := _junction().run
	var foe := run.game.enemies[0]
	run.game.hero_pos = run.game.room.bounds.position + Vector2.ONE
	run.advance(Pilgrim.STEP)
	check.call(run.game.enemies.size() == 6 and run.game.enemies[0] == foe and run.game.ambushed
		and not run.travel(Dungeon.ENTRY), "Der Eckhinterhalt ergänzt die Wache und schließt die Türen")
	_wait(run, 0.6)
	check.call(run.game.enemies.size() == 8, "Auch mit Hinterhalt bleiben zwei Bodenplätze")
	run = _junction().run
	run.attack(0)
	run.game.hero.hp = 1
	_wait(run, 30)
	check.call(run.finished() and run.game.hero.hp == 0 and run.game.enemies.size() == 6,
		"Nach einer Niederlage kommt kein weiterer Trupp")


func _actions(check: Callable) -> void:
	var run := _junction().run
	check.call(run.read_inscription(), "Die Inschrift bleibt anwählbar")
	for i in 600:
		run.advance(Pilgrim.STEP)
		if not run.inscriptions.is_empty():
			break
	check.call(run.inscriptions == ["ladle"], "Die Inschrift ist auch mit Wachen erreichbar")
	run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	_wait(run, 25.0)
	check.call(not run.guarded(), "Ungestört am Rätsel arbeiten")
	run = _junction().run
	run.game.steering = true
	var target := run.threshold(Dungeon.EXIT)
	for i in 252:
		run.game.steer(target, Pilgrim.STEP)
		run.advance(Pilgrim.STEP)
	check.call(run.game.steering and run.game.holding and not run.game.route.is_empty(),
		"Die gehaltene Maustaste steuert den Pilger auch beim Auftauchen")


func _quiet(check: Callable) -> void:
	var run := Descent.new(1873)
	_wait(run, 15.0)
	check.call(run.game.enemies.size() == 25 and not run.fighting(), "Kein Trupp vor der wartenden Eingangswache")
	check.call(Pilgrim.fight(run), "Zunächst die Eingangshorde besiegen")
	var gold := run.inventory.gold
	var items := run.ground().keys()
	_wait(run, 4.9)
	check.call(not run.guarded(), "Nach dem Raumkampf bleibt Zeit zum Sammeln")
	_wait(run, 1.4)
	check.call(not run.guarded() and run.inventory.gold == gold and run.ground().keys() == items,
		"Die Halle bleibt geräumt und der ursprüngliche Fund bleibt einmalig")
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
		run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
		check.call(run.game.living() == (0 if region == "mill" else 4)
			and run.game.enemies.all(func(foe):
				return not foe.fighter.hp or (foe.kind in run._ambushers() and run.game.room.walkable(foe.pos))),
			"Einheimische Gegner bleiben auf trockenem Grund im Gebiet " + region)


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
	check.call(scene._figures.size() == 4 and scene.warden.visible and scene.warden.position.y >= 0,
		"Vier sichtbare Wachen vor dem ersten Angriff")
	scene.game.alert_group()
	scene._physics_process(0.2)
	scene._open_pause()
	scene._physics_process(12.0)
	scene.pause_menu.close()
	check.call(scene._figures.size() == 4, "Die Pause hält die beiden Nachzügler an")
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
		and scene._figures[-1].position.y < 0 and hud.target_at(door) == Dungeon.EXIT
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
			and not saved.run.fighting() and not saved.run.patrol,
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
