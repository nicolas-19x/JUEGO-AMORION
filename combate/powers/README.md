# Sistema de poderes 3D — CONTACTO

Motor: **Godot 4.6.2** (stable, oficial) · renderizador **GL Compatibility** en
escritorio y móvil (`project.godot`). Todo lo de esta carpeta está pensado para
Android con ese renderizador.

Estado: **habilidad de demostración terminada** («Erupción de Brasas», de Ceniza)
y laboratorio para verla. El resto de la colección espera a que se apruebe este
estándar visual.

## Qué funciona en Compatibility (comprobado, no supuesto)

Sondeo (`powers/lab/sondeo_renderizador.gd`) hecho en esta máquina con el renderizador real (`opengl3`):

| Herramienta | ¿Disponible? | Cómo se usa aquí |
|---|---|---|
| GPUParticles3D + ParticleProcessMaterial | Sí | brasas, chispas, humo, rayas de velocidad |
| Estelas de partículas (`trail_enabled` con RibbonTrailMesh / TubeTrailMesh) | **No** («solo Forward+ o Mobile») | sustituidas por `RibbonTrail` (cinta 3D propia) y por chispas alargadas según su velocidad |
| Trail3D | No es un nodo de Godot 4 | ídem |
| ShaderMaterial / shaders spatial propios | Sí | todos los materiales del efecto |
| Textura de pantalla (`hint_screen_texture`) | Sí | calima (distorsión por calor), solo calidad alta |
| Emisión HDR + Glow del WorldEnvironment | Sí | el núcleo caliente supera 1.0 y el glow del escenario lo hace brillar |
| Niebla volumétrica, decals | No / no fiable | quemadura del suelo = malla plana con shader |
| OmniLight3D | Sí | luz del fuego sobre luchadores y suelo (se apagan solas cuando no aportan) |

Trampas encontradas y resueltas:
- Las curvas **cúbicas** de las pistas rebotan por debajo de 0: escalas y energías
  de luz negativas (una luz negativa *resta* y tiñe el suelo de violeta/verde).
  Las pistas usan interpolación lineal con curva de transición por clave, y
  `PowerFx.drive_light()` nunca deja una energía negativa.
- glTF invierte la V de las UV: `tools/blender_meshes.py` la compensa para que
  `UV.y` vaya de la base (0) a la punta (1) en Godot.
- Los efectos transparentes llevan `fog_disabled`: con la niebla de la cantera, un
  material aditivo/premultiplicado pintaba el color de la niebla incluso donde
  era invisible.

## Arquitectura

```
powers/
  core/power_fx.gd            clase base PowerFx (señales, calidad, play, datos de golpe)
  core/power_director.gd      PowerDirector: energía, botón, lanzamiento, daño (lo único que toca el combate)
  core/power_moves.gd         poses de lanzamiento (power_brasa, power_pulso) para FighterMoves
  shared/
    shaders/                  shaders reutilizables (ver tabla)
    textures/                 ruidos y sprites generados (tools/gen_vfx_textures.py)
    meshes/                   mallas 3D de Blender (.glb fuente + .res para escenas)
    scripts/ribbon_trail.gd   estela 3D propia
  ceniza/
    brasa_ramp.tres           paleta de cuerpo negro de Ceniza
    erupcion_brasas/
      erupcion_brasas.tscn    LA HABILIDAD (escena independiente)
      erupcion_brasas.gd      lo que una pista no puede hacer
      erupcion_brasas_anim.tres  línea de tiempo «cast»
      materials/*.tres        un material por pieza
      particles/*.tres        un ParticleProcessMaterial por emisor
      audio/*.wav             sonido sintetizado
  nico/
    pulso_ramp.tres           paleta de Nico (azul profundo → cian → blanco)
    pulso_prismatico/         misma estructura que erupcion_brasas
  lab/power_lab.tscn          laboratorio
  tools/                      generadores (texturas, mallas, sonido, escenas)
    vfx_builder.gd            base común de los constructores build_*.gd
```

**Separación VFX / combate.** Una habilidad nunca toca el combate. El juego la
instancia, llama a `play(origen, dirección)` y escucha:

- `released(origen, dirección)` — el poder sale (sonido, vibración)
- `impact(punto, fuerza)` — aquí el juego aplica daño, sacudida, reacción
- `finished`

`anchor` es un Node3D que el juego mueve a la mano del luchador; la carga lo
sigue. La prueba automática comprueba que el script del efecto no menciona
`Fighter` ni `resolve_hit`.

**Integración en el combate (0.8).** `PowerDirector` (hijo de `main`) es el
puente: crea una habilidad por luchador según `ABILITIES` (Nico → Pulso,
Ceniza → Erupción), lleva la **barra de energía** (se llena pegando ×1.8 el daño,
recibiendo ×1.1, bloqueando, con paradas y esquivas; el propio poder no recarga a
quien lo lanza), lanza con el botón **PODER** (tecla **O**) cuando está llena,
pone la pose de `PowerMoves`, apunta al rival y, en `impact`, decide si acierta
(radio en el punto de impacto o pasillo desde el origen) y llama a
`resolve_hit` con los datos que declara la habilidad (`damage`, `level`, `push`,
`react`, `unblockable`, `guard_break`). Si golpean al lanzador antes de soltar,
el poder se cancela sin restos. La línea de tiempo avanza con el reloj del
combate (`use_manual_clock` + `tick`): respeta la cámara lenta y las pruebas
sin pantalla. La IA esquiva poderes según dificultad y usa el suyo cuando lo
tiene, a media distancia y si el jugador no se cubre.

**Edición.** Toda la temporización vive en el AnimationPlayer `Anim`
(animación `cast`): escalas, energía de las luces y parámetros de shader
(`material_override:shader_parameter/...`) con curvas. Se ajusta en el editor
sin tocar código. `tools/build_erupcion.gd` regenera la escena desde cero
(útil para cambios grandes; sobrescribe los retoques hechos en el editor).

## Shaders compartidos

| Shader | Para qué | Claves |
|---|---|---|
| `vfx_fire` | lenguas, núcleo, cuernos y columna de fuego | `grow` (frente que avanza), `erosion` (disolución), `heat_gain`/`heat_bias` (color), `opacity` (cuánto tapa el fondo), ondulación de vértices, silueta suave por fresnel |
| `vfx_energy_core` | orbe de carga | hervor por desplazamiento, fresnel, `pulse`, `collapse` |
| `vfx_heat_haze` | calima | refracción de la pantalla; solo calidad alta |
| `vfx_shockwave` | anillos de choque | borde quebrado que se adelgaza y enfría (`life`) |
| `vfx_scorch` | suelo calcinado y brillo bajo el lanzador | grietas al rojo que se enfrían, `pool` = luz falsa del fuego |
| `vfx_particle_glow` | brasas y chispas | `stretch`: se alargan según su velocidad (estela barata) |
| `vfx_smoke` | humo/ceniza | mezcla normal, iluminado desde abajo, erosión con la edad |
| `vfx_crystal` | cristales (orbitan / estallan) | fresnel por faceta + destello, `dissolve` en líneas, color de partícula |
| `vfx_hex_frame` | marcos y anillos hexagonales | `build` (se ensambla pieza a pieza), `life` (adelgaza y se apaga), barrido |
| `vfx_lance` | lanza y cintas | `extend` (avanza desde la palma), `fade`, galones de tamaño fijo (`length_m`) |
| `vfx_hex_grid` | huella en el suelo | rejilla hexagonal con onda que se expande, `fade` |

Color siempre desde una **rampa** (`GradientTexture1D`): la identidad de cada
personaje es su rampa + su forma + su movimiento, no un tinte.

## Calidad (Android)

`PowerFx.quality` (estática): 0 baja · 1 media · 2 alta.

| | baja | media | alta |
|---|---|---|---|
| partículas (`amount_ratio`) | 50 % | 75 % | 100 % (214 en total) |
| luces dinámicas | no (solo brillo falso en el suelo) | sí | sí |
| calima (textura de pantalla) | no | no | sí |
| humo | no | sí | sí |
| roca física (Jolt) | no | no | 5 piezas |

Las luces se ocultan cuando su energía no aporta: en Compatibility cada
OmniLight visible es una pasada más por objeto iluminado.

## Identidad visual por personaje

**Ceniza — «Brasa»** (fuego semirrealista y pesado). Paleta de cuerpo negro
(negro → rojo profundo → naranja → amarillo → blanco cálido solo en el
centro). Formas: lenguas retorcidas, cuernos, grietas; humo oscuro y brasas
que flotan. Movimiento: carga que se aprieta, suelta explosiva, cola larga que
se enfría despacio. Sonido grave con crepitar.

**Nico — «Pulso»** (energía cinética y geométrica, lo opuesto al fuego).
Paleta azul profundo → azul eléctrico → cian → blanco. Formas: hexágonos que se
ensamblan, cristales facetados (mallas de Blender), una lanza recta, rejilla.
Movimiento: rápido y preciso, se detiene en seco; sin humo. Sonido agudo:
silbido afinado, chasquido eléctrico, vidrio que estalla.

## «Pulso Prismático» — línea de tiempo

| t (s) | fase | qué pasa |
|---|---|---|
| 0.00–0.38 | carga | dos marcos hexagonales se ensamblan segmento a segmento delante de la palma y giran en sentidos opuestos; seis cristales orbitan cerrándose; chispas absorbidas |
| 0.38 | suelta | los marcos se expanden y mueren, hexágono de boca, la lanza prismática sale de la palma (llega en 0.1 s), tres cintas en hélice, rayas rápidas |
| 0.48 | impacto | a la distancia exacta del rival: tres anillos hexagonales escalonados e inclinados, núcleo que estalla, 24 cristales que se quedan suspendidos, chispas, rejilla en el suelo; señal `impact` |
| 0.48–1.5 | cola | la lanza se desvanece, la rejilla se apaga |

Daño 16, rompe la guardia (se puede cubrir, pero queda abierto). La Erupción
hace 22, no se puede bloquear y lanza por los aires, pero tarda 0.8 s en llegar
y se esquiva o se interrumpe.

## «Erupción de Brasas» — línea de tiempo

| t (s) | fase | qué pasa |
|---|---|---|
| 0.00–0.62 | carga | orbe que hierve en el puño, 3 espirales de llama que se cierran, brasas absorbidas (alineadas con su velocidad), calima, brillo y grietas bajo Ceniza, luz que parpadea |
| 0.62 | suelta | el orbe colapsa, destello, anillo de choque vertical, el torbellino (3 lenguas retorcidas + núcleo) brota del puño hacia delante girando, chispas en línea |
| 0.80 | erupción | a 3.5 m: corona de cuernos de fuego + columna, onda en el suelo, estallido de chispas balísticas, brasas, humo, roca arrancada, suelo calcinado; señal `impact` |
| 0.8–1.7 | sostén | el fuego se enrosca (UV en movimiento + giro del eje), las lenguas se erosionan desde los bordes |
| 1.7–3.4 | disipación | cuernos que se hunden, brasas que flotan y se apagan, humo que sube, grietas que se enfrían |

## Laboratorio

`powers/lab/power_lab.tscn` — La Cantera con los luchadores reales; la habilidad
se repite sola. Teclas: **1-5** ángulos (lateral, tras el lanzador, frontal bajo,
picado, contrapicado), arrastrar = orbitar, rueda = zoom, **ESPACIO** repetir,
**Q** calidad, **S** cámara lenta, **A** órbita automática, **P** cambiar de
habilidad (o `POWER=brasa|pulso`).

Capturas automáticas:
```
POWER_CAPTURE=shots POWER_OUT=/carpeta [POWER_QUALITY=0..2 POWER_ANGLES=0,3 POWER_TIMES=0.5,0.9] \
  xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 30 res://powers/lab/power_lab.tscn
POWER_CAPTURE=movie ... --write-movie lab.avi   # recorrido completo en vídeo
```

## Regenerar

```
python3 powers/tools/gen_vfx_textures.py                       # texturas
/home/user/bpyenv/bin/python powers/tools/blender_meshes.py -- powers/shared/meshes
python3 powers/tools/gen_fire_sfx.py powers/ceniza/erupcion_brasas/audio
python3 powers/tools/gen_pulse_sfx.py powers/nico/pulso_prismatico/audio
godot --headless --import
godot --headless -s res://powers/tools/build_erupcion.gd       # escenas
godot --headless -s res://powers/tools/build_pulso.gd
```

Combate real con los dos poderes (capturas o vídeo):
```
xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s res://tests/capture.gd -- /carpeta powers
```

## Sin probar todavía

- **No se ha probado en un teléfono.** Todo se verificó con el renderizador
  Compatibility real, pero por software (llvmpipe); el rendimiento en Android
  no está medido.
- El equilibrio (ganancia de energía, daño, frecuencia con la que la IA lanza)
  está ajustado a ojo y con pruebas automáticas, no con partidas reales.

## Material de revisión

- Vídeo del laboratorio (35 s, 5 ángulos, cámara lenta y órbita):
  `docs/video/poderes-erupcion-brasas.mp4`
- Rejilla de 5 ángulos × 5 momentos: `docs/capturas/poderes/erupcion_angulos_tiempos.jpg`
- Los dos poderes en un combate real (6 s): `docs/video/poderes-en-combate.mp4`
- Capturas: `docs/capturas/poderes/pulso_*.jpg`, `erupcion_combate.jpg`, `boton_poder.jpg`
