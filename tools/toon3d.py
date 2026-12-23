"""Estúdio 3D mínimo sobre o Blender (módulo bpy): monta bonecos com formas simples e
renderiza uma folha inteira de sprites de uma vez, com câmera ortográfica."""
import os
from math import sin, cos, pi, radians, sqrt
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

U = 0.05                    # 1 px do sprite = 0.05 unidade do Blender
INK = (58, 30, 62)          # contorno ameixa


def T(x, y, z): return Matrix.Translation((x, y, z))
def R(axis, deg): return Matrix.Rotation(radians(deg), 4, axis)
def S(x, y, z): return Matrix.Diagonal((x, y, z, 1))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear(); _mesh.clear()


_mats, _mesh = {}, {}


def lin(c):
    c = c.lstrip("#")
    v = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v)


def mat(color, rough=.55, glow=0.0, coat=0.0, sss=0.0, metal=0.0, alpha=1.0):
    key = (color, rough, glow, coat, sss, metal, alpha)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(str(len(_mats)))
    if not m.node_tree:
        m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    c = (*lin(color), 1)
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Alpha"].default_value = alpha
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (.5, .2, .12)
        b.inputs["Subsurface Scale"].default_value = .25
    if glow:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = glow
    _mats[key] = m
    return m


def mesh_from(name, verts, faces, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.update()
    return me


def grid_mesh(name, rows, closed=True, smooth=True):
    """Liga anéis de pontos (listas do mesmo tamanho) em uma superfície."""
    n = len(rows[0])
    v = [p for r in rows for p in r]
    f = []
    for i in range(len(rows) - 1):
        for j in range(n if closed else n - 1):
            k = (j + 1) % n
            f.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
    return mesh_from(name, v, f, smooth)


def unit(kind):
    if kind in _mesh:
        return _mesh[kind]
    if kind == "sphere":
        rows = [[(cos(a) * sin(t), sin(a) * sin(t), cos(t)) for a in np.linspace(0, 2 * pi, 24, False)] for t in np.linspace(.001, pi - .001, 15)]
        me = grid_mesh(kind, rows)
    elif kind == "box":                                   # cubo de cantos macios (superelipsoide)
        def p(w, e): return np.sign(w) * abs(w) ** e
        rows = [[(p(cos(a), .28) * p(sin(t), .28), p(sin(a), .28) * p(sin(t), .28), p(cos(t), .28)) for a in np.linspace(0, 2 * pi, 40, False)] for t in np.linspace(.001, pi - .001, 25)]
        me = grid_mesh(kind, rows)
    elif kind == "cone":
        rows = [[(cos(a) * r, sin(a) * r, z) for a in np.linspace(0, 2 * pi, 24, False)] for r, z in ((.001, 0), (1, 0), (1, .02), (.04, .98), (.001, 1))]
        me = grid_mesh(kind, rows)
    elif kind == "cyl":
        rows = [[(cos(a) * r, sin(a) * r, z) for a in np.linspace(0, 2 * pi, 28, False)] for r, z in ((.001, 0), (.94, 0), (1, .05), (1, .95), (.94, 1), (.001, 1))]
        me = grid_mesh(kind, rows)
    elif kind == "torus":
        rows = [[(cos(a) * (1 + .25 * cos(b)), sin(a) * (1 + .25 * cos(b)), .25 * sin(b)) for a in np.linspace(0, 2 * pi, 30, False)] for b in np.linspace(0, 2 * pi, 11)]
        me = grid_mesh(kind, rows)
    elif kind == "star":
        pts = []
        for i in range(10):
            r = 1 if i % 2 == 0 else .48
            pts.append((cos(pi / 2 + i * pi / 5) * r, sin(pi / 2 + i * pi / 5) * r))
        v = [(0, -.3, 0)] + [(x, 0, z) for x, z in pts] + [(0, .3, 0)]
        f = [(0, 1 + i, 1 + (i + 1) % 10) for i in range(10)] + [(11, 1 + (i + 1) % 10, 1 + i) for i in range(10)]
        me = mesh_from(kind, v, f, False)
    _mesh[kind] = me
    return me


class Doll:
    """Acumula formas no espaço do boneco: +X é para onde ele olha, -Y é o lado da câmera, +Z é para cima."""

    def __init__(self, base):
        self.base = base
        self.m = Matrix.Identity(4)
        self.col = bpy.context.scene.collection
        self.base_faces = []

    def obj(self, me, m, material):
        o = bpy.data.objects.new("o", me)
        self.col.objects.link(o)
        if not me.materials:
            me.materials.append(None)
        o.material_slots[0].link = "OBJECT"
        o.material_slots[0].material = material
        o.matrix_world = self.base @ self.m @ m
        return o

    def ell(self, c, r, material, rot=None, kind="sphere"):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        return self.obj(unit(kind), T(*c) @ (rot or Matrix.Identity(4)) @ S(*r), material)

    def cap(self, p, q, r0, r1, material):
        p, q = Vector(p), Vector(q)
        d = q - p
        ln = max(d.length, .01)
        rows = []
        for t in np.linspace(-pi / 2, 0, 5):
            rows.append((r0 * cos(t) + 1e-3, r0 * sin(t)))
        for t in np.linspace(0, pi / 2, 5):
            rows.append((r1 * cos(t) + 1e-3, ln + r1 * sin(t)))
        me = grid_mesh("cap", [[(cos(a) * r, sin(a) * r, z) for a in np.linspace(0, 2 * pi, 14, False)] for r, z in rows])
        rot = Vector((0, 0, 1)).rotation_difference(d.normalized() if d.length > .01 else Vector((0, 0, 1))).to_matrix().to_4x4()
        return self.obj(me, T(*p) @ rot, material)

    def chain(self, pts, radii, material):
        for i in range(len(pts) - 1):
            self.cap(pts[i], pts[i + 1], radii[i], radii[i + 1], material)

    def frill(self, top, bottom, r0, r1, material, waves=11, amp=.12, phase=0.0, sway=0.0, flat=1.0):
        """Saia ou babado: superfície de revolução com ondas que crescem até a barra."""
        rows = []
        for t in np.linspace(0, 1, 7):
            r = r0 + (r1 - r0) * t ** .75
            z = top + (bottom - top) * t
            rows.append([(cos(a) * r * (1 + amp * t * sin(a * waves + phase)) + sway * t * t, sin(a) * r * flat * (1 + amp * t * sin(a * waves + phase)),
                          z + amp * t * r * .45 * cos(a * waves + phase)) for a in np.linspace(0, 2 * pi, 88, False)])
        return self.obj(grid_mesh("frill", rows), Matrix.Identity(4), material)


def studio(w, h, samples=40, sun=3.0, fill=.62, rim=True, energy_tint="#fff4e6"):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.denoiser = "OPENIMAGEDENOISE"
    sc.cycles.max_bounces = 4
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = int(w), int(h)
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    wd = bpy.data.worlds.new("w"); sc.world = wd
    if not wd.node_tree:
        wd.use_nodes = True
    bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (*lin("#e4dcff"), 1); bg.inputs[1].default_value = fill
    def lamp(rot, e, c, ang):
        l = bpy.data.lights.new("s", "SUN"); l.energy = e; l.color = lin(c); l.angle = radians(ang)
        o = bpy.data.objects.new("s", l); o.rotation_euler = [radians(a) for a in rot]; sc.collection.objects.link(o)
    lamp((46, 0, 22), sun, energy_tint, 12)
    if rim:
        lamp((-58, 0, -40), 1.3, "#ffc9e6", 8)


def camera(cx, cz, width, tilt=0.0):
    sc = bpy.context.scene
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = width; c.clip_end = 1000
    o = bpy.data.objects.new("c", c)
    o.matrix_world = T(cx, -200, cz) @ R("X", 90 - tilt)
    sc.collection.objects.link(o); sc.camera = o
    # a escala ortográfica vale para o lado maior
    if sc.render.resolution_y > sc.render.resolution_x:
        c.ortho_scale = width * sc.render.resolution_y / sc.render.resolution_x


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return Image.open(path).convert("RGBA")


def crisp(im, scale, ink=INK, pop=1.22):
    """Reduz, endurece a silhueta e põe contorno de 1 px."""
    a = np.asarray(im).astype(np.float32) / 255
    h, w = a.shape[0] // scale, a.shape[1] // scale
    a = a[:h * scale, :w * scale].reshape(h, scale, w, scale, 4)
    al = a[..., 3].mean(axis=(1, 3))
    rgb = (a[..., :3] * a[..., 3:]).sum(axis=(1, 3)) / np.maximum(a[..., 3:].sum(axis=(1, 3)), 1e-5)
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = np.clip(grey + (rgb - grey) * pop, 0, 1)
    m = al > .45
    p = np.pad(m, 1)
    edge = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m
    out = np.zeros((h, w, 4), np.uint8)
    out[m, :3] = (rgb[m] * 255).round(); out[m, 3] = 255
    out[edge] = (*ink, 255)
    return Image.fromarray(out, "RGBA")


def sheet(anims, build, w, h, ox, oy, yaw=-42, scale=2, samples=40, tmp="/tmp/sheet.png"):
    """anims: {nome: (fps, laço, [poses])}. Devolve (imagem, dados)."""
    reset()
    cols, rows = max(len(v[2]) for v in anims.values()), len(anims)
    studio(cols * w * scale, rows * h * scale, samples)
    meta = {}
    for r, (k, (fps, loop, poses)) in enumerate(anims.items()):
        meta[k] = {"row": r, "n": len(poses), "fps": fps, "loop": loop}
        for i, pose in enumerate(poses):
            at = T((i * w + ox) * U, 0, -(r * h + oy) * U)
            build(Doll(at @ R("Z", yaw) @ S(U, U, U)), pose)
    W, H = cols * w, rows * h
    camera(W / 2 * U, -H / 2 * U, W * U)
    im = crisp(render(tmp), scale)
    return im, {"cols": cols, "rows": rows, "w": w, "h": h, "ox": ox, "oy": oy, "anims": meta}
