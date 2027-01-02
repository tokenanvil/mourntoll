extends RefCounted

const Soundscape = preload("res://audio/soundscape.gd")
const Effects = preload("res://audio/effects.gd")


func run(check: Callable) -> void:
	var sound := Soundscape.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(sound)
	var rings := []
	sound.bell.connect(func(): rings.append(true))
	sound.enter_room(Vector2(5, -5))
	sound.listen(Vector2.ZERO)
	sound._process(1.0)
	check.call(rings.size() == 1, "Die Glocke meldet den ersten Schlag")
	var bell := sound.get_node("bell") as AudioStreamPlayer3D
	var listener := sound.get_node("Listener") as AudioListener3D
	var distant := bell.volume_linear
	check.call(listener.to_local(bell.position).x > 0, "Die Glocke liegt rechts wie im Bild")
	sound.listen(Vector2(6, -6))
	check.call(listener.to_local(bell.position).x < 0 and bell.volume_linear > distant,
		"Nach dem Vorbeilaufen klingt die Glocke näher und von links")

	for cue in [&"step", &"attack", &"warn", &"hit", &"loot"]:
		for i in 12:
			sound.play(cue, Vector2.ZERO)
		check.call(sound.get_node(NodePath(cue)).playing, "Geräusch für %s" % cue)
	_check_mix(sound, check)
	_check_impacts(sound, check)
	sound.blast(Vector2.RIGHT)
	sound.blast(Vector2.LEFT)
	sound.play(&"hit", Vector2.ZERO)
	var first := sound.get_node("blast") as AudioStreamPlayer3D
	var second := sound.get_node("blast2") as AudioStreamPlayer3D
	check.call(first.playing and second.playing and first.position != second.position
		and sound.get_node("warn").playing, "Zwei Explosionen lassen Treffer und Warnklang frei")
	for depth in [1, 2]:
		sound.enter_room(Vector2(5, -5), depth)
		sound.listen(Vector2.ZERO)
		sound._process(1.0)
		check.call(bell.volume_linear > distant, "Die Glocke rückt auf jeder Ebene näher")
		distant = bell.volume_linear
	rings.clear()

	sound.enter_room(Vector2(-4, 4))
	check.call(_playing(sound) == 1 and sound.get_node("room").playing,
		"Beim Wechsel bleibt nur die neue Raumkulisse")
	sound.muted = true
	sound.blast(Vector2.RIGHT)
	sound.play(&"warn", Vector2.ONE)
	sound.play(&"heavy", Vector2.ONE)
	sound._process(1.0)
	check.call(rings.size() == 1 and _playing(sound) == 0, "Die stumme Glocke meldet sich weiterhin")
	sound.muted = false
	check.call(_playing(sound) == 1, "Ton einschalten startet keine alten Ereignisse")
	sound.stop()
	sound._process(30.0)
	check.call(rings.size() == 1 and _playing(sound) == 0, "Nach Verlassen verstummt der Raum")
	sound.enter_room(Vector2.INF, 2)
	sound._process(20)
	check.call(not bell.playing and rings.size() == 1, "In der Kammer gibt es kein periodisches Läuten")
	sound.strike(Vector2(1, -3))
	check.call(bell.playing and rings.size() == 2, "Ein Bossangriff gibt das akustische und sichtbare Signal")
	sound.muted = true
	sound.strike(Vector2(1, -3))
	check.call(not bell.playing and rings.size() == 3, "Auch ohne Ton ist der Angriff erkennbar")
	sound.stop()
	sound.free()


func _playing(sound: Soundscape) -> int:
	var count := 0
	for player in sound.get_children():
		if player is AudioStreamPlayer3D and player.playing:
			count += 1
	return count


func _check_impacts(sound: Soundscape, check: Callable) -> void:
	var hit: AudioStreamPlayer3D = sound.get_node("hit")
	var warn: AudioStreamPlayer3D = sound.get_node("warn")
	var brightness := {}
	sound.listen(Vector2.ZERO)
	for cue in [&"step", &"attack"]:
		var player := sound.get_node(NodePath(cue)) as AudioStreamPlayer3D
		sound.play(cue, Vector2.ZERO)
		var first := player.pitch_scale
		var clip := player.stream as AudioStreamWAV
		_brightness(clip, cue, check)
		sound.play(cue, Vector2.ZERO)
		var second := player.stream as AudioStreamWAV
		check.call(clip.data != second.data and not is_equal_approx(first, player.pitch_scale)
			and absf(first - 1.0) <= 0.06 and absf(player.pitch_scale - 1.0) <= 0.06,
			"Aufeinanderfolgende Geräusche %s variieren leicht" % cue)
		_brightness(second, cue, check)
	sound.play(&"warn", Vector2.RIGHT)
	_brightness(warn.stream, &"warn", check)
	var warning_level := warn.volume_linear
	for cue in [&"blade", &"thrust", &"heavy"]:
		sound.play(cue, Vector2.LEFT)
		check.call(hit.playing and hit.position == Vector3.LEFT and hit.stream == Effects.clip(cue),
			"Treffer %s erklingt am Ziel" % cue)
		check.call(warn.playing and is_equal_approx(warn.volume_linear, warning_level),
			"Treffer %s unterbricht oder dämpft die Warnung nicht" % cue)
		brightness[cue] = _brightness(hit.stream, cue, check)
	check.call(brightness[&"blade"] > brightness[&"thrust"] and brightness[&"thrust"] > brightness[&"heavy"],
		"Die Klinge klingt heller als der Stoß, der Hammer am dunkelsten")
	sound.play(&"hit", Vector2.ZERO)
	check.call(hit.stream == Effects.clip(&"hit"), "Eigener Schaden behält seinen vertrauten Klang")
	_brightness(hit.stream, &"hit", check)


func _brightness(clip: AudioStreamWAV, cue: StringName, check: Callable) -> float:
	var samples := clip.data
	var peak := 0
	var onset := 0
	var energy := 0.0
	var changes := 0.0
	var roughness := 0.0
	var last_delta := 0
	var previous := 0
	for offset in range(0, samples.size(), 2):
		var value := samples.decode_s16(offset)
		peak = maxi(peak, absi(value))
		if offset < clip.mix_rate * 0.005 * 2:
			onset = peak
		energy += value * value
		var delta := value - previous
		changes += delta ** 2
		roughness += (delta - last_delta) ** 2
		last_delta = delta
		previous = value
	# Die zweite Differenz gewichtet schnelle, rauschhafte Ausschläge besonders stark.
	check.call(energy > 0 and roughness / energy < 0.07,
		"Geräusch %s bleibt frei von scharfen Rauschspitzen" % cue)
	if cue == &"hit" or cue in Soundscape.WEAPON_HITS:
		check.call(peak > 0 and onset >= 0.5 * peak and clip.get_length() <= 0.35,
			"Treffer %s setzt innerhalb von fünf Millisekunden ein und klingt kurz aus" % cue)
		check.call(peak <= roundi(Effects.PROFILE[&"hit"][1] * 32767),
			"Treffer %s bleibt im Pegel der gemeinsamen Trefferstimme" % cue)
	return changes / maxf(energy, 1.0)


func _check_mix(sound: Soundscape, check: Callable) -> void:
	var total := 0.0
	for player in sound.get_children():
		if not player is AudioStreamPlayer3D:
			continue
		var clip := player.stream as AudioStreamWAV
		var samples := clip.data
		var peak := 0
		for offset in range(0, samples.size(), 2):
			peak = maxi(peak, absi(samples.decode_s16(offset)))
		check.call(peak > 0 and player.max_polyphony == 1, "%s hat eine belegte Stimme" % player.name)
		total += peak / 32768.0
	check.call(total < 1.0, "Selbst gleichzeitige Spitzen aller Stimmen übersteuern nicht")
