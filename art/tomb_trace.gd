extends "res://art/tomb_relic.gd"

const HEIGHT := 1.58
const WATER_START := Story.SOURCE.x + 0.41
const WATER_END := Story.BASIN.x - 0.56

var markers := PackedVector2Array()
var _story: Story
var _waterway: MeshInstance3D
var _wedge: Node3D
var _fill := 0.0
var _mirrors: Array[Node3D] = []
var _light_path: Node3D


func build(story: Story) -> void:
	name = "Trace"
	_story = story
	if story.id == Story.RILL:
		_rill()
		_fill = 1.0 if story.solved() else 0.0
		advance(0.0)
	else:
		_niche()
		reflect()


func _point(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)


func _source() -> void:
	Models.place(self, KIT, "Source", _point(Story.SOURCE))


func _rill() -> void:
	_source()
	var start := _point(Story.SOURCE)
	Models.place(self, KIT, "Spout", start)
	_light(start + Vector3(0.75, 0.63, 0), GLASS, 1.7, 2.4)
	var length := WATER_END - WATER_START
	var center := Vector3((WATER_START + WATER_END) * 0.5, 0, start.z)
	Models.place(self, KIT, "Channel", center, Basis.from_scale(Vector3(length, 1, 1)))
	for i in 16:
		markers.append(Vector2(WATER_START + (i + 0.5) * length / 16, start.z))
	_waterway = _water("Rill", center + Vector3.UP * 0.205, Vector2(length, 0.62), false)
	_basin(_point(Story.BASIN))
	markers.append(Story.BASIN)
	_wedge = Models.place(self, KIT, "Wedge", _point(Story.WEDGE))


func advance(delta: float) -> void:
	if not _waterway:
		return
	if _story.solved():
		_fill = move_toward(_fill, 1.0, delta / 1.7)
	var lift := smoothstep(0.0, 0.18, _fill)
	_wedge.position = _point(Story.WEDGE, 0.52 * lift) + Vector3.FORWARD * lift
	_wedge.rotation.x = -1.32 * lift
	var before := inverse_lerp(WATER_START, WATER_END, Story.WEDGE.x)
	var front := lerpf(before, 1.0, smoothstep(0.05, 0.74, _fill))
	_waterway.mesh.material.set_shader_parameter("fill", front)
	var depth := smoothstep(0.71, 1.0, _fill)
	pool.visible = depth > 0.0
	pool.mesh.material.set_shader_parameter("fill", depth)
	pool.position.y = lerpf(0.12, 0.2, depth)


func _niche() -> void:
	_source()
	markers.append(Story.SOURCE)
	Models.place(self, KIT, "Emitter", _point(Story.SOURCE), Basis.IDENTITY, _luminous())
	for point in _story.controls():
		markers.append(point)
		var at := _point(point)
		Models.place(self, KIT, "Stand", at)
		var mirror := Models.place(self, KIT, "Mirror", at + Vector3.UP * HEIGHT)
		Models.place(mirror, KIT, "Silver", Vector3.ZERO, Basis.IDENTITY, _luminous(1.24))
		_mirrors.append(mirror)
	_tablet(_point(Story.TABLET), PI / 4, false)
	markers.append(Story.TABLET)


func reflect() -> void:
	if _mirrors.is_empty():
		return
	for i in 2:
		_mirrors[i].rotation.y = _story.mirror_angle(i)
	if _light_path:
		_light_path.free()
	var path := Parts.new()
	path.name = "LightPath"
	var rays := _story.rays()
	for i in range(1, rays.size()):
		var a := _point(rays[i - 1], HEIGHT)
		var b := _point(rays[i], HEIGHT)
		var beam := Basis.looking_at(b - a)
		path._box((a + b) * 0.5, Vector3(0.057, 0.057, a.distance_to(b)), IVORY, beam, true)
		path._light(a + (b - a).normalized() * 0.49, IVORY, 1.8, 2.45)
	# Die letzte Lichtspur endet an der Kerbe oder im Staub der Kammer.
	var end := _point(rays[-1], HEIGHT)
	if not _story.solved():
		path._box(end, Vector3(0.17, 0.17, 0.17), IVORY, Basis(Vector3.BACK, PI / 4), true)
	path._light(end + Vector3(0.38, 0.06, 0.35), IVORY, 2.6, 2.4)
	inscription.visible = _story.solved()
	path._finish(2.2)
	_light_path = path
	add_child(path)
