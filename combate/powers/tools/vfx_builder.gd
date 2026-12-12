extends SceneTree
## Utilidades comunes de los constructores de habilidades (build_*.gd): crean
## nodos con dueño, guardan cada material y cada ParticleProcessMaterial como .tres
## propio (editable por separado) y montan pistas de animación sin rebotes.

const SH := "res://powers/shared/shaders/"
const TX := "res://powers/shared/textures/"
const MS := "res://powers/shared/meshes/"

var fx_root: Node3D
var dir := ""        ## carpeta de la habilidad (termina en /)


func _pack(scene_file: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(fx_root)
	assert(err == OK)
	print("guardar escena: ", ResourceSaver.save(ps, dir + scene_file))
	fx_root.free()


func _save(res: Resource, path: String) -> Resource:
	var e := ResourceSaver.save(res, path)
	if e != OK:
		push_error("no se pudo guardar " + path)
	res.take_over_path(path)
	return res


func _add(parent: Node, n: Node, nm: String) -> Node:
	n.name = nm
	parent.add_child(n)
	n.owner = fx_root
	return n


func _shared_mesh(file: String) -> Mesh:
	var path := MS + file.get_basename() + ".res"
	var inst := (load(MS + file) as PackedScene).instantiate()
	var mi := inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := mi.mesh.duplicate() as Mesh
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, null)
	inst.free()
	return _save(mesh, path)


func _mat(shader: String, nm: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SH + shader)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return _save(m, dir + "materials/" + nm + ".tres")


func _grad(stops: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var o := PackedFloat32Array()
	var c := PackedColorArray()
	for s in stops:
		o.append(s[0])
		c.append(s[1])
	g.offsets = o
	g.colors = c
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _curve(pts: Array) -> CurveTexture:
	var cv := Curve.new()
	for p in pts:
		cv.add_point(Vector2(p[0], p[1]))
	var t := CurveTexture.new()
	t.curve = cv
	return t


func _particles(parent: Node, nm: String, pm: ParticleProcessMaterial, draw_mat: Material,
		amount: int, life: float, quad := 1.0) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = life
	gp.process_material = _save(pm, dir + "particles/" + nm.to_snake_case() + ".tres")
	var q := QuadMesh.new()
	q.size = Vector2(quad, quad)
	q.material = draw_mat
	gp.draw_pass_1 = q
	gp.emitting = false
	gp.one_shot = true
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 7, 10))
	return _add(parent, gp, nm)


func _mesh(parent: Node, nm: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return _add(parent, mi, nm)


func _plane(size: float) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(size, size)
	return p


func _light(parent: Node, nm: String, color: Color, rng: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = rng
	l.omni_attenuation = 1.6
	l.light_specular = 0.3
	l.visible = false
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.position = pos
	return _add(parent, l, nm)


func _track(a: Animation, path: String, keys: Array, smooth := true) -> void:
	# Interpolación lineal con curva de transición por clave (sin el rebote de la
	# cúbica, que da escalas y erosiones negativas). Transición por defecto:
	# entrada/salida suave (-2); con smooth = false, lineal (ondas de choque).
	var i := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(i, NodePath(path))
	a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
	for k in keys:
		a.track_insert_key(i, k[0], k[1], k[2] if k.size() > 2 else (-2.0 if smooth else 1.0))


