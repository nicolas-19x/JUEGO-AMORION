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
  core/power_fx.gd            clase base PowerFx (señales, calidad, play)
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
  lab/power_lab.tscn          laboratorio
  tools/                      generadores (texturas, mallas, sonido, escena)
```

**Separación VFX / combate.** Una habilidad nunca toca el combate. El juego la
instancia, llama a `play(origen, dirección)` y escucha:

- `released(origen, dirección)` — el poder sale (sonido, vibración)
- `impact(punto, fuerza)` — aquí el juego aplica daño, sacudida, reacción
- `finished`

`anchor` es un Node3D que el juego mueve a la mano del luchador; la carga lo
sigue. La prueba automática comprueba que el script del efecto no menciona
`Fighter` ni `resolve_hit`.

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

**Nico — «Pulso»** (pendiente de aprobación; no implementado). Energía
cinética y geométrica: fragmentos nítidos cian-blanco, anillos y hexágonos que
se construyen, cintas limpias, movimiento rápido y preciso que se detiene en
seco; sin humo, con destellos cortos. Mismo sistema (PowerFx, rampa propia,
`RibbonTrail`, `vfx_shockwave`), otra forma y otro ritmo.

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
se repite sola. Teclas: **1-5** ángulos (lateral, tras Ceniza, frontal bajo,
picado, contrapicado), arrastrar = orbitar, rueda = zoom, **ESPACIO** repetir,
**Q** calidad, **S** cámara lenta, **A** órbita automática.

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
godot --headless --import
godot --headless -s res://powers/tools/build_erupcion.gd       # escena
```

## Sin probar todavía

- **No se ha probado en un teléfono.** Todo se verificó con el renderizador
  Compatibility real, pero por software (llvmpipe); el rendimiento en Android
  no está medido.
- La habilidad aún no está conectada al combate (ni botón ni daño): solo vive
  en el laboratorio, como pide la metodología.

## Material de revisión

- Vídeo del laboratorio (35 s, 5 ángulos, cámara lenta y órbita):
  `docs/video/poderes-erupcion-brasas.mp4`
- Rejilla de 5 ángulos × 5 momentos: `docs/capturas/poderes/erupcion_angulos_tiempos.jpg`
