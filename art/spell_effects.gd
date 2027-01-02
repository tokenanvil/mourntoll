extends MultiMeshInstance3D

# Ein gemeinsamer Zeichenaufruf für Ring, Wand und Explosion.
const FLAME = preload("res://art/flame.gdshader")
const Ashlar = preload("res://art/ashlar.gd")

const Magic = preload("res://game/magic.gd")
const Room = preload("res://game/room.gd")
const SIDE := Vector3(0.7071, 0, -0.7071)
const HIGH := Vector3(-0.354, 0.866, -0.354)
const HOT := Color(2.4, 0.27, 0.026)
const CORE := Color(2.7, 1.65, 0.39)
const ICE := Color(0.37, 1.47, 2.35)
const WHITE := Color(1.48, 2.2, 2.6)
const MINT := Color(0.21, 1.94, 1.11)
const ECHO := Color("58f5ff")
const LIGHT_COLORS := {
	"fireball": Color("ff893a"), "wall": Color("ff762e"), "ring": Color("ff913d"),
	"frost": Color("8edbff"), "anchor": Color("76cdff"), "heal": Color("65ffbc"),
	"lure": Color("6cf4f2"),
}

var _lights: Array[SpotLight3D] = []
var _used := 0
var _count := 0


func _init() -> void:
	var fire := ShaderMaterial.new()
	fire.shader = FLAME
	fire.set_shader_parameter("grain", Ashlar.grain())
	fire.set_shader_parameter("spell_fire", true)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.86, 2.45)
	quad.material = fire
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = 48 + 24 + 85 + 19
	multimesh.visible_instance_count = 0
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	# Die Flammen teilen sich das Licht. Keine neue Lichtquelle pro Funken.
	for i in 3:
		var lamp := SpotLight3D.new()
		lamp.rotation.x = -PI / 2
		lamp.spot_range = 6.8
		lamp.spot_angle = 61.0
		lamp.light_specular = 0.6
		lamp.hide()
		add_child(lamp)
		_lights.append(lamp)


func prepare(magic: Magic = null, room: Room = null, world := Callable(),
		gate := Vector3.INF, bright := true) -> void:
	_count = 0
	multimesh.visible_instance_count = 0
	_used = 0
	var strength := 1.0 if bright else 0.24
	# Zuerst jeder laufende Zauber, der jüngste zuerst. Freie Kegel
	# beleuchten danach die beiden Flanken eines Flächenzaubers.
	if magic:
		for i in mini(_lights.size(), magic.active.size()):
			var spell := magic.active[-1 - i]
			_shine(world.call(spell.center), LIGHT_COLORS[spell.id], _power(spell) * strength)
	if gate.is_finite():
		_shine(gate, Color("9684ff"), 8.0 * strength)
	if magic:
		for i in mini(_lights.size(), magic.active.size()):
			if _used == _lights.size():
				break
			_spread(magic.active[-1 - i], room, world, strength)
	for i in range(_used, _lights.size()):
		_lights[i].hide()


static func _power(spell: Magic.Effect) -> float:
	var fade := smoothstep(0.0, 0.32, spell.duration - spell.age)
	if spell.id == "fireball" and spell.ticks:
		return 18.0 * fade
	return (9.0 if spell.id in ["wall", "ring", "frost"] else 5.2) * fade


func _spread(spell: Magic.Effect, room: Room, world: Callable, strength: float) -> void:
	var energy := _power(spell) * strength * 0.7
	if spell.id == "wall":
		for side: int in [-1, 1]:
			var flank := spell.center + spell.axis.orthogonal() * (Magic.WALL_HALF_WIDTH * 0.72 * side)
			if Magic.wall_contains(spell, flank, room):
				_shine(world.call(flank), LIGHT_COLORS.wall, energy)
	elif spell.id == "frost":
		# Gegenüberliegende Äste folgen genau der gezeichneten Eisfront.
		var head := spell.age * Magic.STEPS / Magic.FROST_TIME
		for i in range(0, spell.paths.size(), Magic.RAYS >> 1):
			var path := spell.paths[i]
			var tip := minf(path.size() - 1, head)
			if tip < 2:
				continue
			var point := path[floori(tip)].lerp(path[ceili(tip)], fposmod(tip, 1.0))
			_shine(world.call(point), LIGHT_COLORS.frost, energy * smoothstep(2.0, 7.0, tip))


func _shine(point: Vector3, tint: Color, energy: float) -> void:
	if _used >= _lights.size():
		return
	var light := _lights[_used]
	_used += 1
	light.position = point + Vector3.UP * 2.85
	light.light_color = tint
	light.light_energy = energy
	light.visible = energy > 0.0


func draw(fx, spell: Magic.Effect, room: Room, world: Callable) -> void:
	var at: Vector3 = world.call(spell.center) + Vector3.UP * 0.09
	var fade := smoothstep(0.0, 0.32, spell.duration - spell.age)
	match spell.id:
		"fireball":
			_ball(fx, spell, at, fade)
		"ring":
			for i in 48:
				var ray := Vector2.from_angle(i * TAU / 48)
				var point := spell.center + ray * Magic.RADIUS
				if room.clear(spell.center, point):
					_flame(fx, world.call(point), i, spell.age, fade)
					if i % 2 == 0:
						_flame(fx, world.call(spell.center.lerp(point, 0.66)), i, spell.age, fade * 0.64)
		"wall":
			for row in 5:
				for col in 17:
					var point := spell.center + spell.axis * Magic.WALL_HALF_DEPTH * (row - 2) / 2.0
					point += spell.axis.orthogonal() * Magic.WALL_HALF_WIDTH * (col - 8) / 8.0
					if Magic.wall_contains(spell, point, room):
						_flame(fx, world.call(point), row * 17 + col, spell.age, fade)
		"frost":
			_frost(fx, spell, at, world, fade)
		"lure":
			_lure(fx, spell, at, world, fade)
		"anchor":
			_anchor(fx, spell, at)
		"heal":
			_heal(fx, at, spell.age / spell.duration, fade)
	multimesh.visible_instance_count = _count


func _flame(fx, base: Vector3, index: int, age: float, fade: float) -> void:
	var scale_y := 0.9 + 0.28 * sin(index * 9.5 + age * 3.2)
	var basis := Basis.looking_at(Vector3(-12, -9.8, -12)).scaled_local(Vector3(1, scale_y, 1))
	var intensity := fade * (0.65 if fx.bright else 0.29)
	var point := base + Vector3.UP * 0.38 * scale_y
	multimesh.set_instance_transform(_count, Transform3D(basis, point))
	multimesh.set_instance_custom_data(_count, Color(age, intensity, 0, 0))
	_count += 1
	fx._soft(base + Vector3.UP * 0.07, Vector3.RIGHT, Vector3.BACK, 0.69, Color(HOT, 0.58 * fade))


func _ball(fx, spell: Magic.Effect, at: Vector3, fade: float) -> void:
	if spell.ticks:
		var t := 1.0 - fade
		if spell.steam:
			var radius := lerpf(Magic.BLAST, Magic.FrostMarks.RADIUS, sqrt(t))
			fx.ring(at, radius, 0.07 * fade, Color(ICE, fade))
			fx.ring(at, radius + 0.12, 0.026 * fade, Color(WHITE, fade))
		for i in 19:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 19)
			_flame(fx, at + ray * Magic.BLAST * t, i, spell.age, fade)
		return
	var axis := Vector3(spell.axis.x, 0, spell.axis.y)
	var head := at + Vector3.UP * 0.96
	var length := minf(2.1, spell.age * Magic.BALL_SPEED)
	fx._soft(at, Vector3.RIGHT, Vector3.BACK, 1.4, Color(HOT, 0.6))
	for i in range(12, -1, -1):
		var t := i / 12.0
		var point := head - axis * length * t + HIGH * 0.13 * sin(t * 7 - spell.age * 25)
		fx._soft(point, SIDE, HIGH, 0.62 - 0.28 * t, Color(HOT, 1.0 - t))
		fx._soft(point, SIDE, HIGH, 0.32 - 0.23 * t, Color(CORE, 1.0 - t))
	fx._soft(head, SIDE, HIGH, 0.31, WHITE)


static func _anchor(fx, spell: Magic.Effect, at: Vector3) -> void:
	# Die offene Schneeflocke lässt gegnerische Warnflächen am Boden sichtbar.
	for i in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6)
		fx.stroke(at + ray * 0.10, at + ray * 0.56, 0.022, ICE)
		for side: int in [-1, 1]:
			var fork := ray.rotated(Vector3.UP, side * PI / 4) * 0.18
			fx.stroke(at + ray * 0.33, at + ray * 0.33 + fork, 0.017, WHITE)
	# Auch hinter einem ausholenden Hammer bleibt die Eisspitze erkennbar.
	var tip := at + Vector3.UP * (1.18 + 0.06 * sin(spell.age * 5.0))
	fx.spike(&"Ice", tip - HIGH * 0.28, tip + HIGH * 0.17, SIDE * 0.13, WHITE, ICE)
	var arc := TAU * (1.0 - spell.age / spell.duration)
	fx.ring(at, 0.69, 0.035, ICE, Vector3.FORWARD.rotated(Vector3.UP, arc * 0.5), arc)


static func _frost(fx, spell: Magic.Effect, at: Vector3, world: Callable, fade: float) -> void:
	var head := minf(Magic.STEPS, spell.age * Magic.STEPS / Magic.FROST_TIME)
	fx.ring(at, 0.7, 0.025, Color(ICE, fade))
	for path in spell.paths:
		var prev := at
		for i in range(1, mini(path.size(), ceili(head) + 1)):
			var point := path[i - 1].lerp(path[i], minf(1, head - i + 1))
			var tip: Vector3 = world.call(point) + Vector3.UP * 0.09
			var power := fade * maxf(0.32, 1.0 - (head - i) / 12.0)
			fx.stroke(prev, tip, 0.064, Color(ICE, power * 0.65))
			fx.stroke(prev, tip, 0.019, Color(WHITE, fade))
			fx._soft(tip, SIDE, HIGH, 0.31, Color(ICE, power * 0.64))
			if i % 3 == 0:
				var peak := tip + (tip - prev) * 0.48 + Vector3.UP * (0.17 + 0.34 * power)
				fx.spike(&"Ice", tip, peak, SIDE * 0.095, Color(WHITE, power), Color(ICE, power * 0.62))
			prev = tip


static func _lure(fx, spell: Magic.Effect, at: Vector3, world: Callable, fade: float) -> void:
	for i in 3:
		var t := fposmod(spell.age * 1.3 + i / 3.0, 1.0)
		fx.ring(at, 0.52 + t * 1.32, 0.04, Color(ECHO, (1.0 - t) * fade))
	# Ein stehengebliebenes Paar und versetzte Schritte zum Echo.
	for side in [-1, 1]:
		_footprint(fx, at + Vector3.RIGHT * 0.21 * side, Vector3.FORWARD, 1.25, fade)
	for foe in spell.followers:
		if foe.fighter.hp <= 0:
			continue
		var axis := foe.pos.direction_to(spell.center)
		var distance := foe.pos.distance_to(spell.center)
		var forward := Vector3(axis.x, 0, axis.y)
		for i in floori(distance / 0.66):
			var along := 0.81 + i * 0.66
			if along + 0.28 >= distance:
				break
			var point := spell.center - axis * along + axis.orthogonal() * (0.18 if i % 2 else -0.18)
			var step: Vector3 = world.call(point) + Vector3.UP * 0.1
			var pulse := 0.72 + 0.28 * cos(spell.age * 9.0 + i * 1.6)
			_footprint(fx, step, forward, 1.0, fade * pulse)


static func _footprint(fx, heel: Vector3, forward: Vector3, size: float, fade: float) -> void:
	var axis := forward * size
	var side := forward.cross(SIDE.cross(HIGH)).normalized() * size
	var tint := Color(ECHO, fade)
	# Die dunkle Sohle hält den Abdruck auf der hellen Schraffur der Gussrinne lesbar.
	fx._soft(heel, side, axis * 1.65, 0.28, Color(0.01, 0.07, 0.13, fade))
	fx.stroke(heel - axis * 0.19, heel - axis * 0.06, 0.064 * size, tint)
	var toe := heel + axis * 0.17
	fx.stroke(heel + axis * 0.02, toe, 0.086 * size, tint)
	fx._tri(toe - side * 0.086, toe + side * 0.086, toe + axis * 0.11, tint)


static func _heal(fx, at: Vector3, t: float, fade: float) -> void:
	fx.ring(at, 1.16 - 0.53 * t, 0.04, Color(MINT, fade))
	for i in 12:
		var angle := TAU * (i / 12.0 + t * 0.36)
		var point := at + Vector3.RIGHT.rotated(Vector3.UP, angle) * 0.78
		point.y += fposmod(t + i * 0.23, 1.0) * 2.12
		fx._soft(point, SIDE, HIGH, 0.28, Color(MINT, fade * 0.6))
		for axis in [SIDE, HIGH]:
			fx.stroke(point - axis * 0.09, point + axis * 0.09, 0.026, Color(MINT, fade))


static func gate(fx, base: Vector3, time: float) -> void:
	var center := base + Vector3.UP * 1.37
	var violet := Color(0.79, 0.29, 1.83)
	fx._soft(base + Vector3.UP * 0.09, Vector3.RIGHT, Vector3.BACK, 2.0, Color(violet, 0.52))
	fx._soft(center, SIDE * 0.68, Vector3.UP, 1.48, Color(0.08, 0.034, 0.23, 0.93))
	for i in 72:
		var angle := i * TAU / 72 + time * 0.53
		var ray := SIDE * cos(angle) * 0.89 + Vector3.UP * sin(angle) * 1.30
		var rim := center + ray
		var flicker := 1.0 + 0.08 * sin(time * 3 + angle * 9)
		fx._soft(rim, SIDE, HIGH, 0.36 * flicker, Color(violet, 0.48))
		fx._soft(rim, SIDE, HIGH, 0.116, Color(ICE, 0.83))
		if i % 3 == 0:
			fx.stroke(center + ray * 1.1, center + ray * (1.15 if i % 9 else 1.24), 0.016, WHITE)
		var swirl := fposmod(time * 0.4 + i * 0.103, 1.0)
		fx._soft(center + ray * swirl, SIDE, HIGH, 0.088, Color(ICE, swirl))
