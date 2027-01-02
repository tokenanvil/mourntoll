extends RefCounted

const Descent = preload("res://game/descent.gd")
const WarningArea = preload("res://art/warning.gd")


func run(check: Callable) -> void:
	var ring := WarningArea.new()
	var shot := WarningArea.new()
	var start := Vector2(3, -1)
	var target := Vector2(-1, 2)
	ring.update_area(start, 2.5, 1.2, false, target, 0.25, 0.16)
	var disc: PlaneMesh = ring.get_child(0).mesh
	check.call(disc.size == Vector2(5, 5) and ring.position.x == 3 and ring.position.z == -1
		and ring.position.y > 0.16, "Der Ring liegt über der Stufe am Angriffsort")
	check.call(is_equal_approx(disc.material.get_shader_parameter("inner_radius"), 1.2)
		and disc.material.get_shader_parameter("radius") == 2.5,
		"Die Markierung erhält beide Grenzen des gefährlichen Rings")

	shot.update_area(start, 0.5, 0.0, true, target, 0.75, 0.0)
	var strip: PlaneMesh = shot.get_child(0).mesh
	var half: float = strip.material.get_shader_parameter("half_length")
	check.call(strip.size == Vector2(6, 1) and half == 2.5 and strip.material.get_shader_parameter("radius") == 0.5,
		"Die gespannte Linie lässt an beiden Enden Platz für die Rundung")
	var along := Vector2(shot.basis.x.x, shot.basis.x.z) * half
	var middle := Vector2(shot.position.x, shot.position.z)
	check.call((middle - along).is_equal_approx(start) and (middle + along).is_equal_approx(target),
		"Die Schusswarnung zeigt vom Angreifer zum Ziel")
	check.call(disc.material.get_shader_parameter("charge") == 0.25
		and strip.material.get_shader_parameter("charge") == 0.75,
		"Gleichzeitige Warnungen zeigen unabhängige Fortschritte")

	shot.update_area(target, 1.0, 0.0, false, start, 1.0, 0.0)
	check.call(strip.size == Vector2(2, 2) and strip.material.get_shader_parameter("half_length") == 0.0
		and strip.material.get_shader_parameter("inner_radius") == 0.0,
		"Beim Wechsel zum Nahkampf bleibt ein voller Kreis")
	ring.free()
	shot.free()
	await _chant_scene(check)
	await _gate_scene(check)
	await _crossfire(check)
	await _lever_scene(check)
	await _skill_scene(check, "counter")
	await _skill_scene(check, "harvest")
	await _toll_scene(check)
	await _inscription_scene(check)


func _inscription_scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-inscription-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	var run: Descent = scene.descent
	run.restore(run.Dungeon.ENTRY, [run.Dungeon.ENTRY], false, 100)
	run.drop(Descent.Loot.make("maul", "sharp", 3))
	scene._begin()
	await tree.process_frame
	await tree.process_frame
	var hud := scene.get_node("HUD")
	var plate: Vector2 = hud._screen(run.inscription_point(), 0.34)
	check.call(hud.target_at(plate) == "candle" and not hud._targets.has("candle"),
		"Die Platte bleibt neben einem seltenen Fund direkt anklickbar")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = plate
	scene._unhandled_input(click)
	scene._physics_process(1.0)
	var saved = scene.store.read()
	check.call(saved and saved.inscriptions == ["candle"], "Lesen speichert die Spur auch ohne Raumwechsel")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _toll_scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-toll-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	var run: Descent = scene.descent
	run.depth = 2
	run.restore(run.Dungeon.CHAMBER, [], true, 100)
	var item := Descent.Loot.make("tonic_large")
	run.drop(item)
	scene._begin()
	var rings := []
	scene.sound.bell.connect(func(): rings.append(true))
	var toll := run.game.toll
	run.game.warden.take_damage(106)
	scene._physics_process(0.1)
	check.call(scene.volley.visible and rings.size() == 1 and scene.props.intact.is_empty(),
		"Stumm beginnt die Warnung beim ersten Schlag, keine Kiste täuscht Deckung vor")
	if toll:
		await tree.process_frame
		await tree.process_frame
		var hud := scene.get_node("HUD")
		var body: Vector2 = hud._screen(run.ground()[item], 0.25)
		check.call(not hud._targets.has(item) and hud.target_at(body) == item and scene.volley.visible,
			"Der Trank bleibt ohne Schild während der Nachhallwelle anklickbar")
		var remaining := toll.remaining
		scene._open_pause()
		scene._physics_process(3.0)
		check.call(toll.remaining == remaining and rings.size() == 1, "Die Pause unterbricht den Doppelschlag")
		scene.pause_menu.close()
		scene._physics_process(toll.DOUBLE_DELAY)
		check.call(rings.size() == 2 and scene.volley._material.get_shader_parameter("radius") == toll.RADIUS
			and Vector2(scene.volley.position.x, scene.volley.position.z).is_equal_approx(toll.source),
			"Die Schraffur zeigt Ursprung und Reichweite der Glocke auch beim zweiten Schlag")
		var blocks: PackedVector4Array = scene.volley._material.get_shader_parameter("blocks")
		for mould in run.game.room.pillars:
			check.call(Vector4(mould.position.x, mould.position.y, mould.end.x, mould.end.y) in blocks,
				"Die Schraffur schneidet jede Gussform mit denselben Kanten aus")
		scene._physics_process(toll.remaining)
		check.call(not scene.volley.visible and toll.recovery > 0.0, "Beim Konter erlischt die Warnung")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _crossfire(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://crossfire-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.seed_value = 2
	scene.journey.depart()
	var run: Descent = scene.descent
	for state in run.floors:
		state.visited.assign([run.Dungeon.ENTRY, run.Dungeon.HUB, run.Dungeon.EXIT])
	run.depth = 2
	run.restore(run.Dungeon.EXIT, run.visited, true, 100)
	scene._safe = scene.Checkpoint.encode(scene.journey)
	run._wave = 1
	run._setup_wave()
	scene._begin()
	var game := run.game
	check.call(game.enemies.size() == 3, "Ein Trio erscheint am Glockentor")
	if game.enemies.size() == 3:
		game.hero_pos = Vector2.ZERO
		game.enemies[0].pos = Vector2(-1, -6)
		game.enemies[1].pos = Vector2(0, -2.35)
		game.enemies[2].pos = Vector2(1.7, -3.2)
		scene._physics_process(0.1)
		check.call(scene.threat.visible and scene.volley.visible
			and scene.threat._material.get_shader_parameter("half_length") > 0
			and scene.volley._material.get_shader_parameter("half_length") > 0,
			"Beide Angriffsbahnen sind ohne Ton am Boden sichtbar")
		await tree.process_frame
		await tree.process_frame
		var hud := scene.get_node("HUD")
		check.call(hud._enemy_bars.size() == 3, "Drei eigene Zielflächen")
		for i in [2, 0, 1]:
			var rect: Rect2 = hud._enemy_bars[i]
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = rect.get_center()
			event.pressed = true
			scene._unhandled_input(event)
			check.call(game.target_index == i, "Jede Wache lässt sich am Balken auswählen")
		scene._physics_process(game.enemies[1].fighter.windup - 0.21)
		check.call(game.parry_target() == 1 and game.parry() and game.target_index == 1,
			"F und Eingabe wählen dieselbe bedrohliche Bahn der Salve")
		game.enemies[1].fighter.interrupt()
		scene._update_view(0.0)
		check.call(scene.threat.visible and not scene.volley.visible, "Die verbleibende Warnung bleibt lesbar")
		var bow: Rect2 = hud._enemy_bars[2]
		game.enemies[0].fighter.take_damage(999)
		scene._update_view(0.0)
		await tree.process_frame
		await tree.process_frame
		check.call(hud._enemy_bars.size() == 2 and scene._enemy_at(bow.get_center()) == 2,
			"Beim Tod einer Wache bleibt der Klick auf den Ascheschützen stabil")
		game.hero.take_damage(999)
		var restart := InputEventKey.new()
		restart.pressed = true
		restart.keycode = KEY_R
		scene._input(restart)
		check.call(scene.descent._wave == 0 and scene.descent._waves == run._waves
			and not scene.game.squad and not scene.threat.visible and not scene.volley.visible,
			"R nach dem Tod im Trio stellt das erste Paar ohne alte Warnungen wieder her")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _chant_scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-chant-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	var run: Descent = scene.descent
	run.depth = 1
	run.restore(run.Dungeon.EXIT, [], true, 100)
	scene._begin()
	var game := run.game
	var hud := scene.get_node("HUD")
	check.call(game.enemies.size() == 2, "Das Duett erscheint am Schacht")
	if game.enemies.size() == 2:
		var gnome := game.enemies[1]
		game.hero_pos = game.warden_pos.move_toward(game.hero_pos, 2.5)
		scene._physics_process(0.1)
		await tree.process_frame
		await tree.process_frame
		check.call(scene.threat.visible and scene.threat._material.get_shader_parameter("inner_radius") == 1.75
			and hud._chant_thread().size() > 2 and hud._enemy_score(gnome).contains("Geschützt"),
			"Stumm bleiben Ringkontur, Faden und das geschützte Ziel erkennbar")
		var cantor := game.warden
		run.skills.gain(100)
		game.attack(1)
		scene._cast(true)
		check.call(game.warden == gnome.fighter and cantor.interrupted and run.skills.energy == 70,
			"Bei gewähltem Gnom unterbricht Bannschlag den Kantor und erhält die Zielraute")
		scene._physics_process(0.1)
		check.call(not scene.threat.visible and hud._chant_thread().is_empty()
			and not hud._enemy_score(gnome).contains("Geschützt"), "Unterbrechung beendet Ring und Faden")
		cantor.advance_attack(cantor.recovery, game.hero, false)
		check.call(not hud._chant_thread().is_empty(), "Nach der Erholung ist der Faden zurück")
		gnome.fighter.take_damage(99)
		check.call(hud._chant_thread().is_empty(), "Kein verwaister Faden nach dem Tod des Gnoms")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _lever_scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-pour-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	var run: Descent = scene.descent
	run.depth = 2
	run.restore(run.Dungeon.ENTRY, [], true, 100)
	run._wave = 3
	run._setup_wave()
	scene._begin()
	await tree.process_frame
	await tree.process_frame
	var hud := scene.get_node("HUD")
	var channel := run.channel
	var grip: Vector2 = hud._screen(Descent.Channel.LEVER, 1.0)
	check.call(channel != null and hud.target_at(grip) == channel, "Der Zughebel ist am Griff anklickbar")
	if channel:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = grip
		run.skills.learn("wall")
		scene._quick(9)
		event.button_index = MOUSE_BUTTON_RIGHT
		scene._unhandled_input(event)
		check.call(scene._aiming and run.game.route.is_empty() and run.magic.active.is_empty()
			and channel.ready, "Rechtsklick auf den Hebelgriff löst weder Wand noch Hebel aus")
		event.button_index = MOUSE_BUTTON_LEFT
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		scene._unhandled_input(key)
		check.call(not scene._aiming and not run.game.route.is_empty() and run.game.route[-1] == channel.LEVER,
			"Die Taste E beendet das Zielen und führt zum Hebel")
		run.move_to(run.game.hero_pos)
		scene._unhandled_input(event)
		check.call(not run.game.route.is_empty() and run.game.route[-1] == channel.LEVER
			and not channel.warning, "Der Klick wirkt erst in Reichweite")
		for tick in 90:
			scene._physics_process(1.0 / 60)
			if channel.warning:
				break
		check.call(channel.warning and run.game.hero_pos.distance_to(channel.LEVER) <= channel.REACH
			and scene.sluice.visible, "In Reichweite wird die markierte Gussrinne aktiviert")
		scene._open_pause()
		scene._physics_process(2.0)
		check.call(channel.warning, "Pause hält die Vorwarnung an")
		scene.pause_menu.close()
		var game := run.game
		game.hero_pos = Vector2.ZERO
		var vampire := game.enemies[0]
		vampire.pos = Vector2(-0.2, -1.6)
		game.horde = true
		vampire.begin_attack(game.hero_pos, game.hero_pos, game.room)
		var book := Descent.Loot.make("book_frost")
		run._place(book, Vector2(-2.1, -1.3))
		scene._physics_process(0.2)
		scene._update_view(0.0)
		await tree.process_frame
		await tree.process_frame
		var mark: Vector2 = hud._screen(vampire.pos, 2.3) + Vector2.UP * 24
		check.call(hud._alerts.any(func(rect: Rect2): return rect.has_point(mark)) and not hud._targets.has(book),
			"Das Ausrufezeichen des Vampirs bleibt neben dem Buch sichtbar")
		check.call(scene.threat.visible and scene.sluice.surface.get_shader_parameter("charge") > 0
			and scene.sluice.surface.render_priority < scene.threat._material.render_priority,
			"Blutkreis und Schraffur warnen gleichzeitig, der Kreis bleibt im Vordergrund")
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _gate_scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-gate-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.completed = true
	scene.journey.depart()
	var run: Descent = scene.descent
	for state in run.floors:
		state.visited.assign([run.Dungeon.ENTRY, run.Dungeon.HUB, run.Dungeon.EXIT])
	run.depth = 2
	run.restore(run.Dungeon.EXIT, run.visited, true, 100)
	scene._begin()
	scene._save()
	var rolled := run._reward()
	var form := run.game.enemies[0].resonance
	run.game.hero.take_damage(100)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_R
	scene._input(key)
	run = scene.descent
	var restored := run._reward()
	var same_loot := (rolled == null and restored == null) or (
		rolled and restored and restored.id == rolled.id and restored.bonus == rolled.bonus)
	check.call(not form.is_empty() and run.game.enemies[0].resonance == form and same_loot,
		"R holt dieselbe Eigenschaft und Beute zurück")
	var hud := scene.get_node("HUD")
	for kind in Descent.SKELETONS:
		for variant in ["step", "hollow"]:
			var game := run.game
			game.setup([kind], Vector2.ZERO)
			game.hero.hp = game.hero.max_hp
			var guard := game.enemies[0]
			game.hero_pos = Vector2.LEFT * 1.7
			guard.pos = Vector2.ZERO
			guard.resonance = variant
			scene._spawn()
			var title := "Schrittfänger" if variant == "step" else "Hohlklang"
			check.call(hud._enemy_score(guard).contains(title), "Eigenschaft schon vor dem Angriff · " + title)
			scene._physics_process(0.1)
			var area: WarningArea = scene.volley
			var fixed := area.position
			var center := game.hero_pos if variant == "step" else guard.pos
			var radius := 1.3 if variant == "step" else 3.0
			var inner := 0.0 if variant == "step" else 1.5
			check.call(scene.threat.visible == not guard.line and area.visible
				and Vector2(fixed.x, fixed.z).is_equal_approx(center)
				and is_equal_approx(area._material.get_shader_parameter("radius"), radius)
				and area._material.get_shader_parameter("inner_radius") == inner
				and area._material.get_shader_parameter("delayed") == true,
				"Getrenntes Bodenzeichen beim Ausholen · %s · %s" % [kind, title])
			scene._physics_process(guard.fighter.windup)
			var pending := guard.aftershock
			scene._open_pause()
			scene._physics_process(2.0)
			scene.pause_menu.close()
			check.call(guard.aftershock == pending, "Pause hält auch den Nachschlag an")
			scene._physics_process(0.35)
			check.call(not scene.threat.visible and area.visible and area.position == fixed
				and area._material.get_shader_parameter("charge") > 0.5
				and hud._enemy_score(guard).contains(title), "Nachschlag lädt am alten Ort · " + title)
			guard.fighter.take_damage(100)
			scene._update_view(0.0)
			check.call(not area.visible, "Kein Bodenzeichen nach dem Tod · " + title)
	DirAccess.remove_absolute(scene.store.path)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _key(root: Window, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _click(root: Window, button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _skill_scene(check: Callable, id: String) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-combo-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene._new_game()
	var skills: Descent.Skills = scene.journey.skills
	skills.gain(500)
	_key(tree.root, KEY_K)
	_click(tree.root, scene.skills.get_node("Specialize"))
	_click(tree.root, scene.skills.training.get_node(id))
	_key(tree.root, KEY_ESCAPE)
	var saved: Variant = scene.store.read()
	check.call(saved and saved.skills.specialization == id and not scene.skills.visible,
		"Die Auswahl im Dorf speichert sofort und kehrt zur Übersicht zurück · " + id)
	scene.journey.depart()
	var run: Descent = scene.descent
	run.depth = 2
	run.restore(run.Dungeon.CHAMBER, [run.Dungeon.ENTRY, run.Dungeon.HUB, run.Dungeon.EXIT], true, 100)
	scene._start()
	var game := run.game
	var hud := scene.get_node("HUD")
	var counter := id == "counter"
	game.hero_pos = game.warden_pos.move_toward(game.hero_pos, 1.6)
	scene._physics_process(0.1)
	await tree.process_frame
	await tree.process_frame
	check.call(scene.threat.visible and hud.get_node("CastSecond").visible,
		"Vor dem Einsatz sind Warnung und beide Aktionen sichtbar · " + id)
	_key(tree.root, KEY_Q)
	_key(tree.root, KEY_W)
	check.call(skills.energy == skills.MAX_ENERGY and skills.mark_time() == 0,
		"Q und W lösen keine Fähigkeiten aus")
	_click(tree.root, hud.get_node("Cast"))
	scene._physics_process(0.1)
	await tree.process_frame
	await tree.process_frame
	var window := skills.mark_time()
	check.call(window > 0 and scene.threat.visible == not counter and hud.get_node("CastSecond").caption.contains("Jetzt"),
		"Nur Bannschlag beendet die Vorwarnung, der Folgeangriff ist direkt bereit · " + id)
	_key(tree.root, KEY_K)
	_click(tree.root, scene.skills.get_node("Specialize"))
	_key(tree.root, KEY_W)
	scene._physics_process(4.0)
	check.call(skills.mark_time() == window and scene.skills.training.get_node("None").disabled,
		"Im Kampf pausiert die Vorschau und erlaubt weder Abwahl noch Angriff · " + id)
	_key(tree.root, KEY_ESCAPE)
	_key(tree.root, KEY_ESCAPE)
	var hp := game.warden.hp
	_click(tree.root, hud.get_node("CastSecond"))
	check.call(game.warden.hp == hp - (46 if counter else 35) and skills.mark_time() == 0,
		"Der zweite Klick löst die Folgeaktion genau einmal aus · " + id)
	DirAccess.remove_absolute(scene.store.path)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame
