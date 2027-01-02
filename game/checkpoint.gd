extends RefCounted

const Calling = preload("res://game/calling.gd")
const ContainerLoot = preload("res://game/container_loot.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const FloorState = preload("res://game/floor_state.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Skills = preload("res://game/skills.gd")
const Spells = preload("res://game/spells.gd")
const VERSION := 28
# Bis Version 25 gab es sechs Heilmittel. Bei der Übernahme bleibt jede Portion
# mindestens so wirksam und passt an ihre bisherige Position im Rucksack.
const OLD_REMEDIES := {
	"salve": "tonic", "elixir": "tonic_large", "nectar": "tonic_large",
	"balm": "tonic_large", "resin": "tonic_large",
}
const ShaftPlan = Dungeon.ShaftPlan
const MAX_GROUND := FloorState.MAX_GROUND
# Pro Halle bis zu acht Behälter und im Stollen sechs zusätzliche Wandfässer.
const EXTRA_TONICS := Dungeon.ROOM_COUNT * (8 + ContainerLoot.WALL_SLOTS)
const ROOMS := ["entry", "junction", "shaft", "tomb", "chamber", "arch", "secret", "gallery", "bend"]


static func encode(trip: Journey) -> Dictionary:
	var bag := trip.inventory
	var items := []
	for slot in bag.equipped:
		var item := bag.equipped[slot]
		items.append(_item(item, slot, Vector2.ZERO, bag.quick_key(item)))
	for item in bag.bag:
		items.append(_item(item, "bag", Vector2(bag.bag[item]), bag.quick_key(item)))
	var result := {
		"version": VERSION, "hero": bag.calling, "quest": "find_bell", "completed": trip.completed,
		"returned": trip.returned, "spoke": trip.spoke, "seed": trip.seed_value,
		"broken_barrels": trip.broken_barrels, "village_seed": trip.village_seed,
		"freed": trip.freed.duplicate(),
		"keepsakes": trip.keepsakes.duplicate(),
		"inscriptions": trip.inscriptions.duplicate(),
		"xp": trip.skills.xp, "active": trip.skills.active, "gold": bag.gold,
		"secondary": trip.skills.secondary, "specialization": trip.skills.specialization,
		"mana": trip.skills.mana, "spells": trip.skills.spells.duplicate(),
		"quick_bar": bag.actions.duplicate(), "frost_form": trip.skills.frost_form,
		"items": items, "level": null,
	}
	if trip.pending:
		result.pending = trip.pending
	if trip.preparations:
		result.preparations = trip.preparations
	if trip.shaft_cleared:
		result.shaft_cleared = trip.shaft_cleared
	var run := trip.run
	if run and run.shaft_story:
		result.shaft = _encode_shaft(run, trip.visiting)
		return result
	if run and run.arena:
		var drops := []
		for item in run.ground():
			drops.append(_item(item, "arena", run.ground()[item]))
		result.arena = {"wave": run.arena.wave, "resting": run.arena.resting,
			"hp": run.game.hero.hp, "ground": drops}
		return result
	if run:
		var floors := []
		for state in run.floors:
			floors.append(_encode_floor(state))
		result.level = {
			"generator": run.plan.version, "room": ROOMS[run.current], "depth": run.depth,
			"guarded": run.guarded(), "hp": run.game.hero.hp, "floors": floors,
		}
		var story := run.floors[0].plan.story
		if run.arrived_from != Descent.NONE:
			result.level.via = ROOMS[run.arrived_from]
		if run.contract:
			result.level.contract = {"id": run.contract.id, "risk": run.contract.risk, "done": run.contract.done}
		if story:
			result.level.tomb = {"id": story.id, "progress": story.progress, "solved": story.solved()}
		if run.game.room.reach and not run.finale:
			result.level.position = [run.game.hero_pos.x, run.game.hero_pos.y]
		if trip.visiting:
			var point := run.game.hero_pos
			result.level.portal = {"x": point.x, "y": point.y}
		if not run.plan.expedition.is_empty():
			result.level.expedition = run.plan.expedition
		if run.plan.mill:
			result.level.mill = {"bank": run.plan.mill.bank, "released": run.plan.mill.released}
	return result


static func _encode_floor(state: FloorState) -> Dictionary:
	var visited := []
	var corners := {}
	var broken := {}
	for index in state.visited:
		visited.append(ROOMS[index])
		if state.broken.has(index):
			broken[ROOMS[index]] = state.broken[index]
		if state.corners.has(index):
			corners[ROOMS[index]] = state.corners[index]
	var ground := []
	for index in ROOMS.size():
		var items := state.items[index]
		for item in items:
			ground.append(_item(item, ROOMS[index], items[item]))
	var data := {"visited": visited, "corners": corners, "broken": broken, "ground": ground}
	_save_reach(state, data)
	return data


static func _save_reach(state: FloorState, data: Dictionary) -> void:
	var index := state.plan.reach_index()
	if index in state.visited:
		data.reach = state.plan.room(index).reach.save()


static func _load_reach(state: FloorState, data: Dictionary) -> bool:
	var index := state.plan.reach_index()
	if index not in state.visited:
		return not data.has("reach")
	var room := state.plan.room(index)
	if not room.reach.restore(data.get("reach")):
		return false
	room.rebuild()
	return room.reach.fallen.is_empty() or Descent.Hunt.new(room).valid_losses()


static func _valid_siege(state: FloorState, at_gate: bool) -> bool:
	var index := state.plan.reach_index()
	return index not in state.visited or not state.plan.room(index).reach.siege or at_gate


static func _item(item: Loot, place: String, point: Vector2, quick := -1) -> Dictionary:
	var row := {"id": item.id, "affix": item.affix, "bonus": item.bonus,
		"place": place, "x": point.x, "y": point.y}
	# Die Taste gehört zum einzelnen Fund, auch bei zwei identischen Waffen.
	if quick >= 0 and item.slot != Loot.CONSUMABLE:
		row.quick = quick
	if item.grip != "base":
		row.grip = item.grip
	return row


static func decode(source: Variant) -> Journey:
	if not source is Dictionary or not _int_in(source.get("version"), 1, VERSION):
		return null
	var data: Dictionary = source.duplicate()
	if data.version == 1:
		data.active = "smash"
		data.spoke = false
	if data.version < 4:
		data.completed = false
	if data.version < 9:
		data.mana = Skills.MAX_MANA
	if not _int_in(data.get("mana"), 0, Skills.MAX_MANA):
		return null
	if not data.get("hero") is String or not data.get("quest") is String:
		return null
	if data.version < 5 and data.hero != Calling.PILGRIM:
		return null
	if data.quest != "find_bell" or not data.has("level"):
		return null
	if not data.get("returned") is bool or not data.get("spoke") is bool or not data.get("completed") is bool:
		return null
	if not _int_in(data.get("seed"), 0, Dungeon.MAX_SEED) or not _int_in(data.get("gold"), 0, Inventory.MAX_GOLD):
		return null
	if not _int_in(data.get("xp"), 0, Skills.MAX_XP) or not data.get("active") is String:
		return null
	var trip := Journey.new(int(data.seed))
	if not trip.choose_calling(data.hero) or not Skills.valid_selection(int(data.xp), data.active, data.hero):
		return null
	if data.version >= 22:
		if not _int_in(data.get("village_seed"), 0, Dungeon.MAX_SEED):
			return null
		trip.village_seed = int(data.village_seed)
		if not _int_in(data.get("broken_barrels"), 0, (1 << ContainerLoot.VILLAGE_SLOTS) - 1):
			return null
		trip.broken_barrels = int(data.broken_barrels)
	trip.completed = data.completed
	trip.returned = data.returned
	if data.has("pending"):
		if data.version < 20 or not trip.completed or not trip.returned or not data.pending is String:
			return null
		if not Descent.Contract.valid(data.pending, false):
			return null
		trip.pending = data.pending
	if data.version >= 7:
		if not data.get("freed") is Array or data.freed.size() > Dungeon.Expedition.IDS.size():
			return null
		for region in data.freed:
			if not trip.returned or not region is String:
				return null
			if region not in Dungeon.Expedition.IDS or region in trip.freed:
				return null
			if region == Dungeon.Expedition.GROVE and (data.version < 8 or not trip.grove_open()):
				return null
			trip.freed.append(region)
	if data.version >= 13:
		var prizes: Variant = data.get("keepsakes")
		if not prizes is Array or prizes.size() > Dungeon.TombStory.IDS.size():
			return null
		for id in prizes:
			if not trip.returned or not id is String or id not in Dungeon.TombStory.IDS or id in trip.keepsakes:
				return null
			trip.keepsakes.append(id)
	trip.spoke = data.spoke
	trip.inventory.gold = int(data.gold)
	trip.skills.xp = int(data.xp)
	trip.skills.active = data.active
	if data.version >= 16:
		if not data.get("secondary") is String or not trip.skills.valid_secondary(data.secondary):
			return null
		if not data.get("specialization") is String or not trip.skills.permits_specialization(data.specialization):
			return null
		trip.skills.secondary = data.secondary
		trip.skills.specialization = data.specialization
	else:
		trip.skills.secondary = trip.skills.default_secondary()
	trip.skills.mana = int(data.mana)
	if data.version >= 10:
		if not data.get("spells") is Array or data.spells.size() > Spells.NAMES.size():
			return null
		if data.spells.slice(0, 2) != Spells.INITIAL:
			return null
		for id in data.spells.slice(2):
			if not id is String:
				return null
			if id in Spells.LESSONS:
				if data.version < 11 or not trip.study(id):
					return null
			elif not trip.skills.learn(id):
				return null
	if data.version >= 24:
		if not _restore_actions(trip, data.get("quick_bar"), int(data.version)):
			return null
	else:
		trip.inventory.actions = [Inventory.BASE, "", "", "", "tonic", "mana", "", "", "", ""]
		if data.version >= 11:
			if not _restore_legacy_bar(trip, data.get("spell_bar")):
				return null
		else:
			for id in trip.skills.spells.slice(2):
				trip.inventory.place_spell(id)
	if data.version >= 12:
		if not data.get("frost_form") is String or not trip.skills.permits_frost(data.frost_form):
			return null
		trip.skills.frost_form = data.frost_form
	var grips: bool = data.version >= 14 and trip.returned
	if not _unpack(trip.inventory, data.get("items"), int(data.version), grips):
		return null
	if data.version < 24:
		# Für das bisher feste Tor keinen Gegenstand oder Zauber verdrängen.
		for key: int in [4, 3, 2, 7, 8, 9, 0]:
			if trip.inventory.empty_key(key):
				trip.inventory.bind_action(key, "portal")
				break
	if data.has("preparations"):
		if data.version < 25 or not trip.completed or not trip.returned or not _int_in(data.preparations, 1, 3):
			return null
		trip.preparations = int(data.preparations)
	if data.has("shaft_cleared"):
		if data.version < 25 or not trip.completed or not trip.returned:
			return null
		if not _int_in(data.shaft_cleared, 1, Descent.ShaftBook.TITLES.size()):
			return null
		trip.shaft_cleared = int(data.shaft_cleared)
	if data.has("shaft"):
		if data.version < 25 or data.level != null or data.has("arena") or not _restore_shaft(trip, data.shaft, int(data.version)):
			return null
	if data.has("arena"):
		if data.version < 23 or data.level != null or not _restore_arena(trip, data.arena, int(data.version), grips):
			return null
	if data.level != null and not _restore_level(trip, data.level, int(data.version), grips):
		return null
	if data.version >= 19 and not _restore_inscriptions(trip, data.get("inscriptions")):
		return null
	return trip


static func _encode_shaft(run: Descent, visiting: bool) -> Dictionary:
	var floors := []
	for state in run.floors:
		var visits := []
		var corners := {}
		var ground := []
		for index in state.visited:
			var id: String = ShaftPlan.IDS[index]
			visits.append(id)
			if state.corners.has(index):
				corners[id] = state.corners[index]
			for item in state.items[index]:
				ground.append(_item(item, id, state.items[index][item]))
		floors.append({"visited": visits, "corners": corners, "ground": ground})
		_save_reach(state, floors.back())
	var point := run.finale.entry if run.finale else run.game.hero_pos
	return {"generator": run.plan.version, "level": run.shaft_story.level, "depth": run.depth, "room": ShaftPlan.IDS[run.current],
		"guarded": run.guarded(), "visiting": visiting, "x": point.x, "y": point.y,
		"hp": run.game.hero.hp, "floors": floors, "work": run.shaft_story.save(), "fallback": run.plan.fallback}


static func _restore_shaft(trip: Journey, saved: Variant, version: int) -> bool:
	if not saved is Dictionary or not _int_in(saved.get("level"), 1, Descent.ShaftBook.TITLES.size()):
		return false
	if saved.level != trip.shaft_cleared + 1 or not _int_in(saved.get("depth"), 0, ShaftPlan.FLOORS - 1):
		return false
	if not saved.get("floors") is Array or saved.floors.size() != ShaftPlan.FLOORS:
		return false
	if not saved.get("room") is String or saved.room not in ShaftPlan.IDS:
		return false
	if not saved.get("guarded") is bool or not saved.get("visiting") is bool or not saved.get("fallback") is bool:
		return false
	if not _number(saved.get("x")) or not _number(saved.get("y")) or not _int_in(saved.get("hp"), 1, trip.inventory.max_hp()):
		return false
	var generator: Variant = saved.get("generator") if version >= 27 else Dungeon.LARGE_ROOMS
	if not _int_in(generator, Dungeon.LARGE_ROOMS, Dungeon.VERSION):
		return false
	if not trip.enter_shaft(saved.fallback, int(generator)):
		return false
	var run := trip.run
	if not run.shaft_story.restore(saved.get("work")):
		return false
	run.depth = int(saved.depth)
	var index := ShaftPlan.IDS.find(saved.room)
	var reachable := true
	for depth in ShaftPlan.FLOORS:
		var state := run.floors[depth]
		if not _restore_shaft_floor(state, saved.floors[depth], version):
			return false
		if not reachable and not state.visited.is_empty():
			return false
		var at_gate: bool = depth == run.depth and index == ShaftPlan.LAST and saved.guarded and not saved.visiting
		if not _valid_siege(state, at_gate):
			return false
		var cleared := state.visited.duplicate()
		if depth == run.depth and saved.guarded:
			if not state.plan.guarded(index) and not state.plan.has_patrol(index):
				return false
			if cleared.is_empty() or cleared.back() != index:
				return false
			cleared.pop_back()
		# Hinterhalte beginnen erst nach der Wache und nie in der letzten Torhalle.
		for room in state.corners:
			if room == ShaftPlan.LAST or room not in cleared:
				return false
		var number := state.plan.shaft_floor
		if not run.shaft_story.valid_visits(number, cleared):
			return false
		for gate: int in [2, 6]:
			if gate + 2 in state.visited and not run.shaft_story.allows(number, gate, gate + 2):
				return false
		reachable = ShaftPlan.LAST in cleared and run.shaft_story.complete(number)
	var point := Vector2(saved.x, saved.y)
	if index not in run.visited or not point.is_finite() or not run.plan.room(index).walkable(point):
		return false
	if saved.guarded:
		run.visited.erase(index)
	run._enter(index, point, Descent.Fighter.new(Descent.Fighter.HERO))
	run.game.hero.hp = int(saved.hp)
	trip.visiting = saved.visiting
	return true


static func _restore_shaft_floor(state: FloorState, data: Variant, version: int) -> bool:
	if not data is Dictionary or not data.get("visited") is Array or data.visited.size() > ShaftPlan.IDS.size():
		return false
	if not data.get("ground") is Array or data.ground.size() > MAX_GROUND + FloorState.SHAFT_STOCK:
		return false
	if not data.get("corners") is Dictionary:
		return false
	state.visited.clear()
	for id in data.visited:
		if not id is String or id not in ShaftPlan.IDS:
			return false
		var index := ShaftPlan.IDS.find(id)
		if index in state.visited:
			return false
		if state.visited.is_empty():
			if index != 0:
				return false
		elif not state.plan.neighbors(index).any(func(other): return other in state.visited):
			return false
		state.visited.append(index)
	if not _load_reach(state, data):
		return false
	for id in data.corners:
		if not id is String or id not in data.visited or not _int_in(data.corners[id], 1, FloorState.ALL_CORNERS):
			return false
		state.corners[ShaftPlan.IDS.find(id)] = int(data.corners[id])
	for row in data.ground:
		var item := _read_item(row, version, true)
		if not item or item.slot == Loot.BOOK or row.has("quick") or row.place not in data.visited:
			return false
		var index := ShaftPlan.IDS.find(row.place)
		var point := Vector2(row.x, row.y)
		if not point.is_finite() or not state.plan.room(index).walkable(point):
			return false
		state.items[index][item] = point
	return state.shaft_drops() <= MAX_GROUND


static func _restore_arena(trip: Journey, saved: Variant, version: int, grips: bool) -> bool:
	if not saved is Dictionary or not _int_in(saved.get("wave"), 1, 2147483647):
		return false
	if not saved.get("resting") is bool or not saved.get("ground") is Array:
		return false
	# Vor Wellenbeginn gibt es weder Restbeute noch einen angefangenen Kampf.
	if (not saved.resting and not saved.ground.is_empty()) or saved.ground.size() > MAX_GROUND:
		return false
	if not trip.enter_arena(int(saved.wave), saved.resting):
		return false
	var run := trip.run
	var hp := run.game.hero.max_hp
	if not _int_in(saved.get("hp"), 1, hp) or (not saved.resting and saved.hp != hp):
		return false
	run.game.hero.hp = int(saved.hp)
	for row in saved.ground:
		var item := _read_item(row, version, grips)
		if not item or item.slot == Loot.BOOK or row.place != "arena" or row.has("quick"):
			return false
		var point := Vector2(row.x, row.y)
		if not run.game.room.walkable(point):
			return false
		run.ground()[item] = point
	return true


static func _restore_inscriptions(trip: Journey, saved: Variant) -> bool:
	if not saved is Array or saved.size() > Descent.INSCRIPTIONS.size():
		return false
	for id in saved:
		if not id is String or id not in Descent.INSCRIPTIONS or id in trip.inscriptions:
			return false
		# Nach der ersten Rückkehr darf die Spur aus einem früheren Abstieg stammen.
		if not trip.returned:
			var run := trip.run
			if not run or run.plan.version < Dungeon.FINAL_ARENA or not run.plan.expedition.is_empty():
				return false
			var index := Descent.INSCRIPTIONS.find(id)
			if index == 0:
				if run.depth == 0 and run.current == Dungeon.ENTRY and run.guarded():
					return false
			elif Dungeon.HUB not in run.floors[index - 1].visited:
				return false
		trip.inscriptions.append(id)
	return true


static func _restore_actions(trip: Journey, bar: Variant, version: int) -> bool:
	if not bar is Array or bar.size() != Inventory.KEYS.size():
		return false
	var actions: Array[String] = []
	for raw in bar:
		if not raw is String or (raw != "" and bar.count(raw) > 1):
			return false
		var id := _item_id(raw, version)
		var remedy: bool = id in Loot.TEMPLATES and Loot.TEMPLATES[id].slot == Loot.CONSUMABLE
		if id != "" and id != Inventory.BASE and not remedy and id not in trip.skills.spells:
			return false
		# Bei zusammenfallenden Sorten hat der bisherige Heiltrank Vorrang,
		# sonst die erste belegte Taste. Die übrigen Plätze bleiben frei.
		if raw != id and (id in bar or id in actions):
			id = ""
		actions.append(id)
	trip.inventory.actions = actions
	return true


static func _restore_legacy_bar(trip: Journey, bar: Variant) -> bool:
	var skills := trip.skills
	if not bar is Array or bar.size() != Spells.PREFERRED.size():
		return false
	var chosen: Array[String] = []
	for id in bar:
		if not id is String:
			return false
		if id == "":
			continue
		if id not in skills.spells or id in Spells.INITIAL or id in chosen:
			return false
		chosen.append(id)
	# Ein Tausch lässt nur dann Plätze frei, wenn es weniger als vier Zauber gibt.
	if chosen.size() != mini(Spells.PREFERRED.size(), skills.spells.size() - Spells.INITIAL.size()):
		return false
	for i in bar.size():
		if bar[i]:
			trip.inventory.bind_action(Spells.PREFERRED[i], bar[i])
	return true


static func _unpack(pack: Inventory, items: Variant, version: int, grips: bool) -> bool:
	if not items is Array or items.size() > Inventory.GRID.x * Inventory.GRID.y + 2:
		return false
	for row in items:
		var item := _read_item(row, version, grips)
		if not item:
			return false
		if row.place == "bag":
			if not _int_in(row.x, 0, Inventory.GRID.x - 1) or not _int_in(row.y, 0, Inventory.GRID.y - 1):
				return false
			# Dieselben Platzregeln wie bei der Aufnahme und im Rucksack anwenden.
			if not pack.pickup(item, false) or not pack.move_item(item, Vector2i(int(row.x), int(row.y))):
				return false
		elif row.place in [Loot.WEAPON, Loot.ARMOR] and item.slot == row.place:
			if pack.equipped.has(item.slot):
				return false
			pack.equipped[item.slot] = item
		else:
			return false
		if version < 9:
			if item.slot != Loot.CONSUMABLE and pack.shortcuts.size() < 3:
				pack.fill_quick(item)
		elif row.has("quick"):
			if item.slot == Loot.CONSUMABLE or not _int_in(row.quick, 0, 9):
				return false
			var key := int(row.quick)
			if version < 24 and key not in [2, 3, 4]:
				return false
			if not pack.empty_key(key) or not pack.assign_quick(key, item):
				return false
	return true


static func _item_id(id: String, version: int) -> String:
	return OLD_REMEDIES.get(id, id) if version < 26 else id


static func _read_item(row: Variant, version: int, grips: bool) -> Loot:
	if not row is Dictionary or not row.get("place") is String:
		return null
	if not row.get("id") is String or not row.get("affix") is String or not _int_in(row.get("bonus"), 0, 100):
		return null
	if not _number(row.get("x")) or not _number(row.get("y")):
		return null
	if version < 17 and row.affix in Loot.TRAITS:
		return null
	var item := Loot.make(_item_id(row.id, version), row.affix, int(row.bonus))
	if row.has("grip"):
		if not grips or not item or not row.grip is String or not item.fit_grip(row.grip):
			return null
	return item


static func _restore_tomb(floor: FloorState, level: Dictionary, version: int) -> bool:
	var story := floor.plan.story
	if not story:
		return not level.has("tomb")
	var saved: Variant = level.get("tomb")
	if version < 13 or not saved is Dictionary or not saved.get("id") is String or saved.id != story.id:
		return false
	if not saved.get("solved") is bool or not _int_in(saved.get("progress"), 0, story.max_progress()):
		return false
	if saved.progress > 0 and Dungeon.CACHE not in floor.visited:
		return false
	story.progress = int(saved.progress)
	return saved.solved == story.solved()


static func _restore_level(trip: Journey, level: Variant, version: int, grips: bool) -> bool:
	if not level is Dictionary or not _int_in(level.get("generator"), 1, Dungeon.VERSION):
		return false
	var generator := int(level.generator)
	if version < 18 and generator >= 9:
		return false
	if version < 19 and generator >= Dungeon.FINAL_ARENA:
		return false
	if not level.get("room") is String or not level.get("guarded") is bool:
		return false
	if not _int_in(level.get("hp"), 1, trip.inventory.max_hp()):
		return false
	# Bis Version 2 enthielt level selbst die einzige Ebene. Nur für die
	# beiden neuen Ebenen bleiben dann die anfänglichen Funde erhalten.
	var floors := [level]
	var depth := 0
	var count := Descent.DEPTHS
	var mill: bool = level.get("expedition") is String and level.expedition == Dungeon.Mill.ID
	if mill != level.has("mill"):
		return false
	if level.has("expedition"):
		if version < 6 or not level.expedition is String:
			return false
		if mill:
			if version < 15 or generator not in [Dungeon.Mill.GENERATOR, Dungeon.LARGE_ROOMS, Dungeon.OPEN, Dungeon.CLOISTER] or not level.mill is Dictionary:
				return false
			if not level.mill.get("bank") is String or not level.mill.get("released") is bool:
				return false
		elif (generator not in [Dungeon.EXPEDITION_VERSION, Dungeon.LARGE_ROOMS, Dungeon.OPEN, Dungeon.CLOISTER]
				or level.expedition not in Dungeon.Expedition.IDS):
			return false
		count = 1
	if version >= 3:
		if not _int_in(level.get("depth"), 0, count - 1):
			return false
		if not level.get("floors") is Array or level.floors.size() != count:
			return false
		depth = int(level.depth)
		floors = level.floors
	if level.has("expedition"):
		if version < 8 and level.expedition == Dungeon.Expedition.GROVE:
			return false
		if not trip.explore(level.expedition, generator):
			return false
	else:
		trip.depart(generator)
	var run := trip.run
	if mill:
		if level.mill.bank and not run.plan.set_bank(level.mill.bank):
			return false
		run.plan.mill.released = level.mill.released
	var reachable := true
	for i in floors.size():
		var state := run.floors[i]
		var has_chamber := version >= 4 and i == Descent.DEPTHS - 1
		if not _restore_floor(state, floors[i], has_chamber, version, grips):
			return false
		var at_gate: bool = i == depth and level.room == ROOMS[Dungeon.EXIT] and level.guarded
		if not _valid_siege(state, at_gate and not level.has("portal") and not level.has("position")):
			return false
		if not _books_valid(trip, i, version):
			return false
		if not reachable and not state.visited.is_empty():
			return false
		reachable = Dungeon.EXIT in state.visited and not (i == depth and level.guarded)
	if not _restore_tomb(run.floors[0], level, version):
		return false
	run.depth = depth
	var index := ROOMS.find(level.room)
	if index not in run.visited:
		return false
	if level.has("contract") and not _restore_contract(trip, level, version, index):
		return false
	if mill and not _mill_valid(run, level.guarded):
		return false
	if level.guarded and not (run.plan.guarded(index) or run.plan.has_patrol(index)):
		return false
	if level.guarded and index == Dungeon.ENTRY and run.visited.size() != 1:
		return false
	if level.guarded and run.plan.passages and run.visited.back() != index:
		return false
	# Die Kammer lässt sich erst nach dem Sieg verlassen. Auf späteren
	# Abstiegen bleibt der Auftrag auch vor dem ersten Besuch erfüllt.
	if Dungeon.CHAMBER in run.floors[-1].visited:
		if level.guarded and (index != Dungeon.CHAMBER or trip.completed):
			return false
		if not level.guarded and not trip.completed:
			return false
	if level.guarded and run.room_items(index).keys().any(func(item): return item.slot == Loot.BOOK):
		return false
	var previous := Descent.NONE
	if level.has("via"):
		if not run.plan.passages or not level.via is String or index in [Dungeon.ENTRY, Dungeon.CHAMBER]:
			return false
		previous = ROOMS.find(level.via)
		if previous not in run.visited or previous not in run.plan.neighbors(index):
			return false
	run.restore(index, run.visited, level.guarded, int(level.hp), previous)
	if level.has("position"):
		var position: Variant = level.position
		if not run.game.room.reach or not position is Array or position.size() != 2:
			return false
		if not _number(position[0]) or not _number(position[1]):
			return false
		var safe := Vector2(position[0], position[1])
		if not run.game.room.walkable(safe):
			return false
		run.game.hero_pos = safe
	if level.has("portal"):
		var point: Variant = level.portal
		if version < 10 or not point is Dictionary or not _number(point.get("x")) or not _number(point.get("y")):
			return false
		var anchor := Vector2(point.x, point.y)
		if not anchor.is_finite() or not run.game.room.walkable(anchor):
			return false
		run.game.hero_pos = anchor
		trip.visiting = true
	return true


static func _restore_contract(trip: Journey, level: Dictionary, version: int, index: int) -> bool:
	if version < 20 or level.generator < 10 or level.has("expedition") or not trip.completed or trip.pending:
		return false
	var data: Variant = level.contract
	if not data is Dictionary or not data.get("id") is String or not data.get("risk") is bool:
		return false
	if not data.get("done") is bool or not Descent.Contract.valid(data.id, data.risk):
		return false
	var run := trip.run
	var foundry := run.floors.back() as FloorState
	if data.id == Descent.Contract.RECOVER:
		if data.done and Dungeon.CACHE not in foundry.visited:
			return false
	else:
		var fighting: bool = run.depth == Descent.DEPTHS - 1 and index == Dungeon.EXIT and level.guarded
		if data.done != (Dungeon.EXIT in foundry.visited and not fighting):
			return false
	run.contract = Descent.Contract.new(data.id, data.risk)
	run.contract.done = data.done
	return true


static func _mill_valid(run: Descent, guarded: bool) -> bool:
	var order := [Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT, Dungeon.CACHE]
	if run.visited != order.slice(0, run.visited.size()):
		return false
	var mill := run.plan.mill
	if mill.bank and Dungeon.HUB not in run.visited:
		return false
	if Dungeon.EXIT in run.visited and not mill.bank:
		return false
	if mill.released:
		return Dungeon.EXIT in run.visited and not guarded
	return Dungeon.CACHE not in run.visited


static func _books_valid(trip: Journey, depth: int, version: int) -> bool:
	var state := trip.run.floors[depth]
	for index in state.items.size():
		var seen := false
		for item: Loot in state.items[index]:
			if item.slot != Loot.BOOK:
				continue
			if seen or version < 10 or not state.plan.expedition.is_empty() or index not in state.visited:
				return false
			if Descent.BOOKS[depth].get(index) != item.spell or item.spell in trip.skills.spells:
				return false
			seen = true
	return true


static func _restore_floor(state: FloorState, data: Variant, has_chamber: bool, version: int, grips: bool) -> bool:
	if not data is Dictionary or not data.get("visited") is Array or data.visited.size() > ROOMS.size():
		return false
	if not data.get("ground") is Array or data.ground.size() > MAX_GROUND + EXTRA_TONICS:
		return false
	state.visited.clear()
	for room in data.visited:
		if not room is String or room not in ROOMS or ROOMS.find(room) in state.visited:
			return false
		state.visited.append(ROOMS.find(room))
	if not state.visited.is_empty() and Dungeon.ENTRY not in state.visited:
		return false
	if state.visited.size() > 1 and Dungeon.HUB not in state.visited:
		return false
	if Dungeon.CHAMBER in state.visited and (not has_chamber or Dungeon.EXIT not in state.visited):
		return false
	if state.plan.passages:
		if not state.plan.passages.valid_visits(state.visited):
			return false
		if Dungeon.SECRET in state.visited:
			state.plan.open_seam()
	elif state.visited.any(func(index): return index > Dungeon.CHAMBER):
		return false
	if not _load_reach(state, data):
		return false
	if version >= 21 and not _restore_masks(state, data.get("corners")):
		return false
	if version >= 22 and not _restore_masks(state, data.get("broken"), true):
		return false
	for items in state.items:
		items.clear()
	var regular: int = data.ground.size()
	for row in data.ground:
		var item := _read_item(row, version, grips)
		if not item or not row.place in ROOMS or row.has("quick"):
			return false
		var point := Vector2(row.x, row.y)
		var room_index := ROOMS.find(row.place)
		if room_index not in state.visited and (state.plan.mill or room_index >= Dungeon.CHAMBER or item.grip != "base"):
			return false
		if not point.is_finite() or not state.plan.room(room_index).walkable(point):
			return false
		if version >= 22 and item.id == "tonic":
			regular -= 1
		state.items[room_index][item] = point
	return regular <= MAX_GROUND


static func _restore_masks(state: FloorState, saved: Variant, containers := false) -> bool:
	if not saved is Dictionary or saved.size() > state.visited.size():
		return false
	var target := state.broken if containers else state.corners
	for room in saved:
		if not room is String:
			return false
		var index := ROOMS.find(room)
		if index not in state.visited:
			return false
		var limit := (1 << state.container_slots(index)) - 1 if containers else FloorState.ALL_CORNERS
		if not _int_in(saved[room], 1, limit):
			return false
		target[index] = int(saved[room])
	return true


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


static func _int_in(value: Variant, low: int, high: int) -> bool:
	return _number(value) and value >= low and value <= high and int(value) == value
