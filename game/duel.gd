extends Node3D

const VaultLight = preload("res://art/vault_light.gd")
const ShaftProps = preload("res://art/shaft_props.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Journey = preload("res://game/journey.gd")
const Inventory = preload("res://game/inventory.gd")
const Spells = preload("res://game/spells.gd")
const Magic = preload("res://game/magic.gd")
const Traps = preload("res://game/road_traps.gd")
const SaveStore = preload("res://game/save_store.gd")
const Fighter = preload("res://game/fighter.gd")
const WarningArea = preload("res://art/warning.gd")
const Waymarks = preload("res://art/waymarks.gd")
const Enemy = preload("res://game/enemy.gd")
const Figure = preload("res://art/figure.gd")
const Collapse = preload("res://art/collapse.gd")
const AudioPanel = preload("res://art/audio_panel.gd")
const EntryPanel = preload("res://art/entry_panel.gd")
const InventoryPanel = preload("res://art/inventory_panel.gd")
const PausePanel = preload("res://art/pause_panel.gd")
const ShopPanel = preload("res://art/shop_panel.gd")
const SkillsPanel = preload("res://art/skills_panel.gd")
const Village = preload("res://art/village.gd")
const Loot = preload("res://game/loot.gd")
const PowderTrail = preload("res://art/powder_trail.gd")
const Sluice = preload("res://art/sluice.gd")
const TombTrace = preload("res://art/tomb_trace.gd")
const Inscription = preload("res://art/inscription.gd")
const Lore = preload("res://art/lore.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const CAMERA_OFFSET := Village.CAMERA_OFFSET
const VAULT_OFFSET := Vector3(12, 9.8, 12)
const VIEW_SIZE := Vector2(18.56, 11.6)
const HALL_VIEW := Vector2(23.04, 14.4)
const DEFAULT_SEED := 1873
const MAX_REMAINS := 32
const RIGHT_CLICK_WINDOW := 0.32

var store := SaveStore.new()
var journey := Journey.new(DEFAULT_SEED)
var descent: Descent:
	get: return journey.active_run
var game: Encounter:
	get: return _town if in_village() else descent.game
var hero := Figure.new(false)
const Road = preload("res://art/road.gd")
var road: Road
var _figures: Array[Figure] = [Figure.new(true)]
var warden: Figure:
	get: return _figures[game.target_index]
var sound := Soundscape.new()
var pause_menu := PausePanel.new()
var arena_panel := preload("res://art/arena_panel.gd").new()
var mixer := AudioPanel.new()
var _levels_dirty := false
var panel := InventoryPanel.new()
var menu := EntryPanel.new()
var reader := preload("res://art/reading_panel.gd").new()
var weir := preload("res://art/weir_panel.gd").new()
var contracts := preload("res://art/contract_panel.gd").new()
var mold: Node3D
var shop := ShopPanel.new()
var skills := SkillsPanel.new()
var callings := preload("res://art/calling_panel.gd").new()
var village := Village.new()
var _town := Encounter.new()
var _target := Vector2.INF
var _aiming := false
var _right_delay := 0.0
var _pending_cast: Callable
var _right_position := Vector2.ZERO
var _held_cursor := Vector2.ZERO
var wall_preview := WarningArea.new()
var _resume: Journey
var _safe := {}
var _falls: Array[float] = [0.0]
var _remains: Array[Collapse] = []
var _shattered := 0
var _warning: Enemy
var _follow_weight := 0.55
var _overview := 0.0
var _shock := 0.0
@onready var camera: Camera3D = $Camera
@onready var _sky: Environment = $Environment.environment
@onready var _daylight := Vector2(_sky.ambient_light_energy, $Moon.light_energy)
@onready var halo := _mark(0.58, Color("82cbdedd"), true)
@onready var goal := _mark(0.32, Color("ffedac"))
var shaft_props: ShaftProps
var shaft_battle := preload("res://art/shaft_battle.gd").new()
var sluice: Sluice
var powder_trail: PowderTrail
var trace: TombTrace
var threat := WarningArea.new()
var volley := WarningArea.new()
var eruption := WarningArea.new()
var crossing := WarningArea.new()
var bursts := preload("res://art/battle_effects.gd").new()
var props := preload("res://art/breakables.gd").new()


func _ready() -> void:
	get_window().min_size = Vector2i(720, 480)
	# Nur Figuren, Standring und Kamera folgen den Physikschritten.
	# Die Umgebung animiert unter anderem Nebel und Mühlrad pro Bild.
	hero.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	halo.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	hero.name = "Hero"
	hero.footfall.connect(func(): sound.play(&"step", game.hero_pos))
	warden.name = "Warden"
	eruption.name = "Eruption"
	crossing.name = "Crossing"
	wall_preview.hide()
	add_child(wall_preview)
	add_child(shaft_battle)
	for node in [village, hero, warden, sound, menu, threat, volley, eruption, crossing, bursts, props]:
		add_child(node)
	props.broken.connect(_container_broken)
	_town.container_hit.connect(_hit_container)
	$HUD.add_child(callings)
	callings.visibility_changed.connect(_pause)
	callings.chosen.connect(_choose_calling)
	$HUD.calling_requested.connect(_toggle_callings)
	$HUD.add_child(pause_menu)
	pause_menu.visibility_changed.connect(_pause)
	pause_menu.sound_requested.connect(_open_mixer)
	$HUD.pause_requested.connect(_open_pause)
	$HUD.add_child(mixer)
	mixer.visibility_changed.connect(_pause)
	mixer.changed.connect(_mix_changed)
	mixer.closed.connect(_save_levels)
	for window in [panel, shop, skills]:
		$HUD.add_child(window)
		window.visibility_changed.connect(_pause)
		window.changed.connect(_change)
	menu.visibility_changed.connect(_pause)
	$HUD.add_child(weir)
	weir.visibility_changed.connect(_pause)
	$HUD.add_child(arena_panel)
	arena_panel.visibility_changed.connect(_pause)
	arena_panel.confirmed.connect(_arena_choice)
	$HUD.arena_requested.connect(_request_arena)
	$HUD.add_child(contracts)
	contracts.visibility_changed.connect(_pause)
	contracts.depart.connect(_depart)
	contracts.collect.connect(_claim)
	contracts.shaft_requested.connect(_enter_shaft)
	$HUD.restart.connect(_restart)
	$HUD.bag_requested.connect(_toggle_bag)
	$HUD.quick_requested.connect(_quick)
	$HUD.sound_requested.connect(_open_mixer)
	if not sound.levels.load_settings():
		sound.levels.master = 0.0
	pause_menu.settings = sound.levels
	pause_menu.changed.connect(_change_effects)
	bursts.bright = sound.levels.bright
	bursts._impacts.blood = sound.levels.blood
	sound.apply_levels()
	$HUD.set_muted(sound.muted)
	$HUD.skills_requested.connect(_toggle_skills)
	$HUD.cast_requested.connect(_cast)
	$HUD.heal_requested.connect(_spell.bind("heal"))
	$HUD.wrath_requested.connect(_ring)
	sound.bell.connect($HUD.ring)
	panel.can_drop = func() -> bool: return descent != null and descent.can_drop()
	panel.dropped.connect(func(item: Loot): descent.drop(item))
	get_viewport().size_changed.connect(_resize)
	add_child(preload("res://art/pause_background.gd").new(camera, pause_menu, mixer, [village, $Crypt]))
	menu.new_game.connect(_new_game)
	menu.resume_game.connect(_continue)
	menu.enter_grove.connect(_enter_grove)
	menu.enter_mill.connect(_enter_mill)
	menu.study_requested.connect(_study)
	add_child(reader)
	reader.visibility_changed.connect(_pause)
	for source in [$HUD, panel, shop, skills]:
		source.read_requested.connect(reader.open)
	menu.stories_requested.connect(_read_resident)
	shop.conversation_requested.connect(func(merchant: int):
		_read_resident("Raban" if merchant == ShopPanel.Shop.SMITH else "Enna"))
	_show_village()
	$HUD.hide()
	_resume = store.read()
	var detail := ""
	if _resume:
		var place: String = $HUD.place(_resume.active_run) if _resume.active_run else "Dorf"
		if _resume.visiting:
			place = "Dorf · Tor offen"
		elif _resume.completed and not (_resume.run and (_resume.run.arena or _resume.run.shaft_story)):
			place = "Abschluss · " + place
		detail = "%s  ·  Stufe %d  ·  %d Gold" % [place, _resume.skills.level(), _resume.inventory.gold]
	menu.show_title(detail, store.message, store.locked)


func _new_game() -> void:
	var value := DEFAULT_SEED
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			value = Dungeon.parse_seed(arg.trim_prefix("--seed="))
	journey = Journey.new(DEFAULT_SEED if value < 0 else value)
	for i in 2:
		journey.inventory.pickup(Loot.make("tonic"))
	_begin()
	_save()
	if value < 0:
		$HUD.notice("Ungültiger Seed. Verwende %d." % DEFAULT_SEED)


func _continue() -> void:
	journey = _resume
	_safe = Checkpoint.encode(journey)
	_begin()
	if not store.message.is_empty():
		$HUD.notice(store.message)


func _begin() -> void:
	_resume = null
	menu.hide()
	$HUD.show()
	if in_village():
		_show_village()
		_town_sound()
	else:
		_start()


func _save() -> void:
	# Bis zum Sieg gilt der Zustand vor dem ersten Schlag – auch für verbrauchte Tränke.
	var run := journey.run
	if run and (run.finished() or run.fighting() or (journey.visiting and (run.finale or run.arena))):
		return
	_write_checkpoint()


func _write_checkpoint() -> void:
	_safe = Checkpoint.encode(journey)
	var ok := not store.locked and store.write(_safe)
	$HUD.save_failed = not ok
	if not ok:
		$HUD.notice(store.message)


func _restart() -> void:
	journey = Checkpoint.decode(_safe)
	_start()


func in_village() -> bool:
	return descent == null


func _town_sound() -> void:
	sound.enter_room(Vector2.INF if journey.completed else Village.STAIRS, -1)
	sound.listen(game.hero_pos)


func _show_village() -> void:
	_clear_remains()
	props.town(village, bursts)
	props.restore(journey.broken_barrels)
	_overview = 0.0
	threat.fit_floor(null, halo.mesh, goal.mesh)
	village.commemorate(journey.completed, journey.freed, journey.keepsakes)
	village.show_shaft(journey.completed and journey.returned, journey.shaft_cleared)
	village.show()
	$Crypt.hide()
	$Crypt.set_process(false)
	for figure in _figures:
		figure.hide()
	_target = Vector2.INF
	_town.warden.hp = 0
	_town.stop_actions()
	_town.hero_pos = Village.RETURN if journey.returned else Village.START
	journey.inventory.apply_to(game.hero)
	game.hero.hp = game.hero.max_hp
	hero.reset(true)
	hero.ground_height = Village.floor_height
	_dress()
	hero.position = _world(game.hero_pos)
	hero.look_at(_world(Village.STAIRS))
	$HUD.reset(journey, game, camera)
	_resize()
	_update_view(0.0)


func _enter_grove() -> void:
	if journey.visiting:
		menu.close()
		$HUD.notice("Kehre zuerst durch das Tor am Brunnen zurück.")
		return
	if not menu.visible or not journey.explore(Dungeon.Expedition.GROVE):
		return
	menu.close()
	_start()
	_save()


func _enter_mill() -> void:
	if menu.visible and journey.explore(Dungeon.Mill.ID):
		menu.close()
		_start()
		_save()


func _request_arena(action: String) -> void:
	if _paused():
		return
	if action == "start":
		if in_village() and not journey.visiting:
			arena_panel.open(action)
		return
	if not descent or not descent.arena:
		return
	if descent.finished():
		if action == "leave":
			_arena_choice(action)
		return
	var arena := descent.arena
	if not arena.resting:
		return
	var count := descent.ground().size()
	if count > 0:
		arena_panel.open(action, arena, count)
	else:
		_arena_choice(action)


func _arena_choice(action: String) -> void:
	match action:
		"start":
			if not journey.enter_arena():
				return
		"next":
			if not descent or not descent.next_wave(true):
				return
		"leave":
			if not descent or not descent.arena or not (descent.arena.resting or descent.finished()):
				return
			var saved := Checkpoint.decode(_safe) if descent.finished() else null
			if not journey.leave_arena(true, saved):
				return
			_show_village()
			_town_sound()
			_save()
			return
		_:
			return
	_start()
	# Der Ansturm beginnt sofort. Nur hier liegt der sichere Stand vor dem ersten Takt vor.
	_write_checkpoint()


func _depart(kind: String, risk: bool) -> void:
	if journey.run:
		return
	if kind.is_empty():
		journey.depart()
	elif not journey.accept(kind, risk):
		return
	contracts.close()
	_start()
	_save()


func _open_contracts() -> void:
	var chapter := ""
	if journey.shaft_open():
		var level := journey.shaft_cleared + 1
		chapter = "%02d · %s" % [level, Descent.ShaftBook.title(level)]
	contracts.open(journey.pending, chapter)


func _shaft_log() -> void:
	var chapter := journey.shaft_cleared
	if chapter == 0:
		return
	var pages := {"Heimkehr": Descent.ShaftBook.title(chapter) + "\n\n" + Descent.ShaftBook.home(chapter)}
	if chapter >= 7:
		for i in 4:
			pages["Plätze %02d–%02d" % [10 * i + 1, 10 * i + 10]] = Descent.ShaftBook.ledger(i)
	reader.open("Zweiter Schacht", pages)


func _enter_shaft() -> void:
	if not journey.enter_shaft():
		return
	contracts.close()
	_start()
	_save()
	$HUD.notice(Descent.ShaftBook.title(descent.shaft_story.level), 4200)


func _claim() -> void:
	if not contracts.visible:
		return
	if journey.claim():
		_open_contracts()
		$HUD.refresh_quick()
		_save()
	else:
		contracts.close()
		$HUD.notice("Zu wenig Platz. Der Fund wartet an der Treppe.")


func _town_step(delta: float) -> void:
	game.advance(delta)
	if not game.route.is_empty() or not _target.is_finite():
		return
	var destination := _target
	_target = Vector2.INF
	if journey.visiting and destination in [Village.STAIRS, Village.FEN, Village.FROST]:
		if destination == Village.STAIRS:
			_portal()
		else:
			$HUD.notice("Kehre zuerst durch das Tor am Brunnen zurück.")
		return
	match destination:
		Village.STAIRS:
			if journey.completed:
				_open_contracts()
			else:
				_depart("", false)
		Village.FEN, Village.FROST:
			journey.explore(Dungeon.Expedition.FEN if destination == Village.FEN else Dungeon.Expedition.FROST)
			_start()
			_save()
		Village.MILLER, Village.SEXTON:
			var mill := destination == Village.MILLER
			var region := Dungeon.Expedition.FEN if mill else Dungeon.Expedition.FROST
			var lesson := "lure" if mill else "anchor"
			menu.visit(mill, journey.completed, region in journey.freed,
				lesson if journey.can_study(lesson) else "", mill and journey.mill_open())
		Village.RESIDENT:
			menu.talk(journey.returned, journey.completed, journey.grove_open(),
				Dungeon.Expedition.GROVE in journey.freed, journey.spoke)
			journey.spoke = true
			_save()
		Village.SMITH, Village.MERCHANT:
			shop.open(journey.inventory, 0 if destination == Village.SMITH else 1, journey.returned,
				journey.completed, journey.shaft_cleared)
		Village.WEST_LAMP:
			reader.open("Westlaterne", Lore.bridge(journey.completed))


func _read_resident(who: String) -> void:
	reader.open(who, Lore.resident(who, journey))


func _resize() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var view := VIEW_SIZE
	if not descent:
		view = Village.VIEW
		# In schmalen Fenstern dürfen die äußeren Äste aus dem Bild rücken.
		view.x = clampf(view.y * viewport.aspect(), 21.8, view.x)
	elif game.room.hall:
		# Bei 45° Grunddrehung und 30° Neigung ist der Boden im Bild halb
		# so hoch wie breit. Für Gegneranzeige und Leiste jeweils 15 % frei lassen.
		var span := game.room.bounds.size.dot(Vector2.ONE.normalized())
		var height := maxf(span * 0.5 + 13.0, span * 0.5 / 0.7)
		view = HALL_VIEW.lerp(Vector2(span + 5.0, height), _overview)
	camera.size = maxf(view.y, view.x / viewport.aspect())
	VaultLight.apply(_sky, $Moon, _daylight, _overview, descent)
	_sky.fog_enabled = not descent
	if descent:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = rad_to_deg(2.0 * atan(0.5 * camera.size / CAMERA_OFFSET.length()))
		_sky.ambient_light_energy = 0.77
		$Moon.light_energy = 0.96
		_sky.fog_mode = Environment.FOG_MODE_DEPTH
		_sky.fog_depth_begin = 34.0
		_sky.fog_depth_end = 53.0
		_sky.fog_depth_curve = 1.35
		_sky.fog_density = 1.0
		_sky.fog_light_color = Color("acb1b9")


func _pickup_options() -> void:
	if descent:
		descent.auto_supplies = sound.levels.auto_supplies
		descent.auto_gear = sound.levels.auto_gear


func _start() -> void:
	_pickup_options()
	village.hide()
	$Crypt.show()
	$Crypt.set_process(true)
	if descent.entered.is_connected(_enter_room):
		_enter_room()
		return
	descent.entered.connect(_enter_room)
	descent.entered.connect(_save)
	descent.explored.connect(_charted)
	descent.weir_requested.connect(func(): weir.open(descent))
	descent.mill_changed.connect(_mill_changed)
	descent.recovered.connect(_recovered)
	descent.reinforcements.connect(_spawn)
	descent.reinforcements.connect(_announce_defense)
	descent.ambush_started.connect(_ambush)
	descent.ambush_cleared.connect(_save)
	descent.eruption.connect(_erupt)
	descent.ground_changed.connect(_refresh_loot)
	descent.picked_up.connect(_inspect)
	descent.gathered.connect(_gathered)
	descent.learned.connect(_learned)
	descent.story_changed.connect(_story_changed)
	descent.shaft_changed.connect(_shaft_changed)
	descent.inscription_read.connect(_read_inscription)
	descent.bag_full.connect(func(): $HUD.notice("Tasche voll. Der Fund bleibt liegen."))
	descent.ended.connect(_end_run)
	descent.victory.connect(_win)
	_enter_room()


func _erupt(hazard: Descent.Hazard) -> void:
	sound.play(&"heavy", (hazard.start + hazard.end) * 0.5)
	if hazard.cross:
		for i in 18:
			var p := hazard.start.lerp(hazard.end, i / 17.0)
			var q := hazard.across_start.lerp(hazard.across_end, i / 17.0)
			for point: Vector2 in [p, q]:
				if game.room.walkable(point):
					bursts.add("pollen", _world(point), Vector3.ZERO, 0.77)
		return
	for i in 16:
		var at := hazard.start.lerp(hazard.end, i / 15.0)
		var ray := Vector2.from_angle(2.4 * i) * (0.25 + 0.66 * (i % 5) / 4.0)
		at += ray * hazard.radius
		if game.room.walkable(at):
			bursts.add("ice" if hazard.line else "thorn", _world(at), Vector3(ray.x, 0, ray.y), 0.57)


func _ground_breaks(foe: Enemy) -> void:
	for i in 12:
		var ray := Vector2.from_angle(2.4 * i)
		var point := foe.shock_center + ray * lerpf(foe.shock_inner, foe.shock_radius, (i % 5 + 1) / 6.0)
		if game.room.walkable(point) and game.room.clear(foe.shock_center, point):
			bursts.add("chips", _world(point), Vector3(ray.x, 0, ray.y) * 0.3, 0.37)


func _guardian_impact(foe: Enemy) -> void:
	var ice := foe.kind == "owl"
	sound.play(&"heavy", foe.center)
	if foe.kind == "moth":
		for center: Vector2 in [foe.center, foe.end]:
			for i in 12:
				var p := center + Vector2.from_angle(i * TAU / 12) * foe.radius
				if game.room.walkable(p):
					bursts.add("pollen", _world(p), Vector3.ZERO, 0.71)
		return
	if not ice:
		bursts.add("dust", _world(foe.pos), Vector3.ZERO, 0.41)
	var count := 11 if foe.line else 20
	for i in count:
		var ray := Vector2.from_angle(2.4 * i)
		var p := foe.center
		if foe.line:
			p = p.lerp(foe.end, float(i) / (count - 1)) + ray * 0.47
		else:
			p += ray * lerpf(foe.inner, foe.radius, (i % 7 + 1) / 7.0)
		if game.room.walkable(p):
			bursts.add("ice" if ice else "thorn", _world(p), Vector3(ray.x, 0, ray.y), 0.46)


func _win(gold: int, xp: int, explanation: String) -> void:
	$HUD.refresh_quick()
	var text := "+%d Gold" % gold
	if descent.arena:
		$HUD.notice("Welle %d geschafft  ·  %s" % [descent.arena.wave, text])
		_save()
		return
	if descent.shaft_story:
		_shaft_changed(text)
		return
	if descent.defending():
		text = "Tor gehalten · Kehre heim   ·   " + text
	if descent.current == Dungeon.CHAMBER:
		text = "Namenstafel geborgen   ·   " + text
		$Crypt.silence()
		sound.enter_room(Vector2.INF, descent.depth)
	elif descent.current == Dungeon.ENTRY:
		_show_inscription()
	if descent.current == Dungeon.CACHE and descent.warded:
		text = "Schrein erweckt   ·   " + text
	if xp > 0:
		text += "   ·   +%d EP" % xp
	if not explanation.is_empty():
		text += "   ·   " + explanation
	$HUD.notice(text, 5200)
	_save()


func _show_inscription() -> void:
	var id := descent.inscription()
	if not id.is_empty():
		Inscription.build($Crypt, id, descent.inscription_point())


func _read_inscription(id: String) -> void:
	_save()
	reader.open("Inschrift", Lore.inscription(id))


func _recovered() -> void:
	if is_instance_valid(mold):
		mold.queue_free()
	$HUD.notice("Gussform geborgen · Bring sie zurück ins Dorf.", 4200)
	_save()


func _story_changed() -> void:
	trace.reflect()
	var story := descent.plan.story
	if story.solved():
		$HUD.notice(Lore.solution(story.id), 4600)
	_save()


func _mill_changed() -> void:
	var mill := descent.plan.mill
	$Crypt.sync_mill(mill)
	var threshold := descent.threshold(descent.forward())
	sound.guide_to(Vector2.INF if journey.completed else threshold)
	if mill.released:
		$HUD.notice("Das Rad läuft. Der Rücksteg ist frei.")
	else:
		$HUD.notice("Das Westufer liegt trocken." if mill.bank == Dungeon.Mill.WEST else "Das Ostufer liegt trocken.")
	_save()


func _shaft_changed(message: String) -> void:
	_show_devices()
	$HUD.notice(message)
	_save()


func _show_devices() -> void:
	if shaft_props:
		shaft_props.free()
	shaft_props = null
	if not descent.shaft_story or descent.finale:
		return
	var guarded := descent.guarded()
	if guarded and (descent.shaft_story.level != 8 or descent.current != Descent.ShaftPlan.LAST):
		return
	shaft_props = ShaftProps.new()
	$Crypt.add_child(shaft_props)
	if guarded:
		shaft_props.show_witnesses()
		return
	shaft_props.build(descent.shaft_story, descent.shaft_floor(), descent.current)
	var story := descent.shaft_story
	var number := descent.shaft_floor()
	$Crypt.work_done(story.sluice_closed() if number == 35 else story.complete(number))


func _enter_room() -> void:
	_clear_remains()
	if not descent.magic.burst.is_connected(_blast):
		descent.magic.burst.connect(_blast.bind(Magic.BLAST))
	if not game.container_hit.is_connected(_hit_container):
		game.container_hit.connect(_hit_container)
	var index := descent.current
	var plan := descent.plan
	var chamber := not plan.shaft and index == Dungeon.CHAMBER
	var stairs := Vector2.INF if descent.arena or descent.finale else plan.stairs(index)
	var room_seed := journey.seed_value if descent.arena else plan.seed_value + index
	var number := descent.shaft_floor()
	var material_depth := VaultLight.material_depth(number) if number else descent.depth
	shaft_props = null
	$Crypt.build(game.room, room_seed, stairs, index == (Descent.ShaftPlan.LAST if number else Dungeon.EXIT),
		material_depth, chamber, number, descent.arena != null)
	road = null
	if descent.hunt:
		road = Road.new()
		$Crypt.add_child(road)
		road.build(descent.hunt)
		if not game.wrath.thunder.is_connected(_thunder):
			game.wrath.thunder.connect(_thunder)
		if not game.room.reach.chain.impact.is_connected(_trap_impact):
			game.room.reach.chain.impact.connect(_trap_impact)
		if not descent.raid.notice.is_connected($HUD.notice):
			descent.raid.notice.connect($HUD.notice)
	_show_devices()
	if chamber and descent.guarded():
		$Crypt.illuminate_boss(_world(game.warden_pos), sound.levels.bright)
	if game.toll and not game.toll.strike.is_connected(_strike):
		game.toll.strike.connect(_strike)
	powder_trail = null
	if game.powder:
		powder_trail = PowderTrail.new()
		$Crypt.add_child(powder_trail)
		if not game.powder.exploded.is_connected(_blast):
			game.powder.exploded.connect(_blast)
	sluice = null
	if descent.channel:
		sluice = Sluice.new($Crypt)
		$Crypt.add_child(sluice)
	if descent.arena or descent.shaft_story or descent.finale:
		props.reset()
	elif plan.mill:
		props.reset()
		$Crypt.sync_mill(plan.mill)
	else:
		props.build($Crypt, bursts, game.room, plan.seed_value + index, game.hero_pos, plan.stairs(index),
			descent.channel)
		props.restore(descent.floors[descent.depth].broken.get(index, 0))
	trace = null
	mold = null
	if descent.mold.is_finite():
		mold = preload("res://art/casting_mold.gd").new(descent.mold)
		$Crypt.add_child(mold)
		props.clear_loot(PackedVector2Array([descent.mold]))
	if plan.story and index == Dungeon.CACHE:
		trace = TombTrace.new()
		trace.build(plan.story)
		$Crypt.add_child(trace)
		props.clear_loot(trace.markers)
	if plan.passages:
		_waymarks()
	if descent.has_inscription():
		props.clear_loot([descent.inscription_point()])
	_show_inscription()
	bursts.fit_floor(game.room, stairs, road.deck if road else null)
	threat.fit_floor(game.room, halo.mesh, goal.mesh)
	volley.fit_floor(game.room, halo.mesh, goal.mesh)
	if plan.expedition in Dungeon.Expedition.IDS:
		eruption.fit_floor(game.room, halo.mesh, goal.mesh)
		if plan.expedition == Dungeon.Expedition.GROVE:
			crossing.fit_floor(game.room, halo.mesh, goal.mesh)
			for arm in [eruption, crossing]:
				arm.tint(Color("bd92ff"), descent.warded)
		else:
			var color := Color("63ddba") if plan.expedition == Dungeon.Expedition.FEN else Color("9587ff")
			eruption.tint(color, descent.warded)
	_follow_weight = 0.55 if descent.guarded() else 0.28
	hero.reset()
	hero.ground_height = Callable()
	_dress()
	hero.position = _world(game.hero_pos)
	_spawn()
	_refresh_loot()
	$HUD.reset(journey, game, camera)
	if descent.arena:
		var arena := descent.arena
		if arena.boss() and not arena.resting:
			$HUD.notice("Bosswelle %d  ·  Schatten des Erzgießers" % arena.wave)
	elif plan.fallback:
		$HUD.notice("Ersatzplan für Seed %d auf Ebene %d" % [journey.seed_value, descent.depth + 1])
	_announce_defense()
	var source := Vector2.INF
	if not descent.arena:
		var threshold := descent.threshold(descent.guide())
		if not chamber and not journey.completed:
			source = threshold
	sound.enter_room(source, 3 if chamber and not descent.completed else descent.depth, plan.expedition)
	sound.listen(game.hero_pos)
	_resize()
	_update_view(0.0)


func _charted() -> void:
	wall_preview.fit_floor(game.room)
	$Crypt.sync_road(game.room.reach)
	threat.fit_floor(game.room, halo.mesh, goal.mesh)
	volley.fit_floor(game.room, halo.mesh, goal.mesh)
	_save()


func _waymarks() -> void:
	var marks := Waymarks.new()
	if descent.has_seam:
		marks.fissure(descent.threshold(Descent.SEAM))
	elif descent.current == Dungeon.SECRET:
		marks.shrine(Dungeon.SECRET_LOOT)
	else:
		marks.free()
		return
	$Crypt.add_child(marks)
	props.clear_loot(marks.markers)


func _strike() -> void:
	$Crypt.ring()
	sound.strike(game.toll.source)


func _clear_remains() -> void:
	$HUD.numbers.clear()
	_cancel_right_click()
	_cancel_aim()
	_shock = 0.0
	bursts.reset()
	props.reset()
	for pieces in _remains:
		pieces.free()
	_remains.clear()
	_shattered = 0


func _shatter(figure: Figure) -> void:
	# Jede Dreiergruppe bekommt alle Varianten, auch bei gleicher Bewaffnung.
	var index := _shattered if game.horde else Descent.SKELETONS.find(figure.kind)
	_shattered += 1
	var order := Collapse.order(journey.seed_value + floori(index / 3.0))
	var mode := order[index % order.size()]
	if figure.death_mode >= 0:
		mode = figure.death_mode
	var pieces := figure.shatter(mode, journey.seed_value + index, $Crypt.floor_height, game.room)
	# Die nächste Welle ersetzt die Figuren. Die Einzelteile gehören zum Raum.
	pieces.reparent(self, true)
	_remains.append(pieces)
	if _remains.size() > MAX_REMAINS:
		_remains.pop_front().free()
	figure.hide()


func _warn_trap(point: Vector2) -> void:
	sound.play(&"trap", point)


func _announce_defense() -> void:
	if descent.defending() and descent.guarded():
		var recovery := "Halbe Heilung" if descent.contract.risk else "Volle Heilung"
		$HUD.notice("Glockentor · Welle %d · %s" % [descent._wave + 1, recovery])


func _ambush(standalone: bool) -> void:
	if standalone:
		_spawn()
	else:
		_add_figures()


func _spawn() -> void:
	_cancel_aim()
	$HUD.numbers.clear()
	bursts.silence()
	if not game.hero.damaged.is_connected(hero.wound):
		game.hero.damaged.connect(hero.wound)
		game.hero.health_lost.connect(_loss.bind(-1))
	if descent.hazard and not descent.hazard.primed.is_connected(_warn_trap):
		descent.hazard.primed.connect(_warn_trap)
	for figure in _figures:
		figure.free()
	_figures.clear()
	_falls.clear()
	_warning = null
	_add_figures()
	if game.ambushed:
		return
	if warden.visible and not warden.position.is_equal_approx(hero.position):
		hero.look_at(warden.position)
	elif not hero.position.is_zero_approx():
		hero.look_at(Vector3.ZERO)


func _buried(foe: Enemy) -> float:
	return 1.8 * smoothstep(0.0, 0.32, foe.emergence)


func _add_figures() -> void:
	while _figures.size() < game.enemies.size():
		var foe := game.enemies[_figures.size()]
		if foe.kind in ["stag", "owl", "moth"] and not foe.struck.is_connected(_guardian_impact):
			foe.struck.connect(_guardian_impact)
		if not foe.resonance.is_empty() and not foe.ground_breaks.is_connected(_ground_breaks):
			foe.ground_breaks.connect(_ground_breaks)
		var figure := Figure.new(true, foe.kind, game.horde)
		foe.fighter.damaged.connect(figure.wound)
		if not foe.fighter.health_lost.is_connected(_loss):
			foe.fighter.health_lost.connect(_loss.bind(_figures.size()))
		figure.encrust(descent.shaft_floor())
		if foe.chief:
			figure.scale = Vector3.ONE * (1.55 if foe.chief.secondary >= 0 else 1.28)
		figure.set_rest_slot(_figures.size())
		figure.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
		if foe.emergence > 0.0:
			var material := VaultLight.material_depth(descent.shaft_floor()) if descent.shaft_story else descent.depth
			bursts.breach(_world(foe.pos), material)
		figure.name = "Warden" if _figures.is_empty() else "Companion"
		_figures.append(figure)
		_falls.append(0.0)
		add_child(figure)
		figure.position = _world(foe.pos)
		figure.visible = foe.fighter.hp > 0
		if figure.visible and not figure.position.is_equal_approx(hero.position):
			figure.look_at(hero.position)
		figure.position.y -= _buried(foe)
		figure.reset_physics_interpolation()


func _end_run() -> void:
	_cancel_right_click()
	if not descent.returned:
		sound.defeat(game.hero_pos)
		$HUD.defeat()
		return
	var contract := descent.contract
	var chapter := descent.shaft_story.level if descent.shaft_story else 0
	var brought_plate := not chapter and descent.completed and not contract and (
		Dungeon.CHAMBER in descent.floors[-1].visited)
	var seed_value := journey.seed_value
	var before := journey.inventory.gold
	var freed := journey.return_home()
	_show_village()
	_town_sound()
	var note := "Zurück im Dorf. Deine Funde sind gesichert."
	if chapter:
		reader.open("Heimkehr · Zweiter Schacht", {Descent.ShaftBook.title(chapter): Descent.ShaftBook.home(chapter)})
		note = "Schicht beendet · " + Descent.ShaftBook.title(chapter)
	if brought_plate:
		note = "Odo antwortete Ketil mit dem Hammer am Kai. Hundert Jahre zu spät."
	if contract:
		note = "Auftrag aufgegeben · Deine Funde bleiben bei dir."
		if contract.done:
			note = "Auftrag erfüllt · +%d Gold" % (journey.inventory.gold - before)
			if contract.prize(seed_value):
				note += " · " + Descent.Contract.reward(contract.id).title
				note += " an der Treppe abholen" if journey.pending else " im Rucksack"
	match freed:
		Dungeon.Expedition.FEN: note = "Moorhirsch frei · Jara lehrt Lockgeläut"
		Dungeon.Expedition.FROST: note = "Eisuhu frei · Ivo lehrt den Reifanker"
		Dungeon.Expedition.GROVE: note = "Der Nachtpfau begleitet jetzt Odo."
	if freed in [Dungeon.Expedition.FEN, Dungeon.Expedition.FROST] and journey.grove_open():
		note += " · Odo öffnet den Nachtwald"
	$HUD.notice(note, 6400 if brought_plate or freed else 3200)
	_save()


func _refresh_loot() -> void:
	var points := PackedVector2Array(descent.ground().values())
	props.clear_loot(points)
	_reserve_containers()
	$Crypt.set_loot(points, descent.ground().keys())


func _reserve_containers() -> void:
	descent.containers.clear()
	for point in props.intact:
		if props.intact[point].has_meta("slot"):
			descent.containers.append(point)


func _approach_container(point: Vector2) -> bool:
	# Die Fässer am Wegrand und vor der Stollenwand stehen knapp außerhalb der Laufzone.
	if in_village():
		var approach := Village.Paths.approach(point)
		_target = Vector2.INF
		game.stop_actions()
		game.route = Village.path(game.hero_pos, approach)
	elif not descent.move_to(_container_floor(point)):
		return false
	if game.route.is_empty():
		return false
	# Nur das letzte gerade Teilstück kürzen. Der Weg um Pfeiler bleibt erhalten.
	var previous := game.hero_pos if game.route.size() == 1 else game.route[-2]
	var end := game.route[-1]
	var reach := minf(game.hero.reach * 0.86, 1.65)
	var gap := maxf(0, reach - end.distance_to(point))
	game.route[-1] = end.move_toward(previous, gap)
	game.container = point
	return true


func _container_floor(point: Vector2) -> Vector2:
	var floor_area := game.room.bounds.grow(-Encounter.Room.RADIUS - 0.01)
	return point.clamp(floor_area.position, floor_area.end)


func _trap_impact(point: Vector2, source: int) -> void:
	match source:
		Traps.KEG, Traps.POWDER:
			_blast(point)
		Traps.OIL, Traps.LAVA:
			bursts.add("embers", _world(point), Vector3.UP, 0.45)
		_:
			bursts.add("chips", _world(point), Vector3.UP, 0.5)


func _blast(point: Vector2, radius := Traps.Powder.RADIUS) -> void:
	_shock = 0.18
	bursts.detonate(_world(point), radius)
	sound.blast(point)


func _hit_container(point: Vector2) -> void:
	if game.powder:
		var index := Encounter.Powder.POINTS.find(point)
		if index in Encounter.Powder.CASKS:
			game.powder.light(index)
			game.alert = true
			return
	if not props.intact.has(point):
		return
	if in_village():
		# Bei voller Tasche bleibt ein Fass mit Trank bis zum nächsten Versuch intakt.
		var reward := journey.break_barrel(props.intact[point].get_meta("slot"))
		if reward.has("full"):
			$HUD.notice("Tasche voll. Schaffe Platz für den kleinen Heiltrank.")
			return
		_container_reward(reward)
	props.shatter(point, game.hero_pos)


func _container_broken(slot: int, point: Vector2) -> void:
	if game.container == point:
		game.stop_actions()
	sound.play(&"hit", point)
	if descent:
		_reserve_containers()
		_container_reward(descent.break_container(slot, _container_floor(point)))


func _container_reward(reward: Dictionary) -> void:
	if reward.is_empty():
		return
	var lines := PackedStringArray()
	if reward.gold > 0:
		lines.append("+%d Gold" % reward.gold)
	if reward.tonic:
		lines.append(Loot.NAMES.tonic + (" erhalten" if in_village() else " am Boden"))
		$HUD.refresh_quick()
	if not lines.is_empty():
		$HUD.notice(" · ".join(lines))
		sound.play(&"loot", game.hero_pos)
	_save()


func _gathered(items: Array[Loot]) -> void:
	if items.size() == 1 and items[0].slot == Loot.BOOK:
		_learned(items[0].spell)
		return
	var labels := PackedStringArray()
	for item in items:
		var key := journey.inventory.quick_key(item)
		if item.slot == Loot.BOOK:
			key = journey.inventory.action_key(item.spell)
		labels.append(item.title + (" [%d]" % key if key >= 0 else ""))
	sound.play(&"loot", game.hero_pos)
	$HUD.refresh_quick()
	$HUD.notice(" · ".join(labels))
	_save()


func _inspect(item: Loot) -> void:
	sound.play(&"loot", game.hero_pos)
	$HUD.refresh_quick()
	panel.open(journey.inventory, item, game.hero, true, journey.skills)
	_save()


func _change() -> void:
	journey.inventory.apply_to(game.hero)
	_dress()
	$HUD.refresh_quick()
	if in_village():
		game.hero.hp = game.hero.max_hp
		if journey.visiting:
			journey.run.apply_gear()
	_save()


func _dress() -> void:
	var weapon: Loot = journey.inventory.equipped.get(Loot.WEAPON)
	var armor: Loot = journey.inventory.equipped.get(Loot.ARMOR)
	hero.set_calling(journey.inventory.calling)
	hero.equip(journey.inventory.weapon_id(), armor.id if armor else "", journey.inventory.weapon_grip())
	hero.rare_weapon = weapon != null and weapon.rare


func _paused() -> bool:
	return (reader.visible or pause_menu.visible or mixer.visible or menu.visible or shop.visible
		or skills.visible or panel.visible or callings.visible or weir.visible or contracts.visible or arena_panel.visible)


func _pause() -> void:
	var paused := _paused()
	if paused:
		_cancel_right_click()
		if descent:
			_cancel_aim()
			game.release()
	sound.suspend(paused and not mixer.visible)
	$HUD.block_controls(paused, panel.visible and not reader.visible, menu.visible and menu._story)


func _quick(key: int) -> void:
	if key not in Inventory.KEYS:
		return
	if panel.visible:
		panel.assign_quick(key)
		return
	if _paused() or (descent and descent.finished()):
		return
	var pack := journey.inventory
	if pack.empty_key(key):
		$HUD.notice("Freier Platz · Im Inventar [I] oder unter Kampfzauber [K] belegen.")
		return
	_cancel_aim()
	var id := pack.action_at(key)
	if id in Spells.NAMES:
		pack.selected = key
		$HUD.refresh_quick()
		if id == "wall":
			_aim_wall()
		return
	if id == Inventory.BASE:
		var worn: Loot = pack.equipped.get(Loot.WEAPON)
		if worn and not pack.unequip(worn):
			$HUD.notice("Im Rucksack fehlt Platz für die Waffe.")
			return
	elif id:
		pack.selected = key
		_drink(id)
		$HUD.refresh_quick()
		return
	else:
		var item: Loot = pack.shortcuts[key]
		if pack.equipped.get(item.slot) != item and not pack.equip(item):
			$HUD.notice("Im Rucksack fehlt Platz für den Tausch.")
			return
	pack.selected = key
	_change()


func _drink(id: String) -> void:
	var pack := journey.inventory
	var potions := pack.tonics(id)
	if potions.is_empty():
		$HUD.notice("%s aufgebraucht · Bei Enna im Dorf erhältlich." % Loot.NAMES[id])
		return
	var mana := potions[0].mana > 0
	var before := journey.skills.mana if mana else game.hero.hp
	if not pack.consume(potions[0], game.hero, journey.skills):
		$HUD.notice("Dein Mana ist schon voll." if mana else "Dein Leben ist schon voll.")
		return
	var gain := (journey.skills.mana if mana else game.hero.hp) - before
	$HUD.notice("%s   ·   +%d %s" % [Loot.NAMES[id], gain, "Mana" if mana else "Leben"])
	_save()


func _right_click(event: InputEventMouseButton) -> void:
	# Zwischen den Klicks kann eine Anzeige oder ein Fund unter den Zeiger rücken.
	var pending := not _pending_cast.is_null()
	if pending and (event.double_click or _right_position.distance_to(event.position) <= 8.0):
		_cancel_right_click()
		_ring()
		return
	if $HUD.over_hud(event.position):
		return
	if pending:
		# Zwei schnelle Klicks auf verschiedene Ziele sind einzelne Zauber.
		_advance_right_click(RIGHT_CLICK_WINDOW)
	_right_position = event.position
	# Die Kamera kann sich während des Doppelklickfensters weiterbewegen.
	# Auswahl und Weltpunkt gehören zum ersten Klick.
	var pack := journey.inventory
	var id := pack.action_at(pack.selected)
	var point := Vector2.INF
	if id == "wall":
		point = _wall_point(event.position)
	elif id == "fireball":
		point = _floor_point(event.position)
	_pending_cast = _cast_selected.bind(id, point)
	_right_delay = RIGHT_CLICK_WINDOW


func _cancel_right_click() -> void:
	_pending_cast = Callable()
	_right_delay = 0.0


func _advance_right_click(delta: float) -> void:
	if _pending_cast.is_null():
		return
	_right_delay = move_toward(_right_delay, 0.0, delta)
	if _right_delay > 0.0:
		return
	var cast := _pending_cast
	_cancel_right_click()
	if not _paused() and not (descent and descent.finished()):
		cast.call()


func _cast_selected(id: String, point: Vector2) -> void:
	if id not in Spells.NAMES:
		$HUD.notice("Wähle zuerst einen Zauber auf der Leiste.")
		return
	if id == "wall":
		if not point.is_finite():
			return
		_cancel_aim()
	_spell(id, point)


func _study(id: String) -> void:
	if not menu.visible or not journey.study(id):
		return
	menu.close()
	_learned(id)
	skills.open(journey.skills, journey)
	skills.open_book(id)


func _learned(id: String) -> void:
	sound.play(&"loot", game.hero_pos)
	$HUD.refresh_quick()
	var key := journey.inventory.action_key(id)
	if id == "frost":
		var place := "Leiste voll" if key < 0 else "[%d]" % key
		$HUD.notice("Frostschuss %s · Im Dorf unter [K] Kampfzauber → Frostformen wählen." % place, 5400)
	elif key < 0:
		$HUD.notice("%s gelernt · Leiste voll · Unter Kampfzauber [K] belegen." % Spells.NAMES[id], 5400)
	else:
		$HUD.notice("Gelernt   ·   %s   [%d]   ·   %d Mana" % [Spells.NAMES[id], key, Spells.COST[id]], 4200)
	_save()


func _portal() -> void:
	var failure := journey.portal()
	if failure:
		$HUD.notice(failure)
		return
	if journey.visiting:
		_show_village()
		_town_sound()
		$HUD.notice("Tor geöffnet   ·   Zurück mit Rechtsklick oder am Brunnen.", 4200)
	else:
		_start()
		$HUD.notice("Zurück am Ausgangspunkt.")
	_save()


func _aim_wall() -> void:
	if _paused() or in_village() or descent.finished():
		return
	var failure := descent.magic.unavailable("wall", game, journey.skills)
	if failure:
		$HUD.notice(failure)
		return
	_aiming = true
	wall_preview.fit_floor(game.room, halo.mesh, goal.mesh)
	_preview_wall(get_viewport().get_mouse_position())


func _cancel_aim() -> void:
	if not _aiming:
		return
	_aiming = false
	wall_preview.hide()
	$HUD.aim_hint = ""
	$HUD.rejected_wall = Vector2.INF
	$HUD.queue_redraw()


func _preview_wall(cursor: Vector2) -> void:
	if in_village() or descent.finished():
		_cancel_aim()
		return
	var point := _wall_point(cursor)
	var error := Magic.wall_error(game, point) if point.is_finite() else "Freien Boden wählen"
	wall_preview.visible = error.is_empty()
	$HUD.aim_hint = error if error else "Flammenwand mit Rechtsklick setzen"
	$HUD.rejected_wall = point if error else Vector2.INF
	if wall_preview.visible:
		wall_preview.preview_wall(point, Magic.direction(game.hero_pos, point))
	$HUD.queue_redraw()


func _spell(id: String, point := Vector2.INF) -> void:
	if id == "portal":
		_portal()
		return
	if in_village():
		$HUD.notice("Zauber wirken im Gewölbe und auf Nebenpfaden.")
		return
	var before := game.hero.hp
	var failure := descent.cast_spell(id, point)
	if failure:
		$HUD.notice(failure)
		return
	sound.play(&"attack", game.hero_pos)
	if id == "heal":
		$HUD.notice("Heilung   ·   +%d Leben" % (game.hero.hp - before))
	$HUD.refresh_quick()
	_save()


func _toggle_callings() -> void:
	if callings.visible:
		callings.close()
	elif journey.visiting and not _paused():
		$HUD.notice("Die Klasse lässt sich nach der Heimkehr wechseln.")
	elif in_village() and not _paused():
		callings.open(journey.inventory.calling)


func _choose_calling(id: String) -> void:
	if not journey.choose_calling(id):
		return
	_change()
	$HUD.reset(journey, game, camera)
	$HUD.notice("%s   ·   %s" % [Journey.Calling.NAMES[id], journey.skills.title()])


func _toggle_bag() -> void:
	if shop.visible:
		shop.close()
	if panel.visible:
		panel.close()
	elif not _paused() and (in_village() or not descent.finished()):
		panel.open(journey.inventory, null, game.hero, not in_village(), journey.skills)


func _toggle_skills() -> void:
	if skills.visible:
		skills.close()
	elif not _paused() and (in_village() or not descent.finished()):
		skills.open(journey.skills, journey, $HUD/CastSecond.has_focus())


func _open_pause() -> void:
	if not _paused() and (in_village() or not descent.finished()):
		pause_menu.open()


func _open_mixer() -> void:
	if pause_menu.visible:
		pause_menu.hide()
		mixer.open(sound.levels)
		mixer.closed.connect(pause_menu.open, CONNECT_ONE_SHOT)
	elif not _paused() and (in_village() or not descent.finished()):
		mixer.open(sound.levels)


func _mix_changed() -> void:
	_levels_dirty = true
	sound.apply_levels()
	$HUD.set_muted(sound.muted)


func _change_effects() -> void:
	_pickup_options()
	bursts.bright = sound.levels.bright
	bursts._impacts.blood = sound.levels.blood
	if not sound.levels.numbers:
		$HUD.numbers.clear()
		$HUD.queue_redraw()
	$Crypt.bright = sound.levels.bright
	_levels_dirty = true
	_save_levels()


func _save_levels() -> void:
	if not _levels_dirty:
		return
	_levels_dirty = not sound.levels.save_settings()
	if _levels_dirty:
		$HUD.notice("Einstellungen konnten nicht gespeichert werden.")


func _exit_tree() -> void:
	if _levels_dirty:
		sound.levels.save_settings()


func _toggle_sound() -> void:
	sound.levels.muted = not sound.muted
	_mix_changed()
	_save_levels()


func _thunder() -> void:
	# Auch ein Klassenangriff zwischen zwei Physiktakten kann die Serie voll machen.
	var wave := game.wrath
	sound.strike(wave.origin)
	bursts.toll(_world(wave.origin), wave)
	bursts.detonate(_world(wave.origin), 4.5, true)
	_impact(_world(wave.origin))
	$HUD.notice("100 Siege · Großer Glockenschlag")


func _ring() -> void:
	if _paused() or in_village() or descent.finished():
		return
	if not game.ring():
		$HUD.notice("Glockenklang · %d von %d Ladungen" % [game.wrath.charge, game.wrath.REQUIRED])
		return
	_cancel_aim()
	sound.strike(game.hero_pos)
	bursts.toll(hero.position, game.wrath)
	_impact(hero.position)


func _cast(second := false) -> void:
	if _paused() or in_village() or descent.finished():
		return
	var aim := game.warden_pos
	var id := journey.skills.secondary if second else journey.skills.active
	if id.is_empty():
		$HUD.notice("Ab Stufe 2 erhältst du eine zweite Fähigkeit.")
		return
	if id == "judgment" and journey.skills.specialization == "counter" and journey.skills.mark_time() > 0.0:
		for foe in game.enemies:
			if foe.fighter == journey.skills.marked:
				aim = foe.pos
				break
	var failure := descent.cast(second)
	if not failure.is_empty():
		$HUD.notice(failure)
		return
	_cancel_aim()
	sound.play(&"attack", game.hero_pos)
	var targets: Array[Vector3] = []
	for i in game.hits:
		targets.append(_figures[i].position)
		if id in ["banish", "bastion"]:
			_figures[i].interrupt()
		_hit(i, &"hit", targets.size() == 1)
		if id == "smash" and game.enemies[i].fighter.hp == 0:
			_figures[i].death_mode = Collapse.Mode.HURL
	if id in ["smash", "judgment", "bastion"]:
		_impact(targets[0] + Vector3.UP * 0.1)
		props.strike(game.hero_pos, journey.skills.ACTIONS[id].reach)
	var reach: float = journey.skills.ACTIONS[id].reach
	if id == "throw":
		var axis := game.hero_pos.direction_to(aim)
		while reach > 0 and not game.room.clear(game.hero_pos, game.hero_pos + axis * reach):
			reach -= 0.05
	bursts.cast(id, hero.position, _world(aim), targets, reach)
	game.hits.clear()


func _impact(at: Vector3) -> void:
	_shock = 0.18
	bursts.add("dust", at, Vector3.ZERO, 0.55)


func _loss(amount: int, origin: Vector2, cause: StringName, killed: bool, index: int) -> void:
	var figure := hero if index < 0 else _figures[index]
	figure.incoming = origin
	figure.cause = cause
	if index >= 0:
		figure.burning = killed and cause in [&"blast", &"fire"]
		if sound.levels.numbers and figure.visible:
			$HUD.record_damage(game.enemies[index], amount, index == game.target_index)


func _react(figure: Figure, push: Vector3, cue: StringName, foe: Enemy = null) -> void:
	if not figure.wounded:
		return
	if not figure.visible:
		figure.wounded = false
		return
	if figure.incoming.is_finite():
		var ray := Encounter.Room.Bridge.flat(foe.pos if foe else game.hero_pos) - Encounter.Room.Bridge.flat(figure.incoming)
		push = Vector3(ray.x, 0, ray.y)
	if figure.cause in [&"blast", &"perfect", &"wall", &"collision"]:
		cue = &"heavy"
	figure.hit(push, cue)
	var killed := foe.fighter.hp == 0 if foe else game.hero.hp == 0
	var origin := figure.position
	var height := figure.height * figure.scale.y * (0.72 if figure == hero else 0.62)
	# Bei einem Sprung beginnt der Ausstoß am Körper und endet am Boden.
	if foe and (foe.leap > 0.0 or foe.emergence > 0.0 or foe.launched_from.is_finite()):
		origin.y = $Crypt.floor_height(foe.pos)
		height = maxf(0.08, height + figure.position.y - origin.y)
	var power := 1.32 if cue == &"heavy" else 0.76 if cue == &"thrust" else 0.92
	# Bei einem Wurf gehören die Lache und die verlorene Waffe zur Landung.
	var falls_here := killed and figure.flight < 0.0
	bursts.impact(figure.kind, origin, figure._impulse.normalized(), falls_here, height, power)
	if figure.burning:
		bursts.add("burn", origin, Vector3.UP * height, 0.84)
	if falls_here and figure.kind == "gnome":
		figure._weapon.hide()


func _hit(index: int, cue: StringName = &"hit", audible := true) -> void:
	var push := game.enemies[index].pos - game.hero_pos
	var figure := _figures[index]
	if figure.cause in [&"blast", &"trap", &"fire", &"frost"]:
		cue = &"hit"
		audible = false
	var forceful := cue == &"heavy" or figure.cause == &"perfect" or (cue != &"hit" and game.combo == 4)
	props.strike(game.enemies[index].pos, 2.15 if forceful else 1.24)
	if audible and forceful:
		_impact(figure.position)
	var foe := game.enemies[index]
	if foe.launched_from.is_finite() and is_equal_approx(foe.stagger, Encounter.STAGGER):
		figure.interrupt()
		if figure.flight < 0.0:
			figure.flight = 0.0
			figure.flight_scale = figure.scale.y
	var heavy := forceful or foe.launched_from.is_finite()
	_react(figure, Vector3(push.x, 0.0, push.y), &"heavy" if heavy else cue, foe)
	if foe.fighter.hp == 0 and cue != &"hit":
		match game.hero.technique:
			Loot.Move.LEAP: figure.death_mode = Collapse.Mode.BURST
			Loot.Move.SWEEP: figure.death_mode = Collapse.Mode.HURL
			Loot.Move.SPIN: figure.death_mode = Collapse.Mode.CUT
			Loot.Move.THRUST: figure.death_mode = Collapse.Mode.IMPACT
	if audible:
		sound.play(&"heavy" if forceful else cue, game.enemies[index].pos)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_right_click()
		_cancel_aim()
		game.release()


func _input(event: InputEvent) -> void:
	if reader.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE: reader.close()
				KEY_LEFT, KEY_PAGEUP: reader.turn(-1)
				KEY_RIGHT, KEY_PAGEDOWN: reader.turn(1)
				_: return
			get_viewport().set_input_as_handled()
		return
	if descent and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		game.release()
	if _aiming and event is InputEventMouseMotion:
		_preview_wall(event.position)
	if descent and game.steering and event is InputEventMouseMotion:
		_held_cursor = event.position
	elif descent and game.holding and event is InputEventMouseMotion:
		var point := _floor_point(event.position)
		if point.is_finite():
			game.hold(point - game.hero_pos)
	# Leertaste vor der GUI abfangen, damit ein fokussierter Platz nicht mit auslöst.
	if event is InputEventKey and event.keycode == KEY_SPACE and not _paused():
		if event.pressed and not event.echo and descent and not descent.finished():
			_spell("heal")
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if mixer.visible:
		if event.keycode == KEY_M:
			mixer.toggle_mute()
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		_cancel_right_click()
		if _aiming:
			_cancel_aim()
		elif not _paused():
			_open_pause()
		else:
			for window in [panel, skills, menu, shop, pause_menu, callings, weir, contracts, arena_panel]:
				if window.visible:
					window.close()
					break
	elif event.keycode == KEY_L:
		if menu.visible:
			menu.read_stories()
		elif not _paused():
			$HUD.read_here()
	elif event.keycode == KEY_A and in_village():
		_request_arena("start")
	elif event.keycode in [KEY_N, KEY_D] and descent and descent.arena:
		_request_arena("next" if event.keycode == KEY_N else "leave")
	elif event.keycode == KEY_C:
		_toggle_callings()
	elif event.keycode == KEY_I:
		_toggle_bag()
	elif event.keycode >= KEY_0 and event.keycode <= KEY_9:
		var number: int = event.keycode - KEY_0
		if skills.book.visible:
			skills.book.assign(number)
		else:
			_quick(number)
	elif event.keycode == KEY_K:
		_toggle_skills()
	elif event.keycode == KEY_F and descent and not _paused():
		descent.parry()
	elif event.keycode == KEY_T:
		_open_mixer()
	elif event.keycode == KEY_M:
		_toggle_sound()
	elif event.keycode == KEY_R and descent and descent.finished():
		_restart()
	else:
		return
	get_viewport().set_input_as_handled()


func _wall_point(cursor: Vector2) -> Vector2:
	if not get_viewport().get_visible_rect().has_point(cursor) or $HUD.over_hud(cursor):
		return Vector2.INF
	var point := _floor_point(cursor)
	# Die Rückprojektion an der Reichweitengrenze kann um Bruchteile eines Millimeters abweichen.
	var distance := point.distance_to(game.hero_pos)
	if distance > Magic.REACH and distance <= Magic.REACH + 0.001:
		point = game.hero_pos.move_toward(point, Magic.REACH - 0.00001)
	return point


func _floor_point(cursor: Vector2) -> Vector2:
	var ray := camera.project_ray_origin(cursor)
	var direction := camera.project_ray_normal(cursor)
	# Bei stark herausgezoomter Kamera kann der Strahl unter dem Boden beginnen.
	var point: Variant = Plane(Vector3.UP).intersects_ray(ray, direction)
	if point == null:
		return Vector2.INF
	var floor_point := Vector2(point.x, point.z)
	return floor_point if in_village() else $Crypt.pick_floor(floor_point, direction)


func _unhandled_input(event: InputEvent) -> void:
	if _paused() or (descent and descent.finished()):
		return
	if event is InputEventKey and event.keycode == KEY_E and event.pressed and not event.echo:
		if descent and descent.shaft_story and descent.use_device():
			_cancel_aim()
			get_viewport().set_input_as_handled()
		elif descent and descent.current == Dungeon.CACHE and descent.plan.story:
			if descent.investigate(descent.plan.story.nearest(game.hero_pos)):
				_cancel_aim()
				get_viewport().set_input_as_handled()
		elif descent and (descent.recover() or descent.use_mill() or descent.pull_lever() or descent.read_inscription()):
			_cancel_aim()
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_right_click(event)
		get_viewport().set_input_as_handled()
		return
	if event.button_index == MOUSE_BUTTON_MIDDLE and descent:
		descent.parry()
		get_viewport().set_input_as_handled()
		return
	if descent and game.room.hall and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 0.125 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.125
		_overview = clampf(_overview + step * event.factor, 0.0, 1.0)
		_resize()
		_position_camera(true)
		$HUD.queue_redraw()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cursor: Vector2 = event.position
	if descent and descent.shaft_combat and descent.shaft_combat.trial:
		# In der Übersicht überlagern sich Hahn, sicherer Tritt und Gegner.
		var nearest := Vector2.INF
		var distance := 24.0
		for point in descent.shaft_combat.trial.steps():
			var gap := cursor.distance_to(camera.unproject_position(_world(point)))
			if gap <= distance:
				distance = gap
				nearest = point
		if nearest.is_finite():
			descent.move_to(nearest)
			return
	var index := _enemy_at(cursor)
	var target: Variant = $HUD.target_at(cursor)
	if in_village() and target is String:
		match target:
			"arena": _request_arena("start")
			"tablet": reader.open("Namenstafel", Lore.well(journey))
			"shaft": _enter_shaft()
			"shaft_log": _shaft_log()
		return
	if game.powder and target is Vector2 and Encounter.Powder.POINTS.find(target) in Encounter.Powder.CASKS:
		var i := Encounter.Powder.POINTS.find(target)
		if not game.powder.burning(i) and not game.powder.spent(i):
			_approach_container(target)
		return
	if index < 0 and target == null:
		if descent and descent.hunt and road.select(self, cursor):
			return
		var container := Vector2.INF
		if descent and game.powder and powder_trail:
			container = powder_trail.pick(camera, cursor)
		if not container.is_finite():
			container = props.container_at(camera, cursor)
		if container.is_finite():
			if not _approach_container(container):
				$HUD.reject(cursor)
			return
	if in_village():
		var goal_point := _floor_point(cursor)
		if target is Vector2:
			goal_point = target
		var path := Village.path(game.hero_pos, goal_point)
		if path.is_empty():
			$HUD.reject(cursor)
			return
		game.stop_actions()
		_target = goal_point if target is Vector2 else Vector2.INF
		game.route = path
	elif target is String and target == descent.inscription():
		descent.read_inscription()
	elif target is Vector2:
		descent.investigate(target)
	elif target is Descent.Channel:
		descent.pull_lever()
	elif index >= 0:
		descent.attack(index)
		game.hold(game.warden_pos - game.hero_pos)
	elif target is Loot:
		descent.collect(target)
	elif target is int and target >= Descent.SHAFT_CONTROL:
		descent.use_device(target - Descent.SHAFT_CONTROL)
	elif target is int and target == Descent.SHORTCUT:
		descent.use_shortcut()
	elif target is int and target == Descent.MOLD:
		descent.recover()
	elif target is int and target == Descent.MILL_DEVICE:
		descent.use_mill()
	elif target is int:
		if not descent.travel(target):
			$HUD.notice("Besiege zuerst die Wache.")
	elif descent.plan.mill and game.room.hall.belfry.has_point(_floor_point(cursor)) and descent.use_mill():
		return
	elif descent.move_to(_floor_point(cursor)):
		_held_cursor = cursor
		game.steering = true
	else:
		$HUD.reject(cursor)


func _enemy_at(cursor: Vector2) -> int:
	if in_village() or not descent.guarded():
		return -1
	if game.squad:
		var handle: int = $HUD.distant_enemy_at(cursor)
		if handle >= 0:
			return handle
	var best := INF
	var index := -1
	for i in game.enemies.size():
		if game.enemies[i].fighter.hp == 0:
			continue
		var figure := _figures[i]
		if not figure.visible:
			continue
		var feet := camera.unproject_position(figure.position)
		var head := camera.unproject_position(figure.position + Vector3.UP * figure.height)
		var nearest := Geometry2D.get_closest_point_to_segment(cursor, head, feet)
		var distance := cursor.distance_to(nearest)
		var width := feet.distance_to(head) * figure.pick_width
		if figure.kind == "gnome":
			width = maxf(width, 28.0)
		if distance < width and distance < best:
			index = i
			best = distance
	return index if index >= 0 else $HUD.distant_enemy_at(cursor)


func _physics_process(delta: float) -> void:
	if _paused():
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	var before := game
	$HUD.advance_numbers(delta)
	_shock = maxf(0.0, _shock - delta)
	var swinging := game.hero.phase == Fighter.Phase.WINDUP
	var defending := game.guarding
	if in_village():
		_town_step(delta)
	else:
		# Beim Nachrücken kann dieselbe Begegnung eine neue Glocke erhalten.
		var wave := game.wrath
		var elapsed := wave.elapsed
		if game.steering:
			game.steer(_floor_point(_held_cursor), delta)
		descent.advance(delta)
		if descent and descent.plan.mill and descent.plan.mill.released:
			$Crypt.turn_wheel(delta)
		if before == game:
			props.resonate(wave, elapsed)
		_add_figures()
	if before != game:
		return
	sound.listen(game.hero_pos)
	if defending and game.hero.counter:
		if game.hero.perfect_counter:
			$HUD.notice("Perfekt!", 900)
		sound.play(&"blade", game.hero_pos)
		hero.trail.clash(hero.position, warden.position)
	elif not swinging and game.hero.phase == Fighter.Phase.WINDUP:
		sound.play(&"attack", game.hero_pos)
	if hero.wounded:
		var attacker := game.last_attacker
		var push := game.hero_pos - attacker.pos if attacker else Vector2.ZERO
		var heavy := attacker and attacker.kind in ["boss", "warden", "troll", "skeleton_sword", "stag"]
		var cue: StringName = &"heavy" if heavy else &"hit"
		_react(hero, Vector3(push.x, 0.0, push.y), cue)
		if descent:
			props.strike(game.hero_pos, 1.85 if heavy else 1.0)
		if heavy:
			_impact(hero.position)
		if game.hero.hp > 0:
			sound.play(&"hit", game.hero_pos)
	if descent:
		for i in descent.magic.hits:
			_hit(i, &"hit", i == descent.magic.hits[0])
		descent.magic.hits.clear()
		for i in game.wrath.hits:
			var figure := _figures[i]
			_react(figure, (figure.position - bursts.bell.position).slide(Vector3.UP), &"heavy", game.enemies[i])
			if game.enemies[i].fighter.hp == 0:
				figure.death_mode = Collapse.Mode.BURST
				bursts.add("soul", figure.position, Vector3.ZERO, 1.36)
		game.wrath.hits.clear()
	if descent and not game.hits.is_empty():
		var cue: StringName = journey.inventory.strike().get("impact", &"blade")
		var source := hero.position
		if game.weapon_hit >= 0 and (game.combo == 4 or game.hero.perfect_counter):
			bursts.finish_strike(source, _figures[game.weapon_hit].position,
				game.hero.technique, game.strike_radius(), game.hero.circle)
			if game.combo == 4 and game.weapon_contacts >= 3:
				bursts.add("chips", _figures[game.weapon_hit].position, Vector3.UP, 0.58)
		for i in game.hits:
			_hit(i, cue, i == game.weapon_hit or (game.weapon_hit < 0 and i == game.hits[0]))
			if hero.trail.element == "storm" and _figures[i].cause in [&"weapon", &"perfect", &"wall"]:
				var target := _figures[i].position
				bursts.add("arc", source + Vector3.UP, target - source, 0.32 if hero.rare_weapon else 0.21)
				source = target
		game.hits.clear()
	_update_view(delta)
	_advance_right_click(delta)


func _position_camera(cut: bool) -> Vector3:
	var focus := Vector3.UP * 0.5
	if descent and game.room.hall:
		# Seitenschiffe bleiben erkundbar, ohne die Figuren auf Kartenmaßstab
		# zu verkleinern. Am Rand blicken wir ein Stück zur Hallenmitte zurück.
		var ground := Vector3(hero.position.x, 0, hero.position.z)
		# In der Grabkammer sollen Zulauf und Ziel beim Betreten gemeinsam ins Bild passen.
		if game.room.reach:
			ground.y = hero.position.y
		var margin := 6.4 if descent.current == Dungeon.CACHE and descent.plan.story else 2.8
		focus += (ground - (ground * (1.0 - _follow_weight)).limit_length(margin)) * (1.0 - _overview)
	elif descent:
		focus += hero.position * _follow_weight
		# In der vorderen Ecke Platz für Beutel oberhalb der Bedienleiste lassen.
		var front := maxf(0.0, hero.position.x + hero.position.z - 10.0)
		focus += Vector3(1, 0, 1) * front * 0.35
	else:
		var shift := Village.Paths.camera_offset(game.hero_pos)
		focus = Vector3(shift.x, 0.45, shift.y)
	var offset := VAULT_OFFSET if descent else CAMERA_OFFSET
	if _shock > 0 and sound.levels.shake:
		focus += Vector3(sin(125 * _shock), cos(86 * _shock), 0) * 0.11 * (_shock / 0.18) ** 2
	var distance := 6.0 if descent and game.room.reach else 1.0
	var eye := focus + offset * (1.0 + _overview * distance)
	if cut or camera.position != eye:
		camera.position = eye
		camera.look_at(focus)
	if cut:
		# Bei einem Schnitt müssen Anzeige und Klickziele noch im selben
		# Bild den neuen Ausschnitt verwenden. Die Kamera puffert sonst
		# die alte Projektion bis zum nächsten gerenderten Bild.
		camera.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	elif camera.physics_interpolation_mode == PHYSICS_INTERPOLATION_MODE_OFF:
		camera.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
		camera.reset_physics_interpolation()
	return offset


func _airborne(figure: Figure, foe: Enemy, delta: float) -> bool:
	# Die Spiellogik hat das Ziel schon versetzt. Auch ein Toter fliegt bis dorthin.
	if not foe.launched_from.is_finite():
		figure.flight = -1.0
		figure.scale.y = figure.flight_scale
		return false
	var duration := Encounter.STAGGER * 0.5
	var from := _world(foe.launched_from)
	var to := _world(foe.pos)
	var previous := figure.flight
	figure.flight += delta
	var progress := minf(1.0, figure.flight / duration)
	figure.position = from.lerp(to, progress)
	figure.position.y += 0.38 * sin(progress * PI)
	if progress < 1:
		return true
	if previous < duration:
		bursts.add("dust", to, Vector3.ZERO, 0.42)
		var direction := from.direction_to(to).slide(Vector3.UP).normalized()
		if direction.is_zero_approx():
			direction = figure._impulse.normalized()
		if foe.hit_wall:
			bursts.add("chips", to + Vector3.UP * 0.54, -direction, 0.46)
		if foe.hit_wall or foe.fighter.hp == 0:
			bursts.impact(foe.kind, to, direction, foe.fighter.hp == 0, figure.height * 0.55,
				1.25 if foe.hit_wall else 0.6)
			if foe.kind == "gnome" and foe.fighter.hp == 0:
				figure._weapon.hide()
	if foe.hit_wall:
		figure.scale.y = figure.flight_scale * lerpf(0.74, 1.0, smoothstep(duration, duration + 0.08, figure.flight))
		if figure.flight < duration + 0.08:
			return true
	figure.flight = -1.0
	return false


func _update_view(delta: float) -> void:
	if descent and descent.hunt and is_instance_valid(road):
		road.sync(descent, delta)
		$Crypt.under_bridge = not road.deck.visible
	props.advance(delta)
	var gate := _world(Village.STAIRS) if journey.visiting else Vector3.INF
	bursts.advance(delta, descent.magic if descent else null, game.room, _world, gate)
	_pose(hero, game.hero, game.hero_pos, game.container if game.container.is_finite() else game.warden_pos, delta)
	if descent:
		for i in game.enemies.size():
			var foe := game.enemies[i]
			if game.room.reach and foe.fighter.hp:
				_figures[i].visible = not Encounter.Room.Bridge.hidden(foe.pos, game.hero_pos)
			# Fallen und Schachtprüfungen verursachen auch ohne Waffenliste Schaden.
			if _figures[i].wounded:
				_react(_figures[i], Vector3.ZERO, &"hit", foe)
			if not _figures[i].visible:
				continue
			if _figures[i].flight >= 0.0 and _airborne(_figures[i], foe, delta):
				continue
			if foe.fighter.hp == 0:
				if foe.fled:
					_figures[i].hide()
					continue
				_falls[i] += delta
				if _figures[i].burning:
					_figures[i]._material.set_shader_parameter("charred", smoothstep(0.06, 0.26, _falls[i]))
					if _falls[i] < 0.28:
						continue
				if _figures[i].anatomy:
					_shatter(_figures[i])
					continue
				var dissolve := foe.kind in ["troll", "vampire"]
				if _falls[i] > (0.12 if dissolve else 0.65):
					_figures[i].hide()
			if _figures[i].visible:
				_pose(_figures[i], foe.fighter, foe.pos, foe.aim, delta, foe.circling)
				if foe.emergence > 0:
					_figures[i].position.y -= _buried(foe)
				elif foe.leap > 0:
					var height := 1.25 if foe.kind == "vampire" else 0.72
					_figures[i].position.y += height * sin(PI * foe.leap / 0.36)
		for pieces in _remains:
			pieces.advance(delta)
	shaft_battle.display(descent.shaft_combat if descent else null, _figures)
	if descent and not descent.guarded():
		if shaft_props:
			shaft_props.advance(delta)
		_follow_weight = move_toward(_follow_weight, 0.28, delta * 0.6)
	var offset := _position_camera(delta == 0.0)
	_update_marks()
	if delta == 0.0:
		# Erst jetzt steht auch der Bodenring am neuen Ort.
		hero.reset_physics_interpolation()
		halo.reset_physics_interpolation()
	var points: Array[Vector3] = [hero.position]
	for figure in _figures:
		if figure.visible:
			points.append(figure.position)
	if descent:
		var actors := points.size()
		for point in descent.ground().values():
			points.append(_world(point))
		if not descent.inscription().is_empty():
			points.append(_world(descent.inscription_point()) + Vector3.UP * 0.34)
		if descent.mold.is_finite():
			points.append(_world(descent.mold) + Vector3.UP * 0.45)
		if goal.visible:
			points.append(goal.position)
		# Die Markierungen brauchen freie Sicht, werfen aber keine Figurenschatten.
		if descent.shaft_combat and descent.shaft_combat.trial:
			var trial := descent.shaft_combat.trial
			for anchor in trial.anchors:
				points.append(_world(anchor))
			for mark in [trial.goal, trial.tap, trial.post]:
				if mark.is_finite():
					points.append(_world(mark))
		for device in descent.shaft_controls():
			var offset_side := Vector3(0.45, 0, -0.45)
			var center := _world(device.point) + Vector3.UP * 0.6
			points.append(center + offset_side)
			points.append(center - offset_side)
		if trace and descent.current == Dungeon.CACHE:
			trace.advance(delta)
			for point in trace.markers:
				points.append(_world(point) + Vector3.UP * 0.45)
		$Crypt.reveal(points, offset, actors, delta)
		if _warning and sound.levels.bright:
			$Crypt.light_attacker(_world(_warning.pos), _warning.fighter.progress())
		else:
			$Crypt.light_attacker(Vector3.INF)
	$HUD.refresh_view()
	var mouse := get_viewport().get_mouse_position()
	if _aiming:
		_preview_wall(mouse)
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		return
	var hover := _enemy_at(mouse) >= 0 or $HUD.target_at(mouse) != null or props.container_at(camera, mouse).is_finite()
	if descent and descent.hunt:
		hover = hover or road.object_at(camera, mouse).is_finite()
	var hand := (in_village() or not descent.finished()) and hover
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


func _pose(figure: Figure, actor: Fighter, point: Vector2, rival: Vector2, delta: float,
		circling := false) -> void:
	var previous := figure.position
	var current := _world(point)
	if previous != current:
		figure.position = current
	var direction := current - previous
	direction.y = 0.0
	var distance := direction.length()
	var preparing := actor.phase == Fighter.Phase.WINDUP
	var defending := figure == hero and game.guarding
	var repositioning := figure != hero and distance > 0.00001 \
		and (circling or actor.phase == Fighter.Phase.RECOVERY)
	var travel := direction
	if figure == hero:
		hero.chaining = game.attacking and not defending and actor.in_reach(point.distance_to(rival)) \
			and game.room.clear(point, rival)
	figure.follow_up = actor.follow_up
	figure.bright = sound.levels.bright
	figure.light_silhouette(point.distance_to(game.hero_pos), preparing or figure == warden)
	figure.combo = game.combo if figure == hero and actor.phase != Fighter.Phase.IDLE else 0
	figure.guard = move_toward(figure.guard, 1.0 if defending else 0.0, delta * 14.0)
	if figure == warden and figure.kind not in Enemy.BOWS:
		var beat := 0.0
		if game.guarding and preparing:
			beat = smoothstep(0.81, 1.0, actor.progress())
		elif game.hero.counter and actor.phase == Fighter.Phase.RECOVERY:
			beat = 1.0 - smoothstep(0.06, 0.34, actor.progress())
		figure.deflection = move_toward(figure.deflection, beat, delta * 18.0)
	else:
		figure.deflection = move_toward(figure.deflection, 0.0, delta * 10.0)
	# Der Konterschritt gehört zur Schlagpose. Ein zusätzlicher Laufschritt
	# würde den Sprung abbrechen und am Kontakt den Blick seitwärts reißen.
	if figure == hero and game.counter_stepped:
		distance = 0.0
		direction = Vector3.ZERO
	if preparing or defending:
		figure.target_distance = point.distance_to(rival if figure == hero else game.hero_pos)
		direction = Vector3(rival.x - point.x, 0, rival.y - point.y)
	elif repositioning and figure.kind != "stag":
		direction = hero.position - figure.position
		direction.y = 0.0
	var turn_speed := Figure.TURN_SPEED
	if actor.hp == 0:
		direction = Vector3.ZERO
		turn_speed = 0.0
	elif figure == hero and game.attacking and not defending and delta > 0.0:
		# Selbst die halbe Drehung zum nächsten Gegner endet vor dem
		# schnellsten Dolchkontakt. Bei einem Konter folgt der Blick dem Ziel.
		if hero.chaining and actor.phase == Fighter.Phase.RECOVERY:
			direction = Vector3(rival.x - point.x, 0, rival.y - point.y)
		turn_speed = 24.0
	elif game.horde and figure != hero and actor.phase == Fighter.Phase.IDLE:
		if direction.is_zero_approx():
			direction = hero.position - figure.position
		turn_speed = 9.0
	elif preparing or defending or repositioning:
		# Warnbahn und Deckung geben die Richtung unmittelbar vor.
		turn_speed = 0.0
	figure.face(direction, delta, turn_speed)
	if repositioning:
		var local := figure.basis.inverse() * travel
		figure.shuffle = Vector2(local.x, local.z).normalized()
	elif actor.phase != Fighter.Phase.RECOVERY:
		figure.shuffle = Vector2.ZERO
	figure.pose(delta, distance > 0.00001, actor.progress() if preparing else -1.0,
		actor.progress() if actor.phase == Fighter.Phase.RECOVERY else -1.0, actor.hp == 0, distance)
	figure.trace(delta, actor, figure == hero and game.reflecting())


func _world(point: Vector2) -> Vector3:
	if in_village():
		return Vector3(point.x, Village.floor_height(point), point.y)
	var floor_point := Encounter.Room.Bridge.flat(point) if game.room.reach else point
	return Vector3(floor_point.x, $Crypt.floor_height(point), floor_point.y)


func _mark(radius: float, color: Color, pilgrim := false) -> MeshInstance3D:
	var circle := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0 / 0.94
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/mark.gdshader")
	material.set_shader_parameter("ink", color)
	material.set_shader_parameter("pilgrim", pilgrim)
	material.set_shader_parameter("width", 0.018 / radius)
	plane.material = material
	circle.mesh = plane
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(circle)
	return circle


func _update_marks() -> void:
	if descent and descent.channel:
		sluice.sync(descent.channel)
		if powder_trail:
			powder_trail.sync(game.powder, sound.levels.bright)
	var lift := Vector3.UP * (0.12 if hero.position.y > 0 else 0.02)
	halo.position = hero.position + lift
	if in_village():
		village.track(game.hero_pos)
	halo.visible = not in_village() and not descent.finished()
	goal.visible = in_village() and not game.route.is_empty()
	if goal.visible:
		goal.position = _world(game.route[-1])
		goal.position.y = 0.024
	eruption.visible = descent != null and not descent.finished() and descent.hazard != null and descent.hazard.warning
	crossing.visible = eruption.visible and descent.hazard.cross
	if eruption.visible:
		var trap := descent.hazard
		eruption.update_area(trap.start, trap.radius, 0, trap.line, trap.end, trap.progress, 0)
		if trap.cross:
			crossing.update_area(trap.across_start, trap.radius, 0, true, trap.across_end, trap.progress, 0)
	var active: Enemy
	var partner: Enemy
	volley.hide()
	if descent and not descent.finished():
		var toll := game.toll
		if toll and toll.remaining > 0.0:
			volley.show()
			volley.update_area(toll.source, toll.RADIUS, 0, false, toll.source,
				1.0 - toll.remaining / toll.WARNING, 0, toll.source, true)
		for foe in game.enemies:
			if foe.fighter.phase == Fighter.Phase.WINDUP and not foe.volley:
				if active:
					partner = foe
					if not game.squad and partner.time_to_hit() < active.time_to_hit():
						partner = active
						active = foe
				else:
					active = foe
			if foe.aftershock > 0.0:
				var progress := maxf(0.0, 1.0 - foe.aftershock / Enemy.AFTERSHOCK_DELAY)
				var center := foe.shock_center
				volley.show()
				volley.update_area(center, foe.shock_radius, foe.shock_inner, false, center,
					progress, 0.0, center, true)
	if active and active != _warning:
		sound.play(&"warn", active.pos)
		if active.kind == "boss":
			$Crypt.ring()
			sound.strike(active.pos)
	_warning = active
	if partner:
		volley.show()
		_squad_warning(volley, partner)
	threat.visible = active != null and (not active.line or game.squad != null or partner != null)
	if threat.visible and (game.squad or partner):
		_squad_warning(threat, active)
		return
	if threat.visible:
		var floor_y := 0.0 if game.room.reach else maxf(_world(active.center).y, hero.position.y)
		if active.kind == "moth":
			volley.show()
			volley.update_area(active.end, active.radius, 0, false, active.end,
				active.fighter.progress(), floor_y, active.pos)
		var axis := active.pos.direction_to(active.aim) if active.kind == "ash_drake" else Vector2.ZERO
		threat.update_area(active.center, active.radius, active.inner, false, active.center,
			active.fighter.progress(), floor_y, active.pos, false, axis)


func _squad_warning(area: WarningArea, foe: Enemy) -> void:
	area.update_area(foe.center, foe.radius, foe.inner, foe.line, foe.end,
		foe.fighter.progress(), _world(foe.center).y, foe.pos)
