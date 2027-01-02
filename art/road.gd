extends Node3D

const Chain = preload("res://game/road_traps.gd")
var pieces: Array[Props] = []
var pockets := {}
const Hunt = preload("res://game/hunt.gd")
const Figure = preload("res://art/figure.gd")

const Props = preload("res://art/road_props.gd")

var deck: Props
var nest: Props
var ruin: Props
var age := 0.0
var sentries: Dictionary[Vector2i, Figure] = {}
var _groups: Array[int] = []


func build(hunt: Hunt) -> void:
	var region := hunt.room.reach
	_rig(region.chain)
	var bridge := Props.new()
	add_child(bridge)
	bridge.crossing()
	for vault in region.secrets:
		var parts: Array[Props] = []
		for i in 5:
			var mesh := Props.new()
			add_child(mesh)
			mesh.secret_room(vault, i)
			parts.append(mesh)
			mesh.visible = i == 0 or i == 1 + vault.state
		if not region.siege:
			pockets[vault] = parts
	deck = Props.new()
	var ramps := Props.new()
	for part: Props in [deck, ramps]:
		add_child(part)
		part.gallery(not region.number and region.depth == 0, not region.number and region.depth == 1, part == deck)
	if region.siege:
		return
	var brood := region.nest
	if brood:
		nest = Props.new()
		ruin = Props.new()
		add_child(nest)
		add_child(ruin)
		nest.brood(brood.kind)
		ruin.ruin()
		nest.position = Vector3(brood.at.x, hunt.room.hall.floor_height(brood.at), brood.at.y)
		ruin.position = nest.position
	for i in hunt.packs.size():
		if hunt.packs[i].role != "secret" and hunt.asleep(i):
			_groups.append(i)


func _show_posts(hunt: Hunt, i: int) -> void:
	var pack := hunt.packs[i]
	var posts := hunt.posts(i)
	for j in posts.size():
		if hunt.room.reach.fallen.has(pack.base + j) or j < hunt.active.get(i, 0):
			continue
		var point := posts[j]
		var sentry := Figure.new(true, pack.kinds[j], true)
		add_child(sentry)
		sentry.position = Vector3(point.x, hunt.room.hall.floor_height(point), Hunt.Room.Bridge.flat(point).y)
		sentry.rotation.y = (hunt.room.reach.seed_value + i + j) * 0.53
		if j == 0 and pack.role == "elite":
			sentry.scale = Vector3.ONE * 1.32
		sentries[Vector2i(i, j)] = sentry


func sync(run, delta: float) -> void:
	_sync_chain(run.game.room.reach.chain)
	for vault in pockets:
		for i in range(1, 5):
			pockets[vault][i].visible = i == 1 + vault.state
	deck.visible = not Hunt.Room.Bridge.covered(run.game.hero_pos)
	if nest:
		var brood = run.game.room.reach.nest
		nest.visible = brood.hp > 0
		ruin.visible = not nest.visible
		age += delta
		nest.scale.y = 1.0 + 0.08 * sin(age * 8) if brood.awake else 1.0
	# Die großen Reviere erst in Sichtweite ausstatten. Jeder Posten
	# wechselt genau dann zur Kampffigur, wenn sein Platz aktiv wird.
	var hunt: Hunt = run.hunt
	var hero := Hunt.Room.Bridge.flat(run.game.hero_pos)
	for i in _groups.duplicate():
		if hero.distance_to(Hunt.Room.Bridge.flat(hunt.packs[i].at)) <= 36:
			_show_posts(hunt, i)
			_groups.erase(i)
	for key in sentries.keys():
		var at: Vector2 = hunt.packs[key.x].at
		if key.y < hunt.active.get(key.x, 0) or hunt.room.reach.cleared & (1 << key.x):
			sentries[key].free()
			sentries.erase(key)
		else:
			sentries[key].visible = deck.visible or not Hunt.Room.Bridge.upper(at)


func over(camera: Camera3D, cursor: Vector2, at: Vector3, height: float) -> bool:
	var a := camera.unproject_position(at)
	var b := camera.unproject_position(at + Vector3.UP * height)
	return cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor, a, b)) <= maxf(8, a.distance_to(b) * 0.66)


func object_at(camera: Camera3D, cursor: Vector2) -> Vector2:
	for vault in pockets:
		var point: Vector2 = vault.chest if vault.state else vault.grip
		if vault.state != vault.TAKEN and over(camera, cursor, Vector3(point.x, 0, point.y), 1.5):
			return point
	for i in Chain.HANDLES.size():
		if not pieces[i].visible:
			continue
		var point: Vector2 = Chain.HANDLES[i]
		var grip := Vector3(point.x, 0, point.y)
		if over(camera, cursor, grip, 1.45) or (i == Chain.WALL and over(camera, cursor, pieces[i].position + Vector3.RIGHT * 1.5, 2.4)):
			return point
	if nest and nest.visible and over(camera, cursor, nest.position, 1.3):
		return Vector2(nest.position.x, nest.position.z)
	return Vector2.INF


func select(scene, cursor: Vector2) -> bool:
	var target := object_at(scene.camera, cursor)
	if target.is_finite():
		return scene._approach_container(target)
	var hunt: Hunt = scene.descent.hunt
	for key in sentries:
		var i := key.x
		var sentry := sentries[key]
		if not sentry.visible:
			continue
		var feet: Vector2 = scene.camera.unproject_position(sentry.position)
		var head: Vector2 = scene.camera.unproject_position(sentry.position + Vector3.UP * sentry.height)
		if cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor, head, feet)) > maxf(8, feet.distance_to(head) * 0.35):
			continue
		var p := hunt.posts(i)[key.y]
		if Hunt.Room.Bridge.flat(scene.game.hero_pos).distance_to(Hunt.Room.Bridge.flat(p)) <= 21 and hunt.room.clear(scene.game.hero_pos, p):
			hunt.wake(i)
			hunt.advance(scene.descent, 0)
			var selected := -1
			for k in scene.game.enemies.size():
				var foe: Hunt.Encounter.Enemy = scene.game.enemies[k]
				if foe.pack == i and foe.fighter.hp:
					if selected == -1:
						selected = k
					if foe.serial == hunt.packs[i].base + key.y:
						selected = k
						break
			if selected >= 0:
				scene.descent.attack(selected)
				return true
		return scene.descent.move_to(p)
	return false

func _rig(chain: Chain) -> void:
	for i in 11:
		var part := Props.new()
		add_child(part)
		part.hazard_piece(i)
		var point: Vector2 = chain.START[i] if i < 8 else chain.HANDLES[[2, 3, 1][i - 8]]
		if i == Chain.PILLAR:
			point = Chain.BASE.get_center()
		part.position = Vector3(point.x, 0, point.y)
		pieces.append(part)
	_sync_chain(chain)


func _sync_chain(chain: Chain) -> void:
	for i in chain.START.size():
		pieces[i].visible = not chain.spent(i)
	pieces[10].visible = pieces[Chain.LAMP].visible
	pieces[Chain.PILLAR].rotation.z = -1.5 * pow(chain.progress(Chain.PILLAR), 3)
	pieces[Chain.LAMP].position.y = 3.4 * (1.0 - pow(chain.progress(Chain.LAMP), 4))
	pieces[Chain.CART].position.x = 9 + 2.1 * (chain.tick[Chain.CART] + chain.progress(Chain.CART))
