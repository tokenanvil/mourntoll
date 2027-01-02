extends RefCounted

const Descent = preload("res://game/descent.gd")
const Fighter = preload("res://game/fighter.gd")
const Enemy = preload("res://game/enemy.gd")
const STEP := 1.0 / 60


# Für Szenentests die ganze Torwache in Reichweite eines einzelnen Stoßes stellen.
static func gather_guards(game: Descent.Encounter) -> void:
	game._reinforce(1.0)
	for foe in game.enemies:
		foe.fighter.hp = 1
		foe.pos = game.hero_pos + Vector2.UP


# Nur die zwei normalen Mausklick-Aktionen einsetzen. Keine Fähigkeiten oder Ausrüstung nötig.
static func fight(run: Descent, rear_first := false, single_wave := false) -> bool:
	var game := run.game
	for tick in 60 * 120:
		run.advance(STEP)
		if not run.guarded() or run.finished():
			return not run.guarded() and game.hero.hp > 0
		if single_wave and run._delay > 0.0:
			return game.hero.hp > 0
		if game.warden.hp == 0:
			continue
		if game.squad:
			var choice: Variant = group_action(run, rear_first)
			if choice is Vector2:
				run.move_to(choice)
			elif choice is int:
				run.attack(choice)
			continue
		var danger: Enemy
		for foe in game.enemies:
			if foe.fighter.phase == Fighter.Phase.WINDUP and foe.contains(game.hero_pos):
				danger = foe
		if danger and danger.fighter.progress() > 0.35:
			if game.attacking or game.route.is_empty():
				_evade(run, danger)
		elif not danger and not game.attacking and game.route.is_empty():
			var best := INF
			var index := 0
			for i in game.enemies.size():
				var foe := game.enemies[i]
				var distance := foe.pos.distance_to(game.hero_pos)
				if foe.fighter.hp > 0 and distance < best:
					best = distance
					index = i
			run.attack(index)
	return false


static func group_action(run: Descent, rear_first: bool) -> Variant:
	var game := run.game
	var danger: Array[Enemy] = []
	var target := -1
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp > 0 and (target < 0 or rear_first):
			target = i
		if foe.fighter.phase == Fighter.Phase.WINDUP:
			danger.append(foe)
	if target < 0 or (not game.attacking and not game.route.is_empty()):
		return null
	if danger.is_empty():
		return target if not game.attacking or game.target_index != target else null
	for foe in danger:
		if foe.fighter.progress() <= 0.3 or not foe.contains(game.hero_pos):
			continue
		# Aus beiden Bahnen heraus und möglichst nahe ans nächste Ziel.
		var axis := game.hero_pos.direction_to(game.enemies[target].pos)
		if axis == Vector2.ZERO:
			axis = Vector2.RIGHT
		for i in 16:
			var angle := ceili(i * 0.5) * TAU / 16 * (1 if i % 2 else -1)
			var point := game.hero_pos + axis.rotated(angle) * 1.8
			if game.room.can_step(game.hero_pos, point) and not danger.any(func(e): return e.contains(point)):
				return point
	return null


static func _evade(run: Descent, danger: Enemy) -> void:
	var game := run.game
	var axis := game.hero_pos.direction_to(danger.pos) if game.sentries else Vector2.RIGHT
	if axis == Vector2.ZERO:
		axis = Vector2.RIGHT
	for i in 16:
		var point := game.hero_pos + axis.rotated(TAU * i / 16) * 1.75
		if not danger.contains(point) and game.room.can_step(game.hero_pos, point) and run.move_to(point):
			return


static func visit(run: Descent, destination: int) -> bool:
	if not run.travel(destination):
		return false
	var previous := run.game
	# Nach einem langen Ausweichkampf kann der Weg quer durch beide
	# Seitenschiffe führen. Berechne die Frist aus dem geplanten Laufweg.
	var at := previous.hero_pos
	var length := 0.0
	for point in previous.route:
		length += at.distance_to(point)
		at = point
	var steps := ceili(length / (previous.HERO_SPEED * previous.hero.pace * STEP))
	for tick in maxi(600, steps + 60):
		run.advance(STEP)
		if run.finale:
			return breakthrough(run, 0.05)
		if run.game != previous or run.returned:
			return true
	return false


# Dieselben Eingaben wie in der Schachtprobe, mit Ausweichschritt
# gegen die nicht parierbaren Flächenangriffe.
static func breakthrough(run: Descent, interval := STEP, interrupt := false) -> bool:
	for tick in ceili(150.0 / interval):
		if not run.finale:
			return run.guarded() and run.game.hero.hp > 0
		if run.finished():
			return false
		if interrupt and run.game.streak >= run.finale.total / 2.0:
			interrupt = false
			run.game.release()
			run.move_to(Vector2(-15, 9))
			for step in ceili(4.5 / interval):
				run.advance(interval)
			run.game.stop_actions()
			if run.game.streak:
				return false
		# Bei einem engen Stoß bleiben mehr Angreifer an der Flanke.
		# Heilung gehört zur Grundausstattung und kostet regulär Mana.
		if run.game.hero.hp * 2 <= run.game.hero.max_hp and tick % 12 == 0:
			run.cast_spell("heal")
		press(run, tick)
		run.advance(interval)
	return false


static func press(run: Descent, tick: int) -> void:
	var game := run.game
	for foe in game.enemies:
		if foe.kind not in ["mage", "vampire"] or foe.fighter.phase != Fighter.Phase.WINDUP:
			continue
		if foe.fighter.progress() > 0.3:
			if foe.contains(game.hero_pos) and game.route.is_empty():
				_evade(run, foe)
			break
	if game.warden.hp and not game.attacking and game.route.is_empty():
		var target := game.target_index
		var distance := INF
		for i in game.enemies.size():
			var foe := game.enemies[i]
			var gap := foe.pos.distance_to(game.hero_pos)
			if foe.fighter.hp and gap < distance:
				target = i
				distance = gap
		run.attack(target)
		game.hold(game.warden_pos - game.hero_pos)
	var incoming := game.parry_target()
	if incoming >= 0 and game.enemies[incoming].parry_open(0.16):
		run.parry()
	if game.warden.hp and run.skills.cooldown <= 0.0 and tick % 6 == 0:
		run.cast()
	if game.wrath.charge == 8:
		game.ring()
