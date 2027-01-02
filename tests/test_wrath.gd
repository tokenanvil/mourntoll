extends RefCounted

const Descent = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	_rush(check)
	_series(check)
	var run := Descent.new(1873)
	var game := run.game
	var wrath = game.get("wrath")
	check.call(wrath != null, "Die Horde lädt den Glockenklang")
	if not wrath:
		return
	game.warden.take_damage(100)
	check.call(wrath.charge == 1 and not game.ring(), "Ein Abschuss reicht nicht")
	for tick in 186:
		run.advance(1.0 / 60)
	check.call(wrath.charge == 0, "Eine lange Pause beendet die Serie")
	for i in 8:
		game.warden.take_damage(100)
	game.warden_pos = game.hero_pos + Vector2.UP
	var near := game.warden
	var far
	for foe in game.enemies:
		if foe.fighter.hp > 0 and foe.fighter != near:
			far = foe.fighter
			# Auch die Nachzügler müssen für diese Probe im Wirkbereich sein.
			if foe.pos.distance_to(game.hero_pos) > wrath.radius:
				foe.pos = game.hero_pos + Vector2.UP * 8.0
	check.call(game.ring() and not game.ring(), "Acht schnelle Siege erlauben genau einen Schlag")
	run.advance(0.13)
	check.call(near.hp == 0 and far.hp > 0 and run.guarded(), "Die Welle trifft nahe Gegner zuerst")
	run.advance(1.3)
	run.advance(0.2)
	check.call(run.guarded() and wrath.charge == 0 and run.ground().is_empty()
		and run.skills.xp == 0, "Die Glocke lädt sich nicht selbst auf und überspringt keine Reserve")
	for step in 10:
		if not game.reserve:
			break
		for foe in game.enemies:
			foe.fighter.take_damage(999)
		run.advance(0.7)
	for foe in game.enemies:
		if foe.fighter.hp:
			foe.pos = game.hero_pos + Vector2.UP
	check.call(run.cast().is_empty() and not run.guarded() and game.enemies.size() == 54 and run.ground().size() == 1
		and run.skills.xp == 100, "Eine Prämie nach der letzten Ablösung")
	await _scene(check)


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-wrath-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	scene._save()
	scene.game.alert = true
	for tick in 60:
		scene._physics_process(1.0 / 60)
	for i in 8:
		scene.game.warden.take_damage(100)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_G
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = tree.root.size * 0.5
	click.pressed = true
	scene._quick(4)
	tree.root.push_input(click)
	scene._open_pause()
	tree.root.push_input(key)
	scene._physics_process(4.0)
	check.call(scene.game.wrath.charge == 8 and scene.game.streak == 8,
		"Pause verwirft den ersten Rechtsklick und hält den Blutrausch an")
	scene.pause_menu.close()
	scene._physics_process(0.4)
	tree.root.push_input(key)
	check.call(scene.game.wrath.charge == 8 and not scene.in_village(), "G hat keine Wirkung mehr")
	tree.root.push_input(click)
	click.double_click = true
	tree.root.push_input(click)
	scene._physics_process(0.08)
	check.call(scene.bursts.bell.visible and scene.game.wrath.charge == 0, "Rechter Doppelklick wirkt stumm")
	scene._physics_process(0.5)
	check.call(not scene.in_village() and scene.journey.skills.mana == 100,
		"Kein verzögerter Torzauber nach dem Doppelklick")
	scene._restart()
	check.call(not scene.bursts.bell.visible and scene.game.wrath.charge == 0
		and scene.game.streak == 0, "Neustart ohne Nachhall oder Blutrausch")
	var empty: Descent = scene.descent
	empty.restore(0, [0], false, 70)
	scene.game.wrath.charge = 8
	click.double_click = false
	tree.root.push_input(click)
	scene._physics_process(0.10)
	var hud := scene.get_node("HUD")
	hud._alerts.append(Rect2(scene._right_position - Vector2.ONE * 8, Vector2.ONE * 16))
	tree.root.push_input(click)
	check.call(scene.game.wrath.charge == 0 and not scene.descent.fighting(),
		"Die Glocke wirkt auch ohne Gegner, wenn eine Anzeige unter den zweiten Klick rückt")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _rush(check: Callable) -> void:
	var game := Descent.new(1873).game
	game._reinforce(3.0)
	for i in 8:
		game.warden.take_damage(999)
		check.call(game.rush_bonus() == (0 if i < 4 else 15), "Schwelle bei Sieg fünf")
	game.warden_pos = game.hero_pos + Vector2.UP
	check.call(game.ring() and game.rush_bonus() == 15, "Der Glockenklang lässt das Angriffstempo unverändert")
	game.advance(0.13)
	check.call(game.streak == 9 and game.wrath.charge == 0, "Nachhall erhöht nur die eigene Serie")
	game.warden.take_damage(999)
	check.call(game.streak == 10 and game.rush_bonus() == 30, "Zehn Siege bei laufendem Nachhall")
	game = Descent.new(1873).game
	game._reinforce(3.0)
	for i in 10:
		game.warden.take_damage(999)
	check.call(game.rush_bonus() == 30, "Beide Grenzen im selben Takt")
	game.advance(3.0)
	game.warden.take_damage(999)
	check.call(game.streak == 11 and game.rush_bonus() == 30, "Genau drei Sekunden verlängern noch")
	game.advance(3.0001)
	check.call(game.streak == 0 and game.rush_bonus() == 0, "Nach der Frist erlischt die ganze Serie")
	game.warden.take_damage(999)
	game.hero.take_damage(999)
	check.call(game.streak == 0, "Eine Niederlage beendet die Serie sofort")


func _series(check: Callable) -> void:
	var run := Descent.new(1873)
	run.restore(1, [0], false, 100)
	var game := run.game
	game.hero_pos = Vector2(0, 43)
	game.start_patrol(["archer"], [Vector2(1, 43)])
	game.road_pending = true
	for i in range(1, 105):
		game._add_enemy("archer", Vector2(1 if i <= 100 else 6, 43), true)
		game.enemies[i].serial = i
	for i in 99:
		game.enemies[i].fighter.take_damage(999)
		if i + 1 in [24, 25, 49, 50]:
			var expected := 14 if i < 24 else (16 if i < 49 else 18)
			check.call(game.wrath.radius == expected and game.wrath.power == (60 if i < 49 else 80),
				"Reichweite und Schaden am Übergang %d" % [i + 1])
	check.call(game.ring() and game.streak == 99, "Der Glockenklang erhält die Serie")
	var bells := []
	game.wrath.thunder.connect(func(): bells.append(game.wrath.power), CONNECT_ONE_SHOT)
	game.enemies[99].fighter.hp = 1
	game.enemies[100].fighter.hp = 1
	check.call(run.cast().is_empty() and game.hits.size() == 2, "Ein Wuchtstoß erfasst beide Wachen")
	check.call(bells == [120] and game.streak == 101 and game.wrath.radius == 22 and game.wrath.power == 120,
		"Ein großer Schlag beim Sprung von 99 auf 101")
	game.advance(1.2)
	check.call(game.wrath.automatic == 1 and game.wrath.charge == 0 and game.wrath.hits.size() == 4,
		"Kein Selbstaufladen oder Doppelkontakt")
	game.advance(3.1)
	check.call(not game.streak and game.wrath.radius == 14, "Alle Boni nach drei Sekunden zurückgesetzt")
	game.start_patrol(["archer"], [Vector2(1, 43)])
	game.enemies[0].serial = 102
	game.warden.take_damage(999)
	check.call(not game.streak, "Eine bereits erfasste Kennung zählt kein zweites Mal")
	for i in 2:
		game.start_patrol(["archer"], [Vector2(1, 43)])
		game.enemies[0].serial = 200 + i
		game.warden.take_damage(999)
	check.call(game.streak == 2, "Auch der Übergang zwischen zwei Rudeln erhält die Serie")
	game.hero.take_damage(999)
	check.call(not game.streak and not game.wrath.charge, "Tod löscht die Serie und die Ladung")
