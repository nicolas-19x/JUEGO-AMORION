# Herramientas externas

- `claude-code-game-studios/`: plantilla de Claude Code Game Studios (MIT, Donchitos), copia de
  `abc0de7`. Se usa abriendo Claude Code **dentro de esa carpeta** (trae su propio `.claude/` con
  skills, agentes y hooks, que no se mezclan con los del proyecto). Genera juegos de navegador.
- Skills de Godogen (htdt/godogen): `.claude/skills/engine-guide` y `.claude/skills/asset-gen`.
  `asset-gen` solo gasta dinero si hay API keys; sin ellas solo se usa lo local y gratuito.
- Servidor MCP de Godot: `.mcp.json` (`@coding-solo/godot-mcp`).
- Terrain3D (TokisanGames, MIT, 1.2.0-dev): `combate/addons/terrain_3d`, compilado aquí para
  Linux x86_64 y Android arm64/arm32, **solo versión debug** (los exports de lanzamiento
  necesitarían compilar `template_release`). Compilar: `scons platform=<linux|android>
  arch=<x86_64|arm64|arm32> target=template_debug` en el repo de Terrain3D (con godot-cpp y,
  para Android, `ANDROID_HOME` con el NDK 28.1.13356709).
- Effekseer (effekseer/EffekseerForGodot4, MIT): `combate/addons/effekseer`, compilado aquí para
  Linux x86_64 y Android arm64/arm32 (release). Carga bien (`EffekseerEmitter3D`, `EffekseerEffect`)
  y entra en el APK. Para crear efectos hace falta el editor Effekseer (aplicación de escritorio,
  no instalable aquí); sin él solo se pueden reproducir efectos `.efkefc` ya hechos.
- Jolt Physics: activado en `combate/project.godot` (`3d/physics_engine="Jolt Physics"`).
- MakeHuman (makehumancommunity/makehuman): el código y sus dependencias de Python se
  instalaron, pero **no funciona**: su script de assets clona `makehuman-assets`, al que la red
  de esta sesión no da acceso. Sin esos datos base no arranca. No está en el repo.

## Dónde se usan en CONTACTO (0.7.0)

| Herramienta | Uso |
|---|---|
| Blender (bpy, como módulo de Python, vía `asset-gen`) | `combate/tools/blender/props.py` → `combate/assets/props/*.glb` |
| Jolt Physics | objetos rompibles y sus restos (`combate/scripts/arena/breakable.gd`) |
| Terrain3D | escenario La Cantera (`combate/scripts/arena/cantera.gd`) |
| Effekseer | onda expansiva (`ImpactFx.shockwave`, muestra `Simple_Ring_Shape1`) |
| `engine-guide` (Godogen) | movie writer para el tráiler (`combate/tests/trailer.gd`) y reglas de formas de colisión |

Blender como módulo se instaló en un entorno temporal de esta sesión (`pip install bpy`,
Python 3.13); no queda en el repo: para regenerar los GLB hay que reinstalarlo.
