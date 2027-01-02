extends RefCounted

const Hall = preload("res://game/hall.gd")
const Gallery = preload("res://art/gallery.gd")
const Models = preload("res://art/models.gd")
const PARTS = preload("res://art/cloister.glb")
const JETS = preload("res://art/streams.gdshader")
const MOTIFS := [&"Votive", &"SaltCart", &"Smelter"]


static func fit_crossing(surface: ShaderMaterial, hall: Hall) -> void:
	var top := hall.crossing[-1] if hall and not hall.crossing.is_empty() else AABB()
	var center := top.get_center()
	surface.set_shader_parameter("crossing", Vector4(center.x, center.z, top.size.x * 0.5, top.size.z * 0.5))
	surface.set_shader_parameter("crossing_height", top.end.y)


static func floor_details(f, hall: Hall) -> void:
	for wall in hall.screens:
		f._wall_base(wall)
	for step in hall.crossing:
		Gallery._step(f, step)
	for rect in hall.stations + hall.fonts:
		var p := rect.get_center()
		f._box(Vector3(p.x, 0.045, p.y), Vector3(rect.size.x, 0.09, rect.size.y), f.IRON)


static func build(f, hall: Hall) -> void:
	for wall in hall.screens:
		_screen(f, wall)
	for rect in hall.stations:
		var point := rect.get_center()
		var part: StringName = MOTIFS[f._depth]
		f._model(PARTS, part, Vector3(point.x, 0.09, point.y))
		var group: MultiMeshInstance3D = f._obstacle(rect)
		group.name = part
		f._obstacles.append(group)
	for rect in hall.fonts:
		_fountain(f, rect)


static func _screen(f, wall: Rect2) -> void:
	# Nur das verdeckende Joch weicht der Kamera. Sockel und Treppenkanten bleiben stehen.
	var axis := Vector2.RIGHT if wall.size.x > wall.size.y else Vector2.DOWN
	var frame := Basis.IDENTITY if axis == Vector2.RIGHT else Basis(Vector3.UP, -PI / 2)
	var length := axis.dot(wall.size)
	var bays := ceili(length / 3.8)
	var width := length / bays
	var extent := wall.size - axis * (length - width)
	for i in bays:
		var point := wall.get_center() + axis * ((i + 0.5) * width - length * 0.5)
		var at := Vector3(point.x, 0.34, point.y)
		var rows: int = 4 + (i + f._depth) % 2
		for row in rows:
			var stones := 3 + row % 2
			var unit := width / stones
			for j in stones:
				var p := at + frame.x * ((j + 0.5) * unit - width * 0.5)
				var tint: Color = f.SLATE.lightened(f._weather.randf_range(0, 0.12))
				f._stone(p + Vector3.UP * (0.17 + row * 0.34), Vector3(unit - 0.015, 0.33, 1.15), tint, frame)
		var cap := at + Vector3.UP * rows * 0.34
		f._stone(cap, Vector3(width - 0.02, 0.12, 1.28), f.TRIM, frame)
		f._stone(cap + Vector3.UP * 0.085, Vector3(width - 0.04, 0.055, 1.16), f.BRASS, frame)
		if rows == 5 or bays == 1:
			f._model(PARTS, &"Tracery", cap + Vector3.UP * 0.114, frame)
		for side: int in [-1, 1]:
			var foot := at + frame.x * side * (width * 0.5 - 0.17)
			f._stone(foot + Vector3.UP * 0.84, Vector3(0.31, 1.68, 1.37), f.TRIM, frame)
			f._stone(foot + Vector3.UP * 1.7, Vector3(0.32, 0.084, 1.4), f.BRASS, frame)
			var face := at + Vector3.UP * 0.87 + frame.z * side * 0.59
			var turn := frame * Basis(Vector3.BACK, PI / 4)
			f._stone(face, Vector3(0.43, 0.43, 0.085), f.IRON, turn)
			f._stone(face + frame.z * side * 0.05, Vector3(0.31, 0.31, 0.07), f.BRASS, turn)
		var rect := Rect2(point - extent * 0.5, extent)
		f._obstacles.append(f._obstacle(rect, 0.34))


static func _fountain(f, rect: Rect2) -> void:
	var center := rect.get_center()
	var base := Vector3(center.x, 0.09, center.y)
	f._model(PARTS, &"Font", base)
	var group: MultiMeshInstance3D = f._obstacle(rect)
	group.name = "Fountain"
	f._obstacles.append(group)
	var material := ShaderMaterial.new()
	material.shader = JETS
	material.set_shader_parameter("depth", f._depth)
	Models.place(group, PARTS, &"Streams", base, Basis.IDENTITY, material)
	for bowl in [Vector2(2.12, 0.53), Vector2(1.19, 1.55)]:
		var water := Gallery._sheet(group, "Basin", Vector2.ONE * bowl.x, Gallery.WATER)
		water.position = base + Vector3.UP * bowl.y
		water.material_override.set_shader_parameter("depth", f._depth)
		water.material_override.set_shader_parameter("dark", f._shaft_floor >= 37)
		water.material_override.set_shader_parameter("streams", bowl.y < 1.0)
