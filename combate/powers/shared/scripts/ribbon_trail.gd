class_name RibbonTrail
extends Node3D
## Estela 3D propia (cinta que mira a la cámara) para el renderizador
## Compatibility, donde las estelas de partículas (RibbonTrailMesh/TubeTrailMesh
## con trail_enabled) no existen. Registra la posición de este nodo cada frame y
## dibuja una cinta con UV: x = a lo ancho (0..1), y = a lo largo (0 cabeza, 1 cola).
## Se usa con cualquier material (p. ej. vfx_fire.gdshader).

@export var material: Material
@export var max_points := 18
@export var lifetime := 0.32           ## segundos que vive cada punto
@export var width := 0.16
@export var width_curve: Curve          ## ancho a lo largo (0 cabeza .. 1 cola)
@export var min_step := 0.012           ## distancia mínima entre puntos (m)
@export var emitting := true

var _pts: Array[Vector3] = []
var _ages: Array[float] = []
var _mesh := ImmediateMesh.new()
var _mi := MeshInstance3D.new()


func _ready() -> void:
	_mi.top_level = true
	_mi.mesh = _mesh
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.material_override = material
	add_child(_mi)
	_mi.global_transform = Transform3D.IDENTITY


func clear() -> void:
	_pts.clear()
	_ages.clear()
	_mesh.clear_surfaces()


func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while _ages.size() > 0 and _ages[_ages.size() - 1] > lifetime:
		_ages.pop_back()
		_pts.pop_back()
	if emitting and is_visible_in_tree():
		var p := global_position
		if _pts.is_empty() or _pts[0].distance_to(p) > min_step:
			_pts.push_front(p)
			_ages.push_front(0.0)
			if _pts.size() > max_points:
				_pts.pop_back()
				_ages.pop_back()
		else:
			_pts[0] = p
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	var n := _pts.size()
	if n < 2:
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3(0, 2, 5)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var p := _pts[i]
		var tangent: Vector3
		if i == 0:
			tangent = _pts[0] - _pts[1]
		elif i == n - 1:
			tangent = _pts[i - 1] - _pts[i]
		else:
			tangent = _pts[i - 1] - _pts[i + 1]
		var side := tangent.cross(eye - p).normalized()
		if side == Vector3.ZERO:
			side = Vector3.RIGHT
		var t := float(i) / float(n - 1)
		var life := 1.0 - clampf(_ages[i] / lifetime, 0.0, 1.0)
		var w := width * (width_curve.sample(t) if width_curve else (1.0 - t)) * (0.35 + 0.65 * life)
		var nrm := (eye - p).normalized()
		_mesh.surface_set_normal(nrm)
		_mesh.surface_set_uv(Vector2(0.0, t))
		_mesh.surface_add_vertex(p - side * w)
		_mesh.surface_set_normal(nrm)
		_mesh.surface_set_uv(Vector2(1.0, t))
		_mesh.surface_add_vertex(p + side * w)
	_mesh.surface_end()
