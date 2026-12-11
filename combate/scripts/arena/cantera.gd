extends Arena
## "La Cantera": un claro en el fondo de una cantera abandonada, a media tarde.
##
## · Terreno real con Terrain3D: suelo de tierra y grava, y paredes de roca
##   estratificada que suben en bancales (el corte típico de una cantera).
## · Un borde bajo de rocas sueltas marca el espacio de combate (las paredes
##   invisibles siguen en Arena.HALF, para los golpes contra la pared).
## · Bloques de piedra cortada, una grúa de madera y objetos rompibles.
## Texturas de roca: ambientCG (CC0), vía la demo de Terrain3D. Suelo: generado
## con tools/gen_quarry_tex.py.

const DIR := "res://assets/stages/cantera/"
const FLAT := 10.5      # radio llano antes de que empiecen los bancales
const RIM := HALF + 0.55

var terrain: Node3D
var _rock_mat: StandardMaterial3D
var _cut_mat: StandardMaterial3D


func build() -> void:
	stage = "cantera"
	Arena.planter = false
	_rng.seed = 23
	_environment_cantera()
	_terrain()
	_floor_cantera()
	_rim()
	_dressing()
	_props_cantera()


static func height_at(x: float, z: float) -> float:
	# distancia "cuadrada redondeada" al centro: el claro sigue la forma de la arena
	var d := pow(pow(absf(x), 4.0) + pow(absf(z), 4.0), 0.25)
	if d < FLAT:
		return 0.0
	var t := d - FLAT
	var h := (1.0 - exp(-t * 0.16)) * 22.0
	# bancales: tramos casi verticales y repisas llanas
	var step := 3.2
	var k := floorf(h / step)
	var f := h / step - k
	f = smoothstep(0.55, 0.95, f)
	return (k + f) * step


func _environment_cantera() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.3, 0.45, 0.68)
	sm.sky_horizon_color = Color(0.93, 0.78, 0.6)
	sm.sky_curve = 0.18
	sm.ground_bottom_color = Color(0.25, 0.2, 0.16)
	sm.ground_horizon_color = Color(0.8, 0.66, 0.52)
	sm.sun_angle_max = 12.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.ambient_light_sky_contribution = 0.8
	env.ambient_light_color = Color(0.62, 0.56, 0.5)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.7, 0.62)
	env.fog_density = 0.0045
	env.fog_sun_scatter = 0.35
	env.fog_aerial_perspective = 0.25
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 16.0
	sun.directional_shadow_split_1 = 0.3
	sun.directional_shadow_blend_splits = true
	sun.shadow_normal_bias = 1.2
	sun.rotation_degrees = Vector3(-42, 150, 0)
	add_child(sun)


func _terrain() -> void:
	if not ClassDB.class_exists("Terrain3D"):
		push_warning("Terrain3D no está disponible: cantera sin terreno")
		return
	terrain = ClassDB.instantiate("Terrain3D")
	terrain.name = "Terrain3D"
	terrain.set("free_editor_textures", false)
	add_child(terrain)
	var mat: Object = terrain.get("material")
	mat.set("world_background", 0)   # Terrain3DMaterial.NONE: nada fuera de la región
	mat.set("auto_shader_enabled", true)
	mat.call("set_shader_param", "auto_slope", 2.2)
	mat.call("set_shader_param", "blend_sharpness", 0.9)
	var assets: Object = terrain.get("assets")
	var ground: Object = ClassDB.instantiate("Terrain3DTextureAsset")
	ground.set("name", "Tierra")
	ground.set("albedo_texture", load(DIR + "dirt_alb_ht.png"))
	ground.set("normal_texture", load(DIR + "dirt_nrm_rgh.png"))
	ground.set("uv_scale", 0.28)
	ground.set("albedo_color", Color(0.92, 0.88, 0.84))
	var rock: Object = ClassDB.instantiate("Terrain3DTextureAsset")
	rock.set("name", "Roca")
	rock.set("albedo_texture", load(DIR + "rock_alb_ht.png"))
	rock.set("normal_texture", load(DIR + "rock_nrm_rgh.png"))
	rock.set("albedo_color", Color(0.85, 0.76, 0.66))
	rock.set("uv_scale", 0.12)
	# auto-shader de Terrain3D: la textura 0 va en pendientes y la 1 en lo llano
	assets.call("set_texture_asset", 0, rock)
	assets.call("set_texture_asset", 1, ground)
	# sin colisión del terreno: el combate ocurre en el llano (suelo propio)
	var col: Object = terrain.get("collision")
	if col:
		col.set("mode", 0)
	terrain.set("region_size", 128)
	var n := 128
	var img := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.08
	for i in n:
		for j in n:
			var x := float(i) - n * 0.5
			var z := float(j) - n * 0.5
			var h := height_at(x, z)
			if h > 0.0:
				h += noise.get_noise_2d(x, z) * minf(1.0, h * 0.4) * 1.1
			img.set_pixel(i, j, Color(h, 0, 0, 1))
	terrain.get("data").call("import_images", [img, null, null], Vector3(-n * 0.5, 0, -n * 0.5), 0.0, 1.0)


func _floor_cantera() -> void:
	var sb := _collider(Vector3(40, 1, 40), Vector3(0, -0.5, 0), false)
	sb.name = "Floor"
	# círculo de tiza pisoteada: lee el espacio de combate
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.23
	tm.outer_radius = 2.29
	tm.rings = 48
	ring.mesh = tm
	ring.scale = Vector3(1, 0.04, 1)
	ring.position.y = 0.012
	var chalk := _mat(Color(0.58, 0.53, 0.46), 1.0)
	ring.material_override = chalk
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# paredes invisibles en el borde (los golpes contra pared siguen igual)
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var along := Vector3(absf(side.z), 0, absf(side.x))
		var ln := HALF * 2 + 0.8
		_collider(along * ln + side.abs() * 0.4 + Vector3(0, 2.4, 0), side * (HALF + 0.2) + Vector3(0, 1.2, 0))


func _rock_material() -> StandardMaterial3D:
	if _rock_mat:
		return _rock_mat
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + "rock_alb_ht.png")
	m.albedo_color = Color(0.78, 0.7, 0.6)
	m.normal_enabled = true
	m.normal_texture = load(DIR + "rock_nrm_rgh.png")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.45
	m.uv1_triplanar_sharpness = 4.0
	m.roughness = 0.92
	_rock_mat = m
	return m


func _rock(kind: int, pos: Vector3, s: float, yaw: float, tilt := 0.0) -> Node3D:
	var r: Node3D = (load(DIR + "Rock%s.glb" % ["A", "B", "C"][kind % 3]) as PackedScene).instantiate()
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _rock_material()
	r.basis = Basis.from_euler(Vector3(tilt, yaw, tilt * 0.5)).scaled(Vector3.ONE * s)
	r.position = pos
	add_child(r)
	return r


func _rim() -> void:
	# piedras sueltas a lo largo de los cuatro lados, medio enterradas
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var along := Vector3(absf(side.z), 0, absf(side.x))
		var t := -HALF - 0.6
		var k := 0
		while t < HALF + 0.6:
			var s := _rng.randf_range(0.13, 0.2)
			var out := RIM + _rng.randf_range(0.0, 0.35) + s * 1.2
			var pos := side * out + along * t
			pos.y = -s * _rng.randf_range(1.6, 2.3)
			_rock(k, pos, s, _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))
			t += _rng.randf_range(0.75, 1.15)
			k += 1
	# rocas grandes en las esquinas, fuera del alcance de la cámara
	for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_rock(_rng.randi() % 3, c * (HALF + 2.4) + Vector3(0, -0.8, 0), _rng.randf_range(0.42, 0.55), _rng.randf() * TAU)


func _cut_material() -> StandardMaterial3D:
	if _cut_mat:
		return _cut_mat
	var m := _rock_material().duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.92, 0.86, 0.76)
	m.uv1_scale = Vector3.ONE * 0.8
	_cut_mat = m
	return m


func _dressing() -> void:
	# bloques de piedra cortada, apilados en el fondo
	var blocks := [
		[Vector3(-1.6, 0, -7.4), Vector3(2.0, 1.1, 1.2), 0.1], [Vector3(-1.4, 1.1, -7.5), Vector3(1.6, 1.0, 1.1), -0.05],
		[Vector3(0.6, 0, -7.6), Vector3(1.8, 1.2, 1.3), -0.2], [Vector3(6.8, 0, -2.0), Vector3(1.2, 1.0, 2.2), 0.3],
		[Vector3(-7.0, 0, 2.6), Vector3(1.3, 0.9, 1.9), -0.25], [Vector3(-6.9, 0.9, 2.4), Vector3(1.1, 0.8, 1.4), 0.1],
		[Vector3(7.2, 0, 3.4), Vector3(1.0, 0.7, 1.0), 0.6],
	]
	for b in blocks:
		var mi := _box(b[1], b[0] + Vector3(0, b[1].y * 0.5, 0), _cut_material())
		mi.rotation.y = b[2]
	# grúa de madera (cabria) junto a los bloques: silueta en el fondo
	var wood := _mat(Color(0.3, 0.2, 0.13), 0.85)
	var base := Vector3(2.6, 0, -7.2)
	var top := base + Vector3(0, 5.2, 0.4)
	for leg in [Vector3(-0.9, 0, -0.5), Vector3(0.9, 0, -0.5), Vector3(0, 0, 1.0)]:
		_beam(base + leg, top, 0.09, wood)
	var arm_end := top + Vector3(-2.6, -0.6, 1.4)
	_beam(top, arm_end, 0.07, wood)
	var rope := _mat(Color(0.55, 0.47, 0.34), 0.9)
	_beam(arm_end, arm_end + Vector3(0, -3.0, 0), 0.012, rope)
	_box(Vector3(0.5, 0.35, 0.5), arm_end + Vector3(0, -3.2, 0), _cut_material())
	# farolillos colgados de postes: luz cálida cuando cae la tarde
	var glow := _mat(Color(1.0, 0.62, 0.32), 0.6, Color(1.0, 0.55, 0.25), 3.0)
	for p in [Vector3(-5.6, 0, -5.6), Vector3(5.7, 0, -5.5)]:
		_beam(p, p + Vector3(0, 2.6, 0), 0.06, wood)
		_beam(p + Vector3(0, 2.5, 0), p + Vector3(-signf(p.x) * 0.5, 2.5, 0.3), 0.035, wood)
		var lan := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.11
		cm.height = 0.26
		lan.mesh = cm
		lan.material_override = glow
		lan.position = p + Vector3(-signf(p.x) * 0.5, 2.3, 0.3)
		add_child(lan)


func _beam(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 1.15
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = mat
	add_child(mi)
	var dir := (b - a).normalized()
	var x := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, dir, x.cross(dir)), (a + b) * 0.5)


func _props_cantera() -> void:
	_spawn_props([
		["crate", Vector3(3.8, 0, -3.7), 0.3], ["crate", Vector3(3.75, 0, -3.05), -0.2],
		["crate", Vector3(3.8, 0.56, -3.5), 0.7], ["barrel", Vector3(-3.85, 0, -3.8), 0.0],
		["barrel", Vector3(-3.2, 0, -3.95), 0.0], ["jar", Vector3(-3.95, 0, 1.6), 0.2],
		["jar", Vector3(-3.95, 0, 2.25), 1.1], ["bucket", Vector3(3.9, 0, 2.6), 0.0],
		["crate", Vector3(1.3, 0, 3.9), -0.1], ["jar", Vector3(-1.0, 0, -3.95), 0.4],
	])
