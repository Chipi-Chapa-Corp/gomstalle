extends RefCounted

const Gnome := preload("gnomes/gnome.gd")

var _surfaces: Array[GeometryInstance3D] = []
var _view := Vector4.ZERO


func setup(grove: Node3D) -> void:
	for branch in grove.get_children():
		if branch is Gnome:
			continue
		var surfaces := branch.find_children("*", "GeometryInstance3D", true, false)
		for surface: GeometryInstance3D in surfaces:
			var instance := surface.get_instance()
			for property in RenderingServer.instance_geometry_get_shader_parameter_list(instance):
				if property.name == &"dawn_focus":
					_surfaces.append(surface)
					break


func apply(eye: Vector3, focus: Vector3) -> void:
	_sync(Vector4(focus.x, focus.y, focus.z, eye.distance_to(focus)))


func reset() -> void:
	_sync(Vector4.ZERO)


func _sync(view: Vector4) -> void:
	if view.is_equal_approx(_view):
		return
	_view = view
	for surface in _surfaces:
		surface.set_instance_shader_parameter(&"dawn_focus", view)
