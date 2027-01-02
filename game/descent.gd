extends RefCounted

const Arena = preload("res://game/arena.gd")
const Channel = preload("res://game/channel.gd")
const ContainerLoot = preload("res://game/container_loot.gd")
const Contract = preload("res://game/contract.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Finale = preload("res://game/road_finale.gd")
const Raid = preload("res://game/raid.gd")
const Hunt = preload("res://game/hunt.gd")
const Hazard = preload("res://game/hazard.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const FloorState = preload("res://game/floor_state.gd")
const Skills = preload("res://game/skills.gd")
const Squad = preload("res://game/squad.gd")
const Expedition = preload("res://game/expedition.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Magic = preload("res://game/magic.gd")
const Patrol = preload("res://game/patrol.gd")
const Spells = preload("res://game/spells.gd")
const ShaftBook = preload("res://game/shaft_book.gd")
const ShaftStory = preload("res://game/shaft_story.gd")
const ShaftCombat = preload("res://game/shaft_combat.gd")
const ShaftWaves = preload("res://game/shaft_waves.gd")
const ShaftPlan = Dungeon.ShaftPlan
const DEPTHS := 3
const HOME := 12  # Hinter den zwölf Raum-IDs des zweiten Schachts.
const UP := HOME + 1
const DOWN := UP + 1
const LEVER := DOWN + 1
const MILL_DEVICE := LEVER + 1
const SEAM := MILL_DEVICE + 1
const MOLD := SEAM + 1
const TOMB_CONTROL := MOLD + 1
const SHAFT_CONTROL := 100
const SHORTCUT := 99
const NONE := -1
const INSCRIPTION := -2
const INSCRIPTIONS := ["candle", "ladle", "tongs", "chain"]
const DROP_SPACING := 1.125
const PICKUP_RADIUS := 1.2
const ROOM_GOLD := 8
const GUARDIAN_BONUS := 4
const BOOKS := [
	{Dungeon.EXIT: "fireball"},
	{Dungeon.ENTRY: "ring", Dungeon.EXIT: "wall"},
	{Dungeon.ENTRY: "frost"},
]
const SKELETONS := ["skeleton_axe", "skeleton_sword", "skeleton_pike"]

# Der Eingang hat in allen Kartenversionen denselben Kern. Die beiden Flanken
# lassen die Sicht auf den Pilger frei, die Hornschützen stehen dahinter.
const HORDE := {
	Vector2(-2.2, -3.65): "skeleton_sword",
	Vector2(2.3, 3.35): "skeleton_sword",
	Vector2(-7.2, -3.65): "skeleton_pike",
	Vector2(2.65, 1.3): "skeleton_pike",
	Vector2(-5.65, -6.1): "skeleton_axe",
	Vector2(0.9, -6.15): "skeleton_axe",
}

signal explored
signal shaft_changed(message: String)
signal entered
signal reinforcements
signal ambush_started(standalone: bool)
signal ambush_cleared
signal eruption(hazard: Hazard)
signal ground_changed
signal weir_requested
signal mill_changed
signal recovered
signal picked_up(item: Loot)
signal gathered(items: Array[Loot])
signal learned(id: String)
signal story_changed
signal inscription_read(id: String)
signal bag_full
signal ended
signal victory(gold: int, xp: int, explanation: String)

var shaft_story: ShaftStory
var shaft_combat: ShaftCombat
var shaft_waves: ShaftWaves
var floors: Array[FloorState] = []
var depth := 0
var plan: Dungeon:
	get: return floors[depth].plan
var visited: Array[int]:
	get: return floors[depth].visited
var game: Encounter
var arena: Arena
var finale: Finale
var raid: Raid
var hunt: Hunt
var patrol: Patrol
var hazard: Hazard
var channel: Channel
var warded: bool:
	get: return plan.expedition in Expedition.IDS and Dungeon.CACHE in visited and (
		current != Dungeon.CACHE or exits_open())
var inventory: Inventory
var skills: Skills
var magic: Magic
var current := Dungeon.ENTRY
var arrived_from := NONE
var has_seam: bool:
	get: return current == Dungeon.CACHE and plan.passages != null and not plan.passages.revealed
var returned := false
var completed := false
var inscriptions: Array[String] = []
var contract: Contract
var mold := Vector2.INF
var containers := PackedVector2Array()
var guardian_bonus := 0
var _destination := NONE
var _target: Loot
var auto_supplies := true
var auto_gear := false
var _skipped: Dictionary[Loot, bool] = {}
var _waves: Array = []
var _wave := 0
var _delay := 0.0
var _pending_corner := Vector2.INF
var _ambush_only := false


func _init(value: int, carried := Inventory.new(), learned := Skills.new(),
		generator := Dungeon.VERSION, region := "", assault: Arena = null,
		level := 0, force_fallback := false) -> void:
	skills = learned
	inventory = carried
	if level:
		shaft_story = ShaftStory.new(level)
		for i in ShaftPlan.FLOORS:
			var number := (level - 1) * ShaftPlan.FLOORS + i + 1
			floors.append(FloorState.new(value, i, generator, "", number, force_fallback))
		_enter(Dungeon.ENTRY, Dungeon.START, Fighter.new(Fighter.HERO))
		return
	if assault:
		# Der Ansturm nutzt nur den Bodenfundspeicher. Die Halle bestimmt Arena selbst.
		floors.append(FloorState.new(0, 0, generator))
		_start_arena(assault)
		return
	for i in (DEPTHS if region.is_empty() else 1):
		floors.append(FloorState.new(value, i, generator, region))
	_enter(Dungeon.ENTRY, Dungeon.START, Fighter.new(Fighter.HERO))


func _start_arena(assault: Arena) -> void:
	arena = assault
	ground().clear()
	_skipped.clear()
	_target = null
	_destination = NONE
	game = arena.encounter()
	magic = Magic.new(arena.seed_value + arena.wave)
	apply_gear()
	game.hero.hp = game.hero.max_hp
	skills.reset()


func next_wave(abandon := false) -> bool:
	if not arena or not arena.resting or finished() or (not abandon and not ground().is_empty()):
		return false
	skills.restore_mana(Arena.MANA)
	_start_arena(Arena.new(arena.seed_value, arena.wave + 1))
	return true


func _win_arena() -> void:
	if arena.resting or finished():
		return
	arena.resting = true
	game.stop_actions()
	var coins := mini(Inventory.MAX_GOLD - inventory.gold, mini(25, arena.wave + 4))
	inventory.gold += coins
	if arena.boss():
		_place(arena.reward(), game.warden_pos)
	victory.emit(coins, 0, "")


func _enter(index: int, spawn: Vector2, hero: Fighter, previous := NONE) -> void:
	if raid:
		raid.leave(self)
	if magic:
		magic.end_wave()
		skills.clear_mark()
	current = index
	_skipped.clear()
	arrived_from = previous if shaft_story or (plan.passages and current != Dungeon.ENTRY) else NONE
	hazard = null
	var room := plan.room(index)
	finale = null
	if index == _last_gate() and index not in visited and plan.reach_index() in visited:
		var approach := plan.room(plan.reach_index())
		if approach.reach.siege:
			finale = Finale.new(approach.reach, spawn)
			room = approach
	game = Encounter.new(room, hero)
	hunt = Hunt.new(game.room) if game.room.reach else null
	raid = Raid.new(game.room.reach) if hunt else null
	if hunt:
		game.container_hit.connect(_strike_road)
	containers.clear()
	mold = Vector2.INF
	if index == Dungeon.CACHE and seeking_mold():
		mold = _mold_position()
	channel = null
	if not shaft_story and depth == 2 and index == Dungeon.ENTRY and game.room.hall:
		# In allen großen Gießereien bleibt dieser Streifen ohne Öfen,
		# Brunnen oder Abgründe. Kein Guss auf einem versperrten Grundriss.
		if not game.room.obstacles().any(func(block): return Channel.AREA.intersects(block)):
			channel = Channel.new()
	magic = Magic.new(floors[depth].loot_seed(index))
	patrol = null
	if shaft_story:
		shaft_waves = null
		shaft_combat = null
		if index % 4 == 1 or (plan.guarded(index) and index != ShaftPlan.LAST):
			patrol = Patrol.new(floors[depth].loot_seed(index), index % 4 == 1)
	elif plan.version >= Dungeon.LARGE_ROOMS and index != Dungeon.CHAMBER:
		var passage := index in [Dungeon.HUB, Dungeon.ARCH, Dungeon.GALLERY, Dungeon.BEND]
		patrol = Patrol.new(floors[depth].loot_seed(index), passage)
	game.hero_pos = spawn
	_wave = 0
	_delay = 0.0
	_pending_corner = Vector2.INF
	_ambush_only = false
	_waves = []
	apply_gear()
	var cleared := index in visited or (not shaft_story and index == Dungeon.CHAMBER and completed)
	if shaft_story and not cleared and index % 4 == 3:
		floors[depth].stock(index)
	elif not shaft_story and index == Dungeon.SECRET and not cleared:
		ground()[Loot.make("tonic_large")] = Dungeon.SECRET_LOOT
	elif not cleared and not shaft_story and plan.expedition.is_empty() and index == Dungeon.HUB:
		# In Sichtweite der Tür, auch in gedrehten und älteren Grundrissen.
		ground()[Loot.make(Loot.CROSSROADS[depth])] = _drop_point(spawn)
	guardian_bonus = 0
	if finale:
		finale.begin(game)
		skills.reset()
	elif not cleared and plan.guarded(index):
		if index == Dungeon.EXIT and plan.expedition in Expedition.IDS:
			guardian_bonus = clampi(Inventory.MAX_GOLD - inventory.gold - ROOM_GOLD, 0, GUARDIAN_BONUS)
		if channel:
			game.powder = Encounter.Powder.new()
		_waves = _roster()
		if defending():
			# Die erste Wache bleibt erhalten. Der letzte Stoß greift die andere Flanke an.
			var escort := "lancer" if "hound" in _waves.back() else "hound"
			_waves.append([SKELETONS[floors[0].plan.seed_value % SKELETONS.size()], escort])
		var horde := not shaft_story and depth == 0 and index == Dungeon.ENTRY and plan.expedition.is_empty()
		var formation := HORDE.keys() if horde else []
		_setup_wave(formation)
		skills.reset()
		# Vor jedem neuen Kampf einmal erholen, auch mit frisch angelegter Rüstung.
		hero.hp = hero.max_hp
	else:
		game.warden.hp = 0
	if index not in visited:
		visited.append(index)
	if game.room.reach:
		if finale:
			patrol = null
		game.room.reach.discover(game.hero_pos)
		game.room.rebuild()
	entered.emit()


func _clear_magic() -> void:
	magic.end_wave()
	magic.active.clear()
	magic.hits.clear()


func _setup_wave(formation: Array = []) -> void:
	magic.next_group()
	if shaft_waves:
		var group: Dictionary = _waves[_wave]
		if _wave == 0:
			shaft_waves.mark(_wave, game.room, game.hero_pos)
		var points := shaft_waves.arrivals
		game.setup(group.kinds, points[0], [] if group.boss else points)
		if group.boss:
			# Die vereinzelte Wache nutzt exakt den geprüften Platz.
			game.warden_pos = points[0]
		shaft_combat.side_used = shaft_story.side_used(shaft_floor()) and (shaft_floor() != 14 or current == ShaftPlan.LAST)
		shaft_combat.setup(group.elites, group.boss)
		shaft_waves.arrivals.clear()
		if _wave > 0:
			game.alert_group()
		return
	var spawn := plan.enemy(current)
	var assault := defending() and _wave > 0
	if assault:
		# Der Streifen zwischen den Öfen bleibt in allen Hallenvarianten frei.
		# Der Mindestabstand zum Pilger gilt auch beim Wechsel der Angriffsseite.
		spawn = Vector2(0, -9 if _wave == 1 else 9)
	var sentries := _wave == 0 and _salt_hall()
	if sentries:
		# Der Gratspieß überblickt den Engpass links der festen mittleren Felsinsel.
		formation = [spawn, Vector2(-1.3, -4.5)]
	game.setup(_waves[_wave], spawn, formation, sentries)
	if assault:
		game.alert_group()
	if channel:
		channel.ready = game.enemies[0].kind == "vampire"
	if game.enemies[0].kind == "mage":
		game.warden.died.connect(_drop_book, CONNECT_ONE_SHOT)
	if plan.mill:
		return
	if not plan.expedition.is_empty():
		hazard = Hazard.new(plan.expedition)
		return
	if completed and plan.version >= 6 and depth == DEPTHS - 1 and current == Dungeon.EXIT and _wave == 0:
		# Ein eigener Wurf auf der letzten Ebene lässt Waffenfolge und Beute unverändert.
		var rng := RandomNumberGenerator.new()
		rng.seed = plan.seed_value * 37 + 641
		game.enemies[0].resonance = "step" if rng.randi() % 2 == 0 else "hollow"
	if not game.room.hall:
		return
	if game.horde:
		game.reserve = Menagerie.FIRST_RESERVE
		return
	match game.enemies[0].kind:
		"gnome", "vampire": game.reserve = Menagerie.DEEP_RESERVE
		"troll": game.reserve = 9  # Einer der zehn Begleiter wacht schon beim Kantor.


func _salt_hall() -> bool:
	return depth == 1 and current == Dungeon.ENTRY and game.room.hall != null


func _roster() -> Array:
	if shaft_story:
		shaft_waves = ShaftWaves.new(shaft_floor(), current, plan.seed_value if plan.version >= Dungeon.OPEN else 0)
		shaft_combat = ShaftCombat.new(shaft_floor(), game)
		return shaft_waves.groups
	if plan.mill:
		return [["lancer" if plan.mill.bank == Dungeon.Mill.WEST else "archer"]]
	if plan.expedition == Expedition.FEN:
		match current:
			Dungeon.ENTRY: return [["hound", "gnome"]]
			Dungeon.CACHE: return [["stalker"]]
			Dungeon.EXIT: return [["stag"]]
	if plan.expedition == Expedition.FROST:
		match current:
			Dungeon.ENTRY: return [["lancer"], ["cantor"]]
			Dungeon.CACHE: return [["skeleton_pike", "gnome"]]
			Dungeon.EXIT: return [["owl"]]
	if plan.expedition == Expedition.GROVE:
		match current:
			Dungeon.ENTRY: return [["archer", "stalker"]]
			Dungeon.CACHE: return [["hound", "vampire"]]
			Dungeon.EXIT: return [["moth"]]
	if current == Dungeon.CHAMBER:
		return [["boss"]]
	# Der Startseed bestimmt die Reihenfolge auch nach dem Laden und bei Seed-Überlauf.
	var first := floors[0].plan.seed_value % SKELETONS.size()
	if depth == 0:
		return [HORDE.values()] if current == Dungeon.ENTRY else [[SKELETONS[first]], ["mage"]]
	if depth == 1:
		if _salt_hall():
			return [["archer", "lancer"], ["mage"], ["gnome"]]
		if current == Dungeon.ENTRY:
			return [["archer"], ["lancer"], ["mage"], ["gnome"]]
		var first_guard := ["cantor", "gnome"] if game.room.hall else ["cantor"]
		return [first_guard, ["mage"], ["troll"]]
	if current == Dungeon.ENTRY:
		return [["stalker"], ["hound"], ["mage"], ["vampire"]]
	var leader: String = SKELETONS[(first + 2) % SKELETONS.size()]
	var second: Array = Squad.roster(floors[0].plan.seed_value, leader) if plan.version >= 7 else [leader, "vampire"]
	return [[SKELETONS[(first + 1) % SKELETONS.size()], "gnome"], second]


func _drop_book() -> void:
	var id: String = BOOKS[depth][current]
	if id not in skills.spells:
		_place(Loot.make("book_" + id), game.enemies[0].pos)


func fighting() -> bool:
	if hunt and game.room.reach.chain.busy():
		return true
	if raid and raid.slot >= 0:
		return true
	if arena:
		return not arena.resting
	return guarded() and (game.alert or game.attacking or _wave > 0 or _delay > 0.0)


func restore(index: int, known: Array[int], guarded_room: bool, hp: int, previous := NONE) -> void:
	floors[depth].visited = known.duplicate()
	if guarded_room:
		visited.erase(index)
	var spawn := Dungeon.START
	if index == Dungeon.SECRET or Dungeon.SECRET in known:
		plan.open_seam()
	if index not in [Dungeon.ENTRY, Dungeon.CHAMBER]:
		if previous == NONE:
			previous = Dungeon.ENTRY if index == Dungeon.HUB else Dungeon.HUB
			if plan.passages:
				var links := plan.neighbors(index)
				previous = links[0]
				for other in links:
					if other in known:
						previous = other
						break
			if plan.mill and index == Dungeon.CACHE:
				previous = Dungeon.EXIT
		spawn = plan.room(index).arrival(plan.cell(previous) - plan.cell(index))
	_enter(index, spawn, Fighter.new(Fighter.HERO), previous)
	game.hero.hp = hp


func room_items(index: int) -> Dictionary:
	return floors[depth].items[index]


func finished() -> bool:
	return returned or game.hero.hp == 0


func guarded() -> bool:
	return _delay > 0.0 or game.warden.hp > 0 or game.pending_groups()


func exits_open() -> bool:
	if finale:
		return false
	return hunt != null or not guarded() or (patrol != null and patrol.active)


func ground() -> Dictionary:
	return room_items(current)


func apply_gear() -> void:
	inventory.apply_to(game.hero)


func seeking_mold() -> bool:
	return contract != null and contract.id == Contract.RECOVER and not contract.done and depth == DEPTHS - 1


func guide() -> int:
	# Die Form und der Heimweg sind auch ohne die Torwache erreichbar.
	# Der Lichtkegel ändert keine Verbindungen oder Treppen.
	if not contract or contract.id != Contract.RECOVER or (not contract.done and depth < DEPTHS - 1):
		return forward()
	match current:
		Dungeon.ARCH: return Dungeon.CACHE if Dungeon.CACHE in connections() else Dungeon.BEND
		Dungeon.BEND: return Dungeon.GALLERY
		Dungeon.GALLERY, Dungeon.SECRET: return Dungeon.CACHE
		Dungeon.CACHE: return Dungeon.HUB if contract.done else MOLD
		Dungeon.EXIT: return Dungeon.HUB
		Dungeon.HUB: return Dungeon.ENTRY if contract.done else Dungeon.CACHE
		Dungeon.CHAMBER: return HOME if contract.done else Dungeon.EXIT
		Dungeon.ENTRY when contract.done: return UP if depth > 0 else HOME
	return forward()


func shaft_floor() -> int:
	return plan.shaft_floor


func forward() -> int:
	if shaft_story:
		if current == ShaftPlan.LAST:
			return HOME if depth == ShaftPlan.FLOORS - 1 else DOWN
		match current % 4:
			2: return current + 2
			3: return current - 1 if current == plan.shaft.bypass else current - 2
		return current + 1
	if plan.passages and current not in [Dungeon.ENTRY, Dungeon.EXIT, Dungeon.CHAMBER]:
		return plan.passages.forward(current)
	if plan.mill:
		match current:
			Dungeon.ENTRY: return HOME if plan.mill.released else Dungeon.HUB
			Dungeon.HUB: return Dungeon.EXIT if plan.mill.bank else MILL_DEVICE
			Dungeon.EXIT: return Dungeon.CACHE if plan.mill.released else MILL_DEVICE
			Dungeon.CACHE: return Dungeon.ENTRY
	match current:
		Dungeon.HUB:
			return Dungeon.EXIT
		Dungeon.EXIT:
			if not plan.expedition.is_empty():
				return HOME
			return DOWN if depth + 1 < DEPTHS else Dungeon.CHAMBER
		Dungeon.CHAMBER:
			return HOME
		_:
			return Dungeon.HUB


func connections() -> Array[int]:
	if arena or finale:
		return []
	if shaft_story:
		var links := plan.neighbors(current)
		for target in links.duplicate():
			if not shaft_story.allows(shaft_floor(), current, target):
				links.erase(target)
		if current == ShaftPlan.LAST and shaft_story.complete(shaft_floor()):
			links.append(forward())
		if current == 0 and depth > 0:
			links.append(UP)
		return links
	if current == Dungeon.CHAMBER:
		return [Dungeon.EXIT, HOME]
	var neighbors: Array[int] = []
	for next in plan.neighbors(current):
		if plan.mill:
			if next == Dungeon.CACHE and not plan.mill.released:
				continue
			if next == Dungeon.EXIT and not plan.mill.bank:
				continue
		neighbors.append(next)
	if current == Dungeon.EXIT and not plan.mill:
		neighbors.append(forward())
	elif current == Dungeon.ENTRY:
		neighbors.append(UP if depth > 0 else HOME)
	return neighbors


func threshold(index: int) -> Vector2:
	if shaft_story:
		if index >= HOME:
			return plan.stairs(current)
		return game.room.door_point(plan.cell(index) - plan.cell(current))
	if index == MOLD:
		return mold
	if index == SEAM:
		return game.room.arrival(plan.cell(Dungeon.SECRET) - plan.cell(Dungeon.CACHE))
	if index == MILL_DEVICE:
		return Dungeon.Mill.WEIR if current == Dungeon.HUB else Dungeon.Mill.WHEEL
	if current == Dungeon.CHAMBER and index == Dungeon.EXIT:
		return game.room.door_point(Vector2i.DOWN)
	if index in [HOME, UP, DOWN, Dungeon.CHAMBER]:
		return plan.stairs(current)
	return game.room.door_point(plan.cell(index) - plan.cell(current))


func move_to(goal: Vector2) -> bool:
	if finished() or not game.move_to(goal):
		return false
	_destination = NONE
	_target = null
	return true


func attack(index := -1) -> void:
	if game.warden.hp > 0 and not finished():
		_destination = NONE
		_target = null
		game.attack(index)


func parry() -> void:
	if not finished() and game.parry():
		_destination = NONE
		_target = null


func travel(index: int) -> bool:
	if index == SEAM:
		if guarded() or not has_seam:
			return false
	elif not exits_open() or index not in connections():
		return false
	if not move_to(threshold(index)):
		return false
	_destination = index
	return true


func inscription() -> String:
	if (guarded() and not hunt) or not has_inscription():
		return ""
	return INSCRIPTIONS[0] if current == Dungeon.ENTRY else INSCRIPTIONS[depth + 1]


func has_inscription() -> bool:
	if arena or shaft_story:
		return false
	return plan.version >= Dungeon.FINAL_ARENA and plan.expedition.is_empty() and (
		(depth == 0 and current == Dungeon.ENTRY) or current == Dungeon.HUB)


func inscription_point() -> Vector2:
	return Vector2(-5.8, 2.6) if current == Dungeon.ENTRY else Vector2(0.9, -6.5)


func _reading_spot() -> Vector2:
	# Die Figur bleibt hinter der Platte stehen und verdeckt die Kerben nicht.
	return inscription_point() + Vector2(-1, 0.65)


func read_inscription() -> bool:
	if inscription().is_empty() or not move_to(_reading_spot()):
		return false
	_destination = INSCRIPTION
	return true


func defending() -> bool:
	return contract != null and contract.id == Contract.DEFEND and depth == DEPTHS - 1 and current == Dungeon.EXIT


func _mold_position() -> Vector2:
	for i in 8:
		var point := Dungeon.CACHE_LOOT + Vector2(3, -3).rotated(i * PI / 4)
		if game.room.can_step(Dungeon.CACHE_LOOT, point):
			return point
	return Dungeon.CACHE_LOOT


func recover() -> bool:
	if not mold.is_finite() or guarded() or not move_to(mold):
		return false
	_destination = MOLD
	return true


func use_mill() -> bool:
	if not plan.mill or guarded() or forward() != MILL_DEVICE or not move_to(threshold(MILL_DEVICE)):
		return false
	_destination = MILL_DEVICE
	return true


func choose_bank(side: String) -> bool:
	if finished() or current != Dungeon.HUB or not game.hero_pos.is_equal_approx(Dungeon.Mill.WEIR):
		return false
	if not plan.set_bank(side):
		return false
	mill_changed.emit()
	return true


func pull_lever() -> bool:
	if not channel or not channel.ready or not guarded() or not move_to(Channel.LEVER):
		return false
	_destination = LEVER
	return true


func shaft_controls() -> Array[Dictionary]:
	if not shaft_story or guarded() or finished():
		return []
	return shaft_story.controls(shaft_floor(), current)


func shortcut() -> int:
	if not shaft_story or guarded():
		return NONE
	var index := shaft_story.shortcut(shaft_floor(), current)
	return index if index in visited else NONE


func use_device(slot := -1) -> bool:
	var controls := shaft_controls()
	if slot < 0:
		var best := INF
		for i in controls.size():
			var distance := game.hero_pos.distance_squared_to(controls[i].point)
			if controls[i].active and distance < best:
				best = distance
				slot = i
	if slot < 0 or slot >= controls.size() or not controls[slot].active or not move_to(controls[slot].point):
		return false
	_destination = SHAFT_CONTROL + slot
	return true


func use_shortcut() -> bool:
	if shortcut() == NONE or not move_to(Vector2.ZERO):
		return false
	_destination = SHORTCUT
	return true


func investigate(point: Vector2) -> bool:
	var story := plan.story
	if current != Dungeon.CACHE or not story or story.solved():
		return false
	var index := story.controls().find(point)
	if index < 0 or not move_to(story.approach(point)):
		return false
	_destination = TOMB_CONTROL + index
	return true


func collect(item: Loot) -> void:
	if ground().has(item) and move_to(ground()[item]):
		_target = item


func break_container(slot: int, point: Vector2) -> Dictionary:
	if arena:
		return {}
	var state := floors[depth]
	if finished() or slot < 0 or slot >= state.container_slots(current):
		return {}
	var mask: int = state.broken.get(current, 0)
	if mask & (1 << slot) or not point.is_finite() or not game.room.walkable(point):
		return {}
	var result := ContainerLoot.roll(state.loot_seed(current), slot, inventory)
	state.broken[current] = mask | (1 << slot)
	inventory.gold += result.gold
	if result.tonic:
		_place(Loot.make("tonic"), point)
	return result


func can_drop() -> bool:
	return not shaft_story or floors[depth].shaft_drops() < FloorState.MAX_GROUND


func drop(item: Loot) -> void:
	# Das Inventar übergibt den bereits entnommenen Gegenstand.
	_place(item, game.hero_pos)
	_skipped[item] = true


func _place(item: Loot, origin: Vector2) -> void:
	ground()[item] = _drop_point(origin)
	ground_changed.emit()


func _drop_point(origin: Vector2) -> Vector2:
	var occupied := ground().values()
	occupied.append_array(Array(containers))
	occupied.append(game.hero_pos)
	if _has_space(origin, occupied):
		return origin
	# In Ringen nach außen suchen, auch wenn am Rand mehrere Richtungen ausfallen.
	var alternative := Vector2.INF
	for radius in range(1, ceili(game.room.bounds.size.length() / DROP_SPACING)):
		for offset in range(1 - radius, radius + 1):
			for axis: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
				var step := axis * radius + axis.orthogonal() * offset
				var point := origin + step * DROP_SPACING
				if not _has_space(point, occupied):
					continue
				if game.room.path(origin, point).is_empty():
					continue
				if game.room.clear(origin, point):
					return point
				if not alternative.is_finite():
					alternative = point
	# Ist die Sichtfläche voll, darf der Weg auch um eine Ecke führen.
	return alternative if alternative.is_finite() else origin


func _has_space(point: Vector2, occupied: Array) -> bool:
	if has_inscription() and point.distance_to(inscription_point()) < DROP_SPACING:
		return false
	if mold.is_finite() and point.distance_to(mold) < 1.5:
		return false
	if channel and channel.reserved(point):
		return false
	if has_seam and threshold(SEAM).distance_to(point) < 1:
		return false
	if current == Dungeon.CACHE and plan.story and plan.story.reserved(point):
		return false
	return game.room.walkable(point) and occupied.all(func(p: Vector2): return p.distance_to(point) >= 1.0)


func _discover_corner(wait_for_wave := false) -> void:
	if hunt:
		return
	if shaft_story and (guarded() or wait_for_wave or current == ShaftPlan.LAST):
		return
	if arena:
		return
	var found := floors[depth].corners
	var known: int = found.get(current, 0)
	if known == FloorState.ALL_CORNERS:
		return
	var origin := _pending_corner if _pending_corner.is_finite() else game.hero_pos
	var corner := game.room.corner_at(origin)
	if not corner or known & corner:
		return
	if not _pending_corner.is_finite():
		var stairs := plan.stairs(current)
		if not game.room.walkable(origin) or (stairs.is_finite() and origin.distance_to(stairs) <= 2.0):
			return
	# Die nächste Welle ersetzt die Figuren. Ein beim Warten entdecktes
	# Versteck öffnet sich erst mit ihr, damit seine Gegner erhalten bleiben.
	if wait_for_wave or _delay > 0.0:
		_pending_corner = origin
		return
	_pending_corner = Vector2.INF
	var standalone := not guarded()
	if not game.ambush(_lurkers(), origin, standalone):
		return
	if patrol:
		patrol.rest()
	found[current] = known | corner
	if _destination != NONE or _target:
		_destination = NONE
		_target = null
		game.route.clear()
	if standalone:
		_start_extra_fight()
		skills.reset()
		game.hero.hp = game.hero.max_hp
	ambush_started.emit(standalone)


func _start_extra_fight() -> void:
	_ambush_only = true
	guardian_bonus = 0
	magic.next_group()


func _patrol_site(point: Vector2) -> bool:
	if game.room.hall.floor_height(point) > 0.0:
		return false
	if hunt:
		var road := game.room.reach
		if road.nest and road.nest.at.distance_to(point) < 2.0:
			return false
		for vault in road.secrets:
			if minf(vault.chest.distance_to(point), vault.grip.distance_to(point)) < 1.5:
				return false
	for door in game.room.doors:
		if game.room.door_point(door).distance_to(point) < 2.0:
			return false
	if plan.mill and current in [Dungeon.HUB, Dungeon.EXIT] and threshold(MILL_DEVICE).distance_to(point) < 2.0:
		return false
	return _has_space(point, ground().values() + Array(containers))


func _advance_patrol(delta: float) -> void:
	if not patrol or guarded():
		return
	if hunt:
		var road := game.room.reach
		if not hunt.active.is_empty() or raid.slot >= 0 or road.chain.busy() or (road.nest and road.nest.awake):
			return
	# Die Erkundung eines Verstecks und gezielte Interaktionen haben Vorrang.
	var corner := 0 if hunt or game.route.is_empty() else game.room.corner_at(game.route[-1])
	var known: int = floors[depth].corners.get(current, 0)
	var exploring := corner != 0 and (known & corner) == 0
	if (exploring or _target or game.container.is_finite() or _destination == INSCRIPTION or _destination >= MILL_DEVICE
			or (current == Dungeon.CACHE and plan.story and not plan.story.solved())):
		patrol.defer_arrival()
		return
	var points := patrol.advance(delta, game, _patrol_site)
	if points.is_empty():
		return
	_start_extra_fight()
	var roster := hunt.locals if hunt else _ambushers()
	var kinds := []
	for i in points.size():
		kinds.append(roster[i % roster.size()])
	game.start_patrol(kinds, points)
	ambush_started.emit(true)


func _lurkers() -> Array:
	match plan.expedition:
		Expedition.FEN: return ["bog_toad", "deep_kraken"]
		Expedition.FROST: return ["frost_serpent", "shard_witch"]
		Expedition.GROVE: return ["dark_wolf", "root_elder"]
		Dungeon.Mill.ID: return ["bridge_troll", "giant_rat"]
	if current == Dungeon.CACHE:
		return ["coin_eater", "giant_rat"]
	match depth:
		1: return ["salt_scorpion", "ore_beetle"]
		2: return ["black_knight", "wick_mother"]
	return ["thorn_widow", "dark_wolf"]


func _ambushers() -> Array:
	match plan.expedition:
		Expedition.FEN: return ["hound", "gnome"]
		Expedition.FROST: return ["gnome", "skeleton_pike"]
		Expedition.GROVE: return ["hound", "hound"]
		Dungeon.Mill.ID: return ["gnome", "gnome"]
	match depth:
		1: return ["gnome", "skeleton_pike"]
		2: return ["hound", "skeleton_sword"]
	return ["skeleton_sword", "skeleton_pike"]


func advance(delta: float) -> void:
	if finished():
		magic.end_wave()
		return
	if finale:
		finale.advance(self, delta)
	elif game.room.reach:
		var road := game.room.reach
		hunt.advance(self, delta)
		raid.advance(self, delta)
		if game.hero.hp == 0:
			ended.emit()
			return
		var open := road.opened
		if road.discover(game.hero_pos):
			if open != road.opened:
				game.room.rebuild()
			explored.emit()
	if shaft_story:
		shaft_story.advance(delta)
	var origin := game.hero_pos
	if _delay > 0.0:
		game.advance(delta)
		if game.powder:
			game.powder.advance(delta, game)
			if game.hero.hp == 0:
				ended.emit()
				return
		_gather(origin)
		magic.advance(delta, game)
		if game.route.is_empty():
			_arrive()
		_delay = move_toward(_delay, 0.0, delta)
		if _delay == 0.0:
			if shaft_waves and not shaft_waves.clear_for(game.hero_pos):
				_warn_shaft()
				return
			_wave += 1
			_setup_wave()
			if defending() and contract.risk:
				game.hero.hp += floori((game.hero.max_hp - game.hero.hp) * 0.5)
			else:
				game.hero.hp = game.hero.max_hp
			skills.reset()
			reinforcements.emit()
		_discover_corner()
		return
	skills.advance(delta)
	var fighting := finale != null or guarded() or _ambush_only or (arena != null and not arena.resting)
	var before := game.hero.hp
	var deadline := channel.remaining if channel and channel.warning else game.enemies[0].aftershock
	if game.toll and game.toll.remaining > 0.0:
		deadline = game.toll.remaining
	if deadline > 0.0 and delta > deadline:
		# Für Guss, Nachschlag und Nachhall zählt die Position am Ende der Warnung.
		var rest := delta - deadline
		_combat_step(deadline)
		if not finished() and guarded() and not is_zero_approx(rest):
			_resume_combat(rest)
	else:
		_combat_step(delta)
	# Treffer durch Hüter und Falle zählen auch nach einer späteren Heilung.
	if game.hero.hp < before:
		guardian_bonus = 0
	if game.hero.hp == 0:
		magic.end_wave()
		ended.emit()
		return
	if fighting and not guarded():
		if finale:
			_finish_wave()
			return
		# Die Szene verarbeitet zuerst noch die Treffer der bisherigen Gruppe.
		_discover_corner(true)
		_finish_wave()
		_gather(origin)
		return
	_gather(origin)
	_discover_corner()
	_advance_patrol(delta)
	if _destination == LEVER and game.hero_pos.distance_to(Channel.LEVER) <= Channel.REACH:
		_destination = NONE
		game.route.clear()
		game.alert = true
		channel.pull()
	elif game.route.is_empty():
		_arrive()


func _strike_road(point: Vector2) -> void:
	var road := game.room.reach
	if not game.room.clear(game.hero_pos, point):
		return
	if not finale:
		for vault in road.secrets:
			if vault.strike(self, point):
				return
	var id := road.Chain.HANDLES.find(point)
	if id >= 0:
		road.chain.trigger(id)
		return
	var nest := road.nest
	if not finale and nest and point == nest.at:
		nest.hit(maxi(24, game.hero.damage))


func _combat_step(delta: float) -> void:
	var was_pending := game.extra_attack
	var wave := game.wrath
	var before := wave.elapsed
	game.advance(delta)
	if shaft_combat and game.hero.hp > 0:
		# Der gerade gelandete Treffer setzt die Folge erst am Ende dieses Takts in Gang.
		shaft_combat.advance(0.0 if game.extra_attack and not was_pending else delta)
	if game.powder:
		game.powder.advance(delta, game)
	if game.hero.hp > 0:
		magic.advance(delta, game)
	if hunt and game.hero.hp > 0:
		game.room.reach.chain.advance(self, delta)
	if hunt and not finale and game.room.reach.nest and game.hero.hp > 0:
		var nest := game.room.reach.nest
		if before < wave.DURATION and wave.origin.distance_to(nest.at) <= wave.radius * wave.elapsed / wave.DURATION:
			nest.hit(wave.power)
		nest.advance(self, delta)
	if hazard and hazard.advance(delta, game, warded):
		eruption.emit(hazard)
	if channel:
		if game.hero.hp > 0 and guarded():
			channel.advance(delta, game)
		if game.hero.hp == 0:
			channel.quench()


func _resume_combat(rest: float) -> void:
	# Die Szene verarbeitet Treffer beider Teilschritte erst am Frame-Ende.
	var strikes := game.hits.duplicate()
	var spells := magic.hits.duplicate()
	var bell := game.wrath.hits.duplicate()
	_combat_step(rest)
	_keep_hits(game.hits, strikes)
	_keep_hits(magic.hits, spells)
	_keep_hits(game.wrath.hits, bell)


func _keep_hits(hits: Array[int], earlier: Array[int]) -> void:
	for index in hits:
		if index not in earlier:
			earlier.append(index)
	hits.assign(earlier)


func cast_spell(id: String, point := Vector2.INF) -> String:
	if finished():
		return "Diese Reise ist beendet."
	var failure := magic.cast(id, game, skills, point)
	if id == "anchor" and not failure and magic.anchor_remaining() == 0.0:
		_destination = NONE
		_target = null
	return failure


func prepare_portal() -> void:
	# Ein noch anstehender Klick auf einen Ausgang darf nach Rückkehr nicht auslösen.
	_destination = NONE
	_target = null
	if patrol and not patrol.active:
		patrol.rest()
	game.stop_actions()
	_clear_magic()


func cast(second := false) -> String:
	var was_guarded := guarded()
	var failure := skills.use(game, second)
	if failure.is_empty() and was_guarded and not guarded():
		_finish_wave()
	return failure


func _warn_shaft() -> void:
	shaft_waves.mark(_wave + 1, game.room, game.hero_pos)
	_delay = ShaftWaves.WARNING


func _finish_wave() -> void:
	skills.clear_mark()
	magic.end_wave()
	if finale:
		# Auch ein tödlicher Klassenangriff öffnet nur das Tor zur eigentlichen Wache.
		game.room.reach.siege = false
		visited.erase(current)
		_enter(current, finale.entry, game.hero, arrived_from)
		return
	if arena:
		_win_arena()
		return
	hazard = null
	if patrol:
		patrol.rest()
	if _ambush_only:
		_ambush_only = false
		if hunt:
			hunt.finish(self)
		ambush_cleared.emit()
		return
	if channel:
		channel.quench()
		if _destination == LEVER:
			_destination = NONE
			game.route.clear()
	if _wave + 1 < _waves.size():
		if shaft_waves:
			_warn_shaft()
		else:
			_delay = 1.0
		return
	game.powder = null
	skills.restore_mana(Spells.ROOM_MANA)
	if shaft_story:
		shaft_combat = null
		shaft_waves = null
		var saga := floors[depth].saga()
		if current == Dungeon.ENTRY and saga:
			_place(Loot.make(saga), game.hero_pos)
		var reward := mini(ROOM_GOLD, Inventory.MAX_GOLD - inventory.gold)
		inventory.gold += reward
		victory.emit(reward, 0, "")
		return
	if current == Dungeon.CHAMBER:
		completed = true
		var reward := mini(32, Inventory.MAX_GOLD - inventory.gold)
		inventory.gold += reward
		victory.emit(reward, 0, "")
		return
	if defending():
		contract.done = true
	var item := _reward()
	if item != null:
		_place(item, Dungeon.CACHE_LOOT if current == Dungeon.CACHE else game.warden_pos)
	var coins := mini(ROOM_GOLD + 4 * depth + guardian_bonus, Inventory.MAX_GOLD - inventory.gold)
	inventory.gold += coins
	var xp := mini(Skills.XP_STEP, Skills.MAX_XP - skills.xp)
	var explanation := skills.gain(xp)
	victory.emit(coins, xp, explanation)


func _reward() -> Loot:
	if plan.mill:
		return null
	if current == Dungeon.EXIT:
		match plan.expedition:
			Expedition.FEN: return Loot.make("fork", "sharp", 4)
			Expedition.FROST: return Loot.make("shroud", "lined", 12)
			Expedition.GROVE: return Loot.make("halberd", "sharp", 4)
	return floors[depth].reward(current)


func _take(item: Loot) -> bool:
	if not ground().has(item):
		return false
	if item.slot == Loot.BOOK:
		if not skills.learn(item.spell):
			return false
	elif not inventory.pickup(item):
		return false
	ground().erase(item)
	_skipped.erase(item)
	return true


func _gather(origin: Vector2) -> void:
	var end := game.hero_pos
	if origin.is_equal_approx(end) or ground().is_empty():
		return
	# Bei mehreren Wegpunkten darf die Abkürzung nicht durch eine Wand führen.
	var straight := game.room.clear(origin, end)
	var found: Array[Loot] = []
	var full := false
	for item: Loot in ground().keys():
		var point: Vector2 = ground()[item]
		if item in _skipped:
			if end.distance_to(point) > PICKUP_RADIUS:
				_skipped.erase(item)
			continue
		var gear := item.slot in [Loot.WEAPON, Loot.ARMOR] and auto_gear
		var supplies := item.slot in [Loot.CONSUMABLE, Loot.BOOK] and auto_supplies
		if item == _target or not (gear or supplies):
			continue
		# Auch bei großen Zeitschritten den Weg zwischen beiden Punkten prüfen.
		var near := Geometry2D.get_closest_point_to_segment(point, origin, end) if straight else end
		if near.distance_to(point) > PICKUP_RADIUS or not game.room.clear(near, point):
			continue
		if _take(item):
			found.append(item)
		elif item.slot != Loot.BOOK:
			_skipped[item] = true
			full = true
	if not found.is_empty():
		ground_changed.emit()
		gathered.emit(found)
	if full:
		bag_full.emit()


func _last_gate() -> int:
	return ShaftPlan.LAST if shaft_story else Dungeon.EXIT


func _arrive() -> void:
	if _target != null:
		var item := _target
		_target = null
		if _take(item):
			ground_changed.emit()
			if item.slot == Loot.BOOK:
				learned.emit(item.spell)
			else:
				picked_up.emit(item)
		elif item.slot != Loot.BOOK and ground().has(item):
			_skipped[item] = true
			bag_full.emit()
	elif _destination == INSCRIPTION:
		_destination = NONE
		var id := inscription()
		if not id.is_empty() and game.hero_pos.is_equal_approx(_reading_spot()):
			if id not in inscriptions:
				inscriptions.append(id)
			inscription_read.emit(id)
	elif _destination == MOLD:
		_destination = NONE
		if mold.is_finite() and game.hero_pos.is_equal_approx(mold):
			contract.done = true
			mold = Vector2.INF
			recovered.emit()
	elif _destination == MILL_DEVICE:
		_destination = NONE
		if not game.hero_pos.is_equal_approx(threshold(MILL_DEVICE)):
			return
		if current == Dungeon.HUB:
			weir_requested.emit()
		elif current == Dungeon.EXIT and not plan.mill.released:
			plan.mill.released = true
			_place(Loot.roll(floors[depth].loot_seed(current), Loot.WEAPON), Dungeon.Mill.REWARD)
			mill_changed.emit()
	elif _destination >= SHAFT_CONTROL:
		var slot := _destination - SHAFT_CONTROL
		_destination = NONE
		var controls := shaft_controls()
		if slot < controls.size() and game.hero_pos.is_equal_approx(controls[slot].point):
			shaft_changed.emit(shaft_story.use(shaft_floor(), current, slot))
	elif _destination == SHORTCUT:
		_destination = NONE
		var next := shortcut()
		if next != NONE and game.hero_pos.is_equal_approx(Vector2.ZERO):
			_enter(next, Vector2.ZERO, game.hero)
	elif _destination >= TOMB_CONTROL:
		var control := plan.story.controls()[_destination - TOMB_CONTROL]
		_destination = NONE
		if plan.story.use(control):
			story_changed.emit()
	elif _destination == HOME:
		returned = true
		ended.emit()
	elif _destination in [UP, DOWN]:
		var descending := _destination == DOWN
		_destination = NONE
		depth += 1 if descending else -1
		var exit := ShaftPlan.LAST if shaft_story else Dungeon.EXIT
		var room := Dungeon.ENTRY if descending else exit
		_enter(room, Dungeon.START if descending else plan.stairs(room), game.hero)
	elif _destination != NONE:
		var index := _destination
		_destination = NONE
		if index == SEAM:
			plan.open_seam()
			index = Dungeon.SECRET
		if not shaft_story and index == Dungeon.CHAMBER:
			_enter(index, Dungeon.START, game.hero)
		elif not shaft_story and current == Dungeon.CHAMBER:
			_enter(index, plan.stairs(index), game.hero)
		else:
			if index == _last_gate() and index not in visited and plan.reach_index() in visited:
				plan.room(plan.reach_index()).reach.siege = true
			var direction := plan.cell(current) - plan.cell(index)
			_enter(index, plan.room(index).arrival(direction), game.hero, current)
