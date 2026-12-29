"""Tiras de conferência dos golpes v077 e medidas de amplitude (atual x nova).
blender -b --factory-startup -P tools/golpes_v077_tira.py -- PASTA_DO_ATLAS PASTA_DAS_PROVAS [sufixo]
"""
import json, sys
from pathlib import Path
import bpy
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
import golpes_v077 as g

RAIZ = Path(__file__).resolve().parent.parent
FUNDO, PISO, BONECO = (126, 142, 170, 255), (84, 96, 122, 255), 62       # altura da Isis parada, em pixels


def ler(p):
    im = bpy.data.images.load(str(p), check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    return np.round(a.reshape(h, w, 4)[::-1] * 255).astype(np.uint8)


def celula(a, info, i, silhueta=False):
    """Recorta em 144x124 com a mesma âncora, sobre fundo liso e com a linha do chão."""
    y, x = i // info["cols"] * info["h"], i % info["cols"] * info["w"]
    c = a[y:y + 124, x:x + 144]
    out = np.empty((124, 144, 4), np.uint8)
    out[:] = FUNDO
    out[108:] = PISO
    m = c[..., 3] > 127
    out[m] = (0, 0, 0, 255) if silhueta else c[m]
    out[:, 0] = PISO
    return out


def main(atlas, provas, sufixo=""):
    atlas, provas = Path(atlas).resolve(), Path(provas).resolve()
    provas.mkdir(parents=True, exist_ok=True)
    novo, ni = ler(atlas / "classica.png"), json.loads((atlas / "golpes.json").read_text("utf8"))
    base, bi = ler(RAIZ / "assets/sprites/isis.png"), json.loads((RAIZ / "assets/sprites/isis.json").read_text("utf8"))
    chute, ci = ler(RAIZ / "assets/chutes/classica.png"), json.loads((RAIZ / "assets/chutes/chutes.json").read_text("utf8"))
    linhas, pretas = [], []
    for nome, m in ni["anims"].items():
        a, info = (base, bi) if nome in bi["anims"] else (chute, ci)
        v = info["anims"][nome]
        seq = v.get("seq", range(v["start"], v["start"] + v["n"]))
        ini = {"m3": 2}.get(nome, 1 if info is bi else 2)                 # primeiro quadro ativo
        q = m["quadros"]
        velho, vaz = [seq[0], seq[ini], seq[-2]], np.full((124, 144, 4), 255, np.uint8)
        for lista, preto in ((linhas, False), (pretas, True)):
            nova = [celula(novo, ni, q[k], preto) if k in q else vaz for k in g.POSES]
            lista.append(np.hstack([celula(a, info, i, preto) for i in velho] + [vaz[:, :12]] + nova))
    for tag, ls in (("comparacao", linhas), ("silhueta", pretas)):
        for parte, k in (("1a5", 0), ("6a10", 5)):
            g.png(provas / f"{tag}_{parte}_4x{sufixo}.png", np.vstack(ls[k:k + 5]).repeat(4, 0).repeat(4, 1))
        g.png(provas / f"{tag}_1x{sufixo}.png", np.vstack(ls))

    # Medidas pela cinemática: atual = poses-chave da fonte; deslocamento em alturas do corpo.
    an = g.sh.an.isis()
    chutes = fontes()
    quadros, ficha = g.poses()
    print("golpe | membro | atual: avanço, cabeça dx, dy | nova: avanço, cabeça dx, dy | deslize do apoio (px) | ponta além do rosto")
    for nome, f in ficha.items():
        ps = an[nome][2] if nome in an else chutes[nome]
        ini = {"m3": 2}.get(nome, 1 if nome in an else 2)
        nv = quadros[f["start"]:f["start"] + f["n"]]
        mb, txt = g.MEMBRO.get(nome, "rl"), []
        for p, c in ((ps[0], ps[ini]), (nv[0], nv[2])):
            p, c = g.fk(p), g.fk(c)
            d = lambda q: (c[q][0] - p[q][0], c[q][1] - p[q][1])
            txt.append("%.2f, %+.0f%%, %+.0f%%" % (np.hypot(*d(mb)) / BONECO, d("cabeca")[0] / BONECO * 100, d("cabeca")[1] / BONECO * 100))
        ap = g.GOLPES[nome][0].get("apoio")
        xy = np.array([g.fk(p)[ap] for p in nv]) if ap else None
        # na silhueta do contato: a ponta do golpe contra a frente do rosto, da testa ao queixo
        i = f["start"] + 2
        alfa = novo[i // ni["cols"] * g.H:, i % ni["cols"] * g.W:][:g.H, :g.W, 3] > 0
        y = round(g.OY + g.fk(nv[2])["cabeca"][1])
        frente = lambda a: int(np.flatnonzero(a.any(0)).max())
        alem = (frente(alfa) - frente(alfa[y - 12:y + 4])) / BONECO
        print("MEDIDA", nome, "|", mb, "|", txt[0], "|", txt[1], "|", "ar" if xy is None else round(float(np.ptp(xy, axis=0).max()), 2), "| %.2f" % alem, flush=True)


def fontes():
    """Poses dos chutes atuais, lidas do texto das ferramentas: importá-las dispararia o render."""
    t = RAIZ / "tools"
    amb = {k: getattr(g.sh.an, k) for k in ("ISIS", "GUARD", "tw")}
    s = (t / "flor/chutes.py").read_text("utf8")
    exec(s[s.index("actions = {"):s.index("poses=sum")], amb)
    out = {k: amb["tw"](amb["ISIS"], v) for k, v in amb["actions"].items()}
    s = (t / "luta_v061.py").read_text("utf8")
    amb["sh"] = g.sh
    exec(s[s.index("def p("):s.index("for look in")], amb)
    return dict(out, joelho61=amb["poses"][:6], queda61=amb["poses"][6:])


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1:])
