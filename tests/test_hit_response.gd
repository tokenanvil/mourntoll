extends RefCounted

const Duel = preload("res://game/duel.gd")
const Figure = preload("res://art/figure.gd")
const Effects = preload("res://art/battle_effects.gd")
const Spray = preload("res://art/hit_particles.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	for kind in ["hero"] + Figure.Enemy.STATS.keys():
		_sway(kind, check)
	_footwork(check)
	_storm(check)
	_stains(check)
	_damage(check)
	_walls(check)
	_numbers(check)
	await _duel(check)


func _damage(check: Callable) -> void:
	var fighter := Duel.Fighter.new(Duel.Fighter.HERO)
	var lost := []
	check.call(fighter.has_signal("health_lost"), "Effekt erfährt den wirklichen Lebensverlust")
	if not fighter.has_signal("health_lost"):
		return
	fighter.connect("health_lost", func(amount, _origin, _cause, killed): lost.append([amount, killed]))
	fighter.hp = 7
	fighter.take_damage(5, true)
	fighter.take_damage(0)
	fighter.take_damage(12)
	fighter.take_damage(3)
	check.call(lost == [[3, false], [4, true]], "Schutz, Übermaß und Tod genau einmal")


func _walls(check: Callable) -> void:
	var fx := Effects.new()
	fx.fit_floor(Duel.Encounter.Room.new(), Vector2.INF, null)
	var at := Vector3(2.5, 0, -4)
	for i in 33:
		fx.impact("gnome", at, Vector3.RIGHT, true, 1.0, 1.25)
	var walls := fx._impacts.get_node_or_null("Walls") as MultiMeshInstance3D
	check.call(walls != null and walls.multimesh.visible_instance_count == 32, "Die 33. Wandspur ersetzt die erste")
	if walls:
		fx.reset()
		fx.impact("skeleton_sword", at, Vector3.RIGHT, true)
		fx.impact("gnome", at, Vector3.LEFT, true)
		check.call(walls.multimesh.visible_instance_count == 0, "Nur Blut in Richtung Wand hinterlässt dort eine Spur")
	fx.free()


func _numbers(check: Callable) -> void:
	var hud := preload("res://art/hud.gd").new()
	var selected := Duel.Enemy.new("gnome", Vector2.ONE)
	hud.record_damage(selected, 2, true)
	hud.advance_numbers(0.12)
	hud.record_damage(selected, 3, true)
	for i in 12:
		hud.record_damage(Duel.Enemy.new("hound", Vector2.RIGHT * i), 4, false)
	check.call(hud.numbers.size() == 6 and hud.numbers[0].amount == 5,
		"Die sechste Zahl verdrängt keine Treffer am Ziel")
	hud.advance_numbers(0.13)
	hud.record_damage(selected, 1, true)
	hud.advance_numbers(0.47)
	check.call(hud.numbers.size() == 1 and hud.numbers[0].amount == 1, "Nach 0,6 s bleibt nur der spätere Treffer")
	hud.free()


func _sway(kind: String, check: Callable) -> void:
	var f := Figure.new(kind != "hero", kind)
	f.bright = false
	f.pose(0.3, false, -1, -1, false)
	var rest := f._hips.transform * f._chest.transform
	f.reset()
	f.hit(Vector3.BACK, &"heavy")
	f.pose(0.3, false, -1, -1, false)
	var bent := f._hips.transform * f._chest.transform
	check.call(bent.origin.distance_to(rest.origin) > 0.035 or bent.basis.y.distance_to(rest.basis.y) > 0.06,
		"%s fängt das Gewicht noch nach dem kurzen Rückstoß ab" % kind)
	f.pose(1.0, false, -1, -1, false)
	check.call(not f._response.active and f._response.shift == Vector3.ZERO
		and f._response.turn == Vector3.ZERO, "%s findet ins Gleichgewicht zurück" % kind)
	f.hit(Vector3.LEFT)
	f.pose(DT, true, 0.4, -1, false)
	f.reset()
	f.pose(0.3, false, -1, -1, false)
	check.call(rest.is_equal_approx(f._hips.transform * f._chest.transform),
		"%s übernimmt kein Wanken in den nächsten Raum" % kind)
	f.free()


func _footwork(check: Callable) -> void:
	var f := Figure.new(true, "skeleton_sword", true)
	f.hit(Vector3.BACK)
	f.pose(0.1, false, -1, -1, false)
	check.call(f._gait._resting and f._response.turn.x > 0.12,
		"Die Truppwache reagiert beim leichten Treffer mit ruhenden Beinen")
	f.hit(Vector3.BACK, &"heavy")
	f.pose(0.16, false, -1, -1, false)
	check.call(not f._gait._resting and f._response.step.y > 0.08,
		"Beim schweren Treffer macht auch die Truppwache einen Schritt")
	f.free()


func _storm(check: Callable) -> void:
	var fx := Effects.new()
	var spray := fx._impacts
	var count := fx.get_child_count()
	fx.impact("hero", Vector3.ZERO, Vector3.RIGHT, false)
	for i in 200:
		fx.impact("skeleton_sword", Vector3.RIGHT * i, Vector3.BACK, false)
	fx.advance(DT)
	var batch := spray.multimesh
	check.call(batch.visible_instance_count == batch.instance_count and batch.instance_count <= 64
		and fx.get_child_count() == count and fx.active.is_empty() and batch.mesh.get_surface_count() == 1,
		"200 Einschläge teilen ein festes Kontingent ohne zusätzliche Knoten oder CPU-Funken")
	fx.advance(1.2)
	check.call(spray._hero_slot == 0 and batch.visible_instance_count == 1,
		"Nach dem Zerfall der Splitter bleibt der frühere Spielertreffer sichtbar")
	fx.advance(0.6)
	check.call(batch.visible_instance_count == 0, "Nach dem Ausklingen endet die Fluganimation")
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		fx.impact(kind, Vector3.ZERO, Vector3.LEFT, true)
		check.call(Spray.medium(kind) == Spray.Medium.BONE and fx.marks.is_empty(),
			"%s verliert auch beim Tod nur Knochensplitter" % kind)
	for kind in ["hero", "hound", "troll", "vampire"]:
		check.call(Spray.medium(kind) == Spray.Medium.BLOOD, "%s blutet" % kind)
	check.call(Spray.medium("bell_golem") == Spray.Medium.METAL
		and Spray.medium("root_elder") == Spray.Medium.WOOD, "Metall und Holz splittern ohne Blut")
	fx.reset()
	check.call(batch.visible_instance_count == 0, "Raumwechsel entfernt auch laufende Flugbahnen")
	fx.free()


func _stains(check: Callable) -> void:
	var fx := Effects.new()
	var spray := fx._impacts
	var origin := Vector3(2, 0.4, -3)
	fx.impact("hound", origin, Vector3.RIGHT, false)
	fx.advance(2.0)
	var floor_batch := spray.get_node_or_null("Stains") as MultiMeshInstance3D
	check.call(floor_batch != null and floor_batch.visible and spray.visible,
		"Blut bleibt nach dem Flug als eigene Bodenspur liegen")
	if not floor_batch:
		fx.free()
		return
	var stains := floor_batch.multimesh
	var material := floor_batch.material_override as ShaderMaterial
	var wet_time: float = material.get_shader_parameter("elapsed")
	check.call(stains.visible_instance_count == 1 and spray.multimesh.visible_instance_count == 0,
		"Die Spur bleibt am Einschlag und gibt den Platz für neue Flugbahnen frei")
	fx.advance(45.0)
	var dry_time: float = material.get_shader_parameter("elapsed")
	check.call(dry_time > wet_time and stains.visible_instance_count == 1,
		"Die Spielzeit trocknet die Spur, ohne sie zu entfernen")
	fx.bright = false
	fx.advance(60.0)
	check.call(material.get_shader_parameter("elapsed") == dry_time
		and material.get_shader_parameter("light_gain") < 1.0,
		"Trockene Spuren brauchen keine Zeitupdates und folgen dem gedämpften Licht")
	for kind in ["skeleton_sword", "bell_golem", "root_elder"]:
		fx.impact(kind, Vector3.ZERO, Vector3.LEFT, false)
	fx.advance(2.0)
	check.call(stains.visible_instance_count == 1,
		"Splitter hinterlassen kein Blut und verdrängen keine trockene Spur")
	fx.impact("hero", Vector3.ZERO, Vector3.LEFT, false)
	check.call(stains.visible_instance_count == 2, "Frisches und trockenes Blut bleiben gemeinsam liegen")
	# Ohne Grafikgerät liefert Godot nur leere Instanzpuffer.
	if DisplayServer.get_name() != "headless":
		check.call(stains.get_instance_transform(0).origin.is_equal_approx(origin)
			and stains.get_instance_custom_data(1).r > stains.get_instance_custom_data(0).r,
			"Spuren behalten ihren eigenen Auftreffort und Zeitstempel")
	var children := spray.get_child_count()
	for wave in 10:
		for i in 60:
			fx.impact("hound", Vector3(i, 0, wave), Vector3.BACK, false)
		fx.advance(0.4)
	check.call(stains.visible_instance_count == stains.instance_count and stains.instance_count <= 256
		and stains.mesh.get_surface_count() == 1 and spray.get_child_count() == children
		and fx.active.is_empty() and fx.marks.is_empty(),
		"600 Treffer nutzen einen festen Bodenpuffer ohne Einzelknoten oder CPU-Spuren")
	fx.advance(45.0)
	check.call(stains.visible_instance_count == stains.instance_count
		and spray.multimesh.visible_instance_count == 0 and material.get_shader_parameter("elapsed") > dry_time,
		"Nach dem Ansturm trocknen die jüngsten Spuren ohne weitere Fluganimation")
	fx.reset()
	check.call(stains.visible_instance_count == 0 and not spray.visible,
		"Raumwechsel entfernt frische und trockene Spuren")
	fx.free()


func _duel(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-hits-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	var game := scene.game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["hound", "skeleton_sword"], Vector2.ZERO, [Vector2(-5, 2), Vector2(-3, 2)])
	scene._spawn()
	var foe := game.enemies[1]
	foe.begin_attack(game.hero_pos, game.hero_pos, game.room)
	foe.fighter.advance_attack(foe.fighter.windup - DT * 0.5, null, false)
	scene._physics_process(DT)
	check.call(game.hero.hp < game.hero.max_hp and scene.hero._impulse.x < -0.25,
		"Der tatsächliche Angreifer bestimmt Richtung und Stärke, auch neben dem gewählten Ziel")
	# Direkter Schaden wie in der Schachtprüfung, ohne Eintrag in der Waffenliste.
	foe.fighter.take_damage(1)
	foe.fighter.take_damage(1)
	scene._physics_process(DT)
	var hud := scene.get_node("HUD")
	var numbers = hud.get("numbers")
	check.call(numbers != null and numbers.size() == 1 and numbers[0].amount == 2,
		"Zwei Treffer derselben Wache ergeben eine Schadenszahl")
	check.call(scene._figures[1]._recoil > 0.8, "Auch direkter Schaden erreicht die Figur")
	var spray := scene.bursts._impacts
	check.call(spray.multimesh.visible_instance_count == 2, "Ein Ausstoß je getroffener Figur und Takt")
	var age := spray._clock
	scene._open_pause()
	var blood := scene.pause_menu.get_node_or_null("Blood") as Button
	var figures := scene.pause_menu.get_node_or_null("Numbers") as Button
	check.call(blood != null and figures != null, "Blut und Trefferzahlen haben eigene Schalter")
	scene._physics_process(2.0)
	check.call(spray._clock == age, "Die Pause hält Flugbahnen und Trocknung an")
	scene.pause_menu.close()
	if figures:
		figures.pressed.emit()
		check.call(numbers.is_empty() and not scene.sound.levels.numbers, "Trefferzahlen sofort aus")
		figures.pressed.emit()
	foe.fighter.health_floor = foe.fighter.hp
	foe.fighter.take_damage(5)
	scene._hit(1, &"hit", false)
	check.call(spray.multimesh.visible_instance_count == 2, "Kein Bluten oder Splittern ohne Schaden")
	if blood:
		blood.pressed.emit()
		scene.bursts.impact("gnome", Vector3.ZERO, Vector3.RIGHT, true)
		check.call(spray._stains.multimesh.visible_instance_count == 0, "Bei ausgeschaltetem Blut bleiben keine Spuren")
		blood.pressed.emit()
	scene.bursts.reset()
	scene._trap_impact(Vector2.ZERO, Duel.Traps.OIL)
	scene._trap_impact(Vector2.ZERO, Duel.Traps.CART)
	scene._trap_impact(Vector2.ZERO, Duel.Traps.KEG)
	var blasts := scene.bursts.active.filter(func(e): return e.kind == "blast")
	check.call(blasts.size() == 1 and blasts[0].radius == 2.0, "Nur das Fass erzeugt die Druckwelle")
	scene.bursts.reset()
	game.hero_pos = Vector2(6.6, -3)
	game.setup(["gnome", "skeleton_sword"], Vector2.ZERO, [Vector2(5.3, -3), Vector2(1, 1)])
	scene._spawn()
	var victim := game.enemies[0]
	var standing := scene._figures[0].scale
	victim.fighter.take_damage(999, false, game.hero_pos, &"weapon")
	game.hits.append(0)
	game.hurl(true)
	scene._hit(0, &"heavy", false)
	scene._update_view(0.1)
	var body := scene._figures[0]
	check.call(victim.hit_wall and body.position.x > victim.pos.x and body.position.x < 5.3
		and body.position.y > 0.1, "Der besiegte Gnom fliegt noch zur Wand")
	scene._update_view(0.12)
	check.call(body.scale.y < 1 and spray._walls.multimesh.visible_instance_count > 0,
		"Der Aufprall staucht den Körper an der Wand")
	scene._update_view(0.1)
	check.call(body.scale.is_equal_approx(standing) and body.flight < 0, "Der Körper fällt erst nach dem Aufprall")
	var dirks := scene.bursts.active.filter(func(e): return e.kind == "gnome")
	check.call(dirks.size() == 1, "Auch mit Wandkontakt verliert der Gnom nur einen Dolch")
	scene.descent.restore(Duel.Dungeon.HUB, [0], false, 100)
	check.call(spray._walls.multimesh.visible_instance_count == 0 and numbers.is_empty(),
		"Der nächste Raum übernimmt keine Wandspuren und Trefferzahlen")
	var surface := spray.get_node("Stains").material_override as ShaderMaterial
	var top := Vector2(0, -84)
	scene.bursts.impact("hound", scene._world(top), Vector3.RIGHT, true)
	scene.game.hero_pos = Vector2(0, -44)
	scene._update_view(2.0)
	check.call(not scene.road.deck.visible and surface.get_shader_parameter("hide_deck") == true,
		"Die Spuren auf der Brücke verschwinden mit dem Brückendeck")
	scene.game.hero_pos = top
	scene._update_view(DT)
	check.call(scene.road.deck.visible and surface.get_shader_parameter("hide_deck") == false,
		"Beim Aufstieg sind die Spuren auf der Brücke wieder sichtbar")
	scene.queue_free()
	await tree.process_frame
