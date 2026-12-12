extends PowerFx
## CENIZA · «Erupción de Brasas»
## Carga un núcleo de fuego en el puño (espirales de llama, brasas absorbidas,
## calima), lo suelta en un torbellino que avanza girando y revienta el suelo
## delante en una corona de cuernos de fuego, chispas, ceniza y roca.
##
## La línea de tiempo vive en el AnimationPlayer «Anim» (animación «cast»): allí
## se ajustan escalas, luces y parámetros de shader con curvas. Este script solo
## hace lo que una pista no puede: seguir la mano, el giro orgánico de las
## espirales, el parpadeo de las luces, reiniciar partículas y la roca física.

const RELEASE_T := 0.62
const ERUPT_T := 0.80

## Niveles animados por las pistas (0..1); las luces los multiplican con parpadeo.
@export var charge_glow := 0.0
@export var blast_glow := 0.0
@export var erupt_glow := 0.0

@onready var charge: Node3D = $Charge
@onready var orb: MeshInstance3D = $Charge/Orb
@onready var haze: MeshInstance3D = $Charge/Haze
@onready var spin: Node3D = $Charge/Spin
@onready var in_embers: GPUParticles3D = $Charge/InEmbers
@onready var charge_light: OmniLight3D = $Charge/Light
@onready var release_node: Node3D = $Release
@onready var vortex: Node3D = $Release/Vortex
@onready var streaks: GPUParticles3D = $Release/Vortex/Streaks
@onready var flash: OmniLight3D = $Release/Flash
@onready var erupt: Node3D = $Erupt
@onready var sparks: GPUParticles3D = $Erupt/Sparks
@onready var embers: GPUParticles3D = $Erupt/Embers
@onready var smoke: GPUParticles3D = $Erupt/Smoke
@onready var erupt_light: OmniLight3D = $Erupt/Light
@onready var anim: AnimationPlayer = $Anim

func _init() -> void:
	title = "ERUPCIÓN DE BRASAS"
	move_name = "power_brasa"
	damage = 22.0
	level = 4
	push = 1.6
	react = "launch"
	unblockable = true          # fuego desde el suelo: no se bloquea, se esquiva
	hit_radius = 1.35
	line_width = 0.55           # el torbellino también quema por el camino


var _t := 0.0
var _ribbons: Array[RibbonTrail] = []
var _seed := 0.0


func _ready() -> void:
	super._ready()
	for c in spin.get_children():
		if c is RibbonTrail:
			_ribbons.append(c)
	_set_all_visible(false)
	anim.animation_finished.connect(func(_n):
		_set_all_visible(false)
		_done())


func _apply_quality() -> void:
	super._apply_quality()
	haze.visible = quality >= 2
	smoke.visible = quality >= 1
	for r in _ribbons:
		r.max_points = 18 if quality >= 1 else 10


func _start() -> void:
	visible = true
	_t = 0.0
	_seed = randf() * 10.0
	_set_all_visible(true)
	haze.visible = quality >= 2
	smoke.visible = quality >= 1
	for r in _ribbons:
		r.clear()
	anim.stop()
	anim.play("cast")


## Punto (mundo) desde el que nace el poder mientras carga.
func _hand_point() -> Vector3:
	if anchor:
		return anchor.global_position
	return global_position + global_basis * Vector3(0.18, 1.45, -0.35)


func _process(delta: float) -> void:
	if not playing:
		return
	# sigue a la línea de tiempo (que puede ir con el reloj del combate)
	_t = anim.current_animation_position if anim.is_playing() else _t + delta
	# la carga sigue a la mano
	charge.global_position = _hand_point()
	# espirales: radio que se cierra sobre la mano, altura que respira
	var k := clampf(_t / RELEASE_T, 0.0, 1.0)
	var radius := lerpf(0.42, 0.13, k * k)
	var turn := _t * lerpf(7.0, 16.0, k)
	for i in _ribbons.size():
		var a := turn + TAU * float(i) / float(_ribbons.size())
		var h := sin(_t * 9.0 + float(i) * 2.1) * 0.12 * (1.0 - k) - 0.05
		var wob := 1.0 + 0.18 * sin(_t * 13.0 + float(i) * 4.0 + _seed)
		_ribbons[i].position = Vector3(cos(a) * radius * wob, h, sin(a) * radius * wob)
		_ribbons[i].emitting = _t < RELEASE_T + 0.03
	# parpadeo orgánico: dos senos desfasados + ruido
	var fl := 0.82 + 0.12 * sin(_t * 31.0 + _seed) + 0.08 * sin(_t * 53.0) + randf() * 0.06
	drive_light(charge_light, charge_glow * 2.0 * fl)
	drive_light(flash, blast_glow * 4.0)
	drive_light(erupt_light, erupt_glow * 4.5 * fl)
	# brillo falso sobre el suelo, con el mismo parpadeo: refuerza la luz real
	# y la sustituye en calidad baja (sin luces dinámicas)
	var pk := 1.0 if quality == 0 else 0.12
	_set_pool($CasterGlow, maxf(charge_glow * 0.55 * fl + blast_glow * 0.3, 0.0) * pk)
	_set_pool($Erupt/Scorch, maxf(erupt_glow * 0.7 * fl, 0.0) * pk)
	# el torbellino gira sobre su eje: los pliegues de llama se enroscan
	vortex.rotate_object_local(Vector3.FORWARD, delta * 7.5)


func _set_pool(n: MeshInstance3D, v: float) -> void:
	(n.material_override as ShaderMaterial).set_shader_parameter("pool", v)


# --- llamadas desde la pista de métodos de «cast» -------------------------

func _charge_begin() -> void:
	in_embers.restart()
	in_embers.emitting = true
	_play_sfx("ChargeSfx")


func _release() -> void:
	in_embers.emitting = false
	streaks.restart()
	_play_sfx("BlastSfx")
	released.emit(release_node.global_position, direction)


func _erupt() -> void:
	sparks.restart()
	embers.restart()
	if smoke.visible:
		smoke.restart()
	if quality >= 2:
		_debris()
	_play_sfx("EruptSfx")
	impact.emit(erupt.global_position, 1.0)


func _play_sfx(n: String) -> void:
	var p := get_node_or_null(n) as AudioStreamPlayer3D
	if p and p.stream:
		p.play()


func _cancel() -> void:
	visible = false
	anim.stop()
	_set_all_visible(false)
	in_embers.emitting = false
	for r in _ribbons:
		r.emitting = false
		r.clear()
	for l in [charge_light, flash, erupt_light]:
		(l as Light3D).visible = false
	($ChargeSfx as AudioStreamPlayer3D).stop()


func _set_all_visible(v: bool) -> void:
	for n in [charge, release_node, erupt, $CasterGlow]:
		(n as Node3D).visible = v


## Roca arrancada del suelo (Jolt): pocas piezas, solo en calidad alta.
func _debris() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.1, 0.09)
	mat.roughness = 0.95
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.08)
	mat.emission_energy_multiplier = 2.5
	var base := erupt.global_position
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	for i in 5:
		var rb := RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.mass = 0.6
		var r := randf_range(0.05, 0.1)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r * 0.8
		cs.shape = sh
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 1.6
		m.radial_segments = 6
		m.rings = 3
		mi.mesh = m
		mi.material_override = mat
		mi.scale = Vector3(1.0, randf_range(0.6, 1.0), randf_range(0.8, 1.3))
		rb.add_child(mi)
		host.add_child(rb)
		var a := TAU * (float(i) + randf() * 0.6) / 5.0
		rb.global_position = base + Vector3(cos(a) * 0.35, 0.12, sin(a) * 0.35)
		rb.linear_velocity = Vector3(cos(a) * randf_range(1.5, 3.0), randf_range(4.0, 6.5), sin(a) * randf_range(1.5, 3.0))
		rb.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var tw := rb.create_tween()
		tw.tween_property(mat, "emission_energy_multiplier", 0.0, 1.6)
		tw.tween_interval(0.3)
		tw.tween_property(mi, "scale", Vector3.ZERO, 0.4)
		tw.tween_callback(rb.queue_free)
