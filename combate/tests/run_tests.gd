extends SceneTree
## Pruebas automáticas del combate (sin pantalla).
## Uso: godot --headless -s res://tests/run_tests.gd

var fails := 0
var checks := 0
var main: Node


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("  FALLO: ", msg)


func _initialize() -> void:
	print("== Datos de movimientos")
	test_moves()
	print("== IK")
	test_ik()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


var _stage := 0
var _dbg := {}
func _process(_d: float) -> bool:
	_stage += 1
	if _stage < 3:
		return false
	main.set_physics_process(false)
	print("== Parada, bloqueo, rotura de guardia")
	test_defense()
	print("== Contra la pared")
	test_wall()
	print("== Remate sincronizado")
	test_clinch()
	print("== Novedades: empujón, contraataque, equilibrio, lesiones")
	test_new()
	print("== Combos largos y colisiones")
	test_combos()
	print("== Física parcial, vibración, remate de cámara y repetición")
	test_v4()
	print("== Modelo importado (Nico)")
	test_model()
	print("== Audio (ElevenLabs)")
	test_audio()
	print("== Objetos rompibles (Blender + Jolt)")
	test_props()
	print("== Escenario La Cantera (Terrain3D)")
	test_stage()
	print("== Poderes: Erupción de Brasas (escena independiente)")
	test_powers()
	print("== Poderes: Pulso Prismático (Nico)")
	test_pulso()
	print("== Poderes en combate: energía, lanzamiento, daño, cancelación, IA")
	test_power_director()
	print("== Combate completo (IA contra jugador guionizado)")
	for lvl in 3:
		test_full_fight(lvl)
	print("\n%d comprobaciones, %d fallos" % [checks, fails])
	quit(1 if fails > 0 else 0)
	return true


func test_moves() -> void:
	var m := FighterMoves.all()
	for k in m:
		var mv: Dictionary = m[k]
		var last := -1.0
		for key in mv.kf:
			ok(float(key.t) > last, "%s: claves ordenadas" % k)
			last = float(key.t)
			for p in key:
				if p != "t" and p != "e":
					ok(p in FighterMoves.PARAMS, "%s: parámetro conocido %s" % [k, p])
		if not mv.get("hold", false):
			ok(last <= float(mv.dur) + 0.001, "%s: claves dentro de la duración" % k)
		if mv.has("hit"):
			ok(float(mv.hit.from) < float(mv.hit.to) and float(mv.hit.to) < float(mv.dur), "%s: ventana de golpe válida" % k)
	var st := FighterMoves.stance()
	var mm := FighterMoves.mirror(FighterMoves.mirror(st))
	for p in st:
		ok((st[p] as Vector3).is_equal_approx(mm[p]), "reflejar dos veces = identidad (%s)" % p)


func test_ik() -> void:
	for i in 200:
		var a := Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1))
		var t := a + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.1, 0.55)
		var r := FighterRig.two_bone(a, t, 0.29, 0.27, Vector3(0, -1, 0.3))
		var mid: Vector3 = r[0]
		var end: Vector3 = r[1]
		ok(absf(a.distance_to(mid) - 0.29) < 0.001, "IK conserva el hueso superior")
		ok(absf(mid.distance_to(end) - 0.27) < 0.001, "IK conserva el hueso inferior")
		ok(end.distance_to(t) < 0.002, "IK alcanza objetivos alcanzables")


func _place(p: Fighter, f: Fighter, d: float) -> void:
	p.reset(Vector3(0, 0, d * 0.5), Vector3(0, 0, -1))
	f.reset(Vector3(0, 0, -d * 0.5), Vector3(0, 0, 1))


func _run(frames: int, before := Callable()) -> void:
	for i in frames:
		if before.is_valid():
			before.call(i)
		main.sim_step(1.0 / 60.0)


func test_defense() -> void:
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	var p: Fighter = main.player
	var f: Fighter = main.foe
	# parada
	_place(p, f, 1.3)
	f.start_move("jab")
	p.guard_age = 0.0
	main._hit_log.clear()
	_run(1)
	p.guard_age = 0.0
	_run(25, func(_i): p.guard_age = minf(p.guard_age, 0.05) if main._hit_log.is_empty() else p.guard_age)
	ok(main._hit_log.size() == 1 and main._hit_log[0].result == "parry", "parada en el momento justo")
	ok(f.state == "react" and f.move.name == "parried", "el atacante queda desequilibrado tras la parada")
	ok(p.hp == p.max_hp, "la parada no hace daño")
	# bloqueo
	_run(80)
	_place(p, f, 1.3)
	main._hit_log.clear()
	f.start_move("cross")
	p.guard_age = 9.0
	_run(30, func(_i): p.ctrl.guard = true)
	ok(main._hit_log.size() == 1 and main._hit_log[0].result == "block", "bloqueo del directo")
	ok(p.hp == p.max_hp, "bloquear un golpe ligero no hace daño")
	# rotura de guardia con la patada fuerte
	_run(40, func(_i): p.ctrl.guard = false)
	_place(p, f, 1.5)
	main._hit_log.clear()
	f.start_move("push_kick")
	f.charging = false
	_run(40, func(_i): p.ctrl.guard = true)
	ok(main._hit_log.size() == 1 and main._hit_log[0].result == "guard_break", "la patada fuerte rompe la guardia")
	_run(50, func(_i): p.ctrl.guard = false)
	ok(p.move.get("name", "") == "dazed", "tras romper la guardia queda aturdido")
	# esquiva: invulnerable en su ventana
	_run(120)
	_place(p, f, 1.2)
	main._hit_log.clear()
	f.start_move("jab")
	p.start_dodge(Vector3.RIGHT)
	_run(30)
	ok(main._hit_log.is_empty(), "la esquiva evita el golpe")
	_run(60)


func test_wall() -> void:
	var p: Fighter = main.player
	var f: Fighter = main.foe
	p.reset(Vector3(0, 0, -2.2), Vector3(0, 0, -5))
	f.reset(Vector3(0, 0, -3.3), Vector3(0, 0, 0))
	main._hit_log.clear()
	var saw_splat := false
	p.start_move("push_kick")
	p.charging = false
	for i in 90:
		main.sim_step(1.0 / 60.0)
		if f.move.get("name", "") == "wall_splat":
			saw_splat = true
	ok(main._hit_log.size() == 1 and main._hit_log[0].result == "hit", "la patada conecta")
	ok(saw_splat, "la víctima choca contra la pared")
	ok(f.global_position.z > -Arena.HALF, "la víctima no atraviesa la pared")
	_run(120)


func test_clinch() -> void:
	var p: Fighter = main.player
	var f: Fighter = main.foe
	_place(p, f, 1.5)
	f.start_reaction("dazed", null, 1.0, 1.0)
	ok(f.is_vulnerable_to_special(), "aturdido = remate disponible")
	main._hit_log.clear()
	p.ctrl.special = true
	var min_d := 9.0
	for i in 70:
		main.sim_step(1.0 / 60.0)
		if i > 5 and i < 25:
			min_d = minf(min_d, p.global_position.distance_to(f.global_position))
	ok(p.move.get("name", "") == "clinch_knee" or main._hit_log.size() > 0, "el remate se ejecuta")
	ok(main._hit_log.size() == 1 and main._hit_log[0].reaction == "launch", "el rodillazo derriba")
	ok(min_d > 0.4 and min_d < 0.8, "la víctima se coloca a distancia de agarre (%.2f)" % min_d)
	_run(200)


func test_full_fight(lvl: int) -> void:
	main.difficulty = lvl
	main.scripted = false
	main.start_fight()
	main._set_phase("fight")
	var p: Fighter = main.player
	var f: Fighter = main.foe
	main._hit_log.clear()
	var min_dist := 99.0
	var nan := false
	var slide := 0.0
	var prev_feet := []
	var frames := 0
	var ai_attacks := 0
	var prev_state := ""
	for i in 60 * 70:
		frames = i
		if main.phase == "fight":
			var d := p.global_position.distance_to(f.global_position)
			var to := (f.global_position - p.global_position).normalized()
			p.ctrl.move = to if d > 1.3 else to.cross(Vector3.UP) * (0.5 if (i / 120) % 2 == 0 else -0.5)
			if i % 25 == 0 and d < 1.8:
				main._on_attack_down()
				main._on_attack_up()
			if i % 200 == 100:
				main._on_guard_down()
			if i % 200 == 150:
				main._on_guard_up()
		main.sim_step(1.0 / 60.0)
		if f.state == "attack" and prev_state != "attack":
			ai_attacks += 1
		prev_state = f.state
		if main.phase == "ko":
			main.phase_t += 1.0 / 60.0
		for fi in [p, f]:
			var fg := fi as Fighter
			for k in fg.rig.points:
				var v: Vector3 = fg.rig.points[k]
				if not v.is_finite():
					nan = true
			var lim := Arena.HALF
			ok(absf(fg.global_position.x) < lim and absf(fg.global_position.z) < lim, "dentro del patio") if i % 60 == 0 else null
		if not p.sync_target and not f.sync_target and main.phase == "fight":
			min_dist = minf(min_dist, p.global_position.distance_to(f.global_position))
		# pies apoyados: no deben moverse en el mundo
		var cur := []
		for fi in [p, f]:
			for ft in (fi as Fighter).feet:
				cur.append([ft.pos, ft.stepping or ft.air])
		if prev_feet.size() == cur.size():
			for j in cur.size():
				if not cur[j][1] and not prev_feet[j][1]:
					slide = maxf(slide, (cur[j][0] as Vector3).distance_to(prev_feet[j][0]))
		prev_feet = cur
		if main.phase == "result":
			break
	var hits := 0
	var blocks := 0
	for h in main._hit_log:
		if h.result == "hit":
			hits += 1
		elif h.result == "block":
			blocks += 1
	print("  nivel %s: %.1f s, %d impactos, %d bloqueos, vida %d / %d, distancia mínima %.2f, deslizamiento máx. de pie %.4f" % [
		main.LEVEL_NAMES[lvl], frames / 60.0, hits, blocks, p.hp, f.hp, min_dist, slide])
	ok(not nan, "sin valores no finitos")
	ok(hits >= 5, "hay intercambio de golpes")
	ok(min_dist > 0.4, "los cuerpos no se atraviesan")
	ok(slide < 0.0005, "los pies apoyados no patinan")
	var dist_r := {}
	for h in main._hit_log:
		var k2: String = ("IA " if h.attacker == f else "J ") + str(h.result) + " " + str(h.move) + " " + str(h.get("reaction", ""))
		dist_r[k2] = dist_r.get(k2, 0) + 1
	print("    ", dist_r)
	# iniciativa: con el jugador quieto, la IA debe atacar por su cuenta
	main.start_fight()
	main._set_phase("fight")
	var starts := 0
	var prev := ""
	for i in 60 * 10:
		p.ctrl.move = Vector3.ZERO
		main.sim_step(1.0 / 60.0)
		if f.state == "attack" and prev != "attack":
			starts += 1
		prev = f.state
		if main.phase != "fight":
			break
	ok(starts >= 2, "la IA toma la iniciativa (%d ataques en 10 s)" % starts)


func test_new() -> void:
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	var p: Fighter = main.player
	var f: Fighter = main.foe
	# golpe por contexto: pegado al rival sale un gancho; con atrás, empujón
	_place(p, f, 0.8)
	p.ctrl.move = Vector3.ZERO
	ok(p._choose("punch", false) == "hook", "pegado al rival: gancho")
	p.ctrl.move = Vector3(0, 0, 1)
	ok(p._choose("punch", false) == "shove", "atrás + golpe: empujón")
	p.ctrl.move = Vector3.ZERO
	_place(p, f, 1.4)
	ok(p._choose("punch", false) == "jab", "a media distancia: jab")
	# empujón contra la pared (azar fijo: la física secundaria usa randf)
	seed(7)
	p.reset(Vector3(0, 0, -2.6), Vector3(0, 0, -5))
	f.reset(Vector3(0, 0, -3.45), Vector3(0, 0, 0))
	main._hit_log.clear()
	p.start_move("shove")
	var splat := false
	for i in 60:
		main.sim_step(1.0 / 60.0)
		splat = splat or f.move.get("name", "") == "wall_splat"
	ok(main._hit_log.size() == 1 and main._hit_log[0].damage < 3.0, "el empujón casi no hace daño")
	ok(splat, "el empujón estampa contra la pared")
	_run(150)
	# esquiva lateral en el último momento → ventana de contraataque → uppercut
	_place(p, f, 1.25)
	main._hit_log.clear()
	f.start_move("cross")
	var dodged := false
	for i in 40:
		if not dodged and f.move_t >= 0.07:
			p.start_dodge(p.global_transform.basis.x)
			dodged = true
		main.sim_step(1.0 / 60.0)
	ok(main._hit_log.is_empty(), "la esquiva lateral evita el directo")
	ok(f.evaded, "el golpe queda marcado como esquivado")
	ok(p.counter_t > 0.0 or p.move.get("name", "") == "uppercut", "se abre la ventana de contraataque")
	p.ctrl.light = true
	var up := false
	for i in 50:
		main.sim_step(1.0 / 60.0)
		up = up or p.move.get("name", "") == "uppercut"
	ok(up, "el contraataque es un uppercut")
	ok(main._hit_log.size() >= 1 and main._hit_log[0].get("counter", false), "el uppercut cuenta como contragolpe")
	Engine.time_scale = 1.0
	main.slowmo_t = 0.0
	_run(160)
	# equilibrio: bloquear muchos golpes rompe la guardia
	_place(p, f, 1.3)
	p.posture = 0.0
	main._hit_log.clear()
	var broke := false
	for k in 8:
		if broke:
			break
		f.start_move("cross")
		for i in 30:
			p.ctrl.guard = true
			main.sim_step(1.0 / 60.0)
		for h in main._hit_log:
			if h.result == "guard_break":
				broke = true
		f.global_position = p.global_position + (f.global_position - p.global_position).normalized() * 1.3
	p.ctrl.guard = false
	ok(broke, "bloquear sin parar acaba rompiendo la guardia")
	_run(150)
	# lesiones visibles
	p.reset(Vector3(0, 0, 0.65), Vector3(0, 0, -1))
	f.reset(Vector3(0, 0, -0.65), Vector3(0, 0, 1))
	for k in 4:
		p.start_move("cross")
		_run(40)
		p.global_position = Vector3(0, 0, 0.65)
		f.global_position = Vector3(0, 0, -0.65)
	ok(f.head_dmg > 10.0, "los golpes a la cara suman daño de cabeza (%.1f)" % f.head_dmg)
	ok(f.rig.face.nose > 0.0, "la nariz sangra tras varios golpes")
	var marks := 0
	for d in f.rig._damage_parts.values():
		marks += (d.marks as Array).size()
	ok(marks > 0, "quedan marcas de los impactos en la piel")
	f.reset(Vector3(0, 0, -1), Vector3(0, 0, 1))
	ok(f.rig.face.nose == 0.0 and f.head_dmg == 0.0, "la revancha empieza sin heridas")
	_run(30)


func _skin_point(rig: FighterRig, bone: int, rest: Vector3) -> Vector3:
	return rig.model_skel.get_bone_pose(bone) * (rig._model_binds[bone] * rest)


func test_model() -> void:
	var p: Fighter = main.player
	var f: Fighter = main.foe
	var rig := p.rig
	ok(rig.model_skel != null and rig.model_skel.get_bone_count() == 16, "el jugador usa el modelo con 16 huesos")
	ok(rig.model_mesh.skin.get_bind_count() == 16, "la piel del modelo enlaza los 16 huesos")
	ok(f.rig.model_skel == null, "el rival sigue con el cuerpo procedimental")
	var hidden := true
	for part in rig._parts:
		hidden = hidden and not (rig._parts[part] as Node3D).visible
	ok(hidden, "las piezas procedimentales del jugador están ocultas")
	var j: Dictionary = rig.model_mesh.mesh.get_meta("joints")
	var jv := func(k: String) -> Vector3: return Vector3(j[k][0], j[k][1], j[k][2])
	var worst := 0.0
	var finite := true
	_place(p, f, 1.0)
	for mv in ["jab", "cross", "roundhouse", "spin_kick", "knee"]:
		p.start_move(mv)
		for k in 30:
			_run(1)
			for s in ["l", "r"]:
				var u := 4 if s == "l" else 7
				var t := 10 if s == "l" else 13
				# cada articulación cae en el mismo sitio desde los dos huesos que la comparten
				var e1 := _skin_point(rig, u, jv.call("el_" + s))
				var e2 := _skin_point(rig, u + 1, jv.call("el_" + s))
				var w1 := _skin_point(rig, u + 1, jv.call("wr_" + s))
				var k1 := _skin_point(rig, t, jv.call("knee_" + s))
				var k2 := _skin_point(rig, t + 1, jv.call("knee_" + s))
				worst = maxf(worst, maxf(e1.distance_to(e2), k1.distance_to(k2)))
				worst = maxf(worst, w1.distance_to(rig.local_points["hand_" + s]))
				worst = maxf(worst, e1.distance_to(rig.local_points["elbow_" + s]))
				finite = finite and e1.is_finite() and k1.is_finite()
		_run(30)
		_place(p, f, 1.0)
	ok(finite, "huesos del modelo sin valores inválidos durante golpes y patadas")
	ok(worst < 0.012, "codos, rodillas y muñecas del modelo coinciden con el rig (máx %.4f m)" % worst)
	rig.clear_damage()
	rig.add_mark(rig.points.chest + (-p.global_transform.basis.z) * 0.1, 0.8)
	rig.add_blood(rig.points.head, 0.6)
	ok(rig._model_marks.size() == 1 and rig._model_bloods.size() == 1, "los golpes marcan el modelo")
	var rp: Vector4 = rig._model_marks[0]
	ok(rp.y > 1.0 and rp.y < 1.6, "la marca del pecho cae a la altura del pecho del modelo (%.2f)" % rp.y)
	rig.clear_damage()
	ok(rig._model_marks.is_empty() and rig._model_bloods.is_empty(), "la revancha limpia el modelo")


func _body_inside(f: Fighter) -> bool:
	var back := f.global_transform.basis.z
	back.y = 0
	back = back.normalized()
	var n: String = f.move.get("name", "")
	var lying := (n == "launch" and f.move_t > 0.3 and f.move_t < 1.6) or (n == "ko" and f.move_t > 0.3)
	var pts := [f.global_position]
	if lying:
		pts.append(f.global_position + back * 0.9)
		pts.append(f.global_position - back * 0.8)
	for q in pts:
		if Arena.constrain(q, 0.1).distance_to(q) > 0.03:
			return false
	return true


func test_combos() -> void:
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	var p: Fighter = main.player
	var f: Fighter = main.foe
	# machacar GOLPE: serie larga que el rival termina rompiendo
	_place(p, f, 1.1)
	main._hit_log.clear()
	var escaped := false
	for i in 240:
		if i % 6 == 0:
			p.ctrl.punch = true
		main.sim_step(1.0 / 60.0)
		for h in main._hit_log:
			if h.get("escape", false):
				escaped = true
		if escaped:
			break
	var names := {}
	var streak := 0
	var best := 0
	for h in main._hit_log:
		names[h.move] = true
		if h.result == "hit":
			streak += 1
			best = maxi(best, streak)
		else:
			streak = 0
	ok(best >= 6, "machacar GOLPE encadena una serie larga (%d golpes)" % best)
	ok(names.has("cross") and names.has("hook") and names.has("body_hook"), "la serie mezcla directo, gancho y gancho al cuerpo")
	ok(escaped, "tras %d golpes el rival sale despedido y se libera" % Fighter.ESCAPE_HITS)
	_run(120)
	# PATADA en mitad de la serie la remata
	_place(p, f, 1.1)
	main._hit_log.clear()
	for i in 150:
		if i in [0, 10, 20, 30]:
			p.ctrl.punch = true
		if i == 42:
			p.ctrl.kick = true
		main.sim_step(1.0 / 60.0)
	var kicked := false
	for h in main._hit_log:
		if h.move in ["roundhouse", "spin_kick"] and h.result == "hit":
			kicked = true
	ok(kicked, "una patada en mitad de la serie remata")
	_run(160)
	# patada baja sola: dobla la pierna
	_place(p, f, 1.3)
	main._hit_log.clear()
	p.ctrl.kick = true
	_run(40)
	ok(main._hit_log.size() == 1 and main._hit_log[0].reaction == "hit_leg", "PATADA a media distancia: patada baja que dobla la pierna")
	_run(80)
	# derribos junto a la pared y la jardinera: el cuerpo nunca entra en ellas
	var spots := [
		[Vector3(0, 0, -2.9), Vector3(0, 0, -3.9)],
		[Vector3(3.0, 0, 0), Vector3(4.0, 0, 0)],
		[Vector3(-1.7, 0, 1.7), Vector3(-2.6, 0, 2.6)],
		[Vector3(-3.0, 0, -3.0), Vector3(-3.9, 0, -3.9)],
	]
	var all_inside := true
	for sp in spots:
		p.reset(sp[0], sp[1])
		f.reset(sp[1], sp[0])
		p.start_move("spin_kick")
		for i in 150:
			main.sim_step(1.0 / 60.0)
			if not _body_inside(f) or not _body_inside(p):
				all_inside = false
		f.hp = f.max_hp
		_run(60)
	ok(all_inside, "derribado junto a pared o jardinera: el cuerpo no las atraviesa")
	# KO contra la pared
	p.reset(Vector3(0, 0, -2.8), Vector3(0, 0, -4))
	f.reset(Vector3(0, 0, -3.8), Vector3(0, 0, 0))
	f.hp = 1.0
	p.start_move("push_kick")
	p.charging = false
	var ko_inside := true
	for i in 200:
		main.sim_step(1.0 / 60.0)
		if not _body_inside(f):
			ko_inside = false
	ok(f.state == "ko", "KO contra la pared")
	ok(ko_inside, "el cuerpo del KO queda dentro del patio")
	Engine.time_scale = 1.0
	main.slowmo_t = 0.0


func test_v4() -> void:
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	var p: Fighter = main.player
	var f: Fighter = main.foe
	_place(p, f, 1.1)
	# física: un directo a la cara gira la cabeza y afloja el tono muscular
	p.start_move("cross")
	var max_head := 0.0
	var min_tone := 1.0
	for i in 40:
		main.sim_step(1.0 / 60.0)
		max_head = maxf(max_head, f.phys_value("head_rot").length())
		min_tone = minf(min_tone, f.tone)
	ok(max_head > 6.0, "la cabeza cede con el impacto (%.1f°)" % max_head)
	ok(min_tone < 0.7, "el cuerpo se afloja al recibir (tono %.2f)" % min_tone)
	_run(90)
	ok(f.phys_value("head_rot").length() < 3.0, "la física vuelve a reposo")
	var hl: String = root.get_node("Haptics").last
	ok(hl in ["light", "medium", "heavy", "counter"], "patrón de vibración por golpe (%s)" % hl)
	# remate de cámara al derribar con la patada giratoria
	main.scripted = true
	_place(p, f, 1.1)
	main.cam.shot_t = -1.0
	var shot := false
	p.start_move("spin_kick")
	p.charging = false
	main.phase = "fight"
	for i in 60:
		main.sim_step(1.0 / 60.0)
		shot = shot or main.cam.shot_t >= 0.0
	ok(shot, "derribo del jugador → plano de remate")
	Engine.time_scale = 1.0
	main.slowmo_t = 0.0
	ok(main._rec.size() > 30, "se graban los últimos segundos para la repetición")
	# repetición: se reproduce sin errores y termina en el resultado
	main.scripted = false
	main._start_replay()
	var steps := 0
	while main.phase == "replay" and steps < 2000:
		main._replay_update(1.0 / 60.0)
		steps += 1
	ok(main.phase == "result", "la repetición termina y muestra el resultado (%d pasos)" % steps)
	main.scripted = true
	main._result_root.visible = false
	Engine.time_scale = 1.0


func test_audio() -> void:
	var sfx: Node = root.get_node("Sfx")
	var expected := {"hit_l": 4, "hit_m": 4, "hit_h": 4, "hit_b": 3, "hit_k": 3, "block": 3, "step": 4, "parry": 2,
		"fall": 3, "wall": 3, "ko": 2, "ui_tap": 2, "gong": 2, "win": 2, "lose": 2, "whoosh_p": 3, "whoosh_k": 3,
		"effort": 4, "pain": 4, "winded": 3, "scream": 3, "breath": 2, "spit": 3,
		"vo_combate": 2, "vo_victoria": 2, "vo_derrota": 2, "syn_hit_l": 4, "syn_wet": 3, "syn_parry": 1}
	for b in expected:
		ok(sfx.bank_size(b) == expected[b], "banco de sonido «%s» cargado completo (%d/%d)" % [b, sfx.bank_size(b), expected[b]])
	ok(sfx.music_a.stream != null and sfx.music_b.stream != null and sfx.ambience.stream != null, "música y ambiente cargados")
	ok(sfx.music_b.stream.get_length() > 120.0, "la música de combate dura %.0f s" % sfx.music_b.stream.get_length())
	# nunca la misma variante dos veces seguidas
	var repeats := 0
	var prev_stream: AudioStream = null
	for i in 40:
		sfx.play("hit_m", -80.0)
		var st: AudioStream = sfx._players[(sfx._next + sfx._players.size() - 1) % sfx._players.size()].stream
		if st == prev_stream:
			repeats += 1
		prev_stream = st
	ok(repeats == 0, "ninguna variante se repite dos veces seguidas")
	# las voces respetan la pausa mínima por hablante
	sfx._voice_t.clear()
	var a: bool = sfx.voice("player", "pain", -80.0, 5.0)
	var b2: bool = sfx.voice("player", "pain", -80.0, 5.0)
	var c: bool = sfx.voice("foe", "pain", -80.0, 5.0)
	ok(a and not b2 and c, "un hablante no se pisa a sí mismo, pero sí al otro")


func test_props() -> void:
	main.set_stage("patio")
	var arena: Arena = main.arena
	var kinds := {}
	for rb in arena.props:
		if rb is Breakable:
			kinds[(rb as Breakable).kind] = int(kinds.get((rb as Breakable).kind, 0)) + 1
	ok(kinds.get("crate", 0) >= 3 and kinds.get("jar", 0) >= 2 and kinds.has("barrel") and kinds.has("bucket"),
		"el escenario tiene cajas, tinajas, barriles y cubos: %s" % str(kinds))
	var crate: Breakable = null
	var jar: Breakable = null
	var barrel: Breakable = null
	for rb in arena.props:
		var b := rb as Breakable
		if b.kind == "crate" and crate == null and b.home.origin.y < 0.1:
			crate = b
		elif b.kind == "jar" and jar == null:
			jar = b
		elif b.kind == "barrel" and barrel == null:
			barrel = b
	var mi := crate.find_children("*", "MeshInstance3D", true, false)
	ok(mi.size() > 0 and (mi[0] as MeshInstance3D).mesh.get_aabb().size.x > 0.5, "la caja usa la malla de Blender (0,55 m)")
	ok(crate.get_child_count() >= 2 and crate.find_children("*", "CollisionShape3D", true, false)[0].shape is BoxShape3D,
		"forma de colisión primitiva (caja), nunca trimesh")
	# un golpe flojo no la rompe; uno fuerte sí
	var before: int = main.props_broken
	var waves: int = main.fx.shockwaves
	crate.hit(2.0, Vector3.RIGHT)
	ok(not crate.is_broken, "un toque no rompe la caja")
	main._crush_props(crate.global_position, 0.3, 14.0)
	ok(crate.is_broken, "caer encima rompe la caja")
	ok(main.props_broken >= before + 1, "la rotura avisa al juego (sonido, polvo, vibración)")
	ok(main.fx.shockwaves > waves, "la rotura lanza la onda expansiva (Effekseer)")
	ok(ResourceLoader.exists(ImpactFx.RING_EFFECT) and ClassDB.class_exists("EffekseerEmitter3D"), "el efecto de Effekseer está importado y el plugin cargado")
	ok(crate._debris.size() == 7, "la caja suelta 7 tablas")
	ok(not crate._visual.visible, "la caja intacta desaparece al romperse")
	ok(crate._debris[0].linear_velocity.length() > 1.5, "las tablas salen despedidas (Jolt las mueve después)")
	jar.hit(20.0, Vector3.FORWARD)
	ok(jar.is_broken and jar._debris.size() == 8, "la tinaja se hace 8 tiestos")
	barrel.hit(40.0, Vector3.FORWARD)
	ok(not barrel.is_broken, "el barril no se rompe: rueda")
	# los tiestos no chocan con los luchadores (capa 8)
	ok(jar._debris[0].collision_layer == 8 and (main.player.collision_mask & 8) == 0, "los restos no estorban a los luchadores")
	arena.reset_props()
	ok(not crate.is_broken and crate._visual.visible and crate._debris.is_empty() and crate.global_transform.origin.distance_to(crate.home.origin) < 0.01,
		"reiniciar el asalto deja la caja intacta en su sitio")
	# el luchador que sale despedido contra una caja la daña
	var f: Fighter = main.foe
	var hp0 := crate.hp
	f.reset(crate.global_position + Vector3(-0.75, 0, 0), Vector3(1, 0, crate.global_position.z))
	f.start_reaction("stagger", null, 1.0, 1.0)
	f.move_basis = Basis(Vector3.UP, PI * 0.5)
	for i in 30:
		main.sim_step(1.0 / 60.0)
	ok(crate.hp < hp0 or crate.is_broken or crate.global_position.distance_to(crate.home.origin) > 0.05, "un cuerpo que sale despedido golpea la caja")
	arena.reset_props()



func test_stage() -> void:
	var before_stage: String = main.stage
	main.set_stage("cantera")
	var arena: Arena = main.arena
	ok(arena.stage == "cantera" and arena.get_script().resource_path.ends_with("cantera.gd"), "el menú cambia a La Cantera")
	ok(ClassDB.class_exists("Terrain3D") and arena.get("terrain") != null, "la cantera usa Terrain3D")
	if arena.get("terrain") != null:
		var t: Node = arena.get("terrain")
		ok(absf(float(t.get("data").call("get_height", Vector3(0, 0, 0)))) < 0.01, "el centro del terreno es llano (altura 0)")
		ok(float(t.get("data").call("get_height", Vector3(0, 0, -30))) > 6.0, "las paredes de la cantera suben en bancales")
	ok(not Arena.planter and Arena.constrain(Arena.TREE, 0.3).distance_to(Arena.TREE) < 0.01, "en la cantera no hay jardinera")
	var walls := 0
	for n in arena.get_children():
		if n is StaticBody3D and n.is_in_group("wall"):
			walls += 1
	ok(walls == 4, "cuatro paredes invisibles en el borde (%d)" % walls)
	ok(arena.props.size() >= 8, "la cantera tiene sus objetos rompibles")
	var hooked := true
	for rb in arena.props:
		hooked = hooked and (rb as Breakable).broken.is_connected(main._on_prop_broken)
	ok(hooked, "los objetos de la cantera avisan al juego al romperse")
	# empujón contra la pared también en la cantera
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	var p: Fighter = main.player
	var f: Fighter = main.foe
	p.reset(Vector3(0, 0, -2.6), Vector3(0, 0, -5))
	f.reset(Vector3(0, 0, -3.45), Vector3(0, 0, 0))
	p.start_move("shove")
	var splat := false
	for i in 60:
		main.sim_step(1.0 / 60.0)
		splat = splat or f.move.get("name", "") == "wall_splat"
	ok(splat, "en la cantera el empujón también estampa contra la pared de roca")
	main.set_stage("patio")
	ok(main.arena.stage == "patio" and Arena.planter, "se puede volver a la azotea")
	main.set_stage(before_stage)


func test_powers() -> void:
	const PATH := "res://powers/ceniza/erupcion_brasas/erupcion_brasas.tscn"
	ok(ResourceLoader.exists(PATH), "la habilidad demo existe como escena .tscn")
	var ps: PackedScene = load(PATH)
	var pw: PowerFx = ps.instantiate()
	ok(pw is PowerFx, "la habilidad extiende PowerFx")
	main.world.add_child(pw)
	var anim: AnimationPlayer = pw.get_node("Anim")
	ok(anim.has_animation("cast") and absf(anim.get_animation("cast").length - 3.4) < 0.01, "línea de tiempo «cast» de 3.4 s")
	# materiales y partículas son recursos propios, editables por separado
	var external := true
	var total := 0
	for n in pw.find_children("*", "", true, false):
		if n is MeshInstance3D and n.material_override:
			external = external and n.material_override.resource_path.begins_with("res://powers/")
		if n is GPUParticles3D:
			total += n.amount
			external = external and n.process_material.resource_path.ends_with(".tres")
	ok(external, "materiales y partículas guardados como .tres editables")
	ok(total <= 300, "presupuesto de partículas en calidad alta (%d <= 300)" % total)
	var src := FileAccess.get_file_as_string("res://powers/ceniza/erupcion_brasas/erupcion_brasas.gd")
	ok(not src.contains("Fighter") and not src.contains("resolve_hit"), "el efecto no toca la lógica de combate")
	# reproducir: señales en orden y en su momento
	var log := []
	pw.released.connect(func(_o, _d): log.append(["released", anim.current_animation_position]))
	pw.impact.connect(func(p, _s): log.append(["impact", anim.current_animation_position, p]))
	pw.finished.connect(func(): log.append(["finished", 0.0]))
	PowerFx.quality = 2
	pw.play(Vector3(1, 0, 2), Vector3(0, 0, -1))
	for i in 130:
		anim.advance(1.0 / 30.0)
		pw._process(1.0 / 30.0)
	var names := log.map(func(e): return e[0])
	ok(names == ["released", "impact", "finished"], "señales: suelta → impacto → fin (%s)" % [names])
	if names.size() == 3:
		ok(absf(log[0][1] - 0.62) < 0.04 and absf(log[1][1] - 0.8) < 0.04, "suelta a 0.62 s e impacto a 0.80 s")
		ok((log[1][2] as Vector3).distance_to(Vector3(1, 0, -1.5)) < 0.05, "el impacto cae 3.5 m delante del lanzador")
	ok(not pw.playing, "al terminar deja de reproducirse")
	# calidad baja: sin calima, sin humo, sin luces dinámicas, mitad de partículas
	PowerFx.quality = 0
	pw.play(Vector3.ZERO, Vector3(1, 0, 0))
	anim.advance(0.7)
	pw._process(0.016)
	ok(not pw.haze.visible and not pw.smoke.visible, "calidad baja: sin calima ni humo")
	ok(not pw.charge_light.visible and not pw.erupt_light.visible, "calidad baja: sin luces dinámicas")
	ok(is_equal_approx(pw.sparks.amount_ratio, 0.5), "calidad baja: mitad de partículas")
	PowerFx.quality = 2
	pw.queue_free()


func test_pulso() -> void:
	const PATH := "res://powers/nico/pulso_prismatico/pulso_prismatico.tscn"
	ok(ResourceLoader.exists(PATH), "Pulso Prismático existe como escena .tscn")
	var pw: PowerFx = (load(PATH) as PackedScene).instantiate()
	main.world.add_child(pw)
	var anim: AnimationPlayer = pw.get_node("Anim")
	ok(anim.has_animation("cast") and absf(anim.get_animation("cast").length - 1.5) < 0.01, "pulso: línea de tiempo de 1.5 s")
	var external := true
	var total := 0
	var crystal_mesh := false
	for n in pw.find_children("*", "", true, false):
		if n is MeshInstance3D and n.material_override:
			external = external and n.material_override.resource_path.begins_with("res://powers/")
		if n is GPUParticles3D:
			total += n.amount
			external = external and n.process_material.resource_path.ends_with(".tres")
			crystal_mesh = crystal_mesh or not (n.draw_pass_1 is QuadMesh)
	ok(external, "pulso: materiales y partículas en .tres propios")
	ok(total <= 200, "pulso: presupuesto de partículas (%d <= 200)" % total)
	ok(crystal_mesh, "pulso: los cristales del impacto son mallas reales, no sprites")
	var src := FileAccess.get_file_as_string("res://powers/nico/pulso_prismatico/pulso_prismatico.gd")
	ok(not src.contains("Fighter") and not src.contains("resolve_hit"), "pulso: el efecto no toca la lógica de combate")
	ok(pw.move_name == "power_pulso" and pw.guard_break and not pw.unblockable, "pulso: rompe guardia pero se puede cubrir")
	var log := []
	pw.released.connect(func(_o, _d): log.append(["released", anim.current_animation_position]))
	pw.impact.connect(func(pt, _s): log.append(["impact", anim.current_animation_position, pt]))
	pw.finished.connect(func(): log.append(["finished", 0.0]))
	PowerFx.quality = 2
	pw.reach = 2.6
	pw.play(Vector3(0, 0, 1), Vector3(1, 0, 0))
	for i in 60:
		anim.advance(1.0 / 30.0)
		pw._process(1.0 / 30.0)
	var names := log.map(func(e): return e[0])
	ok(names == ["released", "impact", "finished"], "pulso: suelta → impacto → fin (%s)" % [names])
	if names.size() == 3:
		ok(absf(log[0][1] - 0.38) < 0.04 and absf(log[1][1] - 0.48) < 0.04, "pulso: suelta a 0.38 s e impacto a 0.48 s")
		ok((log[1][2] as Vector3).distance_to(Vector3(2.6, 0, 1)) < 0.05, "pulso: el impacto cae a la distancia pedida")
	ok(not pw.playing and not pw.get_node("Hit").visible, "pulso: al terminar se oculta")
	# cancelar a mitad de carga: todo oculto, sin señal de impacto
	log.clear()
	pw.play(Vector3.ZERO, Vector3(0, 0, -1))
	anim.advance(0.2)
	pw._process(0.016)
	pw.cancel()
	anim.advance(0.5)
	ok(not pw.playing and not pw.visible and log.is_empty(), "pulso: cancelar a mitad de carga no deja restos ni impacto")
	pw.queue_free()


func test_power_director() -> void:
	var d: PowerDirector = main.powers
	var p: Fighter = main.player
	var f: Fighter = main.foe
	ok(d.fxs.has(p) and d.fxs.has(f), "cada luchador tiene su habilidad cargada")
	ok((d.fxs[p] as PowerFx).move_name == "power_pulso" and (d.fxs[f] as PowerFx).move_name == "power_brasa",
		"Nico → Pulso Prismático · Ceniza → Erupción de Brasas")
	main.start_fight()
	main.phase = "fight"
	main.scripted = true
	ok(d.frac(p) == 0.0 and not d.is_ready(p), "la energía empieza vacía")
	# golpear carga energía a ambos
	_place(p, f, 1.2)
	p.start_move("jab")
	_run(40)
	ok(d.frac(p) > 0.0 and d.frac(f) > 0.0, "un golpe carga energía al que pega y al que recibe (%.2f / %.2f)" % [d.frac(p), d.frac(f)])
	# sin energía no se lanza
	_run(60)
	p.ctrl.power = true
	_run(5)
	ok(p.move.get("name", "") != "power_pulso", "sin la barra llena no se lanza")
	# barra llena → Pulso Prismático golpea a distancia y rompe la guardia
	_place(p, f, 3.0)
	_run(10)
	d.meter[p] = PowerDirector.MAX
	ok(d.is_ready(p), "barra llena: poder listo")
	f.ctrl.guard = true
	main._hit_log.clear()
	var hp0 := f.hp
	p.ctrl.power = true
	_run(2)
	ok(p.move.get("name", "") == "power_pulso", "el botón lanza el movimiento del poder")
	ok(d.frac(p) == 0.0, "lanzar gasta toda la barra")
	_run(60, func(_i): f.ctrl.guard = true)
	var hits: Array = main._hit_log.filter(func(h): return h.get("power", false))
	ok(hits.size() == 1, "el poder conecta una sola vez a 3 m (%d)" % hits.size())
	if hits.size() == 1:
		ok(hits[0].result == "guard_break", "el pulso rompe la guardia (%s)" % hits[0].result)
	f.ctrl.guard = false
	_run(120)
	# Erupción de Brasas: imparable aunque se cubra
	_place(p, f, 3.2)
	_run(10)
	d.meter[f] = PowerDirector.MAX
	main._hit_log.clear()
	hp0 = p.hp
	f.ctrl.power = true
	_run(90, func(_i): p.ctrl.guard = true)
	hits = main._hit_log.filter(func(h): return h.get("power", false))
	ok(hits.size() == 1 and hits[0].result == "hit", "la erupción atraviesa la guardia")
	ok(p.hp < hp0 - 15.0, "la erupción hace daño fuerte (%.0f)" % (hp0 - p.hp))
	ok(d.frac(f) == 0.0, "el poder no recarga a quien lo lanza")
	p.ctrl.guard = false
	_run(150)
	# si le golpean durante la carga, el poder se cancela
	_place(p, f, 1.1)
	_run(10)
	d.meter[f] = PowerDirector.MAX
	f.ctrl.power = true
	_run(3)
	ok(d.is_casting(f), "Ceniza está cargando la erupción")
	main._hit_log.clear()
	p.start_move("jab")
	_run(60)
	var interrupted: bool = main._hit_log.filter(func(h): return h.get("power", false)).is_empty()
	ok(interrupted and not (d.fxs[f] as PowerFx).playing, "un golpe durante la carga cancela el poder")
	_run(120)
	# la IA usa su poder cuando lo tiene
	main.scripted = false
	main.start_fight()
	main._set_phase("fight")
	_place(p, f, 2.6)
	var used := false
	for i in 60 * 8:
		d.meter[f] = PowerDirector.MAX if not used else d.meter[f]
		p.ctrl.move = Vector3.ZERO
		p.ctrl.guard = false
		main.sim_step(1.0 / 60.0)
		used = used or f.move.get("name", "") == "power_brasa"
		if used or main.phase != "fight":
			break
	ok(used, "la IA lanza su poder cuando la barra está llena")
	main.scripted = true
	main.start_fight()
	main.phase = "fight"
