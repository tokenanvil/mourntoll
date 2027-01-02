extends RefCounted

const Duel = preload("res://game/duel.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Shop = preload("res://game/shop.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Spells = preload("res://game/spells.gd")
const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	await _bindings(tree, check)
	await _walk_over_book(tree, check)
	await _lesson(tree, "lure", "fen", Village.MILLER, check)
	await _lesson(tree, "anchor", "frost", Village.SEXTON, check)
	await _forms(tree, check)
	var path := "user://test-magic-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene._new_game()
	var hud := scene.get_node("HUD")
	var heal := hud.get_node("Quick2") as Button
	var portal := hud.get_node("Quick4") as Button
	var ball := hud.get_node("Quick7") as Button
	_press(tree.root, KEY_K)
	var book := scene.skills.get_node("SpellPanel")
	_click(scene.skills.get_node("Spells"))
	check.call(book.get_node("Back").has_focus(), "Ohne Buch bleibt Zurück erreichbar")
	_click(book.get_node("heal"))
	_press(tree.root, KEY_2)
	_press(tree.root, KEY_ESCAPE)
	_press(tree.root, KEY_ESCAPE)
	check.call(heal.visible and "18 Mana" in heal.accessibility_name and "Frei" in ball.tooltip_text,
		"Heilung lässt sich auch auf die Leiste legen")
	scene.journey.depart()
	scene._start()
	scene._save()
	_press(tree.root, KEY_I)
	_right_click(scene, hud.size * 0.5)
	check.call(not portal.disabled and not scene.in_village() and scene.journey.skills.mana == 100,
		"Keine Zauber hinter dem Inventar")
	_press(tree.root, KEY_I)
	_click(ball)
	check.call(scene.journey.skills.mana == 100 and not scene.game.alert and "Freier Platz" in hud._message,
		"Freier Platz erklärt die Belegung")
	scene.game.hero.hp = 70
	var direct := hud.get_node("Heal") as Button
	_click_at(tree.root, direct.get_global_rect().get_center())
	check.call(scene.game.hero.hp == 100 and scene.journey.skills.mana == 82 and not heal.selected,
		"Heilung über die eigene Schaltfläche behält die Auswahl")
	scene._physics_process(0.9)
	scene.game.hero.hp = 70
	scene.journey.skills.mana = 100
	_click(heal)
	check.call(scene.game.hero.hp == 70 and heal.selected, "Klick wählt nur den Heilungszauber")
	_click_at(tree.root, hud.size * 0.5, MOUSE_BUTTON_RIGHT)
	check.call(scene.game.hero.hp == 70, "Der erste Druck wartet auf den möglichen Doppelklick")
	scene._physics_process(0.35)
	check.call(scene.game.hero.hp == 100 and scene.journey.skills.mana == 82, "Heilung per Klick bis zum Maximum")
	scene.journey.skills.mana = 15
	scene.game.hero_pos += Vector2.LEFT * 0.3
	var origin := scene.game.hero_pos
	_press(tree.root, KEY_P)
	check.call(not scene.in_village(), "P öffnet kein Tor mehr")
	_press(tree.root, KEY_4)
	_right_click(scene, hud.size * 0.5)
	check.call(scene.in_village() and scene.journey.visiting and "0 Mana" in portal.accessibility_name,
		"Tor bringt die Figur ins Dorf und schaltet die kostenlose Rückkehr frei")
	check.call("Zu wenig Mana" in heal.accessibility_name and "40 Leben" in heal.tooltip_text
		and "Zu wenig Mana" not in portal.accessibility_name,
		"Heilung erklärt fehlendes Mana, das kostenlose Tor bleibt nutzbar")
	_press(tree.root, KEY_K)
	_click(scene.skills.get_node("Spells"))
	check.call(book.visible and not book.get_node("portal").disabled, "Beim Torbesuch bleibt das Tor belegbar")
	_press(tree.root, KEY_ESCAPE)
	_press(tree.root, KEY_ESCAPE)
	scene.shop.open(scene.journey.inventory, Shop.GROCER)
	_click(scene.shop.get_node("Offer1"))
	check.call("10 Gold" in scene.shop.get_node("Trade").text, "Preis des Manatranks")
	_click(scene.shop.get_node("Trade"))
	scene.shop.close()
	check.call(scene.journey.inventory.gold == 20 and scene.journey.inventory.tonics("mana").size() == 1
		and "× 1" in hud.get_node("Quick6").accessibility_name, "Kauf aktualisiert Manatrankplatz")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	scene = _launch(tree, path)
	scene._continue()
	hud = scene.get_node("HUD")
	await _draw(tree, hud)
	check.call(scene.in_village() and scene.journey.visiting and scene.journey.skills.mana == 0
		and scene.journey.inventory.gold == 20, "Einkauf und Tor nach Spielneustart")
	_click_at(tree.root, hud._targets[Village.STAIRS].get_center())
	for tick in 360:
		scene._physics_process(Pilgrim.STEP)
		if not scene.in_village():
			break
	check.call(not scene.in_village() and scene.game.hero_pos.is_equal_approx(origin)
		and scene.journey.skills.mana == 0 and not scene.store.read().visiting, "Rückweg durch das Tor am Brunnen")
	if not scene.in_village():
		_drink(scene, check)
		await _read(scene, check)
		_cast(scene, check)
		await _wall(scene, check)
		await _wall_limits(scene, check)
		await _anchor(scene, check)
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _fill_gear(trip: Duel.Journey) -> void:
	for id in ["dirk", "cap"]:
		trip.inventory.pickup(Duel.Loot.make(id))


func _lesson(tree: SceneTree, id: String, region: String, teacher: Vector2, check: Callable) -> void:
	var path := "user://test-lesson-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene._new_game()
	var trip := scene.journey
	trip.returned = true
	_fill_gear(trip)
	for spell: String in Spells.BOOKS:
		trip.skills.learn(spell)
	trip.assign_spell(7, "wall")
	var previous := trip.inventory.actions.duplicate()
	scene._target = teacher
	scene._town_step(Pilgrim.STEP)
	var offer := scene.menu.get_node("Study") as Button
	check.call(scene.menu.visible and not offer.visible, "Kein Angebot vor der Rettung")
	scene.menu.close()
	trip.freed.append("frost" if region == "fen" else "fen")
	trip.explore(region)
	trip.run.visited.append(Dungeon.EXIT)
	trip.run.returned = true
	scene._end_run()
	var note: String = scene.get_node("HUD")._message
	check.call(Spells.NAMES[id] in note and "Nachtwald" in note, "Beim zweiten Hüter bleiben beide Hinweise sichtbar")
	scene._target = teacher
	scene._town_step(Pilgrim.STEP)
	check.call(offer.visible and Spells.NAMES[id] in offer.text, "Unterricht beim passenden Dorfbewohner")
	_click(offer)
	var book := scene.skills.book
	check.call(book.visible and book.get_node("Place1").has_focus() and trip.inventory.actions == previous
		and id in scene.store.read().skills.spells, "Unterricht öffnet die volle Leiste ohne eigene Wahl zu ersetzen")
	_press(tree.root, KEY_7)
	check.call(trip.inventory.action_at(7) == id and "wall" in trip.skills.spells
		and scene.store.read().inventory.action_at(7) == id, "Neuer Zauber ersetzt die Wand, sie bleibt erlernt")
	_press(tree.root, KEY_ESCAPE)
	_press(tree.root, KEY_ESCAPE)
	scene._target = teacher
	scene._town_step(Pilgrim.STEP)
	check.call(scene.menu.visible and not offer.visible, "Kein zweiter Unterricht")
	scene.menu.close()
	scene._new_game()
	trip = scene.journey
	trip.returned = true
	trip.freed.append(region)
	_fill_gear(trip)
	trip.study(id)
	for spell in ["fireball", "ring", "frost"]:
		trip.skills.learn(spell)
	previous = trip.inventory.actions.duplicate()
	trip.depart()
	scene._start()
	trip.skills.learn("wall")
	scene._learned("wall")
	note = scene.get_node("HUD")._message
	check.call("Leiste voll" in note and "[K]" in note and "wall" in scene.store.read().skills.spells
		and trip.inventory.actions == previous, "Auch ein späteres Buch lässt alle zehn Plätze unverändert")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _bindings(tree: SceneTree, check: Callable) -> void:
	var path := "user://test-bindings-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene._new_game()
	var hud := scene.get_node("HUD")
	var root := tree.root
	var skills := scene.journey.skills
	skills.learn("fireball")
	skills.learn("wall")
	_click(hud.get_node("Skills"))
	var toggle: Button = scene.skills.get_node("Spells")
	_click(toggle)
	var book := scene.skills.get_node("SpellPanel")
	check.call(book.visible and book.get_node("ring").disabled, "Nur gelernte Zauber sind auswählbar")
	_click(book.get_node("wall"))
	_click(book.get_node("Place7"))
	check.call(scene.journey.inventory.action_at(7) == "wall" and scene.store.read().inventory.action_at(9) == "fireball",
		"Maus tauscht beide Plätze und speichert sie")
	_press(root, KEY_ESCAPE)
	check.call(toggle.has_focus() and not book.visible, "Esc kehrt zu Kampfzauber zurück")
	_press(root, KEY_ENTER)
	check.call(book.visible and book.get_node("fireball").has_focus(), "Per Eingabetaste zum ersten Buch")
	_press(root, KEY_ENTER)
	_press(root, KEY_0)
	_press(root, KEY_ESCAPE)
	_press(root, KEY_ESCAPE)
	check.call(scene.journey.inventory.action_at(0) == "fireball" and not scene.skills.visible,
		"Tastatur verschiebt den Feuerball auf 0")
	scene.journey.depart()
	scene._start()
	scene._save()
	await _draw(tree, hud)
	var wall := hud.get_node("Quick7") as Button
	check.call(wall.key == 7 and "30 Mana" in wall.accessibility_name and "Rechtsklick" in wall.accessibility_name,
		"Die Anzeige wandert mit der Flammenwand auf Platz 7")
	scene.game.warden_pos = scene.game.hero_pos + Vector2.UP
	_press(root, KEY_0)
	check.call(not wall.selected and hud.get_node("Quick0").selected and skills.mana == 100,
		"Die Auswahl kostet kein Mana")
	_right_click(scene, hud.size * 0.5)
	_click(wall)
	check.call(wall.selected and not hud.get_node("Quick0").selected and skills.mana == 88,
		"Die Umrandung folgt dem gewählten Zauber")
	_right_click(scene, hud._screen(scene.game.hero_pos + Vector2.UP))
	check.call(skills.mana == 58 and scene.descent.magic.active.size() == 2, "Rechtsklick wirkt beide Zauber")
	skills.mana = 29
	hud.refresh_quick()
	check.call("Zu wenig Mana" in wall.accessibility_name, "Die Leiste warnt bei fehlendem Mana")
	skills.restore_mana(1)
	await _draw(tree, hud)
	check.call("Zu wenig Mana" not in wall.accessibility_name and wall.selected,
		"Zurückgewonnenes Mana aktualisiert den Platz ohne erneute Auswahl")
	scene.game.hero.take_damage(999)
	_press(root, KEY_R)
	check.call(scene.journey.inventory.actions.slice(6) == ["wall", "", "", "fireball"], "Neustart behält die Wahl")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _launch(tree: SceneTree, path: String) -> Duel:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	return scene


func _drink(scene: Duel, check: Callable) -> void:
	var root := scene.get_window()
	_press(root, KEY_6)
	var pack := scene.journey.inventory
	check.call(scene.journey.skills.mana == 45 and pack.tonics("mana").is_empty()
		and pack.tonics().size() == 2, "Taste 6 verbraucht nur den blauen Trank")
	pack.pickup(Duel.Loot.make("mana"))
	_press(root, KEY_I)
	scene.panel._select(pack.tonics("mana")[0])
	_click(scene.panel.get_node("Equip"))
	check.call(scene.journey.skills.mana == 90 and pack.tonics("mana").is_empty(),
		"Manatrank funktioniert auch mit Verwenden im Rucksack")
	_press(root, KEY_I)


func _read(scene: Duel, check: Callable) -> void:
	scene.descent.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var hud := scene.get_node("HUD")
	for kind in ["skeleton", "mage"]:
		var foe := scene.game.enemies[0]
		check.call(foe.kind.begins_with(kind),
			"Skelettwache vor Magier")
		foe.fighter.hp = 1
		foe.pos = scene.game.hero_pos + Vector2.UP
		scene._cast()
		for i in 65:
			scene._physics_process(Pilgrim.STEP)
	await _draw(scene.get_tree(), hud)
	var book: Duel.Loot = scene.descent.ground().keys().filter(func(item): return item.slot == "book")[0]
	var cover: Vector2 = hud._screen(scene.descent.ground()[book], 0.25)
	check.call(hud.target_at(cover) == book and book.spell == "fireball"
		and "Buch" not in hud._read.text and "Buch" not in hud._read.accessibility_name,
		"Die Lesetaste verrät das Buch nicht")
	_press(scene.get_window(), KEY_L)
	check.call(scene.reader.visible and "Feuerball" in scene.reader.accessibility_name
		and scene.descent.ground().has(book), "L öffnet das gefundene Buch, ohne es einzusammeln")
	_press(scene.get_window(), KEY_ESCAPE)
	_click_at(scene.get_window(), cover)
	for tick in 360:
		scene._physics_process(Pilgrim.STEP)
		if not scene.descent.ground().has(book):
			break
	var button := hud.get_node("Quick7") as Button
	check.call("fireball" in scene.store.read().skills.spells and "Feuerball" in button.tooltip_text
		and not scene.panel.visible, "Aufheben lernt und speichert Feuerball und gibt Taste 7 frei")


func _cast(scene: Duel, check: Callable) -> void:
	for id in Spells.BOOKS:
		scene.journey.skills.learn(id)
	for key in [7, 8, 9, 0]:
		scene.descent.restore(Dungeon.ENTRY, [], true, 100)
		scene.journey.skills.mana = 100
		scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT
		_press(scene.get_window(), KEY_0 + key)
		var spell: String = Spells.BOOKS[Spells.PREFERRED.find(key)]
		check.call(scene.journey.skills.mana == 100 and scene.descent.magic.active.is_empty(),
			"Ziffer wählt ohne Wirkung " + spell)
		var cursor: Vector2 = scene.get_node("HUD")._screen(scene.game.warden_pos)
		_right_click(scene, cursor)
		var magic := scene.descent.magic
		check.call(magic.active.size() == 1 and magic.active[0].id == spell
			and scene.journey.skills.mana == 100 - Spells.COST[spell], "Richtiger Platz und Kosten für " + spell)
		_press(scene.get_window(), KEY_ESCAPE)
		scene._physics_process(0.1)
		check.call(magic.active[0].age == 0, "In der Pause ruht " + spell)
		_press(scene.get_window(), KEY_ESCAPE)
		scene._physics_process(0.1)
		check.call(not magic.hits and scene.bursts.mesh.get_surface_count() == 1,
			"Treffer und sichtbare Wirkung von " + spell + " verarbeitet")
		_press(scene.get_window(), KEY_4)
		_right_click(scene, cursor)
		check.call(scene.in_village() and scene.journey.visiting, "Tor im Kampf mit " + spell)
		_right_click(scene, scene.get_node("HUD").size * 0.5)
		check.call(not scene.in_village() and scene.descent.magic == magic,
			"Rückkehr zur selben Begegnung nach " + spell)


func _wall(scene: Duel, check: Callable) -> void:
	var root := scene.get_window()
	var hud := scene.get_node("HUD")
	var run := scene.descent
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	run.skills.mana = 100
	run.game.hero_pos = Vector2(-4, 1)
	run.game.warden_pos = Vector2(-3, 1)
	scene._update_view(0.0)
	await _draw(scene.get_tree(), hud)
	var wall := hud.get_node("Quick9") as Button
	_press(root, KEY_9, true)
	check.call(wall.selected and scene._aiming and run.magic.active.is_empty() and not run.game.alert,
		"Auch mit Umschalt wählt die Ziffer die Wand nur aus")
	_press(root, KEY_ESCAPE)
	check.call(not scene._aiming and not scene.pause_menu.visible, "Esc bricht nur das Zielen ab")
	_press(root, KEY_9)
	_click(hud.get_node("Pause"))
	check.call(scene.pause_menu.visible and not scene._aiming and wall.disabled, "Pause beendet die Vorschau")
	_press(root, KEY_ESCAPE)
	_press(root, KEY_9)
	_press(root, KEY_I)
	check.call(scene.panel.visible and not scene._aiming and not scene.wall_preview.visible,
		"Inventar beendet das Zielen")
	_press(root, KEY_I)
	_press(root, KEY_9)
	_click(hud.get_node("Quick8"))
	check.call(not scene._aiming and run.magic.active.is_empty(), "Andere Symbole brechen das Zielen ab")
	_press(root, KEY_9)
	_right_click(scene, Vector2(150, 70))
	check.call(scene._aiming and run.magic.active.is_empty() and run.skills.mana == 100
		and run.game.route.is_empty(), "Kein Einsatz und kein Laufbefehl auf dem HUD")
	scene._physics_process(Pilgrim.STEP)
	scene._physics_process(run.game.warden.windup - 0.12)
	var target := Vector2(0, 1)
	var cursor: Vector2 = hud._screen(target)
	_press(root, KEY_F)
	check.call(run.game.guarding and scene._aiming, "F pariert auch beim Zielen")
	var motion := InputEventMouseMotion.new()
	run.game.hold(Vector2.UP)
	motion.position = root.get_final_transform() * (hud.size + Vector2(400, 1500))
	root.push_input(motion)
	check.call(run.game.holding and scene._aiming and not scene.wall_preview.visible and not hud.rejected_wall.is_finite(),
		"Maus außerhalb des Fensters hat kein Bodenziel")
	motion.position = root.get_final_transform() * cursor
	root.push_input(motion)
	var preview := scene.wall_preview.position
	check.call(scene.wall_preview.visible and Vector2(preview.x, preview.z).distance_to(target) < 0.001
		and scene.wall_preview._plane.size == Vector2(3.6, 8), "Vorschau am freien Zielpunkt")
	_click_at(root, cursor, MOUSE_BUTTON_RIGHT)
	_press(root, KEY_ESCAPE)
	scene._advance_right_click(0.5)
	check.call(not scene._aiming and run.magic.active.is_empty() and run.skills.mana == 100,
		"Esc bricht auch einen noch ausstehenden Rechtsklick ab")
	_press(root, KEY_9)
	_click_at(root, cursor, MOUSE_BUTTON_RIGHT)
	_click_at(root, cursor, MOUSE_BUTTON_RIGHT, true)
	scene._advance_right_click(0.5)
	check.call(run.magic.active.is_empty() and run.skills.mana == 100 and scene._aiming,
		"Auch ohne Ladung löst der rechte Doppelklick keinen Zauber aus")
	_right_click(scene, cursor)
	check.call(not scene._aiming and not scene.wall_preview.visible and run.game.route.is_empty()
		and run.magic.active.size() == 1 and run.magic.active[0].center.distance_to(target) < 0.001
		and run.skills.mana == 70, "Einzelklick setzt die Wand einmal, ohne zu laufen")
	_press(root, KEY_9)
	check.call(not scene._aiming and run.skills.mana == 70, "Kein Zielen während des Brands")
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	run.game.warden_pos = run.game.hero_pos + Vector2.UP
	run.game.warden.hp = 1
	_press(root, KEY_9)
	scene._cast()
	scene._physics_process(Pilgrim.STEP)
	_press(root, KEY_9)
	check.call(scene._aiming and run.game.finished() and run.guarded() and run.skills.mana == 70,
		"Auch in der Wellenpause lässt sich die Wand anvisieren")
	scene._physics_process(1.0)
	run.game.hero_pos = Vector2(-4, 1)
	run.game.warden_pos = run.game.hero_pos + Vector2.UP
	scene._position_camera(true)
	scene._update_view(0.0)
	await _draw(scene.get_tree(), hud)
	_right_click(scene, hud._screen(run.game.warden_pos))
	check.call(run.magic.active.size() == 1 and run.magic.active[0].center.distance_to(run.game.warden_pos) < 0.001
		and run.skills.mana == 40, "In der zweiten Welle wirkt ein weiterer Rechtsklick ohne erneute Auswahl")
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 50)
	run.game.hero_pos = Vector2(-6, 1)
	run.game.warden_pos = Vector2(-6, -1)
	scene._position_camera(true)
	scene._update_view(0.0)
	await _draw(scene.get_tree(), hud)
	_press(root, KEY_9)
	_press(root, KEY_H)
	check.call(run.game.hero.hp == 50 and run.skills.mana == 40, "H löst keine Heilung mehr aus")
	_press(root, KEY_SPACE)
	check.call(scene._aiming and run.game.hero.hp == 90 and run.skills.mana == 22,
		"Leertaste heilt während des Zielens und erhält die Auswahl")
	_click_at(root, hud._screen(Vector2(-4, 1)))
	check.call(not run.game.route.is_empty() and run.skills.mana == 22, "Linksklick geht auch mit ausgewählter Wand")
	_click_at(root, hud._screen(run.game.warden_pos))
	check.call(run.game.attacking and run.skills.mana == 22, "Linksklick greift mit ausgewählter Wand an")


func _wall_limits(scene: Duel, check: Callable) -> void:
	var root := scene.get_window()
	var hud := scene.get_node("HUD")
	var run := scene.descent
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var pillar := run.game.room.pillars[0].get_center()
	run.game.hero_pos = pillar + Vector2.UP * 2
	run.game.warden_pos = pillar + Vector2.LEFT * 3
	scene._update_view(0.0)
	await _draw(scene.get_tree(), hud)
	run.skills.mana = 29
	_press(root, KEY_9)
	check.call(not scene._aiming and "30 Mana" in hud._message, "Fehlendes Mana vor dem Zielen erklären")
	run.skills.mana = 30
	_press(root, KEY_9)
	var behind: Vector2 = hud._screen(pillar + Vector2.DOWN * 2)
	scene._preview_wall(behind)
	check.call(hud.rejected_wall.is_finite() and "Deckung" in hud.aim_hint and not scene.wall_preview.visible,
		"Unterbrochene Kontur und Hinweis hinter dem Pfeiler")
	_right_click(scene, behind)
	check.call(not scene._aiming and run.skills.mana == 30 and run.game.route.is_empty()
		and not run.game.alert, "Klick hinter Deckung verbraucht weder Mana noch alarmiert er Gegner")
	run.game.hero_pos = Vector2(-6, 1)
	run.game.warden_pos = Vector2(-5, 1)
	scene._overview = 0.6
	scene._resize()
	scene._update_view(0.0)
	await _draw(scene.get_tree(), hud)
	_press(root, KEY_9)
	_right_click(scene, hud._screen(Vector2(6.01, 1)))
	check.call(run.skills.mana == 30 and "Reichweite" in hud._message, "12,01 m bleiben außer Reichweite")
	_press(root, KEY_9)
	_right_click(scene, hud._screen(Vector2(6, 1)))
	check.call(run.skills.mana == 0 and run.magic.active.size() == 1, "12 m per Bodenklick kosten genau 30 Mana")


func _draw(tree: SceneTree, hud: Node) -> void:
	hud.queue_redraw()
	await tree.process_frame
	await tree.process_frame


func _right_click(scene: Duel, point: Vector2) -> void:
	_click_at(scene.get_window(), point, MOUSE_BUTTON_RIGHT)
	scene._advance_right_click(Duel.RIGHT_CLICK_WINDOW)


func _click(button: Button) -> void:
	_click_at(button.get_window(), button.get_global_rect().get_center())


func _click_at(window: Window, point: Vector2, button := MOUSE_BUTTON_LEFT, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = window.get_final_transform() * point
	event.button_index = button
	event.double_click = twice
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _press(root: Window, key: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.shift_pressed = shift
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _anchor(scene: Duel, check: Callable) -> void:
	scene._new_game()
	var trip := scene.journey
	trip.returned = true
	trip.freed.append("frost")
	trip.study("anchor")
	trip.assign_spell(8, "anchor")
	trip.depart()
	scene._start()
	scene._save()
	var run := scene.descent
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	var hud := scene.get_node("HUD")
	var slot := hud.get_node("Quick8") as Button
	run.skills.mana = 20
	scene.game.alert = true
	scene.game.warden_pos = scene.game.hero_pos + Vector2.UP
	_press(scene.get_window(), KEY_8)
	_right_click(scene, hud.size * 0.5)
	var held := InputEventKey.new()
	held.keycode = KEY_8
	held.pressed = true
	held.echo = true
	scene.get_window().push_input(held)
	check.call(run.skills.mana == 0 and run.magic.anchor_remaining() == 3.0
		and "Zurück · 3,0 s" in slot.accessibility_name and "0 Mana" in slot.accessibility_name,
		"Die Taste zeigt die kostenlose Rückkehr und ignoriert Wiederholungen")
	for i in 30:
		scene._physics_process(Pilgrim.STEP)
	await _draw(scene.get_tree(), hud)
	check.call("2,5 s" in slot.accessibility_name, "Die Restzeit folgt der Spielzeit")
	_right_click(scene, hud.size * 0.5)
	check.call(run.magic.anchor_remaining() == 0.0 and run.skills.mana == 0
		and "20 Mana" in slot.accessibility_name, "Klick kehrt auch mit leerem Manavorrat zurück")
	run.skills.mana = 20
	_right_click(scene, hud.size * 0.5)
	scene._physics_process(Pilgrim.STEP)
	var remaining := run.magic.anchor_remaining()
	check.call(remaining > 0.0 and scene.bursts.mesh.get_surface_count() == 1,
		"Der Reifanker zeichnet ein Bodenzeichen")
	_press(scene.get_window(), KEY_ESCAPE)
	scene._physics_process(4.0)
	check.call(scene.pause_menu.visible and run.magic.anchor_remaining() == remaining,
		"Pause friert den Reifanker ein")
	_press(scene.get_window(), KEY_ESCAPE)
	scene.game.hero.hp = 1
	for tick in 120:
		scene._physics_process(Pilgrim.STEP)
		if run.finished():
			break
	check.call(run.finished() and run.magic.anchor_remaining() == 0.0
		and not run.cast_spell("anchor").is_empty(), "Tod sperrt die Rückkehr und löscht den Anker")
	scene._restart()
	check.call(scene.descent.magic.anchor_remaining() == 0.0 and scene.game.hero.hp > 0
		and scene.journey.inventory.action_at(8) == "anchor" and "Zurück" not in slot.accessibility_name,
		"Der Neustart übernimmt kein Bodenzeichen")


func _forms(tree: SceneTree, check: Callable) -> void:
	var path := "user://test-frost-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene._new_game()
	var trip := scene.journey
	var book := scene.skills.book
	var forms := book.get_node("FrostPanel")
	var open := book.get_node("Forms")
	trip.returned = true
	check.call(not trip.choose_frost("steel"), "Ohne Frostbuch gibt es keine Varianten")
	trip.skills.learn("frost")
	scene._learned("frost")
	check.call("Frostformen" in scene.get_node("HUD")._message, "Frostbuch verweist auf die Formen im Dorf")
	_press(tree.root, KEY_K)
	_click(scene.skills.get_node("Spells"))
	_click(open)
	check.call(forms.visible and forms.get_node("base").has_focus() and forms.get_node("steam").disabled
		and not trip.choose_frost("steam"), "Dampfschlag bleibt ohne Feuerball gesperrt")
	_press(tree.root, KEY_TAB)
	_press(tree.root, KEY_ENTER)
	check.call(trip.skills.frost_form == "steel" and scene.store.read().skills.frost_form == "steel"
		and trip.skills.xp == 0 and trip.skills.active == "smash", "Frostform per Tastatur unabhängig von Fähigkeit und Stufe")
	_press(tree.root, KEY_ESCAPE)
	check.call(book.visible and open.has_focus(), "Esc führt zurück zur Wahl der Frostformen")
	trip.skills.learn("fireball")
	_click(open)
	_click(forms.get_node("steam"))
	check.call(trip.skills.frost_form == "steam" and scene.store.read().skills.frost_form == "steam"
		and forms.get_node("steel").text != "Aktiv", "Dampfschlag ersetzt Kalten Stahl per Klick")
	_click(forms.get_node("base"))
	check.call(trip.skills.frost_form == "base", "Zur Grundform kann man kostenlos zurückkehren")
	_press(tree.root, KEY_ESCAPE)
	_fill_gear(trip)
	# Beide Unterrichtszauber verdrängen je ein Buch von der vollen Leiste.
	trip.skills.learn("wall")
	trip.skills.learn("ring")
	trip.freed.assign(["fen", "frost"])
	trip.study("lure")
	trip.study("anchor")
	trip.assign_spell(7, "lure")
	trip.assign_spell(0, "anchor")
	_click(open)
	var place := forms.get_node("Place")
	_click(forms.get_node("steam"))
	check.call(place.visible and "Frostschuss" in place.accessibility_name,
		"Zuerst das für beide Formen benötigte Frostbuch belegen")
	_click(place)
	_press(tree.root, KEY_0)
	check.call(trip.inventory.action_at(0) == "frost", "Frostschuss ersetzt den Reifanker")
	_click(open)
	check.call(place.visible and "Feuerball" in place.accessibility_name, "Fehlender Feuerball führt zur Leiste")
	_click(place)
	_press(tree.root, KEY_7)
	var saved := scene.store.read()
	check.call(saved and saved.inventory.action_at(7) == "fireball" and saved.skills.frost_form == "steam"
		and saved.skills.spells == trip.skills.spells and saved.skills.spells.size() == 8,
		"Dampfschlag, beide Bücher und beide verdrängten Unterrichtszauber bleiben gespeichert")
	_press(tree.root, KEY_ESCAPE)
	_press(tree.root, KEY_ESCAPE)
	trip.depart()
	scene._start()
	_press(tree.root, KEY_4)
	_right_click(scene, scene.get_node("HUD").size * 0.5)
	_press(tree.root, KEY_K)
	_click(scene.skills.get_node("Spells"))
	check.call(trip.visiting and book.visible and open.disabled and not trip.choose_frost("steam"),
		"Bei offenem Tor bleiben Frostformen gesperrt")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for suffix in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _walk_over_book(tree: SceneTree, check: Callable) -> void:
	var path := "user://test-passing-%d.json" % Time.get_ticks_usec()
	var scene := _launch(tree, path)
	scene.journey.depart()
	scene._begin()
	var trip := scene.journey
	_fill_gear(trip)
	while trip.inventory.free_cells() > 0:
		trip.inventory.pickup(Duel.Loot.make("tonic"))
	for id in ["ring", "wall", "frost"]:
		trip.skills.learn(id)
	trip.skills.learn("lure", ["fen"])
	var bar := trip.inventory.actions.duplicate()
	var book := Duel.Loot.make("book_fireball")
	trip.run.ground()[book] = scene.game.hero_pos + Vector2.RIGHT
	trip.run.move_to(scene.game.hero_pos + Vector2.RIGHT * 1.5)
	scene._physics_process(0.1)
	check.call("fireball" in trip.skills.spells and trip.inventory.actions == bar
		and book not in trip.run.ground() and not scene._paused() and not scene.game.route.is_empty(),
		"Volle Tasche und volle Leiste lassen den Feuerball ohne Stopp lernen")
	scene.sound.stop()
	scene.free()
	DirAccess.remove_absolute(path)
	await tree.process_frame
