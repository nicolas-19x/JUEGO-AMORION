extends SceneTree
## Sonda de capacidades del renderizador Compatibility para VFX.
var frame := 0
func _initialize() -> void:
	var w := Node3D.new(); root.add_child(w)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.15, 0.16, 0.2)
	env.glow_enabled = true; env.glow_intensity = 0.8; env.glow_hdr_threshold = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env; w.add_child(we)
	var cam := Camera3D.new(); w.add_child(cam); cam.look_at_from_position(Vector3(0, 2, 7), Vector3(0, 1, 0))
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); fl.mesh = pm; w.add_child(fl)
	var cube := MeshInstance3D.new(); cube.mesh = BoxMesh.new(); cube.position = Vector3(0, 1, -2); w.add_child(cube)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); w.add_child(sun)
	# 1) GPUParticles3D con estela RibbonTrailMesh
	for k in 2:
		var p := GPUParticles3D.new()
		p.amount = 24; p.lifetime = 1.2; p.trail_enabled = true; p.trail_lifetime = 0.3
		var pmat := ParticleProcessMaterial.new()
		pmat.direction = Vector3.UP; pmat.spread = 40; pmat.initial_velocity_min = 3; pmat.initial_velocity_max = 5
		pmat.gravity = Vector3(0, -5, 0)
		p.process_material = pmat
		var tm: Mesh = RibbonTrailMesh.new() if k == 0 else TubeTrailMesh.new()
		if k == 0: (tm as RibbonTrailMesh).size = 0.06
		else: (tm as TubeTrailMesh).radius = 0.03
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(4, 1.5, 0.3) if k == 0 else Color(0.4, 1.5, 4)
		m.use_particle_trails = true; m.vertex_color_use_as_albedo = false
		tm.surface_set_material(0, m) if tm.get_surface_count() > 0 else null
		p.draw_pass_1 = tm
		p.material_override = m
		p.position = Vector3(-2.5 + k * 1.6, 0.2, 0)
		w.add_child(p)
	# 2) distorsión por textura de pantalla + profundidad
	var s := Shader.new()
	s.code = """shader_type spatial; render_mode unshaded, cull_back;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D dep : hint_depth_texture;
void fragment(){ vec2 off = (NORMAL.xy) * 0.05; ALBEDO = texture(scr, SCREEN_UV + off).rgb * vec3(1.0,0.9,0.8);
 float d = texture(dep, SCREEN_UV).r; ALBEDO += vec3(0.0, 0.0, step(0.999, d) * 0.0); }"""
	var sm := ShaderMaterial.new(); sm.shader = s
	var sph := MeshInstance3D.new(); sph.mesh = SphereMesh.new(); sph.position = Vector3(1.2, 1, 0); sph.material_override = sm; w.add_child(sph)
	# 3) emisión HDR para glow
	var e := MeshInstance3D.new(); var tor := TorusMesh.new(); e.mesh = tor; e.position = Vector3(3, 1, 0)
	var em := StandardMaterial3D.new(); em.emission_enabled = true; em.emission = Color(1, 0.4, 0.1); em.emission_energy_multiplier = 6
	e.material_override = em; w.add_child(e)
	print("GPUParticles3D trail ok, renderer=", RenderingServer.get_current_rendering_method(), " driver=", RenderingServer.get_current_rendering_driver_name())
	print("video adapter: ", RenderingServer.get_video_adapter_name())
func _process(_d: float) -> bool:
	frame += 1
	if frame == 40:
		root.get_texture().get_image().save_png("/tmp/claude-0/x/probe.png")
		return true
	return false
