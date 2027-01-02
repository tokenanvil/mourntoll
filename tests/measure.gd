extends Node

# Externer Autoload in der temporären Kopie von measure_macos.py.
const Duel = preload("res://game/duel.gd")
const SAMPLE_US := 4_000_000


func _ready() -> void:
	await get_tree().process_frame
	if not OS.has_feature("release") or not OS.get_user_data_dir().begins_with("/private/tmp/mourntoll-"):
		get_tree().quit(1)
		return
	var scene: Duel = get_tree().current_scene
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	printerr("Auflösung ", get_window().size, "  Seed ", scene.journey.seed_value,
		"  FPS-Limit ", Engine.max_fps)
	await _measure("Titel")
	scene._begin()
	await _measure("Dorf")
	scene.journey.depart()
	scene._start()
	await _measure("Halle")
	scene.descent.attack()
	await _measure("Kampf")
	if scene._paused() or not scene.descent or scene.descent.finished() or not scene.descent.fighting():
		printerr("Der Kampf wurde unterbrochen.")
		get_tree().quit(1)
		return
	scene._open_pause()
	if not scene.pause_menu.visible:
		printerr("Das Pausenmenü wurde nicht geöffnet.")
		get_tree().quit(1)
		return
	await _measure("Pause")
	scene.pause_menu.hide()
	scene.descent.restore(Duel.Dungeon.HUB, [0], false, 100)
	var game := scene.game
	game.hero.health_floor = 1
	for count in [18, 30, 60]:
		game.active_limit = count
		var point := Vector2(-48, -12)
		game.hero_pos = point
		var hunt := scene.descent.hunt
		for i in 3:
			hunt.packs[i].at = point
			hunt.wake(i)
		hunt.packs[0].kinds.resize(100)
		hunt.packs[0].kinds.fill("skeleton_sword")
		for step in count:
			hunt.advance(scene.descent, 0.4)
			if game.living() == count:
				break
		printerr("Aktiv ", game.living(), " Reserve ", hunt.reserves())
		if game.living() != count:
			get_tree().quit(1)
			return
		game.hero_pos = point
		game.move_to(point + Vector2(0, 26))
		await _measure("Rudel%d" % count)
	await _measure("Rudel60-Treffer")
	# Bei gedämpftem Kampflicht beide Zündfolgen im laufenden Gedränge prüfen.
	scene.sound.levels.bright = false
	scene.bursts.bright = false
	scene.get_node("Crypt").bright = false
	var chain := game.room.reach.chain
	game.stop_actions()
	game.hero_pos = Vector2(11, 44)
	for i in game.enemies.size():
		var foe := game.enemies[i]
		var point := Vector2(10 + i % 12, 41 + floori(i / 12.0))
		if game.room.walkable(point):
			foe.pos = point
	chain.trigger(chain.CART)
	chain.trigger(chain.LAMP)
	await _measure("Zündfolgen")
	if not chain.spent(chain.WALL) or not chain.spent(chain.KEG):
		get_tree().quit(1)
		return
	scene.descent.restore(Duel.Dungeon.HUB, [0], false, 100)
	game = scene.game
	game.active_limit = 24
	game.hero.health_floor = 1
	var pack := scene.descent.hunt
	game.hero_pos = Vector2(-48, -12)
	# Eigene Kennungen, damit Verluste der vorigen Zündfolge nicht mitgezählt werden.
	var hounds: Array[String] = []
	hounds.resize(24)
	hounds.fill("hound")
	pack.wake(pack.add(game.hero_pos, hounds, "probe"))
	for step in 6:
		pack.advance(scene.descent, 0.4)
	printerr("Blutprobe ", game.living(), " Reserve ", pack.reserves())
	await _measure("Rudel24-Feuer")
	scene.descent.restore(Duel.Dungeon.HUB, [0], false, 100)
	scene.game.hero_pos = scene.descent.threshold(Duel.Dungeon.EXIT)
	scene.descent.travel(Duel.Dungeon.EXIT)
	scene.descent.advance(0.01)
	if not scene.descent.finale:
		get_tree().quit(1)
		return
	scene.game.hero.health_floor = 1
	scene.descent.attack()
	scene.game.hold(scene.game.warden_pos - scene.game.hero_pos)
	await _measure("Finale")
	scene.queue_free()
	await get_tree().create_timer(0.55).timeout
	get_tree().quit()


func _measure(place: String) -> void:
	# Gleicher Vorlauf in Echtzeit, auch bei unterschiedlicher Bildrate.
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var viewport := get_viewport().get_viewport_rid()
	var gpu_ms := 0.0
	var intervals := PackedInt32Array()
	var late := 0
	var visible_max := 0
	var attackers := 0
	var duel := get_tree().current_scene as Duel
	var contacts := 0
	var next_hit := 0
	# stderr liefert die Zeitmarken auch im Release ohne gepufferte Ausgabe.
	printerr("BEGIN ", place)
	var start := Time.get_ticks_usec()
	var elapsed := 0
	while elapsed < SAMPLE_US:
		if place in ["Rudel60-Treffer", "Rudel24-Feuer"] and elapsed >= next_hit:
			if place == "Rudel24-Feuer" and next_hit % 800_000 == 0:
				duel._blast(duel.game.hero_pos + Vector2.RIGHT)
			# Zehn gemeinsame Treffer, davon jeder dritte schwer. Das Rudel
			# bleibt für die gesamte Probe und die anschließende Zündung erhalten.
			var cue := &"heavy" if next_hit % 1_200_000 == 0 else &"blade"
			for i in duel.game.enemies.size():
				var fighter := duel.game.enemies[i].fighter
				if fighter.hp > 1 and fighter.take_damage(1) > 0:
					duel._hit(i, cue, false)
					fighter.hp += 1
					contacts += 1
			next_hit += 400_000
		await RenderingServer.frame_post_draw
		var previous := elapsed
		elapsed = Time.get_ticks_usec() - start
		intervals.append(elapsed - previous)
		if elapsed - previous > 20_000:
			late += 1
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		if place.begins_with("Rudel"):
			var in_view := 0
			var windups := 0
			for enemy in duel.game.enemies:
				if enemy.fighter.hp and duel.camera.is_position_in_frustum(duel._world(enemy.pos)):
					in_view += 1
				if enemy.fighter.phase == enemy.Fighter.Phase.WINDUP:
					windups += 1
			visible_max = maxi(visible_max, in_view)
			attackers = maxi(attackers, windups)
	# Lange Einzelbilder bleiben im Mittelwert fast unsichtbar.
	if place.begins_with("Rudel"):
		printerr("Maximal sichtbar ", visible_max, " · gleichzeitig im Angriff ", attackers)
	if place in ["Rudel60-Treffer", "Rudel24-Feuer"]:
		printerr("Treffer ", contacts)
		if contacts != (600 if place == "Rudel60-Treffer" else 240):
			get_tree().quit(1)
			return
	intervals.sort()
	var frames := intervals.size()
	var p95 := intervals[ceili(0.95 * frames) - 1] / 1000.0
	printerr("END %s  %.1f FPS  %.2f GPU-ms/Bild  p95 %.2f ms  >20 ms %d/%d  max %.2f ms" % [
		place, frames * 1e6 / elapsed, gpu_ms / frames, p95, late, frames, intervals[-1] / 1000.0])
