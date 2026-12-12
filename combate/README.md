# CONTACTO — prototipo de combate 3D para Android

Proyecto independiente (no tiene relación con el juego de la isla de este
repositorio). Un enfrentamiento, dos personajes, un escenario: todo el esfuerzo
está puesto en que cada golpe se sienta bien.

![Menú](docs/capturas/menu.jpg)
![Combate](docs/capturas/combate.jpg)
![Heridas](docs/capturas/heridas.jpg)

## Estado

![La Cantera](docs/capturas/cantera.jpg)

**Versión 0.8.0: poderes.** Cada luchador tiene un poder propio que se carga
con una barra de energía y se lanza con el botón **PODER**: Nico, el **Pulso
Prismático** (lanza de energía geométrica, rápida, rompe la guardia); Ceniza,
la **Erupción de Brasas** (torbellino de fuego, lenta, imparable). Se pueden
interrumpir y esquivar; la IA también los usa. Sistema en [powers/README.md](powers/README.md),
detalle en [docs/ESTADO.md](docs/ESTADO.md), vídeo en
[docs/video/poderes-en-combate.mp4](docs/video/poderes-en-combate.mp4).

![Pulso Prismático](docs/capturas/poderes/pulso_combate.jpg)

Antes, en la 0.7.0: segundo escenario, **La Cantera**, con terreno de Terrain3D;
**objetos modelados en Blender** que se rompen con física **Jolt**; **ondas
expansivas de Effekseer**; selector de escenario; tráiler en vídeo.

![Cajas](docs/capturas/cajas.jpg)

Antes, en la 0.6.0: **Nico, modelo 3D importado, es el jugador** (el GLB sin esqueleto se
prepara con `tools/model_prep.py` y `tools/build_model.gd`; ver [docs/ESTADO.md](docs/ESTADO.md)).
Antes, en la 0.5.0: **audio completo con ElevenLabs** (golpes, voces de los luchadores,
locutor, música de menú y de combate, ambiente; ver [docs/AUDIO.md](docs/AUDIO.md)).
Antes, en la 0.4.0: Cuerpos esculpidos (anatomía, cara, pelo, barba, ropa que
se rompe), física parcial en las reacciones, vibración con matices, plano de
remate y repetición del KO, y ajustes de combate en vivo. Antes, en la 0.3.0: Combate rediseñado para que golpear se sienta bien: botones
separados de puño, patada, defensa y esquiva; series largas fluidas; reacciones
sin destello blanco; colisiones limpias; sangre mucho más presente.
Antes, en la 0.2.0: Luchadores callejeros con cara, piel y
ropa; daño visible por zona (moretones donde cae el golpe, nariz y labio que
sangran, ceja abierta, ojo hinchado, sangre en la camiseta, el suelo y la pared);
barra de equilibrio, golpes que dependen de la distancia, empujón y
contraataque tras esquiva. **APK exportado** (ver `../apk/`). Las pruebas automáticas pasan (~1800
comprobaciones) y el juego se ha revisado con capturas reales del renderizador
GL Compatibility. **Aún no se ha probado en un teléfono** (ver
[docs/ESTADO.md](docs/ESTADO.md)).

## Jugar en el ordenador

1. Godot 4.6 estándar → abrir `combate/project.godot` → ▶.
2. El ratón simula el dedo. Teclado de ayuda: WASD mover · J golpe · L patada
   fuerte · K defensa (con dirección = esquiva) · I remate · P pausa.

## Controles táctiles (horizontal)

| Control | Acción |
|---|---|
| Joystick flotante (mitad izquierda) | Moverse; el personaje siempre encara al rival. |
| **GOLPE** | Machacar encadena puños en bucle: jab → directo → gancho → gancho al cuerpo → directo… Pegado al rival empieza con gancho; atrás + GOLPE es un empujón; contra un rival tambaleándose sale un uppercut. |
| **PATADA** | Sola: patada baja al muslo (cerca, rodillazo). En mitad de una serie la remata: patada circular, y a partir del 4.º golpe patada giratoria que derriba. Hacia el rival + PATADA: patada frontal (mantener = cargar). |
| **DEFENSA** | Mantener: guardia (llena la barra de equilibrio; llena = guardia rota). Tocar justo antes del impacto: parada. |
| **ESQUIVA** | Con dirección: esquiva hacia allí. Sin dirección: quiebro lateral. Si un golpe te roza, GOLPE se vuelve **CONTRA** (uppercut) y PATADA, patada giratoria. |
| **REMATE** | Solo aparece si el rival está aturdido: agarre + rodillazo. |
| **PODER** | El anillo se llena con la barra de energía (pegar, recibir, bloquear, parar, esquivar). Lleno: lanza el poder del personaje. Si te golpean mientras carga, se pierde. |

Las series largas tienen límite natural: cada golpe acorta el aturdimiento del
rival y al noveno sale despedido. En el menú: **Sangre: Normal / Reducida /
Apagada**. Teclado: WASD · J golpe · K patada · L defensa · Espacio esquiva ·
I remate · O poder · P pausa.

## Pruebas y capturas

```bash
godot --headless --import
godot --headless -s res://tests/run_tests.gd
xvfb-run -a godot --rendering-driver opengl3 -s res://tests/capture.gd -- /tmp fight 1
xvfb-run -a godot --rendering-driver opengl3 -s res://tests/capture.gd -- /tmp pose roundhouse 0.225 70
```

## Android

Con Android SDK (build-tools 35 y platform-tools), JDK 17+ y las plantillas de
exportación de Godot 4.6.2 configuradas en el editor:

```bash
godot --headless --export-debug "Android" export/contacto.apk
adb install -r export/contacto.apk
```

El preset ya pide el permiso de vibración, pantalla completa inmersiva y
arm64-v8a + armeabi-v7a.

## Sonido

Efectos, voces y música generados con ElevenLabs (`assets/audio/eleven`, procesados con
`tools/process_audio.py`); la capa grave bajo los golpes está sintetizada
(`python3 tools/gen_audio.py assets/audio`). Detalles y licencia en
[docs/AUDIO.md](docs/AUDIO.md).

## Tráiler

[docs/video/trailer-0.7.0.mp4](docs/video/trailer-0.7.0.mp4) (30 s, grabado con el propio juego). Para regenerarlo:

```
xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 \
  --write-movie /tmp/trailer.avi --fixed-fps 30 -s res://tests/trailer.gd
ffmpeg -i /tmp/trailer.avi -c:v libx264 -crf 22 -pix_fmt yuv420p -c:a aac -b:a 160k trailer.mp4
```

## Recursos generados (manifiesto)

| Recurso | Cómo se hace | Tamaño |
|---|---|---|
| `assets/props/*.glb` (caja, barril, tinaja, cubo, 3 tablas, 4 tiestos) | Blender como módulo de Python: `python tools/blender/props.py -- assets/props` | 0,55 / 0,78 / 0,62 / 0,32 m |
| `assets/audio/smash_*.wav`, `thud_*.wav` | `python3 tools/gen_smash.py assets/audio` | ~1 s |
| `assets/stages/cantera/dirt_*.png` | `python3 tools/gen_quarry_tex.py assets/stages/cantera` | 512 px, repetible |
| `assets/stages/cantera/rock_*.png`, `Rock*.glb` | demo de Terrain3D (ambientCG, CC0), rocas reducidas a 512 px | 512 px |
| `assets/fx/efk/*` | muestras oficiales de EffekseerForGodot4 (MIT) | — |

## Documentación

- [Diseño y decisiones](docs/DISENO.md): investigación, motor, dirección
  visual, sistema de animación, cámara, IA, controles y optimización.
- [Estado honesto y siguientes pasos](docs/ESTADO.md)

## Licencias

Todo el código, las formas, los shaders y los sonidos son propios del proyecto.
El modelo de Nico (`assets_src/nico.glb`) lo aportó el autor del proyecto. Texturas de roca y
rocas de La Cantera: ambientCG (CC0), vía la demo de Terrain3D (MIT). Efectos de muestra de
Effekseer (MIT). Addons: Terrain3D (MIT) y EffekseerForGodot4 (MIT), con sus licencias en
`addons/`. Tipografía: la fuente por defecto de Godot.
