extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Enemy = preload("res://game/enemy.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.returned = true
	check.call(not trip.explore("grove"), "Ohne Hüter bleibt der Nachtwald verborgen")
	trip.freed.append("frost")
	check.call(not trip.explore("grove"), "Ein Hüter allein öffnet noch keinen Weg")
	trip.freed.append("fen")
	var old := Checkpoint.encode(trip)
	old.version = 7
	trip = Checkpoint.decode(old)
	if not trip or not trip.explore("grove"):
		check.call(false, "Mit beiden Hütern ist der Nachtwald auch nach dem Laden zugänglich")
		return
	var saved := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(saved)
	check.call(restored and restored.run.plan.expedition == "grove", "Laden am Waldrand")
	for hidden in [["fen"], ["frost"], ["fen", "grove"], ["grove", "frost"]]:
		var broken := saved.duplicate(true)
		broken.freed = hidden
		check.call(not Checkpoint.decode(broken), "Kein Nachtwald ohne vorherige Befreiungen")
	saved.version = 7
	check.call(not Checkpoint.decode(saved), "In Version 7 gab es noch keinen Nachtwald")
	var home := old.duplicate(true)
	home.freed = ["frost", "fen", "grove"]
	check.call(not Checkpoint.decode(home), "Version 7 kennt den Nachtpfau auch im Dorf nicht")
	home.version = 8
	check.call(Checkpoint.decode(home) != null, "Die Reihenfolge der beiden ersten Siege ist frei")
	home.freed = ["fen", "grove", "frost"]
	check.call(not Checkpoint.decode(home), "Der Nachtpfau kann erst nach beiden anderen Hütern heimkehren")
	_paths(check)
	_cross(trip, check)
	if "moth" in Enemy.STATS:
		_eyes(check)
		await _trip(check)
	else:
		check.call(false, "Der Nachtpfau bewacht den Wald")


func _paths(check: Callable) -> void:
	for value in [0, 1, 2, 3, 42, 1873, 2828, 999999999]:
		var plan := Dungeon.new(value, 0, Dungeon.VERSION, "grove")
		for index in 4:
			var room := plan.room(index)
			var points: Array[Vector2] = []
			if plan.stairs(index).is_finite():
				points.append(plan.stairs(index))
				var base := room.hall.treads.front() as AABB
				var steps := Rect2(base.position.x, base.position.z, base.size.x, base.size.z)
				check.call(not room.hall.gaps.any(func(gap): return gap.intersects(steps)),
					"Keine Treppen über dem Abgrund")
			if index == Dungeon.ENTRY:
				points.append(Dungeon.START)
			if index == Dungeon.CACHE:
				points.append(Dungeon.CACHE_LOOT)
			for direction in room.doors:
				points.append(room.door_point(direction))
				points.append(room.arrival(direction))
			for point in points:
				check.call(not room.path(points[0], point).is_empty(),
					"Seed %d im Wald, Ort %d mit Zugang zu %v" % [value, index, point])


func _cross(trip: Journey, check: Callable) -> void:
	var trap := trip.run.hazard
	var game := trip.run.game
	game.alert = true
	var center := game.hero_pos
	trap.advance(1.3, game, false)
	check.call(trap.line and trap.warning and trap.contains(center), "Vorwarnung am Standort")
	var axis := trap.start.direction_to(trap.end)
	check.call(trap.contains(center + axis * 2) and trap.contains(center - axis.orthogonal() * 2),
		"Beide Arme des Sporenkreuzes treffen")
	check.call(not trap.contains(center + axis * 2 + axis.orthogonal() * 2),
		"Zwischen den Spuren bleibt Platz")
	var hp := game.hero.hp
	trap.advance(1.7, game, false)
	check.call(game.hero.hp == hp - trap.DAMAGE, "Auch am Schnittpunkt nur einmal Schaden")
	trap.advance(trap.RESET, game, false)
	var next := trap.start.direction_to(trap.end)
	check.call(absf(axis.dot(next)) > 0.6 and absf(axis.dot(next)) < 0.8, "Das nächste Kreuz dreht sich")
	trap.advance(1.7, game, true)
	check.call(game.hero.hp == hp - trap.DAMAGE, "Schutz wirkt auch gegen Sporen")


func _eyes(check: Callable) -> void:
	var foe := Enemy.new("moth", Vector2(0, 1))
	var room := preload("res://game/room.gd").new()
	var target := Vector2(2, 1)
	var hero := Enemy.Fighter.new(Enemy.Fighter.HERO)
	var axis := Vector2.ZERO
	for i in 2:
		foe.begin_attack(target, target, room)
		var across := foe.center.direction_to(foe.end)
		check.call(foe.contains(target) and foe.contains(foe.end) and foe.contains(foe.center)
			and not foe.contains(target + across.orthogonal() * 1.65), "Zwei Augen mit Ausweg")
		if i:
			check.call(is_zero_approx(across.dot(axis)), "Zweiter Falterschlag wechselt die Achse")
		axis = across
		foe.advance_attack(foe.fighter.windup, hero, target, room)
		check.call(hero.hp == hero.max_hp - (i + 1) * foe.fighter.damage, "Ein Treffer unter beiden Augen")
		foe.advance_attack(foe.fighter.recovery, hero, target, room)


func _trip(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-grove-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	var trip := Journey.new(1873)
	trip.returned = true
	scene.journey = trip
	scene._begin()
	scene.game.hero_pos = Village.RESIDENT
	scene._target = Village.RESIDENT
	scene._town_step(Pilgrim.STEP)
	var action := scene.menu.get_node_or_null("Grove") as Button
	check.call(not action or not action.visible, "Odo bietet keinen gesperrten Zugang an")
	scene.menu.close()
	trip.freed.assign(["fen", "frost"])
	scene._begin()
	scene.game.hero_pos = Village.RESIDENT
	scene._target = Village.RESIDENT
	scene._town_step(Pilgrim.STEP)
	if not action or not action.is_visible_in_tree():
		check.call(false, "Odo öffnet den Nachtwald")
		scene.free()
		return
	check.call(not action.has_focus() and action.get_rect().size.y >= 44, "Bewusste Reise über den Dialog")
	action.pressed.emit()
	var descent := trip.run
	if not descent:
		check.call(false, "Aufbruch in den Wald")
		scene.free()
		return
	check.call(not scene.menu.visible and scene.store.read().run.plan.expedition == "grove", "Ankunft gesichert")
	for index in [0, 1, 3, 1, 2]:
		if index != 0 and not Pilgrim.visit(descent, index):
			check.call(false, "Raumwechsel im Nachtwald")
			break
		var woods := scene.get_node_or_null("Crypt/Grove")
		check.call(woods and woods.has_node("Spores") and woods.has_node("Caps"), "Eigener Wald mit Pilzen und Sporen")
		check.call(woods.has_node("Soil") and woods.has_node("Ledge"),
			"Abgebrochene Erdkanten und Bodenmodule der Waldgruben")
		var fern := woods.get_node_or_null("RedFern") as MultiMeshInstance3D
		check.call(fern and fern.multimesh.instance_count > 100 and woods.has_node("FallenLeaf"),
			"Rote Wedel und Laub liegen in eigenen Gruppen am Rand der Gruben")
		if index == Dungeon.ENTRY:
			descent.game.alert = true
			descent.hazard.advance(1.3, descent.game, false)
			scene._update_view(0.0)
			check.call(scene.eruption.visible and scene.has_node("Crossing")
				and scene.get_node("Crossing").visible, "Zwei sichtbare Gefahrenbahnen")
			scene._restart()
			trip = scene.journey
			descent = trip.run
		elif index == Dungeon.EXIT:
			check.call(descent.game.enemies[0].kind == "moth" and descent.warded, "Mit Segen zum Nachtpfau")
			var foe: Enemy = descent.game.enemies[0]
			var target := foe.pos + Vector2.UP
			foe.begin_attack(target, target, descent.game.room)
			scene._update_view(0.0)
			check.call(scene.threat.visible and scene.volley.visible, "Zwei sichtbare Augenflecken")
			for eye in [scene.threat, scene.volley]:
				var ink: ShaderMaterial = eye.get_child(0).mesh.material
				var trap: ShaderMaterial = scene.eruption.get_child(0).mesh.material
				check.call(ink.get_shader_parameter("attacker") == foe.pos
					and ink.render_priority > trap.render_priority
					and trap.get_shader_parameter("warded") == true,
					"Beide Augen prüfen Sicht vom Falter und bleiben vor dem gedämpften Sporenkreuz")
			foe.advance_attack(foe.fighter.windup, descent.game.hero, foe.pos + Vector2.DOWN * 3,
				descent.game.room)
			scene._update_view(0.0)
			check.call(not scene.threat.visible and not scene.volley.visible, "Die Warnungen erlöschen zusammen")
			check.call(scene.bursts.active.any(func(event): return event.kind == "pollen"),
				"Auf die Ankündigung folgen goldene Pollen")
			scene._restart()
			trip = scene.journey
			descent = trip.run
			check.call(descent.warded and not scene.crossing.visible, "Segen und Pause der Falle beim Neuladen")
		if descent.guarded() and not Pilgrim.fight(descent):
			check.call(false, "Kampf im Nachtwald")
			break
		scene._add_figures()
		scene._update_view(0.0)
		await tree.process_frame
	check.call(descent.ground().size() == 1 and descent.ground().keys()[0].id == "halberd"
		and descent.ground().keys()[0].rare, "Seltene Hellebarde beim Nachtpfau")
	check.call(Pilgrim.visit(descent, descent.HOME) and scene.in_village()
		and "grove" in scene.store.read().freed and not trip.completed, "Rückkehr unabhängig vom Brunnen")
	check.call(scene.village.has_node("Moth") and scene.village.get_node("Moth").visible,
		"Der Nachtpfau findet zu Odos Laterne")
	var moth := scene.village.get_node_or_null("Moth") as Node3D
	if moth:
		var start: Vector3 = moth.position
		scene.village.commemorate(true, trip.freed)
		scene.village._process(0.27)
		check.call(scene.village.is_processing() and moth.position != start,
			"Der Falter fliegt auch nach Abschluss der Hauptgeschichte")
		scene.village.commemorate(true)
		check.call(not moth.visible and not scene.village.is_processing(), "Eine neue Reise übernimmt keine Gäste")
	scene.free()
	await tree.process_frame
