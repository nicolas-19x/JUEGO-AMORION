extends SceneTree
## Vista previa de efectos Effekseer: rejilla de emisores, capturas en varios instantes.
var names := ["Particles", "Simple_Ring_Shape1", "Simple_Ring_Shape2", "Simple_Sprite_BillBoard", "Simple_Turbulence_Fireworks",
	"Simple_Turbulence_Particles", "Simple_Distortion", "Simple_Ribbon_Sword", "Simple_Track1", "Simple_GeneratingPosition1"]
var frame := 0
var out := "/tmp"

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.1, 0.14)
	we.environment = env
	w.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6, 26)
	w.add_child(cam)
	cam.look_at(Vector3(0, 2, 0))
	for i in names.size():
		var e = ClassDB.instantiate("EffekseerEmitter3D")
		e.effect = load("res://assets/fx/efk/%s.efkefc" % names[i])
		e.position = Vector3((i % 5 - 2) * 9.0, 7.0 if i < 5 else -2.0, 0)
		e.autoplay = true
		w.add_child(e)
		var l := Label3D.new()
		l.text = names[i]
		l.position = e.position + Vector3(0, -2.6, 0)
		l.font_size = 64
		w.add_child(l)

func _process(_d: float) -> bool:
	frame += 1
	if frame in [10, 30, 60, 100]:
		root.get_texture().get_image().save_png("%s/efk_%03d.png" % [out, frame])
	return frame >= 100
