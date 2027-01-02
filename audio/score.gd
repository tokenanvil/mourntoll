extends Node

const CUES := [
	preload("res://audio/music/village.wav"),
	preload("res://audio/music/grabstrom.wav"),
	preload("res://audio/music/knochenmarsch.wav"),
	preload("res://audio/music/foundry.wav"),
	preload("res://audio/music/bell.wav"),
]
const FADE := 1.4
const PEAK := 0.12

var current := AudioStreamPlayer.new()
var _outgoing := AudioStreamPlayer.new()
var _gain := 0.0
var _mix := 1.0
var _tail := 0.0
var _duck := 1.0


func _ready() -> void:
	add_child(current)
	add_child(_outgoing)


func enter(place: int) -> void:
	var cue: AudioStream = CUES[place + 1]
	if current.playing and current.stream == cue:
		return
	if _outgoing.playing and _outgoing.stream == cue:
		_swap()
		return
	if _mix >= _tail or not _outgoing.playing:
		_swap()
	current.stop()
	current.stream = cue
	_mix = 0.0
	if not _outgoing.playing:
		_tail = 0.0
		_duck = 1.0
	_apply()
	current.play()


func _swap() -> void:
	var old := current
	current = _outgoing
	_outgoing = old
	var previous := _mix
	_mix = _tail
	_tail = previous


func set_gain(gain: float) -> void:
	_gain = gain
	_apply()


func warn() -> void:
	_duck = 0.32
	_apply()


func advance(delta: float) -> void:
	if _mix >= 1.0 and _tail <= 0.0 and _duck >= 1.0:
		return
	_mix = move_toward(_mix, 1.0, delta / FADE)
	_tail = move_toward(_tail, 0.0, delta / FADE)
	_duck = move_toward(_duck, 1.0, delta * 0.52)
	_apply()
	if _tail == 0.0 and _outgoing.playing:
		_outgoing.stop()


func _apply() -> void:
	var level := PEAK * _gain * _duck
	current.volume_linear = level * _mix
	_outgoing.volume_linear = level * _tail


func suspend(paused: bool) -> void:
	current.stream_paused = paused
	_outgoing.stream_paused = paused


func stop() -> void:
	current.stop()
	_outgoing.stop()
