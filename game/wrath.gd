extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const REQUIRED := 8
const INTERVAL := 3.0
const DURATION := 1.15
const RANGE := 14.0
const POWER := 60

signal thunder

var radius := RANGE
var power := POWER
var automatic := 0
var _bonus := 0
var charge := 0
var remaining := 0.0
var origin := Vector2.ZERO
var elapsed := DURATION
var hits: Array[int] = []
var _struck := {}


func reset_bonus(dead: bool) -> void:
	_bonus = 0
	if dead:
		charge = 0
		remaining = 0
		elapsed = DURATION
	if elapsed >= DURATION:
		_strength()


func next_group() -> void:
	# Die Gegnerliste beginnt wieder bei null, die Serie läuft weiter.
	_struck.clear()
	hits.clear()


func reach() -> float:
	return 18.0 if _bonus >= 50 else (16.0 if _bonus >= 25 else RANGE)


func damage() -> int:
	return 80 if _bonus >= 50 else POWER


func _strength() -> void:
	radius = reach()
	power = damage()


func record(count := 0, at := Vector2.ZERO) -> void:
	_bonus = count
	if count == 100:
		automatic += 1
		_start(at)
		radius = 22
		power = 120
		thunder.emit()
		return
	if elapsed < DURATION:
		return
	_strength()
	charge = mini(REQUIRED, charge + 1)
	remaining = INTERVAL


func ring(at: Vector2) -> bool:
	if charge != REQUIRED:
		return false
	_start(at)
	_strength()
	return true


func _start(at: Vector2) -> void:
	origin = at
	elapsed = 0.0
	charge = 0
	remaining = 0.0
	_struck.clear()


func advance(delta: float, enemies: Array[Enemy]) -> void:
	hits.clear()
	remaining = maxf(0.0, remaining - delta)
	if remaining == 0.0 and charge < REQUIRED:
		charge = 0
	if elapsed >= DURATION:
		return
	var next := minf(elapsed + delta, DURATION)
	var front := radius * next / DURATION
	var sequence := automatic
	var ward := Enemy.chant_target(enemies)
	for i in enemies.size():
		var foe := enemies[i]
		if foe.fighter.hp == 0 or i in _struck or foe.pos.distance_to(origin) > front:
			continue
		_struck[i] = true
		hits.append(i)
		foe.fighter.take_damage(power, foe == ward, origin, &"bell")
		if sequence != automatic:
			# Der hundertste Sieg während eines regulären Schlags übernimmt die nächste Ausbreitung.
			return
	# Erst nach dem letzten Todessignal darf eine neue Serie beginnen.
	elapsed = next
	if elapsed >= DURATION:
		_strength()
