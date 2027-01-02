extends Node3D

signal footfall

const Calling = preload("res://game/calling.gd")
const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const Hammer = preload("res://art/hammer.gd")
const Stance = preload("res://art/stance.gd")
const Sculpture = preload("res://art/sculpture.gd")
const Models = preload("res://art/models.gd")
const GUARD_GEAR = preload("res://art/guard_gear.glb")
const HOUND = preload("res://art/hound.glb")
const BODIES = preload("res://art/bodies.glb")
const Wardrobe = preload("res://art/wardrobe.gd")
const Anatomy = preload("res://art/anatomy.gd")
const Collapse = preload("res://art/collapse.gd")
const Bestiary = preload("res://art/bestiary.gd")
const Moth = preload("res://art/moth.gd")
const Creature = preload("res://art/creature.gd")
const Guardian = preload("res://art/guardian.gd")
const Gait = preload("res://art/gait.gd")
const Idle = preload("res://art/idle.gd")
const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const WeaponTrail = preload("res://art/weapon_trail.gd")
const GOLD := Color("b78c5c")
const JADE := Color("8bddb6")
const SILVER := Color("a6adb6")
const SHADOW_LAYER := Wardrobe.SHADOW_LAYER
const HEIGHTS := {
	"hero": 1.89, "warden": 2.31, "archer": 2.03, "lancer": 2.44,
	"mage": 2.52, "cantor": 2.40, "stalker": 2.03, "hound": 1.25, "boss": 3.04,
	"skeleton_sword": 1.92, "skeleton_axe": 1.98, "skeleton_pike": 1.95,
	"gnome": 1.36, "troll": 2.73, "vampire": 2.18, "stag": 3.64, "owl": 2.71, "moth": 2.64,
}
const ELBOW := Vector3(0.06, -0.15, -0.31)
const GRIP := Vector3(0, -0.39, -0.27)
const TURN_SPEED := 14.0

var crest: MeshInstance3D
var _calling := Calling.PILGRIM
var anatomy: Anatomy
var _remains: Collapse
var kind: String
var height: float
var pick_width := 0.35
var _creature: Creature
var ground_height: Callable
var _material := Sculpture.raiment()
var _hips := Node3D.new()
var _chest: Node3D
var _head: Node3D
var _cloak: Node3D
var _weapon_arm: Node3D
var _off_arm: Node3D
var _weapon: MeshInstance3D
var _worn: MeshInstance3D
var _wardrobe: Wardrobe
var _feet: Array[Node3D] = []
var _hood: MeshInstance3D
var follow_up := false
var combo := 0
var chaining := false
var bright := true
var rare_weapon := false
var death_mode := -1
var guard := 0.0
var deflection := 0.0
var shuffle := Vector2.ZERO
var trail: WeaponTrail
var _first: Stance
var _second: Stance
var _finisher: Stance
var _stance: Stance:
	get:
		if combo == 4 and _finisher:
			return _finisher
		return _second if follow_up and _second else _first
	set(value): _first = value
var _next_stance: Stance
var _lead := 0.0
var _peaceful := false
var _forearms: Array[Node3D] = []
var _fists: Array[MeshInstance3D] = []
var weapon_id := ""
var weapon_grip := "base"
var armor_id := ""
var _legs: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _string: Node3D
var _arrow: Node3D
var _forearm: Node3D
var _orb: Node3D
var _jaw: Node3D
var _tail: Node3D
var _bound := 0.0
var _pace := 0.0
var _time := 0.0
var _guardian: Guardian
var _moth: Moth
var _gait := Gait.new()
var _idle := Idle.new()
var _remaining_turn := 0.0
var _bank := 0.0
var target_distance := INF
var _windup := -1.0
var _interrupted := false
var _relax := 0.0
var _impulse := Vector3.ZERO
var _recoil := 0.0
var _response := preload("res://art/hit_response.gd").new()
var wounded := false
var incoming := Vector2.INF
var cause := &""
var burning := false
var flight := -1.0
var flight_scale := 1.0
var _cloth_time := 0.4
var _fill := -1.0
var _shaft_guard := false
var _flash := -1.0
var _backlight := -1.0
var _trail_bright := true
var _fall := 0.0


func _init(is_warden: bool, enemy_kind := "warden", grouped := false) -> void:
	kind = enemy_kind if is_warden else "hero"
	height = HEIGHTS.get(kind, 0.0)
	add_child(_hips)
	if kind in Enemy.Menagerie.KINDS:
		_creature = Creature.new(self)
	elif kind == "hound":
		pick_width = 0.7
		_hound()
	elif kind == "moth":
		_moth = Moth.new(self)
	elif kind in ["stag", "owl"]:
		_guardian = Guardian.new(self)
	elif kind in Bestiary.ROLES:
		Bestiary.build(self, grouped)
		if kind == "gnome":
			_second = Stance.new(weapon_id, true)
	else:
		_humanoid()
	pose(0.0, false, -1.0, -1.0, false)


# Geteiltes Blender-Netz mit eigener Trefferreaktion und individuellem Gelenk.
func _part(parent: Node3D, title: String, pivot := Vector3.ZERO, library: PackedScene = BODIES) -> MeshInstance3D:
	var joint := Models.place(parent, library, title, pivot, Basis.IDENTITY, _material)
	joint.layers = SHADOW_LAYER
	return joint


func _trousers() -> void:
	for side: int in [-1, 1]:
		var leg := _part(_hips, "Thigh", Vector3(0.118 * side, 0, 0.086 * side))
		_legs.append(leg)
		_boots.append(_part(leg, "Boot", Vector3(0, -0.415, -0.05)))
		_feet.append(_part(_boots[-1], "Foot", Vector3(0, -0.397, 0.055)))


func _gear(parent: Node3D, title: String, pivot := Vector3.ZERO) -> MeshInstance3D:
	return _part(parent, title, pivot, GUARD_GEAR)


func _sleeves() -> void:
	_weapon_arm = _part(_chest, "RightSleeve", Vector3(-0.26, 0.545, 0))
	_off_arm = _part(_chest, "LeftSleeve", Vector3(0.26, 0.545, 0))
	for side in ["Right", "Left"]:
		_forearms.append(_part(_chest, side + "Gauntlet"))
		_fists.append(_part(_chest, side + "Fist"))


func _humanoid() -> void:
	match kind:
		"warden":
			scale = Vector3(1.34, 1.11, 1.2)
		"boss":
			scale = Vector3(1.72, 1.31, 1.55)
		"lancer":
			scale = Vector3(1.12, 1.075, 1.1)
		"mage":
			scale = Vector3(1.14, 1.08, 1.14)
		"cantor":
			scale = Vector3(1.05, 1.0, 1.05)
	_trousers()
	_chest = _part(_hips, kind.capitalize() + "Body")
	if kind in Wardrobe.SETS:
		_wardrobe = Wardrobe.new(_chest, kind, _material)
		_cloak = _wardrobe.cloak
		_sleeves()
		if kind == "hero":
			_hood = _wardrobe.hood
			equip("", "")
			return
		_weapon = _gear(_chest, "ForgeHammer" if kind == "boss" else "WardHammer")
		if kind == "boss":
			for side: int in [-1, 1]:
				_glow(_weapon, Vector3(side * 0.37, 0, -1.05),
					Vector3(0.025, 0.14, 0.14), Color("ff5718"), "Ember")
		_glow_eyes()
		return
	_gear(_chest, kind.capitalize() + "Gear")
	_cloak = _gear(_chest, kind.capitalize() + "Mantle", Vector3(0, 0.565, 0.128))
	Wardrobe.attach(_chest, "Revenant", _material).position = Wardrobe.NECK
	_glow_eyes()
	_weapon_arm = _part(_chest, kind.capitalize() + "Right", Vector3(-0.26, 0.545, 0))
	_off_arm = _part(_chest, kind.capitalize() + "Left", Vector3(0.26, 0.545, 0))
	if kind in ["mage", "stalker", "cantor"]:
		for arm in [_weapon_arm, _off_arm]:
			_gear(arm, "Cuff" if kind == "cantor" else "Claws")
	match kind:
		"archer":
			_gear(_weapon_arm, "Bow")
			_string = _gear(_weapon_arm, "String", Vector3(0.28, 0, -0.54))
			_arrow = _gear(_weapon_arm, "Arrow")
			_forearm = _part(_off_arm, "Bracer", ELBOW)
		"lancer":
			_gear(_off_arm, "Shield")
			_weapon = _gear(_weapon_arm, "Lance", GRIP)
		"mage":
			_weapon = _gear(_weapon_arm, "HellStaff", GRIP)
			_glow(_weapon, Vector3(0, 1.02, 0), Vector3(0.19, 0.26, 0.19), Color("ff722c"), "Ember")
		"cantor":
			_weapon = _gear(_weapon_arm, "BellStaff", GRIP)
		"stalker":
			_orb = _gear(_chest, "Crystal", Vector3(0, 0.62, -0.83))
			var glow := _material.duplicate() as ShaderMaterial
			glow.set_shader_parameter("glow", JADE)
			glow.set_shader_parameter("radiance", 0.65)
			_orb.material_override = glow


func _glow_eyes() -> void:
	var eyes := {"mage": Color("ff5815"), "archer": GOLD, "cantor": Color("eea2ff"), "stalker": JADE, "lancer": SILVER}
	for side: int in [-1, 1]:
		if _wardrobe:
			_glow(_wardrobe.neck, Vector3(0.043 * side, 0.141, -0.157),
				Vector3(0.034, 0.009, 0.014), Color("ff9c45"))
		else:
			_glow(_chest, Vector3(0.044 * side, 0.829, -0.174),
				Vector3(0.028, 0.012, 0.019), eyes[kind])


func set_calling(id: String) -> void:
	if kind != "hero" or id == _calling:
		return
	_calling = id
	if crest:
		crest.free()
		crest = null
	var livery := Color.TRANSPARENT
	if id != Calling.PILGRIM:
		livery = Color("99332b") if id == Calling.SENTINEL else Color("4c8c59")
		crest = Armor.attach(_wardrobe.neck, id, _material)
		crest.visible = armor_id not in Armor.HELMETS
	_material.set_shader_parameter("livery", livery)


func equip(weapon: String, armor: String, grip := "base") -> void:
	var new_weapon := not _weapon or weapon != weapon_id or grip != weapon_grip
	if kind != "hero" or (not new_weapon and armor == armor_id):
		return
	if new_weapon:
		if _weapon:
			_weapon.free()
		_windup = -1.0
		_relax = 0.0
		weapon_id = weapon
		weapon_grip = grip
		combo = 0
		follow_up = false
		_lead = 0.0
		guard = 0.0
		if trail:
			trail.reset()
		_stance = Stance.new(weapon, false, grip)
		_second = Stance.new(weapon, true, grip)
		_finisher = Stance.new(weapon, false, grip, true)
		_fists[1].mesh = Models.mesh(BODIES, &"LeftGrip" if _stance.two_handed else &"LeftFist")
		_weapon = Weapon.attach(self, weapon, grip)
		_weapon.set_instance_shader_parameter("battle_worn", true)
	if armor != armor_id:
		if _worn:
			_worn.free()
			_worn = null
		armor_id = armor
		_hood.visible = armor not in Armor.HELMETS
		if crest:
			crest.visible = _hood.visible
		_cloak.visible = armor not in Armor.CLOAKS
		_wardrobe.dress(armor)
		if armor != "":
			var joint := _wardrobe.neck if armor in Armor.HELMETS else _chest
			_worn = Armor.attach(joint, armor, _material)
			_worn.set_instance_shader_parameter("battle_worn", true)
	# Im offenen Inventar steht die Simulation still.
	if new_weapon:
		_armed_pose(0.0, -1.0, -1.0)
	else:
		_wear(_forearms[1].transform * Vector3.FORWARD)


func encrust(floor_no: int) -> void:
	if floor_no == 0 or kind == "hero":
		return
	_shaft_guard = true
	if _creature:
		_salt(_hips, floor_no * 0.025)
		return
	var head := _wardrobe.neck if _wardrobe else _head
	if not head:
		head = _chest.get_node_or_null("Revenant")
	var tool := _weapon_arm.get_node("Bow") if kind == "archer" else _weapon
	for anchor in [head, tool, _arrow]:
		if anchor:
			_salt(anchor, floor_no * 0.025)


func _salt(part: Node3D, amount: float) -> void:
	if part is MeshInstance3D and part.material_override == _material:
		part.set_instance_shader_parameter("black_salt", amount)
	for child in part.get_children():
		if child is Node3D:
			_salt(child, amount)


func wound() -> void:
	# Mehrere Teiltreffer im selben Physiktakt ergeben eine Reaktion.
	wounded = true


func hit(direction := Vector3.ZERO, cue: StringName = &"hit") -> void:
	wounded = false
	var push := direction.normalized() if not direction.is_zero_approx() else basis.z.normalized()
	var strength := 0.29 if cue == &"heavy" else 0.15 if cue == &"thrust" else 0.21
	_impulse = push * strength
	_recoil = 1.0
	_cloth_time = 0.0
	_response.start(kind, cue, anatomy and anatomy.grouped)


func light_silhouette(distance: float, attacking: bool) -> void:
	# Die Vorderseite der Rüstung erhält Streulicht. Ziel und Ausholen bleiben
	# auch dann erkennbar, wenn das zusätzliche Kampflicht abgeschaltet ist.
	var value := 0.14 if kind == "hero" else 0.10 if attacking else 0.031
	if anatomy:
		# Dünne Rippen und Arme bleiben vor dunklem Stein lesbar.
		value += 0.25
	if _shaft_guard:
		value += 0.075
	value += 0.07 * (1.0 - smoothstep(2.5, 6.5, distance))
	if value != _fill:
		_fill = value
		_material.set_shader_parameter("fill", value)


func interrupt() -> void:
	_interrupted = true


func shatter(mode: int, seed_value: int, floor_height := Callable(), room: Collapse.Room = null) -> Collapse:
	if not _remains:
		_remains = Collapse.new()
		add_child(_remains)
		_remains.release(self, mode, seed_value, floor_height, room)
	return _remains


func set_rest_slot(index: int) -> void:
	_idle.set_slot(index)


func reset(peaceful := false) -> void:
	if anatomy and anatomy.bones.is_empty():
		# Während des Zerfalls schreibt der Knochenhaufen den Blitz selbst.
		_flash = -1.0
		if is_instance_valid(_remains) and _remains.get_parent() == self:
			_remains.free()
		_remains = null
		_hips.free()
		_hips = Node3D.new()
		add_child(_hips)
		_legs.clear()
		_boots.clear()
		_feet.clear()
		_forearms.clear()
		Bestiary.build(self, anatomy.grouped)
	_peaceful = peaceful
	death_mode = -1
	follow_up = false
	combo = 0
	chaining = false
	_lead = 0.0
	guard = 0.0
	deflection = 0.0
	shuffle = Vector2.ZERO
	if trail:
		trail.reset()
	_time = 0.0
	_gait.reset()
	_idle.reset()
	_remaining_turn = 0.0
	_bank = 0.0
	_bound = 0.0
	_pace = 0.0
	target_distance = INF
	_windup = -1.0
	_interrupted = false
	_relax = 0.0
	_impulse = Vector3.ZERO
	_recoil = 0.0
	_response.reset()
	wounded = false
	incoming = Vector2.INF
	cause = &""
	burning = false
	flight = -1.0
	_cloth_time = 0.4
	_fall = 0.0


func trace(delta: float, actor: Fighter, reflection: bool) -> void:
	if not _weapon or kind in ["skeleton_axe", "cantor", "mage"]:
		return
	if not trail:
		trail = WeaponTrail.new()
		add_child(trail)
	if kind == "hero":
		trail.imbue(weapon_id, rare_weapon)
	if bright != _trail_bright:
		_trail_bright = bright
		trail.material_override.albedo_color = Color.WHITE if bright else Color(0.6, 0.6, 0.6, 0.62)
	var preparing := actor.phase == Fighter.Phase.WINDUP
	var spin := combo == 3 or (combo in [0, 4] and follow_up and _stance
		and _stance.technique == Stance.Move.SPIN and (combo != 4 or not _stance.two_handed))
	var swinging := preparing and actor.progress() > (0.35 if kind == "hero" else 0.62)
	var through := actor.phase == Fighter.Phase.RECOVERY and actor.progress() < (0.8 if spin else 0.23)
	if not _interrupted and guard < 0.5 and (swinging or through):
		trail.sample(_weapon, kind == "hero", actor.counter)
	trail.advance(delta, actor.progress() if reflection and preparing else -1.0)


func _prepare_next(delta: float, windup: float, recovery: float, dead: bool) -> void:
	# Die späte Erholung legt den Ausgangspunkt des folgenden Hiebs fest.
	# Beim Ausholen bleibt er stehen, bis der Griff die Schulter erreicht.
	if dead or _peaceful or windup >= 0.55:
		_lead = 0.0
	elif windup < 0.0:
		var target := 0.0
		if chaining and recovery > 0.35:
			_next_stance = _first if follow_up else _second
			if combo == 3:
				_next_stance = _finisher
			target = smoothstep(0.35, 1.37, recovery)
		_lead = move_toward(_lead, target, delta * 4.5)


func face(direction: Vector3, delta: float, angular_speed := TURN_SPEED) -> void:
	direction.y = 0.0
	if delta == 0.0 or angular_speed == 0.0:
		_remaining_turn = 0.0
		_bank = 0.0
		if not direction.is_zero_approx():
			look_at(position + direction)
		return
	# Auch nach einem sehr kurzen Schritt die Drehung zu Ende führen.
	if not direction.is_zero_approx():
		_remaining_turn = angle_difference(rotation.y, atan2(-direction.x, -direction.z))
	elif _remaining_turn != 0.0:
		# Beide Füße stehen nach zwei Nachstellschritten wieder fest.
		angular_speed = maxf(angular_speed, PI / (2.0 * Gait.SETTLE))
	if _remaining_turn != 0.0 or not is_zero_approx(rotation.x):
		var limit := angular_speed * delta
		var turn := clampf(_remaining_turn, -limit, limit)
		rotation = Vector3(0, wrapf(rotation.y + turn, -PI, PI), 0)
		_remaining_turn -= turn


func pose(delta: float, walking: bool, windup: float, recovery: float, dead: bool,
		distance := -1.0) -> void:
	if anatomy and dead:
		shatter(Collapse.Mode.CRUMPLE, 0).advance(delta)
		return
	_time += delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_fall = minf(_fall + delta * 2.4, 1.0) if dead else 0.0
	var flash := _recoil * _recoil if bright else 0.0
	if flash != _flash:
		_flash = flash
		_material.set_shader_parameter("flash", flash)
	var moving := walking and not dead
	if _response.active:
		_response.advance(self, delta, moving, windup >= 0.0 or recovery >= 0.0 or guard > 0.0)
	if _interrupted and recovery >= 0.0 and not dead:
		# Beim Bannschlag die letzte Pose direkt in die Deckung überblenden.
		# Rückwärts abgespielt würde z. B. der Schütze erneut spannen.
		_relax = smoothstep(0.0, 0.24, recovery)
		windup = _windup
		recovery = -1.0
	elif kind == "hero" and not dead and (moving or _relax > 0.0) \
			and _windup >= 0.0 and windup < 0.0 and recovery < 0.0:
		_relax = minf(1.0, _relax + delta / 0.17)
		if _relax < 1.0:
			windup = _windup
		else:
			_windup = -1.0
	else:
		_interrupted = false
		_relax = 0.0
		if _windup >= 0.0 and recovery >= 0.0 and recovery < 0.05:
			# Ein Physikschritt kann die Phasengrenze knapp überschreiten.
			recovery = 0.0
		_windup = windup
	# Die Endpose des Angriffs ist zugleich das erste Bild der Erholung.
	var strike := smoothstep(0.55 if kind == "hero" else 0.84, 1.0, windup)
	var lift := smoothstep(0.0, 0.64, windup) * (1.0 - strike)
	var fatigue := (1.0 - smoothstep(0.16, 0.92, recovery)) if recovery >= 0.0 else strike
	lift *= 1.0 - _relax
	fatigue *= 1.0 - _relax
	if _creature:
		_creature.pose(self, delta, moving, distance, lift, fatigue)
		return
	if _guardian or _moth:
		# Das dunkle Fell braucht im Schilf mehr Gegenlicht als Gefieder und Flügel.
		var strength := 0.21 if kind == "stag" else 0.095
		if bright and not _peaceful and not dead:
			strength += lift * 0.46
		if strength != _backlight:
			_backlight = strength
			_material.set_shader_parameter("backlight", strength)
	if _moth:
		_moth.pose(self, delta, moving, lift, fatigue)
		return
	if _guardian:
		_guardian.pose(self, delta, moving, distance, lift, fatigue)
		return
	if kind == "hound":
		_gallop(delta, moving, distance, lift, fatigue)
		return
	var stride := _gait.move(self, delta, moving, distance, lift, fatigue, windup, recovery)
	_idle.pose(self, delta, windup, recovery)
	# Blick und Schultern führen die Kurve an. Der Saum schwingt außen nach.
	var bend := clampf(_remaining_turn, -1.0, 1.0) if moving and windup < 0.0 else 0.0
	_bank = move_toward(_bank, bend, delta * TURN_SPEED)
	if _cloak:
		# Der Saum folgt dem Stoß verzögert und schwingt einmal zurück.
		var flutter := 0.0
		var sideways := 0.0
		if _cloth_time < 0.4:
			_cloth_time += delta
			flutter = _impulse.length() * sin(18.0 * _cloth_time) * (1.0 - smoothstep(0.0, 0.4, _cloth_time))
			sideways = _impulse.dot(basis.x.normalized()) * flutter
		var swing := -0.118 - _gait.drive * 0.082 + stride * 0.036 + sin(_time * 3.0) * 0.05
		_cloak.rotation.x = lerpf(swing - flutter * 0.32, 0.24, _fall)
		_cloak.rotation.y = -0.155 * stride + 0.21 * (lift - fatigue) - 0.38 * _bank + sideways
		_cloak.rotation.z = 0.061 * stride + 0.032 * sin(_time * 2.3) - sideways * 1.5
	var lean := -0.08
	lean -= _gait.drive * (0.156 if kind == "hero" else 0.09)
	# Die Schultern drehen gegen das Becken und gleichen dessen Neigung aus.
	var run := Vector3(lean, 0.21 * stride, -0.62 * _gait.roll)
	var turn := Vector3(0.12 * lift - 0.22 * fatigue, 0.38 * lift - 0.3 * fatigue, 0.0)
	if anatomy:
		turn = Bestiary.SkeletonArms.turn(self, lift, fatigue)
	elif _stance:
		if kind == "hero":
			_prepare_next(delta, windup, recovery, dead)
		if _stance.two_handed:
			run.y = 0.11 * stride
		turn = _stance.torso(windup, recovery, _next_stance, _lead) * (1.0 - _relax)
		turn = turn.lerp(Vector3(-0.15, 0.26, 0.12), guard)
	turn += Vector3(0.0, 0.19, 0.13) * _bank
	turn += Vector3(0.18, 0.25, -0.13) * deflection
	_chest.rotation = (run + turn + _idle.torso + _response.turn) * (1.0 - _fall)
	if _head:
		_head.rotation = _gaze() + Vector3(-0.74 * _chest.rotation.x, -0.82 * _chest.rotation.y, 0.0)
	if _stance:
		_armed_pose(stride, windup, recovery)
		if kind == "hero" and _gait.stepped:
			footfall.emit()
		return
	if anatomy:
		Bestiary.SkeletonArms.pose(self, stride, windup, recovery, lift, fatigue)
		return
	if kind == "vampire":
		Bestiary.drain(self, stride, lift, fatigue)
		return
	if _wardrobe:
		var sink := smoothstep(0.05, 0.2, recovery) * (1.0 - smoothstep(0.2, 0.44, recovery))
		_chest.rotation.x -= 0.04 * sink
		_chest.rotation.z += -0.1 * lift + 0.055 * fatigue
		Hammer.pose(self, stride, windup, recovery)
		_grasp(false)
		_wardrobe.follow(_chest, _weapon_arm, _off_arm, stride, _gait.drive, _recoil, _fall, _time, _gaze())
	else:
		_enemy_pose(stride, lift, fatigue)


func _gaze() -> Vector3:
	return _idle.gaze + _response.gaze + Vector3(0, 0.38 * _bank - 0.82 * _gait.twist, -0.38 * _gait.roll)


func _enemy_pose(stride: float, lift: float, fatigue: float) -> void:
	_off_arm.rotation.z = _fall * 0.85
	match kind:
		"archer":
			_draw_bow(lift, fatigue, stride)
		"lancer":
			_weapon_arm.rotation.x = 0.59 - 1.24 * lift + 0.52 * fatigue - 0.08 * stride
			_weapon_arm.rotation.y = _fall * PI / 2.0 + 0.56 * deflection
			# Die Spitze bleibt trotz Vorbeugen auf der angekündigten Stoßbahn.
			var level := -_chest.rotation.x - _weapon_arm.rotation.x
			_weapon.rotation.x = level * (lift + fatigue)
			_chest.rotation.y = 0.12 * lift - 0.09 * fatigue + _idle.torso.y
			_off_arm.rotation.x = 0.42 - 0.1 * stride + 0.37 * lift
		"cantor", "mage":
			_hips.position.y += (0.075 + 0.055 * sin(_time * 3.0) + lift * 0.21) * (1.0 - _fall)
			_weapon_arm.rotation.x = 0.24 + lift * 1.46 - fatigue * 0.4
			_weapon_arm.rotation.z = -0.18 - _fall
			_weapon.rotation.x = -lift * 1.58
			_off_arm.rotation.x = 0.55 + 1.39 * lift
			_off_arm.rotation.z += 0.67
		"stalker":
			_conjure(lift, fatigue, stride)


func _armed_pose(stride: float, windup: float, recovery: float) -> void:
	var carrying := _peaceful and windup < 0 and recovery < 0
	var grip := _stance.carry(stride) if carrying else _stance.grip(
		stride, windup, recovery, _fall, _next_stance, _lead)
	grip.origin += _idle.hand
	if _relax > 0.0:
		grip = grip.interpolate_with(_stance.grip(stride, -1.0, -1.0, 0.0), _relax)
	if guard > 0.0:
		grip = grip.interpolate_with(_stance.guard(), guard)
	if deflection > 0.0:
		grip.origin.x -= 0.27 * deflection
		grip.basis = Basis(Vector3.UP, deflection) * grip.basis
	var slide := _stance.slide(target_distance, windup, recovery) * (1.0 - _relax) * (1.0 - guard)
	if slide > 0.0:
		grip = _stance.aim(grip, slide)
	var local := _chest.transform.affine_inverse() * grip
	local = _stance.fit(local, _weapon_arm.position, _off_arm.position)
	_weapon.transform = local.translated_local(Vector3.BACK * slide)
	if weapon_id == "firewhip":
		Weapon.lash(_weapon, windup, recovery, _relax)
	Stance.reach(_weapon_arm, _forearms[0], local.origin, local.basis.z)
	var hand := Vector3(0.443, 0.267, -0.345 - 0.2 * stride)
	if _stance.two_handed:
		hand = local * (Vector3.FORWARD * _stance.forward_grip)
	elif carrying and armor_id not in Armor.SHIELDS:
		# Ohne Schild pendelt die freie Hand am Gürtel vorbei.
		hand = Vector3(0.365, -0.14 + 0.075 * stride * stride, -0.12 - 0.24 * stride)
	else:
		# Erst deckt die freie Hand das Gesicht, dann gibt sie den Hieb frei.
		var guard := smoothstep(0.0, 0.39, windup) * (1.0 - smoothstep(0.39, 0.78, windup))
		var open := smoothstep(0.38, 0.98, windup) if recovery < 0 else 1.0 - smoothstep(0.15, 0.8, recovery)
		hand += (Vector3(-0.027, 0.19, -0.145) * guard + Vector3(0.204, 0.06, 0.256) * open) * (1.0 - _relax)
		hand = hand.lerp(Vector3(0.62, 0.1, 0), _fall)
	Stance.reach(_off_arm, _forearms[1], hand)
	if not _fists.is_empty():
		_grasp(_stance.two_handed)
	if _wardrobe:
		_wardrobe.follow(_chest, _weapon_arm, _off_arm, stride, _gait.drive, _recoil, _fall, _time, _gaze())
	_wear(hand)


func _grasp(two_handed: bool) -> void:
	# Die Unterarme sind längs skaliert. Das Handgelenk übernimmt nur den
	# Endpunkt. Die Fingerreihe liegt am Heft, der Daumen zeigt zur Klinge.
	for i in 2:
		var forearm := _forearms[i].transform
		var wrist := forearm.basis.orthonormalized()
		if i == 0 or two_handed:
			var x := _weapon.basis.z * (-1.0 if i == 0 else 1.0)
			var z := wrist.z.slide(x)
			if z.is_zero_approx():
				z = _weapon.basis.y
			z = z.normalized()
			wrist = Basis(x, z.cross(x), z)
		else:
			wrist *= Basis(Vector3.BACK, -1.25)
		_fists[i].transform = Transform3D(wrist, forearm * Vector3.FORWARD)


func _wear(hand: Vector3) -> void:
	if armor_id == "helm":
		_worn.scale = Vector3.ONE * 0.9
	elif armor_id in Armor.CLOAKS:
		_worn.transform = _cloak.transform
	elif armor_id in Armor.SHIELDS:
		if _stance.two_handed:
			var back := Basis(Vector3.RIGHT, -0.29) * Basis(Vector3.UP, PI)
			_worn.transform = _cloak.transform * Transform3D(back, Vector3(0, -0.37, 0.15))
		else:
			_worn.transform = Transform3D(Basis.from_euler(
				Vector3(-0.125, -0.62 + (0.45 - hand.x) * 1.7, 0.22 - hand.y * 0.46)), hand)


func _draw_bow(lift: float, fatigue: float, stride: float) -> void:
	var aim := lift + fatigue
	# Im Anschlag gleicht die Bogenhand das Vorbeugen des Oberkörpers aus.
	_chest.rotation.y = -stride * 0.12 * (1.0 - aim) + _idle.torso.y
	_weapon_arm.rotation.x = lerpf(-0.15 + stride * 0.08, -_chest.rotation.x, aim)
	_weapon_arm.rotation.z = lerpf(-0.57, 0.12, aim)
	_weapon_arm.rotation.y = PI / 2.0 * _fall
	_string.scale.z = 0.05 + lift * 0.53
	_arrow.position = _string.transform * (Vector3.BACK * 0.5)
	_arrow.visible = lift > 0.05 and _fall == 0.0 and not _interrupted
	var nock := _weapon_arm.transform * _arrow.position
	# Beim Sturz löst sich die Zughand vom Bogen und fällt seitlich herab.
	var hand := (nock - _off_arm.position).lerp(Vector3(0.26, -0.62, -0.08), _fall)
	_draw_arm(hand)


func _draw_arm(hand: Vector3) -> void:
	# Das Ellenbogengelenk liegt auf dem Schnittkreis zweier Kugeln mit
	# festen Armlängen um Schulter und Zughand. Der Arm beugt sich nach außen.
	const FOREARM := 0.395
	var axis := hand.normalized()
	var along := (ELBOW.length_squared() + hand.length_squared() - FOREARM ** 2) / (2.0 * hand.length())
	var radius := sqrt(maxf(0.0, ELBOW.length_squared() - along * along))
	var elbow := axis * along + Vector3(1, -0.75, -0.35).slide(axis).normalized() * radius
	_off_arm.basis = Basis(Quaternion(ELBOW.normalized(), elbow.normalized()))
	var reach := _off_arm.basis.inverse() * hand - ELBOW
	_forearm.basis = Basis.looking_at(reach).scaled_local(Vector3(1, 1, FOREARM))


func _conjure(lift: float, fatigue: float, stride: float) -> void:
	_chest.rotation.x -= (0.28 + absf(stride) * 0.13) * (1.0 - _fall)
	_chest.rotation.y = stride * 0.29 + _idle.torso.y
	_weapon_arm.rotation.x = 0.58 + lift * 1.03 - 0.4 * stride
	_off_arm.rotation.x = 0.58 + lift * 1.03 + 0.4 * stride
	_weapon_arm.rotation.z = -0.41 - fatigue * 1.15 - _fall
	_off_arm.rotation.z += 0.41 + fatigue * 1.15
	_orb.visible = lift > 0.01
	_orb.scale = Vector3.ONE * maxf(lift, 0.01)
	_orb.rotation.y = _time * 4.0


func _glow(parent: Node3D, at: Vector3, size: Vector3, color: Color, part := "Eye") -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	Models.place(parent, GUARD_GEAR, part, at, Basis.from_scale(size), glow)


func _hound() -> void:
	scale.x = 1.14
	_chest = _part(_hips, "Ribs", Vector3.ZERO, HOUND)
	_head = _part(_chest, "Head", Vector3(0, 0.16, -0.5), HOUND)
	_jaw = _part(_head, "Jaw", Vector3(0, -0.06, -0.12), HOUND)
	_tail = _part(_chest, "Brush", Vector3(0, 0.05, 0.42), HOUND)
	for side: int in [-1, 1]:
		_glow(_head, Vector3(0.115 * side, 0.042, -0.244), Vector3(0.064, 0.036, 0.045), Color("ff5322"))
		for limb in ["Fore", "Hind"]:
			var hip := Vector3(0.17 * side, 0, -0.32 if limb == "Fore" else 0.41)
			_legs.append(_part(_hips, limb + "Upper", hip, HOUND))
			_boots.append(_part(_legs[-1], limb + "Lower", Vector3.DOWN * 0.31, HOUND))
			_feet.append(_part(_boots[-1], "Paw", Vector3.DOWN * 0.31, HOUND))


func _gallop(delta: float, moving: bool, distance: float, lift: float, fatigue: float) -> void:
	const CYCLE := 1.68
	const CONTACT := 0.265
	const OFFSET := [0.0, 0.48, 0.08, 0.56]
	if moving:
		var travel: float = distance if distance >= 0.0 else Enemy.SPEED.hound * delta
		_bound = fposmod(_bound + travel / CYCLE, 1.0)
	_pace = move_toward(_pace, 1.0 if moving else 0.0, delta * 7.5)
	var stride := sin(TAU * _bound) * _pace
	var arch := -0.041 * sin(2.0 * TAU * _bound) * _pace
	var hips := Vector3(0, 0.61 + arch - 0.12 * lift - 0.065 * fatigue, 0.22 * lift - 0.32 * fatigue)
	hips += _response.shift
	var pads: Array[Vector3] = []
	for i in 4:
		# Versetzte Bodenkontakte der beiden Laufpaare mit zwei Flugphasen pro Galoppsprung.
		var phase := fposmod(_bound + OFFSET[i], 1.0)
		var swing := clampf((phase - CONTACT) / (1.0 - CONTACT), 0.0, 1.0)
		var reach := CYCLE * (phase - CONTACT * 0.5 - smoothstep(0.0, 1.0, swing))
		var rise := sin(PI * swing) ** 2 * 0.19
		var pad := Vector3(0, 0.073 + rise * _pace, reach * _pace)
		if _response.active:
			pad += _response.paw(i)
		# Vor dem Biss schieben nur die Vorderläufe vor, die Hinterpfoten stoßen ab.
		if i % 2 == 0:
			pad.z -= fatigue * 0.18
			pad.y += 0.071 * sin(PI * fatigue)
		if not moving:
			pad.y += 0.063 * sin(PI * _pace) * absf(reach) / 0.3
		var offset := clampf(pad.z - hips.z, -0.53, 0.53)
		pad.z = hips.z + offset
		hips.y = minf(hips.y, pad.y + sqrt(0.619 ** 2 - offset ** 2))
		pads.append(pad)
	for i in 4:
		_bend_paw(i, pads[i] - hips)
	var roll := 1.64 * _fall
	# Beim Rollen um die seitlichen Ballen hebt sich das Becken zunächst leicht an.
	hips.y = maxf(lerpf(hips.y, 0.27, _fall), hips.y * cos(roll) + 0.25 * sin(roll))
	_hips.position = hips
	_hips.rotation.z = roll
	_chest.rotation = Vector3(sin(_time * 4.0) * 0.04 + lift * 0.21 - fatigue * 0.14, 0, 0) + _response.turn
	_head.rotation = Vector3(-0.13 * lift + 0.08 * fatigue - (0.045 if moving else 0.0), 0, 0) + _response.gaze
	_jaw.rotation.x = -(0.08 + lift * 0.85 + absf(stride) * 0.12 + 0.62 * _response.hop) * (1.0 - fatigue)
	_tail.rotation.y = sin(_time * 5.0) * 0.29
	_tail.rotation.x = 0.16 + stride * 0.29 - lift * 0.26 - 0.57 * _response.land


func _bend_paw(i: int, target: Vector3) -> void:
	# Zwei gleich lange Segmente. Vorderläufe knicken nach hinten, Hinterläufe nach vorn.
	var axis := Vector3(0, target.z, -target.y).normalized()
	var bend := sqrt(maxf(0.0, 0.31 ** 2 - target.length_squared() * 0.25))
	var knee := target * 0.5 + axis * (bend if i % 2 == 0 else -bend)
	var thigh := Basis(Quaternion(Vector3.DOWN, knee.normalized()))
	var shin := Basis(Quaternion(Vector3.DOWN, (target - knee).normalized()))
	_legs[i].basis = thigh
	_boots[i].basis = thigh.transposed() * shin
	_feet[i].basis = shin.transposed()
