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


static func particle_ratio() -> float:
	return [0.5, 0.75, 1.0][clampi(quality, 0, 2)]


func _ready() -> void:
	if anchor_path != NodePath():
		anchor = get_node_or_null(anchor_path) as Node3D


## Lanza el efecto desde origin hacia direction (plano XZ).
func play(from: Vector3, dir: Vector3) -> void:
	origin = from
	dir.y = 0.0
	direction = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	global_position = from
	look_at(from + direction, Vector3.UP)
	playing = true
	_apply_quality()
	_start()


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
