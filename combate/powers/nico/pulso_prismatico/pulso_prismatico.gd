extends PowerFx
## NICO · «Pulso Prismático»
## Energía cinética y geométrica (lo opuesto al fuego de Ceniza): dos marcos
## hexagonales se ensamblan pieza a pieza delante de la palma mientras seis
## cristales orbitan y se cierran; la palma dispara una lanza prismática recta
## que llega al rival en una décima de segundo, con tres cintas en hélice; el
## impacto estalla en anillos hexagonales, cristales que se quedan suspendidos
## y una huella de rejilla en el suelo. Rápido, preciso, sin humo.
##
## Temporización en el AnimationPlayer «Anim» (animación «cast»). Este script:
## seguir la mano, órbita de cristales, giro de los marcos, hélice de las cintas,
## colocar lanza e impacto a la distancia del rival, luces y partículas.

const RELEASE_T := 0.38
const IMPACT_T := 0.48

@export var charge_glow := 0.0
@export var blast_glow := 0.0
@export var hit_glow := 0.0

@onready var charge: Node3D = $Charge
@onready var frame_a: MeshInstance3D = $Charge/FrameA
@onready var frame_b: MeshInstance3D = $Charge/FrameB
@onready var shards: Node3D = $Charge/Shards
@onready var in_sparks: GPUParticles3D = $Charge/InSparks
@onready var charge_light: OmniLight3D = $Charge/Light
@onready var release_node: Node3D = $Release
@onready var lance: MeshInstance3D = $Release/Lance
@onready var streaks: GPUParticles3D = $Release/Streaks
@onready var flash: OmniLight3D = $Release/Flash
@onready var hit: Node3D = $Hit
@onready var shard_burst: GPUParticles3D = $Hit/ShardBurst
@onready var sparks: GPUParticles3D = $Hit/Sparks
@onready var hit_light: OmniLight3D = $Hit/Light
@onready var anim: AnimationPlayer = $Anim

var _t := 0.0
var _ribbons: Array[RibbonTrail] = []
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func _init() -> void:
	title = "PULSO PRISMÁTICO"
	move_name = "power_pulso"
	damage = 16.0
	level = 3
	push = 2.3
	guard_break = true          # se puede cubrir, pero rompe la guardia
	hit_radius = 0.9
	line_width = 0.45
	aim_assist = true           # la lanza llega justo hasta el rival


func _ready() -> void:
	super._ready()
	for c in $Ribbons.get_children():
		if c is RibbonTrail:
			_ribbons.append(c)
	_set_all_visible(false)
	anim.animation_finished.connect(func(_n):
		_set_all_visible(false)
		_done())


func _apply_quality() -> void:
	super._apply_quality()
	for r in _ribbons:
		r.max_points = 16 if quality >= 1 else 9


func _start() -> void:
	visible = true
	_t = 0.0
	_set_all_visible(true)
	shards.visible = true
	for r in _ribbons:
		r.clear()
		r.emitting = false
	anim.stop()
	anim.play("cast")


func _hand_point() -> Vector3:
	if anchor:
		return anchor.global_position
	return global_position + global_basis * Vector3(0.12, 1.45, -0.4)


func _process(delta: float) -> void:
	if not playing:
		return
	# sigue a la línea de tiempo (que puede ir con el reloj del combate)
	_t = anim.current_animation_position if anim.is_playing() else _t + delta
	# la carga sigue a la palma y mira hacia donde apunta el golpe
	charge.global_transform = Transform3D(global_basis, _hand_point())
	frame_a.rotate_object_local(Vector3.FORWARD, delta * 2.4)
	frame_b.rotate_object_local(Vector3.FORWARD, -delta * 1.6)
	# cristales: órbita que se cierra y acelera, cada uno girando sobre sí
	var k := clampf(_t / RELEASE_T, 0.0, 1.0)
	var radius := lerpf(0.42, 0.1, k * k)
	var n := shards.get_child_count()
	for i in n:
		var s := shards.get_child(i) as Node3D
		var a := _t * lerpf(5.0, 14.0, k) + TAU * float(i) / float(n)
		s.position = Vector3(cos(a) * radius, sin(a) * radius, -0.06 - 0.1 * k)
		s.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		s.rotate_object_local(Vector3.UP, _t * 9.0 + float(i))
	# cintas: tres cabezas en hélice desde la palma hasta el impacto
	if _t >= RELEASE_T:
		var kk := clampf((_t - RELEASE_T) / (IMPACT_T - RELEASE_T), 0.0, 1.0)
		var d := (_to - _from)
		var fw := d.normalized() if d.length() > 0.01 else -global_basis.z
		var side := fw.cross(Vector3.UP).normalized()
		var up := side.cross(fw)
		for i in _ribbons.size():
			var a := kk * TAU * 1.25 + TAU * float(i) / float(_ribbons.size())
			var rr := 0.2 * (1.0 - kk * 0.6)
			_ribbons[i].global_position = _from.lerp(_to, kk) + (side * cos(a) + up * sin(a)) * rr
			_ribbons[i].emitting = kk < 1.0
	var fl := 0.9 + 0.1 * sin(_t * 47.0)
	drive_light(charge_light, charge_glow * 1.8 * fl)
	drive_light(flash, blast_glow * 3.5)
	drive_light(hit_light, hit_glow * 4.5)


# --- pista de métodos ------------------------------------------------------

func _charge_begin() -> void:
	in_sparks.restart()
	in_sparks.emitting = true
	_play_sfx("ChargeSfx")


func _release() -> void:
	in_sparks.emitting = false
	shards.visible = false        # los cristales «se convierten» en las cintas
	_from = _hand_point()
	var ground := origin + direction * reach
	hit.global_position = ground
	_to = ground + Vector3(0, 1.2, 0)
	release_node.global_position = _from
	lance.global_position = _from
	if _from.distance_to(_to) > 0.05:
		lance.look_at(_to, Vector3.UP)
	var ln := _from.distance_to(_to)
	lance.scale = Vector3(1.0, 1.0, ln)
	(lance.material_override as ShaderMaterial).set_shader_parameter("length_m", ln)
	for r in _ribbons:
		r.clear()
		r.global_position = _from
	streaks.restart()
	_play_sfx("ReleaseSfx")
	released.emit(_from, direction)


func _impact() -> void:
	shard_burst.restart()
	sparks.restart()
	_play_sfx("ImpactSfx")
	impact.emit(hit.global_position, 1.0)


func _play_sfx(nm: String) -> void:
	var p := get_node_or_null(nm) as AudioStreamPlayer3D
	if p and p.stream:
		p.play()


func _cancel() -> void:
	visible = false
	anim.stop()
	_set_all_visible(false)
	in_sparks.emitting = false
	for r in _ribbons:
		r.emitting = false
		r.clear()
	for l in [charge_light, flash, hit_light]:
		(l as Light3D).visible = false
	($ChargeSfx as AudioStreamPlayer3D).stop()


func _set_all_visible(v: bool) -> void:
	for nd in [charge, release_node, hit, $Ribbons]:
		(nd as Node3D).visible = v
