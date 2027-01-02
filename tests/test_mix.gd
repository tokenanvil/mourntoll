extends RefCounted

const Soundscape = preload("res://audio/soundscape.gd")
const SONGS := {
	-1: ["village", 48.0],
	0: ["grabstrom", 180.0],
	1: ["knochenmarsch", 180.0],
	2: ["foundry", 57.6],
	3: ["bell", 72.0],
}


func run(check: Callable) -> void:
	await _restart(check)
	var sound := Soundscape.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(sound)
	var rooms := []
	for place in SONGS:
		sound.enter_room(Vector2.ZERO, place)
		sound._process(2.0)
		var room: AudioStreamPlayer3D = sound.get_node("room")
		var music: AudioStreamPlayer = sound.score.current
		check.call(room.playing and room.stream not in rooms, "Eigene Kulisse für Ort %d" % place)
		var name: String = SONGS[place][0]
		check.call(music.playing and music.stream.resource_path == "res://audio/music/%s.wav" % name,
			"Richtiges Stück für " + name)
		_check_loop(music.stream, name, SONGS[place][1], check)
		rooms.append(room.stream)
		var playback := music.get_stream_playback()
		sound.enter_room(Vector2.LEFT, place)
		check.call(sound.score.current.get_stream_playback() == playback,
			"Innerhalb einer Ebene läuft die Musik weiter")
	var chamber := sound.score.current
	var full := chamber.volume_linear
	var original := chamber.get_stream_playback()
	sound.enter_room(Vector2.ZERO, 2)
	var foundry := sound.score.current
	sound._process(0.35)
	var gain := chamber.volume_linear
	check.call(is_equal_approx(gain, full * 0.75) and is_equal_approx(foundry.volume_linear, full * 0.25),
		"Nach einem Viertel der 1,4 Sekunden sind beide Stücke hörbar")
	sound.play(&"warn", Vector2.ZERO)
	check.call(is_equal_approx(chamber.volume_linear, gain * 0.32)
		and is_equal_approx(foundry.volume_linear, full * 0.25 * 0.32),
		"Beim Ausholen sinken beide Stimmen auf 32 Prozent")
	gain = chamber.volume_linear
	sound.enter_room(Vector2.ZERO, 3)
	check.call(sound.score.current.get_stream_playback() == original and is_equal_approx(chamber.volume_linear, gain),
		"Sofortige Rückkehr setzt die erste Musik ohne Pegelsprung fort")
	sound._process(1.4)
	check.call(not foundry.playing and is_equal_approx(chamber.volume_linear, full),
		"Nach der Rückkehr endet die zweite Stimme und die Absenkung klingt ab")
	sound.suspend(true)
	check.call(sound.score.current.stream_paused and not sound.is_processing(), "Musik pausiert im Inventar")
	sound.suspend(false)
	check.call(not sound.score.current.stream_paused, "Musik setzt am alten Punkt fort")
	sound.levels.music = 0.0
	sound.apply_levels()
	sound.play(&"warn", Vector2.ZERO)
	var warn: AudioStreamPlayer3D = sound.get_node("warn")
	check.call(sound.score.current.volume_linear < 0.0001 and warn.volume_linear > 0.4,
		"Nur Geräusche, die Warnung bleibt verständlich")
	sound.levels.effects = 0.0
	sound.levels.music = 1.0
	sound.apply_levels()
	check.call(warn.volume_linear < 0.0001 and sound.score.current.volume_linear > 0.01,
		"Nur Musik ohne Geräusche")
	sound.levels.master = 0.0
	sound.apply_levels()
	check.call(sound.score.current.volume_linear < 0.0001, "Gesamtregler senkt auch die Musik ab")
	sound.muted = true
	sound.levels.master = 1.0
	sound.apply_levels()
	check.call(sound.score.current.volume_linear < 0.0001 and not warn.playing,
		"Stumm bleibt unabhängig von den Reglern")
	sound.muted = false
	sound.defeat(Vector2.ZERO)
	check.call(not sound.score.current.playing, "Keine alte Musik bei Niederlage")
	sound.enter_room(Vector2.ZERO, 3)
	check.call(sound.score.current.playing, "Neue Musik beim Neustart")
	sound.stop()
	sound.queue_free()
	await tree.process_frame


func _check_loop(stream: AudioStream, name: String, seconds: float, check: Callable) -> void:
	var song := stream as AudioStreamWAV
	check.call(song != null, "Dekodierte Spielkopie für " + name)
	if song == null:
		return
	var frames := roundi(seconds * 44100)
	check.call(song.stereo and song.mix_rate == 44100 and song.format == AudioStreamWAV.FORMAT_16_BITS,
		"Stereo mit 44,1 kHz und 16 Bit für " + name)
	check.call(song.loop_mode == AudioStreamWAV.LOOP_FORWARD and song.loop_begin == 0
		and song.loop_end == frames, "Exakte Schleifendauer für " + name)
	var data := song.data
	var first := data.slice(0, 4)
	check.call(data.size() == (frames + 1) * 4 and data.slice(-8) == first + first,
		"Letztes Stereopaar und Interpolationswert schließen an den Anfang an bei " + name)
	if name not in ["grabstrom", "knochenmarsch"]:
		return
	var playback := song.instantiate_playback()
	playback.start(seconds - 0.1)
	var samples := playback.mix_audio(1.0, roundi(AudioServer.get_mix_rate() * 0.2))
	check.call(playback.is_playing() and absf(playback.get_playback_position() - 0.1) < 0.001,
		"%s läuft nach drei Minuten ab Anfang weiter" % name)
	var quiet := 0
	var longest := 0
	for sample in samples:
		quiet = quiet + 1 if sample.length_squared() < 0.000001 else 0
		longest = maxi(longest, quiet)
	check.call(not samples.is_empty() and longest < AudioServer.get_mix_rate() * 0.002,
		"Keine Pause von zwei Millisekunden beim Umsprung von " + name)
	playback.stop()


func _restart(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	var path := "user://test-mix-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	scene.store.path = path + ".journey"
	scene.sound.levels.path = path
	tree.root.add_child(scene)
	scene._begin()
	scene._open_mixer()
	scene.mixer.get_node("music").value = 0.19
	scene.mixer.toggle_mute()
	var saved = scene.sound.Levels.new(path)
	scene.queue_free()
	await tree.process_frame
	check.call(saved.load_settings() and saved.muted and is_equal_approx(saved.music, 0.19),
		"Beenden mit offenem Menü sichert die letzte Einstellung")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
