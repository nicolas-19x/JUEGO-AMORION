"""Objetos del escenario modelados en Blender (sin interfaz).

Uso:  /ruta/python-con-bpy tools/blender/props.py <carpeta_salida>

Genera GLB en metros, con el origen en el centro de la base (o en el centro de masa para las
piezas de rotura), materiales PBR sencillos y caras biseladas para que la luz de atardecer
dibuje los cantos:
  crate.glb            caja de madera de tablas con travesaños
  crate_plank_*.glb    tablas sueltas para cuando la caja se rompe
  barrel.glb           barril de duelas con aros de hierro
  jar.glb              tinaja de barro (torno)
  jar_shard_*.glb      tiestos de la tinaja rota
  bucket.glb           cubo metálico abollado
"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else sys.argv[-1]
os.makedirs(OUT, exist_ok=True)
random.seed(7)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, rough=0.8, metal=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    # glTF guarda el color base en lineal: los valores se escriben en sRGB y se convierten aquí
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in color], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def box(name, size, loc, mat, bevel=0.006, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        md = o.modifiers.new("bevel", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier="bevel")
    o.data.materials.append(mat)
    return o


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    return o


def jitter_verts(o, amount):
    """Irregularidad leve: madera vieja, barro a mano."""
    for v in o.data.vertices:
        v.co += Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))) * amount


def shade(o, angle=40):
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    try:
        bpy.ops.object.shade_auto_smooth(angle=math.radians(angle))
    except Exception:
        bpy.ops.object.shade_smooth()


def export(name, objs=None):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    for o in (objs or bpy.context.scene.objects):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    print("exportado", path)


# ---------------------------------------------------------------------------
def crate():
    """Caja de 0.55 m: seis caras de tablas con hueco, travesaños en diagonal y esquineras."""
    reset()
    S = 0.55
    woods = [material("madera_%d" % i, c, 0.88) for i, c in enumerate(
        [(0.47, 0.34, 0.23), (0.53, 0.39, 0.26), (0.41, 0.3, 0.2)])]
    dark = material("madera_oscura", (0.3, 0.19, 0.11), 0.9)
    parts = []
    n = 4
    gap = 0.008
    w = (S - gap * (n - 1)) / n
    t = 0.022
    planks = []   # (tamaño, posición) para las piezas de rotura
    for axis in range(3):
        for side in (-1, 1):
            for k in range(n):
                off = -S / 2 + w / 2 + k * (w + gap)
                size = [S, S, S]
                loc = [0.0, 0.0, 0.0]
                size[axis] = t
                loc[axis] = side * (S / 2 - t / 2)
                other = (axis + 1) % 3
                size[other] = w
                loc[other] = off
                third = (axis + 2) % 3
                size[third] = S - 0.004
                loc[2] += S / 2
                p = box("tabla", size, loc, random.choice(woods), 0.004)
                jitter_verts(p, 0.0015)
                parts.append(p)
                planks.append((tuple(size), tuple(loc)))
    # travesaños y esquineras de madera oscura
    for axis in (0, 1):
        for side in (-1, 1):
            for z in (0.035, S - 0.035):
                size = [S + 0.01, S + 0.01, 0.06]
                loc = [0, 0, z]
                size[axis] = 0.02
                loc[axis] = side * (S / 2 + 0.006)
                parts.append(box("travesano", size, loc, dark, 0.004))
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box("esquina", (0.05, 0.05, S + 0.006), (sx * (S / 2 - 0.018), sy * (S / 2 - 0.018), S / 2), dark, 0.005))
    o = join(parts, "crate")
    shade(o)
    export("crate", [o])
    # tablas sueltas: tres tamaños de tabla rota
    for i, (L, wd) in enumerate([(S, w), (S * 0.62, w), (S * 0.4, w * 0.9)]):
        reset()
        mat = material("madera_%d" % i, [(0.47, 0.34, 0.23), (0.53, 0.39, 0.26), (0.41, 0.3, 0.2)][i], 0.88)
        p = box("crate_plank_%d" % i, (L, wd, t), (0, 0, 0), mat, 0.004)
        # extremo astillado
        bm = bmesh.new()
        bm.from_mesh(p.data)
        for v in bm.verts:
            if v.co.x > L / 2 - 0.01:
                v.co.x += random.uniform(-0.03, 0.02)
                v.co.z += random.uniform(-0.004, 0.004)
        bm.to_mesh(p.data)
        bm.free()
        shade(p)
        export("crate_plank_%d" % i, [p])


def lathe(name, profile, mat, seg=24, cap=True, jit=0.0):
    """Superficie de revolución: profile = [(radio, altura)] de abajo arriba."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        ring = []
        for s in range(seg):
            a = 2 * math.pi * s / seg
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(seg):
            a, b = rings[i][s], rings[i][(s + 1) % seg]
            c, d = rings[i + 1][(s + 1) % seg], rings[i + 1][s]
            bm.faces.new((a, b, c, d))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    if jit > 0:
        jitter_verts(o, jit)
    bpy.context.view_layer.objects.active = o
    return o


def barrel():
    """Barril de 0.78 m: 16 duelas con panza, tapas y tres aros de hierro."""
    reset()
    H = 0.78
    R0, R1 = 0.23, 0.27
    woods = [material("duela_%d" % i, c, 0.85) for i, c in enumerate(
        [(0.45, 0.31, 0.2), (0.5, 0.35, 0.22), (0.39, 0.27, 0.18)])]
    iron = material("hierro", (0.16, 0.15, 0.15), 0.55, 0.85)
    parts = []
    n = 16
    for k in range(n):
        a0 = 2 * math.pi * k / n + 0.012
        a1 = 2 * math.pi * (k + 1) / n - 0.012
        bm = bmesh.new()
        prof = []
        steps = 8
        for i in range(steps + 1):
            z = H * i / steps
            r = R0 + (R1 - R0) * math.sin(math.pi * i / steps)
            prof.append((r, z))
        cols = []
        for (r, z) in prof:
            row = []
            for a in (a0, (a0 + a1) / 2, a1):
                for rr in (r, r - 0.018):
                    row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z)))
            cols.append(row)
        for i in range(steps):
            A, B = cols[i], cols[i + 1]
            # exterior (0,2,4), interior (1,3,5)
            for j in (0, 2):
                bm.faces.new((A[j], A[j + 2], B[j + 2], B[j]))
                bm.faces.new((A[j + 3], A[j + 1], B[j + 1], B[j + 3]))
            bm.faces.new((A[1], A[0], B[0], B[1]))
            bm.faces.new((A[4], A[5], B[5], B[4]))
        me = bpy.data.meshes.new("duela")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("duela", me)
        bpy.context.collection.objects.link(o)
        o.data.materials.append(random.choice(woods))
        parts.append(o)
    for z in (0.04, H - 0.04):
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=R0 - 0.01, depth=0.02, location=(0, 0, z))
        c = bpy.context.object
        c.data.materials.append(woods[2])
        parts.append(c)
    for z, r in ((0.07, R0 + 0.012), (H * 0.5, R1 + 0.006), (H - 0.07, R0 + 0.012)):
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.009, major_segments=32, minor_segments=6, location=(0, 0, z))
        c = bpy.context.object
        c.scale = (1, 1, 2.2)
        bpy.ops.object.transform_apply(scale=True)
        c.data.materials.append(iron)
        parts.append(c)
    o = join(parts, "barrel")
    shade(o, 35)
    export("barrel", [o])


def jar():
    """Tinaja de barro de 0.62 m, hecha a torno, con labio y franja pintada."""
    reset()
    clay = material("barro", (0.56, 0.34, 0.25), 0.7)
    band = material("barro_franja", (0.28, 0.15, 0.1), 0.75)
    prof = [(0.12, 0.0), (0.16, 0.02), (0.22, 0.12), (0.255, 0.26), (0.245, 0.38), (0.19, 0.5),
            (0.13, 0.56), (0.12, 0.6), (0.145, 0.615), (0.14, 0.625)]
    o = lathe("jar", prof, clay, 28, True, 0.002)
    # franja: un anillo apenas mayor alrededor de la panza
    f = lathe("franja", [(0.257, 0.29), (0.258, 0.31), (0.256, 0.33)], band, 28, False)
    o = join([o, f], "jar")
    shade(o, 60)
    export("jar", [o])
    # tiestos: casquetes curvos con borde irregular
    for i in range(4):
        reset()
        clay = material("barro", (0.56, 0.34, 0.25), 0.7)
        clay.use_backface_culling = False   # tiesto fino: se ve por las dos caras
        a0 = random.uniform(0, 6.28)
        da = random.uniform(0.7, 1.2)
        z0 = random.uniform(0.05, 0.3)
        dz = random.uniform(0.12, 0.22)
        bm = bmesh.new()
        grid = []
        nu, nv = 5, 4
        for iu in range(nu):
            row = []
            for iv in range(nv):
                a = a0 + da * iu / (nu - 1)
                z = z0 + dz * iv / (nv - 1)
                r = 0.25 + random.uniform(-0.006, 0.006)
                row.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)))
            grid.append(row)
        for iu in range(nu - 1):
            for iv in range(nv - 1):
                bm.faces.new((grid[iu][iv], grid[iu + 1][iv], grid[iu + 1][iv + 1], grid[iu][iv + 1]))
        me = bpy.data.meshes.new("shard")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("jar_shard_%d" % i, me)
        bpy.context.collection.objects.link(o)
        o.data.materials.append(clay)
        # centrar en su centro de masa
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
        o.location = (0, 0, 0)
        export("jar_shard_%d" % i, [o])


def bucket():
    """Cubo de zinc de 0.32 m, abollado, con asa."""
    reset()
    zinc = material("zinc", (0.55, 0.56, 0.55), 0.42, 0.9)
    prof = [(0.12, 0.0), (0.125, 0.01), (0.16, 0.3), (0.168, 0.315), (0.163, 0.32)]
    o = lathe("bucket", prof, zinc, 24, False, 0.0)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for v in bm.verts:
        a = math.atan2(v.co.y, v.co.x)
        d = math.exp(-((a - 0.8) ** 2) / 0.08) * 0.018 * min(1.0, v.co.z / 0.15)
        v.co.x -= math.cos(a) * d
        v.co.y -= math.sin(a) * d
    # fondo
    bottom = [v for v in bm.verts if v.co.z < 0.001]
    if len(bottom) > 2:
        bottom.sort(key=lambda v: math.atan2(v.co.y, v.co.x))
        bm.faces.new(bottom)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data)
    bm.free()
    bpy.ops.mesh.primitive_torus_add(major_radius=0.165, minor_radius=0.004, major_segments=24, minor_segments=4,
                                     location=(0, 0, 0.32), rotation=(math.pi / 2, 0, 0))
    h = bpy.context.object
    bm = bmesh.new()
    bm.from_mesh(h.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < -0.01], context="VERTS")
    bm.to_mesh(h.data)
    bm.free()
    h.data.materials.append(zinc)
    o = join([o, h], "bucket")
    shade(o, 50)
    export("bucket", [o])


crate()
barrel()
jar()
bucket()
print("listo")
