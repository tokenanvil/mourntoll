extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")

var slow := 0.0
var chill := 0.0
var bound := 0.0
var scent := 0.0
var jammed := 0.0
var poison := 0.0
var _grip: Enemy
var _venom: Enemy


func advance(delta: float, hero: Fighter) -> void:
	slow = move_toward(slow, 0.0, delta)
	chill = move_toward(chill, 0.0, delta)
	bound = move_toward(bound, 0.0, delta)
	scent = move_toward(scent, 0.0, delta)
	jammed = move_toward(jammed, 0.0, delta)
	if _grip and _grip.fighter.hp == 0:
		bound = 0.0
		_grip = null
	if poison > 0.0:
		poison = move_toward(poison, 0.0, delta)
		if _venom.fighter.hp == 0:
			poison = 0.0
		elif poison == 0.0:
			hero.take_damage(6, hero.is_protected(), _venom.pos, &"poison")


func pace() -> float:
	if bound > 0.0:
		return 0.0
	return 0.46 if slow > 0.0 or chill > 0.0 else 1.0


func release(foe: Enemy) -> void:
	if foe == _grip:
		bound = 0.0
		_grip = null
	if foe == _venom:
		poison = 0.0
	if foe.kind == "ore_beetle":
		jammed = 0.0


# Erst nach einem wirklichen Treffer anwenden. Eine Parade oder Deckung
# verhindert auch den Sog, die Witterung und alle verzögerten Effekte.
func impact(foe: Enemy, group: Array[Enemy], hero: Vector2, room: Room) -> Vector2:
	var force := 0.0
	match foe.kind:
		"bridge_troll":
			force = 1.75
			foe.fighter.hp = mini(foe.fighter.max_hp, foe.fighter.hp + 7)
		"dark_wolf":
			for other in group:
				if (other != foe and other.kind == "dark_wolf" and other.fighter.hp > 0
						and other.pos.distance_to(hero) < 2.8 and room.clear(other.pos, hero)
						and absf(hero.direction_to(foe.pos).cross(hero.direction_to(other.pos))) > 0.6):
					slow = 1.2
					break
		"giant_rat":
			scent = 3.0
		"thorn_widow", "root_elder", "deep_kraken":
			_grip = foe
			bound = 0.72 if foe.kind == "thorn_widow" else 1.1
			if foe.kind == "deep_kraken":
				force = -2.0
		"salt_scorpion", "plague_reeve":
			_venom = foe
			poison = 1.55 if foe.kind == "plague_reeve" else 1.0
		"bog_toad", "chain_penitent":
			force = -2.7 if foe.kind == "bog_toad" else -1.6
		"frost_serpent":
			if chill > 0.0:
				_grip = foe
				bound = 0.85
			chill = 4.0
		"slag_boar":
			force = 1.12
		"wick_mother":
			for ally in group:
				if (ally != foe and 0 < ally.fighter.hp and ally.fighter.hp < ally.fighter.max_hp
						and ally.pos.distance_to(foe.pos) <= 5.0 and room.clear(foe.pos, ally.pos)):
					ally.fighter.hp = mini(ally.fighter.max_hp, ally.fighter.hp + 9)
					break
	if force == 0.0:
		return hero
	# Auch ein sehr langer Zungenschlag endet vor dem Körper und vor Hindernissen.
	force = maxf(force, -maxf(0.0, hero.distance_to(foe.pos) - 0.84))
	var step := foe.pos.direction_to(hero) * force / 16.0
	for i in 16:
		if not room.can_step(hero, hero + step):
			break
		hero += step
	return hero
