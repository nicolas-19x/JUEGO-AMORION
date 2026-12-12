class_name PowerDirector
extends Node3D
## Une los poderes con el combate sin mezclarlos:
##  · energía de cada luchador (se llena golpeando, recibiendo, parando, esquivando)
##  · lanzamiento: pose (PowerMoves) + efecto (escena PowerFx del personaje)
##  · cancelación si el lanzador recibe un golpe antes de soltarlo
##  · al llegar la señal impact del efecto, comprueba la zona y aplica el golpe
##    con el mismo Fighter.resolve_hit que usan puños y patadas
## El juego (main.gd) solo llama a setup/step/reset/on_hit y lee la energía.

signal cast_started(f: Fighter)
signal power_landed(info: Dictionary)

const MAX := 100.0
## Habilidad de cada personaje (por display_name).
const ABILITIES := {
	"CENIZA": "res://powers/ceniza/erupcion_brasas/erupcion_brasas.tscn",
	"NICO": "res://powers/nico/pulso_prismatico/pulso_prismatico.tscn",
}
## Energía ganada por evento.
const GAIN_HIT_DEALT := 1.8      # × daño
const GAIN_HIT_TAKEN := 1.1      # × daño
const GAIN_BLOCK := 4.0
const GAIN_PARRY := 14.0
const GAIN_EVADE := 8.0
const BUFFER := 0.3

var fighters: Array[Fighter] = []
var meter := {}
var fxs := {}
var anchors := {}
var _want := {}
var _hit_cb: Callable
var _props_cb: Callable


## on_hit(info, limb_velocity): la misma función con la que el juego presenta
## un impacto (sonido, cámara, sangre, vibración).
func setup(list: Array, on_hit: Callable, crush_props := Callable()) -> void:
	_hit_cb = on_hit
	_props_cb = crush_props
	for f: Fighter in list:
		fighters.append(f)
		meter[f] = 0.0
		_want[f] = 0.0
		var a := Node3D.new()
		a.name = "Mano_" + f.display_name
		add_child(a)
		anchors[f] = a
		var path: String = ABILITIES.get(f.display_name, "")
		if path == "" or not ResourceLoader.exists(path):
			continue
		var p: PowerFx = (load(path) as PackedScene).instantiate()
		p.name = "Poder_" + f.display_name
		add_child(p)
		p.anchor = a
		p.impact.connect(_on_impact.bind(f))
		p.use_manual_clock(true)      # avanza con el reloj del combate (cámara lenta incluida)
		fxs[f] = p


func reset() -> void:
	for f in fighters:
		meter[f] = 0.0
		_want[f] = 0.0
		if fxs.has(f):
			var p: PowerFx = fxs[f]
			if p.playing:
				p.cancel()
			p.visible = false


func frac(f: Fighter) -> float:
	return clampf(float(meter.get(f, 0.0)) / MAX, 0.0, 1.0)


func is_ready(f: Fighter) -> bool:
	return fxs.has(f) and float(meter.get(f, 0.0)) >= MAX and not is_casting(f)


func is_casting(f: Fighter) -> bool:
	return fxs.has(f) and (fxs[f] as PowerFx).playing and not (fxs[f] as PowerFx).has_released


func gain(f: Fighter, amount: float) -> void:
	if meter.has(f) and not is_casting(f):
		meter[f] = clampf(float(meter[f]) + amount, 0.0, MAX)


## Petición de lanzar (botón o IA). Se guarda un instante por si llega en mitad
## de otra acción.
func request(f: Fighter) -> void:
	if meter.has(f):
		_want[f] = BUFFER


func try_cast(f: Fighter) -> bool:
	if not is_ready(f) or not f.can_act() or f.opponent == null:
		return false
	var p: PowerFx = fxs[f]
	meter[f] = 0.0
	_want[f] = 0.0
	f.string_n = 0
	f.start_move(p.move_name)
	anchors[f].global_position = f.rig.points.get("hand_r", f.global_position + Vector3(0, 1.4, 0))
	var d := _aim_dir(f)
	_update_reach(f, p)
	p.play(f.global_position, d)
	cast_started.emit(f)
	return true


func _aim_dir(f: Fighter) -> Vector3:
	var d := f.opponent.global_position - f.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else -f.global_basis.z


func _update_reach(f: Fighter, p: PowerFx) -> void:
	if p.aim_assist:
		var dist := Vector2(f.opponent.global_position.x - f.global_position.x,
			f.opponent.global_position.z - f.global_position.z).length()
		p.reach = clampf(dist, 1.3, 5.0)


## Llamar en cada paso de simulación, antes de mover a los luchadores.
func step(delta: float) -> void:
	for f in fighters:
		var c: Dictionary = f.ctrl
		if c.get("power", false):
			c.power = false
			request(f)
		if _want[f] > 0.0:
			_want[f] -= delta
			try_cast(f)
		anchors[f].global_position = f.rig.points.get("hand_r", anchors[f].global_position)
		if not fxs.has(f):
			continue
		var p: PowerFx = fxs[f]
		p.tick(delta)
		if p.playing and not p.has_released:
			if f.move.get("name", "") != p.move_name:
				p.cancel()           # le golpearon (o cayó) antes de soltarlo
			else:
				p.aim(f.global_position, _aim_dir(f))
				_update_reach(f, p)


func _on_impact(point: Vector3, strength: float, f: Fighter) -> void:
	var p: PowerFx = fxs[f]
	if _props_cb.is_valid():
		_props_cb.call(point, p.hit_radius + 0.4, 6.0 * strength)
	var victim := f.opponent
	if victim == null or victim.state == "ko" or f.state == "ko":
		return
	var vp := Vector3(victim.global_position.x, 0, victim.global_position.z)
	var ip := Vector3(point.x, 0, point.z)
	var inside := vp.distance_to(ip) <= p.hit_radius
	if not inside and p.line_width > 0.0:
		var o := Vector3(p.origin.x, 0, p.origin.z)
		inside = vp.distance_to(Geometry3D.get_closest_point_to_segment(vp, o, ip)) <= p.line_width
	if not inside:
		return
	var dir := (vp - Vector3(p.origin.x, 0, p.origin.z)).normalized()
	if victim.in_iframes():
		gain(victim, GAIN_EVADE)
		return
	var h := {"dmg": p.damage, "level": p.level, "push": p.push, "limb": "hand_r", "r": 0.3,
		"region": "body", "unblockable": p.unblockable, "guard_break": p.guard_break,
		"posture": p.damage * 1.2}
	if p.react != "":
		h["react"] = p.react
	var contact := victim.rig.points.get("chest", victim.global_position + Vector3(0, 1.2, 0)) as Vector3
	var lv := dir * 9.0 + Vector3.UP * 2.0
	var info := f.resolve_hit(victim, h, contact, lv)
	info["power"] = true
	info["move"] = p.move_name
	if _hit_cb.is_valid():
		_hit_cb.call(info, lv)
	power_landed.emit(info)


## El juego avisa de cada contacto para repartir energía.
func on_hit(info: Dictionary) -> void:
	var a: Fighter = info.get("attacker")
	var v: Fighter = info.get("victim")
	var from_power: bool = info.get("power", false)
	match info.get("result", ""):
		"hit":
			var dmg := float(info.get("damage", 0.0))
			if not from_power:
				gain(a, dmg * GAIN_HIT_DEALT)
			gain(v, dmg * GAIN_HIT_TAKEN)
		"block":
			gain(v, GAIN_BLOCK)
			gain(a, GAIN_BLOCK * 0.5)
		"parry":
			gain(v, GAIN_PARRY)
		"guard_break":
			if not from_power:
				gain(a, GAIN_BLOCK * 1.5)
