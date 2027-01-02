extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Loot = preload("res://game/loot.gd")
const Room = preload("res://game/room.gd")
const START := Vector2(0, 4)
const WARNING := 0.9
const CAP := 24
const EARLY_CAP := 18
const PRESSURE_WAVE := 11
const BATCH := 6
const MANA := 15
const EQUIPMENT := ["cleaver", "greatsword", "plate", "halberd", "maul", "mail", "dirk", "tower"]
const FORMATION := [
	Vector2(-5, -4), Vector2(5, -4), Vector2(-2, -6), Vector2(2, -6),
	Vector2(-6, 0), Vector2(6, 0), Vector2(-8, -6), Vector2(8, -6),
	Vector2(0, -8), Vector2(-4, -8), Vector2(4, -8), Vector2(-7, 6),
]

var wave: int
var resting: bool
var seed_value: int
var arrivals: Array[Vector2] = []
var remaining := 0.0
var _entrance := 0


func _init(value: int, number: int, cleared := false) -> void:
	seed_value = value
	wave = number
	resting = cleared
	_entrance = (value + number) % 4


func boss() -> bool:
	return wave % 5 == 0


func next_boss() -> int:
	return wave + 5 - wave % 5


func chance(upcoming := false) -> int:
	var number := wave if boss() and not upcoming else next_boss()
	return mini(75, 15 + number * 2)


func total() -> int:
	# Auch die besiegten Figuren bleiben bis zum Wellenwechsel für Treffer und Zauber adressierbar.
	return 1 if boss() else mini(60, 4 + 2 * wave)


func kind(index: int) -> String:
	if boss():
		return "boss"
	# Nur die erste Formation enthält Kreaturen. Die
	# Reserveplätze und jede fünfte Welle bleiben den Arenawachen vorbehalten.
	if wave >= 2 and index < FORMATION.size() and index % 2 == 1:
		var offset := seed_value + wave * 3 + (index >> 1)
		return Menagerie.KINDS[posmod(offset, Menagerie.KINDS.size())]
	var types := ["skeleton_sword"]
	if wave >= 2:
		types.append("skeleton_pike")
	if wave >= 3:
		types.append("archer")
	if wave >= 6:
		types.append_array(["gnome", "hound"])
	return types[(seed_value + wave * 7 + index) % types.size()]


func reward() -> Loot:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131 + wave * 3571
	var id: String = EQUIPMENT[rng.randi_range(0, EQUIPMENT.size() - 1)]
	if rng.randi_range(1, 100) > chance():
		return Loot.make(id)
	return Loot.make(id, "sharp", 4) if Loot.TEMPLATES[id].slot == Loot.WEAPON else Loot.make(id, "lined", 12)


func encounter() -> Encounter:
	var hall := Room.Hall.new(Vector2(30, 26), Vector2.INF, 1, false)
	hall.extend_aisles(Vector2(52, 45))
	var game := Encounter.new(Room.new(1, [], 0, hall))
	game.hero_pos = START
	game.arena = self
	game.active_limit = CAP if wave >= PRESSURE_WAVE else EARLY_CAP
	if resting:
		game.warden.hp = 0
		return game
	if boss():
		game.setup(["boss"], Vector2(0, -6))
		game.warden.max_hp += mini(1000, (wave - 5) * 5)
		game.warden.hp = game.warden.max_hp
	else:
		var first := mini(total(), FORMATION.size())
		var types: Array[String] = []
		for i in first:
			types.append(kind(i))
		game.setup(types, Vector2.ZERO, FORMATION.slice(0, first))
		game.reserve = total() - first
	game.alert = true
	return game


func left(game: Encounter) -> int:
	var count := game.reserve
	for foe in game.enemies:
		if foe.fighter.hp > 0:
			count += 1
	return count


func _safe(game: Encounter, point: Vector2) -> bool:
	return (point.distance_to(game.hero_pos) >= 3.0 and game.room.walkable(point)
		and game._spaced(null, point) and not game.room.path(point, game.hero_pos).is_empty())


func reinforce(game: Encounter, delta: float) -> void:
	if arrivals.is_empty():
		var free := game.active_limit - (left(game) - game.reserve)
		var count := mini(BATCH, game.reserve)
		if wave >= PRESSURE_WAVE:
			# Ein teilweise belegter Zugang lässt oft nur zwei Plätze übrig.
			count = mini(count, free)
		if count <= 0 or free < count:
			return
		# Bei belegtem Zugang die nächste Seite prüfen.
		for side in 4:
			for i in BATCH:
				var point := Vector2(-5 + 2 * i, -8).rotated(_entrance * PI * 0.5).round()
				if _safe(game, point):
					arrivals.append(point)
					if arrivals.size() == count:
						break
			_entrance = (_entrance + 1) % 4
			if not arrivals.is_empty():
				break
		remaining = WARNING
		return
	remaining = move_toward(remaining, 0.0, delta)
	if remaining > 0:
		return
	for point in arrivals:
		if not _safe(game, point):
			continue
		game._add_enemy(kind(game.enemies.size()), point)
		game.enemies.back().emergence = 0.32
		if game.warden.hp == 0:
			game.target_index = game.enemies.size() - 1
		game.reserve -= 1
	arrivals.clear()
