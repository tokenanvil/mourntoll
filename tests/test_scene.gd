extends RefCounted

const Village = preload("res://art/village.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	check.call(ResourceLoader.exists(path), "Eine Startszene ist vorhanden")
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var duel := scene.instantiate()
	var save_path := "user://test-scene-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	duel.store.path = save_path
	duel.sound.levels.path = duel.store.path + ".audio"
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(duel)
	await tree.process_frame
	var camera := tree.root.get_camera_3d()
	check.call(camera != null and camera.projection == Camera3D.PROJECTION_PERSPECTIVE,
		"Die Dorfkamera zeigt räumliche Tiefe")
	check.call(duel.has_node("Hero") and duel.has_node("Warden"), "Beide Figuren sind im Raum")
	duel.set_physics_process(false)
	check.call(duel.menu.visible and not FileAccess.file_exists(save_path), "Startmenü speichert nichts")
	_click(tree.root, duel.menu.get_node("New").get_global_rect().get_center())
	check.call(duel.in_village() and not duel.warden.visible and FileAccess.file_exists(save_path),
		"Neues Spiel beginnt im sicheren Dorf")
	check.call(duel.hero._weapon.global_basis.z.y > 0.6,
		"Im Dorf zeigt das Schwert neben dem Gesprächspartner zu Boden")
	await tree.process_frame
	var stairs := camera.unproject_position(Vector3(Village.STAIRS.x, 0, Village.STAIRS.y))
	_click(tree.root, stairs)
	for tick in 200:
		duel._physics_process(1.0 / 60)
		if not duel.in_village():
			break
	check.call(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Das Gewölbe bleibt orthografisch")
	check.call(not duel.in_village() and duel.warden.visible and not duel.journey.spoke,
		"Ein Klick auf die Treppe genügt ohne Gespräch oder Handel")
	check.call(duel.hero._weapon.global_basis.z.y < 0.0, "Beim Abstieg hebt der Pilger die Klinge")
	_click(tree.root, duel.get_node("HUD/Bag").get_global_rect().get_center())
	check.call(duel.panel.visible and not duel.sound.is_processing(),
		"Die Glocke wartet während der Inventarpause")
	_click(tree.root, Vector2(30, 210))
	_click(tree.root, duel.panel.get_node("Close").get_global_rect().get_center())
	check.call(not duel.panel.visible and duel.sound.is_processing() and duel.game.route.is_empty(),
		"Kein Laufbefehl aus dem Inventar, Glocke wieder aktiv")
	_ground_hold(duel, tree.root, check)
	duel._restart()
	for resolution in [Vector2i(1280, 800), Vector2i(720, 1080), Vector2i(960, 540)]:
		tree.root.size = resolution
		await tree.process_frame
		duel._physics_process(1.0 / 60)
		check.call(duel._figures.size() == 23, "Die wartende Gruppe ist bereits beim Eintritt sichtbar")
		for i in duel.descent.HORDE.size():
			var figure = duel._figures[i]
			var enemy := camera.unproject_position(figure.position + Vector3.UP)
			check.call(figure.visible and figure.anatomy and figure.anatomy.bones.size() == 15
				and tree.root.get_visible_rect().has_point(enemy) and duel._enemy_at(enemy) == i,
				"Skelett %d steht einzeln anklickbar im Bild bei %s" % [i, resolution])
		_click(tree.root, camera.unproject_position(Vector3(-3.4, 0, -3.4)))
		duel._physics_process(1.0 / 60)
		check.call(not duel.goal.visible and not duel.get_node("Crypt")._obstacles[0].visible,
			"Freie Sicht hinter der Säule ohne Bodenwegweiser bei %s" % resolution)
		# Die Treppe steigt zur Rückwand hin an. Auf die sichtbaren Tritte klicken.
		var entry: Vector2 = duel.descent.plan.stairs(Dungeon.ENTRY)
		for step in range(7, 0, -1):
			var top := Vector3(entry.x, step * 0.12, entry.y + 0.63 + (7 - step) * 0.34)
			_click(tree.root, camera.unproject_position(top))
			duel._physics_process(1.0 / 60)
			var unmarked: bool = not duel.goal.visible
			for tick in 160:
				if duel.game.route.is_empty():
					break
				duel._physics_process(1.0 / 60)
			check.call(unmarked and duel.hero.position.distance_to(top) < 0.01,
				"Klick trifft Stufe %d bei %s" % [step, resolution])
		var floor_point := Vector3(entry.x + 4.1, 0, entry.y)
		_click(tree.root, camera.unproject_position(floor_point))
		for tick in 90:
			duel._physics_process(1.0 / 60)
		check.call(duel.hero.position.distance_to(floor_point) < 0.01,
			"Zielwechsel auf den Boden neben der Treppe bei %s" % resolution)
		duel._restart()
	for i in 3:
		_click(tree.root, camera.unproject_position(duel.warden.position + Vector3.UP))
		check.call(duel.game.attacking, "Derselbe Mausklick greift den Gegner an")
		for tick in 900:
			duel._physics_process(1.0 / 60)
			if duel.game.finished():
				break
		check.call(duel.game.hero.hp == 0, "Ohne weitere Aktionen besiegt die Horde den Pilger")
		check.call(duel._figures.size() + duel.game.reserve == 54 and duel._figures[6].anatomy.bones.size() <= 16
			and duel._figures[-1].kind == duel.game.enemies[-1].kind,
			"Skelette behalten kompakte Gelenknetze, auch der letzte Nachzügler hat seine Figur")
		check.call(duel.sound.get_node("hit").playing and not duel.sound.get_node("room").playing,
			"Der letzte Treffer ist hörbar und die Raumkulisse endet")
		await tree.process_frame
		check.call(not duel.get_node("HUD/Skills").visible and not duel.get_node("HUD/Cast").visible,
			"Nach einer Niederlage ist nur der Neustart aktiv")
		var key := InputEventKey.new()
		key.keycode = KEY_R
		key.pressed = true
		tree.root.push_input(key)
		check.call(not duel.sound.get_node("hit").playing, "Keine alten Treffer nach dem Neustart")
		check.call(duel.game.hero.hp == duel.game.hero.max_hp and not duel.game.alert
			and duel.hero._recoil == 0.0 and duel._figures.size() == 23 and duel._remains.is_empty(),
			"R startet ohne alte Trefferreaktion oder doppelten Gegner neu")
	# Am zweiten Kampf beenden, neu laden und verlieren. Der erste Sieg muss einmalig bleiben.
	duel.game.alert = true
	for tick in 108:
		duel._physics_process(Pilgrim.STEP)
	for tick in 600:
		if not duel.descent.guarded():
			break
		if not duel.game.warden.hp:
			duel._physics_process(Pilgrim.STEP)
			continue
		duel.game.warden.hp = 1
		duel.game.warden_pos = duel.game.hero_pos + Vector2.UP
		duel.journey.skills.reset()
		duel._cast()
		duel._physics_process(Pilgrim.STEP)
	check.call(duel._figures.size() == 54 and not duel.descent.guarded(), "Die Tür öffnet bereits vor der letzten Landung")
	for tick in 18:
		duel._physics_process(1.0 / 60)
	check.call(duel._remains.size() == 14, "Alle anwesenden Skelette zerfallen einzeln nach dem Flug")
	for item in [Loot.make("maul"), Loot.make("buckler")]:
		duel.journey.inventory.pickup(item)
		duel.panel.open(duel.journey.inventory, item, duel.game.hero)
		_click(tree.root, duel.panel.get_node("Equip").get_global_rect().get_center())
		duel.panel.close()
	for destination in [Dungeon.HUB, Dungeon.EXIT]:
		check.call(not duel.has_node("Crypt/Guide") and not duel.has_node("Crypt/BootPrints"),
			"Kein Lichtkegel und keine Fußspuren verraten die nächste Schwelle")
		duel.descent.travel(destination)
		for i in 2200:
			duel._physics_process(1.0 / 60)
			if duel.descent.current == destination:
				break
	check.call(_wears_gear(duel), "Glockenbrecher und Faustschild bleiben beim Raumwechsel sichtbar")
	duel.sound.stop()
	duel.queue_free()
	await tree.process_frame
	var resumed := scene.instantiate()
	resumed.store.path = save_path
	resumed.sound.levels.path = resumed.store.path + ".audio"
	tree.root.add_child(resumed)
	resumed.set_physics_process(false)
	await tree.process_frame
	_click(tree.root, resumed.menu.get_node("New").get_global_rect().get_center())
	check.call(resumed.menu.visible and resumed.menu.get_node("Back").visible,
		"Neues Spiel ersetzt einen Spielstand erst nach Bestätigung")
	_click(tree.root, resumed.menu.get_node("Back").get_global_rect().get_center())
	_click(tree.root, resumed.menu.get_node("Continue").get_global_rect().get_center())
	check.call(resumed.descent.current == Dungeon.EXIT and resumed.journey.skills.xp == 100,
		"Fortsetzen startet wieder vor dem zweiten Kampf")
	check.call(_wears_gear(resumed), "Fortsetzen im Gewölbe zeigt Glockenbrecher und Faustschild")
	resumed.descent.attack()
	# Während des Kampfes bleibt der Stand vor dem ersten Angriff gesichert.
	resumed._toggle_bag()
	for button in ["weapon", "Equip", "armor", "Equip"]:
		_click(tree.root, resumed.panel.get_node(button).get_global_rect().get_center())
	check.call(resumed.journey.inventory.equipped.is_empty() and resumed.hero.weapon_id == ""
		and resumed.hero.armor_id == "" and resumed.hero._worn == null,
		"Nach dem Ablegen beider Teile trägt der Pilger wieder die Grundausstattung")
	_click(tree.root, resumed.panel.get_node("Equip").get_global_rect().get_center())
	resumed.panel.close()
	# Den kürzer reichenden Skeletten ohne Gegenangriff entgegenlaufen.
	check.call(resumed.descent.move_to(resumed.game.warden_pos), "Der Pilger lässt die Wache zuschlagen")
	for tick in 900:
		if resumed.game.hero.hp == 0:
			break
		resumed._physics_process(1.0 / 60)
	check.call(resumed.game.hero.hp == 0, "Niederlage im geladenen zweiten Kampf")
	check.call(resumed.hero.weapon_id == "" and resumed.hero.armor_id == "buckler"
		and resumed.hero._worn.is_visible_in_tree(), "Der gefallene Pilger trägt noch den wieder angelegten Schild")
	resumed._restart()
	check.call(_wears_gear(resumed), "Nach dem Tod trägt der Pilger wieder die Ausrüstung des sicheren Stands")
	check.call(resumed.descent.current == Dungeon.EXIT and resumed.journey.inventory.gold == 38
		and resumed.journey.skills.xp == 100 and resumed.descent.room_items(Dungeon.ENTRY).size() == 1,
		"Neustart am Schacht ohne Verdopplung von Münzen, EP und Bodenfund")
	check.call(resumed.descent.finale != null and Pilgrim.breakthrough(resumed.descent),
		"Neustart am Vorhof und Durchbruch bis zur ersten Torwache")
	check.call(not resumed.store.read().run.finale and resumed.store.read().run.guarded(),
		"Vor dem Skelett beginnt der nächste sichere Stand")
	Pilgrim.gather_guards(resumed.game)
	resumed._add_figures()
	resumed._cast()
	for tick in 65:
		resumed._physics_process(1.0 / 60)
	check.call(resumed.warden.kind == "mage" and resumed.descent.guarded(),
		"Der Magier bewacht die Treppe nach dem Skelett")
	resumed.game.warden.hp = 1
	resumed.game.warden_pos = resumed.game.hero_pos + Vector2.UP
	resumed._cast()
	await tree.process_frame
	await tree.process_frame
	resumed._overview = 1.0
	resumed._resize()
	resumed._update_view(0.0)
	var hud := resumed.get_node("HUD") as Control
	_click(tree.root, hud._screen(resumed.descent.threshold(resumed.descent.DOWN)))
	for step in 600:
		resumed._physics_process(1.0 / 60)
		if resumed.in_village() or resumed.descent.current == Dungeon.ENTRY:
			break
	check.call(not resumed.in_village() and resumed.descent.depth == 1
		and resumed.store.read().run.depth == 1, "Treppe zum Salzstollen speichert die sichere Ankunft")
	if resumed.in_village():
		resumed.queue_free()
		return
	var cleared := Pilgrim.fight(resumed.descent)
	check.call(cleared, "Beide Wachen des Stollens besiegt")
	if not cleared:
		resumed.queue_free()
		return
	for destination in [resumed.descent.UP, Dungeon.HUB, Dungeon.ENTRY]:
		check.call(Pilgrim.visit(resumed.descent, destination), "Rückweg zum Dorf über %d" % destination)
	await tree.process_frame
	await tree.process_frame
	resumed._update_view(0.0)
	_click(tree.root, hud._screen(resumed.descent.threshold(resumed.descent.HOME)))
	for step in 600:
		resumed._physics_process(1.0 / 60)
		if resumed.in_village():
			break
	check.call(resumed.in_village() and resumed.store.read().returned
		and resumed.journey.inventory.gold == 58, "Sichere Rückkehr aktualisiert den lokalen Spielstand")
	check.call(_wears_gear(resumed), "Glockenbrecher und Faustschild bleiben am Dorfbrunnen sichtbar")
	resumed.shop.open(resumed.journey.inventory, 1)
	_click(tree.root, resumed.shop.get_node("Trade").get_global_rect().get_center())
	var inventory_key := InputEventKey.new()
	inventory_key.pressed = true
	inventory_key.keycode = KEY_I
	tree.root.push_input(inventory_key)
	var saved_bag: Dictionary = resumed.store.read().inventory.bag
	check.call(resumed.panel.visible and not resumed.shop.visible and saved_bag.size() == 3
		and saved_bag.keys().all(func(item): return item.id == "tonic"),
		"Nach dem Kauf öffnet I wie angekündigt direkt den Rucksack mit dem gesicherten Fund")
	resumed.sound.stop()
	resumed.queue_free()
	# Der Audiothread gibt gestoppte Wiedergaben beim nächsten Mischvorgang frei.
	await tree.create_timer(0.1).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)


func _wears_gear(duel: Node) -> bool:
	var equipped: Dictionary = duel.journey.inventory.equipped
	return (equipped.has(Loot.WEAPON) and equipped[Loot.WEAPON].id == "maul" and duel.hero.weapon_id == "maul"
		and equipped.has(Loot.ARMOR) and equipped[Loot.ARMOR].id == "buckler" and duel.hero.armor_id == "buckler"
		and duel.hero._weapon.is_visible_in_tree() and duel.hero._worn.is_visible_in_tree())


func _click(window: Window, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = window.get_final_transform() * point
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _ground_hold(duel, window: Window, check: Callable) -> void:
	var start: Vector2 = duel.game.hero_pos
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = window.get_final_transform() * duel.camera.unproject_position(
		duel._world(start + Vector2.UP * 2))
	window.push_input(press)
	for tick in 8:
		duel._physics_process(1.0 / 60)
	check.call(not duel.game.holding and duel.game.hero_pos != start, "Bodenklick läuft sofort")
	for tick in 5:
		duel._physics_process(1.0 / 60)
	check.call(duel.game.holding, "Halten auf freiem Boden startet den Dauerangriff")
	var move := InputEventMouseMotion.new()
	move.position = window.get_final_transform() * duel.camera.unproject_position(
		duel._world(start + Vector2.RIGHT * 3))
	window.push_input(move)
	for tick in 6:
		duel._physics_process(1.0 / 60)
	check.call(duel.game.hero_pos.x > start.x + 0.1, "Beim Halten die Laufrichtung ändern")
	duel._open_pause()
	press.pressed = false
	window.push_input(press)
	duel.pause_menu.close()
	duel._physics_process(0.25)
	check.call(not duel.game.holding and duel.game.route.is_empty(), "Kein Nachlaufen nach der Pause")
