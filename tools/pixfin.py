"""Acabamento de pixel art. O modelo 3D só diz que material está em cada ponto, onde bate a luz e o que
está na frente; a cor sai de paletas curtas, em blocos, com contorno, trama e pixels postos à mão."""
import os
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image
import toon3d as t3

SUB = 4                     # subamostras por pixel final, em cada eixo
INK = (20, 12, 34)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32

ids = []                    # nome do material -> número
_mats = {}


def hexrgb(c):
    c = c.lstrip("#")
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float)


def flat_mat(key):
    """Material que só carrega um número; troca o mat() do estúdio."""
    if key not in _mats:
        ids.append(key)
        n = len(ids)
        m = bpy.data.materials.new("id%d" % n)
        _emit(m, (n % 256 / 255, n // 256 / 255, 0), True)
        _mats[key] = m
    return _mats[key]


def _emit(m, color=None, depth=False):
    """Emissão pura. Com depth, o azul guarda a profundidade, e um só render traz o número e a distância."""
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out, em = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs[0], out.inputs[0])
    if color and depth:
        g, s, r, c = (nt.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "SeparateXYZ", "MapRange", "CombineColor"))
        r.inputs["From Min"].default_value = -12; r.inputs["From Max"].default_value = 12
        c.inputs[0].default_value, c.inputs[1].default_value = color[:2]
        nt.links.new(g.outputs["Position"], s.inputs[0]); nt.links.new(s.outputs[1], r.inputs["Value"])
        nt.links.new(r.outputs[0], c.inputs[2]); nt.links.new(c.outputs[0], em.inputs[0])
    elif color:
        em.inputs[0].default_value = (*color, 1)
    return nt, em


def clear():
    t3.reset(); ids.clear(); _mats.clear()


TMP = ("/dev/shm" if os.path.isdir("/dev/shm") else "/tmp") + f"/pass{os.getpid()}"


def passes(w, h, cx, cz, width, sun=(38, 0, -28), tmp=TMP):
    """Devolve id, luz (0 a 1) e profundidade em w*SUB por h*SUB."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    c = sc.cycles
    c.use_denoising = False; c.max_bounces = 0; c.pixel_filter_type = "BOX"; c.filter_width = .01
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w * SUB, h * SUB, 100
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.image_settings.color_depth = "16"; sc.render.image_settings.compression = 0
    sc.view_settings.view_transform = "Raw"
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
    next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND").inputs[1].default_value = 0
    l = bpy.data.lights.new("sol", "SUN"); l.energy = np.pi; l.angle = 0
    o = bpy.data.objects.new("sol", l); o.rotation_euler = [np.radians(a) for a in sun]; sc.collection.objects.link(o)
    t3.camera(cx, cz, width)
    vl = bpy.context.view_layer
    out = {}
    for name in ("id", "luz"):
        c.samples = 1                                       # sol sem tamanho e filtro mínimo: mais amostras dão o mesmo valor
        if name == "luz":
            m = bpy.data.materials.new("luz"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            a, b = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfDiffuse")
            b.inputs[0].default_value = (1, 1, 1, 1); nt.links.new(b.outputs[0], a.inputs[0]); vl.material_override = m
        sc.render.filepath = f"{tmp}_{name}.png"
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(f"{tmp}_{name}.png", check_existing=False); im.colorspace_settings.name = "Raw" if "Raw" in bpy.types.Image.bl_rna.properties else "Non-Color"
        a = np.empty(w * SUB * h * SUB * 4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im)
        out[name] = a.reshape(h * SUB, w * SUB, 4)[::-1]
    vl.material_override = None
    i = out["id"]
    num = (np.round(i[..., 0] * 255) + 256 * np.round(i[..., 1] * 255)).astype(np.int32)
    num[i[..., 3] < .5] = 0
    return num, out["luz"][..., 0], i[..., 2] * 24 - 12


def reduce(num, lit, dep, cover=.5):
    """Cada pixel final fica com o material que mais aparece dentro dele."""
    h, w = num.shape[0] // SUB, num.shape[1] // SUB
    def cells(a): return a.reshape(h, SUB, w, SUB).transpose(0, 2, 1, 3).reshape(h, w, SUB * SUB)
    n, l, d = cells(num), cells(lit), cells(dep)
    big = np.zeros((h, w), np.int32)
    for y in range(h):
        r = n[y]
        cnt = ((r[:, :, None] == r[:, None, :]) & (r[:, None, :] > 0)).sum(2)
        big[y] = np.take_along_axis(r, cnt.argmax(1)[:, None], 1)[:, 0]
    big[(n > 0).mean(2) < cover] = 0
    same = n == big[..., None]
    k = np.maximum(same.sum(2), 1)
    return big, (l * same).sum(2) / k, (d * same).sum(2) / k


def near(a, dy, dx, fill=0):
    """Vizinho de cada pixel."""
    h, w = a.shape
    p = np.pad(a, 1, constant_values=fill)
    return p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]


N4 = ((0, 1), (0, -1), (1, 0), (-1, 0))


def tidy(tone, num, rounds=2):
    """Tira pixel solto: tom sem vizinho igual vira o tom dos vizinhos."""
    for _ in range(rounds):
        eq = sum(((near(tone, *q, -9) == tone) & (near(num, *q) == num)).astype(int) for q in N4)
        lo = eq == 0
        best = np.max([np.where(near(num, *q) == num, near(tone, *q, -9), -9) for q in N4], axis=0)
        tone = np.where(lo & (best >= 0), best, tone)
    return tone


def finish(num, lit, dep, ramps, cuts=(.22, .86), jump=.12, ink=INK, dither=0.0, inner=True, outline=True):
    """ramps: {material: [linha, sombra, base, luz]}. Devolve a imagem RGBA em numpy."""
    h, w = num.shape
    lit2 = lit
    if dither:
        lit2 = lit + (np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] - .5) * dither
    tone = 1 + (lit2 > cuts[0]).astype(int) + (lit2 > cuts[1]).astype(int)
    if not dither:
        tone = tidy(tone, num)
    if inner:
        line = np.zeros((h, w), bool)
        for q in N4:
            nn = near(num, *q)
            line |= (nn > 0) & (num > 0) & (dep - near(dep, *q) > jump)
        tone[line] = 0
    table = np.zeros((len(ids) + 1, 4, 3))
    for i, k in enumerate(ids):
        table[i + 1] = [hexrgb(c) for c in ramps[k]]
    out = np.zeros((h, w, 4), np.uint8)
    m = num > 0
    out[m, :3] = table[num[m], tone[m]]
    out[m, 3] = 255
    if outline:
        e = np.any([near(m.astype(int), *q) > 0 for q in N4], axis=0) & ~m
        out[e] = (*ink, 255)
    return out


def stamp(a, x, y, rows, pal):
    """Pixels postos à mão. Ponto é transparente."""
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c != "." and 0 <= y + j < a.shape[0] and 0 <= x + i < a.shape[1]:
                a[y + j, x + i] = (*hexrgb(pal[c]).astype(int), 255)
