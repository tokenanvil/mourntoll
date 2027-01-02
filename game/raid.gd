extends RefCounted

const Loot = preload("res://game/loot.gd")
const Menagerie = preload("res://game/menagerie.gd")
const NAMES := ["Knochenflut", "Blutmond", "Wilde Jagd", "Erwachen der Tiefe"]
const OBJECTIVES := ["Alle Reihen besiegen", "Beide Vampire besiegen", "Leittier besiegen", "Ungetüm besiegen"]
const SITES := [Vector2(-56, -11), Vector2(56, 11), Vector2(18, 8)]
const WARNING := 3.2

signal notice(text: String)

var sites: Array[Dictionary] = []
var giant := "bridge_troll"
var slot := -1
var warning := 0.0
var sent := 0
var delay := 0.0
var kind := 0
var entry: Array[Vector2] = []
var start := Vector2.ZERO


func _init(road) -> void:
	if road.number:
		giant = ["bridge_troll", "bell_golem", "ore_beetle", "slag_boar", "black_knight",
			"deep_kraken", "coin_eater", "chain_penitent", "root_elder", "bell_golem"][floori((road.number - 1) / 4.0)]
	elif road.region:
		giant = {"fen": "root_elder", "grove": "thorn_widow", "frost": "frost_serpent", "mill": "bridge_troll"}[road.region]
	else:
		giant = ["black_knight", "bridge_troll", "slag_boar"][road.depth]
	for i in road.event_count():
		var type: int = posmod(i - road.seed_value - 1, 4)
		var total := [mini(200, 80 + road.number * 3), 24, 28, 1]
		sites.append({"at": SITES[i], "kind": type, "total": total[type]})


func _begin(run, i: int) -> void:
	slot = i
	start = sites[slot].at
	kind = sites[slot].kind
	warning = WARNING
	sent = 0
	delay = 0
	entry.clear()
	for side in [-1, 1]:
		for ray in [Vector2(7, 0), Vector2(4, 4), Vector2(2, -5), Vector2(3, 0)]:
			var p: Vector2 = start + ray * side
			if run.game.room.can_step(start, p):
				entry.append(p)
				break


func _award(run) -> void:
	var road = run.game.room.reach
	for i in sites.size():
		if road.events[i] == 2 and run.can_drop():
			road.events[i] = 3
			var blade := Loot.roll(road.seed_value + 303 * i, Loot.WEAPON)
			run._place(Loot.make(blade.id, "sharp", Loot.AFFIXES.sharp.max), sites[i].at)


func leave(run, victory := false) -> void:
	if slot < 0:
		return
	var game = run.game
	game.room.reach.events[slot] = 2 if victory else 1
	for foe in game.enemies:
		if foe.pack == -10 - slot and foe.fighter.hp:
			foe.fighter.hp = 0
			foe.fighter.cancel_attack()
			foe.fled = true
	slot = -1
	game.road_pending = run.hunt.reserves() > 0
	if not game.warden.hp:
		game.retarget()
	_award(run)
	notice.emit(NAMES[kind] + (" besiegt" if victory else " · Rückzug"))
	run.explored.emit()


func _won(game) -> bool:
	if not sent or (kind == 0 and sent < sites[slot].total) or (kind == 1 and sent <= 12):
		return false
	for foe in game.enemies:
		if foe.pack == -10 - slot and foe.fighter.hp and (kind == 0 or foe.chief):
			return false
	return true


func advance(run, delta: float) -> void:
	if delta <= 0:
		return
	var game = run.game
	_award(run)
	if slot < 0:
		if run.shaft_story and run.shaft_story.waiting() > 0:
			return
		for i in sites.size():
			var p: Vector2 = sites[i].at
			if not game.room.reach.events[i] and game.hero_pos.distance_to(p) < 6 and game.room.clear(p, game.hero_pos):
				_begin(run, i)
				break
		return
	if _won(game):
		leave(run, true)
		return
	if start.distance_to(game.hero_pos) > (62 if kind == 1 else 34):
		leave(run)
		return
	if warning > 0:
		warning = maxf(0, warning - delta)
		if warning > 0.000001:
			return
		warning = 0
	game.road_pending = true
	delay = maxf(0, delay - delta)
	var count := mini(Menagerie.BATCH, mini(game.active_limit - game.living(), sites[slot].total - sent))
	if delay > 0 or count <= 0 or entry.is_empty():
		return
	var kinds := []
	var places: Array[Vector2] = []
	for j in count:
		var id := sent + j
		var point: Vector2 = run.hunt._free(game, entry[id % entry.size()])
		if not point.is_finite() or places.any(func(old): return old.distance_to(point) < 1.1):
			break
		places.append(point)
		match kind:
			0: kinds.append("skeleton_pike" if id % 4 == 2 else "skeleton_sword")
			1: kinds.append("vampire" if id % 12 == 0 else "shaft_bat")
			2: kinds.append("dark_wolf")
			3: kinds.append(giant)
	if places.is_empty():
		return
	run.hunt.summon(run, kinds, places, 0)
	for j in places.size():
		var foe = game.enemies[game.enemies.size() - places.size() + j]
		foe.pack = -10 - slot
		foe.serial = foe.pack * 1024 - sent
		if (kind == 0 and sent == sites[slot].total - 1) or (kind == 1 and sent % 12 == 0) or (kind >= 2 and not sent):
			run.hunt.lead(foe, {"first": [3, 2, 1, 0][kind], "second": 1 if kind == 3 else -1,
				"title": ["Knochenhauptmann", "Blutgraf", "Leittier", "Ungetüm"][kind]})
		sent += 1
	delay = 0.5
