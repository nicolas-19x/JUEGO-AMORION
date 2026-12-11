extends SceneTree
## Tráiler de CONTACTO grabado con el movie writer de Godot (sonido incluido).
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 \
##     --write-movie /ruta/trailer.avi --fixed-fps 30 -s res://tests/trailer.gd
##   ffmpeg -i /ruta/trailer.avi -c:v libx264 -crf 22 -pix_fmt yuv420p -c:a aac trailer.mp4
## Guion (fotogramas a 30 fps):
##   0-110    La Cantera: plano que gira alrededor de los luchadores, título
##   110-330  combate en la cantera
##   330-450  Azotea del Farol: patada que lanza al rival contra las cajas
##   450-820  combate en la azotea hasta el KO y la repetición
##   820-900  cierre

var main: Node
var frame := 0
var orbit := Camera3D.new()
var layer := CanvasLayer.new()
var title := Label.new()
var sub := Label.new()
var shade := ColorRect.new()
var _ko_seen := -1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.add_child(orbit)
	layer.layer = 50
	root.add_child(layer)
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	for l in [title, sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("shadow_offset_x", 3)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.modulate.a = 0.0
		layer.add_child(l)
	title.add_theme_font_size_override("font_size", 120)
	title.add_theme_color_override("font_color", Color(1, 0.93, 0.84))
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(1, 0.82, 0.64))


func _caption(t: String, s: String, hold: float) -> void:
	title.text = t
	sub.text = s
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l in [title, sub]:
		l.size = Vector2(1280, 160)
		l.position = Vector2(0, 200 if l == title else 360)
		var tw: Tween = l.create_tween()
		tw.tween_property(l, "modulate:a", 1.0, 0.35)
		tw.tween_interval(hold)
		tw.tween_property(l, "modulate:a", 0.0, 0.5)


func _lower(s: String, hold: float) -> void:
	# rótulo pequeño abajo a la izquierda
	sub.text = s
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.size = Vector2(1100, 60)
	sub.position = Vector2(60, 610)
	var tw := sub.create_tween()
	tw.tween_property(sub, "modulate:a", 1.0, 0.3)
	tw.tween_interval(hold)
	tw.tween_property(sub, "modulate:a", 0.0, 0.4)


func _hide_ui() -> void:
	main._menu_root.visible = false
	main.touch.visible = false
	main._hint.visible = false


func _bot() -> void:
	var p = main.player
	var f = main.foe
	var d: float = p.global_position.distance_to(f.global_position)
	var to: Vector3 = (f.global_position - p.global_position).normalized()
	p.ctrl.move = to if d > 1.3 else to.cross(Vector3.UP) * (0.4 if (frame / 90) % 2 == 0 else -0.4)
	if frame % 7 == 0 and d < 1.6:
		main._on_attack_down()
		main._on_attack_up()
	if frame % 37 == 0 and d < 1.7:
		main._on_kick_down()
		main._on_kick_up()


func _cut_flash() -> void:
	shade.color = Color(0, 0, 0, 1)
	shade.create_tween().tween_property(shade, "color:a", 0.0, 0.25)


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		main.set_stage("cantera")
		main.difficulty = 1
		main.player.reset(Vector3(-0.55, 0, 0.7), Vector3(0.55, 0, -0.7))
		main.foe.reset(Vector3(0.55, 0, -0.7), Vector3(-0.55, 0, 0.7))
		orbit.current = true
		_hide_ui()
		_caption("CONTACTO", "versión 0.7", 2.2)
	if frame < 110:
		_hide_ui()
		var a := deg_to_rad(-70.0 + frame * 0.75)
		var r := 6.5 - frame * 0.02
		orbit.fov = 50
		orbit.look_at_from_position(Vector3(sin(a) * r, 2.4 - frame * 0.008, cos(a) * r), Vector3(0, 1.0, 0))
	if frame == 110:
		_cut_flash()
		main.cam.current = true
		main.start_fight()
		_hide_ui()
		_lower("Nuevo escenario: La Cantera", 2.5)
	if frame > 110 and frame < 330:
		_hide_ui()
		if main.phase == "fight":
			_bot()
	if frame == 330:
		# patada frontal contra las cajas apiladas de la cantera
		_cut_flash()
		main.set_stage("patio")
		main.start_fight()
		_hide_ui()
		main.phase = "fight"
		main.player.reset(Vector3(2.0, 0, -1.25), Vector3(5, 0, -1.25))
		main.foe.reset(Vector3(2.85, 0, -1.25), Vector3(0, 0, -1.25))
		main.scripted = true
		_lower("Objetos de Blender que se rompen con física Jolt", 2.6)
	if frame > 330 and frame < 450:
		main.scripted = true
		if frame == 340:
			main.player.start_move("push_kick")
			main.player.charging = false
		orbit.current = true
		_hide_ui()
		var c := Vector3(3.0, 0.8, -1.25)
		var a2 := deg_to_rad(25.0 + (frame - 330) * 0.15)
		orbit.fov = 48
		orbit.look_at_from_position(c + Vector3(sin(a2) * 3.6, 0.7, cos(a2) * 3.6), c)
	if frame == 450:
		_cut_flash()
		main.scripted = false
		main.cam.current = true
		main.start_fight()
		main.foe.hp = 34.0
		_hide_ui()
		_lower("Azotea del Farol · hasta el KO", 2.0)
	if frame > 450 and frame < 820:
		_hide_ui()
		if main.phase == "fight":
			_bot()
		if main.phase == "ko" and _ko_seen < 0:
			_ko_seen = frame
	if frame == 820:
		var tw := shade.create_tween()
		tw.tween_property(shade, "color:a", 0.85, 0.5)
		_caption("CONTACTO", "Android · Godot 4.6 · Jolt · Terrain3D · Effekseer · Blender", 2.0)
	return frame >= 900
