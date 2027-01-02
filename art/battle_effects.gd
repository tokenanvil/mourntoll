extends MeshInstance3D

# Gemeinsame Geometrie für Spuren, Zauber und Nebelfahnen.
const Models = preload("res://art/models.gd")
const PARTICLES = preload("res://art/particles.glb")
const SIDE := Vector3(0.7071, 0, -0.7071)
const HIGH := Vector3(-0.354, 0.866, -0.354)
const BLOOD := Color("a31423")
const OCHRE := Color("e6ad64")
const LIMIT := 64
const Magic = preload("res://game/magic.gd")
const SpellEffects = preload("res://art/spell_effects.gd")
const Room = preload("res://game/room.gd")
const Move = preload("res://game/loot.gd").Move
const Sigils = preload("res://art/sigils.gd")
const Bell = preload("res://art/bell.gd")
const Ashlar = preload("res://art/ashlar.gd")
const Wrath = preload("res://game/wrath.gd")
static var _forms := {}
var active: Array[Dictionary] = []
var bright := true
var marks: Array[Dictionary] = []
var _marks_dirty := false
var _view := SIDE.cross(HIGH)
var _batch := ImmediateMesh.new()
var bell := Bell.new(Ashlar.grain())
var _hatches := preload("res://art/hatches.gd").new()
var _impacts := preload("res://art/hit_particles.gd").new()
var _wave: Wrath
var _origin := Vector3.ZERO
var _fire := SpellEffects.new()
var _magical := false
var _gate_time := 0.0


class Form:
	var light := PackedVector3Array()
	var shade := PackedVector3Array()

	func _init(mesh: Mesh) -> void:
		# Dye kennzeichnet die beiden Helligkeitsstufen der Blender-Facetten.
		var arrays := mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in indices:
			if colors[i].r > 0.5:
				light.append(points[i])
			else:
				shade.append(points[i])


func _init() -> void:
	mesh = _batch
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tint.vertex_color_use_as_albedo = true
	tint.render_priority = 1
	material_override = tint
	bell.hide()
	bell.bronze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bell.cast_shadow = SHADOW_CASTING_SETTING_OFF
	bell.clapper.cast_shadow = SHADOW_CASTING_SETTING_OFF
	add_child(bell)
	add_child(_hatches)
	add_child(_impacts)
	add_child(_fire)


func reset() -> void:
	_hatches.reset()
	_impacts.reset()
	_fire.prepare()
	_magical = false
	_gate_time = 0.0
	_wave = null
	bell.hide()
	active.clear()
	marks.clear()
	_marks_dirty = false
	_batch.clear_surfaces()


func add(kind: String, origin: Vector3, direction: Vector3, duration: float) -> Dictionary:
	if active.size() >= LIMIT:
		active.pop_front()
	var event := {"kind": kind, "origin": origin, "dir": direction, "duration": duration, "age": 0.0}
	active.append(event)
	return event


func toll(at: Vector3, wave: Wrath) -> void:
	_wave = wave
	_origin = at
	bell.position = at + Vector3.UP * 5.68
	bell.show()


func silence() -> void:
	_wave = null
	bell.hide()


func cast(id: String, origin: Vector3, target: Vector3, points: Array[Vector3], reach: float) -> void:
	var spell := add(id, origin, origin.direction_to(target).slide(Vector3.UP).normalized(), 0.62)
	spell.points = points
	spell.reach = reach
	spell.target = target


func fit_floor(room: Room, stairs: Vector2, deck: Node3D) -> void:
	_impacts.room = room
	_impacts.fit_floor(room.hall, stairs, deck)


func impact(kind: String, origin: Vector3, direction: Vector3, killed: bool,
		height := 1.1, power := 1.0) -> void:
	_impacts.emit_hit(kind, origin, direction, height, power, killed)
	if not killed:
		return
	if kind in ["stag", "owl", "moth"]:
		var particles := "scales" if kind == "moth" else ("feathers" if kind == "owl" else "leaves")
		add(particles, origin, direction, 1.53)
		add("soul", origin, Vector3.ZERO, 1.87)
	if kind in ["vampire", "troll", "gnome"]:
		add(kind, origin, direction, 1.15)
	if kind == "troll":
		mark(origin, Color("51473c"))


func mark(origin: Vector3, color: Color) -> void:
	if marks.size() >= LIMIT:
		marks.pop_front()
	marks.append({"origin": origin + Vector3.UP * 0.028, "color": color})
	_marks_dirty = true


func breach(origin: Vector3, depth: int) -> void:
	_hatches.breach(origin, depth)
	add("embers" if depth == 2 else "grit", origin, Vector3.ZERO, 0.58)


func advance(delta: float, magic: Magic = null, room: Room = null,
		world := Callable(), gate := Vector3.INF) -> void:
	_hatches.advance(delta)
	_impacts.advance(delta, bright)
	material_override.albedo_color = Color.WHITE if bright else Color(0.65, 0.65, 0.65, 0.68)
	var casting := gate.is_finite() or (magic != null and not magic.active.is_empty())
	if active.is_empty() and not _marks_dirty and not _wave and not _magical and not casting:
		return
	_marks_dirty = false
	if casting or _magical:
		_fire.prepare(magic, room, world, gate, bright)
	_magical = casting
	_batch.clear_surfaces()
	if _wave and _wave.elapsed >= Wrath.DURATION:
		bell.hide()
		_wave = null
	for i in range(active.size() - 1, -1, -1):
		active[i].age += delta
		if active[i].age >= active[i].duration:
			active.remove_at(i)
	if active.is_empty() and marks.is_empty() and not _wave and not casting:
		return
	_batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if _wave:
		_resonate(_wave.elapsed / Wrath.DURATION)
	for stain in marks:
		for i in 6:
			var offset := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i) * (0.12 * i)
			_soft(stain.origin + offset, Vector3.RIGHT, Vector3.BACK, 0.56 / (1 + i), stain.color)
	if gate.is_finite():
		_gate_time += delta
		SpellEffects.gate(self, gate, _gate_time)
	if magic:
		for spell in magic.active:
			_fire.draw(self, spell, room, world)
	for event in active:
		_draw_event(event, event.age / event.duration)
	_batch.surface_end()


func _resonate(t: float) -> void:
	var fade := 1.0 - smoothstep(0.58, 1.0, t)
	bell.scale = Vector3.ONE * (1.3 + 0.62 * smoothstep(0.0, 0.2, t))
	bell.rotation.z = sin(t * TAU * 1.6) * 0.44 * fade
	bell.clapper.rotation.z = -bell.rotation.z * 1.7
	bell.bronze.albedo_color = Color(1, 0.87, 0.6, 0.61 * fade)
	bell.bronze.emission_energy_multiplier = (1.85 if bright else 0.42) * fade
	var origin := _origin + Vector3.UP * 0.15
	for i in 3:
		var radius := maxf(0.01, t * _wave.radius - i * 0.29)
		ring(origin, radius, 0.072 - i * 0.024, Color(OCHRE, fade * (1.0 - i * 0.25)))
	for i in 52:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 52)
		var foot := origin + ray * _wave.radius * t
		var height := 0.2 + 0.62 * sin(7 * i + t * 11) ** 2
		_soft(foot, SIDE, HIGH, 0.44, Color(OCHRE, 0.51 * fade))
		stroke(foot, foot + Vector3.UP * height, 0.016, Color(Sigils.GOLD, fade))


func stamp(part: StringName, at: Vector3, basis: Basis, tint: Color, dark: Color) -> void:
	# Beide Gruppen direkt im selben ImmediateMesh zeichnen, auch bei vielen gleichzeitigen Treffern.
	if not _forms.has(part):
		_forms[part] = Form.new(Models.mesh(PARTICLES, part))
	var form: Form = _forms[part]
	var frame := Transform3D(basis, at)
	_batch.surface_set_color(tint)
	for point in frame * form.light:
		_batch.surface_add_vertex(point)
	_batch.surface_set_color(dark)
	for point in frame * form.shade:
		_batch.surface_add_vertex(point)


func spike(part: StringName, base: Vector3, tip: Vector3, side: Vector3, tint: Color, dark: Color) -> void:
	# Eis und Dornen sind in Blender 1 m hoch und haben 16 cm Radius.
	var edge := side / 0.16
	var depth := edge.cross(tip - base).normalized() * edge.length()
	stamp(part, base, Basis(edge, tip - base, depth), tint, dark)


func finish_strike(at: Vector3, target: Vector3, move: Move, reach: float, heavy: bool) -> void:
	var axis := (target - at).slide(Vector3.UP).normalized()
	var event := add("finisher", at, axis * reach, 0.32)
	event.move = move
	event.target = target
	event.heavy = heavy


func detonate(at: Vector3, radius: float, stone := false) -> void:
	var event := add("eruption" if stone else "blast", at, Vector3.ZERO, 1.3)
	event.radius = radius


func _detonation(event: Dictionary, t: float) -> void:
	var stone: bool = event.kind == "eruption"
	var size: float = event.radius
	var origin: Vector3 = event.origin + Vector3.UP * 0.08
	var front := minf(1.0, event.age / 0.3)
	var glow := Color("f5d894") if stone else Color(1.65, 0.38, 0.045)
	if front < 1:
		var crest := 1.0 - smoothstep(0.6, 1.0, front)
		var core := origin + Vector3.UP * size * 0.21
		ring(origin, size * sqrt(front), 0.12 * crest, Color(glow, 0.85 * crest))
		_soft(origin, Vector3.RIGHT, Vector3.BACK, size * 1.2, Color(glow, crest * 0.65))
		_soft(core, SIDE, HIGH * 1.27, size * (0.32 + front * 0.48), Color(glow, crest))
		_soft(core, SIDE, HIGH, size * 0.39, Color(1.85, 1.45, 0.7, 1.0 - front))
	for i in (38 if stone else 22):
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var span := 0.57 + 0.38 * sin(i * 5.7)
		var u := minf(1.0, t / (0.49 + 0.43 * span))
		var at := origin + ray * size * (0.35 + span) * u
		at.y += 4.0 * u * (1.0 - u) * size * (0.47 + 0.48 * span)
		var alpha := 1.0 - smoothstep(0.6, 1.0, t)
		if i % 3 == 0:
			var smoke := origin + ray * size * (0.16 + span * t) + Vector3.UP * size * t * 0.7
			var dust := Color("ba9c74") if stone else Color("443935")
			_soft(smoke, SIDE, HIGH, size * (0.16 + t * 0.39), Color(dust, 0.62 * sin(t * PI)))
		if stone or i % 3 == 0:
			var width := (0.06 + span * 0.09) * (1.7 if stone else 1.0)
			var edge := SIDE.rotated(_view, i + 13.0 * u) * width
			var rock := Color(Color("907b63") if stone else Color("59382b"), alpha)
			stamp(&"Chip", at, Basis(edge, edge.cross(_view) * 1.36, _view * width), rock, rock.darkened(0.53))
		else:
			_soft(at, SIDE, HIGH, 0.16, Color(glow, alpha))
			stroke(at, at - (ray + Vector3.UP * (1.0 - 2.0 * u)) * 0.16, 0.022, Color(OCHRE, alpha))


func _burn(origin: Vector3, height: float, t: float) -> void:
	for i in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var foot := origin + ray * (0.16 + t * 0.42)
		var tip := foot + Vector3.UP * (0.44 + height * (1.0 + 0.38 * sin(i + t * 28))) * (1.0 - t)
		var fade := 1.0 - smoothstep(0.13, 0.63, t)
		_soft(foot.lerp(tip, 0.52), SIDE, HIGH * 2.4, 0.38, Color(1.62, 0.26, 0.024, fade))
		stroke(foot, tip, 0.054, Color(OCHRE, fade))
		var ash := foot + Vector3.UP * (0.05 + (height + sin(i) * 0.35) * (1.0 - t * t))
		var edge := SIDE.rotated(_view, i + 6 * t) * 0.085
		var tint := Color(Color("281f1b"), sin(PI * t))
		stamp(&"Chip", ash, Basis(edge, edge.cross(_view), _view * 0.08), tint, tint.darkened(0.6))


func _finish_trail(event: Dictionary, t: float) -> void:
	var pos: Vector3 = event.origin + Vector3.UP * 0.15
	var ray: Vector3 = event.dir
	var axis := ray.normalized()
	var tint := Color(OCHRE, 0.88 * (1.0 - t))
	ring(pos + Vector3.UP * 0.78, ray.length() * 0.92, 0.09 * (1.0 - t), tint, axis, PI * 0.88)
	match event.move:
		Move.SPIN:
			if event.heavy:
				ring(pos, ray.length() * sqrt(t), 0.085, tint)
			else:
				ring(pos + Vector3.UP * 0.7, ray.length(), 0.055, tint, axis.rotated(Vector3.UP, t * TAU), TAU * (1.0 - t))
		Move.LEAP:
			for i in 12:
				stroke(pos, pos + ray.rotated(Vector3.UP, i * PI / 6) * sqrt(t), 0.035, tint)
		Move.SWEEP:
			for h in [0.45, 0.66]:
				ring(pos + Vector3.UP * h, ray.length(), 0.045, tint, axis, PI * 1.5)
		Move.THRUST:
			stroke(pos + Vector3.UP, pos + Vector3.UP + ray, 0.08 * (1.0 - t), tint)
		Move.LUNGE:
			for i in 6:
				var age := (t - i * 0.12) / 0.4
				if age < 0.0 or age > 1.0:
					continue
				var tip: Vector3 = event.target + Vector3.UP * (0.68 + i * 0.11)
				stroke(tip - axis * (0.85 - age * 0.6), tip, 0.03, Color(Color.WHITE, 1.0 - age))


func _draw_event(event: Dictionary, t: float) -> void:
	if event.kind == "finisher":
		_finish_trail(event, t)
		return
	if event.has("points"):
		Sigils.draw(self, event, t)
		return
	var origin: Vector3 = event.origin
	var direction: Vector3 = event.dir
	if event.kind in ["blast", "eruption"]:
		_detonation(event, t)
		return
	if event.kind == "burn":
		_burn(origin, direction.y, t)
		return
	if event.kind in ["ice", "thorn"]:
		_spike(origin, direction, t, event.kind == "ice")
		return
	if event.kind in ["chips", "embers"]:
		var fire: bool = event.kind == "embers"
		for i in 12:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
			var point := origin + (direction + ray * 0.66) * t
			point.y += t * (1.3 + sin(i) - (1.1 if fire else 2.9) * t)
			if fire:
				_soft(point, SIDE, HIGH, 0.14, Color(1.7, 0.36, 0.04, 1.0 - t))
				stroke(point, point - HIGH * 0.13, 0.017, Color(OCHRE, 1.0 - t))
			else:
				var edge := SIDE.rotated(_view, i + 9 * t) * 0.082
				var color := Color(0.69, 0.6, 0.49, 1.0 - t)
				stamp(&"Chip", point, Basis(edge, edge.cross(_view) * 1.65, _view * 0.074), color, color.darkened(0.4))
		return
	if event.kind == "pollen":
		_bloom(origin, t)
		return
	if event.kind in ["feathers", "leaves", "scales"]:
		_scatter(origin, event.kind, t)
		return
	if event.kind == "soul":
		var point := origin + Vector3.UP * (0.32 + t * 3.8) + SIDE * sin(t * 9 + origin.x) * 0.24
		_soft(point, SIDE, HIGH * 1.6, 0.3, Color(Sigils.MINT, 0.76 * (1 - t)))
		stroke(point, point - HIGH * 0.47, 0.035 * (1 - t), Color(Sigils.GOLD, 1 - t))
		return
	if event.kind == "arc":
		var prev := origin
		for i in range(1, 13):
			var u := i / 12.0
			var point := origin + direction * u
			point += HIGH * sin(PI * u) * sin(17.0 * i + t * 7) * 0.28
			stroke(prev, point, 0.079, Color(0.46, 0.28, 1.54, 0.45 * (1 - t)))
			stroke(prev, point, 0.024, Color(Color.WHITE, 1.0 - t))
			prev = point
		return
	if event.kind in ["dust", "grit"]:
		var small: bool = event.kind == "grit"
		var dust := Color("563f32").srgb_to_linear() if small else Color("d4b28d")
		for i in (7 if small else 16):
			var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			var puff := origin + ray * (0.32 + t * (1.0 + 0.45 * sin(i)))
			puff.y += 0.06 + t * 0.38
			_soft(puff, SIDE, HIGH * 0.64, 0.22 + t * 0.59, Color(dust, 0.6 * (1 - t)))
		return
	if event.kind == "vampire":
		_bats(origin, t)
		return
	if event.kind == "gnome":
		var point := origin + (Vector3.RIGHT * 0.9 + direction * 0.85) * t
		point.y += maxf(0.065, 1.1 + 1.4 * t - 4.0 * t * t)
		var edge := SIDE.rotated(_view, 8.0 * t)
		stamp(&"Dirk", point, Basis(edge, -edge.cross(_view), _view), Color("ded2b5"), OCHRE)
		return
	if event.kind == "troll":
		var stone := Color("9b8973")
		for i in 19:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			var spread := 0.9 + 0.4 * sin(7.0 * i)
			var point := origin + (ray * spread + direction * 0.85) * t
			point.y += maxf(0.065, 1.1 + (0.5 + spread) * t - 4.0 * t * t)
			var edge := SIDE.rotated(_view, i + 8.0 * t) * 0.19 * (1.0 - t)
			var basis := Basis(edge, edge.cross(_view) * 1.8, _view * edge.length())
			stamp(&"Chip", point, basis, stone, stone.darkened(0.45))


func _spike(base: Vector3, ray: Vector3, t: float, ice: bool) -> void:
	var rise := sin(PI * pow(t, 0.64))
	var alpha := 1.0 - smoothstep(0.39, 0.97, t)
	var angle := base.x * 17.0 + base.z * 11.0
	var h := (0.72 + (0.65 if ice else 0.49) * sin(angle) ** 2) * rise
	var reach := ray * (0.25 if ice else 0.45) * rise
	var tip := base + Vector3.UP * h + reach
	var size := (0.172 if ice else 0.125) * rise
	var pale := Color("82dcff" if ice else "b4d977").srgb_to_linear()
	var dark := Color("284eac" if ice else "214e39").srgb_to_linear()
	_soft(base + Vector3.UP * 0.035, Vector3.RIGHT, Vector3.BACK, size * 3.8, Color(pale, alpha * 0.56))
	var edge := Vector3.RIGHT.rotated(Vector3.UP, angle) * size
	spike(&"Ice" if ice else &"Thorn", base, tip, edge, Color(pale, alpha), Color(dark, 0.91 * alpha))


func _bloom(origin: Vector3, t: float) -> void:
	var angle := origin.x * 2.45 + origin.z
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, angle + i * 2.4 + t)
		var point := origin + ray * (0.12 + 0.66 * t)
		point.y += 0.12 + t * (1.84 + 0.88 * sin(i + angle) - 0.67 * t)
		var axis := SIDE.rotated(_view, i + t * 9.0) * 0.082
		var petal := axis.cross(_view) * 0.62
		_soft(point, SIDE, HIGH, 0.24, Color(1.82, 0.36, 0.13, (1.0 - t) * 0.65))
		stamp(&"Petal", point, Basis(petal, axis, _view * 0.04),
			Color(1.78, 0.79, 0.21, 1.0 - t), Color(1.34, 0.35, 0.32, 1.0 - t))


func _scatter(origin: Vector3, kind: String, t: float) -> void:
	var frost := kind == "feathers"
	var part := &"Feather" if frost else (&"Scale" if kind == "scales" else &"Leaf")
	var tint := Color("acd9ff") if frost else Color("8dba51")
	for i in 28:
		if kind == "scales":
			tint = Color("ed6389") if i % 2 else OCHRE
		var angle := 2.4 * i + t * (1.2 + sin(i))
		var ray := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var point := origin + ray * (0.25 + 2.1 * t + 0.61 * t * cos(i))
		point.y += maxf(0.06, 1.25 + (2.9 + sin(i * 3.74)) * t - 5.3 * t * t)
		var axis := SIDE.rotated(_view, i + 6 * t)
		var edge := axis.cross(_view) * (1.0 + 0.86 * cos(12 * t + i))
		var color := Color(tint, 1.0 - smoothstep(0.61, 1.0, t))
		stamp(part, point, Basis(edge, axis, _view), color, color.darkened(0.45))


func _bats(origin: Vector3, t: float) -> void:
	for i in 8:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var point := origin + ray * (t * 2.2) + Vector3.UP * (0.85 + t * (1.2 + i * 0.28))
		_soft(point, SIDE, HIGH, 0.65 + t, Color(BLOOD if _impacts.blood else OCHRE, 0.43 * (1.0 - t)))
		var ink := Color(0.071, 0.016, 0.049, 1.0 - t * t)
		var shade := ink.darkened(0.52)
		var flap := 0.96 * sin(t * 38 + i)
		stamp(&"Bat", point, Basis(SIDE, HIGH, _view), ink, shade)
		for side: int in [-1, 1]:
			var axis := SIDE * side * cos(flap) + (HIGH * 0.76 + _view * 0.65) * sin(flap)
			stamp(&"Wing", point, Basis(axis, HIGH, axis.cross(HIGH)), ink, shade)


func _soft(at: Vector3, x: Vector3, y: Vector3, radius: float, color: Color) -> void:
	var prev := at + x * radius
	for i in range(1, 11):
		var a := i * TAU / 10
		var next := at + (x * cos(a) + y * sin(a)) * radius
		_batch.surface_set_color(color)
		_batch.surface_add_vertex(at)
		_batch.surface_set_color(Color(color, 0))
		_batch.surface_add_vertex(prev)
		_batch.surface_add_vertex(next)
		prev = next


func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_batch.surface_set_color(color)
	_batch.surface_add_vertex(a)
	_batch.surface_add_vertex(b)
	_batch.surface_add_vertex(c)


func stroke(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var edge := (b - a).cross(_view).normalized() * width
	_tri(a - edge, a + edge, b - edge, color)
	_tri(a + edge, b + edge, b - edge, color)


func ring(at: Vector3, radius: float, width: float, color: Color,
		axis := Vector3.RIGHT, arc := TAU) -> void:
	var prev := axis.rotated(Vector3.UP, -arc * 0.5)
	var inner := maxf(0.0, radius - width)
	var outer := radius + width
	for i in range(1, 73):
		var next := axis.rotated(Vector3.UP, arc * (i / 72.0 - 0.5))
		_tri(at + prev * inner, at + prev * outer, at + next * inner, color)
		_tri(at + prev * outer, at + next * outer, at + next * inner, color)
		prev = next
