extends Node3D

const Models = preload("res://art/models.gd")
const GATES = preload("res://art/gates.glb")

var markers := PackedVector2Array()


func fissure(at: Vector2) -> void:
	name = "LightSeam"
	markers.append(at)
	_sign("Seam", at, -at.angle() - PI * 0.5, 2.0)


func shrine(at: Vector2) -> void:
	name = "StarInlay"
	markers.append(at)
	_sign("Star", at, 0.0)


func _sign(part: String, at: Vector2, angle: float, gain := 1.6) -> void:
	var light := StandardMaterial3D.new()
	light.vertex_color_use_as_albedo = true
	light.vertex_color_is_srgb = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(gain, gain, gain)
	var mark := Models.place(self, GATES, part, Vector3(at.x, 0, at.y), Basis(Vector3.UP, angle), light)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
