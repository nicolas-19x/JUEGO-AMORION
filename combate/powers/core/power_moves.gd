class_name PowerMoves
extends RefCounted
## Poses de lanzamiento de los poderes (mismo formato que FighterMoves).
## No llevan «hit»: el daño lo resuelve PowerDirector cuando el efecto avisa
## con su señal impact. Así la animación y el efecto quedan sincronizados por
## tiempo, y el combate no necesita saber nada del efecto.


static func add_to(m: Dictionary) -> void:
	# CENIZA · «Erupción de Brasas»: cargar el puño junto a la cadera (0.62 s),
	# soltar un directo enorme hacia delante y quedarse clavado.
	m["power_brasa"] = {
		"dur": 1.3, "kind": "attack", "cancel": 1.3, "ender": true, "track": 0.45,
		"power": true,
		"kf": [
			{"t": 0.0},
			{"t": 0.2, "e": "io", "hips_pos": Vector3(0, -0.17, 0.06), "hips_rot": Vector3(0, -42, 0),
				"spine_rot": Vector3(-6, 0, 0), "chest_rot": Vector3(-4, -30, 0), "head_rot": Vector3(-10, 22, 0),
				"hand_r": Vector3(0.24, 1.08, 0.14), "elbow_r": Vector3(1, -0.4, 0.5),
				"hand_l": Vector3(-0.06, 1.42, -0.46), "elbow_l": Vector3(-0.5, -0.8, -0.1),
				"knee_l": Vector3(-0.35, 0, -1), "knee_r": Vector3(0.4, 0, -1)},
			{"t": 0.48, "e": "io", "hips_pos": Vector3(0, -0.22, 0.08), "hips_rot": Vector3(0, -46, 0),
				"spine_rot": Vector3(-4, 0, 0), "chest_rot": Vector3(-2, -34, 0), "head_rot": Vector3(-12, 26, 0),
				"hand_r": Vector3(0.26, 1.02, 0.2), "elbow_r": Vector3(1, -0.4, 0.55),
				"hand_l": Vector3(-0.04, 1.38, -0.5), "elbow_l": Vector3(-0.5, -0.8, -0.1),
				"knee_l": Vector3(-0.4, 0, -1), "knee_r": Vector3(0.45, 0, -1)},
			{"t": 0.62, "e": "in", "hips_pos": Vector3(0, -0.16, -0.1), "hips_rot": Vector3(0, 12, 0),
				"spine_rot": Vector3(-9, 0, 0), "chest_rot": Vector3(-8, 30, 0), "head_rot": Vector3(-8, -16, 0),
				"hand_r": Vector3(0.0, 1.58, -0.74), "elbow_r": Vector3(1, -0.3, 0.2),
				"hand_l": Vector3(-0.14, 1.46, -0.1), "elbow_l": Vector3(-0.6, -1.0, 0.3)},
			{"t": 0.95, "e": "out", "hips_pos": Vector3(0, -0.15, -0.1), "hips_rot": Vector3(0, 10, 0),
				"spine_rot": Vector3(-8, 0, 0), "chest_rot": Vector3(-7, 26, 0), "head_rot": Vector3(-8, -14, 0),
				"hand_r": Vector3(0.02, 1.56, -0.68), "elbow_r": Vector3(1, -0.3, 0.2),
				"hand_l": Vector3(-0.14, 1.46, -0.1)},
			{"t": 1.3},
		],
		"root": [[0.0, 0.0], [0.48, -0.06], [0.66, 0.24], [1.3, 0.27]],
	}
	# NICO · «Pulso Prismático»: preparar la palma atrás apuntando con la otra
	# mano (0.38 s) y disparar la palma recta; corto y seco.
	m["power_pulso"] = {
		"dur": 1.0, "kind": "attack", "cancel": 1.0, "ender": true, "track": 0.3,
		"power": true,
		"kf": [
			{"t": 0.0},
			{"t": 0.12, "e": "out", "hips_pos": Vector3(0, -0.12, 0.05), "hips_rot": Vector3(0, -38, 0),
				"chest_rot": Vector3(-4, -26, 0), "head_rot": Vector3(-6, 18, 0),
				"hand_r": Vector3(0.22, 1.46, 0.2), "elbow_r": Vector3(1, -0.2, 0.5),
				"hand_l": Vector3(-0.04, 1.58, -0.52), "elbow_l": Vector3(-0.4, -0.6, 0.0)},
			{"t": 0.32, "e": "io", "hips_pos": Vector3(0, -0.14, 0.07), "hips_rot": Vector3(0, -42, 0),
				"chest_rot": Vector3(-4, -30, 0), "head_rot": Vector3(-6, 22, 0),
				"hand_r": Vector3(0.24, 1.44, 0.24), "elbow_r": Vector3(1, -0.2, 0.55),
				"hand_l": Vector3(-0.03, 1.58, -0.54), "elbow_l": Vector3(-0.4, -0.6, 0.0)},
			{"t": 0.4, "e": "in", "hips_pos": Vector3(0, -0.13, -0.12), "hips_rot": Vector3(0, 10, 0),
				"spine_rot": Vector3(-6, 0, 0), "chest_rot": Vector3(-6, 28, 0), "head_rot": Vector3(-6, -14, 0),
				"hand_r": Vector3(0.02, 1.52, -0.8), "elbow_r": Vector3(1, -0.2, 0.2),
				"hand_l": Vector3(-0.14, 1.44, -0.08), "elbow_l": Vector3(-0.6, -1.0, 0.3)},
			{"t": 0.7, "e": "out", "hips_pos": Vector3(0, -0.12, -0.1), "hips_rot": Vector3(0, 8, 0),
				"chest_rot": Vector3(-5, 24, 0), "head_rot": Vector3(-6, -12, 0),
				"hand_r": Vector3(0.03, 1.52, -0.74), "elbow_r": Vector3(1, -0.2, 0.2),
				"hand_l": Vector3(-0.14, 1.44, -0.08)},
			{"t": 1.0},
		],
		"root": [[0.0, 0.0], [0.3, -0.07], [0.44, 0.32], [1.0, 0.36]],
	}
