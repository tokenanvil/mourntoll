extends RefCounted

# Sechs fest adressierbare Bezirke im selben Koordinatensystem.
const Vault = preload("res://game/hidden_vault.gd")
const Chain = preload("res://game/road_traps.gd")
const Brood = preload("res://game/brood.gd")
const Land = preload("res://game/road_land.gd")
const AREA := Rect2(-72, -54, 144, 108)
const CENTERS := [Vector2(-48, -27), Vector2(0, -27), Vector2(48, -27),
	Vector2(-48, 27), Vector2(0, 27), Vector2(48, 27)]
const BOLT := Rect2(23, -4, 2, 8)
const ALL := 63
const PACK_STRIDE := 1024

var siege := false
var reinforced: bool
var secrets: Array[Vault] = []
var chain := Chain.new()
var nest: Brood
var land: Land
var centers: Array[Vector2] = []
var walls: Array[Rect2] = []
var events: Array[int] = []
var prizes := 0
var cleared := 0
var fallen: Dictionary[int, bool] = {}
var seen := 0
var opened: bool:
	get:
		var remaining := seen
		for i in 2:
			remaining &= remaining - 1
		return remaining != 0
var seed_value: int
var number: int
var region: String
var depth: int


func _init(value: int, floor_no: int, biome: String, layer: int, fallback: bool, more_guards := false) -> void:
	reinforced = more_guards
	number = floor_no
	depth = layer
	region = biome
	seed_value = value * 131 + number * 17 + layer
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for p: Vector2 in CENTERS:
		var offset := Vector2.ZERO if fallback else Vector2(rng.randi_range(-4, 4), rng.randi_range(-4, 4))
		centers.append(p + offset)
	# Die äußeren Bögen bilden einen Rundweg. Erst drei entdeckte Bezirke öffnen
	# den Riegel der kurzen Querung in der Mitte.
	for x in [-24, 24]:
		for side in [-1, 1]:
			var crossing := 27 if fallback else rng.randi_range(20, 34)
			for span: Vector2 in [Vector2(4, crossing - 4), Vector2(crossing + 4, 54)]:
				var z := span.x if side == 1 else -span.y
				if x == 24 and side == 1 and span.y == 54:
					walls.append(Rect2(23, z, 2, 40 - z))
					walls.append(Rect2(23, 44, 2, 10))
				else:
					walls.append(Rect2(x - 1, z, 2, span.y - span.x))
	for x in [-68, -43, 29, 53]:
		walls.append(Rect2(x, -1, 14, 2))
	land = Land.new(self)
	# Auf den Nebenpfaden beanspruchen Wasser und Wehre den Platz der inneren Höfe.
	var count := 2 if not region.is_empty() else 2 + posmod(seed_value, 3)
	for i in count:
		secrets.append(Vault.new(self, i))
	events.resize(event_count())
	events.fill(0)
	var kind := Brood.type_for(self)
	if kind >= 0:
		nest = Brood.new(self, kind)


func zone(at: Vector2) -> int:
	at = preload("res://game/overpass.gd").flat(at)
	return clampi(floori((at.x + 72) / 48), 0, 2) + (3 if at.y >= 0 else 0)


func discover(point: Vector2) -> bool:
	var bit := 1 << zone(point)
	if seen & bit:
		return false
	seen |= bit
	return true


func obstacles() -> Array[Rect2]:
	var result := walls + land.blocks
	if not chain.spent(Chain.WALL):
		result.append(Chain.CRACK)
	if not chain.spent(Chain.PILLAR):
		result.append(Chain.BASE)
	for vault in secrets:
		if vault.state:
			result.append_array(vault.blocks)
		else:
			result.append(vault.lid)
	if not opened:
		result.append(BOLT)
	return result


func event_count() -> int:
	return 1 + posmod(seed_value + number, 3)


func elites() -> int:
	return 5 if number or depth == 2 or not region.is_empty() else 1 + depth * 2


func pack_count() -> int:
	# Vierzehn Rudel, die Hauptleute und die Wache auf der Empore.
	return 15 + elites()


func save() -> Dictionary:
	var result := {"seen": seen, "chain": chain.used, "cleared": cleared, "prizes": prizes, "events": events.duplicate()}
	if siege:
		result.siege = true
	if not fallen.is_empty():
		result.fallen = fallen.keys()
	result.vaults = secrets.map(func(vault): return vault.state)
	if nest:
		result.nest = [nest.hp, nest.paid, nest.hatched]
	return result


func restore(data: Variant) -> bool:
	if not data is Dictionary or not integer(data.get("seen"), ALL):
		return false
	if not data.get("siege", false) is bool:
		return false
	siege = data.get("siege", false)
	if data.has("vaults"):
		if not data.vaults is Array or data.vaults.size() != secrets.size():
			return false
		for i in secrets.size():
			if not integer(data.vaults[i], Vault.TAKEN):
				return false
			secrets[i].state = int(data.vaults[i])
	if not integer(data.get("chain", 0), 255):
		return false
	chain.used = int(data.get("chain", 0))
	var limit := (1 << (14 + elites())) - 1
	if not integer(data.get("cleared", 0), limit * 2 + 1) or not integer(data.get("prizes", 0), limit):
		return false
	prizes = int(data.get("prizes", 0))
	if prizes & 16383 or (prizes & int(data.get("cleared", 0))) != prizes:
		return false
	var losses: Variant = data.get("fallen", [])
	var groups := pack_count() + secrets.size()
	if not losses is Array or losses.size() > groups * 100:
		return false
	fallen.clear()
	for id in losses:
		if not integer(id, groups * PACK_STRIDE - 1) or fallen.has(int(id)):
			return false
		fallen[int(id)] = true
	if data.has("events"):
		if not data.events is Array or data.events.size() != event_count():
			return false
		for i in event_count():
			if not integer(data.events[i], 3):
				return false
			events[i] = int(data.events[i])
	if data.has("nest"):
		var state: Variant = data.nest
		if not nest or not state is Array or state.size() not in [2, 3] or not integer(state[0], Brood.HEALTH):
			return false
		if not state[1] is bool or (state[1] and state[0] != 0):
			return false
		if state.size() == 3 and not state[2] is bool:
			return false
		nest.hatched = state.size() == 3 and state[2]
		nest.hp = int(state[0])
		nest.paid = state[1]
	cleared = int(data.get("cleared", 0))
	seen = int(data.seen)
	return true


static func integer(n: Variant, limit: int) -> bool:
	return (n is int or n is float) and n >= 0 and n <= limit and int(n) == n
