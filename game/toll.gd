extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const RADIUS := 7.5
const WARNING := 2.2
const DOUBLE_DELAY := 0.48
const OPENING := 2.35
const DAMAGE := 36

signal strike

var source: Vector2
var second := false
var beat := 0
var remaining := 0.0
var recovery := 0.0
var _room: Room
var _hammers := 0


func _init(room: Room) -> void:
	_room = room
	# Die Welle tritt an der vorderen Kante des Glockenstuhls aus.
	source = room.hall.belfry.end + Vector2.ONE * 0.03


func damaged(boss: Fighter) -> void:
	if boss.hp == 0:
		remaining = 0.0
		recovery = 0.0
	elif not second and boss.hp * 2 < boss.max_hp:
		boss.cancel_attack()
		second = true
		beat = 1
		remaining = WARNING
		strike.emit()


func hammer(_attacker) -> void:
	if second:
		_hammers += 1
		if _hammers == 2:
			_hammers = 0
			beat = 0
			remaining = WARNING
			strike.emit()


func busy() -> bool:
	return remaining > 0.0 or recovery > 0.0


func exposed(point: Vector2) -> bool:
	return source.distance_to(point) < RADIUS and _room.clear(source, point)


func advance(delta: float, hero: Fighter, point: Vector2) -> void:
	if remaining == 0.0:
		recovery = move_toward(recovery, 0.0, delta)
		return
	remaining = move_toward(remaining, 0.0, delta)
	if beat == 1 and remaining <= WARNING - DOUBLE_DELAY:
		beat = 2
		strike.emit()
	if is_zero_approx(remaining):
		remaining = 0.0
		if exposed(point):
			hero.take_damage(DAMAGE, hero.is_protected(), source, &"bell")
		recovery = OPENING
