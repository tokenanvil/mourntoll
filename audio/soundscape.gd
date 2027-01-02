extends Node

signal bell

const Effects = preload("res://audio/effects.gd")

const Levels = preload("res://audio/levels.gd")
const Score = preload("res://audio/score.gd")
const Expedition = preload("res://game/expedition.gd")
const WILDERNESS := {
	Expedition.FEN: Effects.MARSH, Expedition.FROST: Effects.ICE, Expedition.GROVE: Effects.FOREST,
}
const WEAPON_HITS := [&"blade", &"thrust", &"heavy"]
const PITCHES := [0.96, 1.02, 0.985, 1.04, 0.975, 1.01]

var levels := Levels.new()
var score := Score.new()
var muted: bool:
	get: return levels.muted
	set(value):
		levels.muted = value
		if is_node_ready():
			apply_levels()

var _players: Dictionary[StringName, AudioStreamPlayer3D] = {}
var _variation: Dictionary[StringName, int] = {}
var _listener := AudioListener3D.new()
var _active := false
var _source := Vector2.ZERO
var _ring_in := 0.0
var _depth := 0


func _ready() -> void:
	add_child(score)
	_listener.name = "Listener"
	_listener.rotation.y = PI / 4
	add_child(_listener)
	for cue: StringName in Effects.PROFILE:
		var clip := Effects.clip(cue)
		# Alle Treffer sind vorbereitet und teilen sich eine Stimme im Mix.
		if cue in WEAPON_HITS:
			continue
		var player := AudioStreamPlayer3D.new()
		player.name = cue
		player.stream = clip
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		player.max_polyphony = 1
		add_child(player)
		_players[cue] = player
	# Zündungen dürfen die Trefferstimme und den Warnklang nicht abschneiden.
	var echo := _players[&"blast"].duplicate() as AudioStreamPlayer3D
	echo.name = "blast2"
	add_child(echo)
	_players[&"blast2"] = echo


func apply_levels() -> void:
	score.set_gain(0.0 if muted else levels.master * levels.music)
	if muted:
		_silence()
		return
	if _active and is_processing() and not _players[&"room"].playing:
		_players[&"room"].play()
	for player in _players.values():
		if player.playing:
			_set_volume(player)


func suspend(paused: bool) -> void:
	set_process(not paused)
	score.suspend(paused)
	for player in _players.values():
		player.stream_paused = paused
	if not paused:
		apply_levels()


func guide_to(bell_position: Vector2) -> void:
	_source = bell_position
	_ring_in = 0.7


func enter_room(bell_position: Vector2, place := 0, region := "") -> void:
	_silence()
	_depth = clampi(place, 0, 2)
	_players[&"room"].stream = Effects.ambience(WILDERNESS.get(region, place))
	guide_to(bell_position)
	_active = true
	_listener.make_current()
	apply_levels()
	score.enter(place)


func stop() -> void:
	score.stop()
	_active = false
	_silence()
	if _listener.is_current():
		_listener.clear_current()


func defeat(position: Vector2) -> void:
	score.stop()
	_silence()
	play(&"hit", position)
	_active = false


func _silence() -> void:
	for player in _players.values():
		player.stop()


func listen(hero_position: Vector2) -> void:
	_listener.position = Vector3(hero_position.x, 1.6, hero_position.y)
	_players[&"room"].position = _listener.position
	for player in _players.values():
		if player.playing:
			_set_volume(player)


func blast(source: Vector2) -> void:
	var first := _players[&"blast"]
	var second := _players[&"blast2"]
	var free := not first.playing or (second.playing and first.get_playback_position() > second.get_playback_position())
	play(&"blast" if free else &"blast2", source)


func play(cue: StringName, source: Vector2) -> void:
	if muted or not _active:
		return
	if cue == &"warn":
		score.warn()
	var player := _players[&"hit" if cue in WEAPON_HITS else cue]
	if cue == &"step" or cue == &"attack" or player == _players[&"hit"]:
		var index: int = _variation.get(cue, 0)
		player.stream = Effects.clip(cue, index)
		player.pitch_scale = PITCHES[index]
		_variation[cue] = (index + 1) % PITCHES.size()
	player.position = Vector3(source.x, 0, source.y)
	_set_volume(player)
	player.play()


func _set_volume(player: AudioStreamPlayer3D) -> void:
	var distance := player.position.distance_to(_listener.position)
	var attenuation := 0.12
	if player == _players[&"bell"]:
		attenuation /= 1.0 + _depth * 0.65
	player.volume_linear = levels.master * levels.effects / (1.0 + distance * attenuation)


func _process(delta: float) -> void:
	score.advance(delta)
	if not _active or not _source.is_finite():
		return
	_ring_in -= delta
	if _ring_in <= 0.0:
		_ring_in = 10.0 - 2.0 * _depth
		strike(_source)


func strike(source: Vector2) -> void:
	play(&"bell", source)
	bell.emit()
