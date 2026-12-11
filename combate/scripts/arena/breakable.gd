extends RigidBody3D
class_name Breakable
## Objeto del escenario hecho en Blender (assets/props/*.glb) con física Jolt.
## Recibe golpes (cuerpos que caen o salen despedidos contra él, impactos
## contra la pared cercanos); al agotar su aguante se rompe en piezas sueltas
## que ruedan, se quedan un rato en el suelo y se desvanecen. reset() lo
## devuelve intacto a su sitio para el siguiente asalto.

signal broken(prop: Breakable, at: Vector3)

const KINDS := {
	# alto, radio/lado, masa, aguante, piezas, cuántas, forma
	"crate": {"h": 0.55, "r": 0.55, "mass": 7.0, "hp": 9.0, "debris": ["crate_plank_0", "crate_plank_1", "crate_plank_2"], "n": 7, "box": true},
	"barrel": {"h": 0.78, "r": 0.27, "mass": 16.0, "hp": 999.0, "debris": [], "n": 0, "box": false},
	"jar": {"h": 0.62, "r": 0.25, "mass": 5.0, "hp": 4.0, "debris": ["jar_shard_0", "jar_shard_1", "jar_shard_2", "jar_shard_3"], "n": 8, "box": false},
	"bucket": {"h": 0.32, "r": 0.165, "mass": 1.5, "hp": 999.0, "debris": [], "n": 0, "box": false},
}
const DEBRIS_LIFE := 5.0
const DEBRIS_FADE := 1.2

static var _scenes := {}

var kind := "crate"
var hp := 1.0
var is_broken := false
var home := Transform3D()
var _visual: Node3D
var _shape: CollisionShape3D
var _debris: Array[RigidBody3D] = []
var _rng := RandomNumberGenerator.new()


static func scene(name: String) -> PackedScene:
	if not _scenes.has(name):
		_scenes[name] = load("res://assets/props/%s.glb" % name)
	return _scenes[name]


func setup(k: String, xf: Transform3D, seed_v := 0) -> void:
	kind = k
	var d: Dictionary = KINDS[k]
	_rng.seed = seed_v
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	mass = d.mass
	contact_monitor = true
	max_contacts_reported = 3
	linear_damp = 0.5
	angular_damp = 1.0
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.05 if k != "bucket" else 0.25
	physics_material_override = pm
	_visual = scene(k).instantiate()
	add_child(_visual)
	_shape = CollisionShape3D.new()
	# Jolt: formas primitivas, nunca trimesh en cuerpos dinámicos
	if d.box:
		var bs := BoxShape3D.new()
		bs.size = Vector3.ONE * float(d.r)
		_shape.shape = bs
	else:
		var cs := CylinderShape3D.new()
		cs.radius = d.r
		cs.height = d.h
		_shape.shape = cs
	_shape.position.y = float(d.h) * 0.5
	add_child(_shape)
	home = xf
	transform = xf
	hp = d.hp
	set_meta("home", xf)
	body_entered.connect(_on_body_entered)


## Daño por impacto. `force` ~ velocidad relativa (m/s) por un factor de masa.
func hit(force: float, dir: Vector3) -> void:
	if is_broken or freeze:
		return
	apply_central_impulse(dir.normalized() * force * mass * 0.25 + Vector3.UP * force * mass * 0.08)
	hp -= force
	if hp <= 0.0 and KINDS[kind].n > 0:
		smash(dir)


func _on_body_entered(other: Node) -> void:
	# caídas violentas: si el propio objeto choca muy rápido contra algo
	var spd := linear_velocity.length()
	if spd > 5.5 and not is_broken:
		hp -= spd * 0.6
		if hp <= 0.0 and KINDS[kind].n > 0:
			smash(linear_velocity)
	elif other is CharacterBody3D and spd > 3.0:
		hit(spd * 0.5, linear_velocity)


func smash(dir: Vector3) -> void:
	if is_broken:
		return
	is_broken = true
	var at := global_position + Vector3.UP * float(KINDS[kind].h) * 0.5
	var d: Dictionary = KINDS[kind]
	var base_v := linear_velocity
	var push := Vector3(dir.x, 0, dir.z).normalized()
	var parent := get_parent()
	for i in int(d.n):
		var piece := RigidBody3D.new()
		piece.collision_layer = 8
		piece.collision_mask = 1 | 8
		piece.mass = 0.4
		piece.linear_damp = 0.3
		piece.angular_damp = 0.4
		var nm: String = d.debris[i % d.debris.size()]
		var vis: Node3D = scene(nm).instantiate()
		piece.add_child(vis)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var aabb := _mesh_aabb(vis)
		bs.size = aabb.size.max(Vector3.ONE * 0.03)
		cs.shape = bs
		cs.position = aabb.get_center()
		piece.add_child(cs)
		var off := Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.1, float(d.h)), _rng.randf_range(-0.2, 0.2))
		var b := Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU))
		piece.transform = Transform3D(b, global_position + off)
		parent.add_child(piece)
		var out := (Vector3(off.x, 0, off.z).normalized() + push * 0.8)
		piece.linear_velocity = base_v * 0.5 + out * _rng.randf_range(1.5, 3.8) + Vector3.UP * _rng.randf_range(1.5, 3.5)
		piece.angular_velocity = Vector3(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
		piece.set_meta("t", 0.0)
		_debris.append(piece)
	_visual.visible = false
	_shape.set_deferred("disabled", true)
	freeze = true
	broken.emit(self, at)


func _mesh_aabb(n: Node) -> AABB:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		return (c as MeshInstance3D).get_aabb()
	return AABB(Vector3.ZERO, Vector3.ONE * 0.1)


func _physics_process(delta: float) -> void:
	if _debris.is_empty():
		return
	for i in range(_debris.size() - 1, -1, -1):
		var p := _debris[i]
		var t: float = p.get_meta("t") + delta
		p.set_meta("t", t)
		if t > DEBRIS_LIFE:
			# se hunden en el suelo en lugar de un fundido (sin transparencia: barato en móvil)
			p.freeze = true
			p.position.y -= delta * 0.12
			var k := clampf(1.0 - (t - DEBRIS_LIFE) / DEBRIS_FADE, 0.0, 1.0)
			(p.get_child(0) as Node3D).scale = Vector3.ONE * maxf(k, 0.01)
			if k <= 0.0:
				p.queue_free()
				_debris.remove_at(i)


func reset() -> void:
	for p in _debris:
		p.queue_free()
	_debris.clear()
	is_broken = false
	hp = KINDS[kind].hp
	freeze = false
	_visual.visible = true
	# la rotura desactiva la forma en diferido: reactivarla también en diferido
	# para que un reinicio en el mismo fotograma no quede anulado después
	_shape.disabled = false
	_shape.set_deferred("disabled", false)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = home
