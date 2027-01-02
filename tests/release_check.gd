extends Node

# Externer Autoload für eine Testkopie. Der Export enthält keine Teststeuerung.
const Village = preload("res://art/village.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Fighter = preload("res://game/fighter.gd")
const Enemy = preload("res://game/enemy.gd")
const Duel = preload("res://game/duel.gd")

var duel: Duel
var hud: Control


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	if not OS.has_feature("release") or not OS.get_user_data_dir().begins_with("/private/tmp/mourntoll-"):
		_fail("Nur in einem separaten temporären Release-Profil starten.")
		return
	duel = get_tree().current_scene
	hud = duel.get_node("HUD")
	var font := duel.menu.get_theme_font("title", "Mourntoll")
	if font.get_font_name() != "Mourntoll Nachtdorn" or font.get_opentype_features().get(0x73733031) != 1 \
			or duel.menu.get_theme_font("font", "Button").get_font_name() != "Mourntoll Glockenguss":
		_fail("Der Export enthält nicht beide Mourntoll-Schriften mit den Titelformen.")
		return
	await _wait_frames(5)
	var args := OS.get_cmdline_user_args()
	var ok := false
	if "--check-home" in args or "--check-win" in args:
		ok = await _resume("--check-home" in args)
	elif "--seed=13" in args or "--seed=42" in args:
		ok = await _start("--seed=42" in args)
	if not ok or hud.save_failed:
		_fail("Durchlauf oder Speichern fehlgeschlagen.")
		return
	var gold := duel.journey.inventory.gold
	var xp := duel.journey.skills.xp
	# Bei beschleunigtem Testlauf den Audiotreiber in Echtzeit auslaufen lassen.
	get_tree().current_scene.queue_free()
	var end := Time.get_ticks_msec() + 550
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		# Leere Frames würden bei --fixed-fps das Bildlimit erreichen,
		# bevor die letzten Stimmen des Audiotreibers freigegeben sind.
		OS.delay_msec(8)
	print("RELEASE OK ", args, "  Gold ", gold, "  EP ", xp)
	get_tree().quit(0)


func _start(short: bool) -> bool:
	if duel.menu.get_node("Continue").visible or FileAccess.file_exists(duel.store.path):
		return false
	_click_button(duel.menu, "New")
	await _wait_frames(6)
	if not duel.in_village() or duel.journey.seed_value != (42 if short else 13):
		return false
	_click_button(hud, "Pause")
	await _wait_frames(2)
	if not duel.pause_menu.visible:
		return false
	_click_button(duel.pause_menu, "Resume")
	if not await _travel(Village.STAIRS):
		return false
	var music := duel.sound.score.current
	if not music.playing or music.stream.resource_path != "res://audio/music/grabstrom.wav":
		printerr("In der Vorkrypta läuft Grabstrom nicht.")
		return false
	if short:
		return await _fight() and duel.journey.skills.xp == 100
	# Der erste Kampf geht ohne Ausweichen verloren.
	_attack(0)
	for frame in 900:
		await get_tree().physics_frame
		if duel.game.hero.hp == 0:
			break
	if duel.game.hero.hp > 0:
		return false
	await _wait_frames(4)
	_click_button(hud, "Restart")
	await _wait_frames(4)
	if duel.game.hero.hp != 100 or duel.game.enemies.size() != 23 or duel.game.reserve != 31:
		printerr("Neustart mit ", duel.game.hero.hp, " Leben, ", duel.game.enemies.size(),
			" Wachen und ", duel.game.reserve, " Nachrückern.")
		return false
	if not duel.game.enemies.all(func(e): return e.fighter.hp == e.fighter.max_hp):
		return false
	print("Niederlage und Neustart")
	for depth in 3:
		for room in [Dungeon.ENTRY, Dungeon.HUB, Dungeon.EXIT]:
			if duel.descent.depth != depth or duel.descent.current != room:
				return false
			if depth == 1 and room == Dungeon.ENTRY:
				music = duel.sound.score.current
				if not music.playing or music.stream.resource_path != "res://audio/music/knochenmarsch.wav":
					printerr("Im Salzstollen läuft Knochenmarsch nicht.")
					return false
			if duel.descent.guarded() and not await _fight():
				return false
			if depth == 0 and room == Dungeon.ENTRY and not await _equip():
				return false
			if not await _travel(duel.descent.forward()):
				return false
	return duel.descent.current == Dungeon.CHAMBER and await _fight() and _won()


func _equip() -> bool:
	await _wait_frames(6)
	if duel.descent.ground().is_empty():
		return false
	var item = duel.descent.ground().keys().front()
	if not await _click_model(item, duel.descent.ground()[item], 0.25):
		return false
	for frame in 300:
		await get_tree().physics_frame
		if duel.panel.visible:
			break
	if not duel.panel.visible:
		return false
	_click_button(duel.panel, "Equip")
	_click_button(duel.panel, "Close")
	print("Fund angelegt ", item.title)
	return duel.journey.inventory.equipped.get("weapon") == item


func _won() -> bool:
	var journey := duel.journey
	var weapon = journey.inventory.equipped.get("weapon")
	# Seed 13 mit gemischten Horden. Die Laufwege bestimmen, welche
	# Kisten und Fässer aufbrechen. Die 134 festen Münzen bleiben gleich.
	const EXPECTED_GOLD := 134 + 22
	if journey.inventory.gold != EXPECTED_GOLD:
		printerr("Gold nach dem Abstieg ", journey.inventory.gold, " erwartet ", EXPECTED_GOLD)
	return journey.completed and journey.inventory.gold == EXPECTED_GOLD and journey.skills.xp == 500 \
		and weapon != null and weapon.id == "maul" and weapon.damage == 13


func _resume(home: bool) -> bool:
	if not duel.menu.get_node("Continue").visible:
		return false
	_click_button(duel.menu, "Continue")
	await _wait_frames(5)
	if not _won():
		return false
	if home:
		return duel.in_village() and duel.journey.returned
	if duel.in_village() or duel.descent.current != Dungeon.CHAMBER or duel.descent.guarded():
		return false
	return await _travel(duel.descent.HOME) and duel.in_village() and _won()


func _click_model(target: Variant, point: Vector2, height: float) -> bool:
	# Auch weit entfernte Funde und Ausgänge nur im sichtbaren Bild anklicken.
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.factor = 8
	get_tree().root.push_input(wheel)
	await _wait_frames(3)
	var cursor: Vector2 = hud._screen(point, height)
	if not hud.get_rect().has_point(cursor) or hud.target_at(cursor) != target:
		printerr("Modell nicht anwählbar ", target, " bei ", cursor)
		return false
	_click(cursor)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	get_tree().root.push_input(wheel)
	return true


func _travel(target: Variant) -> bool:
	await _wait_frames(5)
	var before := duel.game
	if duel.in_village():
		_click(hud._targets[target].get_center())
	elif not await _click_model(target, duel.descent.threshold(target), 0.0):
		return false
	for frame in 2200:
		await get_tree().physics_frame
		if before != duel.game:
			if duel.descent and duel.descent.finale and not await _breakthrough():
				return false
			print("Ziel ", target)
			return true
	return false


func _breakthrough() -> bool:
	for frame in 7200:
		await get_tree().physics_frame
		if not duel.descent.finale:
			return duel.descent.guarded()
		if duel.descent.finished():
			return false
		var game := duel.game
		if game.warden.hp and not game.attacking:
			duel.descent.attack()
			game.hold(game.warden_pos - game.hero_pos)
		var slot := game.parry_target()
		if slot >= 0 and game.enemies[slot].parry_open(0.16):
			duel.descent.parry()
		if game.warden.hp and duel.descent.skills.cooldown <= 0 and frame % 12 == 0:
			duel.descent.cast()
		if game.wrath.charge >= 8:
			duel._ring()
	return false


func _fight() -> bool:
	# Getrennte Zugänge verlängern die Laufwege zu den letzten Gegnern.
	for frame in 90 * 60:
		await get_tree().physics_frame
		if duel.descent.finished():
			return false
		if not duel.descent.guarded():
			return true
		var game := duel.game
		if game.warden.hp == 0:
			continue
		var danger: Enemy
		var closest := INF
		var target := 0
		for i in game.enemies.size():
			var foe := game.enemies[i]
			if foe.fighter.phase == Fighter.Phase.WINDUP and foe.contains(game.hero_pos):
				danger = foe
			var distance := foe.pos.distance_to(game.hero_pos)
			if foe.fighter.hp > 0 and distance < closest:
				closest = distance
				target = i
		if danger and danger.fighter.progress() > 0.35:
			if game.attacking or game.route.is_empty():
				_evade(danger)
		elif not danger and not game.attacking and game.route.is_empty():
			_attack(target)
	return false


func _evade(danger: Enemy) -> void:
	var hero := duel.game.hero_pos
	var axis := hero.direction_to(danger.pos) if duel.game.sentries else Vector2.RIGHT
	if axis == Vector2.ZERO:
		axis = Vector2.RIGHT
	for i in 16:
		var point := hero + axis.rotated(TAU * i / 16) * 1.75
		# Freie Sicht allein reicht an der Mauer nicht für den Körper des Pilgers.
		if not danger.contains(point) and duel.game.room.path(hero, point).size() == 1:
			var cursor := duel.camera.unproject_position(duel._world(point))
			# Ein Klick auf einen Fund öffnet beim Aufheben das Inventar.
			if duel._enemy_at(cursor) == -1 and hud.target_at(cursor) == null:
				_click(cursor)
				return


func _attack(index: int) -> void:
	var point := duel.game.enemies[index].pos
	_click(duel.camera.unproject_position(duel._world(point) + Vector3.UP * 0.8))


func _click_button(panel: Control, key: String) -> void:
	_click(panel.get_node(key).get_global_rect().get_center())


func _click(point: Vector2) -> void:
	var root := get_tree().root
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _wait_frames(count: int) -> void:
	for frame in count:
		await get_tree().process_frame


func _fail(reason: String) -> void:
	printerr(reason)
	get_tree().quit(1)
