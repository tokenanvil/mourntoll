extends RefCounted

signal damaged
signal health_lost(amount: int, origin: Vector2, cause: StringName, killed: bool)
signal died
signal disrupted

enum Phase { IDLE, WINDUP, RECOVERY }

const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const COUNTER_FACTOR := 1.5
const PERFECT_FACTOR := 2.0
const HERO := {
	"max_hp": 100, "damage": 15, "reach": 1.65, "windup": 0.22, "recovery": 0.65,
}
const WARDEN := {
	"max_hp": 100, "damage": 36, "reach": 2.15, "windup": 0.95, "recovery": 1.1,
}

var max_hp: int
var damage: int
var reach: float
var windup: float
var recovery: float
var hp: int
# Phasengrenze für abgeschirmte Gegner, auch bei Mehrfachtreffern.
var health_floor := 0
var pace := 1.0
var phase := Phase.IDLE
var technique := Loot.Move.SPIN
var weapon_affix := ""
var circle := false
var follow_up := false
var counter := false
var perfect_counter := false
var sequence := 0
var weapon: Loot
var interrupted := false
var protection: Callable
var _next_follow_up := false
var _elapsed := 0.0
var _swing := 0.0
var _rest := 0.0


func _init(stats: Dictionary) -> void:
	max_hp = stats.max_hp
	damage = stats.damage
	reach = stats.reach
	windup = stats.windup
	recovery = stats.recovery
	technique = stats.get("move", Loot.Move.SPIN)
	circle = stats.get("circle", false)
	hp = max_hp


func set_attack(power: int, strike: Dictionary) -> void:
	var form: Loot.Move = strike.get("move", Loot.Move.SPIN)
	if (power != damage or reach != strike.reach or windup != strike.windup
			or recovery != strike.recovery or technique != form):
		reset_chain()
	technique = form
	circle = strike.get("circle", false)
	damage = power
	reach = strike.reach
	windup = strike.windup
	recovery = strike.recovery


func begin_attack(tempo := 1.0) -> bool:
	if hp == 0 or phase != Phase.IDLE:
		return false
	follow_up = counter or _next_follow_up
	phase = Phase.WINDUP
	# Griffe und Tempo gelten ab dem nächsten Hieb, auch wenn die Serie im Schwung endet.
	_swing = windup / tempo
	_rest = recovery / tempo
	_elapsed = 0.0
	return true


func cancel_attack() -> void:
	counter = false
	perfect_counter = false
	if phase == Phase.WINDUP:
		phase = Phase.IDLE


func reset_chain() -> void:
	sequence = 0
	cancel_attack()
	follow_up = false
	_next_follow_up = false


func prepare_counter(perfect := false) -> void:
	# Nur eine gelungene Parade darf die eigene Erholung abkürzen.
	phase = Phase.IDLE
	counter = true
	perfect_counter = perfect


func counter_factor() -> float:
	return PERFECT_FACTOR if perfect_counter else COUNTER_FACTOR


func interrupt() -> void:
	disrupted.emit()
	if phase == Phase.WINDUP:
		interrupted = true
		phase = Phase.RECOVERY
		_elapsed = 0.0


func progress() -> float:
	if phase == Phase.IDLE:
		return 0.0
	return _elapsed / (_swing if phase == Phase.WINDUP else _rest)


func in_reach(distance: float) -> bool:
	# Die Drehung um das Ziel kann den Radius um wenige Mikrometer ändern.
	return distance <= reach or is_equal_approx(distance, reach)


func advance(delta: float, target: Fighter, distance: float, clear: bool) -> void:
	advance_attack(delta, target, clear and in_reach(distance))


func strike_power(finisher: bool) -> int:
	if counter:
		return ceili(damage * counter_factor())
	return damage * 2 if finisher else damage


func advance_attack(delta: float, target: Fighter, hits: bool, finisher := false, factor := 1.0,
		origin := Vector2.INF) -> float:
	if phase == Phase.IDLE:
		return delta
	_elapsed += delta
	if phase == Phase.WINDUP and _finished(_swing):
		# Bei großen Zeitschritten zählt die Restzeit bereits zur Erholung.
		_elapsed = maxf(0.0, _elapsed - _swing)
		phase = Phase.RECOVERY
		_next_follow_up = not follow_up
		if hits:
			var power := ceili(strike_power(finisher) * factor)
			if finisher and technique == Loot.Move.LUNGE:
				# Erst die Summe runden. Kein Restschaden springt zum nächsten Ziel.
				if target.is_protected():
					power = ceili(power * 0.5)
				for count in range(6, 0, -1):
					if target.hp == 0:
						break
					var part := ceili(float(power) / count)
					target.take_damage(part, false, origin, &"weapon")
					power -= part
			else:
				target.take_damage(power, target.is_protected(), origin, &"perfect" if perfect_counter else &"weapon")
	if phase == Phase.RECOVERY and _finished(_rest):
		phase = Phase.IDLE
		cancel_attack()
		interrupted = false
		# Bei einer Schlagfolge gehört der Rest des Takts zum nächsten Hieb.
		return maxf(0.0, _elapsed - _rest)
	return 0.0


func _finished(duration: float) -> bool:
	return _elapsed > duration or is_equal_approx(_elapsed, duration)


func is_protected() -> bool:
	return protection.is_valid() and protection.call()


# Bei einem Flächentreffer gilt für alle Opfer der Schutz vor dem ersten Schaden.
func take_damage(amount: int, guarded := is_protected(), origin := Vector2.INF, cause: StringName = &"hit") -> int:
	if hp <= health_floor or amount <= 0:
		return 0
	var lost := mini(hp - health_floor, ceili(amount * 0.5) if guarded else amount)
	hp -= lost
	health_lost.emit(lost, origin, cause, hp == 0)
	damaged.emit()
	if hp == 0:
		phase = Phase.IDLE
		reset_chain()
		died.emit()
	return lost
