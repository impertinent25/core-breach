"""Folhas de sprites em estilo 32 bits (480x270): seis tons por material, trama, contorno e rosto à mão.
Uso: python3 sheets32.py [isis flor bocejo rodinha algodao bolinha] [--so=idle,walk] [--previa]"""
import json, os, sys
from math import pi
import px32, anims32 as an, armas, roupas
from px32 import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
# nome: (boneco de gen_dolls, animações, largura, altura, origem x, origem y, colunas, amassa pelo boneco?)
SHEETS = {
    "isis": ("isis", an.isis, 176, 124, 72, 106, 16, False), "flor": ("flor", an.flor, 66, 60, 32, 50, 8, False), "loba": ("loba", an.loba, 216, 168, 98, 150, 6, True),
    "bocejo": ("bocejo", lambda: an.zumbi(), 102, 90, 48, 78, 8, False), "rodinha": ("rodinha", lambda: an.zumbi(run=True), 96, 84, 45, 72, 8, False),
    "algodao": ("algodao", lambda: an.zumbi(big=True), 168, 140, 69, 120, 8, False), "bolinha": ("bolinha", an.bolinha, 60, 58, 29, 47, 8, True),
    "gelado": ("gelado", lambda: an.zumbi(), 102, 90, 48, 78, 8, False), "pirulito": ("pirulito", lambda: an.zumbi(run=True), 96, 96, 45, 84, 8, False),
    "chiclete": ("chiclete", lambda: an.zumbi(big=True), 168, 152, 69, 132, 8, False), "pipoca": ("pipoca", an.bolinha, 60, 58, 29, 47, 8, True),
    "manivela": ("manivela", lambda: an.zumbi(big=True), 168, 152, 69, 132, 8, False), "canudo": ("canudo", lambda: an.zumbi(big=True), 168, 152, 69, 132, 8, False),
    "reflexo": ("reflexo", lambda: an.zumbi(big=True), 168, 152, 69, 132, 8, False), "barao": ("barao", lambda: an.zumbi(big=True), 168, 152, 69, 132, 8, False),
    "morcegoma": ("morcegoma", lambda: voador(), 66, 58, 33, 47, 8, True),
}
NECK = {"bocejo": 26, "rodinha": 24, "algodao": 33, "gelado": 24, "pirulito": 26, "chiclete": 30, "manivela": 33, "canudo": 34, "reflexo": 37, "barao": 31}       # altura do pescoço, em pixels acima do pé

# Cor marcada -> (cor de verdade, número da peça). Ver as constantes de peças em gen_dolls.py.
# Isis: 1 laço, 2 vestido, 3 mangas, 4 meia-calça, 5 sapatos. Maria Flor: 1 lacinho e orelhas, 2 pelo, 3 patas, 4 coleira.
TAG = {"#f7a3be": ("#f7a3bd", 1), "#e86f94": ("#e86f95", 1), "#e86f96": ("#e86f95", 2), "#fffffe": ("#ffffff", 2), "#fff3e9": ("#fff3e8", 3),
       "#fff3e7": ("#fff3e8", 4), "#e86f97": ("#e86f95", 5), "#fffffd": ("#ffffff", 5),
       "#f7a3bc": ("#f7a3bd", 1), "#e86f93": ("#e86f95", 1), "#f7a3bb": ("#f7a3bd", 1), "#f3f1f4": ("#f3f1f5", 3), "#f7a3ba": ("#f7a3bd", 4), "#ffc23e": ("#ffc23d", 4)}
PART = {"isis": {"#f49fb4": 2, "#ffbcc4": 2, "#ffd3d2": 2, "#ffcfcf": 2, "#ffa9b4": 2, "#ffc4c4": 2}, "flor": {"#8d92a6": 2}}
PART["loba"] = PART["isis"]
LOBA_FORA = ("#f7a3bc", "#e86f93", "#f7a3bb", "#f3f1f4", "#f7a3ba", "#ffc23e")          # na folha montada, só a roupa da Isis troca de cor


def voador():
    """Quem voa bate as asas o tempo todo: parado usa os mesmos quadros de andar."""
    A = an.bolinha()
    A["idle"] = (14, True, A["walk"][2])
    A["walk"] = (16, True, A["walk"][2])
    return A


def real(k):
    return TAG[k][0] if k in TAG else k


KO = ["k...k", ".k.k.", "..k..", ".k.k.", "k...k"]
ARC = [".lllll.", "l.....l"]
I_ON = px32.BK["isis"]["on"]
FACES = {
    "isis": {
        "on": I_ON, "yell": px32.BK["isis"]["yell"],
        "blink": (["l.....l", ".lllll."], ["l...l", ".lll."], ["d...d", ".rrr."]),
        "happy": (ARC, [".lll.", "l...l"], ["d.....d", "dtttttd", ".ddddd."]),
        "mad": (["ll.....", ".lll...", "luhlll.", ".whkkpw", ".wpkkbw", "..wjjw."], ["...ll", ".lll.", "lhkpw", "pkkbw", ".jjw."], ["ddddd", "dwwwd", ".ddd."]),
        "ko": (KO, KO, [".ddd.", "dtttd"])},
    "zumbi": dict(px32.BK["zumbi"], happy=(["kkkkk", "k...k"], ["kkk", "k.k"], ["dddddd", "dtttd.", ".ddd.."])),
    "curado": {"on": (I_ON[0], I_ON[1], ["d...d", ".rrr."]), "happy": (ARC, [".lll.", "l...l"], ["ddddddd", "dwwwwwd", ".dtttd.", "..ddd.."])},
    "flor": dict(px32.BK["flor"], howl=(["k...k", ".kkk."], ["k..k", ".kk."], []), happy=([".kkk.", "k...k"], [".kk.", "k..k"], []), ko=(KO, KO, [])),
    # A mesma carinha, desenhada maior para a loba gigante: olhar decidido, brilho grande.
    "loba": {"on": (["kkkk.......", "kkkkkkk....", ".khhhkkkk..", ".hhhhkkkkk.", "khhhhkkkkkk", "kkhhkkkjkkk", "kkkkkkjjkkk", "kkkkkjjjkk.", ".kkkkjjkkk.", "..kkkkkkk..", "...kkkkk..."],
                    [".....kkk", "...kkkkk", "..hhkkk.", ".hhhkkkk", "khhhkkkk", "kkhkkjkk", "kkkkjjkk", "kkkkjkkk", ".kkkkkk.", "..kkkk.."], []),
             "ko": (["kk.......kk", "kkk.....kkk", ".kkk...kkk.", "..kkk.kkk..", "...kkkkk...", "....kkk....", "...kkkkk...", "..kkk.kkk..", ".kkk...kkk.", "kkk.....kkk"], ["kk...kk", "kkk.kkk", ".kkkkk.", "..kkk..", ".kkkkk.", "kkk.kkk", "kk...kk"], []),
             "howl": (["kk.......kk", "kkk.....kkk", ".kkkk.kkkk.", "..kkkkkkk..", "....kkk...."], ["kk....kk", "kkk..kkk", ".kkkkkk.", "..kkkk.."], [])},
    "bolinha": {"on": ([".kkkk.", "kwhppk", "kwpppk", ".kkkk."], [".kkk.", "khppk", "kpppk", ".kkk."], ["ddddd", "dwtwd", ".ddd."]),
                "mad": (["kk....", ".kkkk.", "kwmmkk", "kwmmk.", ".kkk.."], ["...kk", ".kkk.", "kmmk.", ".kk.."], ["dwdwdwd", "ddddddd", ".dtttd."]),
                "blink": (["k....k", ".kkkk."], ["k...k", ".kkk."], ["dddd", ".dd."]), "ko": (KO, KO, [".ddd.", "dtttd", ".ddd."])},
}


def faces(a, F, look=None):
    look = look or {}
    pal = dict(px32.P, **look.get("eyes", {}))
    for kind, mood, _, pts in F:
        book = FACES[kind]
        art = book.get(mood) or book.get("on") or book.get("sleepy")
        for i, rows in enumerate(art):
            p, nn = pts[i]
            if not rows or nn.y > (-.12 if i != 1 else .25):
                continue
            x, y = p.x / U / Q, -p.z / U / Q
            w = len(rows[0])
            x0, y0 = int(round(x - w / 2)), int(round(y - len(rows) / 2))
            if look.get("button") and i < 2 and mood in ("on", "yell", "mad"):     # olhos de botão
                rows = [".kkkkk.", "kyyyyyk", "kykykyk", "kyyyyyk", "kykykyk", "kyyyyyk", ".kkkkk."] if i == 0 else [".kkk.", "kyyyk", "kkykk", "kyyyk", "kkykk", "kyyyk", ".kkk."]
                x0, y0 = int(round(x - len(rows[0]) / 2)), int(round(y - 3.5))
            stamp(a, x0, y0, rows, pal)
            if i == 2 and look.get("fang") and mood in ("on", "blink", "mad"):     # presinha
                stamp(a, x0 + 1, y0 + 1 + (mood == "mad"), ["w"], pal)
            if i == 2 and look.get("button") and mood in ("on", "blink"):          # boca costurada
                stamp(a, x0 - 1, y0 - 1, ["k.k.k.k", ".rrrrr.", "k.k.k.k"], dict(pal, k="#3a1c1c", r="#7a2430"))
            if kind in ("isis", "curado") and mood != "ko":
                if i == 0:
                    stamp(a, x0 - 1, y0 + len(rows) + 1, ["c.c.", "qcqc", ".c.."], pal)
                    stamp(a, x0 + 8, y0 + 7, ["s.", "oo"], pal)
                if i < 2 and mood in ("on", "blink") and kind == "isis":
                    stamp(a, x0 + 1, y0 - 3, ["eeee"], pal if not look else dict(pal, e=look.get("brow", "#3a1420")))


HAIRS = {"#4a1c10", "#642a16", "#2f1713", "#3f2019"}
SKINS = {"#ffd3b4"}
# Tons de preto e branco das roupas: a rampa automática deixaria o preto cinza demais.
for k, r in {"#2a2038": ("#0e0a1a", "#1c1430", "#30264a", "#64548c"), "#2a2440": ("#0e0a1a", "#1c1734", "#2f284c", "#5f5690"), "#2e2444": ("#0e0a1a", "#1e1634", "#332850", "#6c5a9c"),
             "#332a4a": ("#120c20", "#221a38", "#3a3056", "#7264a0"), "#352c50": ("#120c22", "#241c3c", "#3c325c", "#7868a8"), "#2c2440": ("#0e0a1a", "#1c1532", "#30284a", "#6a5c9c"),
             "#3a2c52": ("#140c22", "#281c3c", "#40305c", "#7c64a4"), "#fbf6ff": ("#5a4c80", "#b4a4d4", "#f4eeff", "#ffffff"), "#fbf4ff": ("#5a4c80", "#c0a8dc", "#f6eeff", "#ffffff"),
             "#f4f8ff": ("#4a5a8c", "#a8b8e0", "#eef4ff", "#ffffff"), "#eef2fb": ("#4a5580", "#a4b2d8", "#e8eefa", "#ffffff"), "#f6f2ff": ("#54487c", "#b0a4d4", "#f0ecff", "#ffffff"),
             "#ffffff": ("#6a6490", "#b8b4d8", "#f8f6ff", "#ffffff"), "#fff4f8": ("#7a4a74", "#d4a4c4", "#fff0f6", "#ffffff"),
             "#ecd8f0": ("#7a4a80", "#c89cc8", "#efd6ee", "#fff2ff"), "#f0dcea": ("#7c4668", "#cc9cb4", "#f2dae4", "#fff4f8"), "#cfe4f8": ("#4a5c9c", "#94b0e0", "#cfe4fa", "#f4fbff"),
             "#d8283c": ("#4a0c24", "#981832", "#de2c40", "#ff7a5c"), "#f04050": ("#560e28", "#ac1c38", "#f23c4c", "#ff8c70"), "#e82c3c": ("#4e0c24", "#a01a30", "#ea2c3c", "#ff7e62"),
             "#ffe88a": ("#8a4a2c", "#e0a040", "#ffe47a", "#fffbd0"), "#f4ecd8": ("#6a5070", "#c4ac9c", "#f4ead2", "#ffffff"), "#efe4c4": ("#6a4c58", "#b89c7c", "#eee0bc", "#fffbe8"),
             "#cdb98c": ("#54384c", "#947454", "#ccb482", "#f0e0b4"), "#e8f6ff": ("#4a64a8", "#98c0ec", "#e4f4ff", "#ffffff")}.items():
    CH.setdefault(k, r)


def compor(n, t, d, ramp):
    """Como px32.compose, mas a linha de dentro só aparece em degrau de verdade: superfície que foge da
    câmera (o alto de um capuz) tem o mesmo desnível dos dois lados e não vira mancha preta."""
    if not gd.LOOK:
        return compose(n, t, d, .10, ramp, (14, 6, 26))
    line = np.zeros(n.shape, bool)
    for dy, dx in N4:
        nn, step = near(n, dy, dx), d - near(d, dy, dx)
        after = near(d, -dy, -dx) - d
        smooth = (nn == n) & (near(n, -dy, -dx) == n) & (step < after * 2.2 + .04) & (step < .5)
        line |= (nn > 0) & (n > 0) & (step > .10) & ~smooth
    return compose(n, np.where(line, 0, t), d, 1e9, ramp, (14, 6, 26))


ANCHORS = []


def anchor(d, x0, y0):
    """Onde fica a arma nas costas neste quadro: x e y a partir do pé, ângulo na tela e se está na frente do corpo."""
    if not getattr(d, "anchor", None):
        return None
    p, ang, b = d.anchor
    front = b.y < -.2                                       # de costas para nós, a arma aparece na frente e espelhada
    return [round(p.x / U / Q - x0, 1), round(-p.z / U / Q - y0, 1), round((-ang if b.x > .3 else ang) % 360), int(front)]


if os.environ.get("FIOS"):                                  # vários processos lado a lado: FIOS=1 em cada um
    _passes = passes

    def passes(*a, **k):
        r = bpy.context.scene.render
        r.threads_mode, r.threads = "FIXED", int(os.environ["FIOS"])
        return _passes(*a, **k)


def montar(doll, poses, cw, ox, oy, own_sq):
    """Põe os bonecos de uma fileira em cena e anota onde fica a arma nas costas de cada um."""
    build = gd.DOLLS[doll][0]
    pixfin.clear()
    F = []
    for i, p in enumerate(poses):
        k = 0 if own_sq else p.get("sq", 0)
        d = Doll(T((i * cw + ox) * Q * U, 0, -oy * Q * U) @ R("Z", -42) @ S(U, U, U) @ S(1 + k * .55, 1 + k * .55, 1 - k))
        d.base_faces = F
        d.anchor = None
        build(d, {a: b for a, b in p.items() if own_sq or a != "sq"})
        ANCHORS.append(anchor(d, i * cw + ox, oy))
    return F


def strip(doll, poses, cw, ch, ox, oy, own_sq):
    """Renderiza uma fileira de poses e devolve a imagem pronta."""
    F = montar(doll, poses, cw, ox, oy, own_sq)
    W = len(poses) * cw
    nu, l, de = reduce(*passes(W, ch, W * Q / 2 * U, -ch * Q / 2 * U, W * Q * U))
    n = len(poses)
    g = np.tile(noise(ch, cw, 3, 5), (1, n))
    st = stretch(ch, cw, 9, 1, 3); st = np.tile(np.roll(st, 1, 0) * .5 + st * .5, (1, n))
    sp = np.tile(noise(ch, cw, 5, 8), (1, n))
    yy, xx = np.mgrid[0:ch, 0:W]
    xx = xx % cw
    v = .2 + l * .74
    r = np.full((ch, W), .5)
    part = np.zeros((ch, W), np.uint8)
    hairs, skins = HAIRS | {c[0] for c in gd.LOOK.get("hair", ())}, SKINS | {gd.LOOK.get("skin", gd.SKIN)[0]}
    for i, k in enumerate(ids):
        m = nu == i + 1
        part[m] = 0 if doll == "loba" and k in LOBA_FORA else TAG[k][1] if k in TAG else PART.get(doll, {}).get(k, 0)
        k = real(k)
        if k in hairs:
            v[m] = (v * .86 + .02 + (st - .5) * .5)[m]; r[m] = .2
        elif k in ("#8d92a6", "#f3f1f5"):
            v[m] = (v + (g - .5) * .34 - .03 * ((xx + yy * 2) % 5 == 0))[m]; r[m] = .3
        elif k in skins:
            v[m] = (v + .08)[m]; r[m] = .35
        elif k == "#9fd08a":
            v[m] = (v + np.where(sp > .68, -.17, .02))[m]; r[m] = .5
        else:
            v[m] = (v + (g - .5) * .16)[m]; r[m] = .7
    t = tidy(shade6(v, nu, r), nu, 2)
    a = compor(nu, t, de, lambda k: CH.get(real(k)) or auto(real(k)))
    faces(a, F, gd.LOOK)
    return a, part


def chave(p):
    """Identidade de uma pose: voltas completas contam como a mesma."""
    q = dict(p, turn=p["turn"] % 360, phase=p["phase"] % (2 * pi))
    if p["item"] != "corda":
        q["tool_ang"] = p["tool_ang"] % 360
    return json.dumps({k: [round(x, 1) + 0.0 for x in v] if isinstance(v, (tuple, list)) else round(v, 2) + 0.0 if isinstance(v, float) else v for k, v in sorted(q.items())})


def quadros(name, only=None):
    """Quadros a desenhar e a ficha de cada animação."""
    doll, anims, cw, ch, ox, oy, cols, own = SHEETS[name]
    A = anims()
    if only:
        A = {k: A[k] for k in only}
    frames, meta, seen = [], {}, {}
    for k, (fps, loop, poses) in A.items():
        meta[k] = {"start": len(frames), "n": len(poses), "fps": fps, "loop": loop}
        if doll != "isis":
            frames += poses
            continue
        seq = []                                            # quadro igual a outro (giros, corda de pular) não é desenhado de novo
        for p in poses:
            key = chave(p)
            if key not in seen:
                seen[key] = len(frames)
                frames.append(p)
            seq.append(seen[key])
        if seq != list(range(seq[0], seq[0] + len(seq))):
            meta[k]["seq"] = seq
        meta[k]["start"] = seq[0]
    return frames, meta


def costas(name="isis"):
    """Refaz só os pontos da arma nas costas, sem desenhar nada."""
    doll, _, cw, _, ox, oy, cols, own = SHEETS[name]
    frames, _ = quadros(name)
    for r in range(0, len(frames), cols):
        montar(doll, frames[r:r + cols], cw, ox, oy, own)
    info = json.load(open(f"{OUT}/{name}.json"))
    info["costas"] = ANCHORS[-len(frames):]
    json.dump(info, open(f"{OUT}/{name}.json", "w"))


def build(name, only=None):
    doll, _, cw, ch, ox, oy, cols, own = SHEETS[name]
    frames, meta = quadros(name, only)
    rows = -(-len(frames) // cols)
    sheet = np.zeros((rows * ch, cols * cw, 4), np.uint8)
    parts = np.zeros((rows * ch, cols * cw), np.uint8)
    for r in range(rows):
        part = frames[r * cols:(r + 1) * cols]
        sheet[r * ch:(r + 1) * ch, :len(part) * cw], parts[r * ch:(r + 1) * ch, :len(part) * cw] = strip(doll, part, cw, ch, ox, oy, own)
        print(name, r + 1, "/", rows, flush=True)
    presas = ANCHORS[-len(frames):]
    info = {"cols": cols, "rows": rows, "w": cw, "h": ch, "ox": ox, "oy": oy, "anims": meta}
    if any(presas):
        info["costas"] = presas
    if name in NECK:
        info["neck"] = NECK[name]
    # Folha de peças: o vermelho guarda o número da peça de roupa de cada pixel (vezes 40).
    mask = np.zeros((*parts.shape, 4), np.uint8)
    mask[..., 0] = parts * 40
    mask[..., 3] = 255
    return Image.fromarray(sheet), info, (Image.fromarray(mask) if parts.any() else None)


def poupar(im):
    """Grava com paleta quando cabe em 256 cores: o arquivo fica bem menor e a imagem não muda."""
    a = np.asarray(im)
    v = a.view(np.uint32)[..., 0]
    cols, idx = np.unique(v, return_inverse=True)
    if len(cols) > 256:
        return im
    p = Image.fromarray(idx.reshape(v.shape).astype(np.uint8), "P")
    rgba = cols.view(np.uint8).reshape(-1, 4)
    p.putpalette(rgba[:, :3].tobytes())
    p.info["transparency"] = bytes(rgba[:, 3])
    return p


def grava(im, path):
    q = poupar(im)
    q.save(path, **({"transparency": q.info["transparency"]} if q.mode == "P" else {}))


def roupa(nome, so=None):
    """Folha da Isis (e da Isis montada na loba) com uma roupa da loja. Os quadros seguem isis.json e loba.json."""
    for base in ("isis", "loba"):
        path = f"{OUT}/roupas/{base}_{nome}.png"
        if (so and base != so) or os.path.exists(path):
            continue
        roupas.vestir(nome)
        im, _, _ = build(base)
        grava(im, path)
    roupas.vestir(None)


if __name__ == "__main__":
    if "--costas" in sys.argv:
        costas()
        sys.exit()
    only = next((a[5:].split(",") for a in sys.argv if a.startswith("--so=")), None)
    vestidas = [a[8:] for a in sys.argv if a.startswith("--roupa=")]
    if vestidas:                                            # --roupa=bailarina ou --roupa=todas; o que já existe é pulado
        os.makedirs(f"{OUT}/roupas", exist_ok=True)
        so = next((a[7:] for a in sys.argv if a.startswith("--base=")), None)
        for n in (list(roupas.ROUPAS) if vestidas == ["todas"] else vestidas):
            roupa(n, so)
        sys.exit()
    for n in [a for a in sys.argv[1:] if a in SHEETS] or list(SHEETS):
        im, info, mask = build(n, only)
        if "--previa" in sys.argv:
            im.save(f"/tmp/prev_{n}.png"); json.dump(info, open(f"/tmp/prev_{n}.json", "w"))
            continue
        grava(im, f"{OUT}/{n}.png")
        if mask:
            mask.save(f"{OUT}/{n}_pecas.png")
        json.dump(info, open(f"{OUT}/{n}.json", "w"))
