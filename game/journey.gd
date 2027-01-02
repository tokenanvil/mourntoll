extends RefCounted

const Journey = preload("res://game/journey.gd")
const Calling = preload("res://game/calling.gd")
const ContainerLoot = preload("res://game/container_loot.gd")
const Descent = preload("res://game/descent.gd")
const Contract = Descent.Contract
const Dungeon = preload("res://game/dungeon.gd")
const Inventory = preload("res://game/inventory.gd")
const Spells = preload("res://game/spells.gd")
const Skills = preload("res://game/skills.gd")

var seed_value: int
var village_seed: int
var inventory := Inventory.new()
var skills := Skills.new()
var broken_barrels := 0
var spoke := false
var returned := false
var pending := ""
var freed: Array[String] = []
var keepsakes: Array[String] = []
var inscriptions: Array[String] = []
var run: Descent
var visiting := false
var shaft_cleared := 0
# Dauerhafte Vorarbeiten, unabhängig von Auszahlung und Waffenwurf.
var preparations := 0
var active_run: Descent:
	get: return null if visiting else run
var completed := false:
	get: return run.completed if run else completed
	set(value):
		completed = value
		if run:
			run.completed = value


func _init(value: int) -> void:
	seed_value = value
	village_seed = value
	skills.learned.connect(inventory.place_spell)


func break_barrel(slot: int) -> Dictionary:
	if active_run or slot < 0 or slot >= ContainerLoot.VILLAGE_SLOTS or broken_barrels & (1 << slot):
		return {}
	# Die negativen Startwerte sind dem Dorf vorbehalten.
	var result := ContainerLoot.roll(-village_seed - 1, slot, inventory)
	if result.tonic and not inventory.pickup(Descent.Loot.make("tonic")):
		return {"full": true}
	broken_barrels |= 1 << slot
	inventory.gold += result.gold
	return result


func choose_calling(id: String) -> bool:
	if run or id not in Calling.PROFILES:
		return false
	if id != inventory.calling:
		inventory.calling = id
		skills.calling = id
		skills.active = Calling.PROFILES[id].skill
		if not skills.valid_secondary(skills.secondary):
			skills.secondary = skills.default_secondary()
		skills.reset()
	return true


func specialize(id: String) -> bool:
	if run or not skills.permits_specialization(id) or id == skills.specialization:
		return false
	skills.specialization = id
	if id:
		skills.active = Skills.SPECIALIZATIONS[id].first
		skills.secondary = Skills.SPECIALIZATIONS[id].next
	return true


func can_study(id: String) -> bool:
	return (not run and returned and id in Spells.LESSONS and id not in skills.spells
		and Spells.LESSONS[id].region in freed)


func study(id: String) -> bool:
	return can_study(id) and skills.learn(id, freed)


func assign_spell(key: int, id: String) -> bool:
	return id in skills.spells and inventory.bind_action(key, id)


func choose_frost(form: String) -> bool:
	if run or "frost" not in skills.spells or not skills.permits_frost(form):
		return false
	skills.frost_form = form
	return true


func grove_open() -> bool:
	return Dungeon.Expedition.FEN in freed and Dungeon.Expedition.FROST in freed


func mill_open() -> bool:
	return not run and returned and Dungeon.Expedition.FEN in freed


func explore(region: String, generator := Dungeon.VERSION) -> bool:
	if region == Dungeon.Mill.ID:
		if not mill_open():
			return false
	elif run or region not in Dungeon.Expedition.IDS:
		return false
	if region == Dungeon.Expedition.GROVE and not grove_open():
		return false
	_start(generator, region)
	return true


func accept(kind: String, risk := false) -> bool:
	if run or not completed or pending or not Contract.valid(kind, risk):
		return false
	depart()
	run.contract = Contract.new(kind, risk)
	return true


func claim() -> bool:
	if run or not pending or not inventory.pickup(Contract.reward(pending)):
		return false
	pending = ""
	return true


func enter_arena(wave := 1, resting := false) -> bool:
	if run or wave < 1:
		return false
	var remembered := completed
	var arena := Descent.Arena.new(seed_value, wave, resting)
	run = Descent.new(seed_value, inventory, skills, Dungeon.VERSION, "", arena)
	run.completed = remembered
	return true


func leave_arena(abandon := false, saved: Journey = null) -> bool:
	if not run or not run.arena:
		return false
	if run.finished():
		# Ausrüstung und Verbrauch der verlorenen Welle werden gemeinsam zurückgesetzt.
		if not saved or not saved.run or not saved.run.arena or saved.run.arena.wave != run.arena.wave:
			return false
		inventory = saved.inventory
		skills = saved.skills
	elif not run.arena.resting or (not abandon and not run.ground().is_empty()):
		return false
	run = null
	skills.reset()
	skills.mana = Skills.MAX_MANA
	return true


func shaft_open() -> bool:
	return not run and completed and returned and shaft_cleared < Descent.ShaftBook.TITLES.size()


func enter_shaft(force_fallback := false, generator := Dungeon.VERSION) -> bool:
	if not shaft_open():
		return false
	run = Descent.new(seed_value, inventory, skills, generator, "", null, shaft_cleared + 1, force_fallback)
	run.completed = true
	run.shaft_story.contracts = preparations
	run.inscriptions = inscriptions
	return true


func depart(generator := Dungeon.VERSION) -> void:
	if not run:
		_start(generator, "")


func _start(generator: int, region: String) -> void:
	var remembered := completed
	run = Descent.new(seed_value, inventory, skills, generator, region)
	run.inscriptions = inscriptions
	run.completed = remembered


func portal() -> String:
	if not run or run.finished():
		return "Öffne das Tor im Gewölbe oder auf einem Nebenpfad."
	if visiting:
		run.apply_gear()
		visiting = false
		return ""
	if skills.mana < Spells.COST.portal:
		return "Du brauchst %d Mana für das Tor." % Spells.COST.portal
	run.prepare_portal()
	skills.mana -= Spells.COST.portal
	visiting = true
	return ""


func return_home() -> String:
	if not run or not run.returned:
		return ""
	if run.shaft_story:
		if run.depth != Descent.ShaftPlan.FLOORS - 1 or run.current != Descent.ShaftPlan.LAST \
				or run.guarded() or not run.shaft_story.complete(run.shaft_floor()):
			return ""
		shaft_cleared = run.shaft_story.level
	var region := run.plan.expedition
	var story := run.floors[0].plan.story
	if story and story.solved() and story.id not in keepsakes:
		keepsakes.append(story.id)
	var rescued := ""
	# Der letzte Raum ist schon beim Betreten besucht. Erst bei der
	# Heimkehr steht fest, dass die Wache auch besiegt wurde.
	if region in Dungeon.Expedition.IDS and region not in freed and Dungeon.EXIT in run.visited:
		freed.append(region)
		rescued = region
	completed = run.completed
	var contract := run.contract
	run = null
	if contract and contract.done:
		preparations |= 1 if contract.id == Contract.RECOVER else 2
		inventory.gold = mini(Inventory.MAX_GOLD, inventory.gold + Contract.GOLD)
		if contract.prize(seed_value):
			pending = contract.id
			claim()
	returned = true
	seed_value = (seed_value + 1) % (Dungeon.MAX_SEED + 1)
	skills.reset()
	skills.mana = Skills.MAX_MANA
	return rescued
