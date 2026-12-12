extends SceneTree
## Construye powers/ceniza/erupcion_brasas/erupcion_brasas.tscn con todos sus
## materiales y partículas como recursos .tres separados (editables uno a uno).
## Uso: godot --headless -s res://powers/tools/build_erupcion.gd
## Después la escena se edita en el editor; volver a ejecutar esto la regenera.

const DIR := "res://powers/ceniza/erupcion_brasas/"
const SH := "res://powers/shared/shaders/"
const TX := "res://powers/shared/textures/"
const MS := "res://powers/shared/meshes/"
const R := 0.62      # suelta
const E := 0.80      # erupción
const END := 3.4

var fx_root: Node3D
var noise: Texture2D
var cells: Texture2D
var ramp: GradientTexture1D


func _init() -> void:
	noise = load(TX + "noise_fbm.png")
	cells = load(TX + "noise_cells.png")
	ramp = _save(_brasa_ramp(), "res://powers/ceniza/brasa_ramp.tres")
	fx_root = Node3D.new()
	fx_root.name = "ErupcionBrasas"
	fx_root.set_script(load(DIR + "erupcion_brasas.gd"))
	_build()
	var ps := PackedScene.new()
	var err := ps.pack(fx_root)
	assert(err == OK)
	print("guardar escena: ", ResourceSaver.save(ps, DIR + "erupcion_brasas.tscn"))
	fx_root.free()
	quit()


# --- utilidades ------------------------------------------------------------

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


func _brasa_ramp() -> GradientTexture1D:
	# cuerpo negro: negro → rojo profundo → naranja → amarillo → blanco cálido
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.68, 0.88, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0), Color(0.32, 0.02, 0.0), Color(0.92, 0.16, 0.02),
		Color(1.0, 0.45, 0.07), Color(1.0, 0.7, 0.26), Color(1.0, 0.9, 0.66)])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 128
	return t


func _mat(shader: String, nm: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SH + shader)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return _save(m, DIR + "materials/" + nm + ".tres")


func _fire(nm: String, params: Dictionary) -> ShaderMaterial:
	var p := {"noise_tex": noise, "ramp": ramp}
	p.merge(params, true)
	return _mat("vfx_fire.gdshader", nm, p)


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
	gp.process_material = _save(pm, DIR + "particles/" + nm.to_snake_case() + ".tres")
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


# --- escena ----------------------------------------------------------------

func _build() -> void:
	var ember_tex: Texture2D = load(TX + "ember.png")
	var smoke_tex: Texture2D = load(TX + "smoke.png")
	var tongues := _shared_mesh("vortex_tongues.glb")
	var core_mesh := _shared_mesh("vortex_core.glb")
	var horns := _shared_mesh("flame_horns.glb")
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 28
	sphere.rings = 14
	sphere = _save(sphere, DIR + "orb_sphere.tres")

	var glow_mat := func(nm: String, stretch: float, inten: float) -> ShaderMaterial:
		return _mat("vfx_particle_glow.gdshader", nm, {"sprite": ember_tex, "stretch": stretch, "intensity": inten})

	# ---------- CARGA (sigue a la mano) ----------
	var charge := _add(fx_root, Node3D.new(), "Charge") as Node3D
	charge.top_level = true
	var orb := _mesh(charge, "Orb", sphere, _mat("vfx_energy_core.gdshader", "core_orb",
		{"noise_tex": noise, "ramp": ramp, "intensity": 1.0, "boil": 0.16}))
	orb.scale = Vector3.ZERO
	var haze := _mesh(charge, "Haze", sphere, _mat("vfx_heat_haze.gdshader", "heat_haze",
		{"noise_tex": noise, "strength": 0.03}))
	haze.scale = Vector3.ZERO
	haze.sorting_offset = -2.0
	var spin := _add(charge, Node3D.new(), "Spin")
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.15, 1.0))
	wc.add_point(Vector2(1.0, 0.0))
	var ribbon_mat := _fire("spiral_ribbon", {"intensity": 2.6, "opacity": 0.5, "noise_scale": Vector2(1.0, 2.0),
		"flow": Vector2(0.0, 2.2), "warp": 0.15, "base_fade": 0.02, "tip_fade": 0.6, "displace": 0.0,
		"rim_soft": 0.0, "heat_gain": 1.6})
	for i in 3:
		var rt := RibbonTrail.new()
		rt.material = ribbon_mat
		rt.width = 0.11
		rt.lifetime = 0.22
		rt.max_points = 18
		rt.width_curve = wc
		_add(spin, rt, "Ribbon%d" % i)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = 0.6
	pm.gravity = Vector3.ZERO
	pm.radial_accel_min = -14.0
	pm.radial_accel_max = -9.0
	pm.tangential_accel_min = 2.0
	pm.tangential_accel_max = 5.0
	pm.particle_flag_align_y = true
	pm.scale_min = 0.025
	pm.scale_max = 0.05
	pm.scale_curve = _curve([[0.0, 0.2], [0.3, 1.0], [1.0, 0.5]])
	pm.color_ramp = _grad([[0.0, Color(1.0, 0.3, 0.05, 0.0)], [0.25, Color(1.0, 0.45, 0.1, 1.0)],
		[1.0, Color(1.0, 0.9, 0.7, 1.0)]])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.12
	var ine := _particles(charge, "InEmbers", pm, glow_mat.call("ember_streak", 2.5, 2.2), 40, 0.42)
	ine.one_shot = false
	ine.local_coords = true
	_light(charge, "Light", Color(1.0, 0.5, 0.18), 3.2, Vector3.ZERO)

	# brillo en el suelo bajo Ceniza mientras carga
	var cg := _mesh(fx_root, "CasterGlow", _plane(3.2), _mat("vfx_scorch.gdshader", "caster_glow",
		{"cells_tex": cells, "noise_tex": noise, "ramp": ramp, "spread": 0.0, "heat": 0.9,
		"char_amount": 0.3, "intensity": 1.6, "crack_scale": 3.0}))
	cg.position = Vector3(0, 0.018, 0)

	# ---------- SUELTA: torbellino ----------
	var rel := _add(fx_root, Node3D.new(), "Release") as Node3D
	rel.position = Vector3(0.12, 1.42, -0.45)
	var ring := _mesh(rel, "Ring", _plane(1.0), _mat("vfx_shockwave.gdshader", "release_ring",
		{"noise_tex": noise, "ramp": ramp, "intensity": 1.4, "thickness": 0.3, "tiling": Vector2(5.0, 1.5)}))
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.scale = Vector3.ZERO
	var vortex := _add(rel, Node3D.new(), "Vortex") as Node3D
	vortex.rotation_degrees = Vector3(-13, 0, 0)
	vortex.scale = Vector3(0.35, 0.35, 1.0)
	_mesh(vortex, "Tongues", tongues, _fire("vortex_tongues", {"grow": 0.0, "intensity": 1.0, "heat_gain": 1.0, "opacity": 0.75,
		"noise_scale": Vector2(0.8, 1.5), "flow": Vector2(0.3, -1.8), "warp": 0.45, "displace": 0.12,
		"base_fade": 0.05, "tip_fade": 0.4}))
	_mesh(vortex, "Core", core_mesh, _fire("vortex_core", {"grow": 0.0, "intensity": 1.25, "opacity": 0.4,
		"across_fade": 0.0, "noise_scale": Vector2(2.0, 3.0), "flow": Vector2(0.6, -2.4), "warp": 0.2,
		"displace": 0.05, "heat_gain": 1.3, "base_fade": 0.03, "tip_fade": 0.5, "rim_soft": 0.8}))
	pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 13.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 15.0
	pm.damping_min = 3.0
	pm.damping_max = 6.0
	pm.gravity = Vector3(0, -2.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15
	pm.particle_flag_align_y = true
	pm.scale_min = 0.018
	pm.scale_max = 0.04
	pm.color_ramp = _grad([[0.0, Color(1.0, 0.95, 0.8, 1.0)], [0.4, Color(1.0, 0.55, 0.12, 1.0)],
		[1.0, Color(0.8, 0.1, 0.0, 0.0)]])
	var st := _particles(vortex, "Streaks", pm, glow_mat.call("spark_streak", 6.0, 2.6), 34, 0.5)
	st.explosiveness = 0.85
	st.local_coords = false
	_light(rel, "Flash", Color(1.0, 0.62, 0.3), 6.0, Vector3(0, 0, -0.6))

	# ---------- ERUPCIÓN delante ----------
	var er := _add(fx_root, Node3D.new(), "Erupt") as Node3D
	er.position = Vector3(0, 0, -3.5)
	var hm := _mesh(er, "Horns", horns, _fire("flame_horns", {"grow": 0.0, "intensity": 1.25, "opacity": 0.75,
		"across_fade": 0.0, "noise_scale": Vector2(2.0, 1.3), "flow": Vector2(0.05, -1.4), "warp": 0.3,
		"displace": 0.1, "base_fade": 0.04, "tip_fade": 0.45}))
	hm.scale = Vector3(0.6, 0.0, 0.6)
	var col := _mesh(er, "Column", core_mesh, _fire("column", {"grow": 0.0, "intensity": 1.0, "opacity": 0.45,
		"across_fade": 0.0, "noise_scale": Vector2(2.0, 1.6), "flow": Vector2(0.3, -2.0), "warp": 0.35,
		"displace": 0.1, "heat_gain": 1.2, "base_fade": 0.02, "tip_fade": 0.55, "rim_soft": 0.8}))
	col.rotation_degrees = Vector3(90, 0, 0)
	col.scale = Vector3(1.5, 1.5, 0.0)
	var gr := _mesh(er, "GroundRing", _plane(1.0), _mat("vfx_shockwave.gdshader", "ground_ring",
		{"noise_tex": noise, "ramp": ramp, "intensity": 1.3, "thickness": 0.25, "tiling": Vector2(9.0, 1.2)}))
	gr.position.y = 0.04
	gr.scale = Vector3.ZERO
	var sc := _mesh(er, "Scorch", _plane(5.0), _mat("vfx_scorch.gdshader", "scorch",
		{"cells_tex": cells, "noise_tex": noise, "ramp": ramp, "spread": 0.0, "heat": 1.0,
		"char_amount": 0.7, "intensity": 2.2, "crack_scale": 2.4}))
	sc.position.y = 0.022
	# chispas: estallido balístico con gravedad
	pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 48.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = 0.3
	pm.damping_max = 1.2
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.5
	pm.particle_flag_align_y = true
	pm.scale_min = 0.016
	pm.scale_max = 0.04
	pm.scale_curve = _curve([[0.0, 1.0], [0.7, 0.8], [1.0, 0.0]])
	pm.color_ramp = _grad([[0.0, Color(1.0, 0.95, 0.8, 1.0)], [0.3, Color(1.0, 0.6, 0.15, 1.0)],
		[0.75, Color(0.95, 0.22, 0.02, 1.0)], [1.0, Color(0.5, 0.05, 0.0, 0.0)]])
	var sp := _particles(er, "Sparks", pm, glow_mat.call("spark_burst", 4.0, 2.4), 70, 1.2)
	sp.explosiveness = 0.92
	sp.randomness = 0.5
	sp.local_coords = false
	# brasas que flotan y se apagan con turbulencia
	pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.3
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.7, 0)
	pm.damping_min = 0.2
	pm.damping_max = 0.6
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 2.2
	pm.turbulence_influence_min = 0.08
	pm.turbulence_influence_max = 0.2
	pm.scale_min = 0.012
	pm.scale_max = 0.032
	pm.scale_curve = _curve([[0.0, 0.3], [0.15, 1.0], [1.0, 0.0]])
	pm.color_ramp = _grad([[0.0, Color(1.0, 0.85, 0.5, 1.0)], [0.35, Color(1.0, 0.42, 0.06, 1.0)],
		[0.8, Color(0.7, 0.08, 0.0, 0.8)], [1.0, Color(0.2, 0.0, 0.0, 0.0)]])
	var em := _particles(er, "Embers", pm, glow_mat.call("ember_float", 0.8, 2.0), 54, 2.6)
	em.explosiveness = 0.35
	em.randomness = 0.6
	em.local_coords = false
	em.position.y = 0.4
	# humo/ceniza iluminado desde abajo
	pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.8
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, 0.35, 0)
	pm.damping_min = 0.4
	pm.damping_max = 0.8
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 1.1
	pm.scale_max = 1.9
	pm.scale_curve = _curve([[0.0, 0.45], [1.0, 1.0]])
	pm.color_ramp = _grad([[0.0, Color(1, 1, 1, 0.0)], [0.12, Color(1, 1, 1, 0.9)], [0.6, Color(1, 1, 1, 0.55)],
		[1.0, Color(1, 1, 1, 0.0)]])
	var sm := _particles(er, "Smoke", pm, _mat("vfx_smoke.gdshader", "smoke",
		{"sprite": smoke_tex, "noise_tex": noise, "density": 0.75}), 16, 2.6)
	sm.explosiveness = 0.55
	sm.randomness = 0.4
	sm.local_coords = false
	sm.position.y = 0.6
	sm.sorting_offset = -1.0
	_light(er, "Light", Color(1.0, 0.5, 0.16), 7.0, Vector3(0, 1.0, 0))

	# ---------- sonido ----------
	for s in [["ChargeSfx", "charge"], ["BlastSfx", "blast"], ["EruptSfx", "erupt"]]:
		var a := AudioStreamPlayer3D.new()
		var path: String = DIR + "audio/" + s[1] + ".wav"
		if ResourceLoader.exists(path):
			a.stream = load(path)
		a.unit_size = 6.0
		a.bus = &"Master"
		_add(fx_root, a, s[0])
	(fx_root.get_node("EruptSfx") as Node3D).position = Vector3(0, 0.5, -3.5)

	_build_anim()


# --- línea de tiempo -------------------------------------------------------

func _track(a: Animation, path: String, keys: Array, smooth := true) -> void:
	# Interpolación lineal con curva de transición por clave (sin el rebote de la
	# cúbica, que da escalas y erosiones negativas). Transición por defecto:
	# entrada/salida suave (-2); con smooth = false, lineal (ondas de choque).
	var i := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(i, NodePath(path))
	a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
	for k in keys:
		a.track_insert_key(i, k[0], k[1], k[2] if k.size() > 2 else (-2.0 if smooth else 1.0))


func _build_anim() -> void:
	var a := Animation.new()
	a.length = END
	var mi := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(mi, NodePath("."))
	a.track_insert_key(mi, 0.0, {"method": &"_charge_begin", "args": []})
	a.track_insert_key(mi, R, {"method": &"_release", "args": []})
	a.track_insert_key(mi, E, {"method": &"_erupt", "args": []})
	const SP := ":material_override:shader_parameter/"
	# carga
	_track(a, "Charge/Orb:scale", [[0.0, Vector3.ZERO], [0.3, Vector3.ONE * 0.13], [0.56, Vector3.ONE * 0.21],
		[R, Vector3.ONE * 0.07], [R + 0.05, Vector3.ZERO]])
	_track(a, "Charge/Orb" + SP + "pulse", [[0.0, 0.0], [0.5, 1.0], [R, 1.0]])
	_track(a, "Charge/Orb" + SP + "collapse", [[0.0, 0.0], [0.54, 0.0], [R, 1.0]])
	_track(a, "Charge/Haze:scale", [[0.0, Vector3.ZERO], [0.45, Vector3.ONE * 0.42], [R + 0.1, Vector3.ONE * 0.6],
		[R + 0.3, Vector3.ZERO]])
	_track(a, ".:charge_glow", [[0.0, 0.0], [0.5, 1.0], [R, 1.3], [R + 0.12, 0.0]])
	_track(a, "CasterGlow" + SP + "spread", [[0.0, 0.0], [R, 0.45], [R + 0.1, 0.57]])
	_track(a, "CasterGlow" + SP + "heat", [[0.0, 0.0], [0.4, 0.8], [R + 0.05, 1.0], [1.9, 0.0]])
	_track(a, "CasterGlow" + SP + "fade", [[0.0, 1.0], [2.2, 1.0], [2.8, 0.0]])
	# suelta
	_track(a, "Release/Ring:scale", [[0.0, Vector3.ZERO], [R - 0.01, Vector3.ZERO], [R, Vector3.ONE * 0.3],
		[R + 0.32, Vector3.ONE * 3.2]], false)
	_track(a, "Release/Ring" + SP + "life", [[0.0, 0.0], [R, 0.0], [R + 0.34, 1.0]], false)
	_track(a, ".:blast_glow", [[0.0, 0.0], [R - 0.01, 0.0], [R + 0.03, 1.0], [R + 0.4, 0.0]])
	_track(a, "Release/Vortex:scale", [[0.0, Vector3(0.3, 0.3, 1.0)], [R, Vector3(0.3, 0.3, 1.0)],
		[R + 0.14, Vector3(0.62, 0.62, 1.0)], [1.7, Vector3(0.78, 0.78, 1.02)]])
	for m in [["Tongues", 0.22], ["Core", 0.16]]:
		var p: String = "Release/Vortex/" + m[0] + SP
		_track(a, p + "grow", [[0.0, 0.0], [R, 0.0], [R + float(m[1]), 1.15]])
		_track(a, p + "erosion", [[0.0, 0.0], [1.05, 0.0], [1.75 if m[0] == "Tongues" else 1.45, 1.0]])
	_track(a, "Release/Vortex/Tongues" + SP + "intensity", [[0.0, 1.5], [R + 0.2, 1.5], [1.0, 1.0], [1.7, 0.8]])
	# erupción
	_track(a, "Erupt/Horns:scale", [[0.0, Vector3(0.6, 0.0, 0.6)], [E, Vector3(0.6, 0.0, 0.6)],
		[E + 0.15, Vector3(1.0, 1.3, 1.0)], [1.6, Vector3(1.12, 1.05, 1.12)], [2.5, Vector3(1.25, 0.35, 1.25)]])
	_track(a, "Erupt/Horns" + SP + "grow", [[0.0, 0.0], [E, 0.0], [E + 0.14, 1.2]])
	_track(a, "Erupt/Horns" + SP + "erosion", [[0.0, 0.0], [1.4, 0.04], [2.5, 1.0]])
	_track(a, "Erupt/Column:scale", [[0.0, Vector3(1.5, 1.5, 0.0)], [E, Vector3(1.5, 1.5, 0.0)],
		[E + 0.12, Vector3(1.7, 1.7, 0.85)], [1.5, Vector3(2.1, 2.1, 1.0)]])
	_track(a, "Erupt/Column" + SP + "grow", [[0.0, 0.0], [E, 0.0], [E + 0.1, 1.2]])
	_track(a, "Erupt/Column" + SP + "erosion", [[0.0, 0.0], [1.1, 0.05], [1.7, 1.0]])
	_track(a, "Erupt/GroundRing:scale", [[0.0, Vector3.ZERO], [E - 0.01, Vector3.ZERO], [E, Vector3.ONE * 0.6],
		[E + 0.55, Vector3.ONE * 7.0]], false)
	_track(a, "Erupt/GroundRing" + SP + "life", [[0.0, 0.0], [E, 0.0], [E + 0.55, 1.0]], false)
	_track(a, "Erupt/Scorch" + SP + "spread", [[0.0, 0.0], [E, 0.0], [E + 0.22, 0.62]])
	_track(a, "Erupt/Scorch" + SP + "heat", [[0.0, 1.0], [1.3, 1.0], [END, 0.0]])
	_track(a, "Erupt/Scorch" + SP + "fade", [[0.0, 1.0], [2.6, 1.0], [END, 0.0]])
	_track(a, ".:erupt_glow", [[0.0, 0.0], [E - 0.01, 0.0], [E + 0.04, 1.0], [1.4, 0.4], [2.6, 0.0]])
	var lib := AnimationLibrary.new()
	lib.add_animation(&"cast", a)
	var ap := AnimationPlayer.new()
	# llamadas inmediatas: la suelta y el impacto caen en su fotograma exacto
	ap.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	_add(fx_root, ap, "Anim")
	ap.add_animation_library(&"", _save(lib, DIR + "erupcion_brasas_anim.tres"))
