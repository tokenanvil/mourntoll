extends RefCounted

const Loot = preload("res://game/loot.gd")
const Menagerie = preload("res://game/menagerie.gd")
const NAMES := ["Vergessene Krypta", "Schatzmine", "Rattenkeller"]
const LEADERS := ["Nekromant", "Salzstachel", "Münzfresser"]
const CENTERS := [Vector2(-68,-28), Vector2(68,28), Vector2(68,-28), Vector2(-68,28)]
enum { HIDDEN, OPEN, WON, TAKEN }

var state := HIDDEN
var kind: int
var slot := -1
var at: Vector2
var grip: Vector2
var chest: Vector2
var lid: Rect2
var blocks: Array[Rect2] = []
var value: int
var depth: int
var _guards: int


func _init(road, id: int) -> void:
	var first := 2 if road.number in [5,6,7,8] else (1 if road.depth == 1 else 0)
	kind = (first + id) % 3
	_guards = [81, 30, 40][kind]
	if road.reinforced:
		_guards = Menagerie.reinforced(_guards)
	at = CENTERS[(id + posmod(road.seed_value, 4)) % 4]
	var side := signf(at.x)
	grip = at - Vector2.RIGHT * side * 4.65
	chest = at + Vector2(2.05 * side, 2.8)
	lid = Rect2(at - Vector2(4, 6), Vector2(8, 12))
	for sign_z in [-1, 1]:
		var z: float = at.y + sign_z * 5.5
		blocks.append(Rect2(at.x - 4, z - 0.5, 8, 1))
		blocks.append(Rect2(at.x - side * 3.5 - 0.5, at.y + sign_z * 3.5 - 1.5, 1, 3))
	value = road.seed_value * 37 + id * 4099 + 173
	depth = 2 if road.number else road.depth


func strike(run, point: Vector2) -> bool:
	if point == grip and state == HIDDEN:
		state = OPEN
		run.game.room.rebuild()
		for foe in run.game.enemies:
			foe.waypoint = Vector2.INF
		run.explored.emit()
		return true
	if point == chest and state >= OPEN:
		claim(run)
		return true
	return false


func guard_count() -> int:
	return _guards


func _attach(hunt) -> void:
	var company := [["mage", "skeleton_sword", "skeleton_pike", "skeleton_axe"],
		["salt_scorpion", "salt_scorpion", "gnome", "salt_scorpion"],
		["coin_eater", "giant_rat", "giant_rat", "gnome"]]
	var roster := [company[kind][0]]
	for i in guard_count() - 1:
		roster.append(company[kind][1 + i % 3])
	var road = hunt.room.reach
	slot = hunt.add(at, roster, "secret", road.pack_count() + road.secrets.find(self))
	var pack: Dictionary = hunt.packs[slot]
	pack.title = LEADERS[kind]
	pack.first = [3, 0, 2][kind]
	pack.second = -1


func advance(run) -> void:
	if state != OPEN:
		return
	var hunt = run.hunt
	var game = run.game
	if not hunt.active.has(slot):
		if game.hero_pos.distance_to(at) <= 9 and game.room.clear(game.hero_pos, at):
			if slot == -1:
				_attach(hunt)
			hunt.wake(slot)
		return
	if settle(run) or game.hero_pos.distance_to(at) <= 22:
		return
	# Beim Rückzug bleibt der Eingang offen. Nur diese Wachen ziehen sich zurück.
	for foe in game.enemies:
		if foe.pack == slot and foe.fighter.hp:
			foe.fled = true
			foe.fighter.hp = 0
			foe.fighter.cancel_attack()
	hunt.retreat(game, slot)
	game.road_pending = hunt.reserves() > 0 or run.raid.slot >= 0
	if not game.warden.hp:
		game.retarget()


func settle(run) -> bool:
	if state != OPEN or not run.hunt.active.has(slot):
		return false
	if run.hunt.active[slot] < run.hunt.packs[slot].kinds.size():
		return false
	for foe in run.game.enemies:
		if foe.fighter.hp and foe.pack == slot:
			return false
	state = WON
	run.hunt.clear_pack(slot)
	run.hunt.active.erase(slot)
	run.explored.emit()
	return true


static func prize(seed_value: int, tier: int, ticket: int) -> Loot:
	var blade := Loot.roll(seed_value, Loot.WEAPON)
	for id: String in Loot.CHANCES[tier]:
		var rule: Dictionary = Loot.TRAITS[id]
		ticket -= int(Loot.CHANCES[tier][id]) * (2 if rule.has("base") else 1)
		if ticket < 0:
			return Loot.make(rule.get("base", blade.id), id)
	return blade


func claim(run) -> bool:
	if state != WON or run.game.hero_pos.distance_to(chest) > run.game.hero.reach + 0.35:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = value + 413731
	var item := prize(value, depth, rng.randi_range(0, 99))
	var taken: bool = run.inventory.pickup(item)
	if not taken and (not run.can_drop() or run.ground().size() >= run.FloorState.MAX_GROUND):
		run.shaft_changed.emit("Kein Platz. Der Schatz bleibt in der Truhe.")
		return false
	state = TAKEN
	if taken:
		run.picked_up.emit(item)
	else:
		run._place(item, chest)
		run.bag_full.emit()
	run.explored.emit()
	return true
