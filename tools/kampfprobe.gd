extends SceneTree

# Je zwei feste Physikschritte pro Filmbild. Auch gegen den früheren Stand ausführbar.
const Duel = preload("res://game/duel.gd")
const FRAMES := {"crypt": 150, "pack": 135, "wall": 70, "fire": 145}
var scene: Duel
var folder := ProjectSettings.globalize_path("user://Kampfprobe")
var record := false
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	record = "bilder" in OS.get_cmdline_user_args()
	if record:
		if DirAccess.make_dir_recursive_absolute(folder) != OK:
			printerr("Bildordner konnte nicht angelegt werden.")
			quit(1)
			return
		print(folder)
	for part in FRAMES:
		await _play(part, "pilgrim")
	if not record:
		for id in ["sentinel", "ranger"]:
			for part in ["crypt", "pack"]:
				await _play(part, id)
	await create_timer(0.55).timeout
	quit(1 if failed else 0)


func _prepare(part: String, id: String) -> void:
	scene = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://probe-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process_input(false)
	scene.set_process_unhandled_input(false)
	scene.sound.muted = true
	var trip := scene.journey
	trip.choose_calling(id)
	assert(trip.seed_value == 1873 and trip.inventory.calling == id)
	if part == "wall":
		var axe := Duel.Loot.make("greataxe")
		trip.inventory.pickup(axe)
		trip.inventory.equip(axe)
	if part == "pack":
		trip.completed = true
		trip.returned = true
		trip.shaft_cleared = 1
		trip.enter_shaft()
		trip.run.depth = 1
		trip.run.restore(trip.run.plan.reach_index(), [0], false, trip.run.game.hero.max_hp)
	else:
		trip.depart()
		if part == "fire":
			trip.run.depth = 2
			trip.run.restore(Duel.Dungeon.ENTRY, [], true, 100)
	var game := scene.game
	match part:
		"wall":
			game.hero_pos = Vector2(6.6, -3)
			game.setup(["gnome", "skeleton_sword", "gnome", "skeleton_sword"], Vector2.ZERO,
				[Vector2(5.3, -3), Vector2(5.5, -4.2), Vector2(5.5, -1.8), Vector2(1, 1)])
			game.hero.sequence = 3
		"fire":
			game.hero_pos = Vector2(-0.2, 0.2)
			game.setup(["gnome", "hound", "gnome", "hound", "skeleton_sword"], Vector2.ZERO,
				[Vector2(1.4, -3.3), Vector2(1.6, -2.1), Vector2(1.3, 3.2), Vector2(1.4, 2.1), Vector2(-2, 1)])
			# Vier Ziele bis zur jeweiligen Detonation neben den Fässern halten.
			for foe in game.enemies:
				foe.stagger = 3.55 if foe.pos.y > 1.5 else 1.05
			game.alert = true
		"pack":
			game.hero_pos = trip.run.hunt.packs[9].at + Vector2.RIGHT * 10
	scene._begin()
	scene._update_view(0.0)


func _play(part: String, id: String) -> void:
	_prepare(part, id)
	await process_frame
	var game := scene.game
	if part == "fire":
		game.powder.light(0)
	elif part == "pack":
		game.move_to(scene.descent.hunt.packs[9].at)
	else:
		scene.descent.attack(0)
		game.hold(game.warden_pos - game.hero_pos)
		if part == "wall":
			game.hero.sequence = 3
	var maximum := [0, 0, 0, 0, 0]
	var sectors := 0
	var seen := 0
	var alert := 0
	for frame in FRAMES[part]:
		if part == "pack" and frame == 75:
			scene.descent.attack()
			game.hold(game.warden_pos - game.hero_pos)
		for tick in 2:
			scene._physics_process(1.0 / 60)
		if game.alert and alert < 120:
			alert += 1
			var sample := _count()
			for i in maximum.size():
				maximum[i] = maxi(maximum[i], sample[i])
			if sample[1] >= 12 and sample[4] >= 5:
				sectors = maxi(sectors, sample[5])
			if sample[0] >= 20:
				seen = maxi(seen, sample[1])
		await RenderingServer.frame_post_draw
		if record:
			var file := "%s/%s-%03d.jpg" % [folder, part, frame]
			if root.get_texture().get_image().save_jpg(file, 0.94) != OK:
				printerr("Aufnahme fehlgeschlagen ", file)
				failed = true
				break
	print(part, " ", id, " · aktiv, sichtbar, Reichweite, Ausholen, 4 m ", maximum,
		" · Quadranten ", sectors, " · sichtbar ab 20 Aktiven ", seen)
	scene.queue_free()
	await process_frame


func _count() -> Array[int]:
	var game := scene.game
	var hud := scene.get_node("HUD")
	var quadrants := {}
	var active := 0
	var winding := 0
	var seen := 0
	var close := 0
	var nearby := 0
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if not foe.fighter.hp or foe.waiting:
			continue
		active += 1
		winding += int(foe.fighter.phase == Duel.Fighter.Phase.WINDUP)
		var body := scene._figures[i]
		if not body.visible or foe.emergence > 0 or not game.room.clear(foe.pos, game.hero_pos):
			continue
		var point := scene.camera.unproject_position(body.position + Vector3.UP * body.height * 0.65)
		if hud._offscreen(point) or hud.over_hud(point):
			continue
		if game.room.reach and Rect2(hud.size.x - 260, 162, 246, 139).has_point(point):
			continue
		seen += 1
		var offset := foe.pos - game.hero_pos
		close += int(game.hero.in_reach(offset.length()))
		if offset.length() <= 4.0:
			nearby += 1
			quadrants[Vector2i(int(offset.x > 0), int(offset.y > 0))] = true
	return [active, seen, close, winding, nearby, quadrants.size()]
