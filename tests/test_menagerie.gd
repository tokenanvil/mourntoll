extends RefCounted

const Arena = preload("res://game/arena.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Magic = preload("res://game/magic.gd")
const ShaftWaves = preload("res://game/shaft_waves.gd")
const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const KINDS := [
	"black_knight", "bell_golem", "bridge_troll", "dark_wolf",
	"giant_rat", "thorn_widow", "salt_scorpion", "ore_beetle",
	"shaft_bat", "bog_toad", "shard_witch", "chain_penitent",
	"plague_reeve", "wick_mother", "coin_eater", "root_elder",
	"frost_serpent", "slag_boar", "deep_kraken", "ash_drake",
]


func run(check: Callable) -> void:
	for kind in KINDS:
		check.call(Enemy.STATS.has(kind) and Enemy.SPEED.has(kind) and Enemy.NAMES.has(kind),
			"Kampfprofil, Tempo und Name für " + kind)
	_halls(check)
	_fixed_group(check)
	_early_clear(check)
	_arenas(check)
	_strikes(check)
	_impacts(check)
	_counterplay(check)


func _halls(check: Callable) -> void:
	for seed_value in [42, 1874, 32107]:
		var seen := {}
		for depth in 3:
			var run := Descent.new(seed_value)
			if depth > 0:
				run.depth = depth
				run.restore(Dungeon.ENTRY, [], true, 100)
				run._wave = run._waves.size() - 1
				run._setup_wave()
			run.game.alert = true
			var start := 0
			var posted := run.game.living()
			var count := 0
			for i in 601:
				if i:
					run.game.advance(Pilgrim.STEP)
				for index in range(start, run.game.enemies.size()):
					var foe := run.game.enemies[index]
					if foe.kind in KINDS:
						count += 1
						seen[foe.kind] = true
						check.call((foe.emergence == 0) == (index < posted) and foe.fighter.phase == Fighter.Phase.IDLE
							and foe.pos.distance_to(run.game.hero_pos) >= 3.0
							and not run.game.room.path(foe.pos, run.game.hero_pos).is_empty(),
							"Freier, erreichbarer Platz ohne Soforttreffer für " + foe.kind)
				start = run.game.enemies.size()
				if not run.game.reserve:
					break
				for foe in run.game.enemies:
					foe.fighter.take_damage(999)
			check.call(count == (40 if depth == 0 else 31), "Große gemischte Gruppe auf Ebene %d" % (depth + 1))
		check.call(seen.size() == 20, "Alle zwanzig Arten sind im normalen Abstieg erreichbar")


func _fixed_group(check: Callable) -> void:
	for seed_value in [42, 1873, 999999999]:
		var run := Descent.new(seed_value)
		var game := run.game
		var positions := game.enemies.map(func(foe): return foe.pos)
		run.advance(15.0)
		check.call(not game.alert and game.living() == 23 and game.reserve == 31
			and positions == game.enemies.map(func(foe): return foe.pos),
			"23 von 54 Gegnern warten auch nach 15 Sekunden an ihren Plätzen")
		game.alert = true
		game._reinforce(30.0)
		check.call(game.living() == 23 and game.reserve == 31, "Eine volle Halle staut keinen Nachschub an")
		for foe in game.enemies:
			foe.fighter.take_damage(999)
		check.call(run.guarded() and not run.travel(Dungeon.HUB),
			"Auch ein sofortiger Sieg über die erste Reihe überspringt niemanden")
		game._reinforce(30.0)
		check.call(game.living() == 4 and game.enemies.size() + game.reserve == 54,
			"Auch bei langem Zeitschritt erscheint höchstens ein Trupp")
		game._reinforce(0.64)
		check.call(game.living() == 4, "Kein aufgestauter Trupp direkt nach dem ersten")
		var first := game.enemies[23].pos
		game._reinforce(0.02)
		check.call(game.living() == 8 and game.enemies[27].pos.distance_to(first) > 5.0,
			"Der zweite Trupp nutzt einen anderen Zugang")
		var rising := game.living()
		var peak := rising
		for tick in 480:
			if tick % 60 == 0:
				for foe in game.enemies:
					foe.fighter.take_damage(999)
			var start := game.enemies.size()
			run.advance(Pilgrim.STEP)
			peak = maxi(peak, game.living())
			for i in range(start, game.enemies.size()):
				if game.enemies[i].emergence > 0:
					rising += 1
		check.call(rising == 31 and peak <= 23 and game.enemies.size() == 54 and game.reserve == 0,
			"Alle 31 Nachrücker erscheinen in kleinen Gruppen")
		check.call(Pilgrim.fight(run), "Auch die zweite Reihe ist besiegbar")
		run.advance(30.0)
		check.call(not run.guarded() and game.living() == 0, "Die geräumte Halle bleibt leer")


func _early_clear(check: Callable) -> void:
	var run := Descent.new(1873)
	var game := run.game
	game.alert = true
	run.advance(0.31)
	for enemy in game.enemies:
		enemy.fighter.take_damage(999)
	check.call(run.guarded() and not run.travel(Dungeon.HUB) and run.ground().is_empty(),
		"Ein früher Rundumschlag überspringt die laufende Verstärkung nicht")
	run.advance(0.31)
	check.call(game.warden.hp > 0 and game.target_index == 23
		and game.enemies.size() + game.reserve == 54, "Das erste Rudel übernimmt den freien Zielplatz")
	check.call(Pilgrim.fight(run) and game.enemies.size() == 54 and run.ground().size() == 1,
		"Der letzte Nachzügler gibt genau eine Raumprämie frei")


func _arenas(check: Callable) -> void:
	var found := {}
	for wave in range(2, 31):
		var arena := Arena.new(32107, wave)
		for index in arena.total():
			var kind := arena.kind(index)
			if kind in KINDS:
				found[kind] = true
				check.call(index < Arena.FORMATION.size() and not arena.boss(), "Kreaturen unter den ersten zwölf Angreifern")
	check.call(found.size() == 20, "Alle Arten kämpfen auch in der Arena")
	found.clear()
	for number in range(1, 41):
		for index in [0, 2, 4, 6, 8, 10]:
			var shaft := ShaftWaves.new(number, index)
			for group in shaft.groups:
				for i in group.kinds.size():
					if group.kinds[i] in KINDS:
						found[group.kinds[i]] = true
						check.call(group == shaft.groups[0] and not group.boss and group.elites[i] == 0,
							"Die erste Schachtgruppe behält alle Eliten und ihre Nachfolger")
	check.call(found.size() == 20, "Alle Arten erreichen den zweiten Schacht")


func _duel(kind: String, distance := 1.25) -> Encounter:
	var game := Encounter.new()
	game.hero_pos = Vector2(0, 2)
	game.setup([kind], Vector2(-6, 2))
	game.warden_pos = game.hero_pos + Vector2.LEFT * distance
	game.enemies[0].begin_attack(game.hero_pos, game.hero_pos, game.room)
	return game


func _strikes(check: Callable) -> void:
	for kind in ["black_knight", "bell_golem", "coin_eater", "ash_drake"]:
		for side in [false, true]:
			var game := _duel(kind)
			if side:
				game.hero_pos = game.warden_pos + (Vector2.UP if kind == "ash_drake" else Vector2.LEFT) * 1.25
			var enemy := game.enemies[0]
			check.call(enemy.contains(game.hero_pos) == (kind == "bell_golem" or not side),
				"Die Angriffsfläche bleibt beim Ausweichen stehen · " + kind)
			game.attack()
			game.advance(game.hero.windup)
			var damage := 8 if kind == "black_knight" else 15
			check.call(game.warden.max_hp - game.warden.hp == (30 if side or kind == "bell_golem" else damage),
				"Die Klinge beachtet Schild, Glockenloch und Flanke · " + kind)
	var game := _duel("bell_golem")
	var position := game.warden_pos
	game.push_wave([0])
	game.advance(game.warden.windup)
	var hurt := game.hero.hp
	game.advance(Enemy.AFTERSHOCK_DELAY)
	check.call(game.warden_pos == position and game.hero.hp == hurt - Enemy.AFTERSHOCK_DAMAGE,
		"Die Glocke widersteht dem Schub und trifft am selben Ort ein zweites Mal")
	game = _duel("chain_penitent", 0.6)
	game.advance(game.warden.windup)
	check.call(game.hero.hp == 100, "Direkt an der Hand verfehlt die Kette den Pilger")


func _impacts(check: Callable) -> void:
	for kind in ["bog_toad", "deep_kraken", "chain_penitent", "bridge_troll", "slag_boar"]:
		var game := _duel(kind, 2.0)
		var before := game.hero_pos
		game.advance(game.warden.windup)
		var push: bool = kind in ["bridge_troll", "slag_boar"]
		check.call((game.hero_pos.x > before.x if push else game.hero_pos.x < before.x)
			and game.room.can_step(before, game.hero_pos), "Schub oder Sog mit freier Bahn · " + kind)
	var game := _duel("bridge_troll")
	game.hero_pos = Vector2(7.1, 2)
	game.warden_pos = Vector2(5.8, 2)
	game.warden.cancel_attack()
	game.enemies[0].begin_attack(game.hero_pos, game.hero_pos, game.room)
	game.warden.hp -= 10
	game.advance(game.warden.windup)
	check.call(game.room.walkable(game.hero_pos) and game.warden.hp == game.warden.max_hp - 3,
		"Der Troll heilt am Treffer, sein Schub endet vor der Wand")
	game = _duel("giant_rat", 1.0)
	game.advance(game.warden.windup)
	check.call(game.effects.scent > 0, "Ratten nehmen Witterung auf")
	game.setup(["shaft_bat"], Vector2(-6, 2))
	check.call(game.effects.scent == 0, "Beim Wellenwechsel verfliegt die Spur")
	game = _duel("frost_serpent")
	game.advance(game.warden.windup)
	check.call(game.effects.pace() > 0 and game.effects.pace() < 1, "Der erste Biss verlangsamt")
	game.advance(game.warden.recovery)
	game.advance(game.warden.windup)
	check.call(game.effects.pace() == 0, "Zwei Bisse vor dem Auftauen frieren fest")
	game = _duel("wick_mother")
	game._add_enemy("giant_rat", Vector2(0, 4))
	game.enemies[1].fighter.hp = 5
	game.advance(game.warden.windup)
	check.call(game.enemies[1].fighter.hp == 14, "Die Dochtmutter versorgt eine verwundete Wache")


func _counterplay(check: Callable) -> void:
	for flanked in [false, true]:
		var wolves := _duel("dark_wolf")
		if flanked:
			wolves._add_enemy("dark_wolf", Vector2(0, 3.2))
		wolves.advance(wolves.warden.windup)
		check.call((wolves.effects.pace() < 1.0) == flanked, "Nur der Zangenangriff des Rudels bremst")
	for kind in ["ash_drake", "root_elder", "frost_serpent", "slag_boar"]:
		var fire := _duel(kind)
		var burn := Magic.new(22)
		burn._hit(fire, 0, 12, null, fire.hero_pos)
		var expected := 6 if kind in ["ash_drake", "slag_boar"] else 24
		check.call(fire.warden.max_hp - fire.warden.hp == expected, "Feuerstärke gegen " + kind)
	for kind in ["thorn_widow", "root_elder", "deep_kraken", "salt_scorpion", "plague_reeve"]:
		var game := _duel(kind)
		game.advance(game.warden.windup)
		check.call(game.effects.poison > 0 or game.effects.bound > 0, "Festhalten oder Gift · " + kind)
		game.attack()
		game.advance(game.hero.windup)
		check.call(game.effects.pace() == 1 and game.effects.poison == 0, "Ein Gegentreffer befreit · " + kind)
	var game := _duel("plague_reeve")
	game.advance(game.warden.windup)
	var hp := game.hero.hp
	game.advance(1.6)
	check.call(game.hero.hp == hp - 6, "Ohne Gegentreffer wirkt das Gift einmal nach")
	game = _duel("ore_beetle")
	game.advance(game.warden.windup - 0.1)
	check.call(game.parry(), "Die Zangen lassen sich einmal abwehren")
	game.advance(0.1)
	check.call(game.effects.jammed > 0 and game.hero.hp == 100, "Die Zangen blockieren die nächste Parade")
	game = _duel("shard_witch")
	var spells := Magic.new(22)
	var skills := Descent.Skills.new()
	skills.spells.append("fireball")
	spells.cast("fireball", game, skills)
	spells.advance(0.25, game)
	check.call(game.hero.hp == 91 and game.warden.hp == game.warden.max_hp, "Der Spiegel wirft den Feuerball zurück")
	game.attack()
	game.advance(game.hero.windup)
	check.call(not game.enemies[0].mirror, "Der erste Hieb bricht den Spiegel")
