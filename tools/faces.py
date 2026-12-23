"""Rostos desenhados à mão, pixel por pixel, colados onde a cabeça de cada pose está."""
from pixfin import stamp

PAL = {"k": "#1a0f22", "w": "#fff8ee", "h": "#ffffff", "p": "#2a1420", "b": "#8a5a1e", "g": "#c98a2c", "s": "#e39a86", "r": "#a8283c", "d": "#6e1830", "t": "#ff8c9c",
       "c": "#ff9d94", "l": "#4a1c18", "y": "#ffe27a", "z": "#5d9a4e", "v": "#4a2a5c", "m": "#d63a5a", "n": "#3b6b42"}
KO = ["k.k", ".k.", "k.k"]
# tipo -> humor -> (olho de perto, olho de longe, boca). O canto de cada desenho é centrado no ponto marcado.
ISIS = {
    "on": (["lllll", "whppw", "wpppw", "wgbgw", ".www."], ["llll", "hppw", "pppw", "gbgw", ".ww."], ["r..r", ".rr."]),
    "blink": (["l...l", ".lll."], ["l..l", ".ll."], ["rrr"]),
    "happy": ([".lll.", "l...l"], [".ll.", "l..l"], ["rrrr", ".rr."]),
    "mad": (["ll...", "wlll.", "whpll", "wpppw", ".gbg."], ["..ll", ".llw", "lhpw", "pppw", ".gb."], ["dddd", "wwww", "drrd"]),
    "yell": (["lllll", "whppw", "wpppw", "wgbgw", ".www."], ["llll", "hppw", "pppw", "gbgw", ".ww."], ["dddd", "drrd", "dttd"]),
    "ko": (KO, KO, [".d.", "ddd"]),
}
ZUMBI = {
    "sleepy": (["zzzzz", "kkkkk", "wwpkw", ".www."], ["kkkk", "wwpk", ".ww."], ["ddddd", "wdddw"]),
    "mad": (["kk...", "wkkk.", "wwmmw", "wwmmw", ".www."], [".kkk", "kwmm", "wwmm", ".ww."], ["wdddw", "ddrdd", "ddrdd", ".ddd."]),
    "ko": (KO, KO, ["ddd", "dtd"]),
}
CURADO = {"on": ISIS["on"], "happy": (["..l..", ".l.l.", "l...l"], [".l.", "l.l"], ["ddddd", "dwwwd", ".rrr."])}
FLOR = {"on": (["kkk", "hkk", "kkk"], ["kk", "hk", "kk"], []), "bite": (["kk.", ".kk"], ["kk"], []), "howl": (["k.k", ".k."], ["kk"], [])}
BOLINHA = {
    "on": (["kkk", "whp", "wpp", ".ww"], ["kkk", "whp", "wpp"], ["ddd", "wrd"]),
    "mad": (["kk..", ".kkk", "wwmm", ".wmm"], ["..k", "kk.", "wmm"], ["wddw", "drrd", ".dd."]),
    "blink": (["k.k", ".k."], ["kk"], ["dd"]), "ko": (KO, KO, ["dd", "dd"]),
}
SORV = {
    "on": (["kkkkkkk", "zzzzzzz", "kkkkkkk", "wwwppww", ".wwppw.", "..www.."], ["kkkkk", "zzzzz", "kkkkk", "wwppw", ".wpp."], []),
    "mad": (["kkk....", "zkkkk..", "wwzkkkk", "wwwmmww", "wwwmmww", ".wwwww."], ["...kk", ".kkkz", "kkwww", "wwmmw", ".wmm."], []),
    "ko": (["kk..kk", ".kkkk.", "..kk..", ".kkkk.", "kk..kk"], ["k...k", ".k.k.", "..k..", ".k.k.", "k...k"], []),
}
KINDS = {"isis": ISIS, "zumbi": ZUMBI, "curado": CURADO, "flor": FLOR, "bolinha": BOLINHA, "sorvetao": SORV}


def draw(a, faces, to_px):
    """faces vem de Doll.base_faces; to_px leva um ponto 3D ao pixel da folha."""
    for kind, mood, _mouth, pts in faces:
        book = KINDS[kind]
        art = book.get(mood) or book.get("on") or book.get("sleepy")
        for i, rows in enumerate(art):
            p, n = pts[i]
            if not rows or n.y > (-.12 if i != 1 else .25):      # virado para o fundo: não aparece
                continue
            x, y = to_px(p)
            w = len(rows[0])
            x0, y0 = int(round(x - w / 2)), int(round(y - len(rows) / 2))
            if kind == "isis" and i == 0 and mood != "ko":
                stamp(a, x0 - 1, y0 + len(rows) + 1, ["cc"], PAL)
            stamp(a, x0, y0, rows, PAL)
