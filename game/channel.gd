extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Hazard = preload("res://game/hazard.gd")
const AREA := Rect2(-1.25, -5, 2.5, 10)
const LEVER := Vector2(-2.25, 0)
const REACH := 1.1
const COOLING := 0.55

var ready := false
var remaining := 0.0
var warning: bool:
	get: return remaining > 0
var heat := 0.0


func contains(point: Vector2) -> bool:
	# Auch die südliche und östliche Kante der Markierung zählen.
	return point == point.clamp(AREA.position, AREA.end)


func reserved(point: Vector2) -> bool:
	return AREA.grow(0.65).has_point(point) or LEVER.distance_to(point) < 1.0


func pull() -> void:
	ready = false
	remaining = Hazard.WARNING


func quench() -> void:
	ready = false
	remaining = 0.0
	heat = 0.0


func advance(delta: float, game: Encounter) -> void:
	heat = maxf(0.0, heat - delta / COOLING)
	if not warning:
		return
	remaining = move_toward(remaining, 0.0, delta)
	if warning:
		return
	heat = 1.0
	# Beim selben Guss zählen alle Opfer, auch bei tödlichem Eigenschaden.
	# Den Vorrang der Niederlage vor der Prämie entscheidet der Abstieg.
	var ward := game.chant_target()
	if contains(game.hero_pos):
		game.hero.take_damage(Hazard.DAMAGE, game.hero.is_protected(), AREA.get_center(), &"fire")
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp > 0 and contains(foe.pos):
			foe.fighter.take_damage(Hazard.FOE_DAMAGE, foe == ward, AREA.get_center(), &"fire")
			if i not in game.hits:
				game.hits.append(i)
