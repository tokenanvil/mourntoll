extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Duel = preload("res://game/duel.gd")


class Probe extends "res://art/hud.gd":
	var lines: Dictionary[String, Rect2] = {}
	var diamonds: Dictionary[Vector2, Color] = {}
	var links: Dictionary[Vector2, bool] = {}
	var edges: Array[Vector4] = []

	func _diamond(p: Vector2, radius: float, color: Color) -> void:
		if p.x > size.x - 267 and p.y < 103:
			diamonds[p] = color
		super._diamond(p, radius, color)

	func _map_link(from: Vector2, to: Vector2, accessible: bool) -> void:
		edges.append(Vector4(from.x, from.y, to.x, to.y))
		links[to] = accessible
		super._map_link(from, to, accessible)

	func _text(center: Vector2, content: String, height: int, color: Color,
			font: Font = Dialog.BODY) -> void:
		var extent := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, height)
		var baseline := Vector2(extent.x * 0.5, font.get_ascent(height))
		lines[content] = Rect2(center - baseline, extent)
		super._text(center, content, height, color, font)


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var camera := Camera3D.new()
	# Für jeden Bildausschnitt die aktuelle Projektion zum Anklicken verwenden.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Duel.VAULT_OFFSET + Vector3.UP * 0.5
	camera.look_at(Vector3.UP * 0.5)
	var hud := Probe.new()
	viewport.add_child(hud)
	hud.size = viewport.size
	camera.size = Duel.Village.VIEW.y
	var town := Journey.new(42)
	hud.reset(town, Duel.Encounter.new(), camera)
	await tree.process_frame
	await tree.process_frame
	check.call(hud._targets.has(Duel.Village.STAIRS) and not hud.lines.has("Dorf"),
		"Das Dorf bleibt ohne schwebende Schilder direkt anklickbar")
	hud.lines.clear()
	await _map_readability(hud, viewport, camera, check)
	await _route_map(hud, viewport, camera, check)
	await _mill_map(hud, camera, check)
	await _volley(hud, camera, check)
	await _notice_space(hud, viewport, camera, check)
	await _patrol(hud, viewport, camera, check)
	var trip := Journey.new(42)
	trip.depart()
	trip.skills.learn("wall")
	await _waiting(hud, viewport, camera, check)
	await _horde(hud, trip, viewport, camera, check)
	await _gate(hud, viewport, camera, check)
	trip.run.game.setup(["hound"], Vector2(7.4, 6.3))
	hud.reset(trip, trip.run.game, camera)
	var pause: Button = hud.get_node_or_null("Pause")
	check.call(pause != null and hud.has_signal("pause_requested"), "Das HUD bietet eine Pausentaste")
	if pause:
		_keyboard(hud, pause, viewport, check)
	hud.set_muted(true)
	var item := Loot.make("maul", "sharp", 4)
	trip.run.ground()[item] = Vector2(6.5, 6)
	var message := "+8 Gold   ·   +100 EP   ·   " + trip.skills.gain(100)
	for extent in [Vector2(1280, 800), Vector2(1728, 800), Vector2(1280, 1280)]:
		viewport.size = Vector2i(extent)
		camera.size = maxf(11.6, 18.56 / extent.aspect())
		hud.size = extent
		hud.lines.clear()
		hud.notice(message)
		hud.queue_redraw()
		await tree.process_frame
		await tree.process_frame
		check.call(hud.lines.has(message) and item.title not in " ".join(hud.lines.keys())
			and hud.target_at(hud._screen(trip.run.ground()[item], 0.25)) == item,
			"Die Meldung bleibt sichtbar, der Fund ohne Namen anklickbar")
		check.call(hud.lines.has("Mana") and hud.lines.has("100 / 100"),
			"Mana und Maximalwert sind auch im Kampf sichtbar")
		var cast: Button = hud.get_node("Cast")
		check.call(cast.visible and cast.text.is_empty() and cast.caption.contains(trip.skills.title())
			and hud.lines.has(cast.caption), "Aktive Fähigkeit bleibt über der Tastenreihe lesbar")
		var score := hud.lines[hud._score(trip.run.game.warden)]
		check.call(score.end.y < cast.position.y,
			"Die Lebenspunkte des Hetzers bleiben über der Leiste")
		_layout(hud, extent, check)
		hud._notice_until = 0
		hud.aim_hint = "Freien Boden wählen"
		check.call(hud._playfield_bottom() <= extent.y - 164, "Zielhinweis der Flammenwand bleibt frei")
		hud.aim_hint = ""
	await _pair(hud, trip.run.game, viewport, camera, check)
	await _distant_pair(hud, trip.run.game, viewport, camera, check)
	await _player_space(hud, trip.run.game, viewport, camera, check)
	await _ambush(hud, trip.run.game, viewport, camera, check)
	await _reward(hud, viewport, camera, check)
	await _near_door(hud, viewport, camera, check)
	await _mold(hud, viewport, camera, check)
	await _readiness(hud, viewport, camera, check)
	hud.defeat()
	check.call(hud.get_node("Restart").has_focus() and (not pause or not pause.visible),
		"Bei Niederlage weicht Pause dem Neustart")
	viewport.free()


func _notice_space(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	trip.skills.learn("wall")
	trip.run.game.wrath.charge = trip.run.game.wrath.REQUIRED
	hud.reset(trip, trip.run.game, camera)
	var message := "Freier Platz · Zauberbuch finden oder im Dorf unter Fähigkeiten [K] belegen."
	for width in [1728, 1280]:
		viewport.size = Vector2i(width, 800)
		hud.size = viewport.size
		hud.lines.clear()
		hud.notice(message)
		await hud.get_tree().process_frame
		await hud.get_tree().process_frame
		var notice := hud.lines[message].grow_individual(29, 6, 29, 6)
		check.call(not notice.intersects(hud.lines["Zauber · Rechtsklick"]),
			"Auch der Rahmen eines langen Hinweises lässt den Zauberhinweis frei")
		check.call(hud._wrath.visible and not notice.intersects(hud._wrath.get_rect()),
			"Auch im breiten Fenster bleibt der Glockenklang neben langen Hinweisen frei")
		check.call(hud._playfield_bottom() < notice.position.y,
			"Gegneranzeigen halten Abstand zum oberen Beschlag der Meldung")
	hud._notice_until = 0


func _map_readability(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(Dungeon.MAX_SEED)
	trip.depart()
	for extent in [Vector2i(1280, 1280), Vector2i(1728, 800), Vector2i(1280, 800)]:
		viewport.size = extent
		hud.size = extent
		camera.size = Duel.HALL_VIEW.y
		for current in [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE, Dungeon.EXIT]:
			var visited: Array[int] = [Dungeon.ENTRY]
			if current != Dungeon.ENTRY:
				visited.append(Dungeon.HUB)
			if current == Dungeon.EXIT:
				visited.append(Dungeon.CACHE)
			trip.run.restore(current, visited, current == Dungeon.ENTRY, 100)
			hud.reset(trip, trip.run.game, camera)
			hud.diamonds.clear()
			hud.links.clear()
			hud.lines.clear()
			hud.queue_redraw()
			await viewport.get_tree().process_frame
			await viewport.get_tree().process_frame
			var filled := hud.diamonds.values().filter(func(c: Color): return c.get_luminance() > 0.5)
			var count := 2 if current == Dungeon.ENTRY else 4
			check.call(hud.diamonds.size() == count and filled.size() == trip.run.visited.size(),
				"Besuchte Räume bleiben ohne Farbe gefüllt, Raum %d bei %s" % [current, extent])
			var open := 0 if trip.run.guarded() else (3 if current == Dungeon.HUB else 1)
			check.call(hud.links.size() == count - 1 and hud.links.values().count(true) == open,
				"Nur jetzt begehbare Verbindungen sind durchgezogen, Raum %d bei %s" % [current, extent])
			var text := " ".join(hud.lines.keys())
			for name in ["Vorkrypta", "Eingang", "Wegscheide", "Grabkammer", "Glockenschacht",
					"Salzstollen", "Rüstung", "Kerze", "Klicke auf den Fund"]:
				check.call(name not in text, "Keine Orts- oder Fundbeschriftung „%s“ bei %s" % [name, extent])
			var seed_line := hud.lines["Seed %d  ·  v%d" % [trip.seed_value, trip.run.plan.version]]
			check.call(seed_line.end.y <= 146 and seed_line.end.x < extent.x
				and hud.diamonds.keys().all(func(p: Vector2): return p.y - 18 > 0 and p.y + 18 < seed_line.position.y),
				"Rauten und Seed bleiben getrennt bei %s" % extent)


func _route_map(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(13)
	trip.depart()
	var run := trip.run
	run.depth = 2
	var visited: Array[int] = [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE]
	for room in [Dungeon.CACHE, Dungeon.SECRET, Dungeon.CACHE, Dungeon.GALLERY, Dungeon.BEND, Dungeon.ARCH]:
		run.restore(room, visited, false, 100)
		visited = run.visited
		hud.reset(trip, run.game, camera)
		hud.edges.clear()
		hud.diamonds.clear()
		hud.lines.clear()
		hud.queue_redraw()
		await viewport.get_tree().process_frame
		await viewport.get_tree().process_frame
		var hidden := Dungeon.SECRET not in visited
		var points := hud.diamonds.keys()
		var separate := true
		for i in points.size():
			for j in i:
				separate = separate and points[i].distance_to(points[j]) >= 28
		check.call(separate and hud.edges.size() == run.plan.chart(visited).size()
			and points.size() == (6 if hidden else (7 if Dungeon.GALLERY not in visited else 8)),
			"Die Karte zeigt nur bekannte Räume und Abzweige ohne Überlappungen")
		if room == Dungeon.CACHE:
			var target := run.SEAM if hidden else Dungeon.SECRET
			check.call(hud.target_at(hud._screen(run.threshold(target))) == target
				and "Lichtspalt" not in " ".join(hud.lines.keys()),
				"Erst beim Entdecken wird der unbeschriftete Lichtspalt zum Durchgang")
		if room == Dungeon.ARCH:
			check.call(hud.edges.size() == 9 and "Glockentor" not in " ".join(hud.lines.keys()),
				"Die Schleife schließt sich, ohne die Torwache zu verraten")


func _mill_map(hud: Probe, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.returned = true
	trip.freed.append("fen")
	trip.explore(Dungeon.Mill.ID)
	var run := trip.run
	for phase in 3:
		if phase == 1:
			run.plan.set_bank(Dungeon.Mill.WEST)
			run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT], false, 100)
		elif phase == 2:
			run.plan.mill.released = true
		hud.reset(trip, run.game, camera)
		hud.links.clear()
		hud.diamonds.clear()
		hud.lines.clear()
		hud.ring()
		await hud.get_tree().process_frame
		await hud.get_tree().process_frame
		var seed_line := hud.lines["Seed %d  ·  v%d" % [trip.seed_value, run.plan.version]]
		check.call(hud.diamonds.size() == 4 and hud.diamonds.keys().all(func(p: Vector2):
			return p.y > 18 and p.y + 18 < seed_line.position.y), "Alle vier Orte bleiben innerhalb der Karte")
		check.call(hud.links.size() == 4 and hud.links.values().count(true) == [1, 2, 4][phase],
			"Die Karte öffnet erst das Wehr und dann beide Enden des Rückstegs")
		if phase > 0:
			var note := hud.lines["West trocken" + (" · Rad frei" if phase == 2 else "")]
			check.call(not note.intersects(seed_line), "Die Karte lässt den Wasserstand frei")
		check.call("Schöpfwerk" not in " ".join(hud.lines.keys()) and not hud.lines.has("Über den Steg zum Einstieg."),
			"Kein Ortsname oder vorgegebener Weg im Schöpfwerk")
	var top := hud.size.y - 189
	for y: float in [top - 100, top - 42, top - 10]:
		var angle := hud._wave_angle(y, 98.0)
		check.call(y + sin(angle) * 98.0 + 1.25 < top, "Die Glockenwelle endet vor dem Hinweis")


func _volley(hud: Probe, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var game := trip.run.game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_axe", "skeleton_axe"], Vector2.ZERO, [Vector2(-4, -1), Vector2(-2, -1)])
	hud.reset(trip, game, camera)
	game.advance(0.8)
	for step in 4:
		if step == 1:
			game.hero_pos.x = -6
		elif step == 2:
			game.hero_pos.x = -4
			check.call(game.parry(), "Der direkte Pfeil der Salve ist parierbar")
		elif step == 3:
			game.advance(0.26)
		hud.lines.clear()
		hud.queue_redraw()
		await hud.get_tree().process_frame
		await hud.get_tree().process_frame
		check.call(hud.lines.has("Pfeilsalve") == (step < 3) and hud.lines.has("F") == (step == 0),
			"Salve und F bei Gefahr, Ausweichen, Parade und Kontakt im Schritt %d" % step)


func _patrol(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var saved := camera.position
	var trip := Journey.new(1877)
	trip.depart(Dungeon.LARGE_ROOMS)
	var run := trip.run
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	run.travel(Dungeon.EXIT)
	for i in 165:
		run.advance(1.0 / 60)
	var hero := run.game.hero_pos
	camera.position = Duel.VAULT_OFFSET + Vector3(hero.x, 0.5, hero.y)
	camera.size = Duel.HALL_VIEW.y
	hud.reset(trip, run.game, camera)
	for extent in [Vector2i(1280, 800), Vector2i(1728, 800), Vector2i(1280, 1280)]:
		viewport.size = extent
		hud.size = extent
		hud.lines.clear()
		hud.queue_redraw()
		await viewport.get_tree().process_frame
		await viewport.get_tree().process_frame
		check.call(not hud.lines.has("Streiftrupp naht") and not hud.lines.has("Meide die markierten Stellen.")
			and not hud.lines.has("!") and not run.guarded(), "Freier Boden vor der Ankunft bei %s" % extent)
	for i in 54:
		run.advance(1.0 / 60)
	hud.lines.clear()
	hud.queue_redraw()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	check.call(hud.lines.has("Die Ausgänge bleiben offen.")
		and hud.target_at(hud._screen(run.threshold(Dungeon.EXIT))) == Dungeon.EXIT
		and not hud.lines.has("Streiftrupp naht"), "Auch mit Streiftrupp bleibt die Tür zum Schacht wählbar")
	camera.position = saved


func _waiting(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var game := trip.run.game
	hud.reset(trip, game, camera)
	hud._changed = Time.get_ticks_msec() - 1000
	var frames := []
	var record := func(): frames.append(true)
	hud.draw.connect(record)
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	frames.clear()
	hud.refresh_view()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	check.call(frames.is_empty() and hud._enemy_bars.size() == 1,
		"Wartende Wachen behalten Anzeige und Klickziele ohne erneuten Aufbau")
	for change in ["Blick", "Kampf"]:
		match change:
			"Blick": camera.position.x += 0.1
			"Kampf": game.attack()
		frames.clear()
		hud.refresh_view()
		await viewport.get_tree().process_frame
		await viewport.get_tree().process_frame
		check.call(not frames.is_empty(), "Neue Anzeige nach " + change)
	hud.draw.disconnect(record)
	camera.position.x -= 0.1


func _horde(hud: Probe, trip: Journey, viewport: SubViewport, camera: Camera3D,
		check: Callable) -> void:
	var game := trip.run.game
	camera.size = Duel.HALL_VIEW.y
	hud.reset(trip, game, camera)
	for remaining in [6, 5]:
		hud.lines.clear()
		hud.queue_redraw()
		await viewport.get_tree().process_frame
		await viewport.get_tree().process_frame
		check.call(hud._enemy_bars.size() == 1 and hud.lines.has("Verlieshorde   ·   %d übrig" % remaining)
			and hud.lines.has(hud._score(game.warden)), "Ein gemeinsamer Zähler und Leben des aktuellen Ziels")
		if remaining == 6:
			game.warden.take_damage(game.warden.hp)
			game.attack(2)
	check.call(hud.lines.has("Speerwache"), "Die Anzeige folgt der ausgewählten Waffe")


func _gate(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(Dungeon.HUB, [Dungeon.ENTRY], false, 100)
	run.game.hero_pos = run.threshold(Dungeon.EXIT)
	run.travel(Dungeon.EXIT)
	run.advance(0.01)
	hud.reset(trip, run.game, camera)
	for stage in [[25, 16, 60], [50, 18, 80], [100, 22, 120]]:
		run.game.streak = stage[0]
		run.game.wrath.record(stage[0], run.game.hero_pos)
		hud.lines.clear()
		hud.queue_redraw()
		await viewport.get_tree().process_frame
		await viewport.get_tree().process_frame
		check.call(hud.lines.has("%d Siege · %d m · %d Schaden" % stage), "Serienstufe %d sichtbar" % stage[0])
	# Nur noch eine Wache in der Reserve und eine auf dem Feld.
	run.finale.sent = run.finale.total - 1
	hud.lines.clear()
	hud.queue_redraw()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	check.call(hud.lines.has("1 aktiv") and hud.lines.has("Ansturm   ·   1 übrig"),
		"Der Zähler verrät keine noch ausstehenden Gegner")


func _pair(hud: Probe, game: Duel.Encounter, viewport: SubViewport, camera: Camera3D,
		check: Callable) -> void:
	game.setup(["skeleton_pike", "gnome"], Vector2(5, 1))
	for extent in [Vector2(1280, 800), Vector2(1728, 800), Vector2(1280, 1280)]:
		viewport.size = Vector2i(extent)
		camera.size = maxf(11.6, 18.56 / extent.aspect())
		hud.size = extent
		for offset: Vector2 in [Vector2.ZERO, Vector2(-5.4, 0), Vector2(0, -5.4)]:
			game.enemies[0].pos = Vector2(-1, -0.5) + offset
			game.enemies[1].pos = Vector2(0.6, -0.03) + offset
			hud.queue_redraw()
			await viewport.get_tree().process_frame
			await viewport.get_tree().process_frame
			var bars := hud._enemy_bars
			check.call(bars.size() == 2 and not bars[0].intersects(bars[1]),
				"Getrennte Lebensbalken für Gnom und Pikenskelett")
			for foe in game.enemies:
				var height: float = Duel.Figure.HEIGHTS[foe.kind]
				var head := camera.unproject_position(Vector3(foe.pos.x, height, foe.pos.y))
				check.call(not bars.any(func(bar: Rect2): return bar.has_point(head)),
					"Beide Köpfe bleiben frei bei %s und %s" % [extent, offset])
		for mirror in [false, true]:
			# Getrennte Figuren, deren Balken der Titel oder die Karte zur Mitte schiebt.
			game.enemies[0].pos = Vector2(3, -6.5) if mirror else Vector2(-6.5, 3)
			game.enemies[1].pos = Vector2(-2, -6.6) if mirror else Vector2(-6.6, -2)
			hud.queue_redraw()
			await viewport.get_tree().process_frame
			await viewport.get_tree().process_frame
			var bars := hud._enemy_bars
			check.call(bars.size() == 2 and not bars[0].intersects(bars[1]),
				"Getrennte Lebensbalken neben Titel und Karte bei %s" % extent)


func _distant_pair(hud: Probe, game: Duel.Encounter, viewport: SubViewport, camera: Camera3D,
		check: Callable) -> void:
	viewport.size = Vector2i(1280, 800)
	hud.size = viewport.size
	game.enemies[0].pos = Vector2(-14, 12)
	game.enemies[1].pos = Vector2(-14, 9.5)
	camera.size = Duel.HALL_VIEW.y
	hud.queue_redraw()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	for i in 2:
		check.call(hud.distant_enemy_at(hud._enemy_bars[i].get_center()) == i,
			"Beide Wachen außerhalb der Kamera bleiben einzeln anwählbar")
	camera.size = 36.0
	hud.queue_redraw()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	check.call(hud._distant_enemies.is_empty() and not hud._enemy_bars[0].intersects(hud._enemy_bars[1]),
		"In der Hallenübersicht verschwinden beide Richtungspfeile und die Balken bleiben getrennt")


func _player_space(hud: Probe, game: Duel.Encounter, viewport: SubViewport, camera: Camera3D,
		check: Callable) -> void:
	game.room = preload("res://game/room.gd").new()
	game.hero_pos = Vector2(0, 0.8)
	for extent in [Vector2(1280, 800), Vector2(1728, 800), Vector2(1280, 1280)]:
		viewport.size = Vector2i(extent)
		hud.size = extent
		for view in [maxf(11.6, 18.56 / extent.aspect()), 36.0]:
			camera.size = view
			game.setup(["gnome", "hound"], Vector2(6, 5))
			game.enemies[0].pos = game.hero_pos + Vector2(0.65, 0.6)
			game.enemies[1].pos = game.hero_pos + Vector2(0.3, 1.65)
			for count in [2, 1]:
				if count == 1:
					game.enemies[1].fighter.take_damage(500)
				hud.queue_redraw()
				await viewport.get_tree().process_frame
				await viewport.get_tree().process_frame
				var head := hud._screen(game.hero_pos, 2.22)
				var keep := Rect2(head - Vector2(24, 18), Vector2(48, 50))
				var bars := hud._enemy_bars
				check.call(bars.size() == count and not bars.any(func(bar: Rect2): return bar.intersects(keep)),
					"Kopf und Parade bleiben frei bei %d Balken, %s und Sichtweite %s" % [count, extent, view])


func _ambush(hud: Probe, game: Duel.Encounter, viewport: SubViewport, camera: Camera3D,
		check: Callable) -> void:
	game.setup(["cantor", "gnome"], Vector2(6, 5))
	game.ambush(["gnome", "skeleton_pike"], game.hero_pos, false)
	for extent in [Vector2(1280, 800), Vector2(1728, 800), Vector2(1280, 1280)]:
		viewport.size = Vector2i(extent)
		hud.size = extent
		camera.size = Duel.HALL_VIEW.y
		for offset: Vector2 in [Vector2.ZERO, Vector2(-14, -14), Vector2(14, -14)]:
			for i in game.enemies.size():
				game.enemies[i].pos = offset + Vector2.RIGHT.rotated(i * PI / 2) * 1.5
			hud.queue_redraw()
			await viewport.get_tree().process_frame
			await viewport.get_tree().process_frame
			var bars := hud._enemy_bars
			var separate := bars.size() == 4
			for i in bars.size():
				separate = separate and Rect2(Vector2.ZERO, extent).encloses(bars[i])
				for j in i:
					separate = separate and not bars[i].intersects(bars[j])
			check.call(separate, "Hinterhalt und Kantor behalten lesbare Balken bei %s und %s" % [extent, offset])


func _reward(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.explore("fen")
	var run := trip.run
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	hud.reset(trip, run.game, camera)
	var goal := "+4 Gold ohne Treffer"
	await _status(hud, viewport, check, goal)
	if hud.lines.has(goal):
		var rect := hud.lines[goal]
		check.call(rect.position.y > hud.lines["Stufe 1   ·   30 Gold"].end.y and rect.end.y < 146,
			"Bonus unter dem Münzstand")
	run.game.hero_pos = run.game.warden_pos
	run.game.warden.hp = 1
	run.cast()
	await _status(hud, viewport, check, "+4 Gold erhalten")
	trip.inventory.gold = Inventory.MAX_GOLD - 9
	run.restore(Dungeon.EXIT, [Dungeon.ENTRY, Dungeon.HUB], true, 100)
	hud.reset(trip, run.game, camera)
	await _status(hud, viewport, check, "+1 Gold ohne Treffer")


func _readiness(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart()
	var game := trip.run.game
	game.room = preload("res://game/room.gd").new()
	game.hero_pos = Vector2(0, 1)
	game.setup(["hound"], Vector2(4, 1))
	var skill := trip.skills
	skill.gain(500)
	hud.reset(trip, game, camera)
	await _status(hud, viewport, check, "100 Kraft   ·   Näher heran")
	game.hero_pos = Vector2(2.7, -2)
	game.warden_pos = Vector2(4.3, -2)
	await _status(hud, viewport, check, "100 Kraft   ·   Sicht versperrt")
	game.hero_pos = Vector2(0, 1)
	game.warden_pos = Vector2(2.2, 1)
	skill.energy = 34.99
	await _status(hud, viewport, check, "34 Kraft   ·   1 fehlt")
	var first: Button = hud.get_node("Cast")
	var second: Button = hud.get_node("CastSecond")
	check.call(first.get("skill_id") == "smash" and second.get("skill_id") == "banish"
		and first.accessibility_name.contains("Kraft") and first.accessibility_name.contains("1 fehlt")
		and first.caption.ends_with("−1")
		and hud.lines.has(first.caption) and hud.lines.has(second.caption),
		"Beide Zeichen sind belegt. Fehlende Kraft ist ausgeschrieben.")
	var blade := Loot.make("bronze", "resolve")
	trip.inventory.pickup(blade)
	trip.inventory.equip(blade)
	trip.inventory.apply_to(game.hero)
	skill.energy = 35
	await _status(hud, viewport, check, "35 Kraft   ·   Bereit")
	check.call(game.warden.hp == game.warden.max_hp and skill.energy == 35 and skill.cooldown == 0,
		"Die Vorschau verändert weder die Figur noch ihr Ziel")
	skill.cooldown = 0.02
	await _status(hud, viewport, check, "35 Kraft   ·   Noch 0,1 s")
	for button: Button in [first, second]:
		check.call(button.caption.contains("0,1 s") and button.accessibility_name.contains("Kraft")
			and button.tooltip_text.contains("[K]"), "Wartezeit und Bedienhilfe auf " + button.name)
	check.call(second.tooltip_text.contains(blade.effect()) and not first.tooltip_text.contains(blade.effect()),
		"Nur Bannschlag nennt die passende Waffeneigenschaft")
	skill.advance(0.02)
	skill.select("judgment")
	await _status(hud, viewport, check, "35 Kraft   ·   30 fehlen")
	skill.reset()
	await _status(hud, viewport, check, "100 Kraft   ·   Warte auf Erholung")
	skill.select("banish")
	await _status(hud, viewport, check, "100 Kraft   ·   Warte auf Ausholen")
	check.call(first.get("skill_id") == "banish" and second.get("skill_id") == "judgment"
		and first.accessibility_name.contains(blade.effect()), "Symbol und Eigenschaft wechseln beim Tausch mit")
	skill.select("mend")
	await _status(hud, viewport, check, "100 Kraft   ·   Leben voll")
	game.hero.take_damage(5)
	await _status(hud, viewport, check, "100 Kraft   ·   Bereit")
	check.call(skill.use(game).is_empty() and game.hero.hp == game.hero.max_hp, "Angezeigte Heilung gelingt")
	for id in skill.ACTIONS:
		var frame := hud.get_node("Cast")
		skill.energy = 0
		for state in skill.State.values():
			hud._action_status(frame, id, state)
			var width := hud.Dialog.BODY.get_string_size(frame.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			check.call(width <= 180, "Name und Hinweis passen zwischen die Beschläge · " + frame.caption)


func _status(hud: Probe, viewport: SubViewport, check: Callable, caption: String) -> void:
	hud.lines.clear()
	hud.queue_redraw()
	await viewport.get_tree().process_frame
	await viewport.get_tree().process_frame
	var cast := hud.get_node("Cast")
	check.call(hud.lines.has(caption) and hud.lines[caption].end.y < cast.position.y,
		"Passender Hinweis über der Leiste für „%s“" % caption)
	if cast.visible and hud.lines.has(caption):
		check.call(hud.lines.has(cast.caption) and hud.lines[caption].end.x < hud.lines[cast.caption].position.x,
			"Die erste Fähigkeit hat neben „%s“ Platz" % caption)


func _keyboard(hud: Probe, pause: Button, root: Viewport, check: Callable) -> void:
	var requests := []
	hud.connect("pause_requested", func(): requests.append(true))
	check.call(pause.text == "Esc" and pause.accessibility_name == "Pause [Esc]"
		and hud.get_node("Sound").find_next_valid_focus() == pause,
		"Tab erreicht Pause in der sichtbaren Reihenfolge")
	pause.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	root.push_input(key)
	key.pressed = false
	root.push_input(key)
	check.call(requests.size() == 1, "Eingabe fordert die Pause genau einmal an")
	hud.block_controls(true)
	check.call(pause.focus_mode == Control.FOCUS_NONE and not pause.has_focus(),
		"Die Pausentaste erhält hinter einem Menü keinen Fokus")
	hud.block_controls(false)
	check.call(pause.focus_mode == Control.FOCUS_ALL, "Nach dem Schließen ist Pause wieder erreichbar")


func _layout(hud: Probe, extent: Vector2, check: Callable) -> void:
	var area := Rect2(Vector2.ZERO, extent)
	var occupied: Array[Rect2] = []
	for button in hud.get_children():
		if not button.visible:
			continue
		var rect: Rect2 = button.get_rect()
		check.call(area.encloses(rect) and rect.size.x >= button.get_combined_minimum_size().x,
			"Die Beschriftung von %s passt bei %s" % [button.name, extent])
		for other in occupied:
			check.call(not other.intersects(rect), "Schaltflächen sind getrennt")
		occupied.append(rect)
	for caption in hud.lines:
		var line := hud.lines[caption]
		if caption in ["Leben", "Mana", "100 / 100"]:
			check.call(hud._life.get_rect().encloses(line) or hud._mana.get_rect().encloses(line),
				"%s liegt innerhalb der Fassung" % caption)
			continue
		check.call(area.encloses(line) and not occupied.any(func(r: Rect2): return r.grow(6).intersects(line)),
			"Freier Platz für %s bei %s" % [caption, extent])


func _mold(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(13)
	trip.completed = true
	trip.accept("recover")
	var run := trip.run
	run.depth = 2
	run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
	for extent in [Vector2i(1422, 800), Vector2i(1280, 1920), Vector2i(1280, 800)]:
		viewport.size = extent
		hud.size = extent
		camera.size = maxf(11.6, 18.56 / hud.size.aspect())
		camera.look_at_from_position(Duel.VAULT_OFFSET, Vector3.ZERO)
		hud.reset(trip, run.game, camera)
		hud.lines.clear()
		hud.queue_redraw()
		await hud.get_tree().process_frame
		await hud.get_tree().process_frame
		var point := hud._screen(run.mold, 0.6)
		check.call(hud.target_at(point) == run.MOLD and "Gussform" not in " ".join(hud.lines.keys()),
			"Die Gussform ist direkt am Modell erreichbar")
		for target in [run.SEAM] + run.connections():
			check.call(hud.target_at(hud._screen(run.threshold(target))) == target,
				"Die Wege in der Grabkammer bleiben getrennt bei %s" % extent)
		for item in run.ground():
			check.call(hud.target_at(hud._screen(run.ground()[item], 0.25)) == item,
				"Rüstung bleibt neben der Gussform einzeln erreichbar")
	camera.look_at_from_position(Duel.VAULT_OFFSET + Vector3.UP * 0.5, Vector3.UP * 0.5)


func _near_door(hud: Probe, viewport: SubViewport, camera: Camera3D, check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	var door := run.forward()
	var point := run.threshold(door)
	var items := [Loot.make("maul", "verdict"), Loot.make("plate"), Loot.make("tonic")]
	for i in items.size():
		run.ground()[items[i]] = point + Vector2(0, i - 1)
	for extent in [Vector2i(1422, 800), Vector2i(1280, 1920), Vector2i(1280, 800)]:
		viewport.size = extent
		hud.size = extent
		camera.size = maxf(11.6, 18.56 / hud.size.aspect())
		var focus := Vector3(point.x, 0, point.y)
		camera.look_at_from_position(focus + Duel.VAULT_OFFSET, focus)
		hud.reset(trip, run.game, camera)
		hud.lines.clear()
		hud.queue_redraw()
		await hud.get_tree().process_frame
		await hud.get_tree().process_frame
		var text := " ".join(hud.lines.keys())
		for item in items:
			var body := hud._screen(run.ground()[item], 0.25)
			check.call(item.title not in text and "Selten" not in text and "+%d Schaden" % items[0].damage not in text
				and hud.target_at(body) == item, "Jeder der drei Funde bleibt unbeschriftet anklickbar bei %s" % extent)
		var arch := hud._screen(point, 1.8)
		check.call(hud.target_at(arch) == door, "Klick oberhalb der Beute trifft den Durchgang bei %s" % extent)
	camera.look_at_from_position(Duel.VAULT_OFFSET + Vector3.UP * 0.5, Vector3.UP * 0.5)
