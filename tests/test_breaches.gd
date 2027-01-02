extends RefCounted

const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-breach-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.journey.depart()
	scene._begin()
	scene.game.alert = true
	for foe in scene.game.enemies.slice(-4):
		foe.fighter.take_damage(999)
	var first: int = scene.game.enemies.size()
	var seen := false
	for i in 45:
		scene._physics_process(Pilgrim.STEP)
		if scene.game.enemies.size() <= first:
			continue
		seen = true
		var point: Vector3 = scene._figures[first].get_global_transform_interpolated().origin
		check.call(point.y < -1.0, "Verstärkung beginnt unter der Klappe statt auf dem Boden")
		break
	check.call(seen, "Horde erhält Verstärkung")
	var batch := scene.bursts.get_node_or_null("Hatches") as MultiMeshInstance3D
	check.call(batch and batch.multimesh.visible_instance_count >= 12,
		"Die aufbrechende Falltür hat räumliche Scharniere, Beschläge und Splitter")
	if batch:
		var count := batch.multimesh.visible_instance_count
		scene._open_pause()
		scene._physics_process(1.0)
		check.call(batch.multimesh.visible_instance_count == count, "Pause hält die Klappe an")
		scene.pause_menu.close()
		scene.bursts.advance(1.0)
		check.call(batch.multimesh.visible_instance_count == 0, "Weg und Warnflächen werden wieder frei")
		for depth in 3:
			for i in 24:
				scene.bursts.breach(Vector3(i - 12, 0, 0), depth)
			scene.bursts.advance(0.12)
			var n := batch.multimesh.visible_instance_count
			check.call(n > count and n <= batch.multimesh.instance_count, "Begrenzte Aufbrüche pro Ebene")
			scene.bursts.reset()
			check.call(batch.multimesh.visible_instance_count == 0, "Beim Raumwechsel keine Reste")
	scene.free()
	await tree.process_frame
