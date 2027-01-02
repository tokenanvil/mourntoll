extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const Loot = preload("res://game/loot.gd")
const Inventory = preload("res://game/inventory.gd")
const Figure = preload("res://art/figure.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	_footwork(check)
	_flank(check)
	_blocked_corner(check)
	_timing(check)
	_windows(check)
	_counters(check)
	_steps(check)
	_boundary(check)
	_exchange(check)
	_forms(check)
	_pivot(check)
	await _scene(check)


func _duel(kind: String, distance := 1.0) -> Encounter:
	var game := Encounter.new(Room.new(1))
	game.hero_pos = Vector2(-7, 0)
	game.setup([kind], Vector2.ZERO)
	game.hero_pos = Vector2.LEFT * distance
	return game


func _footwork(check: Callable) -> void:
	for kind in ["skeleton_sword", "gnome", "skeleton_pike", "lancer", "skeleton_axe", "archer"]:
		var game := _duel(kind, 0.9)
		var start := game.warden_pos
		game.advance(game.warden.windup)
		game.advance(game.warden.recovery * 0.5)
		check.call(game.warden_pos == start, kind + " hält die Warnung und den ersten Teil der Erholung")
		for i in floori(game.warden.recovery / DT * 0.48):
			game.advance(DT)
		if kind in ["skeleton_sword", "gnome"]:
			check.call(absf(game.warden_pos.y) > 0.3 and is_equal_approx(
				game.hero_pos.distance_to(game.warden_pos), 0.9), kind + " umkreist den Pilger")
		else:
			check.call(game.warden_pos.x > 0.35, kind + " gewinnt Abstand")
	var corner := _duel("skeleton_axe")
	corner.warden_pos = Vector2(7.6, 0)
	corner.hero_pos = Vector2(6.6, 0)
	for i in 155:
		corner.advance(DT)
	check.call(corner.room.walkable(corner.warden_pos), "Der Rückschritt respektiert den Raumrand")


func _flank(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_sword", "skeleton_pike"], Vector2.ZERO, [Vector2(-4, 0.5), Vector2(-2, 2)])
	var guard := game.enemies[1]
	var start := guard.pos
	var moving := true
	for tick in 60:
		var before := guard.pos
		game.advance(DT)
		moving = moving and guard.pos != before and game.room.can_step(before, guard.pos) \
			and guard.pos.distance_to(game.warden_pos) >= Encounter.HORDE_SPACING
	check.call(moving and guard.pos.distance_to(start) > 0.5 and guard.fighter.in_reach(
		guard.pos.distance_to(game.hero_pos)), "Die zweite Wache flankiert während des Hiebs und danach")
	check.call(game.hero.hp == 100 - game.warden.damage and guard.fighter.phase == Fighter.Phase.IDLE,
		"Die zweite Wache lässt Zeit für die Parade und den Gegenschlag")


func _blocked_corner(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4.2, -3.27)
	var front := Vector2(2.36, 0.81)
	game.setup(["skeleton_sword", "skeleton_pike"], Vector2.ZERO, [front, Vector2(3.38, 0.39)])
	game.alert = true
	# Die erste Wache hat die Engstelle neben der Wand bereits passiert.
	game.enemies[0].waypoint = Vector2(2.81, 0.39)
	for tick in 12:
		game.advance(DT)
	check.call(game.warden_pos.distance_to(game.hero_pos) < front.distance_to(game.hero_pos) - 0.4,
		"Ein blockierter alter Wegpunkt hält die Gruppe nach dem Zielwechsel nicht auf")


func _timing(check: Callable) -> void:
	var game := _duel("skeleton_sword")
	check.call(not game.parry(), "Kein Vormerken vor der Warnung")
	game.advance(game.warden.windup - 0.51)
	check.call(not game.parry(), "Zu frühe Parade")
	game.advance(0.2)
	check.call(not game.parry(), "Nur ein Versuch pro Warnung")
	game.advance(0.31)
	check.call(game.hero.hp == 70 and not game.parry(), "Zu früh schützt nicht, nach dem Treffer ist es zu spät")
	game.advance(game.warden.recovery)
	game.advance(game.warden.windup - 0.32)
	check.call(game.parry(), "Neue Warnung, neuer Versuch an der Zeitgrenze")
	game.move_to(game.hero_pos)
	game.advance(0.32)
	check.call(game.hero.hp == 40 and not game.guarding, "Ein Laufbefehl löst die Deckung")
	for kind in ["boss", "troll", "cantor", "vampire", "stalker", "hound", "warden"]:
		game = _duel(kind)
		game.advance(game.warden.windup - 0.1)
		check.call(not game.parry(), "Keine Parade gegen " + kind)
	game = _duel("archer", 4.0)
	game.advance(0.9)
	game.hero_pos.y += 1.0
	check.call(not game.parry(), "Kein Konter neben der Schussbahn")
	game = Encounter.new()
	game.setup(["archer"], Vector2(1, -2))
	game.hero_pos = Vector2(2.5, -2)
	game.advance(0.9)
	game.hero_pos = Vector2(4.5, -2)
	check.call(not game.parry(), "Kein Konter hinter einer Wand")


func _windows(check: Callable) -> void:
	for hz: int in [30, 60, 120]:
		for remaining: float in [0.5001, 0.50, 0.4999, 0.33, 0.1201, 0.12, 0.1199]:
			for kind in ["skeleton_pike", "archer"]:
				var game := _duel(kind)
				var step := 1.0 / hz
				var wait := game.warden.windup - remaining
				while wait > step:
					game.advance(step)
					wait -= step
				game.advance(wait)
				var label := "%s, %.4f s bei %d Hz" % [kind, remaining, hz]
				check.call(game.parry() == (remaining <= 0.5) and not game.parry()
					and not game.hero.counter, "Ein Versuch vor Kontakt · " + label)
				for tick in hz:
					game.advance(step)
				var damage := 0 if remaining > 0.5 else (30 if remaining <= 0.12 else 23)
				check.call(game.warden.hp == game.warden.max_hp - damage,
					"Konterschaden beim ersten Treffer · " + label)


func _counters(check: Callable) -> void:
	for kind in ["skeleton_sword", "skeleton_pike", "gnome", "lancer", "archer", "skeleton_axe"]:
		var game := _duel(kind)
		game.hero_pos = Vector2.LEFT * (game.warden.reach - 0.01)
		var start: Vector2 = game.hero_pos
		game.advance(game.warden.windup - 0.16)
		check.call(game.parry() and not game.parry(), kind + " lässt genau eine Parade zu")
		game.advance(0.15)
		check.call(game.guarding and game.warden.phase == Fighter.Phase.WINDUP
			and game.warden.hp == game.warden.max_hp, "Die Parade wartet auf den Kontakt")
		game.advance(0.01)
		check.call(game.hero.hp == 100 and not game.guarding and game.hero.counter
			and game.warden.phase == Fighter.Phase.RECOVERY, "Parade am Kontakt gegen " + kind)
		for tick in 60:
			game.advance(DT)
			if game.warden.hp < game.warden.max_hp:
				break
		check.call(game.warden.hp == game.warden.max_hp - 23 and game.hero.follow_up,
			"Ein verstärkter Gegenschlag gegen " + kind)
		if kind in ["archer", "skeleton_axe"]:
			check.call(game.hero_pos == start, "Der Pfeil fliegt aus dem Stand zurück")
		else:
			check.call(game.hero_pos.distance_to(game.warden_pos) <= game.hero.reach,
				"Der Ausfall überbrückt die Distanz ohne Reichweitenbonus")
		game.advance(game.hero.recovery)
		check.call(not game.hero.counter, "Der Konterbonus endet mit der Erholung")


func _steps(check: Callable) -> void:
	for id: String in [""] + Loot.STRIKES.keys():
		var game := _duel("skeleton_sword", 1.15)
		if id:
			game.hero.set_attack(20, Loot.STRIKES[id])
		var start := game.hero_pos
		game.advance(0.52)
		game.parry()
		game.advance(0.2)
		check.call(game.hero_pos == start, "Kein vorzeitiger Schritt mit " + id)
		var previous := start
		var smooth := true
		for i in ceili(game.hero.windup / DT):
			game.advance(DT)
			smooth = smooth and game.hero_pos.distance_to(previous) < 0.16
			previous = game.hero_pos
		check.call(smooth and game.warden.hp == 96 - ceili(game.hero.damage * 1.5),
			"Ein stetiger Schritt bis zum Kontakt mit " + id)
		var step := game.hero_pos - start
		match game.hero.technique:
			Loot.Move.LUNGE: check.call(step.y > 0.55, "Dolch wechselt an die Flanke")
			Loot.Move.SWEEP: check.call(step.y < -0.3, id + " setzt zum äußeren Bogen an")
			Loot.Move.LEAP: check.call(step.x > 0.2, id + " springt vor")
			Loot.Move.THRUST: check.call(step.x < -0.5, id + " schafft Raum für den Stoß")
			_: check.call(step.y > 0.25 and step.y < 0.55, "Klinge dreht mit einem kurzen Seitenschritt ein")
	var wall := _duel("skeleton_sword")
	wall.hero_pos = Vector2(-1.7, -2.8)
	wall.warden_pos = Vector2(-0.7, -2.8)
	wall.hero.set_attack(21, Loot.STRIKES.pike)
	wall.advance(0.6)
	wall.parry()
	for i in 30:
		wall.advance(DT)
	check.call(wall.room.walkable(wall.hero_pos) and wall.warden.hp < wall.warden.max_hp,
		"Der Rückschritt stoppt vor der Säule, der Stoß trifft")
	var pair := _duel("gnome")
	pair.setup(["skeleton_sword", "gnome"], Vector2(6, 0))
	pair.enemies[0].pos = Vector2.ZERO
	pair.enemies[1].pos = Vector2(-1, 0.99)
	pair.hero.set_attack(18, Loot.STRIKES.dirk)
	pair.advance(0.6)
	pair.parry()
	for i in 20:
		pair.advance(DT)
	check.call(pair.hero_pos.distance_to(pair.enemies[1].pos) >= Room.RADIUS * 2.0,
		"Der Flankenwechsel führt nicht durch den zweiten Gegner")


func _exchange(check: Callable) -> void:
	var game := _duel("skeleton_sword")
	game.attack()
	game.advance(game.hero.windup)
	check.call(not game.hero.follow_up, "Erster Hieb in der Grundform")
	game.advance(game.hero.recovery)
	game.advance(DT)
	check.call(game.hero.follow_up, "Der zweite Hieb kommt aus der Gegenrichtung")
	var bag := Inventory.new()
	var item := Loot.make("dirk")
	bag.pickup(item)
	bag.equip(item)
	bag.apply_to(game.hero)
	game.advance(DT)
	check.call(not game.hero.follow_up, "Waffenwechsel setzt die Folge zurück")
	game.setup(["gnome", "skeleton_pike"], Vector2(6, 0))
	game.enemies[0].pos = Vector2(-2, 0)
	game.enemies[1].pos = Vector2.ZERO
	game.attack(1)
	game.advance(0.4)
	check.call(game.parry() and game.target_index == 0, "In der Gruppe zählt der Angreifer")
	game.warden.interrupt()
	game.advance(0.2)
	check.call(not game.hero.counter and not game.guarding, "Kein Konter nach einem Bannschlag")


func _boundary(check: Callable) -> void:
	for id in ["", "dirk", "greatsword"]:
		var reference := Vector2.ZERO
		for fps in [30, 60, 120]:
			var game := _duel("skeleton_pike")
			if id:
				game.hero.set_attack(20, Loot.STRIKES[id])
			game.hero_pos = Vector2.LEFT * game.hero.reach
			game.advance(0.7)
			game.parry()
			for i in roundi(0.65 * fps):
				game.advance(1.0 / fps)
			if fps == 30:
				reference = game.hero_pos
			check.call(game.warden.hp == 72 - ceili(game.hero.damage * 1.5)
				and is_equal_approx(game.hero_pos.length(), game.hero.reach)
				and game.hero_pos.is_equal_approx(reference),
				"%s trifft nach der Drehung an der Reichweitengrenze bei %d Hz" % [id, fps])
	var game := _duel("skeleton_sword")
	game.attack()
	game.advance(0.55)
	check.call(game.hero.phase == Fighter.Phase.RECOVERY and game.parry(), "Parade in eigener Erholung")
	game.advance(0.18)
	check.call(game.hero.counter and game.hero.phase == Fighter.Phase.WINDUP, "Konter löst die Erholung ab")
	game.move_to(game.hero_pos)
	game.advance(0.25)
	check.call(game.warden.hp == 81 and not game.hero.counter, "Abgebrochener Konter trifft nicht nach")


func _forms(check: Callable) -> void:
	var figure := Figure.new(false)
	for id: String in [""] + Loot.STRIKES.keys():
		figure.equip(id, "tower")
		figure.follow_up = false
		figure.pose(0.0, false, 0.5, -1.0, false)
		var first := figure._chest.transform * figure._weapon.transform
		figure.follow_up = true
		figure.pose(0.0, false, 0.5, -1.0, false)
		var second := figure._chest.transform * figure._weapon.transform
		check.call(first.origin.distance_to(second.origin) > 0.12, "Eigene Ausholbewegung für " + id)
		figure.pose(0.0, false, 1.0, -1.0, false)
		var hit := figure._hips.transform * figure._chest.transform * figure._weapon.transform
		figure.pose(0.0, false, -1.0, 0.0, false)
		check.call(hit.is_equal_approx(figure._hips.transform * figure._chest.transform * figure._weapon.transform),
			"Durchgehende Trefferpose für " + id)
		_grip(figure, id, check)
	figure.free()


func _grip(figure: Figure, id: String, check: Callable) -> void:
	var held := true
	var clear := true
	var stats: Dictionary = Loot.STRIKES[id] if id else Fighter.HERO
	var length: float = stats.reach - Figure.Weapon.grip_distance(id)
	for i in ceili((stats.windup + stats.recovery) / DT):
		var t := i * DT
		figure.pose(DT, false, t / stats.windup if t < stats.windup else -1.0,
			(t - stats.windup) / stats.recovery if t >= stats.windup else -1.0, false)
		var weapon := figure._weapon.transform
		var face := figure._wardrobe.neck.transform * (Vector3.UP * 0.15)
		var near := Geometry3D.get_closest_point_to_segment(face, weapon.origin, weapon * (Vector3.FORWARD * length))
		clear = clear and face.distance_to(near) > 0.17
		for j in 2:
			var elbow := figure._forearms[j]
			var hand := elbow.transform * Vector3.FORWARD
			held = held and is_equal_approx(elbow.basis.z.length(), 0.4)
			if j == 0 or figure._stance.two_handed:
				var grip := weapon * (Vector3.FORWARD * j * figure._stance.forward_grip)
				held = held and hand.distance_to(grip) < 0.001
	check.call(held and clear, "Fester Griff und freie Kapuze beim Folgeschlag mit " + id)


func _pivot(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var figure := Figure.new(false)
	tree.root.add_child(figure)
	for id in ["", "bronze", "greatsword"]:
		figure.equip(id, "")
		figure.follow_up = true
		figure.pose(0.0, false, 1.0, -1.0, false)
		var pivot := figure._feet[0].global_position
		var drift := 0.0
		var lift := 0.0
		for i in 61:
			figure.pose(DT, false, -1.0, i / 60.0, false)
			drift = maxf(drift, pivot.distance_to(figure._feet[0].global_position))
			lift = maxf(lift, figure._feet[1].global_position.y - pivot.y)
		var title: String = Loot.NAMES[id] if id else "Startklinge"
		check.call(drift < 0.001 and lift > 0.1,
			"Klingenwirbel mit %s hält den Standfuß am Boden (%.3f m Versatz)" % [title, drift])
	figure.free()


func _scene(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-duel-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	scene.game.warden_pos = scene.game.hero_pos + Vector2.UP
	scene._physics_process(0.5)
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	scene._open_pause()
	tree.root.push_input(key)
	scene.pause_menu.close()
	tree.root.push_input(key)
	var target: Vector3 = scene.warden.position
	for tick in 27:
		scene._physics_process(DT)
	check.call(scene.game.hero.hp == 100 and scene.game.enemies[0].fighter.hp == 0,
		"F greift erst nach der Pause und kontert auch ohne Ton")
	var aim: Vector3 = (target - scene.hero.position).slide(Vector3.UP).normalized()
	check.call(aim.dot(-scene.hero.basis.z) > 0.99, "Der Konterschritt hält den Blick bis zum Treffer am Ziel")
	check.call(scene.hero.trail.visible, "Die Waffe zieht eine Lichtspur")
	scene.game.setup(["skeleton_axe"], Vector2(4, 0))
	scene.game.warden_pos = scene.game.hero_pos + Vector2.RIGHT * 3.2
	scene._spawn()
	scene._physics_process(0.85)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	mouse.position = tree.root.size * 0.5
	tree.root.push_input(mouse)
	check.call(not scene.game.guarding, "Rechtsklick löst keine Parade mehr aus")
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	tree.root.push_input(mouse)
	scene._physics_process(0.26)
	check.call(scene.game.reflecting() and scene.hero.trail.visible, "Die mittlere Maustaste lenkt den Pfeil um")
	scene._physics_process(0.18)
	check.call(scene.game.warden.hp == 61 and scene.game.hero.hp == 100, "Der Pfeil trifft den Schützen")
	for kind in ["skeleton_sword", "skeleton_pike", "lancer", "gnome"]:
		scene.game.setup([kind], Vector2(4, 0))
		scene.game.warden_pos = scene.game.hero_pos + Vector2.UP
		scene._spawn()
		scene._physics_process(scene.game.warden.windup - 0.18)
		tree.root.push_input(key)
		for i in 12:
			scene._physics_process(DT)
		var foe: Figure = scene.warden
		var tip := Vector3.FORWARD * -foe._weapon.mesh.get_aabb().position.z
		var diverted := foe.to_local(foe._weapon.to_global(tip))
		var reference := Figure.new(true, kind)
		tree.root.add_child(reference)
		reference.pose(0.0, false, 1.0, -1.0, false)
		var direct := reference.to_local(reference._weapon.to_global(tip))
		reference.free()
		check.call(absf(diverted.x - direct.x) > 0.4 and scene.game.hero.hp == 100
			and scene.game.warden.hp == scene.game.warden.max_hp,
			"Die Parade lenkt die Waffe vor dem Gegentreffer seitlich ab bei " + kind)
	_heavy_hit(scene, check)
	_volley(scene, check)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _heavy_hit(scene, check: Callable) -> void:
	var game: Encounter = scene.game
	var pack: Inventory = scene.journey.inventory
	var maul := Loot.make("maul")
	pack.pickup(maul)
	pack.equip(maul)
	scene._change()
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_axe", "skeleton_sword", "skeleton_pike"], Vector2.ZERO,
		[Vector2(-4, -2), Vector2(-3, 2), Vector2(-4, 6)])
	scene._spawn()
	game.attack(1)
	for tick in roundi(game.hero.windup / DT):
		scene._physics_process(DT)
	check.call(game.enemies[1].fighter.hp == 0 and scene._shock > 0.0, "Schwerer Treffer löst Kamerabeben aus")
	var shooter := game.enemies[0].fighter
	var start := shooter.progress()
	var before := game.enemies[2].pos
	for tick in 3:
		scene._physics_process(DT)
	check.call(is_equal_approx((shooter.progress() - start) * shooter.windup, 3 * DT)
		and is_equal_approx(game.hero.progress() * game.hero.recovery, 3 * DT),
		"Ausholen und eigene Erholung laufen nach dem Hammertreffer in Echtzeit weiter")
	check.call(is_equal_approx(before.distance_to(game.enemies[2].pos),
		Encounter.Enemy.SPEED.skeleton_pike * 3 * DT), "Ein Verfolger läuft beim Treffer mit voller Geschwindigkeit")


func _volley(scene, check: Callable) -> void:
	var game: Encounter = scene.game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_axe", "skeleton_axe"], Vector2.ZERO, [Vector2(-4, -1), Vector2(-2, -1)])
	scene._spawn()
	scene._physics_process(DT)
	check.call(game.enemies[1].volley and scene._warning == game.enemies[0]
		and not scene.threat.visible and not scene.volley.visible, "Eine Salve zeigt keine roten Schussbahnen")
