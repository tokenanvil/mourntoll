extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	var run := Descent.new(1873)
	for depth in Descent.DEPTHS:
		run.depth = depth
		for index in Dungeon.CHAMBER + 1:
			if index == Dungeon.CHAMBER and depth != Descent.DEPTHS - 1:
				continue
			run.restore(index, [], false, 100)
			var room := run.game.room
			var spawn := run.game.hero_pos
			for destination in run.connections():
				var point := run.threshold(destination)
				check.call(not room.path(spawn, point).is_empty() and point.length() > 8,
					"Ebene %d, Raum %d führt bis zur entfernten Schwelle %d" % [depth, index, destination])
			var reach := room.bounds.end.x - 2.0
			check.call(not room.path(spawn, Vector2(reach, 0)).is_empty()
				and not room.path(spawn, Vector2(-reach, 0)).is_empty(),
				"Beide Seitenschiffe in Raum %d auf Ebene %d sind begehbar" % [index, depth])
			for block in room.hall.blocks():
				check.call(room.bounds.encloses(block) and not room.walkable(block.get_center()),
					"Der Aufbau bei %s liegt in der Halle und sperrt den Weg" % block.get_center())
		_entrance(run.plan, depth, check)
	_crossings(check, 10, 306)
	_crossings(check, Dungeon.LARGE_ROOMS, 540)
	_salt_approaches(check)
	_foundry_paths(check)
	await _camera(check)


func _salt_approaches(check: Callable) -> void:
	for seed_value in range(128) + [1873, 999898099]:
		var run := Descent.new(seed_value)
		run.depth = 1
		for covered in [true, false]:
			run.restore(Dungeon.ENTRY, [], true, 100)
			var game := run.game
			var posts := game.enemies
			if posts.size() != 2:
				check.call(false, "Im Salzstollen stehen beide Wachen gleichzeitig am Eingang")
				return
			run.advance(0.1)
			var safe := not game.alert and posts.all(func(foe):
				return not game.room.path(foe.pos, game.hero_pos).is_empty())
			# Erst am mittleren Fels stehen bleiben, dann über seine Ecke hinausgehen.
			var end := Vector2(-1.3, 0.4 if covered else -2.6)
			var walking := run.move_to(end)
			for tick in 120:
				run.advance(1.0 / 60)
				if game.route.is_empty():
					break
			check.call(safe and walking and game.hero_pos.is_equal_approx(end)
				and game.alert and posts[0].waiting == covered and not posts[1].waiting
				and game.room.clear(end, posts[0].pos) != covered,
				"Seed %d im Salzstollen, gedeckter Zugang %s" % [seed_value, covered])


func _crossings(check: Callable, version: int, max_ticks: int) -> void:
	for value in range(1873, 1905):
		var run := Descent.new(value, Descent.Inventory.new(), Descent.Skills.new(), version)
		for depth in Descent.DEPTHS:
			run.depth = depth
			run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
			var connected := run.connections().size() == 3 and run.game.room.hall.wells.size() == 2
			for index in run.connections():
				connected = connected and not run.game.room.path(run.game.hero_pos, run.threshold(index)).is_empty()
			check.call(connected, "Alle drei Abzweige und beide Brunnen bei Seed %d, Ebene %d" % [value, depth])
			var moving := run.travel(Dungeon.EXIT)
			for tick in max_ticks:
				if run.current == Dungeon.EXIT:
					break
				run.advance(1.0 / 60.0)
			check.call(moving and run.current == Dungeon.EXIT,
				"In höchstens %.1f Sekunden durch die Wegscheide bei Seed %d, Ebene %d" % [max_ticks / 60.0, value, depth])


func _entrance(plan: Dungeon, depth: int, check: Callable) -> void:
	var crypt := Crypt.new()
	var room := plan.room(Dungeon.ENTRY)
	var landing := plan.stairs(Dungeon.ENTRY)
	crypt.build(room, plan.seed_value, landing, false, depth)
	var well := crypt.get_node_or_null("DarkWell")
	check.call(well != null and well.has_node("Water"), "Im Eingang schimmert das Wasser im Brunnenschacht")
	var center := room.hall.wells[0].get_center()
	var left := center + Vector2.LEFT * 2
	var right := center + Vector2.RIGHT * 2
	check.call(not room.clear(left, right) and room.path(left, right).size() > 1,
		"Der Brunnen sperrt die Schlagbahn, lässt sich aber umgehen")
	check.call(crypt.has_node("Gate") and not room.walkable(landing + Vector2.UP),
		"Das Tor hinter der obersten Stufe ist ein Hindernis")
	check.call(crypt.floor_height(landing) > 0.8 and crypt.floor_height(landing + Vector2.RIGHT) > 0.8
		and crypt.floor_height(landing + Vector2.DOWN * 2.5) < 0.3,
		"Der breite Treppenlauf führt vom Hallenboden aufs Podest")
	crypt.set_loot(PackedVector2Array([landing]))
	check.call(crypt._loot.get_child(0).position.y > 0.8, "Auch ein abgelegter Beutel steht auf dem Podest")
	check.call(crypt.find_children("*", "OmniLight3D", true, false).size() <= 8,
		"Das Licht der Halle bleibt im Budget des Mobile-Renderers")
	var behind := Vector3(center.x - 2, 0, center.y - 2)
	crypt.reveal([behind], Vector3(12, 9.8, 12), 1)
	check.call(not well.visible and not room.walkable(center),
		"Der ausgeblendete Brunnenschacht bleibt gesperrt")
	crypt.reveal([], Vector3(12, 9.8, 12))
	check.call(well.visible and not crypt._spans.is_empty(), "Freie Sicht auf Brunnen und Gewölbe")
	for arch in crypt._spans:
		var pier: MultiMeshInstance3D = crypt._spans[arch][0]
		var foot := crypt._bounds[crypt._obstacles.find(pier)].get_center()
		foot.y = 0.0
		crypt.reveal([foot], Vector3.UP, 1, 0.06)
		check.call(pier.get_instance_shader_parameter("fade_out") == 0.5
			and arch.get_instance_shader_parameter("fade_out") == 0.5,
			"Ein Bogen verschwindet zusammen mit der verdeckenden Stütze")
		break
	crypt.build(plan.room(Dungeon.HUB), plan.seed_value + 1, Vector2.INF, false, depth)
	check.call(crypt.find_children("Water", "MeshInstance3D", true, false).size() == 2
		and not crypt.has_node("Gate") and crypt.floor_height(landing) == 0,
		"Die Wegscheide hat zwei Brunnen und keine alte Treppe")
	check.call(crypt.find_children("*", "OmniLight3D", true, false).size() <= 8,
		"Auch die drei Türen und beide Brunnen der Wegscheide halten das Lichtbudget ein")
	crypt.free()


func _camera(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	# Ohne Fenster ist die Standardfläche quadratisch und verdeckt den unteren Rand nie.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-hall-%d.json" % OS.get_process_id()
	scene.sound.levels.path = scene.store.path + ".audio"
	viewport.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	_fade(scene, check)
	var hud := scene.get_node("HUD")
	var ring: PlaneMesh = scene.threat.get_child(0).mesh
	var stairs: Array[AABB] = scene.game.room.hall.treads
	for mark: PlaneMesh in [scene.halo.mesh, scene.goal.mesh, ring]:
		check.call(mark.subdivide_width > 0 and mark.material.get_shader_parameter("landing_height") == stairs[-1].end.y,
			"Ziel, Lichthof und Warnung folgen dem Höhenprofil der Treppe")
	var area: Rect2 = scene.game.room.bounds
	var edge := Vector2(area.position.x + 1, area.end.y - 1)
	scene.game.hero_pos = edge
	scene._update_view(0.0)
	await tree.process_frame
	await tree.process_frame
	var enemy: Rect2 = hud._enemy_bars.front()
	check.call(scene._enemy_at(enemy.get_center()) == 0,
		"Die entfernte Wache lässt sich am Lebensbalken anwählen")
	var near: float = scene.camera.size
	for tick in 12:
		_scroll(scene, MOUSE_BUTTON_WHEEL_DOWN)
	_overview(scene, check)
	for tick in 12:
		_scroll(scene, MOUSE_BUTTON_WHEEL_UP)
	check.call(is_equal_approx(scene.camera.size, near), "Das Mausrad führt zurück zur Kampfansicht")
	for step in 10:
		for foe in scene.game.enemies:
			foe.fighter.take_damage(foe.fighter.hp)
		if not scene.game.reserve:
			break
		scene.game._reinforce(1.0)
		scene._add_figures()
	check.call(scene.game.enemies.size() == 54 and not scene.game.pending_groups(), "Auch die Reserve ist besiegt")
	for point in [edge, -edge]:
		scene.game.hero_pos = point
		scene._update_view(1.0)
		await tree.process_frame
		await tree.process_frame
		var field := viewport.get_visible_rect()
		check.call(field.grow(-150).has_point(scene.camera.unproject_position(scene.hero.position)),
			"In der entfernten Hallenecke bleibt die Figur im Bild")
		check.call(hud._targets.is_empty(), "Keine Ersatzschilder am Bildrand der Halle")
	for tick in 8:
		_scroll(scene, MOUSE_BUTTON_WHEEL_DOWN)
	for index in scene.descent.connections():
		var threshold: Vector2 = hud._screen(scene.descent.threshold(index))
		check.call(viewport.get_visible_rect().has_point(threshold) and hud.target_at(threshold) == index,
			"Die sichtbare Schwelle %d ist in der Übersicht direkt anklickbar" % index)
	for tick in 8:
		_scroll(scene, MOUSE_BUTTON_WHEEL_UP)
	scene.descent.entered.disconnect(scene._save)
	scene.game.hero_pos = scene.game.room.hall.wells[0].get_center() - Vector2(2, 2)
	scene._update_view(0.06)
	var known: Array[int] = [Dungeon.ENTRY]
	scene.descent.restore(Dungeon.HUB, known, false, 100)
	var well := scene.get_node("Crypt/DarkWell") as MultiMeshInstance3D
	check.call(well.visible and not well.get_instance_shader_parameter("fade_out"),
		"Ein neuer Raum übernimmt keine laufende Überblendung")
	check.call(ring.material.get_shader_parameter("landing_height") == 0.0,
		"Die Wegscheide übernimmt keine unsichtbaren Stufen")
	scene.descent.depth = 2
	scene.descent.restore(Dungeon.CHAMBER, known, true, 100)
	for tick in 12:
		_scroll(scene, MOUSE_BUTTON_WHEEL_DOWN)
	_overview(scene, check)
	scene.sound.stop()
	viewport.queue_free()
	await tree.process_frame


func _overview(scene, check: Callable) -> void:
	var area: Rect2 = scene.game.room.bounds
	var field: Rect2 = scene.get_viewport().get_visible_rect().grow_individual(-12, -84, -12, -108)
	for i in 4:
		var corner := area.position + area.size * Vector2(i % 2, i >> 1)
		var pixel: Vector2 = scene.camera.unproject_position(Vector3(corner.x, 0, corner.y))
		check.call(field.has_point(pixel) and not scene.camera.is_position_behind(Vector3(corner.x, 0, corner.y)),
			"Die Übersicht zeigt Ecke %d von %s zwischen Gegneranzeige und Aktionsleiste" % [i, area.size])


func _fade(scene, check: Callable) -> void:
	var well := scene.get_node("Crypt/DarkWell") as MultiMeshInstance3D
	var water := well.get_node("Water") as MeshInstance3D
	var center: Vector2 = scene.game.room.hall.wells[0].get_center()
	var start: Vector2 = scene.game.hero_pos
	scene.game.hero_pos = center - Vector2(2, 2)
	scene._update_view(0.06)
	var half: Variant = well.get_instance_shader_parameter("fade_out")
	check.call(well.visible and half is float and half > 0.0 and half < 1.0
		and water.get_instance_shader_parameter("fade_out") == half,
		"Brunnen und Wasser blenden gemeinsam aus")
	scene._open_pause()
	scene._physics_process(1.0)
	check.call(well.get_instance_shader_parameter("fade_out") == half, "Pause hält die Überblendung an")
	scene.pause_menu.close()
	scene.game.hero_pos = start
	scene._update_view(0.04)
	var reverse: Variant = well.get_instance_shader_parameter("fade_out")
	check.call(reverse is float and reverse > 0.0 and reverse < half, "Umkehren blendet ohne Sprung ein")
	scene.game.hero_pos = center - Vector2(2, 2)
	scene._update_view(0.15)
	check.call(not well.visible and not scene.game.room.walkable(center), "Freie Sicht bei voller Deckung")
	scene.game.hero_pos = start
	scene._update_view(0.07)
	var back: Variant = well.get_instance_shader_parameter("fade_out")
	check.call(well.visible and back is float and back > 0.0 and back < 1.0, "Der Brunnen kehrt weich zurück")
	scene._update_view(0.2)
	check.call(well.visible and well.get_instance_shader_parameter("fade_out") == 0.0,
		"Nach dem Einblenden ist der Aufbau wieder vollständig sichtbar")


func _scroll(scene: Node, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = button
	scene._unhandled_input(event)
	scene._update_view(0.0)


func _foundry_paths(check: Callable) -> void:
	for version in range(1, Dungeon.VERSION + 1):
		var trip := Descent.new(42, Descent.Inventory.new(), Descent.Skills.new(), version)
		trip.depth = 2
		trip.restore(Dungeon.ENTRY, [], true, 100)
		check.call((trip.channel != null) == (version >= 3), "Rinne nur in der großen Halle ab Generator 3")
		trip.restore(Dungeon.EXIT, [], true, 100)
		check.call(trip.channel == null and not trip.pull_lever(), "Keine Rinne am Glockentor")
	var seeds := range(128)
	seeds.append(999793370)
	for value in seeds:
		var run := Descent.new(value)
		run.depth = 2
		run.restore(Dungeon.ENTRY, [], true, 100)
		var room := run.game.room
		var channel := run.channel
		var powder := run.game.powder
		check.call(powder != null and powder.POINTS.all(func(p: Vector2):
			return (room.walkable(p) and not channel.contains(p)
				and not room.path(Dungeon.START, p).is_empty())), "Freie Pulverstrecke · %d" % value)
		check.call(channel != null, "Die große Glutgießerei hat eine Gussrinne")
		if not channel:
			return
		if value == 999793370:
			check.call(run.plan.fallback and run.plan.seed_value == 2828, "Ersatzplan in der Gießerei")
		# Ein umlaufender trockener Weg von mehr als einem Figurendurchmesser
		# erhält alle Verbindungen, auch wenn die Gussrinne gerade gefährlich ist.
		var apron: Rect2 = channel.AREA.grow(1.0)
		var clear := room.bounds.encloses(apron) and not room.obstacles().any(func(block):
			return apron.intersects(block))
		check.call(clear and not apron.has_point(Dungeon.START)
			and not room.path(Dungeon.START, channel.LEVER).is_empty(),
			"Gussrinne und Umweg sind frei, der Hebel ist erreichbar bei Seed %d" % value)
		for index in run.connections():
			var door := run.threshold(index)
			check.call(not apron.has_point(door) and not room.path(channel.LEVER, door).is_empty(),
				"Trockene Schwelle %d bei Seed %d" % [index, value])
		run._wave = 2
		run._setup_wave()
		run.game.warden_pos = channel.LEVER if value % 2 else channel.AREA.get_center()
		run.game.warden.take_damage(999)
		var book: Vector2 = run.ground().values()[0]
		check.call(not channel.AREA.grow(0.5).has_point(book) and book.distance_to(channel.LEVER) >= 1.0
			and not room.path(Dungeon.START, book).is_empty(), "Frostbuch liegt frei bei Seed %d" % value)
