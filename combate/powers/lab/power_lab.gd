extends Node3D
## Laboratorio de poderes: lanza una habilidad en bucle sobre un escenario real
## del juego, con los luchadores reales, y deja mirarla desde cualquier ángulo.
## No toca el combate: solo pone poses (start_move / start_reaction).
##
## Controles: 1-5 ángulos · arrastrar = orbitar · rueda = zoom · ESPACIO repetir
##            Q calidad · S cámara lenta · A órbita automática · P cambiar habilidad
## Variables de entorno (capturas automáticas):
##   POWER_CAPTURE=shots  POWER_OUT=<carpeta>   → PNG por ángulo y momento
##   POWER_CAPTURE=movie                         → recorrido para --write-movie

## [lanzador, rival, escena] · POWER=brasa|pulso o tecla P para alternar
const ABILITIES := {
	"brasa": ["CENIZA", "NICO", "res://powers/ceniza/erupcion_brasas/erupcion_brasas.tscn"],
	"pulso": ["NICO", "CENIZA", "res://powers/nico/pulso_prismatico/pulso_prismatico.tscn"],
}
const Main := preload("res://scripts/main.gd")

## [nombre, yaw (grados), pitch (grados), distancia, foco z extra]
const ANGLES := [
	["Lateral", 90.0, -8.0, 6.2, 0.0],
	["Tras el lanzador", 22.0, -12.0, 4.4, 0.9],
	["Frontal bajo", 158.0, 6.0, 3.9, -0.4],
	["Picado", 125.0, -48.0, 7.5, 0.0],
	["Contrapicado", 55.0, 12.0, 4.2, -0.6],
]
const SHOT_TIMES := [0.32, 0.58, 0.7, 0.86, 1.15, 1.7, 2.5]

var arena: Arena
var caster: Fighter
var target: Fighter
var power: PowerFx
var hand := Node3D.new()
var cam := Camera3D.new()
var hud := Label.new()
var yaw := 90.0
var pitch := -8.0
var dist := 6.2
var focus_z := 0.0
var auto_orbit := false
var slow := false
var t := 0.0
var _cast_t := -1.0
var ability := "brasa"
var _cap_mode := ""
var _cap_queue: Array = []


func _ready() -> void:
	var stage := OS.get_environment("STAGE")
	arena = Arena.make(stage if stage != "" else "cantera")
	add_child(arena)
	arena.build()
	if OS.get_environment("LAB_NOFOG") != "":
		arena.env.fog_enabled = false
	var want := OS.get_environment("POWER")
	if ABILITIES.has(want):
		ability = want
	_load_ability()
	cam.fov = 55.0
	cam.current = true
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	cl.add_child(hud)
	_set_angle(0)
	_cap_mode = OS.get_environment("POWER_CAPTURE")
	var q := OS.get_environment("POWER_QUALITY")
	if q != "":
		PowerFx.quality = int(q)
	if _cap_mode == "shots":
		var angs := range(ANGLES.size())
		if OS.get_environment("POWER_ANGLES") != "":
			angs = Array(OS.get_environment("POWER_ANGLES").split(",")).map(func(x): return int(x))
		var times: Array = SHOT_TIMES
		if OS.get_environment("POWER_TIMES") != "":
			times = Array(OS.get_environment("POWER_TIMES").split(",")).map(func(x): return float(x))
		for ai in angs:
			for st in times:
				_cap_queue.append([ai, st])
	_cast()


func _load_ability() -> void:
	for n in [caster, target, power]:
		if n:
			n.queue_free()
	var a: Array = ABILITIES[ability]
	caster = Fighter.new()
	caster.name = "Lanzador"
	add_child(caster)
	caster.setup(a[0], Main.PLAYER_PALETTE if a[0] == "NICO" else Main.FOE_PALETTE, Vector3(0, 0, 1.7), Vector3(0, 0, -1))
	target = Fighter.new()
	target.name = "Rival"
	add_child(target)
	target.setup(a[1], Main.PLAYER_PALETTE if a[1] == "NICO" else Main.FOE_PALETTE, Vector3(0, 0, -1.8), Vector3(0, 0, 1))
	caster.opponent = target
	target.opponent = caster
	if hand.get_parent() == null:
		add_child(hand)
	power = (load(a[2]) as PackedScene).instantiate()
	add_child(power)
	power.anchor = hand
	power.impact.connect(_on_impact)
	for np in OS.get_environment("POWER_HIDE").split(",", false):
		var n := power.get_node_or_null(np)
		if n is Light3D:
			n.light_cull_mask = 0
			n.set_script(null)
		elif n:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.scale = Vector3.ONE * 0.0001


func _set_angle(i: int) -> void:
	var a: Array = ANGLES[i]
	yaw = a[1]
	pitch = a[2]
	dist = a[3]
	focus_z = a[4]


func _cast() -> void:
	caster.reset(Vector3(0, 0, 1.7), Vector3(0, 0, -1))
	target.reset(Vector3(0, 0, -1.8), Vector3(0, 0, 1))
	_cast_t = 0.0
	hand.global_position = caster.rig.points.get("hand_r", caster.global_position + Vector3(0, 1.4, 0))
	# igual que el combate: el movimiento del cuerpo y el efecto arrancan juntos
	caster.start_move(power.move_name)
	power.reach = caster.global_position.distance_to(target.global_position)
	power.play(caster.global_position, -caster.global_basis.z)


func _on_impact(_p: Vector3, _s: float) -> void:
	target.start_reaction(power.react if power.react != "" else "stagger", caster, 1.0, 1.0, power.push)


func _physics_process(delta: float) -> void:
	caster.step(delta)
	target.step(delta)


func _process(delta: float) -> void:
	t += delta
	if _cast_t >= 0.0:
		_cast_t += delta
		if _cast_t > 4.2 and _cap_mode != "movie":
			_cast()
	hand.global_position = caster.rig.points.get("hand_r", hand.global_position)
	if auto_orbit:
		yaw += delta * 14.0
	var focus := Vector3(0, 1.0, focus_z)
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0))
	cam.global_position = focus + b * Vector3(0, 0, dist)
	cam.look_at(focus, Vector3.UP)
	hud.text = "LABORATORIO DE PODERES · %s · «%s»\n%s · calidad %s%s\n1-5 ángulo · arrastrar orbita · ESPACIO repetir · Q calidad · S lento · A órbita · P habilidad" % [
		caster.display_name, power.title.capitalize(), _angle_name(), ["baja", "media", "alta"][PowerFx.quality], (" · x%.2f" % Engine.time_scale) if slow else ""]
	if _cap_mode == "shots":
		_capture_step()
	elif _cap_mode == "movie":
		_movie_step()


func _angle_name() -> String:
	for a in ANGLES:
		if is_equal_approx(a[1], yaw) and is_equal_approx(a[2], pitch):
			return a[0]
	return "Libre"


var _cap_angle := -1
var _waiting := false

func _capture_step() -> void:
	if _waiting:
		return
	if _cap_queue.is_empty():
		get_tree().quit()
		return
	var job: Array = _cap_queue[0]
	if job[0] != _cap_angle:
		_cap_angle = job[0]
		_set_angle(_cap_angle)
		_cast()
		return
	if _cast_t >= job[1]:
		_cap_queue.pop_front()
		_waiting = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var out := OS.get_environment("POWER_OUT")
		img.save_png("%s/a%d_%s_t%03d.png" % [out, _cap_angle, ANGLES[_cap_angle][0].replace(" ", "_"), int(job[1] * 100)])
		_waiting = false
		if not _cap_queue.is_empty() and _cap_queue[0][0] != _cap_angle:
			_cap_angle = -1


## Recorrido para vídeo: cada ángulo un lanzamiento; uno a cámara lenta; órbita.
var _mv_i := 0
func _movie_step() -> void:
	if _cast_t < 4.0:
		return
	_mv_i += 1
	if _mv_i >= 7:
		get_tree().quit()
		return
	slow = _mv_i == 5
	Engine.time_scale = 0.35 if slow else 1.0
	auto_orbit = _mv_i == 6
	_set_angle([0, 1, 2, 3, 4, 0, 0][_mv_i])
	_cast()


var _drag := false
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				_set_angle(e.keycode - KEY_1)
			KEY_SPACE:
				_cast()
			KEY_Q:
				PowerFx.quality = (PowerFx.quality + 2) % 3
				_cast()
			KEY_S:
				slow = not slow
				Engine.time_scale = 0.25 if slow else 1.0
			KEY_A:
				auto_orbit = not auto_orbit
			KEY_P:
				ability = "pulso" if ability == "brasa" else "brasa"
				_load_ability()
				_cast.call_deferred()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(2.5, dist - 0.3)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(12.0, dist + 0.3)
	elif e is InputEventMouseMotion and _drag:
		yaw -= e.relative.x * 0.3
		pitch = clampf(pitch - e.relative.y * 0.3, -80.0, 30.0)
	elif e is InputEventScreenDrag:
		yaw -= e.relative.x * 0.3
		pitch = clampf(pitch - e.relative.y * 0.3, -80.0, 30.0)
