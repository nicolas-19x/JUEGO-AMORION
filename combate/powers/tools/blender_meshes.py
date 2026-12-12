"""Geometría de los poderes, hecha con Blender como módulo de Python (bpy).

  vortex_tongues.glb  tres lenguas de fuego retorcidas en espiral alrededor de un eje
                      (Blender +Y = adelante = -Z en Godot); UV: u a lo ancho, v a lo largo
  vortex_core.glb     cono-tubo del núcleo del vórtice; UV: u alrededor, v a lo largo
  flame_horns.glb     corona de 7 cuernos de fuego curvados que brotan del suelo; UV: v = altura
  energy_shell.glb    esfera geodésica de baja resolución con UV esférica (núcleo de energía)

Uso:  /ruta/python-con-bpy powers/tools/blender_meshes.py -- powers/shared/meshes
"""
import math
import os
import sys

import bpy

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "powers/shared/meshes"


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh_from(name, verts, faces, uvs):
    """verts: lista de (x,y,z); faces: índices; uvs: un (u,v) por vértice."""
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            # glTF invierte V al exportar: se compensa aquí para que en Godot
            # UV.y = 0 sea la base y 1 la punta, como esperan los shaders.
            u_, v_ = uvs[me.loops[li].vertex_index]
            uv.data[li].uv = (u_, 1.0 - v_)
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def grid_faces(base, nu, nv):
    f = []
    for j in range(nv - 1):
        for i in range(nu - 1):
            a = base + j * nu + i
            f.append((a, a + 1, a + nu + 1, a + nu))
    return f


def export(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="NONE")
    print("exportado", path)


def vortex():
    reset()
    L = 4.2
    nu, nv = 8, 44
    verts, faces, uvs = [], [], []
    for t in range(3):
        base = len(verts)
        for j in range(nv):
            v = j / (nv - 1)
            r = 0.1 + 0.95 * v ** 0.7 * (1.0 - 0.3 * v)
            aw = 1.25 * (1.0 - 0.45 * v)                     # ancho angular de la lengua
            th0 = t * 2 * math.pi / 3 + v * 1.5 * math.pi       # giro a lo largo
            for i in range(nu):
                u = i / (nu - 1)
                th = th0 + (u - 0.5) * aw
                rr = r * (1.0 + 0.22 * math.sin(u * math.pi))   # panza: volumen
                verts.append((math.cos(th) * rr, v * L, math.sin(th) * rr))
                uvs.append((u, v))
        faces += grid_faces(base, nu, nv)
    tongues = mesh_from("vortex_tongues", verts, faces, uvs)
    export("vortex_tongues", [tongues])

    reset()
    nu, nv = 18, 36
    verts, faces, uvs = [], [], []
    for j in range(nv):
        v = j / (nv - 1)
        r = 0.05 + 0.42 * v ** 0.8 * (1.0 - 0.55 * v)
        for i in range(nu):
            u = i / (nu - 1)
            th = u * 2 * math.pi
            verts.append((math.cos(th) * r, v * L * 0.92, math.sin(th) * r))
            uvs.append((u, v))
    faces = grid_faces(0, nu, nv)
    core = mesh_from("vortex_core", verts, faces, uvs)
    export("vortex_core", [core])


def horns():
    reset()
    verts, faces, uvs = [], [], []
    n = 7
    sides, rings = 7, 16
    for k in range(n):
        ang = k * 2 * math.pi / n + (0.25 if k % 2 else -0.1)
        h = 1.15 + 0.55 * ((k * 37) % 5) / 4.0
        out = 0.45 + 0.08 * (k % 3)
        lean = 0.55 + 0.15 * ((k * 13) % 3)
        cx, cy = math.cos(ang), math.sin(ang)
        base = len(verts)
        for j in range(rings):
            v = j / (rings - 1)
            # eje curvado: sale del anillo y se abre hacia fuera al subir
            px = cx * (out + lean * v ** 1.6)
            py = cy * (out + lean * v ** 1.6)
            pz = h * v
            rad = 0.2 * (1.0 - v) ** 1.25 + 0.004
            for i in range(sides):
                u = i / (sides - 1)
                th = u * 2 * math.pi
                # sección aplanada: más ancha en la tangente del anillo (lengua, no tubo)
                tx, ty = -cy, cx
                ox = tx * math.cos(th) * rad * 1.5 + cx * math.sin(th) * rad * 0.7
                oy = ty * math.cos(th) * rad * 1.5 + cy * math.sin(th) * rad * 0.7
                verts.append((px + ox, py + oy, pz))
                uvs.append((u, v))
        faces += grid_faces(base, sides, rings)
    ob = mesh_from("flame_horns", verts, faces, uvs)
    export("flame_horns", [ob])


def shell():
    reset()
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1.0)
    ob = bpy.context.active_object
    ob.name = "energy_shell"
    for p in ob.data.polygons:
        p.use_smooth = True
    export("energy_shell", [ob])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    vortex()
    horns()
    shell()
