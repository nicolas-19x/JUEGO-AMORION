# Estado del prototipo

Versión 0.8.0 · 12 de diciembre de 2026

## Novedades de la 0.8.0 — poderes en el combate

![Pulso Prismático](capturas/poderes/pulso_combate.jpg)
![Erupción de Brasas](capturas/poderes/erupcion_combate.jpg)

- **Cada personaje tiene su poder**, con identidad propia (no son recoloreados):
  - **Nico · «Pulso Prismático»**: hexágonos que se ensamblan, cristales que
    orbitan, lanza prismática recta que llega en una décima de segundo, anillos
    hexagonales, cristales suspendidos y rejilla en el suelo. Rápido (0.48 s),
    daño 16, rompe la guardia.
  - **Ceniza · «Erupción de Brasas»**: torbellino de fuego y erupción a 3.5 m.
    Lento (0.8 s), daño 22, no se puede bloquear y lanza por los aires.
- **Barra de energía** bajo la vida (cian Nico, naranja Ceniza): se llena
  pegando, recibiendo, bloqueando, con paradas y con esquivas. Llena, brilla.
- **Botón PODER** (tecla O): anillo que se llena con el porcentaje; listo,
  hexágono brillante. Al lanzar: nombre del poder en pantalla, zoom y vibración;
  al acertar: sacudida, cámara lenta.
- **Se puede contrarrestar**: si golpeas al rival mientras carga, el poder se
  cancela; con la esquiva se evita (y da energía).
- **La IA** esquiva poderes según la dificultad y usa el suyo cuando lo tiene.
- Todo vive en `powers/` (ver `powers/README.md`): efectos como escenas
  independientes, separados de la lógica; `PowerDirector` es el único puente.
- Laboratorio con las dos habilidades (tecla P). 2564 comprobaciones
  automáticas, 0 fallos. Vídeo: `docs/video/poderes-en-combate.mp4`.
- **Sin probar en un teléfono.** Ni el rendimiento de los efectos en Android
  ni el equilibrio con partidas reales.

## Novedades de la 0.7.0 — remodelado con las herramientas nuevas

**Objetos modelados en Blender que se rompen (Blender + Jolt).** `tools/blender/props.py`
genera con Blender (como módulo de Python, sin interfaz) caja, barril, tinaja, cubo y sus
piezas de rotura (3 tablas, 4 tiestos) en `assets/props/*.glb`. En el juego
(`scripts/arena/breakable.gd`) cada uno es un cuerpo rígido de Jolt con forma primitiva
(caja o cilindro, nunca malla), con aguante: caer encima, salir despedido contra él o
estampar al rival en la pared cerca lo rompe. La caja suelta 7 tablas y la tinaja 8 tiestos,
que ruedan, se quedan unos segundos y se hunden en el suelo; el barril y el cubo no se rompen
(ruedan). Todo vuelve a su sitio en cada asalto. Sonidos de rotura (madera, barro, golpe
sordo) sintetizados con `tools/gen_smash.py` (sin servicios de pago).

**Segundo escenario: La Cantera (Terrain3D).** `scripts/arena/cantera.gd`: terreno real de
Terrain3D con las paredes de la cantera en bancales de roca estratificada (texturas CC0 de
ambientCG, de la demo de Terrain3D), suelo de tierra y grava generado por código
(`tools/gen_quarry_tex.py`), borde de rocas sueltas, bloques de piedra cortada, una cabria
de madera, farolillos y sus propios objetos rompibles. Luz de media tarde. El combate es el
mismo (paredes invisibles en el mismo sitio: los golpes contra la pared funcionan igual) y no
hay jardinera. Se elige en el menú (Azotea del Farol / La Cantera) y se recuerda.

**Ondas expansivas de Effekseer.** Un anillo de las muestras oficiales de Effekseer, teñido y
animado por el juego, marca los golpes fuertes, las caídas, los choques contra la pared, el
KO y las roturas (`ImpactFx.shockwave`). En calidad baja se omiten los pequeños.

**Arreglos:**
- El polvo de caídas y choques se veía como **bolas oscuras** (el color por vértice de las
  partículas salía casi negro en Compatibility): ahora es un polvo claro que se deshace.
- Con Jolt, el choque contra la pared fallaba a veces (la cápsula se quedaba a milímetros
  del muro sin tocarlo); ahora el límite de la arena cuenta como choque. La prueba
  "el empujón estampa contra la pared" era intermitente y ya no lo es.
- Menú más compacto (cabía justo; con la fila de escenarios se salía por abajo).

**Tráiler:** `tests/trailer.gd` graba un vídeo de 30 s con el movie writer de Godot (imagen
y sonido del juego) — ver README.

**Verificado:** 2438 comprobaciones, 0 fallos (nuevas: objetos de Blender con forma
primitiva, rotura, aviso al juego, onda expansiva, restos que no estorban a los luchadores,
reinicio; cantera con Terrain3D, centro llano, bancales, sin jardinera, 4 paredes, choque
contra la pared de roca, ida y vuelta entre escenarios). Capturas revisadas: cantera desde
varios ángulos, menú, patada contra las cajas en las dos versiones.

**Sin probar en teléfono.** Lo que más preocupa en móvil: Terrain3D (terreno de 128×128 m
con sombras) y el coste de los restos físicos. Si va lento, la primera medida es jugar en la
Azotea o bajar la calidad gráfica.

## Novedades de la 0.6.0

**Nico, modelo 3D importado, sustituye a Luz como jugador** (`assets_src/nico.glb`).
El GLB no traía esqueleto ni animaciones (solo malla con color por vértice), así que:
- `tools/model_prep.py` une sus 50 mallas, lo gira para mirar al frente, lo reduce de
  ~178 000 a ~33 600 vértices (agrupación por rejilla), mide sus articulaciones sobre la
  nube de puntos y le pone un esqueleto de 16 huesos con las mismas piezas que el rig
  (caderas, columna, pecho, cabeza, brazo, antebrazo, mano, muslo, espinilla, pie), con
  pesos suaves en las articulaciones. Cada hueso estira o encoge el modelo a lo largo de su
  eje para encajar en las medidas del rig: las piernas del modelo son más cortas (×1,28),
  el tronco algo más largo (×0,86).
- `tools/build_model.gd` lo convierte en `assets/characters/nico/nico.res`.
- El rig mueve el esqueleto con las mismas poses, golpes, IK y física parcial que antes:
  el combate no cambia (mismas distancias y puntos de impacto).
- Shader propio (`shaders/model.gdshader`): moretones en la piel, sangre que empapa la ropa,
  nariz, labio y ceja que sangran, ojo amoratado, regueros; todo pegado al cuerpo.

**Limitaciones honestas:** pesos calculados por zonas (no pintados a mano): la axila y la
cadera pueden deformarse raro en poses extremas; las manos son abiertas (no hay puño); el
pelo es el casquete del modelo; las piernas quedan más largas que en el original. El rival
(Ceniza) sigue siendo el cuerpo procedimental.

**Verificado:** 2412 comprobaciones, 0 fallos (nuevas: 16 huesos enlazados, articulaciones
del modelo coinciden con el rig a menos de 1,2 cm durante golpes y patadas, marcas de daño
en la altura correcta, revancha limpia). Capturas de guardia, directo, patada circular,
reacción, KO y daño revisadas. **Sin probar en teléfono** (malla de 33 600 vértices con
contorno: el rendimiento real está por medir).

## Novedades de la 0.5.0 (anterior)

**Audio completo con ElevenLabs** (detalle en [AUDIO.md](AUDIO.md)): 74 efectos y voces
en bancos con variantes que no se repiten (golpes por zona y fuerza, bloqueo, parada,
whooshes de puño y de patada, pasos, caídas, pared, KO), voces de los luchadores con
tono distinto (esfuerzo, grito, quejido, «sin aire», escupir sangre, respiración agitada
con poca vida), locutor en español («¡Combate!», «Victoria», «Derrota»), gong y stings,
música de menú y de combate con fundido entre ellas y *ducking* en los golpes grandes, y
ambiente de azotea. Los golpes llevan debajo una base grave sintetizada.

**Verificado:** ~2400 comprobaciones, 0 fallos (incluye que todos los bancos de audio
carguen completos, que ninguna variante se repita dos veces seguidas y que un hablante no
se pise). Niveles medidos con LUFS: música ≈ −27 LUFS efectivos, golpes y voces ≈ −22.
**No escuchado por nadie todavía**, y sin probar en teléfono.

## Novedades de la 0.4.0 (anterior)

## Novedades de la 0.4.0

**Arte de los cuerpos (escultura por código, `scripts/fighter/body_meshes.gd`):**
- Cada pieza es una malla propia hecha con anillos de sección superelíptica:
  deltoides, bíceps y tríceps, antebrazo, puño vendado con nudillos, torso en V
  con pectorales y dorsales, abdomen, pelvis con glúteos, cuello con trapecio,
  pantalón holgado, zapatillas con suela.
- Cabeza esculpida: mandíbula, barbilla, pómulos, arco superciliar, cuencas de
  los ojos, nariz con puente y punta, orejas. Pelo y barba son la misma forma
  recortada por el shader (línea del pelo con entradas, patillas, barba con
  bigote): se ajustan al cráneo en vez de ser bolas.
- Shader: musculatura marcada (esternón, pectorales, clavículas, abdominales),
  vendas con bandas y costuras, pliegues de tela con relieve, labios, sombra de
  cuencas, mejillas. La camiseta se rompe donde se acumulan golpes y deja ver la
  piel; la camiseta y la piel de debajo reciben el mismo golpe.
- Sombras a 4096 px con alcance ajustado al patio: menos dientes de sierra.

**Física parcial:** un muelle amortiguado por articulación (cadera, columna,
pecho, cabeza, cadera en posición, manos). Cada golpe aplica el par de giro
real (punto de contacto × dirección del miembro): un directo a la cara lanza la
cabeza hacia atrás, un gancho la gira, uno al cuerpo dobla la columna. Inercia:
el tronco y la cabeza van con retraso al frenar, arrancar o girar (latigazo).
Tono muscular: firme de pie, flojo al recibir, muy suelto aturdido y en el
suelo; la cabeza rebota al caer y contra la pared.

**Puntos de contacto corregidos:** los puñetazos apuntaban ~12 cm bajos (al
cuello); ahora van a la cara, y el punto de impacto se toma de donde está el
puño, no del eje del cuerpo (mejora física, sangre y moretones).

**Vibración con matices:** 11 patrones de varios pulsos (seco, medio, pesado,
contragolpe, bloqueo, parada, guardia rota, pared, caída, KO, esquiva), en
tiempo real aunque haya cámara lenta; recibir vibra algo más que golpear.

**Cámara:** plano de remate (corte lateral bajo + cámara lenta) cuando el
jugador derriba; repetición del KO a cámara lenta, de lado, con bandas de cine
y "toca para saltar".

**Ajustes:** en pausa, deslizadores en vivo para pausa de impacto, velocidad
del juego, sacudida, vibración y ventana de combo (se guardan). En el menú,
Calidad gráfica Alta/Baja (sombras, brillo, partículas, manchas, antialiasing).

**Verificado:** ~2370 comprobaciones, 0 fallos (incluye física que cede y vuelve
a reposo, patrón de vibración, plano de remate, grabación y repetición
completas). Capturas de retrato, primeros planos, secuencias fotograma a
fotograma de directo y patada giratoria, combate y repetición revisadas.
**Sin probar en teléfono**: rendimiento y vibración reales pendientes.



## Novedades de la 0.3.0

**Golpear se siente mejor (prioridad absoluta):**
- Cuatro botones: GOLPE, PATADA, DEFENSA y ESQUIVA (toque propio). Teclado
  equivalente.
- Series largas: los puños encadenan en bucle (jab, directo, gancho, gancho al
  cuerpo). Si el golpe conecta, el siguiente sale justo después del contacto:
  machacar el botón es fluido. La PATADA remata la serie (circular; desde el 4.º
  golpe, patada giratoria que derriba con giro completo del cuerpo).
- Golpes nuevos: gancho al cuerpo, patada baja (dobla la pierna y deja cojera),
  rodillazo corto y patada giratoria. Contraataque tras esquiva con puño
  (uppercut) o patada (giratoria).
- El atacante nunca recula para "encajar" la distancia dentro de una serie: si
  está más cerca, el golpe conecta antes (antes esto hacía fallar el gancho).
- El rival se libera solo: cada golpe seguido acorta su aturdimiento y al
  noveno sale despedido.

**Reacciones:** sin el destello blanco al recibir. Variantes que nunca se
repiten dos veces seguidas (giro de cabeza con medio paso, doblarse hacia el
hígado con la mano en las costillas, pierna que cede), elegidas por la
dirección y la fuerza reales del golpe.

**Colisiones:** nadie sale del patio ni atraviesa paredes o la jardinera, ni de
pie ni tumbado (la cabeza y los pies del cuerpo caído también se comprueban). El
agarre del remate retrocede al atacante si la víctima no cabe. Un agarre fallido
ya no deja a la víctima atrapada. Las patadas bajas ahora tienen dónde golpear
(zona de impacto desde las rodillas).

**Sangre:** chorros de regueros alargados y gotas, escupir sangre en golpes
fuertes a la cara (y al cuerpo muy castigado), cara que se va cubriendo de
sangre, goteo que mancha pecho y camiseta, salpicaduras sobre el cuerpo y las
vendas de quien golpea, charco que crece bajo quien yace sangrando, gran mancha
con regueros que bajan por la pared al estamparse, hasta 90 manchas en el
escenario. Sigue sin gore: nada de miembros ni huesos.

**Verificado:** ~2000 comprobaciones, 0 fallos, con pruebas nuevas de series
largas (≥6 golpes seguidos, mezcla de golpes, liberación al noveno), patada
como remate, patada baja, y derribos y KO junto a paredes y jardinera sin
atravesarlas. Capturas revisadas. **Sin probar en teléfono**: el rendimiento
con mucha sangre en pantalla está por medir.


## Novedades de la 0.2.0 (segundo prototipo)

**Visual y violencia (contenida, sin gore):**
- Personajes rediseñados como peleadores callejeros: piel, cara (nariz, cejas,
  ojos, boca, orejas, pelo, moño o barba), camiseta de tirantes o torso desnudo,
  pantalón, vendas en las manos (ya no parecen guantes de boxeo).
- Daño por zona con un shader propio: cada impacto deja marca en el punto real
  de contacto (rojo → moretón morado; en ropa, mancha de sangre). La cara
  acumula nariz sangrando, labio partido, ceja abierta en el lado golpeado y ojo
  que se hincha y se cierra. Torso castigado = postura encorvada. Sudor con el
  cansancio. Todo se limpia en la revancha.
- Sangre: salpicadura corta en impactos fuertes, gotas que caen de la nariz o la
  ceja mientras sangra y manchas que se quedan en suelo y pared (máx. 40).
- Capa de sonido "húmeda" en golpes fuertes. Opción Sangre: Normal / Reducida /
  Apagada.

**Dinámica:**
- Barra de equilibrio bajo la vida: bloquear la llena; llena = guardia rota y
  aturdido (remate disponible). Se recupera sola sin presión.
- El mismo botón elige el golpe: pegado al rival sale un gancho corto; atrás +
  golpe es un empujón sin daño que rompe el equilibrio y estampa contra la pared.
- Esquiva lateral de cintura: si un golpe pasa rozando, se abre una ventana de
  contraataque (el botón brilla y dice CONTRA) y sale un uppercut a cámara lenta
  que derriba.
- La IA usa todo lo anterior: esquiva lateral y contraataca, empuja para abrir
  guardias o salir de las esquinas, y entra en distancia cuando quiere golpear.

**Verificado (0.2.0):** 0 fallos en ~1800 comprobaciones, incluidas pruebas de
gancho/empujón por contexto, empujón contra la pared, esquiva → uppercut de
contragolpe, rotura de guardia por equilibrio, lesiones visibles y revancha
limpia. Capturas reales de heridas (`docs/capturas/heridas.jpg`). APK exportado
y firma verificada. **Sin probar en teléfono.**

**Pendiente de ajustar con manos reales:** el jugador que aporrea el botón
todavía gana a menudo en Aprendiz y Duelo; los combos encadenados no dejan
escapar a la víctima (es intencionado, pero puede necesitar más huecos).


## Verificado

- **Pruebas automáticas** (`tests/run_tests.gd`): ~1700–1750 comprobaciones (varía con la duración de los combates), 0 fallos.
  Datos de movimientos, IK, parada, bloqueo, rotura de guardia, esquiva,
  choque contra la pared (sin atravesarla), remate sincronizado, y tres
  combates completos (uno por dificultad) contra un jugador guionizado que
  ataca sin parar: sin valores inválidos, cuerpos que no se atraviesan
  (distancia mínima ~0,6 m), pies apoyados sin deslizamiento, ambos atacan.
  El resultado varía entre ejecuciones (la IA es aleatoria): en Aprendiz el
  jugador "aporreador" suele ganar; en Duelo y Maestro gana o pierde.
- **Capturas reales** con el renderizador GL Compatibility (`tests/capture.gd`):
  menú, poses de contacto y reacciones, combate guionizado. Ver `docs/capturas/`.

## No verificado todavía

- ❌ **Nada probado en un teléfono**: rendimiento real, tacto de los controles,
  vibración, muescas, temperatura.
- ❌ **El sonido no se ha escuchado**: está sintetizado y medido (niveles), pero
  nadie lo ha oído aún. Es provisional.
- ⚠️ El "game feel" solo se ha juzgado con capturas y datos; necesita manos
  humanas para ajustar tiempos (hit-stop, ventanas de combo, velocidad).

## Lista para la primera prueba en Android

- [ ] Se instala y arranca en horizontal a pantalla completa.
- [ ] ≥ 55 FPS estables durante un combate (mirar con el monitor de Godot).
- [ ] Joystick + GOLPE a la vez; respuesta inmediata del jab.
- [ ] Parada: ¿la ventana de 160 ms es justa o frustrante?
- [ ] Vibración perceptible pero no molesta.
- [ ] Botones no tapados por la muesca; legibles en 6".
- [ ] 10 minutos de juego: temperatura y estabilidad.

## Siguientes pasos (por prioridad, sin añadir contenido por añadirlo)

1. Probar en teléfono y ajustar tiempos con sensaciones reales.
2. Mejorar las formas de los personajes (manos con dedos simplificados, pies
   con talón) y valorar un modelo esculpido con el mismo esqueleto lógico.
3. Pasos laterales de la IA más variados y lectura de patrones del jugador.
4. Segunda interacción de escenario más cinematográfica (barandilla/tinajas que
   se rompen) solo si la primera demuestra valor en el teléfono.
