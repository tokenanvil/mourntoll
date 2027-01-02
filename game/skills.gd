extends RefCounted

signal learned(id: String)
signal leveled(level: int, explanation: String)

const Calling = preload("res://game/calling.gd")
const Skills = preload("res://game/skills.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const Spells = preload("res://game/spells.gd")
const XP_STEP := 100
const MAX_XP := 500
const MAX_ENERGY := 100
const MAX_MANA := 100
const REGEN := 8
const WAIT := 3
const DRAIN_BONUS := 14
const SPECIALIZATIONS := {
	"counter": {"name": "Nachsetzen", "first": "banish", "next": "judgment", "window": 1.2},
	"harvest": {"name": "Blutzeichen", "first": "throw", "next": "drain", "window": 2.5},
}
enum State { READY, INACTIVE, LOCKED, COOLDOWN, ENERGY, RANGE, COVER, WINDUP, RECOVERY, FULL }

const ACTIONS := {
	"smash": {"level": 1, "cost": 35, "reach": 2.2, "power": 28},
	"bastion": {"level": 1, "cost": 45, "reach": 2.6, "power": 20, "heal": 12},
	"briar": {"level": 1, "cost": 40, "reach": 6.5, "power": 24},
	"banish": {"level": 2, "cost": 30, "reach": 3.2, "power": 14},
	"mend": {"level": 3, "cost": 55, "reach": 0.0, "power": 40},
	"throw": {"level": 4, "cost": 35, "reach": 5.2, "power": 20},
	"drain": {"level": 5, "cost": 55, "reach": 1.8, "power": 21},
	"judgment": {"level": 6, "cost": 65, "reach": 2.4, "power": 46},
}
const NAMES := {
	"smash": "Wuchtstoß", "banish": "Bannschlag", "mend": "Wundsegen",
	"bastion": "Eisenchor", "briar": "Dornenfächer",
	"throw": "Klingenwurf", "drain": "Entzug", "judgment": "Urteil",
}
const EFFECTS := {
	"smash": "Drängt Gegner vor dir zurück und verursacht je %d Schaden.",
	"bastion": "Stoppt Angriffe ringsum. Je %d Schaden, heilt dich um %d.",
	"briar": "Trifft alle im schmalen Fächer für je %d Schaden.",
	"banish": "Unterbricht alle Ausholenden für je %d Schaden.",
	"mend": "Stellt bis zu %d Leben wieder her.",
	"throw": "Durchschlägt eine Reihe für je %d Schaden.",
	"drain": "Entzieht allen Leben und heilt dich insgesamt um bis zu %d.",
	"judgment": "Trifft erschöpfte Gegner ringsum für je %d Schaden.",
}

var calling := Calling.PILGRIM
var xp := 0
var active := "smash"
var secondary := ""
var specialization := ""
var marked: Fighter
var _remaining := 0.0
var energy := float(MAX_ENERGY)
var mana := MAX_MANA
var spells: Array[String] = Spells.INITIAL.duplicate()
var frost_form := "base"
var cooldown := 0.0


func copy() -> Skills:
	var other := Skills.new()
	other.xp = xp
	other.calling = calling
	other.active = active
	other.secondary = secondary
	other.specialization = specialization
	other.marked = marked
	other._remaining = _remaining
	other.energy = energy
	other.mana = mana
	other.spells = spells.duplicate()
	other.frost_form = frost_form
	other.cooldown = cooldown
	return other


func learn(id: String, freed: Array[String] = []) -> bool:
	if id not in Spells.BOOKS and (id not in Spells.LESSONS or Spells.LESSONS[id].region not in freed):
		return false
	if id in spells:
		return false
	spells.append(id)
	learned.emit(id)
	return true


func permits_frost(form: String) -> bool:
	if form == "base":
		return true
	return form in Spells.FROST_FORMS and "frost" in spells and (form != "steam" or "fireball" in spells)


func restore_mana(amount: int) -> void:
	mana = mini(MAX_MANA, mana + amount)


func level() -> int:
	return 1 + floori(float(xp) / XP_STEP)


func gain(amount: int) -> String:
	var before := xp
	xp += clampi(amount, 0, MAX_XP - xp)
	var messages := PackedStringArray()
	for id: String in ACTIONS:
		var rank: int = ACTIONS[id].level
		var threshold := (rank - 1) * XP_STEP
		if before < threshold and threshold <= xp:
			if rank == 2:
				secondary = default_secondary()
			var text := "Stufe %d · %s – %s" % [rank, NAMES[id], effect(id)]
			messages.append(text)
			leveled.emit(rank, text)
	return " ".join(messages)


static func available(id: String, role: String) -> bool:
	return role in Calling.PROFILES and id in ACTIONS and (
		ACTIONS[id].level > 1 or id == Calling.PROFILES[role].skill)


static func valid_selection(points: int, id: String, role := Calling.PILGRIM) -> bool:
	return (points >= 0 and points <= MAX_XP and available(id, role)
		and points >= (ACTIONS[id].level - 1) * XP_STEP)


func default_secondary() -> String:
	if level() == 1:
		return ""
	return Calling.PROFILES[calling].skill if active == "banish" else "banish"


func valid_secondary(id: String) -> bool:
	if level() == 1:
		return id.is_empty()
	return active != id and valid_selection(xp, id, calling)


func permits_specialization(id: String) -> bool:
	if id.is_empty():
		return true
	return id in SPECIALIZATIONS and valid_selection(xp, SPECIALIZATIONS[id].next, calling)


func select(id: String, second := false) -> bool:
	if not valid_selection(xp, id, calling) or (second and not secondary):
		return false
	if second:
		if id == active:
			active = secondary
		secondary = id
	else:
		if id == secondary:
			secondary = active
		active = id
	return true


func title() -> String:
	return NAMES[active]


static func effect(id: String) -> String:
	if id == "bastion":
		return EFFECTS[id] % [ACTIONS[id].power, ACTIONS[id].heal]
	return EFFECTS[id] % ACTIONS[id].power


static func details(id: String) -> String:
	var action: Dictionary = ACTIONS[id]
	var reach := ("%.1f m" % action.reach).replace(".", ",") if action.reach > 0 else "Selbst"
	return "%d Kraft · %s · %d s" % [action.cost, reach, WAIT]


func summary() -> String:
	return title() + " · " + details(active)


func reset() -> void:
	energy = MAX_ENERGY
	cooldown = 0.0
	clear_mark()


func clear_mark() -> void:
	marked = null
	_remaining = 0.0


func mark_time() -> float:
	if not marked or marked.hp == 0:
		return 0.0
	if specialization == "counter":
		if marked.phase != Fighter.Phase.RECOVERY or not marked.interrupted:
			return 0.0
		return minf(_remaining, marked.recovery * (1.0 - marked.progress()))
	return _remaining


func advance(delta: float) -> void:
	energy = minf(MAX_ENERGY, energy + REGEN * delta)
	if marked:
		_remaining -= delta
		if mark_time() <= 0.00001:
			clear_mark()
	cooldown = maxf(0, cooldown - delta)
	if is_zero_approx(cooldown):
		cooldown = 0.0


func _radial_targets(game: Encounter, hits: Array[int], id: String) -> State:
	var reach: float = ACTIONS[id].reach
	var state := State.WINDUP if id == "banish" else State.RANGE
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp == 0:
			continue
		if id == "banish" and foe.fighter.phase != Fighter.Phase.WINDUP:
			continue
		if id == "judgment" and foe.fighter.phase != Fighter.Phase.RECOVERY:
			continue
		if state == State.WINDUP:
			state = State.RANGE
		match _in_range(game, foe.pos, reach):
			State.READY: hits.append(i)
			State.COVER: state = State.COVER
	return state if hits.is_empty() else State.READY


# Die Ausnahme von der gemeinsamen Wartezeit gehört dem getroffenen
# Gegner. Weder der nächste Gegner noch dieselbe Taste erben sie.
func _follow_up(game: Encounter, id: String) -> State:
	if mark_time() <= 0.0 or id != SPECIALIZATIONS[specialization].next:
		return State.COOLDOWN
	for foe in game.enemies:
		if foe.fighter == marked:
			return _in_range(game, foe.pos, ACTIONS[id].reach)
	return State.COOLDOWN


func _in_range(game: Encounter, point: Vector2, reach: float) -> State:
	var distance := game.hero_pos.distance_to(point)
	if distance > reach and not is_equal_approx(distance, reach):
		return State.RANGE
	return State.READY if game.room.clear(game.hero_pos, point) else State.COVER


func readiness(game: Encounter, second := false) -> State:
	var id := secondary if second else active
	if game.hero.hp <= 0 or (id != "mend" and game.warden.hp <= 0):
		return State.INACTIVE
	if not valid_selection(xp, id, calling):
		return State.LOCKED
	if cooldown > 0:
		var combo := _follow_up(game, id)
		if combo != State.READY:
			return combo
	var action: Dictionary = ACTIONS[id]
	if energy < action.cost:
		return State.ENERGY
	if id in ["bastion", "drain", "banish"]:
		return _radial_targets(game, [], id)
	if id == "judgment" and cooldown > 0:
		return State.READY  # _follow_up hat die markierte Wache bereits geprüft.
	if action.reach > 0:
		var reachable := _in_range(game, game.warden_pos, action.reach)
		if reachable != State.READY:
			return reachable
	if id == "judgment" and game.warden.phase != Fighter.Phase.RECOVERY:
		return State.RECOVERY
	if id == "mend" and game.hero.hp == game.hero.max_hp:
		return State.FULL
	return State.READY


func use(game: Encounter, second := false) -> String:
	var id := secondary if second else active
	match readiness(game, second):
		State.INACTIVE: return "Kein Ziel für diese Fähigkeit."
		State.LOCKED: return "Diese Fähigkeit ist noch gesperrt."
		State.COOLDOWN: return "Noch %d s warten." % ceili(cooldown)
		State.ENERGY: return "Du brauchst %d Kraft." % ACTIONS[id].cost
		State.RANGE: return "Geh näher an dein Ziel heran."
		State.COVER: return "Du brauchst freie Sicht zum Ziel."
		State.WINDUP: return "Warte, bis dein Gegner ausholt."
		State.RECOVERY: return "Warte, bis dein Gegner erschöpft ist."
		State.FULL: return "Dein Leben ist bereits voll."
	var action: Dictionary = ACTIONS[id]
	energy -= action.cost
	cooldown = WAIT
	var primary := game.target_index
	_apply(game, id, action.power)
	if id == "banish" and primary not in game.hits:
		# Die Trefferliste ist in Gegnerreihenfolge und enthält auch Gefallene.
		# Stirbt das bevorzugte Ziel, verfällt die Gelegenheit zum Nachsetzen.
		var nearest := INF
		for i in game.hits:
			var distance := game.hero_pos.distance_squared_to(game.enemies[i].pos)
			if distance < nearest:
				nearest = distance
				primary = i
	var target := game.enemies[primary].fighter
	clear_mark()
	if specialization and id == SPECIALIZATIONS[specialization].first and target.hp > 0:
		marked = target
		_remaining = SPECIALIZATIONS[specialization].window
	return ""


func _apply(game: Encounter, id: String, power: int) -> void:
	game.hits.clear()
	var effect: Dictionary = Loot.TRAITS.get(game.hero.weapon_affix, {})
	var extra: int = effect.amount if effect.get("skill") == id else 0
	match id:
		"mend", "judgment", "drain": power += extra
		"smash": restore_mana(extra)
		"banish": energy = minf(MAX_ENERGY, energy + extra)
	if id == "mend":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + power)
		return
	game.alert_group()
	if id in ["bastion", "drain", "banish", "judgment"]:
		_radial_targets(game, game.hits, id)
	else:
		_directed_targets(game, id)
		if id == "throw" and extra:
			_ricochet(game, extra)
	var ward := game.chant_target()
	var stolen := 0
	var bonus := 0
	for i in game.hits:
		var foe := game.enemies[i]
		if id in ["banish", "bastion"]:
			foe.fighter.interrupt()
		var enhanced := id == "drain" and foe.fighter == marked and specialization == "harvest"
		if enhanced:
			bonus = DRAIN_BONUS
		stolen += foe.fighter.take_damage(power + (bonus if enhanced else 0), foe == ward, game.hero_pos, &"skill")
	if id == "smash":
		game.hurl()
	if id == "bastion":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + ACTIONS.bastion.heal)
	elif id == "drain":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + mini(power + bonus, stolen))


func _ricochet(game: Encounter, reach: float) -> void:
	# Nur vom Hauptziel aus springen. Bereits durchschlagene Ziele zählen nicht erneut.
	var nearest := -1
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if i in game.hits or foe.fighter.hp == 0:
			continue
		var distance := game.warden_pos.distance_to(foe.pos)
		if distance > reach or not game.room.clear(game.warden_pos, foe.pos):
			continue
		if game.room.clear(game.hero_pos, foe.pos):
			nearest = i
			reach = distance
	if nearest >= 0:
		game.hits.append(nearest)


func _directed_targets(game: Encounter, id: String) -> void:
	var axis := game.hero_pos.direction_to(game.warden_pos)
	game.hits.append(game.target_index)
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if i == game.target_index or foe.fighter.hp == 0:
			continue
		if _covers(axis, foe.pos - game.hero_pos, id) and game.room.clear(game.hero_pos, foe.pos):
			game.hits.append(i)


func _covers(axis: Vector2, offset: Vector2, id: String) -> bool:
	if offset.length() > ACTIONS[id].reach:
		return false
	match id:
		"throw": return axis.dot(offset) > 0 and absf(axis.cross(offset)) <= 0.55
		"briar": return axis.dot(offset.normalized()) >= cos(PI / 6)
		"smash": return axis.dot(offset.normalized()) >= 0.5
	return true
