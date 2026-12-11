extends SceneTree
## Vista previa de los GLB de assets/props en fila, con luz cálida.
var frame := 0
var out := "/tmp"

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.3, 0.34)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.47, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1, 0.78, 0.58)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-35, -40, 0)
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.45, 0.4, 0.38)
	fl.material_override = fm
	w.add_child(fl)
	var names := ["crate", "barrel", "jar", "bucket", "crate_plank_0", "crate_plank_1", "crate_plank_2", "jar_shard_0", "jar_shard_1"]
	for i in names.size():
		var s: PackedScene = load("res://assets/props/%s.glb" % names[i])
		var n := s.instantiate() as Node3D
		n.position = Vector3(-1.6 + (i % 4) * 1.05, 0.02, -0.4 if i < 4 else 0.7)
		if i >= 4:
			n.position.x = -1.6 + (i - 4) * 0.65
			n.position.y = 0.04
			n.rotation_degrees.y = 25
		w.add_child(n)
	var cam := Camera3D.new()
	cam.fov = 38
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 3.4), Vector3(0, 0.3, 0))

func _process(_d: float) -> bool:
	frame += 1
	if frame == 8:
		root.get_texture().get_image().save_png(out + "/props.png")
		return true
	return false
