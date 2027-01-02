extends RefCounted

const Afflictions = preload("res://game/afflictions.gd")
const Arena = preload("res://game/arena.gd")
const Menagerie = preload("res://game/menagerie.gd")
const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const Powder = preload("res://game/powder.gd")
const Room = preload("res://game/room.gd")
const Squad = preload("res://game/squad.gd")
const Toll = preload("res://game/toll.gd")
const Wrath = preload("res://game/wrath.gd")
const HERO_SPEED := 5.2
const COUNTER_SPEED := HERO_SPEED * 1.65
const ALERT_DISTANCE := 5.8
const SPAWN_SPACING := 2.4
const HORDE_SPACING := 1.1
const CROWD_SPACING := 1.45
const LARGE_GROUP := 10
const CIRCLE_SPEED := 1.15
const COUNTER_TIME := 0.65
const RUSH_TIME := 3.0
const THROW_DISTANCE := 2.5
const COLLISION_DAMAGE := 8
const WALL_DAMAGE := 12
const STAGGER := 0.4
const DETOURS := [PI / 6, -PI / 6, PI / 3, -PI / 3]

signal container_hit(point: Vector2)

var container := Vector2.INF
var room: Room
var powder: Powder
var hero: Fighter
var last_attacker: Enemy
var enemies: Array[Enemy] = []
var hits: Array[int] = []
var weapon_hit := -1
var weapon_contacts := 0
var effects := Afflictions.new()
var wrath := Wrath.new()
var scored_ids := {}
var streak := 0
var rush_remaining := 0.0
var combo := 0
var holding := false
var steering := false
var _pursuit := PackedVector2Array()
var _hold_time := 0.0
const HOLD_DELAY := 0.18
var _direction := Vector2.ZERO
var target_index := 0
var horde := false
var sentries := false
var ambushed := false
var squad: Squad
var squad_members: Array[Enemy] = []
var active_limit := Menagerie.GROUP_LIMIT
var scripted := false
var road_pending := false
var reserve := 0
var _buried: Array[String] = []
var _staged := false
var extra_attack := false
var arena: Arena
var _arrival := 0.3
var warden: Fighter:
	get:
		return enemies[target_index].fighter
var warden_pos: Vector2:
	get:
		return enemies[target_index].pos
	set(value):
		enemies[target_index].pos = value
var hero_pos := Vector2(-3.7, 2.4)
var alert := false
var attacking := false
var guarding := false
var _perfect_guard := false
var counter_stepped := false
var route := PackedVector2Array()
var toll: Toll
var _next_attacker := 0


func _init(layout := Room.new(), player := Fighter.new(Fighter.HERO)) -> void:
	room = layout
	hero = player
	hero.died.connect(_clear_rush)
	_add_enemy("warden", Vector2(1.25, -3.4))


func setup(kinds: Array, spawn: Vector2, formation: Array = [], posted := false, keep_moving := false) -> void:
	sentries = posted
	extra_attack = false
	ambushed = false
	horde = not formation.is_empty() and not sentries
	reserve = 0
	_staged = false
	_buried.clear()
	_arrival = 0.3
	var coordinated := not horde and not sentries and Squad.matches(kinds)
	assert(kinds.size() == formation.size() if horde or sentries else kinds.size() in [1, 2] or coordinated)
	_next_attacker = 0
	last_attacker = null
	enemies.clear()
	effects = Afflictions.new()
	if not keep_moving:
		wrath = Wrath.new()
		_clear_rush()
		scored_ids.clear()
	else:
		wrath.next_group()
	if not keep_moving:
		release()
	combo = 0
	hits.clear()
	weapon_hit = -1
	weapon_contacts = 0
	target_index = 0
	attacking = false
	guarding = false
	counter_stepped = false
	alert = false
	hero.reset_chain()
	var duet := not horde and kinds == ["cantor", "gnome"]
	for i in kinds.size():
		var point: Vector2 = formation[i] if horde or sentries else _spawn_position(spawn)
		_add_enemy(kinds[i], point, duet and i == 1)
		if sentries:
			enemies[i].waiting = true
			enemies[i].fighter.damaged.connect(_wake.bind(i), CONNECT_ONE_SHOT)
	if duet:
		enemies[1].receive_chant(enemies[0], room)
	squad = Squad.new(enemies[1].pos) if coordinated else null
	squad_members.clear()
	if squad:
		squad_members.assign(enemies)
	toll = null
	if room.hall and room.hall.final_arena and kinds == ["boss"]:
		toll = Toll.new(room)
		warden.damaged.connect(_boss_hit)
		enemies[0].struck.connect(toll.hammer)


func _boss_hit() -> void:
	# Ein Flächentreffer kann den Erzgießer als Nebenziel treffen.
	toll.damaged(enemies[0].fighter)


func chant_target() -> Enemy:
	return Enemy.chant_target(enemies)


func alert_group() -> void:
	# Einzelne Posten reagieren auf Treffer, nicht schon auf den Beginn eines Zaubers.
	if not sentries:
		alert = true


func _wake(index: int) -> void:
	var foe := enemies[index]
	if not foe.waiting:
		return
	foe.waiting = false
	alert = true
	if not attacking and enemies[target_index].waiting and foe.fighter.hp > 0:
		target_index = index


func _add_enemy(kind: String, spawn: Vector2, from_reserve := false) -> void:
	var enemy := Enemy.new(kind, spawn, horde or from_reserve)
	if enemy.creature and (horde or from_reserve):
		# Sofort sichtbar, aber kein Angriff im Takt des Erscheinens.
		enemy.stagger = 0.25
	if kind == "dark_wolf":
		enemy.flank = 1 if enemies.size() % 2 else -1
	elif horde and kind == "skeleton_sword":
		enemy.flank = enemies.size() % 3 - 1
	elif horde and room.reach and kind not in Enemy.BOWS:
		enemy.flank = (enemies.size() + 1) % 3 - 1
	enemy.fighter.died.connect(_enemy_defeated.bind(enemies.size()))
	enemies.append(enemy)


func start_patrol(kinds: Array, points: Array[Vector2]) -> void:
	setup(kinds.slice(0, points.size()), Vector2.ZERO, points, false, true)
	for foe in enemies:
		foe.emergence = 0.32
	alert = true


static func posted_count(total: int) -> int:
	return roundi(total * 0.7)


func deploy(company: Array[String]) -> void:
	# Die erste Reihe zählt mit. Die übrigen Plätze bleiben auch nach einem
	# Flächentreffer oder einem zusätzlichen Eckhinterhalt fest vergeben.
	var total := enemies.size() + company.size()
	var posted := posted_count(total)
	_staged = total >= LARGE_GROUP
	if _staged:
		posted = Menagerie.group_size(posted)
		active_limit = posted
	var waiting := posted - enemies.size()
	# Einzelne Begleiter am Tor ändern weder die Knochenmodelle noch die
	# Kampfweise der regulären Wache.
	horde = total >= 6
	# Räume die Treppe frei und verteile die Wachen auf mehrere Ringe.
	var placed := 0
	var forward := waiting
	if not room.hall.screens.is_empty() and waiting > 6:
		forward = ceili(waiting * 0.6)
	for i in 96:
		if placed == forward:
			break
		var point := hero_pos + Vector2.UP.rotated(i * 11 * TAU / 32) * (8.5 + 2.2 * floori(i / 32.0))
		if room.hall.gate.has_area() and point.distance_to(room.hall.gate.get_center()) < 8.5:
			continue
		if not room.can_step(hero_pos, point) or room.hall.floor_height(point) > 0.0:
			continue
		if enemies.any(func(foe): return foe.pos.distance_to(point) < 1.8):
			continue
		_add_enemy(company[placed], point, true)
		placed += 1
	if forward < waiting:
		# Die hintere Reihe bewacht die Seitengänge. Die Kurven staffeln
		# ihre Ankunft, ohne eine zweite Welle oder neue Gegner zu erzeugen.
		for i in 96:
			if placed == waiting:
				break
			var axis := Vector2.UP.rotated(i * 11 * TAU / 32)
			var point := axis * room.bounds.end * (0.73 + 0.09 * floori(i / 32.0))
			if not room.walkable(point) or room.hall.floor_height(point) > 0.0:
				continue
			if point.distance_to(hero_pos) < 8.5 or enemies.any(func(foe): return foe.pos.distance_to(point) < 2):
				continue
			if not room.path(point, hero_pos).is_empty():
				_add_enemy(company[placed], point)
				placed += 1
	# Bei wenig Sicht am Hallenrand auch erreichbare Plätze hinter Deckung nutzen.
	for i in range(placed, waiting):
		_add_enemy(company[i], _spawn_position(Vector2.ZERO), true)
	_buried = company.slice(waiting)
	reserve = _buried.size()


func ambush(kinds: Array, origin: Vector2, standalone: bool) -> bool:
	var points := _ambush_points(origin, kinds.size())
	if points.is_empty():
		return false
	if standalone:
		setup(kinds.slice(0, points.size()), Vector2.ZERO, points)
	else:
		# Behalte Ziel, Angriffsphase und die Indizes bereits fliegender Zauber.
		var first := enemies.size()
		for i in points.size():
			_add_enemy(kinds[i], points[i], true)
		if warden.hp == 0 or (not attacking and enemies[target_index].waiting):
			target_index = first
	for i in points.size():
		var foe := enemies[-1 - i]
		foe.from_corner = true
	ambushed = true
	alert = true
	return true


func _ambush_points(origin: Vector2, count: int) -> Array[Vector2]:
	# Zuerst weiter in die Ecke, dann abwechselnd auf beiden Flanken
	# suchen. Eine freie Laufbahn schließt auch Wasser und Säulen aus.
	var center := room.bounds.get_center()
	var corner := center + (origin - center).sign() * room.bounds.size * 0.5
	var axis := origin.direction_to(corner)
	var points: Array[Vector2] = []
	for radius: float in [3.2, 2.6, 4.1]:
		for i in 16:
			var angle := ceili(i * 0.5) * TAU / 16 * (1 if i % 2 else -1)
			var point := origin + axis.rotated(angle) * radius
			if point.distance_to(hero_pos) < 2.5 or not room.can_step(origin, point) or not _spaced(null, point):
				continue
			if points.any(func(other: Vector2): return other.distance_to(point) < HORDE_SPACING):
				continue
			points.append(point)
			if points.size() == count:
				return points
	return points


func _spawn_position(spawn: Vector2) -> Vector2:
	# Zuerst quer zur Blickrichtung suchen, damit beide Ziele anklickbar bleiben.
	var side := hero_pos.direction_to(spawn).orthogonal() if spawn != hero_pos else Vector2.RIGHT
	for ring in ceili(room.bounds.size.length() / SPAWN_SPACING):
		for i in (1 if ring == 0 else 12):
			var point := spawn + side.rotated(i * TAU / 12) * (ring * SPAWN_SPACING)
			if hero_pos.distance_to(point) <= ALERT_DISTANCE or not room.walkable(point):
				continue
			if enemies.any(func(foe: Enemy): return foe.pos.distance_to(point) < 2):
				continue
			if not room.path(hero_pos, point).is_empty():
				return point
	push_error("Kein erreichbarer Startpunkt für Gegner gefunden.")
	return spawn


func rush_bonus() -> int:
	return 30 if streak >= 10 else (15 if streak >= 5 else 0)


func _clear_rush() -> void:
	streak = 0
	rush_remaining = 0.0
	wrath.reset_bonus(hero.hp == 0)


func _enemy_defeated(slot: int) -> void:
	var foe := enemies[slot]
	var key := Vector2i(foe.pack, foe.serial)
	var scored := not foe.revived and (foe.serial == -1 or not scored_ids.has(key))
	if scored and foe.serial != -1:
		scored_ids[key] = true
	if hero.hp > 0 and scored:
		streak += 1
		rush_remaining = RUSH_TIME
		wrath.record(streak, hero_pos)
	if ambushed:
		ambushed = enemies.any(func(foe: Enemy): return foe.from_corner and foe.fighter.hp > 0)
	if warden.hp > 0:
		return
	retarget()


func retarget() -> void:
	hero.cancel_attack()
	guarding = false
	attacking = false
	alert = pending_groups()
	var nearest := INF
	for i in enemies.size():
		var distance := enemies[i].pos.distance_squared_to(hero_pos)
		if enemies[i].fighter.hp > 0 and distance < nearest:
			nearest = distance
			target_index = i
			alert = true
	if not alert:
		effects = Afflictions.new()
		if not room.reach:
			_clear_rush()


func living() -> int:
	var count := 0
	for foe in enemies:
		if foe.fighter.hp:
			count += 1
	return count


func pending_groups() -> bool:
	return road_pending or reserve > 0


func finished() -> bool:
	return hero.hp == 0 or warden.hp == 0


func move_to(goal: Vector2) -> bool:
	if hero.hp == 0:
		return false
	var path := room.path(hero_pos, goal)
	if path.is_empty():
		return false
	stop_actions()
	route = path
	return true


func hold(direction: Vector2) -> void:
	holding = true
	_direction = direction.normalized()


func steer(point: Vector2, delta: float) -> void:
	if not steering or hero.hp == 0:
		return
	_hold_time += delta
	if _hold_time < HOLD_DELAY or guarding or hero.counter:
		return
	var valid := point.is_finite() and room.walkable(point)
	hold(point - hero_pos if valid else Vector2.ZERO)
	if attacking and _on_course(warden_pos):
		return
	if attacking:
		hero.cancel_attack()
		attacking = false
	if not valid:
		route.clear()
	elif route.is_empty() or route[-1].distance_to(point) > 0.08:
		route = room.path(hero_pos, point)


func _on_course(point: Vector2) -> bool:
	var offset := point - hero_pos
	return (offset.dot(_direction) >= 0.0 and _direction != Vector2.ZERO
		and absf(offset.cross(_direction)) <= maxf(1.0, hero.reach * 0.75)
		and offset.length() <= hero.reach + 1.0 and room.clear(hero_pos, point))


func release() -> void:
	if steering and holding:
		route.clear()
		if not guarding and not hero.counter:
			hero.cancel_attack()
			attacking = false
	steering = false
	_hold_time = 0.0
	holding = false
	hero.sequence = 0


func _continue_chain() -> void:
	var best := INF
	var next := -1
	for i in enemies.size():
		var foe := enemies[i]
		if foe.fighter.hp == 0 or foe.waiting:
			continue
		if steering and not _on_course(foe.pos):
			continue
		var offset := Room.Bridge.flat(foe.pos) - Room.Bridge.flat(hero_pos)
		var distance := offset.length()
		var preference := offset.normalized().dot(_direction) * 1.5
		# Nur Kandidaten mit günstiger Luftlinie brauchen die teurere Wegsuche.
		if distance - preference >= best:
			continue
		if not (hero.in_reach(hero_pos.distance_to(foe.pos)) and room.clear(hero_pos, foe.pos)):
			var path := room.path(hero_pos, foe.pos)
			if path.is_empty():
				continue
			distance = 0.0
			var previous := hero_pos
			for point in path:
				distance += Room.Bridge.flat(previous).distance_to(Room.Bridge.flat(point))
				previous = point
		var score := distance - preference
		if score < best:
			best = score
			next = i
	if next >= 0:
		attack(next)


func attack(index := -1) -> void:
	if finished():
		return
	if container.is_finite():
		stop_actions()
	if index != -1 and index != target_index:
		if index < 0 or index >= enemies.size() or enemies[index].fighter.hp == 0:
			return
		hero.cancel_attack()
		guarding = false
		target_index = index
	route.clear()
	attacking = true


func stop_actions() -> void:
	_pursuit.clear()
	container = Vector2.INF
	hero.cancel_attack()
	guarding = false
	attacking = false
	route.clear()
	release()


func parry_target() -> int:
	if finished() or guarding or effects.jammed > 0.0:
		return -1
	var next := -1
	var soonest := INF
	for i in enemies.size():
		var foe := enemies[i]
		if foe.parryable() and not foe.parry_attempted and foe.threatens(hero_pos, room):
			var remaining := foe.time_to_hit()
			if remaining < soonest:
				soonest = remaining
				next = i
	return next


func parry() -> bool:
	var index := parry_target()
	if index < 0:
		return false
	var foe := enemies[index]
	foe.parry_attempted = true
	if not foe.parry_open():
		return false
	attack(index)
	hero.cancel_attack()
	guarding = true
	_perfect_guard = foe.parry_open(Enemy.PERFECT_WINDOW)
	return true


func ring() -> bool:
	return hero.hp > 0 and wrath.ring(hero_pos)


func reflecting() -> bool:
	return hero.counter and enemies[target_index].kind in Enemy.BOWS


func advance(delta: float) -> void:
	last_attacker = null
	hits.clear()
	weapon_hit = -1
	weapon_contacts = 0
	counter_stepped = false
	if warden.hp > 0 and hero.hp > 0:
		effects.advance(delta, hero)
	if hero.hp == 0:
		return
	var ringing := toll and toll.busy()
	if streak > 0:
		rush_remaining -= delta
		# Bei exakt drei Sekunden zählt ein Sieg in diesem Takt noch zur Serie.
		if rush_remaining < -0.000001:
			_clear_rush()
	wrath.advance(delta, enemies)
	if guarding and warden.phase != Fighter.Phase.WINDUP:
		guarding = false
	if holding and not attacking and warden.hp > 0:
		_continue_chain()
	var available := delta
	var speed := HERO_SPEED * hero.pace * effects.pace()
	if attacking and not guarding:
		var countering := hero.counter and hero.phase == Fighter.Phase.IDLE
		_approach_target((COUNTER_SPEED if countering else speed) * delta)
	elif not route.is_empty() and speed > 0.0:
		available = _follow(route, speed * delta) / speed

	var smashing := container.is_finite()
	if smashing:
		_swing_at_container(delta, available)
	if warden.hp == 0:
		if not smashing:
			hero.advance(delta, warden, INF, false)
		if reserve > 0 and pending_groups():
			_reinforce(delta)
		return

	if not toll or not toll.busy():
		_prepare_enemies(delta)
	if not smashing:
		_advance_strike(delta)
	for enemy in enemies:
		var defended := guarding and enemy.fighter == warden
		var remaining := (1.0 - warden.progress()) * warden.windup if defended else 0.0
		var hp := hero.hp
		if enemy.advance_attack(delta, hero, hero_pos, room, defended):
			if enemy.kind == "ore_beetle":
				effects.jammed = 2.5
			# Auch wenn der Kontakt zwischen zwei Physiktakten liegt, beginnt
			# der Konter direkt am Trefferzeitpunkt.
			var rest := maxf(0.0, delta - remaining)
			hero.prepare_counter(_perfect_guard)
			_approach_target(rest * COUNTER_SPEED)
			_advance_strike(rest)
		elif enemy.creature and hero.hp < hp and hero.hp > 0:
			var pushed := effects.impact(enemy, enemies, hero_pos, room)
			if pushed != hero_pos:
				hero_pos = pushed
				if not route.is_empty():
					route = room.path(hero_pos, route[-1])
		if hero.hp < hp:
			last_attacker = enemy
		if defended and enemy.fighter.phase != Fighter.Phase.WINDUP:
			guarding = false
	if ringing and warden.hp > 0:
		toll.advance(delta, hero, hero_pos)
	if hero.hp == 0:
		release()


func _swing_at_container(delta: float, available: float) -> void:
	# Auch nach der letzten Wache gelten Ausholzeit und Erholung der angelegten Waffe.
	if hero.phase == Fighter.Phase.RECOVERY:
		available = minf(available, hero.advance_attack(delta, warden, false))
	if not route.is_empty() or hero.phase == Fighter.Phase.RECOVERY:
		return
	if hero.phase == Fighter.Phase.IDLE:
		if hero_pos.distance_to(container) > hero.reach + 0.35:
			container = Vector2.INF
			return
		combo = 0
		hero.begin_attack()
	hero.advance_attack(available, warden, false)
	if hero.phase != Fighter.Phase.WINDUP:
		var point := container
		container = Vector2.INF
		container_hit.emit(point)


func _can_hit() -> bool:
	return (reflecting() or hero.in_reach(hero_pos.distance_to(warden_pos))) and room.clear(hero_pos, warden_pos)


func _advance_strike(delta: float) -> void:
	if hero.phase == Fighter.Phase.RECOVERY:
		delta = hero.advance_attack(delta, warden, false)
		if hero.phase != Fighter.Phase.IDLE or not attacking or guarding or not _can_hit():
			return
		_approach_target(0.0)
	if hero.counter and hero.phase == Fighter.Phase.WINDUP and not reflecting():
		var point := _counter_step(delta)
		if not point.is_equal_approx(hero_pos) and _can_counter_step(point):
			hero_pos = point
			counter_stepped = true
	# Das Todessignal kann schon beim ersten Treffer das Ziel wechseln.
	var primary := target_index
	var target := warden
	var before := target.hp
	var ward := chant_target()
	var reflected := reflecting()
	var finisher := combo == 4 and not hero.counter
	var power := hero.strike_power(finisher)
	var victim := enemies[primary]
	hero.advance_attack(delta, target, _can_hit(), finisher, victim.blade_factor(hero_pos), hero_pos)
	if target.hp == before:
		return
	hits.append(primary)
	_blade_contact(victim)
	if not reflected:
		weapon_hit = primary
		weapon_contacts = 1
	if holding and combo > 0:
		hero.sequence = combo % 4
	if reflected or hero.technique == Loot.Move.LUNGE:
		return
	var axis := hero_pos.direction_to(enemies[primary].pos)
	for i in enemies.size():
		var foe := enemies[i]
		if i == primary or foe.fighter.hp == 0:
			continue
		if _swept(axis, foe.pos - hero_pos) and room.clear(hero_pos, foe.pos):
			var loss := ceili(power * foe.blade_factor(hero_pos))
			if foe.fighter.take_damage(loss, foe == ward, hero_pos, &"weapon") > 0:
				hits.append(i)
				weapon_contacts += 1
				_blade_contact(foe)
	if finisher:
		if hero.technique == Loot.Move.SWEEP:
			hurl(true)
		elif hero.technique == Loot.Move.LEAP:
			for i in hits:
				enemies[i].stagger_for(STAGGER)


func _blade_contact(foe: Enemy) -> void:
	if not foe.creature:
		return
	effects.release(foe)
	foe.mirror = false
	if foe.kind in ["plague_reeve", "thorn_widow", "wick_mother"]:
		foe.fighter.interrupt()


func strike_radius() -> float:
	return hero.reach + (0.75 if combo == 4 and hero.circle else 0.0)


func _swept(axis: Vector2, offset: Vector2) -> bool:
	if offset.length() > strike_radius() and not hero.in_reach(offset.length()):
		return false
	if combo == 4 and hero.technique == Loot.Move.THRUST:
		return axis.dot(offset) > 0 and absf(axis.cross(offset)) <= Room.RADIUS
	if combo >= 3 or hero.circle or hero.technique == Loot.Move.LEAP:
		return true
	if axis.dot(offset) < 0:
		return false
	return hero.technique != Loot.Move.THRUST or absf(axis.cross(offset)) <= Room.RADIUS


func _can_counter_step(point: Vector2) -> bool:
	# Bei Platzmangel trifft die Waffe aus dem Stand. Nie hinter eine
	# Säule gleiten oder einen zweiten Gegner durchqueren.
	if not room.can_step(hero_pos, point) or not room.clear(point, warden_pos):
		return false
	for other in enemies:
		if other.fighter == warden or other.fighter.hp == 0:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(other.pos, hero_pos, point)
		if other.pos.distance_to(nearest) < Room.RADIUS * 2.0:
			return false
	return true


func _counter_step(delta: float) -> Vector2:
	var t := hero.progress()
	var weight := smoothstep(0.0, 1.0, t + delta / hero.windup) - smoothstep(0.0, 1.0, t)
	var offset := hero_pos - warden_pos
	match hero.technique:
		Loot.Move.LEAP:
			return hero_pos.move_toward(warden_pos, minf(0.58 * weight, maxf(0.0, offset.length() - 0.9)))
		Loot.Move.THRUST:
			var room_for_step := maxf(0.0, hero.reach - 0.05 - offset.length())
			return hero_pos + offset.normalized() * minf(0.68 * weight, room_for_step)
	# Drehen um das Ziel hält den Klingenabstand auch im engen Duell.
	var angle := -0.34
	if hero.technique == Loot.Move.LUNGE:
		angle = -0.68
	elif hero.technique == Loot.Move.SWEEP:
		angle = 0.39
	return warden_pos + offset.rotated(angle * weight)


func _approach_target(step: float) -> void:
	# Die Erholung begrenzt die Schlagfolge. Die Verfolgung kann sofort weitergehen.
	if hero.phase == Fighter.Phase.WINDUP:
		return
	if not _can_hit():
		# Bei zwei gleich langen Wegen um eine Mauer nicht an jeder
		# Rastergrenze die Seite wechseln. Ein freier Weg hat immer Vorrang.
		if (_pursuit.is_empty() or _pursuit[-1] != warden_pos or room.can_step(hero_pos, warden_pos)
				or not room.can_step(hero_pos, _pursuit[0])):
			_pursuit = room.path(hero_pos, warden_pos)
		_follow(_pursuit, step)
	elif hero.begin_attack(1.0 if hero.counter else 1.0 + rush_bonus() * 0.01):
		combo = hero.sequence + 1 if holding and not hero.counter else 0
		if combo > 0:
			hero.follow_up = combo % 2 == 0


func _can_pair(lead: Enemy, other: Enemy) -> bool:
	if not other.parryable() or other.kind in Enemy.BOWS or other.chief or not other.resonance.is_empty():
		return false
	var delay := other.fighter.windup - lead.time_to_hit()
	if delay < COUNTER_TIME and not is_equal_approx(delay, COUNTER_TIME):
		return false
	# Der zweite Nahkämpfer darf erst binden, wenn ein Schritt aus beiden
	# Warnflächen führt. Seine volle Reichweite schließt auch die Speerspitze ein.
	for i in 12:
		var escape := hero_pos + Vector2.from_angle(i * TAU / 12) * 1.65
		if not lead.contains(escape) and other.pos.distance_to(escape) > other.fighter.reach \
				and room.can_step(hero_pos, escape):
			return true
	return false


func _prepare_enemies(delta: float) -> void:
	var can_attack := not extra_attack
	var pair := horde and not scripted and not extra_attack and (
		room.reach != null or (arena != null and arena.wave >= Arena.PRESSURE_WAVE))
	var lead: Enemy
	var count := 0
	if room.reach:
		for enemy in enemies:
			if enemy.chief and enemy.chief.remaining > 0:
				can_attack = false
				pair = false
				break
	for i in enemies.size():
		var enemy := enemies[i]
		if enemy.fighter.hp == 0:
			continue
		var distance := hero_pos.distance_to(enemy.pos)
		if enemy.waiting:
			var close := distance <= ALERT_DISTANCE or is_equal_approx(distance, ALERT_DISTANCE)
			if close and room.clear(hero_pos, enemy.pos):
				_wake(i)
		elif distance <= ALERT_DISTANCE:
			alert = true
		if not enemy.waiting and enemy.emergence <= 0.0:
			count += 1
		if enemy.aftershock > 0.0:
			can_attack = false
			pair = false
		var recovering := (horde or squad) and enemy.fighter.phase == Fighter.Phase.RECOVERY \
			and enemy.fighter.progress() * enemy.fighter.recovery < COUNTER_TIME
		if enemy.fighter.phase == Fighter.Phase.WINDUP or recovering:
			can_attack = false
			if lead or enemy.volley or enemy.kind in Enemy.BOWS or enemy.chief \
					or not enemy.parryable() or not enemy.resonance.is_empty():
				pair = false
			lead = enemy
	if not pair or count < 8:
		lead = null
	if not alert:
		return
	if reserve > 0:
		_reinforce(delta)
	var first := _next_attacker
	for offset in enemies.size():
		var index := (first + offset) % enemies.size()
		var enemy := enemies[index]
		if enemy.fighter.hp == 0 or enemy.waiting or enemy.stationary:
			continue
		if enemy.stagger > 0.0:
			enemy.stagger = move_toward(enemy.stagger, 0.0, delta)
			if enemy.stagger == 0.0:
				enemy.launched_from = Vector2.INF
			continue
		enemy.circling = false
		enemy.leap = maxf(0.0, enemy.leap - delta)
		if enemy.emergence > 0.0:
			enemy.emergence = maxf(0.0, enemy.emergence - delta)
			continue
		if enemy.fighter.phase == Fighter.Phase.RECOVERY:
			var step := enemy.recovery_step(hero_pos, delta)
			if step != enemy.pos and _spaced(enemy, step) and room.can_step(enemy.pos, step):
				enemy.pos = step
		if enemy.fighter.hp == 0 or enemy.fighter.phase != Fighter.Phase.IDLE:
			continue
		if enemy.echo.is_finite():
			_follow_echo(enemy, delta)
			continue
		if horde:
			if enemy.kind == "troll":
				_clear_lane(enemy, delta)
			if _rush(enemy, delta):
				continue
		var gap := enemy.pos.distance_to(hero_pos)
		if room.reach and enemy.kind in Enemy.BOWS:
			gap = Room.Bridge.flat(enemy.pos).distance_to(Room.Bridge.flat(hero_pos))
		if gap > enemy.fighter.reach or not room.clear(enemy.pos, hero_pos):
			enemy.pos = _pursue(enemy, delta)
		elif can_attack or (lead and _can_pair(lead, enemy)):
			var goal := hero_pos if route.is_empty() else route[0]
			if attacking and hero.phase == Fighter.Phase.IDLE and room.clear(hero_pos, warden_pos):
				goal = warden_pos
			enemy.begin_attack(hero_pos, goal, room)
			if horde and enemy.kind in Enemy.BOWS:
				_volley(enemy)
			elif squad and not enemy.from_corner:
				squad.support(enemy, squad_members, hero_pos, room)
			can_attack = false
			lead = null
			# Die Erholung der Knochenwache endet knapp vor dem Nachschlag.
			# Danach darf der Gnom zuerst angreifen, wenn er nah genug ist.
			if horde or squad or not enemy.resonance.is_empty():
				_next_attacker = (index + 1) % enemies.size()
		elif horde and enemy.kind not in Enemy.BOWS:
			_circle(enemy, index, delta)


func _circle(enemy: Enemy, index: int, delta: float) -> void:
	# Nahkämpfer suchen seitlich Platz. Schützen halten ihre freie Schussposition.
	# Eine feste Seite pro Wache verhindert Pendeln bei blockiertem Weg.
	if enemy.waypoint.is_finite():
		# Nach dem Anlaufen erst zum Stand kommen, dann seitlich eindrehen.
		enemy.waypoint = Vector2.INF
		return
	var offset := enemy.pos - hero_pos
	var side := 1.0 if index % 2 else -1.0
	var angle := side * CIRCLE_SPEED * delta / maxf(offset.length(), HORDE_SPACING)
	var next := hero_pos + offset.rotated(angle)
	if _spaced(enemy, next) and room.can_step(enemy.pos, next) and room.clear(next, hero_pos):
		enemy.pos = next
		enemy.circling = true


func _volley(lead: Enemy) -> void:
	for other in enemies:
		if other == lead or other.kind != lead.kind or other.fighter.hp == 0 or other.emergence > 0 or other.stagger > 0.0:
			continue
		if other.fighter.phase != Fighter.Phase.IDLE or other.pos.distance_to(hero_pos) > other.fighter.reach:
			continue
		# Eine freie Seite behalten. Die zweite Bahn deckt nur eine Flanke ab.
		var side := other.pos.direction_to(hero_pos).orthogonal()
		if side.dot(lead.pos - other.pos) > 0:
			side = -side
		var aim := hero_pos + side * 1.4
		var escape := hero_pos - side * 1.1
		if (other.pos.distance_to(hero_pos) > 1.4 and room.clear(other.pos, aim)
				and not lead.contains(escape) and room.can_step(hero_pos, escape)):
			other.begin_attack(aim, aim, room)
			other.volley = true
			return


func _rush(enemy: Enemy, delta: float) -> bool:
	if enemy.rushed or enemy.kind not in ["gnome", "vampire"]:
		return false
	var distance := enemy.pos.distance_to(hero_pos)
	var reach := 1.4 if enemy.kind == "vampire" else 0.86
	if distance > 4.8 or distance <= reach or not room.can_step(enemy.pos, hero_pos):
		return false
	var step := minf(8.5 * delta, distance - reach)
	var point := enemy.pos.move_toward(hero_pos, step)
	if not _spaced(enemy, point):
		enemy.rushed = true
		return false
	if enemy.leap <= 0.0:
		enemy.leap = 0.36
	enemy.pos = point
	enemy.rushed = distance - step <= reach + 0.001 or enemy.leap <= delta
	return true


func _clear_lane(troll: Enemy, delta: float) -> void:
	var axis := troll.pos.direction_to(hero_pos)
	for other in enemies:
		var offset := other.pos - troll.pos
		if other.fighter.hp == 0 or other.fighter.phase != Fighter.Phase.IDLE or other.kind == "troll":
			continue
		if offset.length() >= 2.0 or axis.dot(offset) <= 0:
			continue
		var side := axis.orthogonal()
		var point := other.pos + side * (1 if side.dot(offset) >= 0 else -1) * 4.0 * delta
		if room.can_step(other.pos, point) and _spaced(other, point):
			other.pos = point


func _reinforce(delta: float) -> void:
	if arena:
		arena.reinforce(self, delta)
		return
	var batch := mini(Menagerie.BATCH, reserve) if _staged else reserve
	if _staged and living() + batch > active_limit:
		return
	_arrival -= delta
	if _arrival > 0.0:
		return
	for _slot in batch:
		var sent := _buried.size() - reserve
		var point := _arrival_point(_entrance(sent))
		if not point.is_finite():
			_arrival = 0.3
			return
		_add_enemy(_buried[sent], point, true)
		if warden.hp == 0:
			target_index = enemies.size() - 1
		enemies.back().emergence = 0.32
		reserve -= 1
		if not _staged:
			_arrival += 0.09
			if _arrival > 0.0:
				break
	if _staged:
		_arrival = 0.65


func _entrance(sent: int) -> Vector2:
	if _staged:
		# Ein Trupp pro Zugang, reihum von den vier Seiten der Halle.
		var lane := floori(float(sent) / Menagerie.BATCH) % 4
		var across := (sent % Menagerie.BATCH) * 3.0 - 4.5
		return Vector2(-14, across).rotated(-lane * PI * 0.5)
	var side := 1 if reserve % 2 == 0 else -1
	if _buried[sent] in Menagerie.KINDS:
		return hero_pos + Vector2.UP.rotated(side * (0.32 + (reserve % 8) * 0.28)) * 6.4
	if reserve % 3 == 0:
		return Vector2(side * (1.0 + reserve % 7), -8.0)
	return Vector2(9.5 * side, -5.0 + (reserve % 11))


func _arrival_point(origin: Vector2) -> Vector2:
	var minimum := 4.5 if _staged else 3.0
	for i in 72:
		var point := origin + Vector2.RIGHT.rotated(i * 2.4) * sqrt(i) * 0.9
		if i >= 48:
			# Am Hallenrand kann die ganze Suchspirale draußen liegen.
			point = hero_pos + Vector2.RIGHT.rotated(i * TAU / 24) * 5.0
		if point.distance_to(hero_pos) < minimum or not room.walkable(point) or not _spaced(null, point):
			continue
		if not room.path(point, hero_pos).is_empty():
			return point
	return Vector2.INF


func _follow_echo(enemy: Enemy, delta: float) -> void:
	# Läuft die Täuschung im Takt aus, gehört der Rest des Wegs schon der Figur.
	var time := minf(delta, enemy.echo_remaining)
	enemy.pos = _pursue(enemy, time)
	if enemy.pos.is_equal_approx(enemy.echo) or time >= enemy.echo_remaining:
		enemy.echo = Vector2.INF
		if delta > time and enemy.pos.distance_to(hero_pos) > enemy.fighter.reach:
			enemy.pos = _pursue(enemy, delta - time)


func _pursue(enemy: Enemy, delta: float) -> Vector2:
	# Weit entfernte Verfolger behalten Tempo und Wegpunkt. Sie müssen die
	# Sicht zum bewegten Ziel nur fünfmal in der Sekunde neu berechnen.
	if room.reach and enemy.pos.distance_squared_to(hero_pos) > 400:
		enemy.chase_time += delta
		if enemy.chase_time < 0.2:
			return enemy.pos
		delta = enemy.chase_time
	enemy.chase_time = 0.0
	var speed: float = Enemy.SPEED[enemy.kind]
	if enemy.kind == "giant_rat" and effects.scent > 0.0:
		speed *= 1.45
	var goal := enemy.echo if enemy.echo.is_finite() else hero_pos
	if squad and not enemy.from_corner and not enemy.echo.is_finite():
		goal = squad.goal(enemy, squad_members, hero_pos, room)
		if enemy.pos.is_equal_approx(goal):
			return enemy.pos
	# Bei freier Bahn direkt laufen. Eine Ecke bleibt gültig, solange sie
	# nach einem Ausweichschritt noch erreichbar ist.
	if room.reach and Room.Bridge.join(enemy.pos, goal):
		return goal
	if room.can_step(enemy.pos, goal):
		enemy.waypoint = goal
		if not enemy.echo.is_finite() and enemy.flank != 0 and enemy.pos.distance_to(goal) > 2.5:
			var arc := enemy.pos.direction_to(goal).rotated(enemy.flank * 0.46)
			var around := enemy.pos + arc * minf(speed * delta, 1.0)
			if room.can_step(enemy.pos, around) and room.can_step(around, goal):
				enemy.waypoint = around
	elif (not enemy.waypoint.is_finite() or enemy.pos.is_equal_approx(enemy.waypoint)
			or not room.can_step(enemy.pos, enemy.waypoint)):
		var path := room.path(enemy.pos, goal)
		if path.is_empty():
			return enemy.pos
		enemy.waypoint = path[0]
	if room.reach and Room.Bridge.join(enemy.pos, enemy.waypoint):
		return enemy.waypoint
	var point := enemy.pos.move_toward(enemy.waypoint, speed * delta)
	if (not horde and not squad and not ambushed) or _spaced(enemy, point):
		return point
	# Nur schräg nach vorn ausweichen. Reine Seitenschritte führen im
	# Gedränge zu einem ständigen Richtungswechsel auf der Stelle.
	var step := point - enemy.pos
	if point == enemy.waypoint or point.distance_squared_to(enemy.waypoint) < 0.04:
		enemy.waypoint = Vector2.INF
		return enemy.pos
	for angle in DETOURS:
		var next := enemy.pos + step.rotated(angle)
		if _spaced(enemy, next) and room.walkable(next) and room.clear(enemy.pos, next):
			return next
	# Nur neu planen, wenn die blockierte Ecke vom Ziel wegführt.
	if step.dot(goal - enemy.pos) < 0:
		enemy.waypoint = Vector2.INF
	return enemy.pos


# Die Trefferliste wächst erst nach dem direkten Schaden. So kann auch der
# letzte Hieb ein Skelett schleudern, ohne die zweite Reihe direkt zu treffen.
func hurl(axes := false) -> void:
	var moved := {}
	var ordinary: Array[int] = []
	for index in hits.duplicate():
		var foe := enemies[index]
		if not foe.movable():
			continue
		if axes or foe.kind.begins_with("skeleton_"):
			_launch(index, hero_pos.direction_to(foe.pos), THROW_DISTANCE, 2, moved)
		else:
			ordinary.append(index)
	push_wave(ordinary.filter(func(i): return not moved.has(i)))


func _launch(index: int, axis: Vector2, distance: float, remaining: int, moved: Dictionary) -> void:
	if moved.has(index) or axis.is_zero_approx():
		return
	moved[index] = true
	var foe := enemies[index]
	foe.launched_from = foe.pos
	foe.hit_wall = false
	foe.stagger_for(STAGGER)
	if not hits.has(index):
		hits.append(index)
	# Feste räumliche Schritte halten die Flugbahn unabhängig vom Bildtakt.
	var steps := ceili(distance / 0.05)
	for step in steps:
		var next := foe.pos + axis * (distance / steps)
		if not room.can_step(foe.pos, next):
			if room.hall:
				for gap in room.hall.gaps:
					if gap.grow(Room.RADIUS + 0.001).has_point(next):
						return
			foe.hit_wall = true
			foe.fighter.take_damage(WALL_DAMAGE, foe.fighter.is_protected(), foe.launched_from, &"wall")
			return
		for i in enemies.size():
			var other := enemies[i]
			if i == index or other.fighter.hp == 0 or next.distance_to(other.pos) >= Room.RADIUS * 2:
				continue
			if remaining > 0 and not moved.has(i) and other.movable() and room.clear(foe.pos, other.pos):
				other.fighter.take_damage(COLLISION_DAMAGE, other.fighter.is_protected(), foe.pos, &"collision")
				_launch(i, axis, distance * 0.65, remaining - 1, moved)
			return
		foe.pos = next


func push_wave(indices: Array[int], center := Vector2.INF, distance := 0.9) -> void:
	if center == Vector2.INF:
		center = hero_pos
	# Zuerst Platz in der hinteren Reihe schaffen. Die Trefferreihenfolge bleibt erhalten.
	var order := indices.duplicate()
	order.sort_custom(func(a: int, b: int):
		return enemies[a].pos.distance_squared_to(center) > enemies[b].pos.distance_squared_to(center))
	for i in order:
		var foe := enemies[i]
		if foe.stationary or foe.kind in ["bell_golem", "root_elder"]:
			continue
		# Längere Stöße brechen vor Hindernissen oder einer weiteren Figur ab.
		var steps := ceili(distance / 0.25) if distance > HORDE_SPACING else 1
		var step := center.direction_to(foe.pos) * (distance / steps)
		for j in steps:
			var next := foe.pos + step
			if not room.can_step(foe.pos, next) or not _spaced(foe, next):
				break
			foe.pos = next


func _spaced(enemy: Enemy, point: Vector2) -> bool:
	var spacing := HORDE_SPACING
	if horde and enemies.size() >= LARGE_GROUP:
		spacing = CROWD_SPACING
	for other in enemies:
		if other == enemy or not other.fighter.hp:
			continue
		var gap := point.distance_squared_to(other.pos)
		# Nach einem Stoß können sich zwei Wachen schon zu nahe stehen.
		if gap < spacing * spacing and (not enemy or gap <= enemy.pos.distance_squared_to(other.pos)):
			return false
	return true


# Die restliche Strecke bestimmt, wie viel Zeit nach dem letzten Schritt noch bleibt.
func _follow(path: PackedVector2Array, remaining: float) -> float:
	while remaining > 0.0 and not path.is_empty():
		if room.reach and Room.Bridge.join(hero_pos, path[0]):
			hero_pos = path[0]
			path.remove_at(0)
			continue
		var length := hero_pos.distance_to(path[0])
		hero_pos = hero_pos.move_toward(path[0], remaining)
		remaining -= length
		if hero_pos == path[0]:
			path.remove_at(0)
	return maxf(remaining, 0.0)
