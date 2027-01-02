extends RefCounted

const Duel = preload("res://game/duel.gd")
const Dungeon = Duel.Dungeon
const Light = preload("res://art/vault_light.gd")
const EXPECTED := [
	Light.MOONSTEEL, Light.MOONSTEEL, Light.MOONSTEEL, Light.MOONSTEEL,
	Light.BONE_ASH, Light.BONE_ASH, Light.BONE_ASH, Light.BONE_ASH,
	Light.SLATE, Light.SALT, Light.IRON, Light.IRON,
	Light.MOONSTEEL, Light.MOONSTEEL, Light.MOONSTEEL, Light.MOONSTEEL,
	Light.VIOLET, Light.VIOLET, Light.VIOLET, Light.VIOLET,
	Light.VERDIGRIS, Light.VERDIGRIS, Light.VERDIGRIS, Light.VERDIGRIS,
	Light.BONE_ASH, Light.BONE_ASH, Light.BONE_ASH, Light.BONE_ASH,
	Light.VIOLET, Light.VIOLET, Light.VIOLET, Light.VIOLET,
	Light.VERDIGRIS, Light.VERDIGRIS, Light.VERDIGRIS, Light.VERDIGRIS,
	Light.IRON, Light.SALT, Light.SALT, Light.IRON,
]


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.sound.levels.path = "user://gewölbe-%d.audio" % Time.get_ticks_usec()
	scene.store.path = scene.sound.levels.path + ".json"
	tree.root.add_child(scene)
	scene.sound.muted = true
	scene.set_physics_process(false)
	var daylight := _light(scene, 0)
	scene.journey.depart()
	scene._begin()
	var previous := [Vector2(0.054, 0.145), daylight]
	for depth in 3:
		if depth:
			scene.descent.depth = depth
			scene.descent.restore(Dungeon.ENTRY, [], true, 100)
		for zoom in 2:
			var light := _light(scene, zoom)
			check.call(light.x < previous[zoom].x and light.y < previous[zoom].y,
				"Abgestuftes Streulicht auch in der Übersicht, Tiefe %d" % depth)
			previous[zoom] = light
		_lamps(scene, depth, check)
	scene.descent.restore(Dungeon.CHAMBER, [], true, 100)
	check.call(_light(scene, 0).is_equal_approx(previous[0]), "Glockenkammer bleibt dunkel")
	scene.journey = Duel.Journey.new(1873)
	scene._begin()
	check.call(_light(scene, 0).is_equal_approx(daylight), "Dorflicht nach Rückkehr")
	_shaft(scene, check)
	_reload(scene, daylight, check)
	var path := scene.store.path
	scene.sound.stop()
	scene.free()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _light(scene: Duel, zoom: int) -> Vector2:
	scene._overview = zoom
	scene._resize()
	return Vector2(scene._sky.ambient_light_energy, scene.get_node("Moon").light_energy)


func _lamps(scene: Duel, depth: int, check: Callable) -> void:
	var crypt := scene.get_node("Crypt")
	var range_m: float = [3.75, 3.45, 3.05][depth]
	var lamp: float = [0.57, 0.46, 0.37][depth] * 16.0
	for fire in crypt._fires:
		check.call(is_equal_approx(fire.omni_range, range_m), "Begrenzte Feuerreichweite")
	for arch in crypt._spans:
		for light in arch.get_children():
			if light is SpotLight3D:
				var visible := 1.0 - smoothstep(0.0, 1.0, crypt._fades.get(arch, 0.0))
				check.call(is_equal_approx(light.light_energy, lamp * visible), "Enger Lichtkegel")
				crypt._fade(arch, 0.5)
				check.call(is_equal_approx(light.light_energy, lamp * 0.5), "Bogen blendet anteilig aus")
				crypt._fade(arch, 0.0)
				check.call(is_equal_approx(light.light_energy, lamp), "Keine Aufhellung nach der Freigabe")


func _shaft(scene: Duel, check: Callable) -> void:
	var crypt := scene.get_node("Crypt")
	for number in range(1, 41):
		for zoom in [0.0, 1.0]:
			var base := Light.world(2, 0, zoom)
			var expected: Vector2 = base * (100 - number) * 0.01
			check.call(Light.world((number - 1) % 4, number, zoom).is_equal_approx(expected),
				"Streulicht auf Ebene %d bleibt auf die Glutgießerei bezogen" % number)
		var room := Dungeon.new(1873, 0, Dungeon.VERSION, "", number).room(Dungeon.ENTRY)
		crypt.build(room, 1873, Vector2.INF, false, Light.material_depth(number), false, number)
		check.call(crypt.has_node("Glint") == (number != 32) and crypt.lighting.curve == EXPECTED[number - 1],
			"Widerschein auf Ebene %d" % number)
		var tones: PackedVector3Array = crypt._masonry.get_shader_parameter("tones")
		for i in 3:
			var tone := tones[i]
			var source: Color = EXPECTED[number - 1][i].srgb_to_linear()
			var hue := Vector3(source.r, source.g, source.b).normalized()
			var light := Color(tone.x, tone.y, tone.z).get_luminance()
			check.call(tone.normalized().is_equal_approx(hue) and absf(1.0 - light) < 0.02,
				"Farbton %d auf Ebene %d bleibt nahe am neutralen Grauwert" % [i, number])
		if number == 39:
			crypt._process(0.5)
			for lamp in crypt._fires:
				check.call(is_zero_approx(lamp.light_energy), "Kein Aufflackern im Lager der alten See")
			var position := Vector3(2, 0, -3)
			var points: Array[Vector3] = [position]
			crypt.reveal(points, Vector3(12, 9.8, 12), 1)
			check.call(crypt.get_node("Glint").position.is_equal_approx(position + 0.012 * Vector3.UP),
				"Die Ritzlinien treten nur im Pilgerlicht hervor")
		if number == 35:
			var water: ShaderMaterial = crypt.get_node("Glint").material_override
			crypt.work_done(true)
			check.call(is_zero_approx(water.get_shader_parameter("energy")), "Geschlossene Klappe sperrt das Licht")
			crypt.work_done(false)
			check.call(is_equal_approx(water.get_shader_parameter("energy"), 0.65), "Ebbe gibt den Widerschein frei")
		if number == 27:
			check.call(crypt.get_node("Mist").material_override.get_shader_parameter("steam") and
				crypt.lighting.lamp_power < 0.09, "Unter Dampf verschwinden die fernen Lampen")
		if number == 12:
			crypt.work_done(true)
			check.call(crypt._masonry.get_shader_parameter("cooled"), "Nach dem Guss erlischt die Glut")
		check.call(is_equal_approx(crypt._lantern.light_energy, 11.6),
			"Unverändertes Pilgerlicht")
		check.call(crypt.find_children("*", "OmniLight3D", true, false).size() <= 8,
			"Der Widerschein braucht kein weiteres Punktlicht")
	var pike := Duel.Figure.new(true, "skeleton_pike")
	pike.encrust(4)
	check.call(is_equal_approx(pike._weapon.get_instance_shader_parameter("black_salt"), 0.1),
		"Die Kruste wächst bis zur vierten Ebene")
	pike.encrust(40)
	check.call(is_equal_approx(pike._weapon.get_instance_shader_parameter("black_salt"), 1.0),
		"Die Kruste erreicht an der letzten Speiche ihre volle Stärke")
	pike.free()


func _reload(scene: Duel, daylight: Vector2, check: Callable) -> void:
	for chapter in 10:
		var number := chapter * 4 + 1
		scene.journey = Duel.Journey.new(1873)
		scene.journey.completed = true
		scene.journey.returned = true
		scene.journey.shaft_cleared = chapter
		scene.journey.enter_shaft()
		scene._begin()
		for zoom in 2:
			check.call(_light(scene, zoom).is_equal_approx(Light.world(2, number, zoom)),
				"Streulicht beim Abstieg auf Ebene %d" % number)
		scene._portal()
		check.call(scene.journey.visiting and _light(scene, 0).is_equal_approx(daylight), "Tor führt ins warme Dorf")
		scene.journey = Duel.Checkpoint.decode(Duel.Checkpoint.encode(scene.journey))
		scene._portal()
		check.call(not scene.journey.visiting and scene.get_node("Crypt").lighting.curve == EXPECTED[number - 1],
			"Dieselbe Färbung nach dem Torbesuch auf Ebene %d" % number)
		for zoom in 2:
			check.call(_light(scene, zoom).is_equal_approx(Light.world(2, number, zoom)),
				"Dieselbe Helligkeit nach Laden und Rückkehr auf Ebene %d" % number)
	scene.journey = Duel.Journey.new(1873)
	scene.journey.enter_arena()
	scene._begin()
	check.call(_light(scene, 0).is_equal_approx(Vector2(0.054, 0.145)), "Unveränderte Arena")
	scene.journey = Duel.Journey.new(1873)
	scene.journey.explore(Dungeon.Expedition.FEN)
	scene._begin()
	check.call(_light(scene, 0).is_equal_approx(Vector2(0.081, 0.21)), "Unverändertes Moor")
