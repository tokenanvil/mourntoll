extends MultiMeshInstance3D

# Eine Instanz enthält den ganzen Einschlag. Der Shader übernimmt Flug,
# Zerreißen der Fäden und Bodenkontakt, auch bei vielen gleichzeitigen Treffern.
enum Medium { BLOOD, BONE, METAL, WOOD, DUST }
const LIMIT := 64
const STAIN_LIMIT := 128
const WALL_LIMIT := 32
const BLOOD_FLIGHT := 1.7
const DRY_SECONDS := 30.0
const SIDES := 5
const SPRAY = preload("res://art/hit_particles.gdshader")
const BLOOD_STAINS = preload("res://art/blood_stains.gdshader")
const Crypt = preload("res://art/crypt.gd")
const Hall = preload("res://game/hall.gd")
const Room = preload("res://game/room.gd")
var room: Room
var blood := true:
	set(value):
		if blood and not value:
			reset()
		blood = value
static var _mesh: ArrayMesh
static var _spots: ArrayMesh
var _clock := 0.0
var _until := PackedFloat64Array()
var _cursor := 0
var _hero_slot := -1
var _stains := MultiMeshInstance3D.new()
var _next_stain := 0
var _walls := MultiMeshInstance3D.new()
var _next_wall := 0
var _dry_at := 0.0
var _bright := true


func _init() -> void:
	name = "Impacts"
	if not _mesh:
		_mesh = _fan()
	_setup(self, _mesh, SPRAY, LIMIT)
	_stains.name = "Stains"
	_setup(_stains, _spots, BLOOD_STAINS, STAIN_LIMIT)
	_stains.material_override.set_shader_parameter("grain", preload("res://art/ashlar.gd").grain())
	_stains.material_override.set_shader_parameter("dry_seconds", DRY_SECONDS)
	add_child(_stains)
	_walls.name = "Walls"
	_setup(_walls, QuadMesh.new(), preload("res://art/wall_stains.gdshader"), WALL_LIMIT)
	_walls.material_override.set_shader_parameter("dry_seconds", DRY_SECONDS)
	add_child(_walls)
	_until.resize(LIMIT)
	reset()


static func _setup(group: MultiMeshInstance3D, model: Mesh, shader: Shader, limit: int) -> void:
	group.cast_shadow = SHADOW_CASTING_SETTING_OFF
	group.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = model
	batch.instance_count = limit
	group.multimesh = batch
	group.material_override = ShaderMaterial.new()
	group.material_override.shader = shader


func reset() -> void:
	_clock = 0.0
	material_override.set_shader_parameter("elapsed", 0.0)
	_stains.material_override.set_shader_parameter("elapsed", 0.0)
	_stains.multimesh.visible_instance_count = 0
	_next_stain = 0
	_walls.material_override.set_shader_parameter("elapsed", 0.0)
	_walls.multimesh.visible_instance_count = 0
	_next_wall = 0
	_dry_at = 0.0
	_cursor = 0
	_hero_slot = -1
	multimesh.visible_instance_count = 0
	hide()


func fit_floor(hall: Hall, stairs: Vector2, deck: Node3D) -> void:
	var surface := _stains.material_override as ShaderMaterial
	var bounds := Vector4.ZERO
	var step := Vector3.ZERO
	Crypt.Cloister.fit_crossing(surface, hall)
	if hall and not hall.crossing.is_empty():
		step = Vector3(Hall.RUN, Hall.RISE, 0)
	if hall and not hall.treads.is_empty():
		var base := hall.treads[0]
		var center := base.get_center()
		bounds = Vector4(center.x, center.z, base.size.x / 2, base.size.z / 2)
		step = Vector3(Hall.RUN, Hall.RISE, hall.treads.size())
	elif not hall and stairs.is_finite():
		bounds = Vector4(stairs.x, stairs.y, Crypt.STEP.x / 2, Crypt.STEP.z * Crypt.STEPS / 2)
		step = Vector3(Crypt.STEP.z, Crypt.STEP.y, Crypt.STEPS)
	surface.set_shader_parameter("stairs", bounds)
	surface.set_shader_parameter("step_shape", step)
	surface.set_shader_parameter("terrace", hall != null)
	var bridge := Vector4.ZERO
	if deck:
		bridge = Vector4(Hall.Bridge.WEST.y, Hall.Bridge.DECK.size.y / 2,
			Hall.Bridge.EAST.x, Hall.Bridge.RISE)
		deck.visibility_changed.connect(func():
			surface.set_shader_parameter("hide_deck", not deck.visible))
	surface.set_shader_parameter("bridge", bridge)
	surface.set_shader_parameter("hide_deck", deck != null and not deck.visible)


static func medium(kind: String) -> Medium:
	if kind.begins_with("skeleton"):
		return Medium.BONE
	if kind == "bell_golem":
		return Medium.METAL
	if kind == "root_elder":
		return Medium.WOOD
	return Medium.BLOOD


func emit_hit(kind: String, origin: Vector3, direction: Vector3, height: float, power: float,
		pool := false) -> void:
	var count := multimesh.visible_instance_count
	var index := count
	if count == LIMIT or (_cursor < count and _until[_cursor] <= _clock):
		# Bei Überlauf den jüngsten Spielertreffer schützen.
		if _cursor == _hero_slot:
			_cursor = (_cursor + 1) % LIMIT
		index = _cursor
		_cursor = (_cursor + 1) % LIMIT
	if kind == "hero":
		_hero_slot = index
	var frame := Transform3D(Basis(Vector3.UP, atan2(direction.x, direction.z)), origin)
	var substance := medium(kind)
	if substance == Medium.BLOOD and not blood:
		substance = Medium.DUST
	var wall := _contact(frame, height, power) if room and substance == Medium.BLOOD else 0.0
	multimesh.set_instance_transform(index, frame)
	multimesh.set_instance_custom_data(index, Color(_clock, height, power, substance + wall))
	_until[index] = _clock + (BLOOD_FLIGHT if substance == Medium.BLOOD else 1.1)
	if substance == Medium.BLOOD:
		_stain(frame, height, power, pool, wall)
	if index == count:
		multimesh.visible_instance_count = count + 1
	if count == 0:
		show()


func _stain(frame: Transform3D, height: float, power: float, pool: bool, wall: float) -> void:
	var batch := _stains.multimesh
	batch.set_instance_transform(_next_stain, frame)
	batch.set_instance_custom_data(_next_stain, Color(_clock, height, power, float(pool) + wall))
	if batch.visible_instance_count < STAIN_LIMIT:
		batch.visible_instance_count += 1
	_next_stain = (_next_stain + 1) % STAIN_LIMIT
	_dry_at = _clock + BLOOD_FLIGHT + DRY_SECONDS


func _contact(frame: Transform3D, height: float, power: float) -> float:
	if room.reach and frame.origin.y > 0.0:
		# Auf dem Steg liegen die Hindernisse des unteren Wegs unter der Flugbahn.
		return 0.0
	var blocks := room.walls + room.pillars
	if room.hall:
		blocks.append_array(room.hall.piers)
		blocks.append_array(room.hall.screens)
	if room.reach:
		blocks.append_array(room.reach.obstacles())
	var at := frame.origin
	var end := at + frame.basis.z * (1.55 * power)
	var surface := Rect2()
	for rect in blocks:
		var box := AABB(Vector3(rect.position.x, at.y - 1, rect.position.y),
			Vector3(rect.size.x, 2, rect.size.y))
		var point = box.intersects_segment(at, end)
		if point != null:
			surface = rect
			end = point
	if not surface.has_area() or at.is_equal_approx(end):
		return 0.0
	var across := is_equal_approx(end.x, surface.position.x) or is_equal_approx(end.x, surface.end.x)
	var normal := Vector3.RIGHT * signf(at.x - end.x) if across else Vector3.BACK * signf(at.z - end.z)
	var width := minf(1.35 * power, surface.size.y if across else surface.size.x)
	var center := end + normal * 0.026
	if across:
		center.z = clampf(end.z, surface.position.y + width / 2, surface.end.y - width / 2)
	else:
		center.x = clampf(end.x, surface.position.x + width / 2, surface.end.x - width / 2)
	var delay := at.distance_to(end) / (4.7 * power)
	var rise := maxf(0.28, height + 1.4 * power * delay - 4.905 * delay * delay)
	var half := minf(0.76 * power, rise * 0.72)
	center.y += rise - half * 0.37
	var basis := Basis(Vector3.UP.cross(normal) * width, Vector3.UP * 2 * half, normal)
	var batch := _walls.multimesh
	batch.set_instance_transform(_next_wall, Transform3D(basis, center))
	batch.set_instance_custom_data(_next_wall, Color(_clock + delay, _next_wall, frame.basis.z.dot(basis.x), 0))
	batch.visible_instance_count = mini(WALL_LIMIT, batch.visible_instance_count + 1)
	_next_wall = (_next_wall + 1) % WALL_LIMIT
	# Die Nachkommastellen speichern die Entfernung zur Ebene. X positiv, Z negativ.
	return (absf(at.x - end.x) if across else -absf(at.z - end.z)) / 16.0


func advance(delta: float, bright: bool) -> void:
	if not visible:
		return
	if bright != _bright:
		_bright = bright
		var gain := 1.0 if bright else 0.58
		material_override.set_shader_parameter("light_gain", gain)
		_stains.material_override.set_shader_parameter("light_gain", gain)
		_walls.material_override.set_shader_parameter("light_gain", gain)
	var count := multimesh.visible_instance_count
	var drying := _clock < _dry_at
	if count == 0 and not drying:
		return
	_clock += delta
	while count > 0 and _until[count - 1] <= _clock:
		count -= 1
	if count == 0 and _stains.multimesh.visible_instance_count == 0:
		reset()
		return
	if _hero_slot >= 0 and _until[_hero_slot] <= _clock:
		_hero_slot = -1
	if count < multimesh.visible_instance_count:
		multimesh.visible_instance_count = count
	if count > 0:
		material_override.set_shader_parameter("elapsed", _clock)
	if drying:
		_stains.material_override.set_shader_parameter("elapsed", _clock)
		_walls.material_override.set_shader_parameter("elapsed", _clock)


static func _fan() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var mesh_data := SurfaceTool.new()
	mesh_data.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := SurfaceTool.new()
	spots.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Die Nachbarn eines Fadens trennen sich erst im Flug. Kleine
	# Begleittropfen verlassen den Strahl früher und in größerem Winkel.
	var droplets := 0
	for i in 7:
		var ray := Vector3(rng.randf_range(-0.94, 0.94), rng.randf_range(-0.36, 0.96),
			-0.58 if i % 4 == 0 else 1.0) * rng.randf_range(2.6, 4.7)
		var radius := rng.randf_range(0.013, 0.029)
		for j in 8:
			var fine := j >= 6
			var speed := rng.randf() if fine else (j + rng.randf()) / 6.0
			var noise := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
			var flow := ray * (0.25 + 0.75 * speed) + noise * (0.72 if fine else 0.056)
			var width := radius * rng.randf_range(0.48, 1.12) * (0.43 if fine else 1.0)
			var shade := Color(rng.randf(), rng.randf(), float(fine))
			for data: SurfaceTool in [mesh_data, spots]:
				data.set_uv(Vector2(flow.x, flow.z))
				data.set_uv2(Vector2(flow.y, width))
				data.set_color(shade)
			_spot(spots, droplets * 4)
			_bead(mesh_data, droplets * (SIDES * 2 + 2))
			droplets += 1
	# Breite null kennzeichnet die größere Lache unter einem gefallenen Gegner.
	spots.set_uv2(Vector2.ZERO)
	_spot(spots, droplets * 4)
	var result := mesh_data.commit()
	result.custom_aabb = AABB(Vector3(-7, -1, -7), Vector3(14, 8, 14))
	_spots = spots.commit()
	_spots.custom_aabb = AABB(Vector3(-7, -4, -7), Vector3(14, 8, 14))
	return result


static func _spot(data: SurfaceTool, first: int) -> void:
	data.set_normal(Vector3.UP)
	data.add_vertex(Vector3(-1, 0, -1))
	data.add_vertex(Vector3(1, 0, -1))
	data.add_vertex(Vector3(1, 0, 1))
	data.add_vertex(Vector3(-1, 0, 1))
	for i in [0, 1, 2, 0, 2, 3]:
		data.add_index(first + i)


static func _bead(data: SurfaceTool, first: int) -> void:
	# Zwei Ringe zwischen den Polen, die Längsachse zeigt in Flugrichtung.
	for pole: int in [-1, 1]:
		var axis := Vector3.BACK * pole
		data.set_normal(axis)
		data.add_vertex(axis)
		for i in SIDES:
			var p := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / SIDES) + axis * 0.46
			data.set_normal(p.normalized())
			data.add_vertex(p)
	var end := first + SIDES + 1
	for i in SIDES:
		var a := i + 1
		var b := (i + 1) % SIDES + 1
		for index in [first, first + a, first + b, end, end + b, end + a,
				first + a, end + a, end + b, first + a, end + b, first + b]:
			data.add_index(index)
