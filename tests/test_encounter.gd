extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")


func run(check: Callable) -> void:
	_test_movement(check)
	_test_chase(check)
	_test_duel(check)
	_test_switch(check)
	_watch(check)
	_lure_choice(check)
	_lure_chase(check)
	_aimed_wall(check)
	_ranged_hits(check)


func _salt() -> Descent:
	var run := Descent.new(1873)
	run.depth = 1
	run.restore(Dungeon.ENTRY, [], true, 100)
	return run


func _watch(check: Callable) -> void:
	var run := _salt()
	var game := run.game
	if game.enemies.size() != 2:
		check.call(false, "Zwei einzelne Wachposten im Salzstollen")
		return
	var archer := game.enemies[0]
	var lancer := game.enemies[1]
	game.hero_pos = Vector2(-1.3, 1.31)
	lancer.pos = Vector2(-1.3, -4.5)
	check.call(game.hero_pos.distance_to(archer.pos) < Encounter.ALERT_DISTANCE
		and not game.room.clear(game.hero_pos, archer.pos), "Fels deckt nur gegen den Schützen")
	run.advance(0.1)
	check.call(not game.alert, "5,81 m bei Sicht und weniger als 5,8 m in Deckung sind sicher")
	game.hero_pos.y = 1.3
	run.advance(0.1)
	check.call(game.alert and lancer.pos.y > -4.5 and game.warden == lancer.fighter
		and archer.fighter.phase == Fighter.Phase.IDLE, "Bei genau 5,8 m bemerkt nur der Gratspieß den Pilger")
	lancer.pos = game.hero_pos + Vector2.UP
	run.advance(0.6)
	check.call(game.parry(), "Der einzeln angelockte Spieß lässt sich parieren")
	lancer.fighter.hp = 1
	game.hold(Vector2.UP)
	run.advance(0.5)
	var after := game.hero_pos
	run.advance(0.2)
	check.call(lancer.fighter.hp == 0 and game.warden == archer.fighter and not game.attacking
		and game.hero_pos == after and run.fighting(), "Dauerangriff läuft der wartenden Wache nicht nach")
	run.attack(0)
	run.advance(0.1)
	check.call(game.attacking and game.hero_pos != after, "Ein Klick auf die verbliebene Wache bewegt die Figur")


func _lure_choice(check: Callable) -> void:
	var game := Encounter.new()
	var magic := Descent.Magic.new(42)
	var skills := Descent.Skills.new()
	skills.learn("lure", ["fen"])
	game.hero_pos = Vector2(-1, 2)
	var kinds := ["lancer", "gnome", "hound", "skeleton_sword", "gnome", "skeleton_pike"]
	var points := [Vector2(-1, 0.5), Vector2(-1, -3), Vector2(-6, 2), Vector2(-1, 5),
		Vector2(2, 6), Vector2(-5, 2)]
	game.setup(kinds, Vector2.ZERO, points)
	game.alert = true
	var foes := game.enemies
	foes[0].begin_attack(game.hero_pos, game.hero_pos, game.room)
	var tip := foes[0].end
	check.call(magic.cast("lure", game, skills).is_empty(), "Drei Verfolger trotz Deckung und Schlagbahn")
	if magic.active.is_empty():
		return
	var echo = magic.active[0]
	check.call(echo.followers == [foes[3], foes[5], foes[2]],
		"Die nächsten drei sichtbaren Verfolger, bei 5 m zuerst die frühere Wache")
	game.advance(foes[0].fighter.windup)
	check.call(foes[0].end == tip and game.hero.hp == 100 - foes[0].fighter.damage,
		"Die begonnene Schlagbahn trifft unverändert")
	magic.advance(2.0, game)
	for i in foes.size():
		foes[i].pos = points[i]
	check.call(magic.cast("lure", game, skills).is_empty() and magic.active[0].followers == [foes[4]],
		"Nur die zuvor überzählige Wache lässt sich in derselben Welle noch täuschen")


func _lure_chase(check: Callable) -> void:
	var game := Encounter.new()
	var magic := Descent.Magic.new(42)
	var skills := Descent.Skills.new()
	skills.learn("lure", ["fen"])
	game.hero_pos = Vector2(-3, 3)
	var kinds := ["hound", "archer", "skeleton_axe", "mage", "cantor", "stalker", "vampire",
		"stag", "owl", "moth", "boss", "warden", "gnome", "troll", "lancer", "skeleton_sword", "gnome", "hound"]
	var points := []
	points.resize(kinds.size())
	points.fill(Vector2(2.8, 3))
	points[0] = Vector2(0, 3)
	game.setup(kinds, Vector2.ZERO, points, true)
	for i in range(1, kinds.size()):
		game.enemies[i].fighter.take_damage(1)
	game.enemies[12].leap = 0.2
	game.enemies[13].emergence = 0.2
	game.enemies[14].fighter.begin_attack()
	game.enemies[14].fighter.interrupt()
	game.enemies[15].pos = game.hero_pos + Vector2.UP
	game.enemies[16].fighter.begin_attack()
	game.enemies[17].fighter.take_damage(100)
	check.call(magic.cast("lure", game, skills).is_empty() and game.enemies[0].waiting
		and magic.active[0].followers.is_empty(), "Ruhende, Fernkämpfer, Hüter und Gegner in anderen Aktionen bleiben frei")
	magic.end_wave()
	game.setup(["hound"], Vector2(4, 1))
	game.warden_pos = Vector2(0, 3)
	game.alert = true
	check.call(magic.cast("lure", game, skills).is_empty(), "Der laufende Hetzer folgt dem Echo")
	game.move_to(Vector2(-3, 6))
	game.advance(0.7)
	magic.advance(0.7, game)
	check.call(game.warden_pos == Vector2(-3, 3) and game.hero_pos == Vector2(-3, 6),
		"Die Figur läuft ungehindert weiter und der Hetzer erreicht das Echo")
	game.advance(0.1)
	check.call(game.warden_pos.y > 3, "Schon bei Ankunft kehrt der Hetzer zur Verfolgung zurück")
	magic.advance(2.0, game)
	check.call(magic.cast("lure", game, skills).is_empty() and magic.active[0].followers.is_empty(),
		"Der Hetzer lässt sich in derselben Welle kein zweites Mal täuschen")
	magic.end_wave()
	game.setup(["hound"], Vector2(4, 1))
	game.warden_pos = Vector2(-3, 3)
	game.alert = true
	check.call(magic.cast("lure", game, skills).is_empty(), "Neue Welle, neuer Hetzer")


func _aimed_wall(check: Callable) -> void:
	var run := _salt()
	var game := run.game
	run.skills.learn("wall")
	game.hero_pos = Vector2(-1.3, 1.31)
	var empty := game.hero_pos + Vector2.DOWN * 2
	check.call(run.cast_spell("wall", empty).is_empty() and run.skills.mana == 70,
		"Die Flammenwand lässt sich vor dem ersten Alarm frei setzen")
	for step in 241:
		run.advance(1.0 / 60)
	check.call(not run.fighting() and game.enemies.all(func(foe): return foe.waiting)
		and run.magic.active.is_empty(), "Eine leere Wand weckt auch nach vier Sekunden niemanden")
	var lancer := game.enemies[1]
	# Die Mitte 1,3 m hinter den Spieß legen, damit der Schütze außerhalb bleibt.
	check.call(run.cast_spell("wall", lancer.pos + Vector2.UP * 1.3).is_empty() and not game.alert,
		"Beim Zielen aus der Ferne bleibt es bis zum ersten Treffer ruhig")
	run.advance(1.0 / 60)
	check.call(run.fighting() and game.enemies[0].waiting and not lancer.waiting
		and run.magic.hits == [1], "Nur der getroffene Gratspieß wird durch den Brand alarmiert")
	run.restore(Dungeon.ENTRY, [], true, 100)
	run.game.hero_pos = Vector2(-1.3, 1.31)
	run.cast_spell("wall", run.game.enemies[1].pos)
	run.advance(1.0 / 60)
	check.call(run.magic.hits == [0, 1] and run.game.enemies.all(func(foe): return not foe.waiting),
		"Liegt die Mitte direkt auf dem Gratspieß, brennen beide Posten")


func _ranged_hits(check: Callable) -> void:
	var run := _salt()
	var game := run.game
	if game.enemies.size() != 2:
		return
	var first := game.enemies[0]
	var second := game.enemies[1]
	game.hero_pos = Vector2(-5, 7)
	first.pos = Vector2(2, 7)
	second.pos = Vector2(7, 7)
	run.skills.learn("ring")
	run.skills.learn("fireball")
	check.call(run.cast_spell("ring").is_empty(), "Flammenring ohne Gegner in der Nähe")
	run.advance(0.2)
	check.call(not game.alert and run.cast_spell("fireball").is_empty()
		and not game.alert, "Leerer Ring und fliegender Feuerball lösen keinen Alarm aus")
	run.advance(0.6)
	run.advance(0.1)
	check.call(game.alert and first.pos.x < 2 and second.pos == Vector2(7, 7),
		"Ein Treffer jenseits von 5,8 m weckt nur das Opfer")

	run = _salt()
	game = run.game
	game.hero_pos = Vector2(-5, 7)
	game.enemies[0].pos = Vector2(1.1, 7)
	game.enemies[1].pos = Vector2(1.1, 8.2)
	run.skills.learn("fireball")
	run.cast_spell("fireball")
	run.advance(0.6)
	run.advance(0.1)
	check.call(game.enemies.all(func(foe): return foe.pos.x < 1.1 and foe.fighter.hp < foe.fighter.max_hp),
		"Eine Explosion weckt auch das zweite getroffene Ziel außerhalb des Sichtradius")

	run = _salt()
	game = run.game
	game.hero_pos = Vector2(-5, 7)
	game.enemies[0].pos = Vector2(1.1, 7)
	game.enemies[1].pos = Vector2(4, 7)
	run.skills.calling = "ranger"
	check.call(run.skills.select("briar") and run.cast().is_empty() and run.fighting()
		and not game.enemies[0].waiting and game.enemies[1].waiting,
		"Der Dornenfächer alarmiert sofort nur die getroffene Wache")


func _test_switch(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-4, 3)
	game.warden_pos = Vector2(-3, 3)
	var pack := Inventory.new()
	var dirk := Loot.make("dirk")
	var maul := Loot.make("maul")
	for weapon in [dirk, maul]:
		pack.pickup(weapon)
	pack.equip(dirk)
	pack.apply_to(game.hero)
	game.attack()
	game.advance(game.hero.windup - 0.01)
	pack.equip(maul)
	pack.apply_to(game.hero)
	game.advance(game.hero.windup - 0.01)
	check.call(game.warden.hp == 100, "Der Wechsel startet das Ausholen des Hammers von vorn")
	game.advance(0.01)
	var after := 100 - pack.damage()
	check.call(game.warden.hp == after, "Ein Klick löst auch nach dem Wechsel genau einen Treffer aus")
	var wait := game.hero.recovery
	pack.equip(dirk)
	pack.apply_to(game.hero)
	game.advance(wait - 0.01)
	check.call(game.hero.phase == Fighter.Phase.RECOVERY, "Der Dolch verkürzt keine laufende Erholung")
	game.advance(0.01)
	game.advance(0.05)
	check.call(game.hero.phase == Fighter.Phase.WINDUP, "Der Folgeangriff beginnt ohne neuen Klick")
	game.move_to(Vector2(-5, 3))
	game.advance(0.25)
	check.call(game.warden.hp == after and not game.attacking, "Ein Bodenklick bricht den Folgeangriff ab")


func _test_movement(check: Callable) -> void:
	for fps: int in [30, 120]:
		var game := Encounter.new()
		var start := game.hero_pos
		var goal := start + Vector2(0, 3)
		check.call(not game.move_to(Vector2(50, 50)), "Unerreichbares Ziel wird abgewiesen")
		game.move_to(start + Vector2.LEFT)
		game.advance(1.0 / fps)
		check.call(game.hero_pos.x < start.x, "Erster Klick bewegt die Figur")
		var distance := game.hero_pos.distance_to(goal)
		game.move_to(goal)
		var frames := 0
		while game.hero_pos != goal and frames < fps * 2:
			game.advance(1.0 / fps)
			frames += 1
		var duration := float(frames) / fps
		check.call(game.hero_pos == goal and absf(duration - distance / game.HERO_SPEED) <= 1.0 / fps,
			"Zielwechsel und Laufzeit bei %d Hz" % fps)
		check.call(not game.alert, "Außerhalb des Erkennungsradius bleibt der Hüter stehen")


func _test_chase(check: Callable) -> void:
	var game := Encounter.new()
	game.hero_pos = Vector2(-3, -1)
	game.warden_pos = Vector2(1, -1)
	var safe := true
	for i in 300:
		game.advance(1.0 / 60)
		safe = safe and game.room.walkable(game.warden_pos)
		if game.warden.phase == Fighter.Phase.WINDUP:
			break
	check.call(safe and game.warden.phase == Fighter.Phase.WINDUP,
		"Der Hüter verfolgt die Figur um die Säule bis zum Ausholen")
	check.call(game.hero.hp == game.hero.max_hp, "Ankündigung vor dem ersten Schaden")
	game.move_to(Vector2(-7, -1))
	for i in 60:
		game.advance(1.0 / 60)
	check.call(game.warden.phase == Fighter.Phase.RECOVERY and game.hero.hp == game.hero.max_hp,
		"Rechtzeitige Flucht lässt den Hammer ins Leere gehen")


func _test_duel(check: Callable) -> void:
	var game := Encounter.new()
	game.attack()
	for i in 900:
		game.advance(1.0 / 60)
	check.call(game.finished() and game.hero.hp == 0 and game.warden.hp > 0,
		"Ohne Ausweichen verliert die Figur")
	var fallen := game.hero_pos
	game.move_to(Vector2.ZERO)
	game.attack()
	game.advance(1.0)
	check.call(game.hero_pos == fallen, "Nach dem Tod sind Spielaktionen gesperrt")

	game = Encounter.new()
	game.attack()
	for i in 1800:
		if game.finished():
			break
		if game.warden.phase == Fighter.Phase.WINDUP and game.warden.progress() > 0.45:
			var retreat := game.hero_pos.direction_to(game.warden_pos) * -2.5
			if not game.move_to(game.hero_pos + retreat):
				game.move_to(game.hero_pos + retreat.orthogonal())
		elif game.warden.phase != Fighter.Phase.WINDUP:
			game.attack()
		game.advance(1.0 / 60)
	check.call(game.finished() and game.warden.hp == 0 and game.hero.hp > 0,
		"Ein Sieg ist mit Angriff und Ausweichen erreichbar")
