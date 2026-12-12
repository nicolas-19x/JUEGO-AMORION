class_name PowerFx
extends Node3D
## Base de todas las habilidades visuales (solo VFX, sin lógica de combate).
## Cada habilidad es una escena independiente cuyo nodo raíz extiende PowerFx.
## El juego la instancia, llama a play() y escucha las señales para aplicar
## daño, sacudir la cámara o vibrar: el efecto nunca toca el combate.
##
## Calidad (estática, común a todas): 0 baja · 1 media · 2 alta.
##   baja  : mitad de partículas, sin luces dinámicas (solo brillo falso en el suelo),
##           sin calima (textura de pantalla), sin humo ni escombros físicos
##   media : 75 % de partículas, sin calima
##   alta  : todo

signal released(origin: Vector3, direction: Vector3)   ## el poder sale (golpe soltado)
signal impact(point: Vector3, strength: float)          ## golpe en el objetivo
signal finished

static var quality := 2

@export var anchor_path: NodePath   ## nodo a seguir mientras carga (p. ej. la mano)
var anchor: Node3D
var origin := Vector3.ZERO
var direction := Vector3.FORWARD
var playing := false
var has_released := false           ## ya salió: no se puede cancelar
var reach := 3.5                    ## distancia al objetivo (la usa quien apunta)

## --- Golpe que describe el efecto (lo aplica PowerDirector, no el efecto) ---
## Cada habilidad fija sus valores en _init(). Zona de impacto: círculo de
## hit_radius alrededor del punto de impact y, si line_width > 0, el pasillo
## desde el lanzador hasta ese punto.
var title := ""                     ## nombre que se muestra al lanzarlo
var move_name := ""                 ## pose de lanzamiento (PowerMoves)
var damage := 20.0
var level := 3
var push := 1.5
var react := ""                     ## reacción forzada ("" = la del golpe)
var unblockable := false
var guard_break := false
var hit_radius := 1.2
var line_width := 0.0
var aim_assist := false             ## true: reach se ajusta a la distancia del rival
var manual_clock := false           ## true: el combate avanza la línea de tiempo (tick)


static func particle_ratio() -> float:
	return [0.5, 0.75, 1.0][clampi(quality, 0, 2)]


func _ready() -> void:
	if anchor_path != NodePath():
		anchor = get_node_or_null(anchor_path) as Node3D
	released.connect(func(_o, _d): has_released = true)


## Lanza el efecto desde origin hacia direction (plano XZ).
func play(from: Vector3, dir: Vector3) -> void:
	aim(from, dir)
	playing = true
	has_released = false
	_apply_quality()
	_start()


## Reorienta el efecto (mientras carga, el lanzador aún puede girar).
func aim(from: Vector3, dir: Vector3) -> void:
	origin = from
	dir.y = 0.0
	direction = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	global_position = from
	look_at(from + direction, Vector3.UP)


## Corta el efecto antes de soltarlo (el lanzador recibió un golpe).
## El combate lleva su propio reloj (cámara lenta, pruebas sin pantalla): con
## esto la línea de tiempo «Anim» solo avanza cuando se llama a tick().
func use_manual_clock(on: bool) -> void:
	manual_clock = on
	var a := get_node_or_null("Anim") as AnimationPlayer
	if a:
		a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on \
			else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE


func tick(delta: float) -> void:
	if manual_clock and playing:
		var a := get_node_or_null("Anim") as AnimationPlayer
		if a and a.is_playing():
			a.advance(delta)


func cancel() -> void:
	if not playing:
		return
	playing = false
	_cancel()


func _cancel() -> void:
	visible = false


## Coste por calidad: cada habilidad lo concreta.
func _apply_quality() -> void:
	for p in find_children("*", "GPUParticles3D", true, false):
		(p as GPUParticles3D).amount_ratio = particle_ratio()


## Enciende una luz solo cuando aporta: una OmniLight apagada sigue costando una
## pasada por objeto en Compatibility. Energía nunca negativa (resta luz y tiñe).
static func drive_light(l: Light3D, energy: float) -> void:
	l.light_energy = maxf(energy, 0.0)
	l.visible = quality >= 1 and energy > 0.02


func _start() -> void:
	pass


func _done() -> void:
	playing = false
	finished.emit()
