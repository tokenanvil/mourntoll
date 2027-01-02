extends RefCounted

const Combat = preload("res://game/shaft_combat.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Room = preload("res://game/room.gd")
const WARNING := 1.15
const MIN_DISTANCE := 3.0
# Wachen und wiederkehrende Elitetypen je Ebene. Aktuelle und frühere
# Typen teilen sich das Kontingent, kein zusätzlicher Gegner entsteht.
const GUESTS := [
	[], [], [], [],
	[], [], [], [],
	[1], [], [], [],
	[], [], [], [],
	[], [], [], [4],
	[], [], [5], [],
	[], [], [], [],
	[], [5], [], [7],
	[], [4], [6, 7], [],
	[1], [8], [4, 9], [8, 1, 9],
]
const GUARDS := [
	["skeleton_sword", "skeleton_pike"], ["skeleton_axe", "skeleton_sword"],
	["hound", "skeleton_pike"], ["skeleton_pike", "lancer"],
	["hound", "skeleton_sword"], ["gnome", "gnome"],
	["stalker", "archer"], ["lancer", "skeleton_pike"],
	["skeleton_pike", "skeleton_sword"], ["archer", "gnome"],
	["mage", "skeleton_sword"], ["troll", "gnome"],
	["lancer", "gnome"], ["skeleton_sword", "gnome"],
	["cantor", "gnome"], ["skeleton_axe", "cantor"],
	["hound", "gnome"], ["stalker", "skeleton_sword"],
	["archer", "hound"], ["skeleton_pike", "gnome"],
	["lancer", "skeleton_sword"], ["skeleton_axe", "skeleton_pike"],
	["skeleton_pike", "skeleton_sword"], ["archer", "skeleton_sword"],
	["skeleton_axe", "gnome"], ["cantor", "gnome"],
	["vampire", "hound"], ["archer", "skeleton_sword"],
	["skeleton_pike", "lancer"], ["skeleton_sword", "hound"],
	["stalker", "skeleton_pike"], ["vampire", "skeleton_pike"],
	["hound", "skeleton_pike"], ["lancer", "gnome"],
	["skeleton_pike", "skeleton_sword"], ["lancer", "hound"],
	["skeleton_pike", "skeleton_sword"], ["lancer", "gnome"],
	["archer", "skeleton_pike"], ["skeleton_sword", "lancer"],
]

var groups: Array[Dictionary] = []
var arrivals: Array[Vector2] = []


var _axis := Vector2.ZERO


func _init(number: int, index: int, value := 0, reinforced := false) -> void:
	var level := ceili(number / 4.0)
	var section := floori(index / 4.0)
	var total := 14 + number + section
	var entry := floori(total * 0.4)
	var boss := number % 4 == 0 and index == 10
	var count := entry if index % 4 == 0 else total - entry - int(boss)
	var original := count
	if reinforced:
		count = Menagerie.reinforced(count + int(boss)) - int(boss)
	# Die ersten drei Eliteplätze gehören je einem Abschnitt. Zusätzliche
	# Plätze wechseln zwischen den sechs Kämpfen, auch über Levelgrenzen.
	var rank := section + (3 if index % 4 == 2 else 0)
	var elite_count := floori((number + 2 + 5 - rank) / 6.0)
	var kinds: Array[String] = []
	var elites: Array[int] = []
	var guards: Array = GUARDS[number - 1]
	var assigned := 0
	for i in count:
		var type := 0
		if assigned * original <= i * elite_count and assigned < elite_count:
			assigned += 1
			type = level
			var guests: Array = GUESTS[number - 1]
			if not guests.is_empty() and assigned % 2 == 0:
				type = guests[(rank + (assigned >> 1) - 1) % guests.size()]
		elites.append(type)
		kinds.append(Combat.elite_kind(type) if type else guards[(i + section) % guards.size()])
	if number == 20 and index == 10:
		_front(kinds, elites, [5, 4, 5])
	elif number == 35 and index == 10:
		_front(kinds, elites, [9, 6, 7])
	elif number == 37:
		_front(kinds, elites, [1, 10])
	elif number == 38:
		_front(kinds, elites, [8, 10])
	elif number == 39:
		var begins := index % 4 == 0
		_front(kinds, elites, [4 if begins else 9, 10, 9 if begins else 4])
	elif number == 40:
		var pair := [8, 1, 9]
		_front(kinds, elites, [pair[section], 10, pair[(section + 1) % 3]])
	# Zwei Plätze der ersten Gruppe. Eliten, Gesänge und die
	# Folgewellen behalten ihre jeweiligen Rollen und Positionen.
	var added := 0
	for i in range(mini(6, count) - 1, -1, -1):
		if elites[i] or guards.has("cantor"):
			continue
		kinds[i] = Menagerie.KINDS[(number + index + added * 7) % Menagerie.KINDS.size()]
		added += 1
		if added == 2:
			break
	var width := 6
	if value:
		width = 5 + posmod(value + number + index, 2)
		_axis = Vector2.from_angle(posmod(value + 17 * index + number, 12) * TAU / 12) * 2.8
	for start in range(0, count, width):
		groups.append({"kinds": kinds.slice(start, start + width), "elites": elites.slice(start, start + width), "boss": false})
	if boss:
		groups.append({"kinds": [Combat.boss_kind(level)], "elites": [0], "boss": true})


# Gemeinsame Angriffe brauchen dieselbe Welle. Die Plätze werden nur getauscht.
func _front(kinds: Array[String], elites: Array[int], order: Array[int]) -> void:
	for i in order.size():
		var other := elites.find(order[i], i)
		if other < 0:
			continue
		kinds[other] = kinds[i]
		kinds[i] = Combat.elite_kind(order[i])
		elites[other] = elites[i]
		elites[i] = order[i]


func mark(wave: int, room: Room, hero: Vector2) -> void:
	arrivals.clear()
	var group := groups[wave]
	if group.boss:
		var point := Vector2.ZERO if hero.length() >= MIN_DISTANCE else -hero.normalized() * 3.1
		arrivals.append(Vector2.RIGHT * 3.1 if hero.is_zero_approx() else point)
		return
	var angle := (wave * 5 % 12) * TAU / 12
	for radius: float in [5.0, 3.5, 6.5]:
		for i in 12:
			var point := _axis.rotated(wave * PI * 0.5) + Vector2.from_angle(angle + i * TAU / 12) * radius
			if hero.distance_to(point) < MIN_DISTANCE or not room.walkable(point):
				continue
			arrivals.append(point)
			if arrivals.size() == group.kinds.size():
				return


func clear_for(hero: Vector2) -> bool:
	for point in arrivals:
		if hero.distance_to(point) < MIN_DISTANCE:
			return false
	return true
