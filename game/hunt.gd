extends RefCounted

const Loot = preload("res://game/loot.gd")
const Encounter = preload("res://game/encounter.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Room = preload("res://game/room.gd")
const Waves = preload("res://game/shaft_waves.gd")
const SIGNS := {
	"fen": ["bog_toad", "hound", "root_elder"],
	"frost": ["frost_serpent", "shard_witch", "dark_wolf"],
	"grove": ["dark_wolf", "thorn_widow", "hound"],
	"mill": ["gnome", "skeleton_pike", "giant_rat"],
}
const LOCAL := [
	["skeleton_sword", "skeleton_pike", "skeleton_axe"],
	["gnome", "salt_scorpion", "ore_beetle"],
	["hound", "slag_boar", "mage"],
]

var packs: Array[Dictionary] = []
var active: Dictionary = {}
var room: Room
var _delay := 0.0
var _offset := 0


func _init(site: Room) -> void:
	room = site
	var road := room.reach
	var rng := RandomNumberGenerator.new()
	rng.seed = road.seed_value
	for secret in road.secrets:
		secret.slot = -1
	var level := road.number
	var kinds: Array = SIGNS.get(road.region, LOCAL[mini(2, road.depth)])
	if level:
		kinds = Waves.GUARDS[level - 1]
		if level == 6:
			kinds = ["giant_rat", "giant_rat", "gnome"]
	for i in 10:
		var point := road.centers[i % 6]
		if i >= 6:
			point = Vector2(-36 if i % 2 == 0 else 36, -15 if i < 8 else 15)
		var total := rng.randi_range(5, 8) if i < 6 else 20 + floori(level / 3.0)
		if i == 9:
			total = 50 + level
		var roster := []
		for j in total:
			roster.append(kinds[rng.randi() % kinds.size()])
		add(point, roster, "line")
	# In der Vorkrypta bewacht nur eine Elitegruppe die Flanke. Die vier
	# kleinen Trupps stehen daher an den Zugängen, außerhalb des Weckradius.
	# Später bleiben die Ecken besetzt, damit sich die Trupps am Tor nicht stauen.
	var posts := [Vector2(-65, -47), Vector2(-65, 47), Vector2(65, -47), Vector2(65, 47)]
	if road.elites() == 1:
		posts = [Vector2(0, 39.5), Vector2(-49, -1.9), Vector2(0, -39.5), Vector2(48, 1.9)]
	for point: Vector2 in posts:
		add(point, [kinds[0], kinds[1], kinds[0], kinds[1], kinds[0]], "line")

	_companies(kinds, rng)
	add(Room.Bridge.DECK.get_center(), ["archer", "skeleton_axe", "archer"], "gallery")
	if road.reinforced:
		_reinforce()


func _reinforce() -> void:
	# Erst nach der Auslosung erweitern. Die bisherigen Kennungen und die
	# Hauptleute bleiben gleich, gerundet wird über die gesamte Wegscheide.
	var total := 0
	for pack in packs:
		var kinds: Array = pack.kinds
		var count := kinds.size()
		var target := Menagerie.reinforced(total + count) - Menagerie.reinforced(total)
		for i in target - count:
			kinds.append(kinds[i + int(pack.role == "elite")])
		total += count


func _companies(kinds: Array, rng: RandomNumberGenerator) -> void:
	var road := room.reach
	var places := [Vector2(-45, 46), Vector2(42, -46), Vector2(-14, 45),
		Vector2(18, -47), Vector2(44, 46)]
	for i in road.elites():
		var second := road.elites() >= 5 and i in [0, 3]
		var first := int(rng.randi() % 4) if road.elites() > 1 else 0
		var captain := "black_knight" if i % 2 == 0 else str(kinds[0])
		var company := [captain]
		for j in rng.randi_range(10, 13):
			company.append(kinds[rng.randi() % kinds.size()])
		var id := add(places[i], company, "elite")
		packs[id].first = first
		packs[id].second = (first + 1 + rng.randi() % 3) % 4 if second else -1
		packs[id].title = Encounter.Enemy.Chief.TITLES[i] if second else "Hauptmann"


func add(point: Vector2, kinds: Array, role: String, slot := -1) -> int:
	var id := packs.size() if slot < 0 else slot
	packs.append({"at": point, "kinds": kinds, "role": role, "base": id * Room.Reach.PACK_STRIDE})
	return packs.size() - 1


func _group_limit(pack: Dictionary) -> int:
	if pack.role in ["line", "elite"]:
		return Menagerie.group_size(pack.kinds.size())
	return pack.kinds.size()


func posts(i: int) -> Array[Vector2]:
	var pack := packs[i]
	if pack.has("posts"):
		return pack.posts
	var points: Array[Vector2] = [pack.at]
	if pack.role in ["line", "elite"]:
		var limit := mini(_group_limit(pack), Menagerie.GROUP_LIMIT)
		# Wenige Wachen am Mittelpunkt. Danach abwechselnd freie Flanken besetzen.
		for ring: float in [2.4, 5.6, 8.0]:
			var end := mini(Menagerie.BATCH, limit) if ring == 2.4 else limit
			for j in 16:
				if points.size() >= end:
					break
				var point: Vector2 = pack.at + Vector2.from_angle((i + j * 7) * TAU / 16) * ring
				if room.can_step(pack.at, point):
					points.append(point)
		pack.posts = points
		return points
	var count := mini(Menagerie.GROUP_LIMIT, Encounter.posted_count(pack.kinds.size()))
	for ring in range(1, 7):
		if points.size() >= count:
			break
		for j in 6 * ring:
			if points.size() >= count:
				break
			var point: Vector2 = pack.at + Vector2.from_angle(j * TAU / (6 * ring)) * (1.6 * ring)
			if room.can_step(pack.at, point):
				points.append(point)
	pack.posts = points
	return points


func _next(i: int, cursor: int) -> int:
	while cursor < packs[i].kinds.size() and room.reach.fallen.has(packs[i].base + cursor):
		cursor += 1
	return cursor


func retreat(game: Encounter, i: int) -> void:
	# Die Reihenfolge aktiver Reviere kann sich nach der Rückkehr ändern.
	for foe in game.enemies:
		if foe.pack == i and not foe.fighter.hp and not foe.fled:
			room.reach.fallen[foe.serial] = true
	if packs[i].role != "secret" and _next(i, 0) == packs[i].kinds.size():
		clear_pack(i)
	active.erase(i)


func clear_pack(i: int) -> void:
	if packs[i].role != "secret":
		room.reach.cleared |= 1 << i
	if not room.reach.fallen.is_empty():
		for slot in packs[i].kinds.size():
			room.reach.fallen.erase(packs[i].base + slot)


func valid_losses() -> bool:
	var counts := {}
	for id in room.reach.fallen:
		var i := floori(float(id) / Room.Reach.PACK_STRIDE)
		var size: int
		if i < packs.size():
			if not asleep(i):
				return false
			size = packs[i].kinds.size()
		else:
			var vault := room.reach.secrets[i - packs.size()]
			if vault.state != vault.OPEN:
				return false
			size = vault.guard_count()
		counts[i] = counts.get(i, 0) + 1
		if id % Room.Reach.PACK_STRIDE >= size or counts[i] >= size:
			return false
	return true


func asleep(i: int) -> bool:
	return not room.reach.cleared & (1 << i) and not active.has(i)


func wake(i: int) -> void:
	if asleep(i):
		active[i] = _next(i, 0)


func spot(point: Vector2, radius: float) -> int:
	for i in packs.size():
		if not asleep(i):
			continue
		var at: Vector2 = packs[i].at
		if packs[i].role == "gallery":
			if Room.Bridge.flat(point).distance_to(Room.Bridge.flat(at)) <= minf(radius, 7) and room.clear(point, at):
				return i
		elif packs[i].role in ["line", "elite"] and point.distance_to(at) <= radius and room.clear(point, at):
			return i
	return -1


func reserves() -> int:
	var count := 0
	for i in active:
		count += packs[i].kinds.size() - active[i]
	return count


func _free(game: Encounter, at: Vector2) -> Vector2:
	for j in 64:
		var slot := (_offset + j) % 64
		var point := at + Vector2.from_angle(slot * TAU / 16) * (3.3 + floori(slot / 16.0) * 1.6)
		if point.distance_to(game.hero_pos) < 3 or not room.walkable(point) or not room.can_step(at, point):
			continue
		if not game.enemies.any(func(e): return e.fighter.hp and e.pos.distance_squared_to(point) < 1.25):
			# Fünf von 16 Sektoren weiter, damit Nachrücker aus mehreren Richtungen kommen.
			_offset = (slot + 5) % 16
			return point
	return Vector2.INF


func advance(run, delta: float) -> void:
	var game: Encounter = run.game
	for secret in room.reach.secrets:
		secret.advance(run)
	_officers(game, delta)
	_pay(run)
	var nearby := spot(game.hero_pos, 12.0)
	if nearby >= 0:
		wake(nearby)
	if active.is_empty():
		return
	game.road_pending = reserves() > 0
	_delay = maxf(0, _delay - delta)
	if _delay > 0:
		return
	_delay = 0.35
	var free := mini(Menagerie.BATCH, game.active_limit - game.living())
	if free <= 0:
		return
	var alive := {}
	for foe in game.enemies:
		if foe.fighter.hp and foe.pack >= 0:
			alive[foe.pack] = alive.get(foe.pack, 0) + 1
	var fresh: bool = not run._ambush_only
	var added := 0
	# Reihum nachfüllen. Eine blockierte Flanke hält die übrigen nicht auf.
	for turn in free:
		for i in active:
			var cursor: int = active[i]
			if added >= free or cursor >= packs[i].kinds.size():
				continue
			if alive.get(i, 0) >= _group_limit(packs[i]):
				continue
			var waiting := posts(i)
			var at: Vector2 = waiting[cursor] if cursor < waiting.size() else Vector2.INF
			if not at.is_finite() or at.distance_to(game.hero_pos) < 3 or not game._spaced(null, at):
				at = _free(game, packs[i].at)
			if not at.is_finite():
				continue
			var kind: String = packs[i].kinds[cursor]
			if not run._ambush_only:
				run._start_extra_fight()
				game.start_patrol([kind], [at])
			else:
				game._add_enemy(kind, at, true)
				if game.warden.hp == 0:
					game.target_index = game.enemies.size() - 1
				game.alert = true
			var foe := game.enemies.back() as Encounter.Enemy
			foe.pack = i
			foe.serial = packs[i].base + cursor
			foe.emergence = 0.0 if cursor < waiting.size() else 0.32
			if cursor == 0 and packs[i].has("first"):
				lead(foe, packs[i])
			added += 1
			alive[i] = alive.get(i, 0) + 1
			active[i] = _next(i, cursor + 1)
	game.road_pending = reserves() > 0
	if added:
		run.ambush_started.emit(fresh)


func lead(foe: Encounter.Enemy, pack: Dictionary) -> void:
	foe.chief = Encounter.Enemy.Chief.new(pack.title, pack.first, pack.second)
	foe.fighter.max_hp = 118 if pack.second >= 0 else 68
	foe.fighter.hp = foe.fighter.max_hp
	foe.fighter.disrupted.connect(foe.chief.cancel)


func _officers(game: Encounter, delta: float) -> void:
	var reserved := false
	for foe in game.enemies:
		if foe.chief:
			foe.chief.advance(game, foe, delta)
			if foe.chief.remaining > 0:
				reserved = true
		if foe.fighter.phase == Encounter.Fighter.Phase.WINDUP:
			reserved = true
	if reserved:
		return
	for foe in game.enemies:
		if not foe.chief or not foe.fighter.hp or foe.chief.rest > 0 or foe.stagger > 0:
			continue
		if foe.fighter.phase != Encounter.Fighter.Phase.IDLE:
			continue
		if foe.pos.distance_to(game.hero_pos) <= 7 and room.clear(foe.pos, game.hero_pos):
			foe.chief.prepare(game, foe)
			return


func _pay(run) -> void:
	var road := room.reach
	if road.cleared >> 14 == 0:
		return
	for i in range(14, 14 + road.elites()):
		var bit := 1 << i
		if road.cleared & bit and not road.prizes & bit and run.can_drop():
			road.prizes |= bit
			run._place(Loot.roll(road.seed_value + i * 31, Loot.WEAPON), packs[i].at)


func summon(run, kinds: Array, points: Array[Vector2], wave: int) -> void:
	var game: Encounter = run.game
	var fresh: bool = not run._ambush_only
	if fresh:
		run._start_extra_fight()
		game.start_patrol(kinds, points)
	else:
		for i in kinds.size():
			game._add_enemy(kinds[i], points[i], true)
		if game.warden.hp == 0:
			game.target_index = game.enemies.size() - 1
		game.alert = true
	for i in kinds.size():
		var foe := game.enemies[game.enemies.size() - kinds.size() + i]
		foe.pack = -2
		foe.serial = -2 - 8 * wave - i
	run.ambush_started.emit(fresh)


func finish(run) -> void:
	for secret in room.reach.secrets:
		secret.settle(run)
	var reward := not active.is_empty()
	for i in active:
		clear_pack(i)
	active.clear()
	_pay(run)
	_delay = 0
	if not reward:
		return
	var game: Encounter = run.game
	game.hero.hp = mini(game.hero.max_hp, game.hero.hp + 12)
	run.skills.restore_mana(run.Spells.ROOM_MANA)
