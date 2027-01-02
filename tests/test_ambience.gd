extends RefCounted

const Effects = preload("res://audio/effects.gd")


func run(check: Callable) -> void:
	var sounds := []
	var brightness := {}
	for place in range(-1, 7):
		var clip := Effects.ambience(place)
		var data := clip.data
		check.call(clip == Effects.ambience(place), "Ort %d verwendet denselben Audiostream erneut" % place)
		check.call(clip.format == AudioStreamWAV.FORMAT_16_BITS and not clip.stereo
			and clip.mix_rate == Effects.RATE and clip.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and clip.loop_begin == 0 and clip.loop_end == roundi(Effects.PROFILE[&"room"][0] * Effects.RATE),
			"Ort %d wiederholt den vollständigen Mono-Clip" % place)
		var end := clip.loop_end * 2
		check.call(data.size() == end + 2 and data.decode_s16(end) == data.decode_s16(0),
			"Ort %d liefert auch am Schleifenende den ersten Abtastwert" % place)
		check.call(data not in sounds, "Ort %d besitzt eine eigene Geräuschkulisse" % place)
		sounds.append(data)
		brightness[place] = _measure(data.slice(0, end), place, check)
	check.call(Effects.clip(&"room") == Effects.ambience(0), "Die Krypta bleibt der Standardraum")
	check.call(Effects.ambience(99) == Effects.ambience(0), "Unbekannte Orte verwenden die Krypta")
	check.call(brightness[3] < brightness[0] and brightness[2] > brightness[0],
		"Die Glockenkammer klingt dunkler, die Gießerei heller als die Krypta")
	check.call(brightness[5] < brightness[4] and brightness[4] < brightness[6],
		"Der Eiswind klingt dunkler als das Wasser, das Laub am hellsten")
	await _expeditions(check)


func _expeditions(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.sound.levels.path = "user://test-wilderness-%d.audio" % Time.get_ticks_usec()
	scene.store.path = scene.sound.levels.path + ".json"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	var room := scene.sound.get_node("room") as AudioStreamPlayer3D
	var trap := scene.sound.get_node_or_null("trap") as AudioStreamPlayer3D
	var places := {"fen": 4, "frost": 5, "grove": 6}
	for id: String in places:
		var trip := preload("res://game/journey.gd").new(1873)
		trip.returned = true
		trip.freed.assign(["fen", "frost"])
		trip.explore(id)
		scene.journey = trip
		scene._begin()
		check.call(room.playing and room.stream == Effects.ambience(places[id])
			and room.stream != Effects.ambience(0), "Eigene Kulisse beim Betreten von " + id)
		if not trap:
			check.call(false, "Getrenntes Signal beim ersten Aufleuchten der Falle")
			continue
		check.call(trap.stream.get_length() < trip.run.hazard.WARNING and trap.max_polyphony == 1,
			"Die Vorwarnung klingt vor dem Ausbruch ab")
		var game := trip.run.game
		game.alert = true
		var hazard := trip.run.hazard
		hazard.advance(1.3, game, false)
		var center := Vector3(game.hero_pos.x, 0, game.hero_pos.y)
		check.call(trap.playing and trap.position == center, "Vorwarnung am Ort der Falle")
		scene.sound.play(&"warn", game.hero_pos)
		check.call(trap.playing and scene.sound.get_node("warn").playing, "Gegnersignal bleibt hörbar")
		trap.stop()
		hazard.advance(0.35, game, false)
		check.call(not trap.playing, "Keine Wiederholung während einer Warnung")
		hazard.advance(1.4, game, true)
		hazard.advance(hazard.RESET, game, true)
		check.call(hazard.warning and not trap.playing, "Mit Schutz bleibt das Signal aus")
		scene.sound.muted = true
		hazard.advance(1.7, game, false)
		hazard.advance(hazard.RESET, game, false)
		check.call(hazard.warning and not trap.playing, "Stumm bleiben die Hinweise am Boden")
		scene.sound.muted = false
	scene.free()
	await tree.process_frame


func _measure(data: PackedByteArray, place: int, check: Callable) -> float:
	var peak := 0
	var energy := 0.0
	var changes := 0.0
	var edge := 0.0
	var previous := data.decode_s16(data.size() - 2)
	var jump := absi(data.decode_s16(0) - previous)
	for offset in range(0, data.size(), 2):
		var value := data.decode_s16(offset)
		peak = maxi(peak, absi(value))
		energy += value * value
		changes += (value - previous) * (value - previous)
		previous = value
		if offset < 256 or offset >= data.size() - 256:
			edge += value * value
	var frames := data.size() / 2.0
	var level := linear_to_db(sqrt(energy / frames) / 32768)
	check.call(peak == roundi(Effects.PROFILE[&"room"][1] * 32767) and level > -50 and level < -40,
		"Ort %d hält Spitzenpegel und mittlere Lautstärke der Raumkulisse ein" % place)
	check.call(edge / 256 > 0.1 * energy / frames and jump <= 4 * sqrt(changes / frames),
		"Ort %d hat weder eine Lücke noch einen Pegelsprung am Übergang" % place)
	# Größere Unterschiede benachbarter Abtastwerte weisen auf mehr Höhen hin.
	return changes / energy
