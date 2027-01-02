extends RefCounted

const Descent = preload("res://game/descent.gd")

# Umgebungs- und Mondlicht. Die Übersicht behält ihre eigene Tiefenstaffel.
const CLOSE := [Vector2(0.038, 0.102), Vector2(0.033, 0.091), Vector2(0.017, 0.048)]
const FAR := [Vector2(0.126, 0.397), Vector2(0.101, 0.332), Vector2(0.074, 0.298)]
const BOUNCE := [Vector3(0.059, 0.092, 0.15), Vector3(0.064, 0.137, 0.170), Vector3(0.038, 0.063, 0.098)]
const FIRE_RANGE := [3.75, 3.45, 3.05]
const FIRE_POWER := [0.73, 0.59, 0.46]
const LAMP_POWER := [0.57, 0.46, 0.37]
const LAMP_TINT := [Color("ffcd88"), Color("a8dcf3"), Color("dbbb9e")]
const WELL_TINT := [Color("ffcf93"), Color("99dfec"), Color("e6ad88")]
const MOONSTEEL := [Color("14202f"), Color("506f84"), Color("a2bdcd")]
const BONE_ASH := [Color("1d1d1f"), Color("726e66"), Color("bfb8a9")]
const VIOLET := [Color("1d172a"), Color("645d83"), Color("aaaecf")]
const VERDIGRIS := [Color("10221d"), Color("526a58"), Color("a8b89f")]
const SLATE := [Color("16202c"), Color("536d7e"), Color("a4bbc8")]
const SALT := [Color("101e1f"), Color("4d6661"), Color("a6baaf")]
const IRON := [Color("16191d"), Color("5f6362"), Color("b7b8b2")]
const LAMP_ENERGY := 16.0
const BELL_ENERGY := 8.0
const BELL_PULSE := 9.0

var original := false
var scale := 1.0
var fire_range := 4.25
var fire_power := 1.0
var lamp_power := 1.0
var lamp_tint := Color("ffaa5c")
var well_tint := Color("ffcc87")
var spread := 1.0
var bounce := Vector3(0.089, 0.137, 0.22)
var curve: Array = []


const MATERIALS := [
	0, 0, 0, 0,
	0, 0, 0, 0,
	0, 1, 2, 2,
	0, 0, 0, 0,
	0, 0, 0, 0,
	0, 0, 0, 0,
	0, 0, 0, 0,
	0, 0, 0, 0,
	0, 0, 0, 0,
	2, 1, 1, 2,
]
const LOOKS := [
	MOONSTEEL, MOONSTEEL, MOONSTEEL, MOONSTEEL,
	BONE_ASH, BONE_ASH, BONE_ASH, BONE_ASH,
	SLATE, SALT, IRON, IRON,
	MOONSTEEL, MOONSTEEL, MOONSTEEL, MOONSTEEL,
	VIOLET, VIOLET, VIOLET, VIOLET,
	VERDIGRIS, VERDIGRIS, VERDIGRIS, VERDIGRIS,
	BONE_ASH, BONE_ASH, BONE_ASH, BONE_ASH,
	VIOLET, VIOLET, VIOLET, VIOLET,
	VERDIGRIS, VERDIGRIS, VERDIGRIS, VERDIGRIS,
	IRON, SALT, SALT, IRON,
]


static func material_depth(floor_no: int) -> int:
	return MATERIALS[floor_no - 1]


static func palette(floor_no: int) -> Array:
	return LOOKS[floor_no - 1]


static func scatter(floor_no: int) -> float:
	return (100 - floor_no) * 0.01


static func world(depth: int, floor_no: int, zoom: float) -> Vector2:
	# Die Gießerei ist die Bezugsgröße, auch bei anderem Baumaterial.
	var site := 2 if floor_no else depth
	return CLOSE[site].lerp(FAR[site], zoom) * scatter(floor_no)


static func apply(sky: Environment, moon: DirectionalLight3D, daylight: Vector2,
		zoom: float, run: Descent) -> void:
	var light := daylight
	if run:
		if run.arena or not run.plan.expedition.is_empty():
			var base := Vector2(0.054, 0.145) if run.arena else Vector2(0.081, 0.21)
			light = base.lerp(daylight, zoom * 0.78)
		else:
			light = world(run.depth, run.shaft_floor(), zoom)
	sky.ambient_light_energy = light.x
	moon.light_energy = light.y


func _init(depth: int, floor_no: int, preserve: bool) -> void:
	original = preserve
	if preserve:
		return
	var site := 2 if floor_no else depth
	scale = scatter(floor_no)
	bounce = BOUNCE[site] * scale
	fire_range = FIRE_RANGE[site]
	fire_power = FIRE_POWER[site] * scale
	lamp_power = LAMP_POWER[site] * scale
	lamp_tint = LAMP_TINT[site]
	well_tint = WELL_TINT[site]
	spread = fire_range / 4.25
	if floor_no == 39:
		lamp_power = 0.0
		fire_power = 0.0
	if floor_no == 27:
		# Die Arkadenlampen hängen an den beiden hinteren Hallenwänden.
		lamp_power *= 0.24
	if floor_no:
		curve = palette(floor_no)
		lamp_tint = curve[2]
		well_tint = curve[2]


func dress(surface: ShaderMaterial) -> void:
	surface.set_shader_parameter("bounce_tint", bounce)
	surface.set_shader_parameter("polish_energy", 1.0 if original else 0.5 * scale)
	surface.set_shader_parameter("graded", not curve.is_empty())
	if curve.is_empty():
		return
	# Das Material rechnet linear, die Graustufenprobe auf dem sRGB-Bild.
	# Beide Bezugswerte begrenzen Helligkeitssprünge beim Profilwechsel.
	# Das Verhältnis 2:1 stammt aus der Lichtprobe über alle 40 Ebenen.
	var tones := PackedVector3Array()
	for color: Color in curve:
		var linear := color.srgb_to_linear()
		var gray := color.get_luminance()
		var displayed := Color(gray, gray, gray).srgb_to_linear().r
		var strength := lerpf(linear.get_luminance(), displayed, 1.0 / 3.0)
		tones.append(Vector3(linear.r, linear.g, linear.b) / strength)
	surface.set_shader_parameter("tones", tones)
