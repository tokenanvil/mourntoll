extends Node3D

const Hall = preload("res://game/hall.gd")
const Magic = preload("res://game/magic.gd")
const Room = preload("res://game/room.gd")
const MAX_BLOCKS := 96
const CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://art/stairs.gdshaderinc"

uniform vec4 ink : source_color;
uniform vec4 light_edge : source_color;
uniform float radius;
uniform float inner_radius;
uniform float half_length;
uniform float charge;
uniform vec2 attacker;
uniform vec2 safe_flank;
uniform vec2 half_room;
uniform vec4 blocks[MAX_BLOCKS];
uniform int block_count;
uniform bool trap;
uniform bool balcony;
uniform bool warded;
uniform bool delayed;
uniform float wall_margin;
uniform vec2 wall_half;
varying vec2 point;
varying vec2 world;

void vertex() {
	point = VERTEX.xz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world = p.xz;
	VERTEX.y += balcony ? 3.4 * clamp((15.0 - abs(p.x)) / 6.0, 0.0, 1.0) : floor_offset(p);
}

// Strecke gegen Rechteck auf beiden Raumachsen und der Streckennormalen.
// Bei Fallen zählt nur der Boden am Punkt selbst.
bool blocked(vec2 p) {
	if (balcony) {
		return abs(p.x) > 15.0 || abs(p.y + 44.0) > 2.0;
	}
	if (any(greaterThanEqual(abs(p), half_room - vec2(wall_margin)))) {
		return true;
	}
	vec2 ray = trap ? vec2(0.0) : (p - attacker) * 0.5;
	vec2 normal = vec2(-ray.y, ray.x);
	for (int i = 0; i < block_count; i++) {
		vec4 rect = blocks[i];
		vec2 extent = (rect.zw - rect.xy) * 0.5;
		// Wie Room.walkable am Ziel, aber Room.clear ohne Puffer entlang des Strahls.
		if (wall_margin > 0.0 && all(lessThanEqual(abs(p - (rect.xy + extent)), extent + vec2(wall_margin)))) {
			return true;
		}
		vec2 delta = p - ray - (rect.xy + extent);
		if (all(lessThanEqual(abs(delta), extent + abs(ray)))
				&& abs(dot(delta, normal)) <= dot(extent, abs(normal))) {
			return true;
		}
	}
	return false;
}

void fragment() {
	// Der Abstand zur Strecke ergibt bei Länge null einen Kreis.
	float d = length(point - vec2(clamp(point.x, -half_length, half_length), 0.0));
	float inside = radius - d;
	if (inner_radius > 0.0) {
		inside = min(inside, d - inner_radius);
	}
	float pos = d;
	float front = mix(inner_radius, radius, charge);
	float marks = 0.0;
	if (half_length > 0.0) {
		pos = point.x;
		front = (2.0 * charge - 1.0) * (half_length + radius);
		float dash = abs(fract((point.x + half_length) / 0.5) - 0.5);
		marks = (1.0 - smoothstep(0.26, 0.31, dash)) * (1.0 - smoothstep(0.025, 0.045, abs(point.y)));
	}
	float aa = max(fwidth(d), 0.001);
	if (wall_margin > 0.0) {
		vec2 edge = wall_half - abs(point);
		inside = min(edge.x, edge.y);
		aa = max(fwidth(inside), 0.001);
	}
	if (abs(dot(world - attacker, safe_flank)) < length(world - attacker) * 0.45 && length(safe_flank) > 0.5) {
		discard;
	}
	if (inside <= 0.0 || blocked(world)) {
		discard;
	}
	float rim = 1.0 - smoothstep(0.045, 0.045 + aa, inside);
	float pulse = 1.0 - smoothstep(0.02, 0.02 + aa, abs(pos - front));
	float highlight = max(max(marks, rim), pulse * 0.8);
	float fill = 0.2 + 0.3 * step(pos, front);
	if (delayed) {
		// Unterbrochener Saum und Schraffur trennen den Nachschlag
		// auch in Graustufen vom durchgehenden ersten Schlagkreis.
		float angle = atan(point.y, point.x + 0.00001);
		float dash = step(0.3, fract(angle * (24.0 / TAU)));
		float hatch = abs(fract((point.x + point.y) * 2.4) - 0.5);
		rim = 1.0 - smoothstep(0.09, 0.09 + aa, inside);
		fill = 0.12 + 0.3 * step(pos, front);
		highlight = max(rim * dash, (1.0 - smoothstep(0.02, 0.12, hatch)) * 0.48);
		if (charge > 0.0) {
			highlight = max(highlight, pulse);
		}
	}
	if (wall_margin > 0.0) {
		highlight = max(rim, 1.0 - smoothstep(0.08, 0.08 + aa, length(point)));
		fill = 0.32;
	}
	ALBEDO = mix(ink.rgb, light_edge.rgb, highlight);
	if (trap) {
		fill *= warded ? 0.15 : 0.55;
		highlight *= warded ? 0.48 : 1.0;
	}
	ALPHA = smoothstep(0.0, aa, inside) * mix(fill, 1.0, highlight);
}
"""

static var _shader: Shader
var _plane := PlaneMesh.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	if not _shader:
		_shader = Shader.new()
		_shader.code = CODE.replace("MAX_BLOCKS", str(MAX_BLOCKS))
	_material.shader = _shader
	_material.render_priority = 1
	_material.set_shader_parameter("ink", Color("c6aa76"))
	_material.set_shader_parameter("light_edge", Color("ffe6a5"))
	_plane.material = _material
	var area := MeshInstance3D.new()
	area.mesh = _plane
	area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(area)


func tint(color: Color, warded: bool) -> void:
	_material.render_priority = 0
	_material.set_shader_parameter("trap", true)
	_material.set_shader_parameter("warded", warded)
	_material.set_shader_parameter("ink", color)
	_material.set_shader_parameter("light_edge", Color.WHITE)


func fit_floor(room: Room, halo: PlaneMesh = null, goal: PlaneMesh = null) -> void:
	if room:
		var blocks := PackedVector4Array()
		for rect in room.obstacles():
			blocks.append(Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y))
		assert(blocks.size() <= MAX_BLOCKS)
		_material.set_shader_parameter("half_room", room.bounds.size * 0.5)
		_material.set_shader_parameter("block_count", blocks.size())
		blocks.resize(MAX_BLOCKS)
		_material.set_shader_parameter("blocks", blocks)
	var hall := room.hall if room else null
	var stairs := hall != null and not hall.treads.is_empty()
	var raised := stairs or (hall != null and not hall.crossing.is_empty())
	for plane: PlaneMesh in [_plane, halo, goal]:
		if not plane:
			continue
		var divisions := 63 if plane == _plane else 15
		plane.subdivide_width = divisions if raised or (plane == _plane and hall and hall.bridge) else 0
		plane.subdivide_depth = plane.subdivide_width
		var surface := plane.material as ShaderMaterial
		preload("res://art/cloister.gd").fit_crossing(surface, hall)
		surface.set_shader_parameter("gradient", Hall.RISE / Hall.RUN)
		if not stairs:
			surface.set_shader_parameter("landing_height", 0.0)
			continue
		var top := hall.treads[-1]
		var p := top.get_center()
		surface.set_shader_parameter("landing", Vector4(p.x, p.z, top.size.x * 0.5, top.size.z * 0.5))
		surface.set_shader_parameter("landing_height", top.end.y)


func preview_wall(center: Vector2, axis: Vector2) -> void:
	_material.set_shader_parameter("balcony", Room.Bridge.upper(center))
	center = Room.Bridge.flat(center)
	position = Vector3(center.x, 0.035, center.y)
	rotation.y = -axis.angle()
	var extent := Vector2(Magic.WALL_HALF_DEPTH, Magic.WALL_HALF_WIDTH)
	if _plane.size != extent * 2:
		_plane.size = extent * 2
		_material.set_shader_parameter("wall_half", extent)
		_material.set_shader_parameter("wall_margin", Room.RADIUS)
		_material.set_shader_parameter("ink", Color("ff782e"))
		_material.set_shader_parameter("light_edge", Color("ffedc4"))
	_material.set_shader_parameter("attacker", center)


func update_area(center: Vector2, radius: float, inner: float, line: bool, end: Vector2,
		charge: float, height: float, attacker := Vector2.ZERO, delayed := false,
		safe_flank := Vector2.ZERO) -> void:
	_material.set_shader_parameter("safe_flank", safe_flank)
	_material.set_shader_parameter("attacker", attacker)
	_material.set_shader_parameter("delayed", delayed)
	var span := end - center if line else Vector2.ZERO
	var middle := center + span * 0.5
	_material.set_shader_parameter("balcony", Room.Bridge.upper(center))
	middle = Room.Bridge.flat(middle)
	position = Vector3(middle.x, height + (0.12 if height > 0 else 0.025), middle.y)
	rotation.y = -span.angle()
	var length := span.length()
	var size := Vector2(length + 2.0 * radius, 2.0 * radius)
	if _plane.size != size:
		_plane.size = size
	_material.set_shader_parameter("radius", radius)
	_material.set_shader_parameter("inner_radius", inner)
	_material.set_shader_parameter("half_length", length * 0.5)
	_material.set_shader_parameter("charge", charge)
