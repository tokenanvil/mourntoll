extends RefCounted

const Village = preload("res://art/village.gd")
const Duel = preload("res://game/duel.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Tomb = preload("res://game/tomb_story.gd")


func run(check: Callable) -> void:
	await _arena(check)
	_light_groups(check)
	var targets := [Village.SMITH, Village.MERCHANT, Village.RESIDENT, Village.STAIRS]
	for target: Vector2 in targets:
		check.call(not Village.walkable(Village.landmark(target)),
			"Brunnen und Personen stehen außerhalb der Laufwege")
	check.call(Village.path(Village.START, Village.STAIRS).size() == 1, "Freier Weg vom Start zur Treppe")
	check.call(Village.path(Village.MILLER, Village.SEXTON).size() > 1, "Der Weg umgeht die Ruinen")
	check.call(not Village.walkable(Village.Paths.EAST * 3.9 + Village.Paths.FRONT * 1.1),
		"Der Mauerstumpf sperrt den Boden in der rechten Spur")
	check.call(not Village.walkable(Village.Paths.FRONT * 9.5)
		and not Village.walkable(Village.Paths.FRONT * -6.0), "Die Ruinen begrenzen den Platz")
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	_square(village, check)
	var lights := village.find_children("*", "Light3D", true, false)
	check.call(not lights.is_empty(), "Das Dorf hat eigene Lichtquellen")
	var dust := village.get_node_or_null("BronzeDust") as MultiMeshInstance3D
	check.call(dust and dust.multimesh.instance_count == 16 and dust.multimesh.mesh is BoxMesh,
		"Die sechzehn Bronzewürfel teilen sich einen Zeichenaufruf")
	if dust:
		village._process(0.5)
		var rise: float = dust.material_override.get_shader_parameter("rise")
		check.call(is_equal_approx(rise, 0.115) and dust.custom_aabb.end.y > 1.5,
			"Staub steigt mit 23 Zentimetern pro Sekunde und bleibt oben sichtbar")
		village._process(7.0)
		check.call(is_equal_approx(dust.material_override.get_shader_parameter("rise"), 0.225),
			"Beim Umlauf bleibt der Restweg erhalten")
	village.hide()
	check.call(not village.is_processing(), "Der Bronzestaub pausiert im Gewölbe")
	check.call(lights.all(func(light): return not light.is_visible_in_tree()),
		"Die Lichter des Dorfs leuchten nicht ins Gewölbe")
	village.show()
	check.call(village.is_processing(), "Nach der Rückkehr steigt wieder Bronzestaub auf")
	check.call(lights.any(func(light): return light.is_visible_in_tree()),
		"Bei der Rückkehr ist das Dorf beleuchtet")
	village.commemorate(true)
	check.call(village.get_node("Memorial").is_visible_in_tree() and not village.is_processing(),
		"Die Namenstafel hängt am Brunnen und der Bronzestaub ruht")
	village.commemorate(false)
	check.call(not village.get_node("Memorial").visible and village.is_processing(),
		"Eine neue Reise beginnt wieder vor dem Fund")
	village.commemorate(false, [], [Tomb.RILL, Tomb.NICHE])
	village.commemorate(false, [], [Tomb.RILL, Tomb.NICHE])
	check.call(village.has_node("Mill/Handbasin") and village.has_node("Churchyard/Rubbing")
		and village.find_children("*", "Label3D", true, false).filter(func(n): return n.name == "Inscription").size() == 1,
		"Jaras Handbecken und Ivos Abdruck bestehen nebeneinander und bleiben Einzelstücke")
	village.commemorate(false)
	check.call(not village.get_node("Mill/Handbasin").visible and not village.get_node("Churchyard/Rubbing").visible,
		"Eine neue Reise blendet die beiden Andenken aus")
	village.free()
	await _idle(tree, check)
	await _trace(tree, check)


func _square(village: Node3D, check: Callable) -> void:
	var stairs := Village.landmark(Village.STAIRS)
	var plate := village.get_node_or_null("Memorial/Plaque") as MeshInstance3D
	check.call(plate and plate.get_parent().position.is_equal_approx(Vector3(stairs.x, 0, stairs.y)),
		"Die Namenstafel steht direkt am Abstieg")
	var label := village.get_node("Memorial").find_children("*", "Label3D", false, false)
	check.call(plate and label.size() == 1 and label[0].position.z > plate.position.z + plate.get_aabb().end.z,
		"Die Namen stehen vor der Tafel und bleiben lesbar")


func _light_groups(check: Callable) -> void:
	var place := preload("res://art/village_parts.gd").new()
	place._box(Vector3.ZERO, Vector3(30, 0.6, 30), Color("2c2530"))
	for side in [-1, 1]:
		place._place(Vector2(side * 9.0, 1.0))
		for i in 100:
			place._box(Vector3(0, 0, i * 0.01), Vector3.ONE, Color("a66b42"))
		place._box(Vector3.UP, Vector3.ONE, Color("ffce70"), Basis.IDENTITY, true)
	place._finish()
	var counts := []
	var glow := 0
	for group: MultiMeshInstance3D in place.get_children():
		check.call(group.multimesh.use_colors and group.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			"Auch getrennte Dorfteile behalten Farben und Schatten")
		var surface := group.material_override
		if surface is ShaderMaterial:
			counts.append(group.multimesh.instance_count)
			check.call(surface.shader != Village.Ashlar.MASONRY
				and surface.get_shader_parameter("surfaces") == Village.Ashlar.SURFACES
				and surface.get_shader_parameter("grain") == Village.Ashlar.grain(),
				"Das Dorf nutzt einen eigenen Shader mit unverändertem Relief und Oberflächenatlas")
		else:
			glow += group.multimesh.instance_count
	counts.sort()
	check.call(counts == [1, 100, 100] and glow == 2,
		"Grundplatte und beide Häuserreihen bekommen eigene Lichtbereiche, beide Fenster bleiben erhalten")
	place.free()


func _idle(tree: SceneTree, check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-idle-%d.json" % OS.get_process_id()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene._begin()
	var hud := scene.get_node("HUD")
	hud._changed = Time.get_ticks_msec() - 1000
	var draws := []
	hud.draw.connect(func(): draws.append(true))
	await tree.process_frame
	await tree.process_frame
	var initial := draws.size()
	scene._physics_process(1.0 / 60)
	await tree.process_frame
	await tree.process_frame
	check.call(initial > 0 and draws.size() == initial and hud._targets.has(Village.STAIRS),
		"Ruhende Dorfansicht behält ihre Klickziele ohne erneuten HUD-Aufbau")
	hud.reject(Vector2.ONE)
	scene._physics_process(1.0 / 60)
	await tree.process_frame
	await tree.process_frame
	var marked := draws.size()
	hud._until = 0
	scene._physics_process(1.0 / 60)
	await tree.process_frame
	await tree.process_frame
	check.call(marked > initial and draws.size() > marked, "Ein Fehlklick erscheint und verschwindet auch im Stand")
	# Die Projektion im Dorf kann der letzten Spielerbewegung um ein Bild folgen.
	scene.game.hero_pos = Village.SEXTON
	scene._update_view(0.0)
	await tree.process_frame
	await tree.process_frame
	var label: Rect2 = hud._targets[Village.SEXTON]
	scene.camera.position += Vector3(0.25, 0, -0.25)
	hud.refresh_view()
	await tree.process_frame
	await tree.process_frame
	check.call(label != hud._targets[Village.SEXTON],
		"Im Dorf folgt Ivos Klickfläche auch im Stand der letzten Kamerabewegung")
	scene.sound.stop()
	scene.free()


func _trace(tree: SceneTree, check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var path := "user://trace-%d.json" % Time.get_ticks_usec()
	scene.store.path = path
	scene.sound.levels.path = path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey = Duel.Journey.new(1873)
	scene.journey.depart()
	scene.descent.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	scene._begin()
	check.call(not scene.has_node("Crypt/Trace"), "Keine Bodenspur zur freiwilligen Kammer")
	check.call(scene.descent.travel(Dungeon.CACHE), "Die freiwillige Kammer bleibt zugänglich")
	_walk(scene)
	check.call(scene.descent.current == Dungeon.CACHE, "Der Weg zur Kammer gelingt mit einem Klick")
	var hud := scene.get_node("HUD")
	await tree.process_frame
	await tree.process_frame
	for mirror in scene.trace._mirrors:
		check.call(mirror is MeshInstance3D and mirror.has_node("Silver")
			and is_equal_approx(mirror.position.y, scene.trace.HEIGHT),
			"Beide Spiegel drehen ihre Silberscheibe auf Strahlhöhe")
	for point in [Tomb.NEAR, Tomb.FAR]:
		var glass: Vector2 = hud._screen(point, scene.trace.HEIGHT)
		check.call(not hud._targets.values().any(func(rect): return rect.grow(20).has_point(glass))
			and hud.target_at(glass) == point, "Das Glas bleibt sichtbar und direkt anklickbar")
	if hud.target_at(hud._screen(Tomb.NEAR, scene.trace.HEIGHT)) == Tomb.NEAR:
		_click(tree.root, hud._screen(Tomb.NEAR, scene.trace.HEIGHT))
		_walk(scene)
		scene._resume = scene.store.read()
		check.call(scene._resume and scene._resume.run.plan.story.progress == 1,
			"Der erste Dreh schreibt von selbst den Zwischenstand")
		if scene._resume:
			scene._continue()
			_key(tree.root, KEY_0 + scene.journey.inventory.action_key("portal"))
			_click(tree.root, hud.size * 0.5, MOUSE_BUTTON_RIGHT)
			scene._physics_process(0.35)
			check.call(scene.journey.visiting and scene.journey.keepsakes.is_empty(),
				"Nach dem Laden führt das Tor ins Dorf ohne Andenken")
			_key(tree.root, KEY_0 + scene.journey.inventory.action_key("portal"))
			_click(tree.root, hud.size * 0.5, MOUSE_BUTTON_RIGHT)
			scene._physics_process(0.35)
			await tree.process_frame
			await tree.process_frame
			_click(tree.root, hud._screen(Tomb.FAR, scene.trace.HEIGHT))
			_walk(scene)
			check.call(scene.descent.plan.story.solved() and scene.store.read().run.plan.story.solved()
				and scene.has_node("Crypt/Trace/Inscription") and scene.get_node("Crypt/Trace/Inscription").visible,
				"Der zweite Spiegel macht die Inschrift sichtbar und speichert die Lösung")
			check.call("Nische gelöst" in hud._message and "Heimkehr" in hud._message,
				"Die Lösung weist auf den Zeitpunkt für Ivos Abdruck hin")
	await _rill(tree, scene, check)
	scene.sound.stop()
	scene.free()
	await tree.process_frame
	for ending in ["", ".bak", ".audio"]:
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)


func _rill(tree: SceneTree, scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(1874)
	scene.journey.depart()
	scene.descent.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	scene._start()
	var hud := scene.get_node("HUD")
	await tree.process_frame
	await tree.process_frame
	check.call(hud.target_at(hud._screen(Tomb.WEDGE, 0.8)) == Tomb.WEDGE
		and not scene.trace.pool.visible, "Keil und Griff lassen sich vor der trockenen Rinne wählen")
	_key(tree.root, KEY_E)
	_walk(scene)
	check.call("Rinne gelöst" in hud._message and "Heimkehr" in hud._message,
		"Der Keil genügt, das Becken erfordert keinen weiteren Klick")
	check.call(scene.trace.has_node("Channel") and scene.trace.has_node("Basin")
		and scene.trace.get_node("Wedge") is MeshInstance3D,
		"Rinne, offenes Becken und beweglicher Keil sind eigene Modelle")
	var water := scene.trace.get_node("Rill")
	var start: float = water.mesh.material.get_shader_parameter("fill")
	scene._physics_process(0.55)
	var halfway: float = water.mesh.material.get_shader_parameter("fill")
	check.call(halfway > start and halfway < 1 and not scene.trace.pool.visible and scene.store.read().run.plan.story.solved(),
		"E löst den Keil und speichert sofort, dann läuft das Wasser durch die Rinne")
	scene._physics_process(1.25)
	check.call(scene.trace.pool.visible and water.mesh.material.get_shader_parameter("fill") == 1.0,
		"Die Steinschale füllt sich erst am Ende der Rinne")
	scene._resume = scene.store.read()
	scene._continue()
	check.call(scene.trace.pool.visible and scene.descent.plan.story.solved(),
		"Nach einem Neustart steht bereits Wasser in der Schale")


func _walk(scene: Duel) -> void:
	for tick in 2200:
		scene._physics_process(1.0 / 60)
		if scene.game.route.is_empty():
			break


func _click(window: Window, point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = window.get_final_transform() * point
	event.button_index = button
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _key(window: Window, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _arena(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-arena-village-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene._begin()
	var before := Duel.Checkpoint.encode(scene.journey)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_A
	tree.root.push_input(key)
	var chooser := scene.arena_panel
	check.call(chooser and chooser.visible, "A öffnet die Wahl am Brunnen")
	if chooser:
		chooser.close()
		check.call(Duel.Checkpoint.encode(scene.journey) == before, "Abbrechen lässt den Dorfstand unverändert")
		tree.root.push_input(key)
		chooser.get_node("Confirm").pressed.emit()
		var battle: Duel.Encounter = scene.game
		scene._portal()
		check.call(scene.in_village() and scene.journey.visiting, "Tor auch in der laufenden Arena")
		scene._portal()
		check.call(scene.game == battle and scene.descent.arena.wave == 1, "Dieselbe Welle nach der Rückkehr")
		scene.game.hero.take_damage(9999)
		scene._physics_process(0.1)
		key.keycode = KEY_R
		tree.root.push_input(key)
		check.call(scene.game.hero.hp == scene.game.hero.max_hp and scene.descent.arena.wave == 1,
			"R wiederholt nur die verlorene Welle")
		scene.journey.inventory.pickup(Duel.Loot.make("cap"))
		scene.game.hero.take_damage(9999)
		key.keycode = KEY_D
		tree.root.push_input(key)
		check.call(scene.in_village() and Duel.Checkpoint.encode(scene.journey) == before,
			"D kehrt nach Niederlage mit dem vorherigen Stand heim")
		scene.journey.depart()
		scene.journey.portal()
		check.call(scene.journey.visiting and not scene.journey.enter_arena()
			and scene.journey.portal().is_empty(), "Offenes Tor schließt zweiten Lauf aus")
	scene.sound.stop()
	scene.free()
	await tree.process_frame
