extends "res://powers/tools/vfx_builder.gd"
## Construye powers/nico/pulso_prismatico/pulso_prismatico.tscn (Nico).
## Uso: godot --headless -s res://powers/tools/build_pulso.gd

const DIR := "res://powers/nico/pulso_prismatico/"
const R := 0.38      # suelta
const I := 0.48      # impacto
const END := 1.5

var ramp: GradientTexture1D


func _init() -> void:
	dir = DIR
	ramp = _save(_pulso_ramp(), "res://powers/nico/pulso_ramp.tres")
	fx_root = Node3D.new()
	fx_root.name = "PulsoPrismatico"
	fx_root.set_script(load(DIR + "pulso_prismatico.gd"))
	_build()
	_pack("pulso_prismatico.tscn")
	quit()


func _pulso_ramp() -> GradientTexture1D:
	# azul profundo → azul eléctrico → cian → cian blanquecino → blanco
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.58, 0.82, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.14), Color(0.08, 0.3, 0.95), Color(0.18, 0.8, 1.0),
		Color(0.7, 0.96, 1.0), Color(1.0, 1.0, 1.0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 128
	return t


func _frame_mat(nm: String, p: Dictionary) -> ShaderMaterial:
	var d := {"ramp": ramp}
	d.merge(p, true)
	return _mat("vfx_hex_frame.gdshader", nm, d)


func _build() -> void:
	var spark_tex: Texture2D = load(TX + "ember.png")
	var frame := _shared_mesh("hex_frame.glb")
	var shard := _shared_mesh("crystal_shard.glb")
	var lance_mesh := _shared_mesh("lance.glb")
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	sphere = _save(sphere, DIR + "core_sphere.tres")
	var glow := func(nm: String, stretch: float, inten: float) -> ShaderMaterial:
		return _mat("vfx_particle_glow.gdshader", nm, {"sprite": spark_tex, "stretch": stretch, "intensity": inten})
	var cyan_ramp := func() -> GradientTexture1D:
		return _grad([[0.0, Color(1, 1, 1, 1)], [0.35, Color(0.55, 0.92, 1.0, 1)], [1.0, Color(0.1, 0.35, 1.0, 0.0)]])

	# ---------- CARGA ----------
	var charge := _add(fx_root, Node3D.new(), "Charge") as Node3D
	charge.top_level = true
	var fa := _mesh(charge, "FrameA", frame, _frame_mat("frame_a", {"build": 0.0, "intensity": 2.0}))
	fa.position = Vector3(0, 0, -0.1)
	fa.scale = Vector3.ONE * 0.2
	var fb := _mesh(charge, "FrameB", frame, _frame_mat("frame_b", {"build": 0.0, "intensity": 1.6, "segments": 12.0, "gap": 0.2}))
	fb.position = Vector3(0, 0, -0.17)
	fb.scale = Vector3.ONE * 0.32
	var core := _mesh(charge, "Core", sphere, _mat("vfx_energy_core.gdshader", "pulse_core",
		{"noise_tex": load(TX + "noise_fbm.png"), "ramp": ramp, "intensity": 1.6, "boil": 0.05}))
	core.position = Vector3(0, 0, -0.06)
	core.scale = Vector3.ZERO
	var sh := _add(charge, Node3D.new(), "Shards")
	var shard_mat := _mat("vfx_crystal.gdshader", "shard_orbit", {"ramp": ramp, "intensity": 1.8})
	for i in 6:
		var s := _mesh(sh, "Shard%d" % i, shard, shard_mat)
		s.scale = Vector3.ONE * (0.1 if i % 2 == 0 else 0.075)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = 0.55
	pm.gravity = Vector3.ZERO
	pm.radial_accel_min = -22.0
	pm.radial_accel_max = -16.0
	pm.particle_flag_align_y = true
	pm.scale_min = 0.012
	pm.scale_max = 0.026
	pm.color_ramp = _grad([[0.0, Color(0.3, 0.7, 1.0, 0.0)], [0.3, Color(0.5, 0.9, 1.0, 1.0)], [1.0, Color(1, 1, 1, 1)]])
	var ins := _particles(charge, "InSparks", pm, glow.call("in_spark", 3.5, 2.4), 30, 0.3)
	ins.one_shot = false
	ins.local_coords = true
	_light(charge, "Light", Color(0.4, 0.85, 1.0), 2.8, Vector3(0, 0, -0.1))

	# ---------- SUELTA: lanza ----------
	var rel := _add(fx_root, Node3D.new(), "Release") as Node3D
	rel.position = Vector3(0.12, 1.45, -0.5)
	var muz := _mesh(rel, "Muzzle", frame, _frame_mat("muzzle", {"intensity": 2.4, "segments": 6.0, "gap": 0.04}))
	muz.scale = Vector3.ZERO
	var ln := _mesh(rel, "Lance", lance_mesh, _mat("vfx_lance.gdshader", "lance", {"ramp": ramp, "extend": 0.0, "intensity": 2.2}))
	ln.scale = Vector3(1, 1, 3)
	pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 5.0
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 24.0
	pm.damping_min = 10.0
	pm.damping_max = 18.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	pm.scale_min = 0.012
	pm.scale_max = 0.03
	pm.color_ramp = cyan_ramp.call()
	var st := _particles(rel, "Streaks", pm, glow.call("streak", 8.0, 2.6), 26, 0.35)
	st.explosiveness = 0.9
	st.local_coords = false
	_light(rel, "Flash", Color(0.55, 0.9, 1.0), 5.0, Vector3.ZERO)

	# cintas en hélice (las coloca el script)
	var rb := _add(fx_root, Node3D.new(), "Ribbons")
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 1.0))
	wc.add_point(Vector2(1.0, 0.0))
	var ribbon_mat := _mat("vfx_lance.gdshader", "ribbon", {"ramp": ramp, "intensity": 1.8, "chevrons": 4.0,
		"speed": 3.0, "length_m": 1.0})
	for i in 3:
		var rt := RibbonTrail.new()
		rt.material = ribbon_mat
		rt.width = 0.035
		rt.lifetime = 0.3
		rt.max_points = 16
		rt.min_step = 0.03
		rt.width_curve = wc
		rt.emitting = false
		_add(rb, rt, "Ribbon%d" % i)

	# ---------- IMPACTO ----------
	var hit := _add(fx_root, Node3D.new(), "Hit") as Node3D
	hit.position = Vector3(0, 0, -3.0)
	for i in 3:
		var r := _mesh(hit, "Ring%d" % i, frame, _frame_mat("ring_%d" % i, {"intensity": 2.2 - i * 0.3,
			"segments": [6.0, 18.0, 12.0][i], "gap": [0.03, 0.18, 0.1][i]}))
		r.position = Vector3(0, 1.2, 0)
		r.rotation_degrees = [Vector3(0, 0, 0), Vector3(62, 0, 18), Vector3(0, 64, -10)][i]
		r.scale = Vector3.ZERO
	var hc := _mesh(hit, "HitCore", sphere, _mat("vfx_energy_core.gdshader", "hit_core",
		{"noise_tex": load(TX + "noise_fbm.png"), "ramp": ramp, "intensity": 2.4, "boil": 0.08, "collapse": 1.0}))
	hc.position = Vector3(0, 1.2, 0)
	hc.scale = Vector3.ZERO
	# cristales que estallan y se quedan suspendidos (malla real, no sprites)
	pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15
	pm.direction = Vector3(0, 0.3, 1)
	pm.spread = 180.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 8.5
	pm.damping_min = 7.0
	pm.damping_max = 11.0
	pm.gravity = Vector3(0, -1.2, 0)
	pm.particle_flag_align_y = true
	pm.scale_min = 0.05
	pm.scale_max = 0.12
	pm.scale_curve = _curve([[0.0, 1.0], [0.7, 0.9], [1.0, 0.0]])
	pm.color_ramp = _grad([[0.0, Color(1, 1, 1, 1)], [0.2, Color(0.7, 0.95, 1.0, 1)], [0.75, Color(0.3, 0.7, 1.0, 0.8)],
		[1.0, Color(0.1, 0.3, 1.0, 0.0)]])
	var sb := GPUParticles3D.new()
	sb.amount = 24
	sb.lifetime = 1.0
	sb.one_shot = true
	sb.emitting = false
	sb.explosiveness = 1.0
	sb.randomness = 0.4
	sb.local_coords = false
	sb.process_material = _save(pm, DIR + "particles/shard_burst.tres")
	var sm := shard.duplicate() as Mesh
	sm.surface_set_material(0, _mat("vfx_crystal.gdshader", "shard_burst", {"ramp": ramp, "intensity": 2.0}))
	sb.draw_pass_1 = _save(sm, DIR + "shard_burst_mesh.tres")
	sb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
	sb.position = Vector3(0, 1.2, 0)
	_add(hit, sb, "ShardBurst")
	pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.1
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 180.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 15.0
	pm.damping_min = 14.0
	pm.damping_max = 22.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	pm.scale_min = 0.012
	pm.scale_max = 0.028
	pm.color_ramp = cyan_ramp.call()
	var spk := _particles(hit, "Sparks", pm, glow.call("hit_spark", 6.0, 2.6), 36, 0.42)
	spk.explosiveness = 1.0
	spk.local_coords = false
	spk.position = Vector3(0, 1.2, 0)
	var gr := _mesh(hit, "Grid", _plane(3.6), _mat("vfx_hex_grid.gdshader", "ground_grid",
		{"ramp": ramp, "wave": 0.0, "fade": 0.0, "intensity": 1.4}))
	gr.position.y = 0.02
	_light(hit, "Light", Color(0.45, 0.85, 1.0), 6.0, Vector3(0, 1.2, 0))

	# ---------- sonido ----------
	for s in [["ChargeSfx", "charge", charge], ["ReleaseSfx", "release", rel], ["ImpactSfx", "impact", hit]]:
		var a := AudioStreamPlayer3D.new()
		var path: String = DIR + "audio/" + s[1] + ".wav"
		if ResourceLoader.exists(path):
			a.stream = load(path)
		a.unit_size = 6.0
		_add(fx_root, a, s[0])
	(fx_root.get_node("ImpactSfx") as Node3D).position = Vector3(0, 1.2, -3.0)
	_build_anim()


func _build_anim() -> void:
	var a := Animation.new()
	a.length = END
	var mi := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(mi, NodePath("."))
	a.track_insert_key(mi, 0.0, {"method": &"_charge_begin", "args": []})
	a.track_insert_key(mi, R, {"method": &"_release", "args": []})
	a.track_insert_key(mi, I, {"method": &"_impact", "args": []})
	const SP := ":material_override:shader_parameter/"
	# carga: los marcos se ensamblan pieza a pieza
	_track(a, "Charge/FrameA" + SP + "build", [[0.0, 0.0], [0.02, 0.0], [0.28, 1.0]], false)
	_track(a, "Charge/FrameB" + SP + "build", [[0.0, 0.0], [0.1, 0.0], [0.34, 1.0]], false)
	_track(a, "Charge/FrameA" + SP + "life", [[0.0, 0.0], [R, 0.0], [R + 0.12, 1.0]], false)
	_track(a, "Charge/FrameB" + SP + "life", [[0.0, 0.0], [R, 0.0], [R + 0.1, 1.0]], false)
	_track(a, "Charge/FrameA:scale", [[0.0, Vector3.ONE * 0.2], [R, Vector3.ONE * 0.2], [R + 0.12, Vector3.ONE * 0.7, 0.4]])
	_track(a, "Charge/FrameB:scale", [[0.0, Vector3.ONE * 0.32], [R, Vector3.ONE * 0.32], [R + 0.1, Vector3.ONE * 0.95, 0.4]])
	_track(a, "Charge/Core:scale", [[0.0, Vector3.ZERO], [0.25, Vector3.ONE * 0.045], [R - 0.02, Vector3.ONE * 0.075],
		[R + 0.04, Vector3.ZERO]])
	_track(a, ".:charge_glow", [[0.0, 0.0], [0.25, 0.8], [R, 1.3], [R + 0.08, 0.0]])
	# suelta
	_track(a, "Release/Muzzle:scale", [[0.0, Vector3.ZERO], [R - 0.01, Vector3.ZERO], [R, Vector3.ONE * 0.25],
		[R + 0.18, Vector3.ONE * 0.75, 0.4]])
	_track(a, "Release/Muzzle" + SP + "life", [[0.0, 0.0], [R, 0.0], [R + 0.2, 1.0]], false)
	_track(a, "Release/Lance" + SP + "extend", [[0.0, 0.0], [R, 0.0], [I, 1.0]], false)
	_track(a, "Release/Lance" + SP + "fade", [[0.0, 0.0], [I + 0.08, 0.0], [0.95, 1.0]])
	_track(a, ".:blast_glow", [[0.0, 0.0], [R - 0.01, 0.0], [R + 0.02, 1.0], [R + 0.25, 0.0]])
	# impacto: anillos escalonados, núcleo que estalla, rejilla en el suelo
	for i in 3:
		var t0 := I + 0.04 * i
		_track(a, "Hit/Ring%d:scale" % i, [[0.0, Vector3.ZERO], [t0 - 0.01, Vector3.ZERO], [t0, Vector3.ONE * 0.2],
			[t0 + 0.34, Vector3.ONE * (1.35 - i * 0.2), 0.35]])
		_track(a, "Hit/Ring%d" % i + SP + "life", [[0.0, 0.0], [t0, 0.0], [t0 + 0.36, 1.0]], false)
	_track(a, "Hit/HitCore:scale", [[0.0, Vector3.ZERO], [I, Vector3.ZERO], [I + 0.04, Vector3.ONE * 0.3, 0.4],
		[I + 0.18, Vector3.ZERO]])
	_track(a, ".:hit_glow", [[0.0, 0.0], [I - 0.01, 0.0], [I + 0.03, 1.0], [I + 0.45, 0.0]])
	_track(a, "Hit/Grid" + SP + "wave", [[0.0, 0.0], [I, 0.0], [I + 0.55, 1.1, 0.5]])
	_track(a, "Hit/Grid" + SP + "fade", [[0.0, 0.0], [I - 0.01, 0.0], [I, 1.0], [0.9, 1.0], [END, 0.0]])
	var lib := AnimationLibrary.new()
	lib.add_animation(&"cast", a)
	var ap := AnimationPlayer.new()
	ap.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	_add(fx_root, ap, "Anim")
	ap.add_animation_library(&"", _save(lib, DIR + "pulso_prismatico_anim.tres"))
