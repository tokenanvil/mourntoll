extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Lane = preload("res://game/shaft_lane.gd")
const REACH := 0.94
enum Stage { WAIT, WINDUP, OPEN }

var game: Encounter
var level: int
var center: Vector2
var anchors: Array[Vector2] = []
var order: Array[int] = []
var lanes: Array[Lane] = []
var goal := Vector2.INF
var stage := Stage.WAIT
var hint := ""
var beat := 0
var turns := 0
var feint := false
var tap := Vector2.INF
var post := Vector2.INF
var silent: Array[int] = []
var secured := 0
var axis := Vector2.ZERO
var flood := false
var remaining := 0.0
var duration := 0.0


func _init(number: int, encounter: Encounter) -> void:
	level = number
	game = encounter
	center = game.warden_pos
	game.enemies[0].stationary = true
	game.warden.max_hp = 120
	game.warden.hp = game.warden.max_hp
	game.warden.health_floor = game.warden.hp
	if level == 8:
		anchors = [center + Vector2.LEFT * 2.77, center + Vector2.RIGHT * 2.77]
		return
	if level == 10:
		for i in 4:
			anchors.append(center + Vector2.DOWN.rotated(i * PI / 2.0) * 2.72)
		return
	if level == 9:
		for z: float in [1.32, -1.32]:
			for x: float in [-2.46, 2.46]:
				anchors.append(center + Vector2(x, z))
		return
	if level == 3:
		anchors = [center + Vector2.LEFT * 1.56, center + Vector2.RIGHT * 1.56]
		return
	for i in 3:
		anchors.append(center + Vector2.DOWN.rotated(i * TAU / 3) * 2.85)


func advance(delta: float) -> void:
	if level == 10 and stage == Stage.WINDUP and beat == 1:
		if game.hero_pos.distance_to(goal) <= REACH:
			_release()
		return
	if level == 4 and stage == Stage.WINDUP:
		# Ein noch freier Kopf kann die Stimme vor dem Schlag umleiten.
		for i in anchors.size():
			if i != order[0] and i not in silent and game.hero_pos.distance_to(anchors[i]) <= REACH:
				_hammer(i)
				return
	remaining = move_toward(remaining, 0.0, delta)
	if level == 8 and lanes.size() == 2 and remaining <= 0.85:
		var first: Lane = lanes.pop_front()
		if first.contains(game.hero_pos):
			game.hero.take_damage(18, game.hero.is_protected(), first.origin, &"trap")
	if stage == Stage.OPEN and game.warden.hp == game.warden.health_floor:
		remaining = 0.0
	if remaining > 0.0:
		return
	if stage == Stage.WINDUP:
		if level == 3 and game.hero_pos.distance_to(tap) <= REACH:
			_open("Abdruck fortgespült · Der Zapfen liegt frei!", 6.5)
			return
		if level == 4 and _behind(post):
			_wedge_secured()
			return
		if level == 7 and beat == 0 and (_behind(post) or _behind(2.0 * center - post)):
			_turn_coin()
			return
		var hit := lanes.find_custom(func(lane: Lane): return lane.contains(game.hero_pos))
		if hit >= 0:
			game.hero.take_damage(18, game.hero.is_protected(), lanes[hit].origin, &"trap")
		_resolve(hit < 0, goal.distance_to(game.hero_pos) <= REACH)
		return
	if game.hero_pos.distance_to(center) > 7.5:
		_wait(0.0, "Komm näher an den Gegner.")
		return
	game.warden.health_floor = game.warden.hp
	beat = 0
	order = [turns % 3]
	turns += 1
	match level:
		1:
			if game.warden.hp * 2 <= game.warden.max_hp:
				order.append(turns % 3)
			_hook()
		2: _scales()
		3:
			order = [0, 1]
			if game.warden.hp * 2 <= game.warden.max_hp:
				order.reverse()
			_cast()
		4: _hammer()
		5: _shadow()
		6: _sweep()
		7: _coin()
		8: _blood()
		9: _tide()
		10: _shift()


func _hook() -> void:
	var hook := anchors[order[beat]]
	var side := center.direction_to(hook).orthogonal()
	lanes = [Lane.new(center, hook, 0.62, center)]
	_prompt(hook + 1.24 * side, "Quer zum Zug · Lege das Tau um den markierten Pfosten.")


func _resolve(clear: bool, at_goal: bool) -> void:
	match level:
		1: _resolve_hook(clear, at_goal)
		2:
			if at_goal and clear:
				feint = true
				_open("Stempel fest · Jetzt angreifen!")
			else:
				_wait(0.8, "Außen um die Waage · Achte auf den nächsten Abdruck.")
		3:
			if beat == 0:
				beat += 1
				_cast()
			else:
				_open("Sand leer · Greif den Former an!")
		4:
			if clear and at_goal:
				_wedge_secured()
			else:
				_wait(0.8, "Stimme folgt · Versuche denselben Keil noch einmal.")
		5: _raise_support(clear, at_goal)
		6: _link(clear and at_goal)
		7:
			if not clear or not at_goal:
				_wait(0.65, "Kein Abdruck · Dieselbe Platte noch einmal.")
			elif beat == 0:
				_turn_coin()
			else:
				secured += 1
				if secured == 4:
					_unguard("Vier Abzüge · Jetzt den Zöllner angreifen!")
				else:
					_coin()
		8: _latch(clear)
		9: _sluice(clear and at_goal)
		10: _uncouple(clear and at_goal)


func _resolve_hook(clear: bool, at_goal: bool) -> void:
	if not clear or not at_goal:
		_wait(0.8, "Der Haken ist frei · Versuch es am nächsten Pfosten.")
	elif beat + 1 < order.size():
		beat += 1
		_hook()
	else:
		_open("Haken fest · Jetzt angreifen!")


func steps() -> Array[Vector2]:
	var points: Array[Vector2] = []
	if not goal.is_finite():
		return points
	points.append(goal)
	if level == 3:
		points.append(tap)
	elif level == 4:
		for i in anchors.size():
			if i != order[0] and i not in silent:
				points.append(anchors[i])
		points.append(post.move_toward(center, -1.0))
	elif level == 7 and beat == 0:
		var behind := post.move_toward(center, -1.0)
		points.append(behind)
		points.append(2.0 * center - behind)
	elif level == 8:
		for i in anchors.size():
			if i not in silent and anchors[i] != goal:
				points.append(anchors[i])
	return points


func _prompt(point: Vector2, text: String, seconds := 2.6) -> void:
	stage = Stage.WINDUP
	goal = point
	hint = text
	remaining = seconds
	duration = seconds


func _wait(seconds: float, text: String) -> void:
	game.warden.health_floor = game.warden.hp
	stage = Stage.WAIT
	remaining = seconds
	goal = Vector2.INF
	hint = text
	order.clear()
	lanes.clear()


func _open(text: String, seconds := 4.5) -> void:
	_wait(seconds, text)
	stage = Stage.OPEN
	game.warden.health_floor = floori(game.warden.max_hp / 2.0) if game.warden.hp * 2 > game.warden.max_hp else 0


func _scales() -> void:
	# Zwei gefüllte Schalen, eine freie. Außen endet die Front vor dem Ring.
	order.append(turns % 3)
	var empty := anchors[(turns + 1) % 3]
	for i in order:
		lanes.append(Lane.new(center, anchors[i], 1.05, center))
	_prompt(empty, "Tritt auf die leere Schale · Nur der Abdruck zählt.", 2.8)


func _cast() -> void:
	var point := anchors[order[beat]]
	axis = Vector2.DOWN if beat == 0 else Vector2.UP
	lanes = [Lane.new(point - axis * 2.45, point + axis * 2.45, 0.79, center)]
	tap = point + axis * 2.45
	_prompt(center + axis * 1.94, "Über den Rücken oder zum offenen Hahn.", 2.3)


func _behind(pillar: Vector2) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(pillar, center, game.hero_pos)
	return closest.distance_to(pillar) < 0.63 and game.hero_pos.distance_to(center) > center.distance_to(pillar)


func _hammer(index := -1) -> void:
	if index == -1:
		index = 0
		while index in silent:
			index += 1
	order = [index]
	var wedge := anchors[index]
	var side := center.direction_to(wedge).orthogonal()
	post = center + side * 1.77
	if secured == 2:
		lanes = [Lane.new(wedge, wedge, 3.8, center, 1.1, 1.06),
			Lane.new(center - side * 3.0, center + side * 3.0, 0.55, center)]
		_prompt(wedge, "Zwei Stimmen · Letzter Keil in der Ringmitte.")
	else:
		lanes = [Lane.new(center - side * 3.0, center + side * 3.0, 0.8, center)]
		_prompt(wedge, "Keil frei wählen · Beim Schlag dort oder hinter dem Pfeiler stehen.")


func _wedge_secured() -> void:
	silent.append(order[0])
	secured += 1
	if secured == 3:
		_unguard("Alle drei Köpfe stumm · Greif den Feldkantor an!")
	else:
		_hammer()


func _unguard(text: String) -> void:
	_wait(INF, text)
	stage = Stage.OPEN
	game.warden.health_floor = 0


func _shadow() -> void:
	if beat == 0:
		axis = center.direction_to(game.hero_pos)
		if axis.is_zero_approx():
			axis = Vector2.RIGHT
	else:
		axis = axis.orthogonal()
	lanes = [Lane.new(center - axis * 2.85, center + axis * 2.85, 0.85, center)]
	var text := "Schatten ins Leere lenken!" if beat == 0 else "Zweite Hand · Jetzt quer ausweichen!"
	_prompt(center + axis.orthogonal() * 2.45, text, 2.4)


func _raise_support(clear: bool, at_goal: bool) -> void:
	if not clear:
		_wait(0.8, "Stoß nicht abgefangen · Lenke den Schatten zur Seite.")
	elif not lanes.is_empty():
		if secured == 2 and beat == 0:
			beat = 1
			_shadow()
		else:
			lanes.clear()
			_prompt(anchors[secured], "Jetzt zum Sockel · Stütze setzen!")
	elif not at_goal:
		_wait(0.6, "Sockel verpasst · Nächsten Stoß abwarten.")
	else:
		secured += 1
		# Nur die Schatten verlieren Kraft. Der lebende Träger ist kein Kampfziel.
		game.warden.health_floor -= 40
		game.warden.take_damage(40, game.warden.is_protected(), goal, &"trial")
		if secured < 3:
			beat = 0
			_shadow()


func _sweep() -> void:
	var point := center
	var text := ""
	match beat:
		0, 1:
			axis = Vector2.LEFT if beat == 0 else Vector2.RIGHT
			var turn := center + axis * 1.65
			lanes = [Lane.new(turn + Vector2.UP * 2.4, turn + Vector2.DOWN * 2.4, 1.07, center)]
			point -= axis * 1.95
			text = "Backbord · In die freie Banklücke!" if beat == 0 else "Steuerbord · Wechsle die Seite!"
		2:
			axis = Vector2.DOWN
			lanes = [Lane.new(center - axis * 3.0, center + axis * 3.0, 0.71, center)]
			point += Vector2.RIGHT * 1.95
			text = "Pinne gerade · Die Mitte frei lassen!"
		3:
			axis = Vector2.UP
			var back := center + Vector2.DOWN * 1.45
			lanes = [Lane.new(back + Vector2.RIGHT * 2.4, back + Vector2.LEFT * 2.4, 0.72, center)]
			point += Vector2((secured - 1) * 0.86, -2.58)
			text = "Rücklauf · Glied %d von 3 einhängen!" % (secured + 1)
	_prompt(point, text, 2.3)


func _link(success: bool) -> void:
	if not success:
		_wait(0.7, "Bank verpasst · Gesicherte Glieder halten.")
		return
	if beat == 3:
		secured += 1
		game.warden.health_floor -= 40
		game.warden.take_damage(40, game.warden.is_protected(), goal, &"trial")
		if secured == 3:
			return
		beat = 0
	else:
		beat += 1
		if beat == 2 and secured < 2:
			beat = 3
	_sweep()


func _coin() -> void:
	beat = 0
	axis = Vector2.UP.rotated(secured * PI / 2.0).round()
	post = center + axis.orthogonal() * 1.55
	var hole := center + axis * 2.4
	lanes = [Lane.new(hole, hole, 5.55, center, 1.1, 1.1)]
	_prompt(hole, "Ins Münzloch oder hinter einen Sockel!")


func _turn_coin() -> void:
	beat = 1
	lanes = [Lane.new(center + axis * 2.45, center - axis * 2.45, 0.85, center)]
	var plate := center + axis.orthogonal() * 2.87
	_prompt(plate, "Rückweg am Boot · Platte %d von 4 einschieben." % (secured + 1))


func _blood() -> void:
	var front := center + Vector2.DOWN * 1.77
	var back := center + Vector2.UP * 1.77
	if secured == 0:
		lanes = [Lane.new(front, front, 1.47, center, 2.65)]
		_prompt(anchors[0], "Faden an einem der beiden Türflügel lösen.", 2.65)
	else:
		lanes = [Lane.new(front, front, 1.04, center, 2.3), Lane.new(back, back, 1.04, center, 3.15)]
		_prompt(anchors[1 - silent[0]], "Zwischen den Kreisen zum zweiten Türflügel!", 3.15)


func _latch(clear: bool) -> void:
	for i in anchors.size():
		if clear and i not in silent and game.hero_pos.distance_to(anchors[i]) <= REACH:
			silent.append(i)
			secured += 1
			if secured == 2:
				_unguard("Die Zeugin schiebt den Riegel vor · Greif den Käufer an!")
			else:
				_blood()
			return
	_wait(0.7, "Der Faden hält noch · Wechsel zum freien Türflügel.")


func _tide() -> void:
	flood = beat < 2
	match beat:
		0:
			lanes = [Lane.new(center + Vector2.UP * 2.75, center + Vector2.DOWN * 2.75, 1.35, center)]
			_prompt(anchors[0], "Flut · Auf die gerippte Insel!")
		1:
			lanes = [Lane.new(center, anchors[0], 1.42, center)]
			_prompt(anchors[1], "Die Insel bricht · Wechsle über den Steg!")
		2:
			var shore := anchors[secured]
			lanes = [Lane.new(shore, center, 0.91, center)]
			_prompt(anchors[3 - secured], "Ebbe · Schließe den Riegel gegenüber!")


func _sluice(success: bool) -> void:
	if not success:
		_wait(0.65, "Wasser läuft zurück · Nächste Flut abwarten.")
		return
	if flood:
		beat = 1 if secured == 1 and beat == 0 else 2
	else:
		secured += 1
		if secured == 2:
			_unguard("Die Klappe hält · Der Deichvogt ist schutzlos!")
			return
		beat = 0
	_tide()


func pattern() -> int:
	# Vor dem letzten Griff kommen der Faden und der Rückstrom noch einmal.
	return beat if beat > 1 else secured


func _shift() -> void:
	var prefix := ("Wiederholung %s · " % ("I" if beat == 2 else "II")) if beat > 1 else ""
	match pattern():
		0:
			post = center + Vector2.DOWN * 2.0
			lanes = [Lane.new(center, post, 0.65, center)]
			_prompt(post + Vector2.RIGHT * 1.37, "Lenke den Haken um den Pfosten.")
		1:
			axis = Vector2.RIGHT.rotated(-0.63)
			post = center + axis * 1.33
			lanes = [Lane.new(center, post, 0.89, center)]
			_prompt(center + axis * 2.95, "Brich die Staubfront hinter dem Sockel.")
		2:
			post = center + Vector2(-2.01, -1.76)
			var blood := center + Vector2.UP * 0.88
			lanes = [Lane.new(blood, blood, 1.35, center)]
			_prompt(post, prefix + "Trenne den Faden am linken Pfosten.", 2.85)
		3:
			var stone := center + Vector2(2.1, 1.9)
			lanes = [Lane.new(center + Vector2.RIGHT * 2.7, center + Vector2.LEFT * 2.7, 0.89, center)]
			_prompt(stone, prefix + "Über den Rückstrom auf den Hochstein.", 2.85)


func _uncouple(success: bool) -> void:
	if not success:
		_wait(0.7, "Griff hält noch · Versuche es erneut.")
		return
	if secured == 3 and beat != 3:
		beat = 2 if beat == 0 else 3
		_shift()
		return
	beat = 1
	lanes.clear()
	_prompt(anchors[secured], "Griff %d freigegeben · Jetzt auskuppeln!" % (secured + 1))


func _release() -> void:
	secured += 1
	game.warden.health_floor -= 30
	game.warden.take_damage(30, game.warden.is_protected(), goal, &"trial")
	goal = Vector2.INF
	if secured < 4:
		beat = 0
		_shift()
