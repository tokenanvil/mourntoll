extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Room = preload("res://game/room.gd")
const Duel = preload("res://game/duel.gd")
const Village = preload("res://art/village.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = Descent.Dungeon
const Mill = Dungeon.Mill
const Pumpworks = preload("res://art/pumpworks.gd")


func run(check: Callable) -> void:
	_crystals(check)
	_sites(check)
	for district in [Village.MILLER, Village.SEXTON]:
		await _crossing(district, check)
	for bank: String in Mill.BANKS:
		_replacement(bank, check)
		await _pumpworks(bank, check)


func _first_view(scene: Duel, check: Callable) -> void:
	var tree := scene.get_tree()
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	var crypt: Crypt = scene.get_node("Crypt")
	var shaders := crypt._shaders
	check.call(not shaders.is_empty(), "Raumshader bereits im Titelbild vorbereiten")
	for file in DirAccess.get_files_at("res://art"):
		if file.ends_with(".gdshader"):
			var shader: Shader = load("res://art/" + file)
			check.call(shaders.has(shader) and shaders[shader].is_valid() and shaders[shader] == shader.get_rid(),
				"Vor dem Aufbruch beim Renderer angemeldet " + file)
	check.call(scene.menu.visible and not crypt.visible and not scene.descent,
		"Vorbereitung öffnet keine Räume und startet keine Reise")


func _crossing(district: Vector2, check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-trail-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	if district == Village.MILLER:
		await _first_view(scene, check)
	scene._begin()
	scene.game.hero_pos = district
	scene._update_view(0.0)
	var mill := district == Village.MILLER
	var place := "Erlenbruch" if mill else "Frostchor"
	var hud := scene.get_node("HUD")
	await tree.process_frame
	await tree.process_frame
	var mist := scene.village.get_node("Mist")
	scene._open_pause()
	await tree.process_frame
	await tree.process_frame
	var rest: float = mist.elapsed
	await tree.process_frame
	await tree.process_frame
	check.call(rest == mist.elapsed and not mist.can_process(), "Die Pause hält den Nebel an")
	scene.pause_menu.close()
	await tree.process_frame
	await tree.process_frame
	check.call(rest < mist.elapsed, "Nach der Pause zieht der Nebel weiter")
	var targets: Dictionary = hud.get("_targets")
	var trail := Village.FEN if mill else Village.FROST
	check.call(targets.has_all([district, trail, Village.STAIRS]) and not targets.has(Vector2.ZERO),
		"Bewohner, Nebenpfad und Abstieg ohne Rückwegweiser zum Platz")
	var rect: Rect2 = targets[trail]
	check.call(hud.target_at(rect.get_center()) == trail, "Pfad separat anklickbar")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = targets[Village.STAIRS].get_center()
	click.pressed = true
	scene._unhandled_input(click)
	scene._physics_process(Pilgrim.STEP)
	check.call(not scene.game.route.is_empty(), "Zuerst führt der Weg zum Abstieg")
	click.position = rect.get_center()
	scene._unhandled_input(click)
	for i in 180:
		if not scene.in_village():
			break
		scene._physics_process(Pilgrim.STEP)
	if scene.in_village():
		check.call(false, "Nebenpfad nach " + place)
	else:
		var run: Descent = scene.descent
		check.call(hud.place(run) == place and not scene.village.visible, "Gebietsname und Szenenwechsel")
		var original := scene.store.read()
		check.call(original and original.run.plan.expedition == run.plan.expedition, "Ankunft gespeichert")
		run.game.alert = true
		run.hazard.advance(1.3, run.game, false)
		scene._update_view(0)
		var area := scene.get_node_or_null("Eruption") as Node3D
		check.call(area and area.visible, "Falle hat eine sichtbare Vorwarnung")
		var ink: ShaderMaterial = area.get_child(0).mesh.material
		var blocks: Variant = ink.get_shader_parameter("blocks")
		var gap := run.game.room.hall.gaps[0]
		check.call(blocks is PackedVector4Array and Vector4(gap.position.x, gap.position.y,
			gap.end.x, gap.end.y) in blocks and ink.get_shader_parameter("trap") == true,
			"Die Falle spart Lücken aus, ohne eine Sichtlinie zum Angreifer zu verlangen")
		scene._open_pause()
		var progress := run.hazard.progress
		scene._physics_process(2.0)
		check.call(run.hazard.progress == progress, "Pause hält die Warnung an")
		scene.pause_menu.close()
		scene._restart()
		run = scene.descent
		for index in [0, 1, 3, 1, 2]:
			if index != 0 and not Pilgrim.visit(run, index):
				check.call(false, "Raumwechsel " + place)
				break
			var crypt := scene.get_node("Crypt")
			var ground := crypt.get_node_or_null("Fen" if mill else "Frost")
			check.call(ground and ground.get_child_count() >= 4, "Eigene Landschaft in " + place)
			check.call(crypt.has_node("Gate") == (index in [0, 2]), "Treppe mit Tor nur an Start und Ziel")
			check.call(ground and ground.has_node("Fireflies" if mill else "Snow"),
				"Irrlichter oder Schnee in " + place)
			if ground:
				_water(ground, run.game.room, run.plan.seed_value + index, mill, check)
			if not mill and index == 2:
				var warning: ShaderMaterial = scene.threat.get_child(0).mesh.material
				var cuts: Variant = warning.get_shader_parameter("blocks")
				check.call(cuts is PackedVector4Array and Vector4(-6, -8, -4, 5) in cuts
					and warning.get_shader_parameter("block_count") == run.game.room.hall.blocks().size(),
					"Der Ring des Eisuhus kennt die Spalten und Deckungen des Blauen Doms")
			if run.guarded() and not Pilgrim.fight(run):
				check.call(false, "Kampf " + place)
				break
			scene._add_figures()
			scene._update_view(0.1)
			await tree.process_frame
			await tree.process_frame
			check.call(not area or not area.visible, "Nach dem Kampf keine Gefahrenmarkierung")
		check.call(Pilgrim.visit(run, Descent.HOME) and scene.in_village() and scene.village.visible,
			"Rückkehr mit funktionierender Dorfansicht")
		var path := "Mill/Stag" if mill else "Churchyard/Owl"
		var visitor := scene.village.get_node_or_null(path) as Node3D
		check.call(visitor and visitor.is_visible_in_tree(), "Befreiter Hüter am Ufer nach " + place)
		if visitor:
			var before: float = visitor.get("_time")
			await tree.process_frame
			await tree.process_frame
			check.call(visitor.get("_time") > before, "Der Hüter bewegt sich friedlich")
			scene.journey = scene.store.read()
			scene._begin()
			check.call(scene.village.get_node(path) == visitor and visitor.is_visible_in_tree(),
				"Beim Laden keine doppelten Tiere")
			scene.game.hero_pos = district
			scene._target = district
			scene._town_step(Pilgrim.STEP)
			var story := scene.menu.accessibility_description
			check.call(scene.menu.visible and story.contains("Moorhirsch" if mill else "Eisuhu"),
				"Das Dorf erinnert sich an die Rettung")
			scene.menu.close()
			if mill:
				scene._target = Village.FEN
				scene._town_step(Pilgrim.STEP)
				check.call(scene.descent and scene.descent.plan.expedition == "fen",
					"Auch nach der Rettung führt der Weg in den Erlenbruch")
			scene.journey = Duel.Journey.new(42)
			scene._begin()
			check.call(not visitor.is_visible_in_tree(), "Eine neue Reise beginnt unbeeinflusst")
	scene.free()
	await tree.process_frame


func _sites(check: Callable) -> void:
	var crypt := Crypt.new()
	for seed_value in [42, 1873]:
		for area: String in Dungeon.Expedition.IDS:
			var plan := Dungeon.new(seed_value, 0, Dungeon.VERSION, area)
			for index in [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE, Dungeon.EXIT]:
				var room := plan.room(index)
				crypt.build(room, seed_value + index, plan.stairs(index), index == Dungeon.EXIT)
				var land := crypt._land
				var frost := area == Dungeon.Expedition.FROST
				var grove := area == Dungeon.Expedition.GROVE
				var tag := "%s %d · %d" % [area, index, seed_value]
				var posts := land.get_node_or_null("ColdPost" if frost else "DoorPost") as MultiMeshInstance3D
				var steps := land.get_node_or_null("Slate" if frost else "Sill") as MultiMeshInstance3D
				check.call(posts and steps and posts.multimesh.instance_count == 2 * room.doors.size()
					and steps.multimesh.instance_count == 11 * room.doors.size(), "Freie Übergänge · " + tag)
				if index == Dungeon.CACHE:
					var motif := "Flower" if grove else ("SnowStar" if frost else "Thorns")
					var candles := land.get_node_or_null("Candles") as MultiMeshInstance3D
					var start := room.arrival(room.doors[0])
					check.call(land.has_node(motif) and candles and candles.multimesh.instance_count == 36
						and (not grove or land.has_node("Petals"))
						and not room.path(start, Dungeon.CACHE_LOOT).is_empty(), "Schrein und Fund · " + tag)
				elif index == Dungeon.HUB:
					if grove:
						var caps := land.get_node("Caps") as MultiMeshInstance3D
						check.call(caps.multimesh.mesh == preload("res://art/wardrobe.gd").part_mesh("Cap")
							and caps.multimesh.instance_count >= 52, "Pilzring · " + tag)
					elif frost:
						check.call(land.has_node("Sunken") and land.has_node("Starpoint"), "Versunkener Stern · " + tag)
					else:
						check.call(land.has_node("Handrail") and land.has_node("Plank"), "Bohlen mit Geländer · " + tag)
				elif index == Dungeon.EXIT:
					if grove:
						var spots := land.get_node_or_null("Eyes") as MultiMeshInstance3D
						check.call(spots and spots.multimesh.instance_count == 4, "Vier Augenflecken · " + tag)
					else:
						var arch := land.get_node_or_null("ArchStone") as MultiMeshInstance3D
						check.call(arch and arch.multimesh.instance_count == (64 if frost else 59)
							and land.has_node("ChoirPillar") and land.has_node("Pendant"), "Offene Chorbögen · " + tag)
	crypt.free()


func _crystals(check: Callable) -> void:
	var plan := Dungeon.new(1873, 0, Dungeon.VERSION, Dungeon.Expedition.FROST)
	var room := plan.room(Dungeon.ENTRY)
	var crypt := Crypt.new()
	crypt.build(room, plan.seed_value, plan.stairs(Dungeon.ENTRY), false)
	var low := crypt.get_node_or_null("Frost/Footing") as MultiMeshInstance3D
	var high := crypt._obstacles[0]
	var crystal := high.get_node_or_null("Quartz") as MeshInstance3D
	check.call(crystal and low and low.multimesh.instance_count == room.hall.piers.size()
		and crypt.has_node("Frost/Needles"), "Kristalldeckung mit dauerhaftem Sockel und Eisnadeln")
	if crystal and low:
		var uv: PackedVector2Array = crystal.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var tip := false
		for point in uv:
			if point.distance_to(Vector2(0.5, 1)) < 0.001:
				tip = true
				break
		check.call(Vector2.ZERO in uv and tip
			and crystal.material_override.shader == preload("res://art/quartz.gdshader"),
			"Facetten geben die Höhe bis zur Spitze an den Kristallshader weiter")
		var at := room.hall.piers[0].get_center()
		crypt.reveal([Vector3(at.x - 2, 0, at.y - 2)], Duel.VAULT_OFFSET, 1)
		check.call(not high.visible and low.visible and not room.walkable(at),
			"Hinter dem Kristall bleibt der Sockel sichtbar und unpassierbar")
		crypt.reveal([], Duel.VAULT_OFFSET)
		check.call(high.visible, "Bei freier Sicht erscheint der Aufbau wieder")
	crypt.free()


func _water(ground: Node3D, room: Room, value: int, mill: bool, check: Callable) -> void:
	var rocks := ground.get_node_or_null("Reef") as MultiMeshInstance3D
	var water := ground.get_node("Water") as MeshInstance3D
	check.call(rocks and rocks.multimesh.mesh == preload("res://art/outcrop.gd").mesh()
		and is_equal_approx(rocks.material_override.get_shader_parameter("tide"), water.position.y),
		"Die Felskante hat dieselbe Wasserhöhe wie der Raum")
	var batch := ground.get_node_or_null("Water/Lilies" if mill else "Water/Floes") as MultiMeshInstance3D
	check.call(batch and batch.multimesh.instance_count >= 24,
		"Seerosen und Eisschollen als Instanzen auf dem Wasser")
	if not batch:
		return
	if mill:
		var lilies := preload("res://art/models.gd").mesh(preload("res://art/flora.glb"), "Lily")
		check.call(batch.multimesh.mesh == lilies and ground.has_node("Fern") and ground.has_node("Cattail"),
			"Gemeinsame Blender-Seerosen, Blattwedel und Rohrkolben im Erlenbruch")
	else:
		var floe := preload("res://art/models.gd").mesh(preload("res://art/coast.glb"), "Floe")
		check.call(batch.multimesh.mesh == floe and ground.has_node("Bank") and ground.has_node("Ledge"),
			"Schollen und Uferkanten aus der Blender-Bibliothek")
	var afloat := true
	var inside := false
	var outside := false
	# Der Headless-Renderer gibt für jede Instanz die Identität zurück.
	var edge: PackedVector3Array = batch.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var parts := preload("res://art/waterline.gd").layout(room, value)
	check.call(parts.transforms.size() == batch.multimesh.instance_count, "Vollständiger Instanzsatz")
	for placement in parts.transforms:
		var point := Vector2(placement.origin.x, placement.origin.z)
		afloat = afloat and not room.walkable(point)
		if room.bounds.has_point(point):
			inside = true
			for vertex in edge:
				var p: Vector3 = placement * vertex
				afloat = afloat and room.hall.gaps.any(func(gap: Rect2): return gap.has_point(Vector2(p.x, p.z)))
		else:
			outside = true
	check.call(afloat and inside and outside, "Nur in den Wasserlöchern und vor dem Ufer")
	check.call(batch.multimesh.mesh.get_surface_count() == 1, "Ein gemeinsames Netz für alle Gruppen")


func _replacement(bank: String, check: Callable) -> void:
	var mill := Mill.new(1873)
	mill.bank = bank
	var room := mill.machine([Vector2i.DOWN, Vector2i.LEFT])
	var gaps := room.hall.gaps.duplicate()
	# Verstelle das Rad durch einen zusätzlichen Pfeiler. Der Raum speichert
	# die Hindernisse beim Aufbau, deshalb die gestörte Karte neu aufbauen.
	room.hall._pier(Mill.WHEEL)
	var broken := Room.new(room.variant, room.doors, 0, room.hall)
	check.call(not mill.fallback and not broken.walkable(Mill.WHEEL), "Unpassierbare Radsperre simuliert")
	var safe := mill._validate(broken)
	check.call(mill.fallback and mill.bank == bank and safe.hall.gaps == gaps
		and not safe.path(safe.arrival(Vector2i.DOWN), mill.enemy()).is_empty()
		and not safe.path(mill.enemy(), Mill.WHEEL).is_empty()
		and not safe.path(Mill.WHEEL, Mill.REWARD).is_empty()
		and not safe.path(Mill.REWARD, safe.door_point(Vector2i.LEFT)).is_empty(),
		"Der Ersatzplan erhält das Ufer und macht den ganzen Weg frei · " + bank)


func _jara(scene: Duel) -> void:
	scene.game.hero_pos = Village.MILLER
	scene._target = Village.MILLER
	scene._town_step(Pilgrim.STEP)


func _pumpworks(bank: String, check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-mill-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.returned = true
	scene.journey.freed.append("fen")
	scene._begin()
	_jara(scene)
	var menu := scene.menu
	check.call(menu._mill.visible and menu._study.visible
		and not menu._study.get_rect().intersects(menu._mill.get_rect()),
		"Jara bietet Unterricht und Schöpfwerk getrennt an")
	if bank == Mill.WEST:
		menu._study.pressed.emit()
		check.call(scene.skills.book.visible and "lure" in scene.journey.skills.spells
			and scene.in_village(), "Der Unterricht startet keinen Ausflug")
		scene.skills.close()
		scene.skills.close()
		_jara(scene)
		check.call(menu._mill.visible and not menu._study.visible, "Das Schöpfwerk bleibt nach dem Unterricht")
	menu._mill.pressed.emit()
	if scene.descent:
		scene._portal()
		_jara(scene)
		check.call(not menu._mill.visible and not menu._study.visible, "Kein neuer Ausflug beim Torbesuch")
		menu.close()
		scene._portal()
		await _weir(scene, bank, check)
	else:
		check.call(false, "Jara öffnet den Weg zum Schöpfwerk")
	scene.sound.stop()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scene.store.path + suffix):
			DirAccess.remove_absolute(scene.store.path + suffix)
	scene.free()
	await tree.process_frame


func _click_device(scene: Duel, check: Callable) -> void:
	var hud := scene.get_node("HUD")
	scene._update_view(0.0)
	await scene.get_tree().process_frame
	await scene.get_tree().process_frame
	if not hud._targets.has(Descent.MILL_DEVICE):
		check.call(false, "Wehr oder Radsperre anklickbar")
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hud._targets[Descent.MILL_DEVICE].get_center()
	scene._unhandled_input(click)
	for tick in 600:
		scene._physics_process(Pilgrim.STEP)
		if scene.game.route.is_empty():
			break


func _weir(scene: Duel, bank: String, check: Callable) -> void:
	var run := scene.descent
	var mill := run.plan.mill
	var hud := scene.get_node("HUD")
	check.call(hud.place(run) == "Schöpfwerk" and Pilgrim.visit(run, Dungeon.HUB),
		"Vom trockenen Einstieg zum Wehr")
	var land: Pumpworks = scene.get_node("Crypt/Pumpworks")
	var panel := scene.weir
	await _click_device(scene, check)
	if not panel.visible:
		check.call(false, "Der Klick öffnet das Wehrmodell")
		return
	check.call(scene._paused() and panel._confirm.disabled and land.lock.visible
		and not hud._targets.has(Dungeon.EXIT), "Ohne Wahl bleibt der Maschinenraum versperrt")
	panel._choices[bank].pressed.emit()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	scene._input(key)
	check.call(not panel.visible and not mill.bank and Dungeon.EXIT not in run.connections(),
		"Esc verwirft die Vorschau")
	key.keycode = KEY_E
	scene._unhandled_input(key)
	scene._physics_process(Pilgrim.STEP)
	if not panel.visible:
		check.call(false, "E öffnet das Wehr nach dem Abbruch erneut")
		return
	var model: Room = panel._preview[bank]
	panel._choices[bank].pressed.emit()
	panel._confirm.pressed.emit()
	check.call(scene.sound._source == run.threshold(Dungeon.EXIT) and not scene.has_node("Crypt/Guide"),
		"Das Läuten bleibt ohne Wegweiser am Boden erhalten")
	var other := Mill.EAST if bank == Mill.WEST else Mill.WEST
	check.call(not panel.visible and mill.bank == bank and not land.lock.visible
		and not land._channels[bank].visible and land._channels[other].visible and not run.use_mill(),
		"Nur die bestätigte Rinne fällt trocken · " + bank)
	var closed := land.get_node_or_null("Gate_" + bank) as MeshInstance3D
	var open := land.get_node_or_null("Gate_" + other) as MeshInstance3D
	check.call(closed and open and closed.position.y < open.position.y, "Schütz am trockenen Kanal abgesenkt")
	if not Pilgrim.visit(run, Dungeon.EXIT):
		check.call(false, "Maschinenraum nach der Wahl erreichbar")
		return
	var kind := run.game.enemies[0].kind
	run.game.hero.take_damage(100)
	key.keycode = KEY_R
	scene._input(key)
	run = scene.descent
	check.call(run.plan.mill.bank == bank and run.game.enemies[0].kind == kind and run.guarded()
		and run.game.room.hall.gaps == model.hall.gaps and run.game.room.hall.piers == model.hall.piers,
		"Modell, Wache und Wasserstand stimmen nach R überein · " + bank)
	_machine_water(scene, check)
	land = scene.get_node("Crypt/Pumpworks")
	var rotor := land.wheel.get_node_or_null("Rotor") as MeshInstance3D
	var mill_rotor := scene.village.get_node_or_null("Mill/Waterwheel/Rotor") as MeshInstance3D
	check.call(rotor and mill_rotor and rotor.mesh == mill_rotor.mesh and land.has_node("MachineBed")
		and land.lock.has_node("WheelStop"), "Das Schöpfwerk nutzt das Modell der Dorfmühle mit eigener Sperre")
	var still := land.wheel.transform
	scene._physics_process(0.1)
	check.call(land.wheel.is_visible_in_tree() and land.wheel.transform == still and land.lock.visible
		and not run.use_mill(), "Das Rad steht im Kampf hinter seiner Sperre")
	if not Pilgrim.fight(run):
		check.call(false, "Sieg vor dem Rad")
		return
	await _click_device(scene, check)
	scene._physics_process(0.2)
	var saved := scene.store.read()
	check.call(not land.lock.visible and land.wheel.transform != still and run.ground().size() == 1
		and Dungeon.CACHE in run.connections() and saved and saved.run.plan.mill.released
		and saved.run.ground().size() == 1, "Klick löst die Sperre, dreht das Rad und sichert den Fund")
	var turning := land.wheel.transform
	check.call(scene.sound._source == run.threshold(Dungeon.CACHE), "Das Läuten weist zum offenen Steg")
	scene._open_pause()
	scene._physics_process(0.2)
	check.call(land.wheel.transform == turning, "Die Pause hält das Rad an")
	scene.pause_menu.close()


func _machine_water(scene: Duel, check: Callable) -> void:
	var game := scene.game
	var water := Vector2(0, 5)
	var dry := Vector2(0, 7)
	var surface: MeshInstance3D = scene.get_node("Crypt/Pumpworks/Water")
	check.call(surface.is_visible_in_tree() and surface.position.y < 0
		and game.room.path(game.hero_pos, water).is_empty() and not game.room.path(game.hero_pos, dry).is_empty(),
		"Auf dem Wasser gibt es kein Laufziel")
	scene.journey.skills.learn("wall")
	scene._quick(9)
	var motion := InputEventMouseMotion.new()
	motion.position = scene.camera.unproject_position(scene._world(dry))
	scene._input(motion)
	check.call(scene._aiming and scene.wall_preview.visible, "Flammenwand am trockenen Ufer möglich")
	motion.position = scene.camera.unproject_position(scene._world(water))
	scene._input(motion)
	var rejected: Vector2 = scene.get_node("HUD").rejected_wall
	check.call(not scene.wall_preview.visible and rejected.distance_to(water) < 0.05,
		"Zielvorschau weist das Wasser zurück")
	scene._cancel_aim()
	var start := game.hero_pos
	check.call(not game.move_to(water), "Kein Laufbefehl ins Wasser")
	scene._physics_process(0.3)
	check.call(game.hero_pos == start and game.room.walkable(game.hero_pos), "Die Figur bleibt am Ufer")
