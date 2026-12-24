"""Folhas de sprites em estilo 32 bits (480x270): seis tons por material, trama, contorno e rosto à mão.
Uso: python3 sheets32.py [isis flor bocejo rodinha algodao bolinha] [--so=idle,walk] [--previa]"""
import json, os, sys
import px32, anims32 as an
from px32 import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
# nome: (boneco de gen_dolls, animações, largura, altura, origem x, origem y, colunas, amassa pelo boneco?)
SHEETS = {
    "isis": ("isis", an.isis, 144, 108, 54, 96, 12, False), "flor": ("flor", an.flor, 66, 60, 32, 50, 8, False), "loba": ("loba", an.loba, 216, 168, 98, 150, 6, True),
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


def faces(a, F):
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
            stamp(a, x0, y0, rows, px32.P)
            if kind in ("isis", "curado") and mood != "ko":
                if i == 0:
                    stamp(a, x0 - 1, y0 + len(rows) + 1, ["c.c.", "qcqc", ".c.."], px32.P)
                    stamp(a, x0 + 8, y0 + 7, ["s.", "oo"], px32.P)
                if i < 2 and mood in ("on", "blink") and kind == "isis":
                    stamp(a, x0 + 1, y0 - 3, ["eeee"], px32.P)


def strip(doll, poses, cw, ch, ox, oy, own_sq):
    """Renderiza uma fileira de poses e devolve a imagem pronta."""
    build = gd.DOLLS[doll][0]
    pixfin.clear()
    F = []
    for i, p in enumerate(poses):
        k = 0 if own_sq else p.get("sq", 0)
        d = Doll(T((i * cw + ox) * Q * U, 0, -oy * Q * U) @ R("Z", -42) @ S(U, U, U) @ S(1 + k * .55, 1 + k * .55, 1 - k))
        d.base_faces = F
        build(d, {a: b for a, b in p.items() if own_sq or a != "sq"})
    W = len(poses) * cw
    nu, l, de = reduce(*passes(W, ch, W * Q / 2 * U, -ch * Q / 2 * U, W * Q * U, tmp=f"/tmp/pass{os.getpid()}"))
    n = len(poses)
    g = np.tile(noise(ch, cw, 3, 5), (1, n))
    st = stretch(ch, cw, 9, 1, 3); st = np.tile(np.roll(st, 1, 0) * .5 + st * .5, (1, n))
    sp = np.tile(noise(ch, cw, 5, 8), (1, n))
    yy, xx = np.mgrid[0:ch, 0:W]
    xx = xx % cw
    v = .2 + l * .74
    r = np.full((ch, W), .5)
    part = np.zeros((ch, W), np.uint8)
    for i, k in enumerate(ids):
        m = nu == i + 1
        part[m] = 0 if doll == "loba" and k in LOBA_FORA else TAG[k][1] if k in TAG else PART.get(doll, {}).get(k, 0)
        k = real(k)
        if k in ("#4a1c10", "#642a16", "#2f1713", "#3f2019"):
            v[m] = (v * .86 + .02 + (st - .5) * .5)[m]; r[m] = .2
        elif k in ("#8d92a6", "#f3f1f5"):
            v[m] = (v + (g - .5) * .34 - .03 * ((xx + yy * 2) % 5 == 0))[m]; r[m] = .3
        elif k == "#ffd3b4":
            v[m] = (v + .08)[m]; r[m] = .35
        elif k == "#9fd08a":
            v[m] = (v + np.where(sp > .68, -.17, .02))[m]; r[m] = .5
        else:
            v[m] = (v + (g - .5) * .16)[m]; r[m] = .7
    t = tidy(shade6(v, nu, r), nu, 2)
    a = compose(nu, t, de, .10, lambda k: CH.get(real(k)) or auto(real(k)), (14, 6, 26))
    faces(a, F)
    return a, part


def build(name, only=None):
    doll, anims, cw, ch, ox, oy, cols, own = SHEETS[name]
    A = anims()
    if only:
        A = {k: A[k] for k in only}
    frames, meta = [], {}
    for k, (fps, loop, poses) in A.items():
        meta[k] = {"start": len(frames), "n": len(poses), "fps": fps, "loop": loop}
        frames += poses
    rows = -(-len(frames) // cols)
    sheet = np.zeros((rows * ch, cols * cw, 4), np.uint8)
    parts = np.zeros((rows * ch, cols * cw), np.uint8)
    for r in range(rows):
        part = frames[r * cols:(r + 1) * cols]
        sheet[r * ch:(r + 1) * ch, :len(part) * cw], parts[r * ch:(r + 1) * ch, :len(part) * cw] = strip(doll, part, cw, ch, ox, oy, own)
        print(name, r + 1, "/", rows, flush=True)
    info = {"cols": cols, "rows": rows, "w": cw, "h": ch, "ox": ox, "oy": oy, "anims": meta}
    if name in NECK:
        info["neck"] = NECK[name]
    # Folha de peças: o vermelho guarda o número da peça de roupa de cada pixel (vezes 40).
    mask = np.zeros((*parts.shape, 4), np.uint8)
    mask[..., 0] = parts * 40
    mask[..., 3] = 255
    return Image.fromarray(sheet), info, (Image.fromarray(mask) if parts.any() else None)


if __name__ == "__main__":
    only = next((a[5:].split(",") for a in sys.argv if a.startswith("--so=")), None)
    for n in [a for a in sys.argv[1:] if a in SHEETS] or list(SHEETS):
        im, info, mask = build(n, only)
        if "--previa" in sys.argv:
            im.save(f"/tmp/prev_{n}.png"); json.dump(info, open(f"/tmp/prev_{n}.json", "w"))
            continue
        im.save(f"{OUT}/{n}.png")
        if mask:
            mask.save(f"{OUT}/{n}_pecas.png")
        json.dump(info, open(f"{OUT}/{n}.json", "w"))
