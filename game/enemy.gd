extends RefCounted

const Chief = preload("res://game/road_chief.gd")
const Enemy = preload("res://game/enemy.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const NAMES := {
	"warden": "Glockenhüter", "archer": "Ascheschütze", "lancer": "Gratspieß",
	"mage": "Teuflischer Magier", "cantor": "Kantor", "stalker": "Wegschneider", "hound": "Hetzer",
	"skeleton_sword": "Knochenwache", "skeleton_axe": "Hornschütze", "skeleton_pike": "Speerwache",
	"gnome": "Grubengnom", "troll": "Steintroll", "vampire": "Vampir",
	"boss": "Erzgießer", "stag": "Moorhirsch", "owl": "Eisuhu", "moth": "Nachtpfau",
	"black_knight": "Schwarzer Ritter", "bell_golem": "Glockengolem", "bridge_troll": "Brückentroll",
	"dark_wolf": "Dunkelwolf", "giant_rat": "Riesenratte", "thorn_widow": "Dornwitwe",
	"salt_scorpion": "Salzskorpion", "ore_beetle": "Erzschröter", "shaft_bat": "Schachtfledermaus",
	"bog_toad": "Moorunke", "shard_witch": "Scherbenhexe", "chain_penitent": "Kettenbüßer",
	"plague_reeve": "Pestvogt", "wick_mother": "Dochtmutter", "coin_eater": "Münzfresser",
	"root_elder": "Wurzelgreis", "frost_serpent": "Frostnatter", "slag_boar": "Schlackeneber",
	"deep_kraken": "Tiefenkrake", "ash_drake": "Aschedrache",
}
const STATS := {
	"warden": Fighter.WARDEN,
	"archer": {"max_hp": 52, "damage": 21, "reach": 5.6, "windup": 1.0, "recovery": 1.6},
	"lancer": {"max_hp": 78, "damage": 29, "reach": 3.4, "windup": 0.85, "recovery": 1.4},
	"mage": {"max_hp": 52, "damage": 23, "reach": 5.2, "windup": 1.15, "recovery": 1.6},
	"cantor": {"max_hp": 68, "damage": 28, "reach": 3.8, "windup": 1.2, "recovery": 1.5},
	"stalker": {"max_hp": 64, "damage": 23, "reach": 4.1, "windup": 0.85, "recovery": 1.3},
	"hound": {"max_hp": 46, "damage": 14, "reach": 1.3, "windup": 0.6, "recovery": 0.95},
	"skeleton_sword": {"max_hp": 96, "damage": 30, "reach": 1.85, "windup": 0.72, "recovery": 0.8},
	"skeleton_axe": {"max_hp": 84, "damage": 35, "reach": 5.2, "windup": 1.05, "recovery": 1.55},
	"skeleton_pike": {"max_hp": 72, "damage": 26, "reach": 2.06, "windup": 0.9, "recovery": 1.35},
	"gnome": {"max_hp": 40, "damage": 13, "reach": 1.0, "windup": 0.55, "recovery": 0.95},
	"troll": {"max_hp": 135, "damage": 42, "reach": 2.5, "windup": 1.25, "recovery": 1.8},
	"vampire": {"max_hp": 75, "damage": 24, "reach": 4.5, "windup": 1.0, "recovery": 1.55},
	"stag": {"max_hp": 154, "damage": 32, "reach": 4.2, "windup": 1.08, "recovery": 1.64},
	"owl": {"max_hp": 168, "damage": 34, "reach": 4.8, "windup": 1.22, "recovery": 1.53},
	"moth": {"max_hp": 186, "damage": 31, "reach": 4.5, "windup": 1.12, "recovery": 1.64},
	"boss": {"max_hp": 210, "damage": 44, "reach": 2.5, "windup": 1.15, "recovery": 1.55},
	"black_knight": {"max_hp": 108, "damage": 29, "reach": 2.1, "windup": 0.84, "recovery": 1.37},
	"bell_golem": {"max_hp": 142, "damage": 37, "reach": 2.28, "windup": 1.36, "recovery": 2.03},
	"bridge_troll": {"max_hp": 126, "damage": 36, "reach": 2.35, "windup": 1.21, "recovery": 1.82},
	"dark_wolf": {"max_hp": 54, "damage": 22, "reach": 1.4, "windup": 0.74, "recovery": 1.04},
	"giant_rat": {"max_hp": 32, "damage": 16, "reach": 1.05, "windup": 0.68, "recovery": 0.96},
	"thorn_widow": {"max_hp": 57, "damage": 23, "reach": 2.88, "windup": 1.03, "recovery": 1.61},
	"salt_scorpion": {"max_hp": 78, "damage": 30, "reach": 2.42, "windup": 1.02, "recovery": 2.07},
	"ore_beetle": {"max_hp": 72, "damage": 26, "reach": 1.62, "windup": 0.92, "recovery": 1.36},
	"shaft_bat": {"max_hp": 45, "damage": 21, "reach": 3.45, "windup": 0.84, "recovery": 1.62},
	"bog_toad": {"max_hp": 63, "damage": 25, "reach": 3.85, "windup": 1.06, "recovery": 1.94},
	"shard_witch": {"max_hp": 65, "damage": 28, "reach": 4.42, "windup": 1.09, "recovery": 1.43},
	"chain_penitent": {"max_hp": 91, "damage": 31, "reach": 2.8, "windup": 1.11, "recovery": 1.79},
	"plague_reeve": {"max_hp": 70, "damage": 23, "reach": 4.06, "windup": 1.24, "recovery": 1.64},
	"wick_mother": {"max_hp": 76, "damage": 19, "reach": 3.7, "windup": 1.27, "recovery": 1.55},
	"coin_eater": {"max_hp": 66, "damage": 27, "reach": 1.54, "windup": 0.89, "recovery": 1.46},
	"root_elder": {"max_hp": 119, "damage": 30, "reach": 3.84, "windup": 1.35, "recovery": 1.84},
	"frost_serpent": {"max_hp": 59, "damage": 24, "reach": 1.83, "windup": 0.81, "recovery": 1.1},
	"slag_boar": {"max_hp": 92, "damage": 34, "reach": 3.61, "windup": 1.12, "recovery": 1.95},
	"deep_kraken": {"max_hp": 105, "damage": 29, "reach": 3.26, "windup": 1.17, "recovery": 1.75},
	"ash_drake": {"max_hp": 136, "damage": 38, "reach": 3.06, "windup": 1.34, "recovery": 1.96},
}
const SPEED := {
	"warden": 2.6, "archer": 2.0, "lancer": 2.9, "mage": 1.9, "cantor": 1.7, "stalker": 3.3, "hound": 4.4,
	"skeleton_sword": 3.1, "skeleton_axe": 2.4, "skeleton_pike": 2.7,
	"gnome": 4.6, "troll": 1.9, "vampire": 3.5,
	"boss": 2.4, "stag": 3.2, "owl": 2.55, "moth": 2.9,
	"black_knight": 2.6, "bell_golem": 1.74, "bridge_troll": 2.01, "dark_wolf": 4.35,
	"giant_rat": 4.09, "thorn_widow": 3.32, "salt_scorpion": 2.71, "ore_beetle": 2.54,
	"shaft_bat": 4.2, "bog_toad": 2.13, "shard_witch": 2.19, "chain_penitent": 2.38,
	"plague_reeve": 2.2, "wick_mother": 1.94, "coin_eater": 2.57, "root_elder": 1.72,
	"frost_serpent": 3.48, "slag_boar": 3.2, "deep_kraken": 2.08, "ash_drake": 2.45,
}
const LANES := {
	"black_knight": 0.57, "bridge_troll": 0.99, "dark_wolf": 0.49, "thorn_widow": 0.37,
	"salt_scorpion": 0.41, "ore_beetle": 0.52, "shaft_bat": 0.51, "bog_toad": 0.34,
	"plague_reeve": 0.67, "coin_eater": 0.79, "root_elder": 0.59, "frost_serpent": 0.46,
	"slag_boar": 0.68, "deep_kraken": 0.88,
}
const STOMP := 2.18
const AFTERSHOCK_DELAY := 0.85
const AFTERSHOCK_DAMAGE := 9
const CHANT_REACH := 6.0
const DRAIN := 10
const PARRY_WINDOW := 0.50
const PERFECT_WINDOW := 0.12
const BOWS := ["archer", "skeleton_axe"]
const SPEARS := ["lancer", "skeleton_pike"]
const BLADES := ["skeleton_sword", "gnome"]

signal struck(attacker)
signal ground_breaks(attacker)

var chase_time := 0.0
var chief: Chief
var revived := false
var fled := false
var serial := -1
var pack := -1
var kind: String
var creature: bool
var mirror := false
var fighter: Fighter
var cantor: Enemy
var pos: Vector2
var stagger := 0.0
var launched_from := Vector2.INF
var hit_wall := false
var waiting := false
var from_corner := false
var stationary := false
var wall_wave := false
var cover := Vector2.INF
var emergence := 0.0
var waypoint := Vector2.INF
var deceived := false
var echo_remaining := 0.0
var echo := Vector2.INF:
	set(value):
		echo = value
		if not echo.is_finite():
			echo_remaining = 0.0
		# Der Umweg um eine Säule gehört immer nur zum aktuellen Ziel.
		waypoint = Vector2.INF
var flank := 0
var circling := false
var leap := 0.0
var rushed := false
var volley := false
var aim: Vector2
var center: Vector2
var resonance := ""
var shock_center: Vector2:
	get: return aim if resonance == "step" else center
var shock_radius: float:
	get: return 1.3 if resonance == "step" else 3.0
var shock_inner: float:
	get: return 0.0 if resonance == "step" else 1.5
var aftershock := 0.0:
	get:
		if resonance.is_empty() or fighter.hp == 0:
			return 0.0
		# Beim Ausholen hängt die Vorschau am Hauptschlag. Eine Unterbrechung
		# löscht sie sofort. Erst der ausgeführte Schlag startet die eigene Frist.
		if fighter.phase == Fighter.Phase.WINDUP:
			return (1.0 - fighter.progress()) * fighter.windup + AFTERSHOCK_DELAY
		return aftershock
var end: Vector2
var radius: float
var inner := 0.0
var line := false
var parry_attempted := false
var _next_line := false
var _charging := false


func _init(type: String, spawn: Vector2, in_horde := false) -> void:
	kind = type
	fighter = Fighter.new(STATS[kind])
	creature = kind in Menagerie.KINDS
	if in_horde and creature:
		fighter.max_hp = ceili(fighter.max_hp * 0.20)
		fighter.hp = fighter.max_hp
		fighter.damage = ceili(fighter.damage * 0.76)
	elif in_horde:
		# Am Eingang reicht auch gegen Speerwachen ein Treffer der Startklinge.
		fighter.max_hp = 15 if kind == "skeleton_pike" else 12
		fighter.hp = fighter.max_hp
		fighter.damage = 21
	pos = spawn
	radius = fighter.reach
	if kind in LANES:
		line = true
		radius = LANES[kind]
	match kind:
		"bell_golem":
			resonance = "step"
		"chain_penitent":
			inner = 0.92
		"shard_witch":
			mirror = true
			radius = 1.16
		"wick_mother":
			radius = 1.32
		"archer", "lancer", "skeleton_pike", "skeleton_axe":
			line = true
			radius = {"archer": 0.42, "lancer": 0.8, "skeleton_pike": 0.38, "skeleton_axe": 0.38}[kind]
		"cantor":
			inner = 1.75
		"mage":
			radius = 1.48
		"stalker":
			radius = 1.65
		"vampire":
			radius = 1.35


func receive_chant(singer: Enemy, room: Room) -> void:
	cantor = singer
	fighter.protection = _in_chant.bind(room)


func _in_chant(room: Room) -> bool:
	return (fighter.hp > 0 and cantor.fighter.hp > 0 and not cantor.fighter.interrupted
		and pos.distance_to(cantor.pos) <= CHANT_REACH and room.clear(cantor.pos, pos)
		and not cantor.sheltered(pos))


static func chant_target(group: Array[Enemy]) -> Enemy:
	# In einer Schachtwelle kann der geschützte Gnom hinter den Klopfern stehen.
	for foe in group:
		if foe.fighter.is_protected():
			return foe
	return null


func blade_factor(origin: Vector2) -> float:
	var winding := fighter.phase == Fighter.Phase.WINDUP
	var resting := fighter.phase == Fighter.Phase.RECOVERY
	var facing := pos.direction_to(aim).dot(pos.direction_to(origin))
	match kind:
		"black_knight":
			if resting or (winding and facing < 0.25):
				return 2.0
			return 0.5
		"bell_golem":
			return 2.0 if winding else 1.0
		"salt_scorpion", "shaft_bat", "bog_toad", "slag_boar", "deep_kraken":
			return 2.0 if resting else 1.0
		"chain_penitent":
			return 2.0 if pos.distance_to(origin) < inner else 1.0
		"coin_eater":
			return 2.0 if winding and facing < 0.0 else 1.0
		"ash_drake":
			return 2.0 if winding and absf(facing) < 0.45 else 1.0
	return 1.0


func can_follow_echo(distance: float) -> bool:
	var melee := kind in BLADES or kind in SPEARS or kind in ["hound", "troll"]
	melee = melee or (creature and fighter.reach < 3.0 and movable())
	return (melee and not stationary and not deceived and not waiting and emergence <= 0.0 and leap <= 0.0
		and fighter.hp > 0 and fighter.phase == Fighter.Phase.IDLE and distance > fighter.reach)


func movable() -> bool:
	return not stationary and kind not in ["bell_golem", "root_elder", "troll", "boss", "stag", "owl", "moth", "warden"]


func stagger_for(duration: float) -> void:
	if not movable():
		return
	fighter.interrupt()
	stagger = maxf(stagger, duration)
	leap = 0.0
	waypoint = Vector2.INF


func begin_attack(target: Vector2, goal: Vector2, room: Room) -> void:
	if stagger > 0.0 or aftershock > 0.0 or not fighter.begin_attack():
		return
	# Die Warnung bleibt bis zum Treffer fest in der Welt.
	_charging = false
	parry_attempted = false
	volley = false
	aim = target
	center = pos
	if kind == "boss":
		# Der zweite Schlag reicht über den Rückzugsort des ersten hinaus.
		line = _next_line
		_next_line = not line
		radius = 0.95 if line else fighter.reach
	elif kind == "stag":
		line = not fighter.follow_up
		radius = 0.73 if line else STOMP
	elif kind == "owl":
		inner = 2.28 if fighter.follow_up else 0.0
		radius = fighter.reach if fighter.follow_up else 1.52
		center = pos if fighter.follow_up else target
	elif kind == "moth":
		# Die Augenflecken liegen erst quer, dann längs zur Blickachse.
		var axis := pos.direction_to(target) if target != pos else Vector2.RIGHT
		var offset := (axis if fighter.follow_up else axis.orthogonal()) * 1.12
		center = target - offset
		end = target + offset
		radius = 1.48
	if line:
		var length := 4.8 if kind == "boss" else fighter.reach
		if creature or kind in ["skeleton_pike", "skeleton_axe", "stag"]:
			# Die runde Kappe endet genau an der Waffenreichweite.
			length -= radius
		if wall_wave:
			length = room.bounds.size.length()
		if room.reach and kind in BOWS and Room.Bridge.upper(pos) != Room.Bridge.upper(target):
			center = Room.Bridge.flat(pos) + (Room.Bridge.SHIFT if Room.Bridge.upper(target) else Vector2.ZERO)
			end = target
		else:
			end = _line_end(room, length)
	elif kind == "stalker":
		center = target.move_toward(goal, 3.25)
		aim = center
	elif kind in ["mage", "vampire", "wick_mother", "shard_witch"]:
		center = target


func threatens(point: Vector2, room: Room) -> bool:
	return fighter.phase == Fighter.Phase.WINDUP and contains(point) and room.clear(pos, point) and not sheltered(point)


func sheltered(point: Vector2) -> bool:
	if not cover.is_finite() or pos == point:
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(cover, pos, point)
	return nearest.distance_to(cover) < 0.95


func parryable() -> bool:
	return (kind in BLADES or kind in SPEARS or kind in BOWS
		or kind in ["black_knight", "dark_wolf", "giant_rat", "ore_beetle", "coin_eater", "frost_serpent"])


func time_to_hit() -> float:
	if fighter.phase == Fighter.Phase.RECOVERY:
		return -fighter.progress() * fighter.recovery
	return (1.0 - fighter.progress()) * fighter.windup


func parry_open(window := PARRY_WINDOW) -> bool:
	var remaining := time_to_hit()
	return remaining <= window or is_equal_approx(remaining, window)


func advance_attack(delta: float, hero: Fighter, point: Vector2, room: Room, guarded := false) -> bool:
	var hits := threatens(point, room)
	var winding_up := fighter.phase == Fighter.Phase.WINDUP
	var pending := aftershock
	var before := hero.hp
	fighter.advance_attack(delta, hero, hits and not guarded, false, 1.0, pos)
	if winding_up and fighter.phase != Fighter.Phase.WINDUP:
		if kind in ["slag_boar", "shaft_bat"]:
			_charging = true
		if kind == "stag":
			_charging = line
			fighter.reach = STOMP if line else STATS.stag.reach
		struck.emit(self)
	if kind == "vampire" and hero.hp < before:
		fighter.hp = mini(fighter.max_hp, fighter.hp + mini(DRAIN, before - hero.hp))
	var parried := guarded and hits and fighter.phase != Fighter.Phase.WINDUP
	if pending > 0.0 and not parried and fighter.phase != Fighter.Phase.WINDUP:
		aftershock = maxf(0.0, pending - delta)
		if is_zero_approx(aftershock):
			aftershock = 0.0
			var distance := point.distance_to(shock_center)
			if (distance >= shock_inner or is_equal_approx(distance, shock_inner)) and (
					distance <= shock_radius or is_equal_approx(distance, shock_radius)) and room.clear(shock_center, point):
				hero.take_damage(AFTERSHOCK_DAMAGE, hero.is_protected(), shock_center, &"shock")
			ground_breaks.emit(self)
	return parried


func _line_end(room: Room, length: float) -> Vector2:
	var direction := pos.direction_to(aim) if aim != pos else Vector2.RIGHT
	var tip := pos + direction * length
	if cover.is_finite():
		var distance := (cover - pos).dot(direction)
		if distance > 0.0 and absf(direction.cross(cover - pos)) <= 0.95:
			length = minf(length, maxf(0.01, distance - radius))
			tip = pos + direction * length
	if room.clear(pos, tip):
		return tip
	# Die runde Spitze an der ersten Wand abschneiden, auf etwa 1 cm genau.
	var near := 0.0
	var far := length
	while far - near > 0.01:
		var middle := (near + far) * 0.5
		if room.clear(pos, pos + direction * middle):
			near = middle
		else:
			far = middle
	return pos + direction * maxf(0.01, near - radius)


func recovery_step(target: Vector2, delta: float) -> Vector2:
	# Nach dem Geweihstoß trägt der Schwung den Hirsch bis kurz vor sein
	# ursprüngliches Ziel. Ein unterbrochener Stoß löst keinen Satz aus.
	if _charging:
		var progress := fighter.progress() + delta / fighter.recovery
		var distance := maxf(center.distance_to(aim) - 0.95, 0.0)
		return center.move_toward(aim, distance * smoothstep(0.0, 0.21, progress))
	# Zuerst bleibt Zeit zum Kontern. Nur im letzten Teil der Erholung
	# verlagert die Wache ihren Stand, mit weichem Antritt und Abbremsen.
	var t := fighter.progress()
	var weight := smoothstep(0.54, 0.96, t + delta / fighter.recovery) - smoothstep(0.54, 0.96, t)
	if weight <= 0.0:
		return pos
	var offset := pos - target
	var distance := offset.length()
	if kind == "moth":
		# Nach einem kurzen Gegenangriffsfenster schwenkt der Falter
		# seitlich um die Figur. Die Wegsuche prüft jeden Teilschritt.
		return target + offset.rotated(weight * (0.86 if fighter.follow_up else -0.86))
	if (kind in BLADES or kind in ["dark_wolf", "giant_rat"]) and distance <= fighter.reach + 0.5:
		var angle := 0.78 if kind == "gnome" else 0.54
		return target + offset.rotated(weight * (-angle if fighter.follow_up else angle))
	if kind in BOWS or kind in SPEARS:
		var preferred := 3.2 if kind in BOWS else fighter.reach * 0.9
		var stride := 1.1 if kind in BOWS else 0.65
		return pos + offset.normalized() * clampf(preferred - distance, 0.0, stride * weight)
	return pos


func contains(point: Vector2) -> bool:
	if line:
		var nearest := Geometry2D.get_closest_point_to_segment(point, center, end)
		# Bei maximaler Reichweite können Rundungsfehler an der Kappe
		# den fest anvisierten Punkt um wenige Mikrometer verfehlen.
		var gap := nearest.distance_to(point)
		return gap <= radius or is_equal_approx(gap, radius)
	if kind == "ash_drake" and center != aim:
		var facing := center.direction_to(aim).dot(center.direction_to(point))
		if absf(facing) < 0.45 and point != center:
			return false
	if kind == "moth" and end.distance_to(point) <= radius:
		return true
	var distance := center.distance_to(point)
	return distance >= inner and distance <= radius
