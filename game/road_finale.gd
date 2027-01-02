extends RefCounted

const Hunt = preload("res://game/hunt.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Room = preload("res://game/room.gd")
const NAMES := ["Brückendurchbruch", "Festungssturm", "Boss mit Gefolge"]
const AIM := ["Speerreihe durchbrechen", "Beide Linien brechen", "Anführer und Gefolge besiegen"]
const WARNING := 1.15
const PACK := -30

var entry: Vector2
var mode: int
var start: Vector2
var site: Vector2
var total: int
var sent := 0
var wave := 0
var timer := WARNING
var guards: Array
var leader: String
var point: Vector2
var direction: float


func _init(road: Room.Reach, door: Vector2) -> void:
	entry = door
	var number := road.number
	mode = (number - 1) % 3 if number else [1, 0, 2, 1, 0, 2, 0][road.land.style]
	total = 24 + road.depth * 8 if not number else mini(102, 42 + number * 2)
	if number == 6:
		total = 112
	if road.reinforced:
		total = Menagerie.reinforced(total)
	guards = Hunt.SIGNS.get(road.region, Hunt.LOCAL[mini(road.depth, 2)])
	if number:
		guards = Hunt.Waves.GUARDS[number - 1]
		if number == 6:
			guards = ["giant_rat", "gnome", "giant_rat"]
	leader = ["troll", "black_knight", "vampire"][mode]
	if number or not road.region.is_empty():
		leader = guards[-1]
	direction = -1.0 if mode == 2 and road.depth == 2 else 1.0
	site = [Vector2(15, 42), Vector2(-40, -10), Vector2(-36, 9)][mode]
	if direction < 0:
		site = Vector2(39, 10)
	start = site - Vector2.RIGHT * 5 * direction
	if mode == 1:
		start = Vector2(-44.5, -8.5)
	point = site


func begin(game: Hunt.Encounter) -> void:
	game.scripted = true
	game.active_limit = Menagerie.EARLY_LIMIT
	game.hero_pos = start
	game.hero.hp = game.hero.max_hp
	var kind := _kind(0)
	game.start_patrol([kind], [site])
	var foe = game.enemies[0]
	foe.pack = PACK
	foe.serial = 50000
	foe.emergence = WARNING
	game.road_pending = true
	# Beim Raumeintritt darf noch der sichere Anfang gespeichert werden.
	game.alert = false
	sent = 1


func _kind(i: int) -> String:
	if i == total - 1 or (mode == 2 and i == floori(total / 2.0)):
		return leader
	if mode == 0 and not wave:
		return "skeleton_pike" if i % 2 == 0 else str(guards[0])
	if mode == 0 and i % 5 == 0:
		return "archer"
	return guards[i % guards.size()]


func _line() -> int:
	if mode == 0:
		return ceili(total * (wave + 1) / 3.0)
	return ceili(total * (wave + 1) / 2.0)


func advance(run, delta: float) -> void:
	var game = run.game
	game.alert = true
	run.hunt._officers(game, delta)
	if sent == total:
		return
	timer = maxf(0, timer - delta)
	if timer:
		return
	if sent >= _line():
		if game.living() > (0 if mode == 1 else 4):
			return
		wave += 1
		point = site + Vector2.RIGHT * direction * (wave * 1.75 if mode == 0 else 3.5)
		timer = 0.55
		return
	timer = 0.32
	var count := mini(Menagerie.BATCH, mini(game.active_limit - game.living(), _line() - sent))
	for j in count:
		var flank := Vector2.DOWN * (1 if sent % 2 else -1) if mode == 1 else Vector2.ZERO
		var at: Vector2 = run.hunt._free(game, point + flank)
		if not at.is_finite():
			break
		game._add_enemy(_kind(sent), at, true)
		var foe = game.enemies.back()
		foe.pack = PACK
		foe.serial = 50000 + sent
		foe.emergence = 0.29
		if not game.warden.hp:
			game.target_index = game.enemies.size() - 1
		if (mode == 2 and sent == floori(total / 2.0)) or (mode != 2 and sent == total - 1):
			run.hunt.lead(foe, {"title": "Torhauptmann", "first": mode, "second": -1})
		sent += 1
	game.road_pending = sent < total
	if count:
		run.ambush_started.emit(false)
