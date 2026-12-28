"""Animações da versão 32 bits. Cada golpe tem preparo, impacto, sobra e volta; os quadros do meio
saem da mistura entre poses-chave, com aceleração e freada."""
from math import sin, cos, pi

ISIS = dict(hip=(0, 0), lean=0, head=0, la=(35, 100), ra=(-6, 92), ll=(8, 2), rl=(-8, -12), arm=1.0, face="on", tool="back", tool_ang=0, reach=20, rot=0,
            off=(0, 0), hair=0.0, sway=0.0, br=0.0, turn=0.0, phase=0.0, hurt=False, sq=0.0, item="", legk=1.0,
            arml=1.0, opn=0.0, rlen=1.0, curl=0.0, wav=3.0, rock=0.0)
ZUMBI = dict(hip=(0, 0), lean=6, head=0, la=(70, 84), ra=(60, 78), ll=(8, 2), rl=(-8, -12), face="sleepy", rot=0, off=(0, 0), mouth=.4, br=0.0, turn=0.0, swing=0.0, prop=170.0,
             sq=0.0, cured=False)
FLOR = dict(z=0.0, fl=0, bl=0, tail=30, head=0, face="on", rot=0, off=(0, 0), ears=0, sit=0, sq=0.0)
BOLA = dict(sq=0.0, z=0.0, leg=0, face="on", rot=0, off=(0, 0), mouth=.5, lean=0)

EASE = {
    "lin": lambda t: t,
    "in": lambda t: t * t,                                  # sai devagar: preparo
    "out": lambda t: 1 - (1 - t) ** 2,                      # chega devagar: assentar
    "io": lambda t: t * t * (3 - 2 * t),
    "snap": lambda t: 1 - (1 - t) ** 4,                     # quase tudo no primeiro quadro: golpe
    "over": lambda t: 1 + 1.9 * (t - 1) ** 3 + .9 * (t - 1) ** 2,   # passa do ponto e volta
}


def J(*parts, **more):
    """Junta poses; a da direita vence."""
    out = {}
    for p in parts:
        out.update(p)
    out.update(more)
    return out


def mix(a, b, t):
    if isinstance(a, (tuple, list)):
        return tuple(mix(x, y, t) for x, y in zip(a, b))
    if isinstance(a, bool) or isinstance(a, str):
        return a if t < .5 else b
    return a + (b - a) * t


def tw(base, keys):
    """keys: [(pose, quadros até a próxima, ease)]. A última pose entra uma vez."""
    full = [dict(base, **k[0]) for k in keys]
    out = []
    for i, k in enumerate(keys[:-1]):
        n, e = k[1], EASE[k[2] if len(k) > 2 else "io"]
        for j in range(n):
            t = e(j / n)
            out.append({q: mix(full[i][q], full[i + 1][q], t) for q in full[i]})
    out.append(full[-1])
    return out


def legs(t, amp, lift):
    def leg(s, k): return (amp * s, amp * s - max(0, k) * lift)
    return leg(sin(t), cos(t)), leg(-sin(t), -cos(t))


# ------------------------------------------------------------------ ISIS
GUARD = dict(la=(35, 100), ra=(-6, 92))


def isis():
    A = {}
    f = []
    for i in range(16):
        t = i / 16 * 2 * pi
        f.append(dict(ISIS, br=.7 + .7 * sin(t), hip=(0, -.5 * sin(t)), la=(35 + 3 * sin(t), 100 - 4 * sin(t)), ra=(-6 - 2 * sin(t), 92 + 3 * sin(t)), head=1.5 * sin(t - .8),
                      hair=.06 + .05 * sin(t - 1.2), phase=.4 * sin(t), sway=.6 * sin(t - .5), face="blink" if i == 13 else "on"))
    A["idle"] = (9, True, f)
    f = []
    for i in range(12):
        t = i / 12 * 2 * pi
        r, l = legs(t, 44, 56)
        f.append(dict(ISIS, lean=9, hip=(0, 1.4 - 3.6 * sin(t) ** 2), rl=r, ll=l, ra=(-44 * sin(t), -44 * sin(t) + 58), la=(44 * sin(t), 44 * sin(t) + 58), turn=6 * sin(t),
                      head=-2 * cos(2 * t), hair=.5 + .2 * cos(2 * t - .9), sway=-3 + 1.5 * sin(2 * t), phase=t))
    A["walk"] = (26, True, f)
    f = []
    for i in range(8):
        t = i / 8 * 2 * pi
        r, l = legs(t, 54, 84)
        f.append(dict(ISIS, lean=23, hip=(2, -1 + 3.4 * abs(sin(t))), rl=r, ll=l, ra=(-62 * sin(t) + 10, -62 * sin(t) + 105), la=(62 * sin(t) + 10, 62 * sin(t) + 105), turn=10 * sin(t),
                      head=-6, hair=1.0 + .15 * cos(2 * t - .9), sway=-6 + 1.5 * sin(2 * t), phase=t * 1.5))
    A["run"] = (21, True, f)
    A["stop"] = (20, False, tw(ISIS, [
        (dict(lean=-16, hip=(-4, -3), ll=(46, 12), rl=(18, -30), la=(60, 80), ra=(44, 70), hair=1.2, sway=5), 2, "out"),
        (dict(lean=-8, hip=(-2, -2), ll=(30, 6), rl=(4, -20), la=(50, 90), ra=(24, 84), hair=.5, sway=2), 2, "out"),
        (dict(GUARD, hair=-.1), 1)]))
    A["turn"] = (22, False, [dict(ISIS, turn=52, lean=-4, hip=(-1, -1), la=(20, 60), ra=(10, 50), hair=.5, sway=4, ll=(10, 0), rl=(-6, -14)),
                             dict(ISIS, turn=92, hip=(0, -1.5), la=(24, 50), ra=(14, 40), hair=.2, ll=(6, 0), rl=(-2, -8)),
                             dict(ISIS, turn=48, lean=4, hip=(1, -1), la=(30, 80), ra=(0, 70), hair=-.4, sway=-4)])
    A["squat"] = (30, False, [dict(ISIS, sq=.07, hip=(0, -3), ll=(34, -30), rl=(14, -44), la=(-20, 20), ra=(-40, 0), lean=12),
                              dict(ISIS, sq=.14, hip=(0, -6), ll=(46, -44), rl=(22, -60), la=(-40, 0), ra=(-60, -20), lean=16)])
    A["jump"] = (10, False, [
        dict(ISIS, sq=-.1, lean=4, la=(150, 172), ra=(130, 165), ll=(6, -8), rl=(-18, -34), hair=-.5, sway=-3, face="yell"),
        dict(ISIS, sq=-.05, lean=6, la=(132, 160), ra=(100, 140), ll=(26, -22), rl=(-10, -40), hair=-.2, sway=-2, face="yell"),
        dict(ISIS, lean=6, la=(110, 140), ra=(-50, -10), ll=(56, -44), rl=(6, -48), hair=.3, sway=1),
        dict(ISIS, lean=2, la=(120, 150), ra=(-80, -40), ll=(36, -26), rl=(-8, -40), hair=.9, sway=4, phase=1),
        dict(ISIS, sq=-.06, lean=-2, la=(140, 165), ra=(-100, -70), ll=(20, -8), rl=(-12, -26), hair=1.3, sway=6, phase=2)])
    A["land"] = (22, False, tw(ISIS, [
        (dict(sq=.17, hip=(0, -7), lean=18, ll=(50, -46), rl=(24, -62), la=(60, 30), ra=(30, 10), hair=.9, sway=5), 1, "out"),
        (dict(sq=.08, hip=(0, -3), lean=10, ll=(30, -24), rl=(8, -34), la=(46, 70), ra=(10, 50), hair=.2), 2, "out"),
        (dict(GUARD), 1)]))
    # --- golpes médios: soco, chute, giro e tacada ---------------------
    A["m1"] = (24, False, tw(ISIS, [
        (dict(lean=-3, la=(40, 110), ra=(-62, 70), hip=(-2, 0), face="mad", turn=-8), 1, "snap"),
        (dict(lean=19, hip=(7, -1), la=(-30, 60), ra=(86, 90), arm=1.5, ll=(30, 6), rl=(-28, -38), face="mad", hair=.7, turn=18, sway=-3), 1, "lin"),
        (dict(lean=16, hip=(6, -1), la=(-30, 60), ra=(84, 92), arm=1.36, ll=(30, 6), rl=(-28, -38), face="mad", hair=.3, turn=13, sway=-1), 1, "lin"),
        (dict(lean=9, hip=(3, 0), la=(10, 80), ra=(40, 110), ll=(15, 0), rl=(-12, -16), face="mad", hair=.1), 2, "out"),
        (dict(GUARD), 1)]))
    A["m2"] = (24, False, tw(ISIS, [
        (dict(lean=-5, hip=(1, 1), la=(-30, 40), ra=(50, 110), ll=(-4, -8), rl=(58, -34), face="mad"), 1, "snap"),
        (dict(lean=-21, hip=(9, 2), la=(-60, -20), ra=(30, 100), ll=(-14, -12), rl=(98, 95), legk=1.55, face="mad", hair=.6, sway=5, turn=11), 1, "lin"),
        (dict(lean=-18, hip=(8, 2), la=(-60, -20), ra=(30, 100), ll=(-14, -12), rl=(94, 90), legk=1.55, face="mad", hair=.3, sway=2, turn=8), 1, "lin"),
        (dict(lean=-6, hip=(3, 0), la=(-20, 40), ra=(20, 90), ll=(-4, -8), rl=(50, 0), face="mad"), 2, "out"),
        (dict(GUARD), 1)]))
    A["m3"] = (24, False, tw(ISIS, [
        (dict(lean=4, hip=(0, -2), turn=-40, la=(60, 60), ra=(-40, 30), ll=(20, -20), rl=(-10, -30), face="mad", hair=-.3), 1, "in"),
        (dict(lean=-6, hip=(2, 1), turn=70, la=(80, 40), ra=(-70, -10), ll=(0, -4), rl=(60, 20), face="yell", hair=.8, sway=6), 1, "lin"),
        (dict(lean=-16, hip=(6, 2), turn=200, la=(90, 60), ra=(-80, -30), ll=(-6, -8), rl=(100, 98), legk=1.55, face="yell", hair=1.2, sway=8), 1, "lin"),
        (dict(lean=-16, hip=(7, 2), turn=345, la=(70, 60), ra=(-60, -20), ll=(-8, -10), rl=(96, 92), legk=1.55, face="yell", hair=1.0, sway=6), 1, "lin"),
        (dict(lean=-10, hip=(5, 1), turn=372, la=(30, 70), ra=(-20, 40), ll=(-6, -8), rl=(70, 30), face="mad", hair=.4, sway=2), 2, "out"),
        (dict(GUARD, turn=360), 1)]))
    two = dict(tool="two", face="mad")
    A["m4"] = (24, False, tw(ISIS, [
        (dict(two, tool_ang=282, reach=14, lean=-10, hip=(-5, -2), ll=(24, -12), rl=(-18, -30), turn=-24, hair=-.3), 2, "in"),
        (dict(two, tool_ang=300, reach=16, lean=-14, hip=(-6, -3), ll=(26, -14), rl=(-20, -32), turn=-30, hair=-.4), 1, "snap"),
        (dict(two, tool_ang=410, reach=24, lean=22, hip=(10, -3), ll=(44, 0), rl=(-38, -50), turn=22, hair=1.1, sway=-6, face="yell"), 1, "lin"),
        (dict(two, tool_ang=475, reach=22, lean=14, hip=(9, -1), ll=(40, 0), rl=(-34, -44), turn=34, hair=.6, sway=3, face="yell"), 2, "out"),
        (dict(two, tool_ang=500, reach=18, lean=6, hip=(5, 0), ll=(24, 0), rl=(-20, -24), turn=20, hair=.1), 2, "io"),
        (dict(GUARD, tool_ang=500), 1)]))
    # --- golpes fortes: marretada, sobe-marreta e pião ------------------
    A["s1"] = (24, False, tw(ISIS, [
        (dict(two, tool_ang=222, lean=-14, hip=(-4, -1), ll=(22, -10), rl=(-20, -34), reach=15, hair=-.1), 2, "out"),
        (dict(two, tool_ang=190, lean=-12, hip=(0, 8), ll=(34, -26), rl=(-10, -56), reach=19, face="yell", hair=-.3, sway=-4, sq=-.06), 2, "in"),
        (dict(two, tool_ang=80, lean=24, hip=(10, -2), ll=(42, 2), rl=(-36, -48), reach=22, face="yell", hair=1.2, sway=-6), 1, "lin"),
        (dict(two, tool_ang=48, lean=31, hip=(12, -6), ll=(52, -4), rl=(-44, -58), reach=20, face="yell", hair=.6, sway=2, sq=.06), 2, "out"),
        (dict(two, tool_ang=54, lean=25, hip=(10, -4), ll=(46, -2), rl=(-38, -50), reach=19, hair=.1), 2, "io"),
        (dict(two, tool_ang=120, lean=6, hip=(3, 0), ll=(16, 0), rl=(-12, -14), reach=15), 1)]))
    A["s2"] = (24, False, tw(ISIS, [
        (dict(two, tool_ang=318, reach=16, lean=22, hip=(2, -7), ll=(48, -40), rl=(10, -56), hair=.2, sq=.1), 2, "in"),
        (dict(two, tool_ang=400, reach=22, lean=10, hip=(6, -2), ll=(34, -10), rl=(-20, -40), hair=.9, face="yell"), 1, "lin"),
        (dict(two, tool_ang=500, reach=23, lean=-8, hip=(7, 9), ll=(14, -6), rl=(-22, -40), hair=-.5, sway=-5, face="yell", sq=-.1), 1, "lin"),
        (dict(two, tool_ang=545, reach=20, lean=-14, hip=(6, 11), ll=(24, -20), rl=(-10, -44), hair=-.2, face="yell", sq=-.05), 2, "out"),
        (dict(two, tool_ang=560, reach=16, lean=-4, hip=(3, -3), ll=(30, -24), rl=(4, -34), hair=.8, sq=.08), 2, "io"),
        (dict(GUARD, tool_ang=560), 1)]))
    A["s3"] = (22, False, [dict(ISIS, tool="two", tool_ang=92, reach=21, lean=5, hip=(0, 2 + (i % 2)), ll=(28, -4), rl=(-28, -38), face="yell", turn=-30 + i * 60, hair=1.0, sway=6, phase=i) for i in range(7)]
               + tw(ISIS, [(dict(two, tool_ang=100, reach=18, lean=4, turn=30, hair=.5), 2, "out"), (dict(GUARD), 1)])[1:])
    A["dash"] = (20, False, tw(ISIS, [
        (dict(lean=-30, hip=(2, -6), ll=(70, 40), rl=(60, -40), la=(-60, -30), ra=(-40, -10), face="mad", hair=1.0), 1, "snap"),
        (dict(lean=-48, hip=(6, -12), rl=(88, 86), legk=1.5, ll=(70, -50), la=(-80, -50), ra=(-50, -20), face="yell", hair=1.3, sway=-4), 2, "lin"),
        (dict(lean=-46, hip=(6, -12), rl=(86, 84), legk=1.5, ll=(66, -46), la=(-76, -46), ra=(-46, -16), face="yell", hair=1.0, sway=-2), 2, "lin"),
        (dict(lean=-20, hip=(2, -8), ll=(70, 20), rl=(40, -60), la=(-20, 20), ra=(-10, 30), face="mad", hair=.3), 2, "out"),
        (dict(GUARD), 1)]))
    A["airkick"] = (20, False, tw(ISIS, [
        (dict(lean=-8, la=(-40, 20), ra=(40, 110), ll=(64, -44), rl=(40, -40), face="mad", hair=.6), 1, "snap"),
        (dict(lean=-25, la=(-70, -30), ra=(20, 100), ll=(44, -64), rl=(76, 74), legk=1.55, face="yell", hair=1.2, sway=-5, turn=11), 2, "lin"),
        (dict(lean=-24, la=(-70, -30), ra=(20, 100), ll=(44, -64), rl=(72, 70), legk=1.55, face="yell", hair=1.0, sway=-4, turn=10), 1)]))
    A["pound"] = (18, False, tw(ISIS, [
        (dict(two, tool_ang=186, reach=20, lean=-10, ll=(50, -50), rl=(20, -60), hair=-.4, face="yell", sq=-.05), 2, "in"),
        (dict(two, tool_ang=24, reach=23, lean=10, ll=(-30, -70), rl=(-50, -90), hair=-1.0, sway=-6, face="yell", sq=-.1), 1, "lin"),
        (dict(two, tool_ang=18, reach=24, lean=12, ll=(-34, -76), rl=(-54, -96), hair=-1.2, sway=-7, face="yell", sq=-.1), 1)]))
    A["pound_land"] = (20, False, tw(ISIS, [
        (dict(two, tool_ang=58, reach=20, lean=30, hip=(8, -8), ll=(56, -40), rl=(-30, -70), hair=1.2, face="yell", sq=.16), 2, "out"),
        (dict(two, tool_ang=62, reach=19, lean=24, hip=(7, -5), ll=(46, -24), rl=(-30, -56), hair=.3, sq=.06), 2, "io"),
        (dict(GUARD, tool_ang=110), 1)]))
    # --- especial: junta a energia das frutas, gira e termina no alto ---
    sp = tw(ISIS, [
        (dict(two, tool_ang=120, reach=12, lean=14, hip=(0, -6), ll=(40, -36), rl=(16, -52), hair=.2, sq=.1), 3, "out"),
        (dict(two, tool_ang=150, reach=10, lean=18, hip=(0, -8), ll=(46, -42), rl=(20, -58), hair=-.6, sway=-3, face="yell", sq=.14), 3, "io"),
        (dict(two, tool_ang=140, reach=12, lean=10, hip=(0, -4), ll=(40, -34), rl=(14, -48), hair=-.9, face="yell", sq=.05), 1)])
    sp += [dict(ISIS, tool="two", tool_ang=92, reach=22, lean=5, hip=(0, 2 + (i % 2)), ll=(28, -4), rl=(-28, -38), face="yell", turn=i * 45, hair=1.1, sway=6, phase=i) for i in range(16)]
    sp += tw(ISIS, [
        (dict(two, tool_ang=120, reach=20, lean=0, hip=(0, 0), face="yell", hair=.6), 2, "in"),
        (dict(two, tool_ang=186, reach=22, lean=-8, hip=(0, 10), ll=(30, -30), rl=(-6, -50), face="happy", hair=-.5, sq=-.1), 3, "out"),
        (dict(two, tool_ang=176, reach=20, lean=-4, hip=(0, 2), face="happy", hair=.4), 2, "io"),
        (dict(GUARD), 1)])
    A["special"] = (20, False, sp)
    # --- brinquedos ----------------------------------------------------
    A["toss"] = (22, False, tw(ISIS, [
        (dict(lean=-12, hip=(-4, -1), turn=-18, ra=(-96, -40), la=(70, 90), ll=(18, -4), rl=(-16, -26), hair=-.2), 2, "in"),
        (dict(lean=18, hip=(7, -1), turn=16, ra=(104, 98), arm=1.3, la=(-30, 30), ll=(34, 4), rl=(-30, -42), hair=.9, sway=-4, face="happy"), 1, "lin"),
        (dict(lean=14, hip=(6, -1), turn=12, ra=(92, 96), arm=1.2, la=(-24, 36), ll=(30, 4), rl=(-26, -38), hair=.3, face="happy"), 3, "out"),
        (dict(GUARD), 1)]))
    A["raise"] = (16, False, tw(ISIS, [
        (dict(hip=(0, -4), la=(40, 60), ra=(30, 50), ll=(30, -26), rl=(8, -40), sq=.08), 1, "in"),
        (dict(hip=(0, 7), la=(150, 172), ra=(140, 170), ll=(24, -24), rl=(-8, -44), face="happy", hair=-.4, sq=-.08, tool="none"), 2, "out"),
        (dict(hip=(0, 2), la=(146, 168), ra=(136, 166), face="happy", hair=.5, tool="none"), 3, "io"),
        (dict(GUARD), 1)]))
    sy = dict(tool="two", item="seringa", tool_ang=90)
    A["inject"] = (22, False, tw(ISIS, [
        (dict(sy, reach=4, lean=-14, hip=(-7, -2), ll=(26, -8), rl=(-22, -30), turn=-16, hair=-.3, face="mad"), 3, "in"),
        (dict(sy, reach=27, lean=27, hip=(14, -4), ll=(54, -4), rl=(-46, -60), turn=10, hair=1.2, sway=-6, face="yell"), 1, "lin"),
        (dict(sy, reach=24, lean=24, hip=(13, -3), ll=(50, -4), rl=(-42, -56), turn=8, hair=.4, face="happy"), 4, "io"),
        (dict(sy, reach=14, lean=6, hip=(3, 0), ll=(18, 0), rl=(-14, -16), face="happy"), 2, "out"),
        (dict(GUARD, tool_ang=90), 1)]))
    # --- golpes extras, sorteados no começo de cada combo ---------------
    A["m5"] = (24, False, tw(ISIS, [                         # gancho de baixo para cima
        (dict(lean=14, hip=(2, -5), la=(-50, 10), ra=(60, 100), ll=(34, -22), rl=(6, -40), face="mad", turn=-14, sq=.08), 1, "snap"),
        (dict(lean=-6, hip=(6, 5), la=(150, 150), arm=1.45, ra=(-40, 20), ll=(20, -4), rl=(-22, -34), face="yell", hair=-.5, turn=20, sq=-.07), 1, "lin"),
        (dict(lean=-9, hip=(6, 6), la=(162, 158), arm=1.35, ra=(-44, 16), ll=(18, -4), rl=(-22, -32), face="yell", hair=-.2, turn=16, sq=-.05), 1, "lin"),
        (dict(lean=0, hip=(3, 1), la=(80, 120), ra=(-10, 60), ll=(12, 0), rl=(-10, -16), face="mad", hair=.4), 2, "out"),
        (dict(GUARD), 1)]))
    A["m6"] = (24, False, tw(ISIS, [                         # empurrão com as duas mãos
        (dict(lean=-8, hip=(-4, -1), la=(-20, 40), ra=(-30, 30), ll=(20, -6), rl=(-16, -26), face="mad", hair=-.2), 1, "snap"),
        (dict(lean=22, hip=(9, -2), la=(92, 94), ra=(84, 90), arm=1.45, ll=(40, 4), rl=(-34, -46), face="yell", hair=.9, sway=-4), 1, "lin"),
        (dict(lean=19, hip=(8, -2), la=(90, 94), ra=(82, 90), arm=1.35, ll=(38, 4), rl=(-32, -44), face="yell", hair=.4, sway=-2), 1, "lin"),
        (dict(lean=8, hip=(3, 0), la=(40, 90), ra=(20, 80), ll=(16, 0), rl=(-12, -16), face="mad", hair=.1), 2, "out"),
        (dict(GUARD), 1)]))
    A["m7"] = (24, False, tw(ISIS, [                         # rasteira baixa
        (dict(lean=16, hip=(0, -8), la=(40, 60), ra=(-30, 20), ll=(50, -46), rl=(20, -50), face="mad", sq=.12, turn=-20), 1, "snap"),
        (dict(lean=-24, hip=(4, -12), la=(-70, -40), ra=(-40, -10), ll=(60, -60), rl=(92, 88), legk=1.6, face="mad", hair=.8, sway=5, turn=30, sq=.1), 1, "lin"),
        (dict(lean=-22, hip=(4, -12), la=(-66, -36), ra=(-36, -8), ll=(58, -58), rl=(90, 80), legk=1.6, face="mad", hair=.5, sway=3, turn=60, sq=.1), 1, "lin"),
        (dict(lean=-6, hip=(2, -5), la=(-10, 40), ra=(10, 60), ll=(30, -24), rl=(40, -10), face="mad", hair=.2, sq=.05), 2, "out"),
        (dict(GUARD), 1)]))
    # --- lápis como bastão de kung fu: estocada, varrida, golpe de cima e giro ----
    lp = dict(tool="two", item="lapis", face="mad")
    A["p1"] = (24, False, tw(ISIS, [
        (dict(lp, tool_ang=92, reach=4, lean=-12, hip=(-7, -4), ll=(30, -10), rl=(-26, -34), turn=-20, hair=-.3), 1, "snap"),
        (dict(lp, tool_ang=90, reach=28, lean=18, hip=(11, -6), ll=(50, -6), rl=(-44, -56), turn=8, hair=1.1, sway=-5, face="yell"), 1, "lin"),
        (dict(lp, tool_ang=89, reach=27, lean=17, hip=(10, -6), ll=(48, -6), rl=(-42, -54), turn=6, hair=.6, face="yell"), 1, "lin"),
        (dict(lp, tool_ang=94, reach=15, lean=4, hip=(3, -3), ll=(24, -2), rl=(-20, -22), hair=.1), 2, "out"),
        (dict(GUARD, tool_ang=94), 1)]))
    A["p2"] = (24, False, tw(ISIS, [
        (dict(lp, tool_ang=40, reach=16, lean=10, hip=(-2, -9), ll=(40, -30), rl=(-10, -60), turn=-46, hair=-.4, sq=.1), 1, "snap"),
        (dict(lp, tool_ang=52, reach=24, lean=16, hip=(5, -11), ll=(52, -30), rl=(-30, -70), turn=0, hair=.9, sway=-5, face="yell", sq=.12), 1, "lin"),
        (dict(lp, tool_ang=56, reach=24, lean=16, hip=(7, -11), ll=(54, -30), rl=(-32, -72), turn=44, hair=.9, sway=4, face="yell", sq=.12), 1, "lin"),
        (dict(lp, tool_ang=70, reach=18, lean=8, hip=(4, -5), ll=(30, -14), rl=(-20, -40), turn=20, hair=.2), 2, "out"),
        (dict(GUARD, tool_ang=70), 1)]))
    A["p3"] = (24, False, tw(ISIS, [
        (dict(lp, tool_ang=205, reach=16, lean=-14, hip=(-3, 3), ll=(16, -4), rl=(-20, -30), turn=-10, hair=-.5, sq=-.06), 2, "in"),
        (dict(lp, tool_ang=150, reach=24, lean=6, hip=(5, 1), ll=(30, -2), rl=(-28, -40), hair=.9, face="yell"), 1, "lin"),
        (dict(lp, tool_ang=58, reach=24, lean=24, hip=(10, -6), ll=(46, -8), rl=(-38, -56), turn=8, hair=1.2, sway=-5, face="yell", sq=.08), 1, "lin"),
        (dict(lp, tool_ang=50, reach=22, lean=22, hip=(9, -6), ll=(44, -8), rl=(-36, -54), turn=8, hair=.5, face="yell", sq=.1), 2, "lin"),
        (dict(lp, tool_ang=70, reach=16, lean=8, hip=(4, -2), ll=(22, -2), rl=(-18, -22), hair=.1), 2, "out"),
        (dict(GUARD, tool_ang=70), 1)]))
    # Ângulo do lápis, avanço da pega e altura em relação ao peito.
    # A pose 2 permanece durante toda a carga. A última volta à guarda.
    for pose, grip in zip(A["p3"][2], [
        (112, 22, -6), (133, 25, -2), (149, 27, 3),
        (113, 30, 0), (77, 31, -7), (59, 28, -8),
        (70, 24, -6), (87, 20, -5)
    ]):
        pose["pencil_pose"] = grip
    A["p4"] = (22, False, [dict(ISIS, tool="two", item="lapis", tool_ang=88, reach=25, lean=6, hip=(0, 1 + (i % 2)), ll=(30, -6), rl=(-30, -40), face="yell", turn=-30 + i * 60, hair=1.1, sway=6, phase=i) for i in range(8)]
               + tw(ISIS, [(dict(lp, tool_ang=96, reach=18, lean=4, turn=30, hair=.5), 2, "out"), (dict(GUARD), 1)])[1:])
    # --- pistola de água: esguicho e jatão ------------------------------
    ag = dict(tool="two", item="agua", tool_ang=90, face="happy")
    A["w1"] = (22, False, tw(ISIS, [
        (dict(ag, reach=17, lean=6, hip=(2, -1), ll=(22, 0), rl=(-18, -22), turn=6), 1, "snap"),
        (dict(ag, reach=13, lean=-4, hip=(-1, 0), ll=(18, 0), rl=(-14, -18), turn=2, tool_ang=98, hair=.5), 1, "out"),
        (dict(ag, reach=17, lean=5, hip=(2, -1), ll=(22, 0), rl=(-18, -22), turn=6, hair=.1), 2, "out"),
        (dict(GUARD, tool_ang=90), 1)]))
    A["w2"] = (22, False, tw(ISIS, [
        (dict(ag, reach=9, lean=-10, hip=(-4, -3), ll=(28, -16), rl=(-16, -34), turn=-10, face="mad", sq=.08, tool_ang=84), 3, "in"),
        (dict(ag, reach=20, lean=14, hip=(4, -2), ll=(36, 0), rl=(-30, -40), turn=8, face="yell", hair=.8), 1, "lin"),
        (dict(ag, reach=12, lean=-12, hip=(-4, 0), ll=(24, 4), rl=(-10, -20), turn=0, face="yell", tool_ang=104, hair=1.2, sway=5), 2, "out"),
        (dict(ag, reach=14, lean=-8, hip=(-3, 0), ll=(22, 2), rl=(-10, -18), face="yell", tool_ang=100, hair=.6), 3, "io"),
        (dict(ag, reach=16, lean=2, hip=(0, 0), tool_ang=92, hair=.1), 1, "out"),
        (dict(GUARD, tool_ang=90), 1)]))
    # --- dor, queda e festa --------------------------------------------
    A["hurt"] = (18, False, tw(ISIS, [
        (dict(lean=-26, head=-12, la=(74, 30), ra=(44, 0), ll=(18, 0), rl=(-12, -22), face="ko", hip=(-6, 0), hair=-.6, sway=4), 2, "out"),
        (dict(lean=-13, head=-4, la=(45, 45), ra=(15, 25), ll=(14, 0), rl=(-10, -16), face="ko", hip=(-3, 0), hair=-.1), 2, "io"),
        (dict(GUARD), 1)]))
    A["fly"] = (8, False, [
        dict(ISIS, rot=-45, la=(110, 140), ra=(90, 70), ll=(44, 0), rl=(20, -34), face="ko", hair=-.3, off=(0, 8)),
        dict(ISIS, rot=-72, la=(130, 150), ra=(110, 90), ll=(34, 10), rl=(10, -24), face="ko", hair=.3, off=(0, 2))])
    A["down"] = (6, False, [dict(ISIS, rot=-86, off=(6, -4), la=(150, 160), ra=(60, 40), ll=(10, 4), rl=(34, -24), face="ko", hurt=True)])
    A["wake"] = (14, False, tw(ISIS, [
        (dict(hip=(0, -10), lean=38, ll=(86, -34), rl=(-10, -90), la=(30, 10), ra=(20, 10), face="blink", hurt=True), 2, "io"),
        (dict(hip=(0, -4), lean=16, ll=(56, -20), rl=(-6, -56), la=(20, 30), ra=(10, 20), hurt=True), 2, "out"),
        (dict(GUARD), 1)]))
    A["win"] = (12, True, tw(ISIS, [
        (dict(la=(20, 60), ra=(120, 168), face="happy", tool="none", hip=(0, -3), ll=(26, -22), rl=(6, -34), sq=.08), 2, "out"),
        (dict(la=(30, 70), ra=(150, 176), face="happy", tool="none", hip=(0, 9), ll=(34, -34), rl=(-10, -56), hair=-.4, sq=-.08), 2, "out"),
        (dict(la=(24, 64), ra=(140, 172), face="happy", tool="none", hip=(0, 6), ll=(24, -16), rl=(-10, -36), hair=.5), 2, "in"),
        (dict(la=(20, 60), ra=(120, 168), face="happy", tool="none", hip=(0, -3), ll=(26, -22), rl=(6, -34), sq=.08), 1)])[:-1])
    # --- esquiva: cambalhota para a frente ------------------------------
    A["roll"] = (26, False, tw(ISIS, [
        (dict(lean=26, head=14, hip=(3, -7), ll=(58, -30), rl=(30, -60), la=(70, 60), ra=(60, 50), face="happy", hair=.6, sq=.06), 1)])
        + [dict(ISIS, rot=40 + k * 50, lean=34, head=34, hip=(4, -4), off=(0, 9 - 15 * cos((40 + k * 50) / 180 * pi)), ll=(112, -34), rl=(104, -46), la=(84, 40), ra=(76, 30), face="happy", hair=.9, sway=3, tool="none") for k in range(6)]
        + tw(ISIS, [(dict(lean=16, hip=(3, -5), ll=(44, -30), rl=(20, -48), la=(50, 70), ra=(20, 60), hair=1.0, sway=4), 1, "out"), (dict(GUARD, hair=.3), 1)]))
    # --- montada no cavalinho: galope e marretada para os dois lados -----
    sit = dict(ll=(66, -8), rl=(72, -2), la=(58, 86), ra=(46, 88), lean=6)
    A["ride"] = (14, True, [dict(ISIS, **sit, br=.6 * sin(i / 6 * 2 * pi), head=2 * sin(i / 6 * 2 * pi), hair=.9 + .2 * sin(i / 6 * 2 * pi - 1), sway=-2 + sin(i / 6 * 2 * pi), face="happy", phase=i / 6 * 2 * pi) for i in range(6)])
    r2 = dict(tool="two", ll=(66, -8), rl=(72, -2), hair=.9)
    A["ride_hit"] = (24, False, tw(ISIS, [
        (dict(r2, tool_ang=236, reach=15, lean=-10, turn=-20, face="mad"), 1, "in"),
        (dict(r2, tool_ang=200, reach=19, lean=-8, turn=-10, face="yell"), 1, "snap"),
        (dict(r2, tool_ang=84, reach=24, lean=20, turn=16, face="yell", hair=1.4), 2, "out"),
        (dict(r2, tool_ang=58, reach=22, lean=24, turn=24, face="yell", hair=1.0), 2, "io"),
        (dict(r2, tool_ang=110, reach=16, lean=8, face="mad"), 2, "io"),
        (dict(sit, hair=.9), 1)]))
    A["ride_jump"] = (10, False, [dict(ISIS, ll=(58, -20), rl=(64, -14), la=(150, 168), ra=(48, 88), lean=2, face="yell", hair=-.5, sway=-3)])
    for f in (patas, sombrinha, foice, corda, varinha, guitarra):
        A.update(f())
    return A


# ------------------------------------------------------------------ ARMAS DA LOJA
# Cada arma tem sete golpes: x1 x2 x3 (médios em sequência) e f1 (forte), f2 (médio e forte), f3 (dois médios e forte),
# f4 (dois fortes). Mais o pulo com pancada (pd, pl), o especial (sp gira, sf termina no alto) e o golpe montada (rh).
CROUCH = dict(ll=(48, -40), rl=(16, -54))
STEP = dict(ll=(42, 2), rl=(-36, -48))
WIDE = dict(ll=(30, -2), rl=(-26, -36))
BACK_ = dict(ll=(24, -10), rl=(-18, -30))
AIR = dict(ll=(34, -40), rl=(-6, -56))
SIT = dict(ll=(66, -8), rl=(72, -2))


def arma(p, tool, item, moves, rest=None):
    """moves: {nome: [(pose, quadros, ease)]}. A volta para a guarda entra sozinha no fim."""
    base = dict(ISIS, tool=tool, item=item, face="mad", **(rest or {}))
    A = {}
    for k, keys in moves.items():
        fps, loop, back = 24, False, True
        if isinstance(keys, tuple):
            fps, loop, back, keys = keys
        fr = tw(base, keys)
        if back:                                                # dois quadros de volta, já com a arma guardada
            fr += tw(ISIS, [(dict(lean=5, hip=(2, 0), ll=(16, 0), rl=(-12, -14), la=(40, 80), ra=(12, 78), face="mad", hair=.15), 1, "out"), (dict(GUARD), 1)])[:1]
        A[p + "_" + k] = (fps, loop, fr)
    return A


def patas():
    o = dict(tool="duas", item="pata")
    return arma("pt", "duas", "pata", {
        "x1": [(dict(lean=-6, turn=-24, ra=(-70, -20), la=(60, 110), hip=(-2, 0), **BACK_), 1, "snap"), (dict(lean=20, turn=26, ra=(98, 62), arm=1.5, la=(-40, 20), hip=(8, -2), hair=.8, face="yell", **STEP), 1, "lin"),
               (dict(lean=18, turn=34, ra=(66, 40), arm=1.4, la=(-44, 16), hip=(8, -2), hair=.4, **STEP), 2, "out"), (dict(lean=8, turn=14, ra=(30, 70), la=(0, 60), hip=(4, 0), **WIDE), 1)],
        "x2": [(dict(lean=6, turn=40, la=(-60, -10), ra=(20, 60), hip=(2, 0), **WIDE), 1, "snap"), (dict(lean=20, turn=-30, la=(112, 84), arml=1.55, ra=(-50, 0), hip=(10, -1), hair=.9, face="yell", **STEP), 1, "lin"),
               (dict(lean=18, turn=-40, la=(80, 56), arml=1.45, ra=(-54, -4), hip=(10, -2), hair=.4, **STEP), 2, "out"), (dict(lean=8, turn=-10, la=(40, 80), ra=(-10, 50), hip=(4, 0), **WIDE), 1)],
        "x3": [(dict(lean=-16, la=(170, 190), ra=(160, 186), hip=(-4, 4), hair=-.3, sq=-.06, face="yell", **BACK_), 2, "out"), (dict(lean=30, la=(84, 40), ra=(74, 34), arm=1.5, arml=1.5, hip=(12, -5), hair=1.2, face="yell", sq=.06, **STEP), 1, "lin"),
               (dict(lean=32, la=(44, 10), ra=(36, 4), arm=1.4, arml=1.4, hip=(12, -6), hair=.6, face="yell", sq=.08, **STEP), 2, "out"), (dict(lean=14, la=(30, 50), ra=(20, 40), hip=(6, -2), **WIDE), 1)],
        "f1": [(dict(lean=26, la=(-20, 20), ra=(-30, 14), hip=(0, -8), **CROUCH), 2, "out"), (dict(lean=-6, la=(150, 162), ra=(138, 152), arm=1.5, arml=1.5, hip=(7, 9), hair=-.6, sq=-.12, face="yell", **AIR), 1, "lin"),
               (dict(lean=-14, la=(176, 190), ra=(166, 180), arm=1.4, arml=1.4, hip=(7, 13), hair=-.2, sq=-.08, face="yell", **AIR), 3, "out"), (dict(lean=6, la=(80, 100), ra=(60, 90), hip=(4, -3), hair=.8, sq=.08, **CROUCH), 1)],
        "f2": [(dict(lean=30, la=(-30, 10), ra=(-40, 0), hip=(-4, -9), hair=.2, **CROUCH), 2, "out"), (dict(lean=58, la=(112, 116), ra=(100, 108), arm=1.4, arml=1.4, hip=(8, 10), hair=1.3, face="yell", ll=(-40, -70), rl=(-54, -86)), 3, "lin"),
               (dict(lean=52, la=(84, 70), ra=(76, 60), arm=1.4, arml=1.4, hip=(12, 2), hair=1.1, face="yell", ll=(-20, -60), rl=(-44, -80)), 1, "lin"), (dict(lean=32, la=(40, 10), ra=(30, 0), hip=(12, -8), hair=.7, sq=.14, **CROUCH), 2, "out"), (dict(lean=12, hip=(6, -2), **WIDE), 1)],
        "f3": [(dict(lean=10, turn=-60, la=(60, 60), ra=(-60, -30), hip=(0, -4), **CROUCH), 2, "in")] + [(dict(lean=4, turn=i * 60, la=(96, 92), ra=(-92, -90), arm=1.4, arml=1.4, hip=(0, 2 + i % 2), hair=1.2, sway=6, phase=i * pi / 3, face="yell", ll=(22, -4), rl=(-22, -34)), 1, "lin") for i in range(12)] +
              [(dict(lean=14, turn=732, la=(60, 60), ra=(40, 50), hip=(4, -4), hair=.4, **WIDE), 1)],
        "f4": [(dict(lean=20, la=(150, 170), ra=(20, 60), hip=(2, -2), **WIDE), 1, "snap")] + [(dict(lean=26 + 4 * (i % 2), turn=(-14, 14)[i % 2], la=((70, 40), (150, 170))[i % 2], ra=((150, 170), (64, 34))[i % 2], arm=1.35, arml=1.35, hip=(9 + i * .5, -3 + i % 2), hair=.7, face="yell", **STEP), 1, "lin") for i in range(8)] +
              [(dict(lean=34, la=(40, 10), ra=(30, 0), arm=1.4, arml=1.4, hip=(14, -7), hair=1, face="yell", sq=.1, **STEP), 2, "out"), (dict(lean=14, hip=(6, -2), **WIDE), 1)],
        "pd": (18, False, False, [(dict(lean=-8, la=(170, 188), ra=(160, 180), hair=-.4, sq=-.05, face="yell", **AIR), 2, "in"), (dict(lean=24, la=(40, 20), ra=(30, 10), arm=1.4, arml=1.4, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(lean=34, la=(50, 20), ra=(40, 8), arm=1.4, arml=1.4, hip=(8, -9), hair=1.2, sq=.16, face="yell", **CROUCH), 2, "out"), (dict(lean=24, la=(46, 40), ra=(36, 30), hip=(6, -5), hair=.3, sq=.06, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(lean=4, turn=i * 45, la=(96, 92), ra=(-92, -90), arm=1.45, arml=1.45, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(lean=10, la=(20, 60), ra=(10, 50), hip=(0, -5), hair=.5, face="yell", **CROUCH), 2, "in"), (dict(lean=-8, la=(112, 146), ra=(-112, -150), arm=1.3, arml=1.3, hip=(0, 10), hair=-.5, sq=-.1, face="happy", **AIR), 4, "out"), (dict(la=(104, 138), ra=(-104, -142), arm=1.2, arml=1.2, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, lean=-6, turn=-16, ra=(150, 176), la=(50, 80), hair=.9), 1, "snap"), (dict(SIT, lean=22, turn=20, ra=(74, 44), arm=1.55, la=(-20, 40), hair=1.4, face="yell"), 2, "out"), (dict(SIT, lean=20, turn=-14, la=(80, 50), arml=1.55, ra=(-20, 40), hair=1, face="yell"), 2, "out"), (dict(SIT, lean=8, hair=.9), 1)]})


def sombrinha():
    return arma("sb", "two", "sombrinha", {
        "x1": [(dict(tool_ang=92, reach=4, lean=-10, hip=(-6, -2), turn=-20, **BACK_), 1, "snap"), (dict(tool_ang=90, reach=27, lean=20, hip=(12, -4), turn=10, hair=1, face="yell", **STEP), 1, "lin"), (dict(tool_ang=89, reach=26, lean=18, hip=(11, -4), turn=8, hair=.5, **STEP), 2, "out"),
               (dict(tool_ang=96, reach=14, lean=6, hip=(4, -1), **WIDE), 1)],
        "x2": [(dict(tool_ang=52, reach=14, lean=14, hip=(2, -4), turn=-10, **CROUCH), 1, "snap"), (dict(tool_ang=112, reach=25, lean=6, hip=(9, 2), turn=16, hair=.4, face="yell", **STEP), 1, "lin"), (dict(tool_ang=158, reach=22, lean=-6, hip=(8, 4), turn=22, hair=-.2, **WIDE), 2, "out"),
               (dict(tool_ang=120, reach=14, lean=2, hip=(4, 0), **WIDE), 1)],
        "x3": [(dict(tool_ang=92, reach=6, lean=-8, hip=(-2, -2), turn=-16, **BACK_), 1, "snap")] + [(dict(tool_ang=(78, 100, 90)[i // 2], reach=(27, 11)[i % 2], lean=(20, 10)[i % 2], hip=(9 + i, -3), turn=(10, -8)[i % 2], hair=.8 - .3 * (i % 2), face="yell", **STEP), 1, "lin") for i in range(6)] +
              [(dict(tool_ang=90, reach=29, lean=24, hip=(16, -5), turn=12, hair=1.1, face="yell", **STEP), 2, "out"), (dict(tool_ang=96, reach=14, lean=6, hip=(6, -1), **WIDE), 1)],
        "f1": [(dict(tool_ang=88, reach=6, lean=-12, hip=(-5, -4), turn=-12, **BACK_), 2, "out"), (dict(tool_ang=90, reach=18, lean=12, hip=(6, -3), opn=.5, hair=.5, face="yell", **STEP), 1, "lin"), (dict(tool_ang=90, reach=23, lean=16, hip=(9, -3), opn=1.0, hair=1.1, sway=-4, face="yell", **STEP), 3, "out"),
               (dict(tool_ang=90, reach=20, lean=10, hip=(7, -2), opn=1.0, hair=.4, **STEP), 1, "lin"), (dict(tool_ang=94, reach=12, lean=4, hip=(3, 0), opn=.1, **WIDE), 1)],
        "f2": [(dict(tool_ang=150, reach=14, lean=14, hip=(0, -7), hair=.1, **CROUCH), 2, "out"), (dict(tool_ang=180, reach=20, lean=0, hip=(0, 6), opn=.7, hair=-.5, sq=-.1, face="yell", **AIR), 1, "lin")] +
              [(dict(tool_ang=180, reach=21, lean=0, hip=(0, 9 + i % 2), turn=i * 60, opn=1.0, hair=.8, sway=6, phase=i * pi / 3, face="happy", ll=(30, 10), rl=(-30, -10)), 1, "lin") for i in range(9)] + [(dict(tool_ang=170, reach=16, lean=8, hip=(2, -5), turn=540, opn=.4, hair=.9, **CROUCH), 1)],
        "f3": [(dict(tool_ang=90, reach=10, lean=-6, hip=(-4, -3), opn=.4, **BACK_), 2, "out")] + [(dict(tool_ang=90 + 3 * (i % 2), reach=20, lean=26, hip=(8, -4 + i % 2), opn=1.0, hair=1.1, sway=-5, phase=i, face="yell", ll=((52, -10), (-10, -60))[i % 2], rl=((-40, -70), (46, -6))[i % 2]), 1, "lin") for i in range(8)] +
              [(dict(tool_ang=90, reach=26, lean=22, hip=(12, -4), opn=1.0, hair=.8, face="yell", **STEP), 2, "out"), (dict(tool_ang=94, reach=12, lean=4, hip=(4, 0), opn=.1, **WIDE), 1)],
        "f4": [(dict(tool_ang=214, reach=16, lean=-14, hip=(-3, 0), **BACK_), 2, "out"), (dict(tool_ang=180, reach=17, lean=-10, hip=(2, 11), opn=1.0, hair=-.7, sq=-.1, face="yell", **AIR), 3, "io"), (dict(tool_ang=84, reach=22, lean=26, hip=(11, -2), opn=.2, hair=1.2, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=74, reach=21, lean=28, hip=(12, -4), opn=1.0, hair=.6, sq=.08, face="yell", **STEP), 3, "out"), (dict(tool_ang=90, reach=14, lean=8, hip=(5, -1), opn=.1, **WIDE), 1)],
        "pd": (18, False, False, [(dict(tool_ang=180, reach=20, lean=-6, opn=1.0, hair=-.4, sq=-.05, face="yell", **AIR), 2, "in"), (dict(tool_ang=20, reach=4, lean=8, opn=0, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(tool_ang=72, reach=19, lean=24, hip=(8, -6), opn=.9, hair=1.2, sq=.16, face="yell", **CROUCH), 3, "out"), (dict(tool_ang=66, reach=17, lean=20, hip=(6, -5), opn=.4, hair=.3, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(tool_ang=92, reach=20, lean=5, turn=i * 45, opn=1.0, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(tool_ang=120, reach=16, lean=6, hip=(0, -4), hair=.5, face="yell", **CROUCH), 2, "in"), (dict(tool_ang=184, reach=15, lean=-6, hip=(0, 9), opn=1.0, hair=-.5, sq=-.1, face="happy", **AIR), 4, "out"), (dict(tool_ang=178, reach=16, opn=1.0, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, tool_ang=98, reach=6, lean=-8, turn=-16, hair=.9), 1, "snap"), (dict(SIT, tool_ang=84, reach=28, lean=18, turn=10, hair=1.3, face="yell"), 2, "out"), (dict(SIT, tool_ang=86, reach=22, lean=16, turn=10, opn=1.0, hair=1.2, face="yell"), 3, "out"), (dict(SIT, tool_ang=100, reach=14, lean=6, opn=.1, hair=.9), 1)]})


def foice():
    return arma("fc", "two", "foice", {
        "x1": [(dict(tool_ang=196, reach=14, lean=-8, hip=(-3, 0), turn=-34, **BACK_), 1, "in"), (dict(tool_ang=160, reach=16, lean=-4, hip=(0, 1), turn=-20, **BACK_), 1, "lin"), (dict(tool_ang=92, reach=20, lean=16, hip=(9, -2), turn=16, hair=1, sway=-5, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=64, reach=18, lean=18, hip=(9, -3), turn=40, hair=.5, **STEP), 2, "out"), (dict(tool_ang=90, reach=13, lean=6, hip=(4, 0), turn=20, **WIDE), 1)],
        "x2": [(dict(tool_ang=58, reach=15, lean=12, hip=(4, -4), turn=50, **CROUCH), 1, "snap"), (dict(tool_ang=104, reach=20, lean=10, hip=(9, 0), turn=0, hair=.9, sway=5, face="yell", **STEP), 1, "lin"), (dict(tool_ang=150, reach=18, lean=-6, hip=(8, 3), turn=-34, hair=.2, **WIDE), 2, "out"),
               (dict(tool_ang=130, reach=13, lean=0, hip=(4, 0), turn=-10, **WIDE), 1)],
        "x3": [(dict(tool_ang=96, reach=13, lean=8, hip=(0, -4), turn=-40, **CROUCH), 1, "in")] + [(dict(tool_ang=88, reach=17, lean=6, hip=(5, 1), turn=i * 60 - 10, hair=1.1, sway=7, phase=i * pi / 3, face="yell", ll=(26, -4), rl=(-24, -36)), 1, "lin") for i in range(7)] +
              [(dict(tool_ang=84, reach=17, lean=16, hip=(9, -3), turn=390, hair=.5, **STEP), 2, "out"), (dict(tool_ang=100, reach=13, lean=6, hip=(4, 0), turn=370, **WIDE), 1)],
        "f1": [(dict(tool_ang=224, reach=13, lean=-16, hip=(-5, -2), hair=-.1, **BACK_), 2, "out"), (dict(tool_ang=186, reach=18, lean=-10, hip=(0, 7), hair=-.4, sq=-.07, face="yell", **AIR), 2, "in"), (dict(tool_ang=96, reach=20, lean=24, hip=(11, -2), hair=1.3, sway=-6, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=66, reach=18, lean=30, hip=(12, -6), hair=.6, sq=.07, face="yell", **STEP), 3, "out"), (dict(tool_ang=110, reach=13, lean=6, hip=(4, 0), **WIDE), 1)],
        "f2": [(dict(tool_ang=120, reach=16, lean=14, hip=(6, -2), turn=10, **STEP), 1, "snap"), (dict(tool_ang=88, reach=22, lean=24, hip=(12, -4), turn=6, hair=.9, face="yell", **STEP), 2, "out"), (dict(tool_ang=74, reach=22, lean=22, hip=(11, -5), hair=.3, face="mad", **STEP), 1, "lin"),
               (dict(tool_ang=66, reach=6, lean=-16, hip=(-8, -4), turn=-24, hair=-.8, sway=6, face="yell", **BACK_), 3, "out"), (dict(tool_ang=90, reach=12, lean=0, hip=(-2, 0), **WIDE), 1)],
        "f3": [(dict(tool_ang=120, reach=13, lean=10, hip=(0, -7), turn=-50, **CROUCH), 2, "in")] + [(dict(tool_ang=90 + 10 * sin(i * pi / 3), reach=18, lean=8, hip=(4, 2 + 2 * (i % 2)), turn=i * 60, hair=1.2, sway=8, phase=i * pi / 3, face="yell", ll=(30, -6), rl=(-28, -40)), 1, "lin") for i in range(13)] +
              [(dict(tool_ang=80, reach=17, lean=18, hip=(8, -4), turn=750, hair=.4, **STEP), 1)],
        "f4": [(dict(tool_ang=206, reach=-4, lean=18, hip=(2, -5), **CROUCH), 2, "out"), (dict(tool_ang=190, reach=-15, lean=-20, hip=(8, 10), turn=6, hair=.7, face="yell", ll=(70, 50), rl=(84, 76), legk=1.4), 1, "lin"),
               (dict(tool_ang=180, reach=-20, lean=-36, hip=(12, 14), turn=10, hair=1.2, face="yell", ll=(84, 80), rl=(96, 94), legk=1.6), 3, "io"), (dict(tool_ang=166, reach=-19, lean=-24, hip=(15, 12), turn=6, hair=1, face="yell", ll=(76, 70), rl=(92, 90), legk=1.5), 2, "out"),
               (dict(tool_ang=140, reach=6, lean=16, hip=(9, -6), hair=.8, sq=.1, **CROUCH), 1)],
        "pd": (18, False, False, [(dict(tool_ang=190, reach=18, lean=-10, hair=-.4, sq=-.05, face="yell", **AIR), 2, "in"), (dict(tool_ang=74, reach=16, lean=14, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(tool_ang=74, reach=18, lean=30, hip=(8, -8), hair=1.2, sq=.16, face="yell", **CROUCH), 2, "out"), (dict(tool_ang=84, reach=16, lean=22, hip=(6, -5), hair=.3, sq=.06, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(tool_ang=92, reach=18, lean=5, turn=i * 45, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(tool_ang=110, reach=14, lean=6, hip=(0, -4), hair=.5, face="yell", **CROUCH), 2, "in"), (dict(tool_ang=180, reach=15, lean=-6, hip=(0, 9), hair=-.5, sq=-.1, face="happy", **AIR), 4, "out"), (dict(tool_ang=176, reach=15, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, tool_ang=214, reach=14, lean=-10, turn=-20, hair=.9), 1, "snap"), (dict(SIT, tool_ang=150, reach=17, lean=0, turn=-4, hair=1, face="yell"), 1, "lin"), (dict(SIT, tool_ang=86, reach=20, lean=20, turn=16, hair=1.4, face="yell"), 2, "out"), (dict(SIT, tool_ang=70, reach=18, lean=20, turn=26, hair=1, face="yell"), 1, "io"), (dict(SIT, tool_ang=110, reach=13, lean=6, hair=.9), 1)]})


def corda():
    return arma("cd", "one", "corda", {
        "x1": [(dict(ra=(-80, -130), la=(60, 90), tool_ang=-130, rlen=.7, curl=-60, lean=-10, hip=(-4, 0), turn=-20, **BACK_), 1, "in"), (dict(ra=(70, 120), la=(20, 60), tool_ang=150, rlen=.8, curl=60, lean=6, hip=(4, 0), turn=0, face="yell", **WIDE), 1, "lin"),
               (dict(ra=(88, 92), arm=1.3, la=(-40, 0), tool_ang=94, rlen=1.0, curl=-4, wav=2, lean=20, hip=(9, -2), turn=10, hair=1, face="yell", **STEP), 1, "lin"), (dict(ra=(80, 84), arm=1.25, la=(-36, 6), tool_ang=84, rlen=.96, curl=-14, wav=5, phase=2, lean=17, hip=(8, -2), hair=.4, **STEP), 2, "out"),
               (dict(ra=(40, 80), la=(0, 60), tool_ang=70, rlen=.5, curl=-90, lean=6, hip=(4, 0), **WIDE), 1)],
        "x2": [(dict(ra=(130, 200), la=(50, 80), tool_ang=230, rlen=.8, curl=90, lean=-10, hip=(-2, 2), turn=-10, **BACK_), 1, "in"), (dict(ra=(140, 160), la=(20, 50), tool_ang=176, rlen=.95, curl=20, lean=0, hip=(2, 5), hair=-.3, face="yell", **AIR), 1, "lin"),
               (dict(ra=(100, 100), arm=1.3, la=(-40, 0), tool_ang=120, rlen=1.0, curl=-46, wav=1, lean=18, hip=(8, -2), hair=1, face="yell", **STEP), 1, "lin"), (dict(ra=(70, 66), arm=1.25, la=(-40, 0), tool_ang=78, rlen=.98, curl=8, lean=26, hip=(10, -5), hair=.6, sq=.05, face="yell", **STEP), 2, "out"),
               (dict(ra=(40, 80), tool_ang=70, rlen=.5, curl=-90, lean=6, hip=(4, 0), **WIDE), 1)],
        "x3": [(dict(ra=(120, 170), la=(40, 70), tool_ang=200, rlen=.6, curl=70, lean=-4, hip=(0, -2), **BACK_), 1, "in")] + [(dict(ra=(100, 130), la=(-20, 30), tool_ang=100 + i * 90, rlen=.72, curl=46, wav=0, lean=10, hip=(4 + i * .5, -1), hair=.6, face="yell", **STEP), 1, "lin") for i in range(8)] +
              [(dict(ra=(94, 98), arm=1.35, la=(-50, -10), tool_ang=814, rlen=1.0, curl=-6, wav=1, lean=22, hip=(12, -3), turn=10, hair=1.1, face="yell", **STEP), 2, "out"), (dict(ra=(40, 80), tool_ang=790, rlen=.5, curl=-90, lean=6, hip=(4, 0), **WIDE), 1)],
        "f1": [(dict(ra=(130, 176), la=(40, 70), tool_ang=190, rlen=.5, curl=250, wav=0, lean=-6, hip=(-2, 0), **BACK_), 2, "lin"), (dict(ra=(130, 176), la=(40, 70), tool_ang=260, rlen=.55, curl=250, wav=0, lean=-4, hip=(-2, 1), hair=.3, **BACK_), 1, "lin"),
               (dict(ra=(92, 94), arm=1.35, la=(-40, 0), tool_ang=94, rlen=1.0, curl=-6, wav=1, lean=22, hip=(11, -3), hair=1.1, face="yell", **STEP), 2, "out"), (dict(ra=(88, 90), arm=1.3, la=(70, 90), tool_ang=88, rlen=1.0, curl=0, wav=0, lean=16, hip=(9, -3), hair=.3, **STEP), 1, "in"),
               (dict(ra=(-20, 60), la=(40, 80), tool_ang=88, rlen=.7, curl=0, wav=0, lean=-24, hip=(-9, -5), turn=-20, hair=-.8, sway=6, face="yell", **BACK_), 3, "out"), (dict(ra=(10, 70), tool_ang=60, rlen=.5, curl=-90, lean=-4, hip=(-2, 0), **WIDE), 1)],
        "f2": [(dict(tool="pular", ra=(-30, 30), la=(-20, 40), tool_ang=250, lean=8, hip=(0, -5), **CROUCH), 1, "lin")] +
              [(dict(tool="pular", ra=(-10 + 8 * (i % 3), 60), la=(-4 + 8 * (i % 3), 66), tool_ang=205 - i * 60, lean=4, hip=(0, (9, 11, 4, -5, -3, 3)[i % 6]), sq=(-.08, -.05, 0, .1, .04, -.04)[i % 6], hair=(-.3, .2, .8, 1, .3, -.2)[i % 6], face="happy", ll=((30, -30), (30, -34), (24, -20), (40, -34), (30, -24), (16, -6))[i % 6],
                     rl=((-6, -50), (-4, -54), (-4, -34), (14, -46), (4, -34), (-10, -24))[i % 6]), 1, "lin") for i in range(18)] + [(dict(tool="pular", ra=(10, 60), la=(20, 66), tool_ang=-870, hip=(0, 0), face="happy"), 1)],
        "f3": [(dict(ra=(150, 178), la=(30, 60), tool_ang=150, rlen=.6, curl=40, wav=0, lean=4, hip=(0, -4), **CROUCH), 1, "in")] + [(dict(ra=(150, 178), la=(20, 50), tool_ang=98, rlen=.92, curl=-10, wav=0, turn=i * 60, lean=0, hip=(0, 2 + i % 2), hair=1, sway=6, phase=i * pi / 3, face="yell", ll=(24, -4), rl=(-22, -34)), 1, "lin") for i in range(12)] +
              [(dict(ra=(90, 94), arm=1.3, la=(-30, 10), tool_ang=94, rlen=1.0, curl=0, turn=720, lean=18, hip=(8, -3), hair=.8, face="yell", **STEP), 2, "out"), (dict(ra=(40, 80), tool_ang=70, rlen=.5, curl=-90, lean=6, turn=720, hip=(4, 0), **WIDE), 1)],
        "f4": [(dict(ra=(-20, -10), la=(40, 70), tool_ang=10, rlen=.4, curl=-60, lean=24, hip=(2, -8), **CROUCH), 2, "out"), (dict(ra=(120, 140), arm=1.3, la=(-30, 20), tool_ang=110, rlen=.85, curl=70, wav=1, lean=2, hip=(7, 2), hair=.2, face="yell", **STEP), 1, "lin"),
               (dict(ra=(160, 168), arm=1.3, la=(-40, 10), tool_ang=150, rlen=.68, curl=8, wav=2, lean=-10, hip=(7, 8), hair=-.5, sq=-.08, face="yell", **AIR), 3, "out"), (dict(ra=(60, 90), tool_ang=120, rlen=.6, curl=-120, lean=4, hip=(4, -3), hair=.7, sq=.06, **CROUCH), 1)],
        "pd": (18, False, False, [(dict(ra=(150, 190), la=(60, 90), tool_ang=214, rlen=.8, curl=70, lean=-8, hair=-.4, face="yell", **AIR), 2, "in"), (dict(ra=(50, 40), arm=1.3, la=(-40, 0), tool_ang=34, rlen=.6, curl=10, wav=0, lean=16, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(ra=(60, 50), arm=1.3, la=(-40, 0), tool_ang=74, rlen=1.0, curl=16, wav=5, lean=30, hip=(8, -8), hair=1.2, sq=.16, face="yell", **CROUCH), 2, "out"), (dict(ra=(50, 60), tool_ang=70, rlen=.8, curl=10, wav=6, phase=2, lean=22, hip=(6, -5), hair=.3, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(ra=(150, 178), la=(20, 50), tool_ang=98, rlen=.95, curl=-10, wav=0, turn=i * 45, lean=2, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(ra=(20, 50), la=(30, 60), tool_ang=60, rlen=.5, curl=60, lean=8, hip=(0, -5), hair=.5, face="yell", **CROUCH), 2, "in"), (dict(ra=(160, 176), la=(140, 168), tool_ang=182, rlen=.55, curl=330, wav=0, lean=-6, hip=(0, 9), hair=-.5, sq=-.1, face="happy", **AIR), 4, "out"),
                                 (dict(ra=(156, 174), la=(140, 168), tool_ang=182, rlen=.55, curl=330, wav=0, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, ra=(150, 200), la=(58, 86), tool_ang=230, rlen=.8, curl=80, lean=-8, turn=-10, hair=.9), 1, "in"), (dict(SIT, ra=(120, 130), la=(50, 86), tool_ang=150, rlen=.95, curl=20, lean=4, hair=1, face="yell"), 1, "lin"),
               (dict(SIT, ra=(80, 78), arm=1.35, la=(40, 86), tool_ang=82, rlen=1.0, curl=-4, wav=1, lean=20, turn=10, hair=1.4, face="yell"), 3, "out"), (dict(SIT, ra=(46, 88), la=(58, 86), tool_ang=70, rlen=.5, curl=-90, lean=6, hair=.9), 1)]})


def varinha():
    return arma("vr", "one", "varinha", {
        "x1": [(dict(ra=(60, 150), la=(-10, 40), tool_ang=200, lean=-6, hip=(-2, 0), turn=-12, **BACK_), 1, "snap"), (dict(ra=(88, 92), arm=1.35, la=(-40, 0), tool_ang=92, lean=14, hip=(7, -1), turn=12, hair=.8, face="yell", **STEP), 1, "lin"),
               (dict(ra=(84, 90), arm=1.3, la=(-40, 0), tool_ang=84, lean=12, hip=(6, -1), turn=10, hair=.4, **STEP), 2, "out"), (dict(ra=(40, 100), la=(0, 60), tool_ang=120, lean=4, hip=(3, 0), **WIDE), 1)],
        "x2": [(dict(ra=(30, 50), la=(30, 80), tool_ang=58, lean=10, hip=(0, -3), turn=-8, **CROUCH), 1, "snap"), (dict(ra=(94, 110), arm=1.35, la=(-50, -10), tool_ang=108, lean=4, hip=(6, 1), turn=14, hair=.4, face="yell", **STEP), 1, "lin"),
               (dict(ra=(110, 130), arm=1.3, la=(-50, -10), tool_ang=140, lean=0, hip=(6, 2), turn=16, hair=.1, **WIDE), 2, "out"), (dict(ra=(40, 100), tool_ang=120, lean=4, hip=(3, 0), **WIDE), 1)],
        "x3": [(dict(ra=(70, 120), la=(60, 100), tool_ang=140, lean=0, hip=(0, -3), turn=-20, **CROUCH), 1, "in"), (dict(ra=(110, 130), la=(90, 80), tool_ang=230, lean=0, hip=(2, 2), turn=140, hair=.9, sway=6, face="happy", ll=(10, -4), rl=(20, -40)), 1, "lin"),
               (dict(ra=(110, 130), la=(90, 80), tool_ang=320, lean=0, hip=(3, 3), turn=270, hair=1, sway=6, face="happy", ll=(10, -4), rl=(20, -40)), 1, "lin"), (dict(ra=(94, 94), arm=1.4, la=(-60, -30), tool_ang=450, lean=18, hip=(9, -2), turn=370, hair=1, face="yell", **STEP), 3, "out"),
               (dict(ra=(50, 100), tool_ang=470, lean=5, turn=360, hip=(4, 0), **WIDE), 1)],
        "f1": [(dict(ra=(-60, -90), la=(70, 100), tool_ang=-120, lean=-12, hip=(-5, -3), turn=-24, **BACK_), 3, "out"), (dict(ra=(50, 80), arm=1.2, la=(10, 40), tool_ang=66, lean=8, hip=(4, 1), hair=.8, face="yell", **STEP), 1, "lin"),
               (dict(ra=(130, 140), arm=1.35, la=(-50, -20), tool_ang=140, lean=-4, hip=(8, 5), hair=0, sq=-.06, face="yell", **WIDE), 3, "out"), (dict(ra=(50, 100), tool_ang=120, lean=4, hip=(4, 0), **WIDE), 1)],
        "f2": [(dict(ra=(60, 120), la=(60, 110), tool_ang=170, lean=10, hip=(0, -7), hair=.1, face="blink", **CROUCH), 3, "out"), (dict(ra=(150, 176), la=(140, 166), tool_ang=182, lean=-6, hip=(0, 6), hair=-.5, sq=-.08, face="yell", **AIR), 2, "out")] +
              [(dict(ra=(150 + 8 * (i % 2), 176), la=(100, 100), tool_ang=182 + (-14, 14)[i % 2], lean=0, turn=i * 60, hip=(0, 3 + i % 2), hair=.6, sway=4, phase=i * pi / 3, face="happy", ll=(14, 0), rl=(-14, -20)), 1, "lin") for i in range(7)] + [(dict(ra=(50, 100), tool_ang=130, lean=4, turn=360, hip=(2, 0), **WIDE), 1)],
        "f3": [(dict(ra=(30, 40), la=(40, 70), tool_ang=60, lean=16, hip=(0, -7), **CROUCH), 2, "out"), (dict(ra=(164, 178), arm=1.3, la=(-60, -40), tool_ang=182, lean=-12, hip=(2, 10), hair=-.6, sq=-.1, face="yell", **AIR), 2, "out"),
               (dict(ra=(160, 176), arm=1.3, la=(-60, -40), tool_ang=170, lean=-10, hip=(2, 6), hair=.2, face="yell", **WIDE), 3, "io"), (dict(ra=(90, 90), arm=1.35, la=(-50, -20), tool_ang=88, lean=20, hip=(9, -3), hair=1.1, face="yell", **STEP), 3, "out"), (dict(ra=(50, 100), tool_ang=120, lean=5, hip=(4, 0), **WIDE), 1)],
        "f4": [(dict(ra=(40, 120), la=(40, 120), tool_ang=176, lean=-10, hip=(-3, -4), face="blink", **BACK_), 3, "out"), (dict(ra=(96, 110), arm=1.2, la=(110, 124), arml=1.3, tool_ang=120, lean=20, hip=(8, -2), hair=1.1, face="yell", sq=-.05, **STEP), 1, "lin"),
               (dict(ra=(104, 122), arm=1.25, la=(118, 134), arml=1.35, tool_ang=132, lean=16, hip=(8, -1), hair=.7, face="yell", **STEP), 4, "io"), (dict(ra=(50, 100), tool_ang=120, lean=5, hip=(4, 0), **WIDE), 1)],
        "pd": (18, False, False, [(dict(ra=(160, 186), la=(60, 90), tool_ang=196, lean=-8, hair=-.4, face="yell", **AIR), 2, "in"), (dict(ra=(60, 60), arm=1.2, la=(-50, -10), tool_ang=52, lean=16, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(ra=(60, 50), arm=1.2, la=(-50, -10), tool_ang=54, lean=30, hip=(8, -8), hair=1.2, sq=.16, face="yell", **CROUCH), 2, "out"), (dict(ra=(50, 60), tool_ang=66, lean=22, hip=(6, -5), hair=.3, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(ra=(96, 96), arm=1.3, la=(-90, -90), arml=1.3, tool_ang=94, turn=i * 45, lean=4, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(ra=(30, 60), la=(30, 60), tool_ang=80, lean=8, hip=(0, -5), hair=.5, face="yell", **CROUCH), 2, "in"), (dict(ra=(160, 176), arm=1.2, la=(130, 160), tool_ang=184, lean=-6, hip=(0, 10), hair=-.5, sq=-.1, face="happy", **AIR), 4, "out"), (dict(ra=(156, 174), la=(130, 160), tool_ang=180, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, ra=(120, 180), la=(58, 86), tool_ang=210, lean=-6, hair=.9), 1, "snap"), (dict(SIT, ra=(84, 80), arm=1.35, la=(40, 86), tool_ang=80, lean=16, turn=10, hair=1.3, face="yell"), 3, "out"), (dict(SIT, ra=(60, 90), la=(50, 86), tool_ang=100, lean=10, hair=1), 2, "io"), (dict(SIT, ra=(46, 88), la=(58, 86), tool_ang=130, lean=6, hair=.9), 1)]})


def guitarra():
    t = dict(tool="play")
    strum = lambda i, **k: dict(t, tool_ang=k.pop("ta", 0) + (3, -3)[i % 2], rock=(1.0, -1.0)[i % 2], phase=i, face=("yell", "happy")[i // 2 % 2], hair=(1.0, .2)[i % 2], **k)
    return arma("gt", "two", "guitarra", {
        "x1": [(dict(tool_ang=250, reach=13, lean=-10, hip=(-4, -1), turn=-26, **BACK_), 1, "in"), (dict(tool_ang=210, reach=15, lean=-6, hip=(-1, 0), turn=-16, **BACK_), 1, "lin"), (dict(tool_ang=94, reach=22, lean=20, hip=(10, -2), turn=18, hair=1.1, sway=-5, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=62, reach=20, lean=22, hip=(10, -3), turn=30, hair=.5, **STEP), 2, "out"), (dict(tool_ang=90, reach=13, lean=6, hip=(4, 0), turn=10, **WIDE), 1)],
        "x2": [(dict(tool_ang=46, reach=15, lean=14, hip=(3, -4), turn=34, **CROUCH), 1, "snap"), (dict(tool_ang=108, reach=22, lean=6, hip=(9, 1), turn=0, hair=.7, sway=5, face="yell", **STEP), 1, "lin"), (dict(tool_ang=170, reach=19, lean=-8, hip=(8, 4), turn=-24, hair=0, **WIDE), 2, "out"),
               (dict(tool_ang=130, reach=13, lean=0, hip=(4, 0), **WIDE), 1)],
        "x3": [(dict(tool_ang=226, reach=14, lean=-16, hip=(-4, -1), **BACK_), 2, "out"), (dict(tool_ang=188, reach=19, lean=-10, hip=(1, 9), hair=-.4, sq=-.08, face="yell", **AIR), 1, "in"), (dict(tool_ang=80, reach=22, lean=26, hip=(11, -3), hair=1.3, sway=-6, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=56, reach=20, lean=32, hip=(12, -7), hair=.6, sq=.08, face="yell", **STEP), 3, "out"), (dict(tool_ang=100, reach=13, lean=6, hip=(4, 0), **WIDE), 1)],
        "f1": [(dict(t, tool_ang=-6, lean=-14, hip=(-4, -3), hair=-.2, rock=-1.6, **BACK_), 3, "out"), (dict(t, tool_ang=12, lean=14, hip=(5, -3), hair=1.2, rock=1.8, face="yell", sq=.05, **STEP), 1, "lin"), (dict(t, tool_ang=16, lean=4, hip=(5, 0), hair=.5, rock=-1, face="yell", **WIDE), 3, "out"),
               (dict(t, tool_ang=4, lean=2, hip=(3, 0), rock=0, face="happy", **WIDE), 1)],
        "f2": [(dict(t, tool_ang=0, lean=20, hip=(-2, -4), **CROUCH), 1, "lin")] + [(strum(i, lean=-22 - 4 * (i % 2), ta=16, hip=(6, -11), ll=(78, -40), rl=(66, -76), sway=5), 1, "lin") for i in range(10)] + [(dict(t, tool_ang=6, lean=0, hip=(4, -4), face="happy", **CROUCH), 1)],
        "f3": [(dict(tool_ang=110, reach=14, lean=8, hip=(0, -5), turn=-40, **CROUCH), 2, "in")] + [(dict(tool_ang=90, reach=21, lean=8, turn=i * 60, hip=(4, 2 + i % 2), hair=1.2, sway=7, phase=i * pi / 3, face="yell", ll=(28, -4), rl=(-26, -38)), 1, "lin") for i in range(9)] +
              [(dict(t, tool_ang=14, turn=540, lean=14, hip=(5, -3), rock=1.8, hair=1, face="yell", **STEP), 1, "lin"), (dict(t, tool_ang=18, turn=720, lean=2, hip=(5, 0), rock=-1.4, hair=.4, face="yell", **WIDE), 3, "out"), (dict(t, turn=720, tool_ang=4, lean=2, hip=(3, 0), face="happy", **WIDE), 1)],
        "f4": [(dict(tool_ang=150, reach=13, lean=22, hip=(0, -9), hair=.1, **CROUCH), 2, "out"), (dict(tool_ang=200, reach=20, lean=-16, hip=(4, 16), hair=-.8, sway=-5, sq=-.12, face="yell", ll=(50, -40), rl=(10, -70)), 3, "io"), (dict(tool_ang=88, reach=23, lean=26, hip=(12, 2), hair=1.4, face="yell", **STEP), 1, "lin"),
               (dict(tool_ang=52, reach=20, lean=36, hip=(13, -9), hair=.8, sq=.16, face="yell", **STEP), 3, "out"), (dict(t, tool_ang=10, lean=0, hip=(5, 0), rock=1.4, face="happy", hair=.4, **WIDE), 2, "io"), (dict(t, tool_ang=4, lean=0, hip=(3, 0), rock=-1, face="happy", **WIDE), 1)],
        "pd": (18, False, False, [(dict(tool_ang=190, reach=19, lean=-10, hair=-.4, sq=-.05, face="yell", **AIR), 2, "in"), (dict(tool_ang=36, reach=6, lean=12, hair=-1.1, sq=-.1, face="yell", ll=(-30, -70), rl=(-50, -90)), 1)]),
        "pl": (20, False, True, [(dict(tool_ang=58, reach=19, lean=30, hip=(8, -8), hair=1.2, sq=.16, face="yell", **CROUCH), 2, "out"), (dict(tool_ang=64, reach=18, lean=24, hip=(7, -5), hair=.3, sq=.06, **CROUCH), 1)]),
        "sp": (20, True, False, [(dict(tool_ang=92, reach=21, lean=5, turn=i * 45, hip=(0, 2 + i % 2), hair=1.1, sway=6, phase=i * pi / 4, face="yell", ll=(28, -4), rl=(-28, -38)), 1, "lin") for i in range(8)]),
        "sf": (20, False, True, [(dict(t, tool_ang=-4, lean=8, hip=(0, -5), hair=.5, rock=-1, face="yell", **CROUCH), 2, "in"), (dict(t, tool_ang=18, lean=-16, hip=(0, 10), hair=-.5, sq=-.1, rock=1.8, face="happy", **AIR), 4, "out"), (dict(t, tool_ang=10, lean=-6, rock=-1, face="happy", hair=.4), 1)]),
        "rh": [(dict(SIT, tool_ang=226, reach=14, lean=-10, turn=-20, hair=.9), 1, "snap"), (dict(SIT, tool_ang=160, reach=18, lean=0, turn=-4, hair=1, face="yell"), 1, "lin"), (dict(SIT, tool_ang=80, reach=22, lean=20, turn=16, hair=1.4, face="yell"), 2, "out"), (dict(SIT, tool_ang=62, reach=20, lean=22, turn=24, hair=1, face="yell"), 1, "io"), (dict(SIT, tool_ang=110, reach=13, lean=6, hair=.9), 1)]})


# ----------------------------------------------------------- MARIA FLOR
def flor():
    A = {}
    A["idle"] = (8, True, [dict(FLOR, z=.3 + .3 * sin(i / 8 * 2 * pi), tail=40 + 22 * sin(i / 8 * 4 * pi), head=-2 + 2 * sin(i / 8 * 2 * pi - 1)) for i in range(8)])
    A["walk"] = (20, True, [dict(FLOR, z=2.8 * abs(sin(i / 8 * 2 * pi)), fl=44 * sin(i / 8 * 2 * pi), bl=-44 * sin(i / 8 * 2 * pi + .5), tail=24 + 14 * sin(i / 8 * 4 * pi), head=-4 * cos(i / 8 * 2 * pi), ears=14,
                                 sq=-.05 * abs(sin(i / 8 * 2 * pi))) for i in range(8)])
    A["bite"] = (20, False, tw(FLOR, [
        (dict(z=0, fl=-10, bl=20, sq=.12, ears=-10, tail=50), 1, "snap"),
        (dict(rot=8, z=3, fl=60, bl=-50, face="bite", ears=20, off=(5, 6), sq=-.1), 1, "lin"),
        (dict(rot=-6, z=5, fl=70, bl=-60, face="bite", ears=24, off=(9, 8), tail=10), 2, "out"),
        (dict(z=1, fl=20, bl=-10, off=(4, 0), sq=.06), 2, "io"), (dict(), 1)]))
    A["howl"] = (8, True, [dict(FLOR, sit=1, head=-34 - 6 * (i % 2), face="howl", tail=10 + 20 * (i % 2), z=.6 * (i % 2)) for i in range(4)])
    A["happy"] = (12, True, tw(FLOR, [(dict(tail=20, head=-6, sq=.1), 1, "out"), (dict(z=7, tail=70, fl=30, bl=-30, head=-10, sq=-.08), 2, "out"), (dict(z=6, tail=50, fl=20, bl=-20, head=-8), 2, "in"),
                                      (dict(tail=20, head=-6, sq=.1), 1)])[:-1])
    # --- quando é ela quem joga: bote, pulo, cambalhota e tonteira -----
    A["pounce"] = (20, False, tw(FLOR, [
        (dict(z=-2, fl=-24, bl=30, sq=.16, ears=-12, tail=56, head=6), 2, "snap"),
        (dict(rot=-16, z=7, fl=78, bl=-70, face="bite", ears=26, off=(4, 6), sq=-.12, tail=6), 2, "out"),
        (dict(rot=4, z=6, fl=74, bl=-64, face="bite", ears=26, off=(7, 6), tail=8), 3, "io"),
        (dict(rot=10, z=0, fl=30, bl=-20, off=(4, 0), sq=.12), 2, "io"), (dict(), 1)]))
    A["jump"] = (12, False, [dict(FLOR, **k) for k in (dict(z=-2, sq=.14, fl=-16, bl=20), dict(rot=-18, z=4, fl=60, bl=-56, ears=-8, tail=10), dict(rot=-6, z=5, fl=46, bl=-40, tail=30), dict(rot=8, z=4, fl=30, bl=-20, ears=26, tail=70), dict(rot=12, z=3, fl=44, bl=10, ears=30, tail=84))])
    A["roll"] = (24, False, [dict(FLOR, rot=k * 52, z=-1, off=(0, 5 - 5 * cos(k * 52 / 180 * pi)), fl=50, bl=-50, tail=70, sq=.06, face="happy") for k in range(7)] + [dict(FLOR)])
    A["hurt"] = (12, False, [dict(FLOR, **k) for k in (dict(rot=-14, z=2, fl=40, bl=26, head=-16, ears=-20, tail=80, face="ko"), dict(rot=-8, z=0, fl=26, bl=14, head=-10, ears=-14, tail=60, face="ko"), dict(rot=-3, z=0, fl=10, bl=6, head=-4, tail=40, face="ko"))])
    return A


# ---------------------------------------- ISIS MONTADA NA MARIA FLOR GIGANTE
def loba():
    """Cada quadro junta uma pose da loba (w) e uma da Isis (i)."""
    sit = dict(ISIS, ll=(66, -8), rl=(72, -2), la=(58, 86), ra=(46, 88), lean=6)
    hit = dict(ISIS, tool="two", ll=(66, -8), rl=(72, -2), hair=.9)

    def duo(ws, rs): return [dict(w=w, i=r) for w, r in zip(ws, rs)]
    A = {}
    c = [i / 8 * 2 * pi for i in range(8)]
    A["idle"] = (8, True, duo([dict(FLOR, z=.3 + .3 * sin(t), tail=40 + 22 * sin(t * 2), head=-2 + 2 * sin(t - 1)) for t in c],
                              [dict(sit, br=.6 * sin(t), hair=.2 + .05 * sin(t - 1), face="on") for t in c]))
    A["walk"] = (15, True, duo([dict(FLOR, z=2.8 * abs(sin(t)), fl=44 * sin(t), bl=-44 * sin(t + .5), tail=24 + 14 * sin(t * 2), head=-4 * cos(t), ears=14, sq=0) for t in c],
                               [dict(sit, br=.8 * sin(t * 2), head=3 * sin(t * 2), lean=10, hair=.9 + .2 * sin(t * 2 - 1), sway=-2 + sin(t), face="happy", phase=t) for t in c]))
    A["bite"] = (18, False, duo(tw(FLOR, [
        (dict(z=0, fl=-10, bl=20, ears=-10, tail=50, head=-10), 1, "snap"),
        (dict(rot=8, z=2, fl=50, bl=-40, face="bite", ears=20, off=(4, 1)), 1, "lin"),
        (dict(rot=-4, z=3, fl=60, bl=-50, face="bite", ears=24, off=(9, 2), tail=10), 2, "out"),
        (dict(z=1, fl=20, bl=-10, off=(4, 0), face="bite"), 2, "io"), (dict(), 1)]),
        tw(sit, [(dict(lean=-6, la=(20, 60)), 1, "snap"), (dict(lean=16, la=(100, 96), face="yell", hair=1.2), 3, "out"), (dict(lean=12, la=(96, 94), face="yell", hair=.8), 2, "io"), (dict(), 1)])))
    A["slam"] = (17, False, duo(tw(FLOR, [
        (dict(rot=-10, z=1, fl=20, bl=-8, ears=-8), 2, "out"),
        (dict(rot=-34, z=5, fl=74, bl=-30, ears=-14, tail=60, face="howl", head=-8), 2, "io"),
        (dict(rot=-36, z=6, fl=80, bl=-30, ears=-14, tail=66, face="howl", head=-10), 1, "in"),
        (dict(rot=12, z=0, fl=34, bl=-16, off=(6, 0), ears=26, face="bite", tail=0), 3, "out"),
        (dict(rot=6, z=0, fl=22, bl=-8, off=(3, 0), tail=20), 2, "io"), (dict(), 1)]),
        tw(hit, [(dict(tool_ang=236, reach=15, lean=0, face="mad"), 2, "in"), (dict(tool_ang=206, reach=19, lean=22, face="yell"), 3, "io"),
                 (dict(tool_ang=88, reach=24, lean=12, face="yell", hair=1.4), 3, "snap"), (dict(tool_ang=70, reach=20, lean=14, face="yell"), 2, "io"), (dict(tool_ang=120, reach=15, lean=6, face="happy"), 1)])))
    A["howl"] = (9, True, duo([dict(FLOR, sit=1, head=-34 - 6 * (i % 2), face="howl", tail=10 + 20 * (i % 2), z=.4 * (i % 2)) for i in range(6)],
                              [dict(sit, la=(150 + 8 * (i % 2), 172), ra=(120, 160 + 8 * (i % 2)), lean=-6, head=-8, face="yell", hair=.1) for i in range(6)]))
    A["jump"] = (12, False, duo([dict(FLOR, **k) for k in (dict(z=-1, fl=-16, bl=20), dict(rot=-18, z=3, fl=60, bl=-56, ears=-8, tail=10), dict(rot=-6, z=4, fl=46, bl=-40, tail=30), dict(rot=8, z=3, fl=30, bl=-20, ears=26, tail=70), dict(rot=12, z=2, fl=44, bl=10, ears=30, tail=84))],
                                [dict(sit, **k) for k in (dict(lean=14), dict(lean=14, face="yell", hair=.8), dict(la=(130, 160), face="happy", hair=.2), dict(la=(140, 166), face="yell", hair=-.5), dict(lean=2, face="yell", hair=-.6))]))
    A["hurt"] = (12, False, duo([dict(FLOR, **k) for k in (dict(rot=-14, z=1, fl=40, bl=26, head=-16, ears=-20, tail=80, face="ko"), dict(rot=-8, z=0, fl=26, bl=14, head=-10, ears=-14, tail=60, face="ko"), dict(rot=-3, z=0, fl=10, bl=6, head=-4, tail=40, face="ko"))],
                                [dict(sit, lean=-12 + 5 * k, la=(130 - 24 * k, 150), face="mad", hair=-.2) for k in range(3)]))
    A["happy"] = (11, True, duo([dict(FLOR, z=6 * abs(sin(t / 2)), tail=45 + 25 * sin(t * 2), head=-8, fl=24 * sin(t), bl=-24 * sin(t)) for t in c],
                                [dict(sit, la=(150 + 14 * sin(t * 2), 172), ra=(140 - 14 * sin(t * 2), 166), face="happy", hair=.3 * sin(t)) for t in c]))
    return A


# ---------------------------------------------------------------- ZUMBIS
def zumbi(run=False, big=False):
    Z = dict(ZUMBI)
    if big:
        Z.update(la=(14, 34), ra=(30, 100))
    A = {}
    A["idle"] = (7, True, [dict(Z, br=.7 + .7 * sin(t), head=2.5 + 2.5 * sin(t - .6), swing=3 + 3 * sin(t - 1), mouth=.5 + .3 * sin(t)) for t in [i / 8 * 2 * pi for i in range(8)]])
    f = []
    n = 8
    for i in range(n):
        t = i / n * 2 * pi
        r, l = legs(t, 40 if run else 22, 50 if run else 26)
        if big:
            f.append(dict(Z, rl=r, ll=l, lean=5, hip=(0, .6 - 2 * sin(t) ** 2), swing=5 * sin(t), la=(20 * sin(t), 30 + 10 * sin(t)), ra=(30, 100), prop=170 + 6 * sin(t)))
        else:
            f.append(dict(Z, rl=r, ll=l, lean=16 if run else 8, hip=(0, .6 - 2 * sin(t) ** 2), swing=8 * sin(t), head=4 * sin(t), la=(74 + 8 * sin(t), 86), ra=(62 - 8 * sin(t), 80), mouth=.4 + .3 * abs(sin(t))))
    A["walk"] = (16 if run else 9, True, f)
    if big:
        A["windup"] = (8, True, [dict(Z, lean=-14, la=(-30, 30), ra=(190, 200), prop=212 + k, face="mad", mouth=.8, hip=(-4, 0), ll=(18, 4), rl=(-14, -24), br=k * .2) for k in (0, 6)])
        A["attack"] = (18, False, tw(Z, [
            (dict(lean=-10, ra=(170, 180), la=(-26, 26), prop=190, face="mad", mouth=1, hip=(-2, 0), ll=(20, 4), rl=(-16, -26)), 1, "snap"),
            (dict(lean=30, ra=(74, 66), la=(-40, 0), prop=56, face="mad", mouth=1, ll=(38, 2), rl=(-30, -46), hip=(9, -4)), 2, "lin"),
            (dict(lean=28, ra=(72, 64), la=(-36, 0), prop=58, face="mad", mouth=.8, ll=(38, 2), rl=(-30, -46), hip=(9, -4)), 3, "io"),
            (dict(lean=10, ra=(50, 90), la=(0, 20), prop=130, mouth=.4, hip=(3, 0)), 1)]))
    else:
        A["windup"] = (10, True, [dict(Z, lean=-16, la=(120 + k, 150), ra=(110 + k, 140), face="mad", mouth=1, hip=(-4, -1), ll=(20, 4), rl=(-14, -26)) for k in (0, 10)])
        A["attack"] = (18, False, tw(Z, [
            (dict(lean=4, la=(110, 120), ra=(100, 112), face="mad", mouth=1, hip=(2, 0), ll=(26, 4), rl=(-20, -32)), 1, "snap"),
            (dict(lean=36, la=(78, 60), ra=(66, 50), face="mad", mouth=.2, hip=(12, -2), ll=(46, 0), rl=(-40, -54)), 2, "lin"),
            (dict(lean=30, la=(74, 60), ra=(62, 50), mouth=.3, hip=(10, -2), ll=(40, 0), rl=(-34, -46)), 3, "io"),
            (dict(lean=12, hip=(4, 0), mouth=.4), 1)]))
    ko = dict(face="ko", mouth=1)
    A["hurt"] = (16, False, tw(Z, [
        (dict(ko, lean=-28, head=-14, la=(104, 134), ra=(94, 124), hip=(-5, 0), ll=(18, 2), rl=(-10, -22), swing=-22, prop=200), 2, "out"),
        (dict(ko, lean=-12, la=(60, 90), ra=(50, 80), mouth=.7, swing=-10, prop=180), 1)]))
    A["hurt2"] = (16, False, tw(Z, [
        (dict(ko, lean=30, head=16, la=(20, 40), ra=(10, 30), hip=(-3, -3), ll=(30, -20), rl=(6, -34), swing=14, prop=150), 2, "out"),
        (dict(ko, lean=16, head=8, la=(40, 60), ra=(30, 50), mouth=.7, hip=(-1, -1), prop=160), 1)]))
    A["fly"] = (9, True, [J(Z, ko, rot=-50, la=(140, 160), ra=(120, 150), ll=(40, 10), rl=(10, -30), prop=230, off=(0, 6)), J(Z, ko, rot=-80, la=(150, 165), ra=(130, 155), ll=(20, 0), rl=(40, 0), prop=240, off=(0, 4))])
    A["down"] = (4, False, [J(Z, ko, rot=-88, lean=0, off=(4, -6 if not big else -2), la=(150, 170), ra=(120, 150), mouth=.8, ll=(8, 0), rl=(24, -10), prop=260)])
    A["wake"] = (10, False, tw(Z, [(dict(ko, hip=(0, -7), lean=30, ll=(64, -30), rl=(-10, -74), la=(30, 20), ra=(20, 20), mouth=.5, prop=150), 2, "io"), (dict(hip=(0, -2), lean=14, ll=(30, -12), rl=(-8, -30)), 1)]))
    # --- jeitos de ser derrotado ---------------------------------------
    A["melt"] = (9, False, [J(Z, ko, sq=s, la=(40 + s * 60, 60), ra=(30 + s * 60, 50), lean=6 - s * 6, mouth=1 - s * .5) for s in (.16, .36, .56, .74, .88)])
    A["splat"] = (8, False, [J(Z, ko, turn=150, lean=0, la=(150, 150), ra=(-150, -150), ll=(40, 30), rl=(-40, -30), hip=(0, 4), sq=-.06),
                             J(Z, ko, turn=150, lean=0, la=(120, 100), ra=(-120, -100), ll=(30, 10), rl=(-30, -10), hip=(0, 2))])
    A["dance"] = (10, True, [dict(Z, face="happy", mouth=1, lean=0, hip=(3 * sin(t), 2 * abs(sin(t))), la=(150 + 30 * sin(t), 170), ra=(150 - 30 * sin(t), 170), swing=14 * sin(t), turn=16 * sin(t),
                                  ll=(20 * max(sin(t), 0), -30 * max(sin(t), 0)), rl=(20 * max(-sin(t), 0) - 8, -30 * max(-sin(t), 0) - 12), prop=200) for t in [i / 8 * 2 * pi for i in range(8)]])
    A["puff"] = (8, True, [J(Z, ko, mouth=.2, lean=-4, la=(100 + k, 110), ra=(90 - k, 100), ll=(30 + k, 20), rl=(-30 - k, -20), sq=-.04, br=3) for k in (0, 8)])
    cu = dict(cured=True, face="happy", lean=0, mouth=1, prop=190)
    A["cured"] = (12, True, tw(Z, [
        (dict(cu, hip=(0, -2), la=(110, 150), ra=(120, 160), ll=(26, -22), rl=(8, -36), sq=.08), 2, "out"),
        (dict(cu, hip=(0, 8), la=(150, 176), ra=(160, 178), ll=(30, -30), rl=(-10, -48), sq=-.08), 2, "out"),
        (dict(cu, hip=(0, 5), la=(150, 176), ra=(150, 178), ll=(16, -8), rl=(-10, -26)), 2, "in"),
        (dict(cu, hip=(0, -2), la=(110, 150), ra=(120, 160), ll=(26, -22), rl=(8, -36), sq=.08), 1)])[:-1])
    f = []
    for i in range(8):
        t = i / 8 * 2 * pi
        r, l = legs(t, 46, 70)
        f.append(J(Z, cu, rl=r, ll=l, lean=18, hip=(0, 2.6 * abs(sin(t))), la=(150 + 16 * sin(t), 170), ra=(150 - 16 * sin(t), 170), swing=6 * sin(t)))
    A["crun"] = (18, True, f)
    return A


def bolinha():
    B = BOLA
    W = [dict(B, leg=38 * sin(i / 8 * 2 * pi), z=3 * abs(sin(i / 8 * 2 * pi)), sq=.12 * cos(i / 8 * 4 * pi), lean=6) for i in range(8)]
    return {"idle": (8, True, [dict(B, sq=.06 + .06 * sin(i / 6 * 2 * pi)) for i in range(6)]), "walk": (17, True, W),
            "windup": (10, True, [dict(B, sq=.26, face="mad", mouth=.2, lean=-10), dict(B, sq=.3, face="mad", mouth=.2, lean=-12)]),
            "attack": (16, False, tw(B, [(dict(sq=.3, face="mad", lean=-14), 1, "snap"), (dict(sq=-.2, z=7, face="mad", mouth=1, lean=30, leg=40, off=(6, 0)), 2, "lin"),
                                          (dict(sq=-.1, z=8, face="mad", mouth=1, lean=36, leg=40, off=(10, 0)), 1, "lin"), (dict(sq=.22, off=(8, 0), mouth=.6), 2, "out"), (dict(sq=.05, off=(3, 0)), 1)])),
            "hurt": (14, False, tw(B, [(dict(sq=-.16, face="ko", mouth=1, lean=-26), 2, "out"), (dict(sq=.1, face="ko", lean=-10), 1)])),
            "fly": (12, True, [dict(B, rot=-60 - i * 90, face="ko", mouth=1, leg=40 - i * 30, off=(0, 4)) for i in range(4)]),
            "down": (4, False, [dict(B, sq=.52, face="ko", z=-6, leg=70)]), "wake": (8, False, [dict(B, sq=.3, face="blink", z=-2), dict(B, sq=.12, face="blink")]),
            "melt": (9, False, [dict(B, sq=s, face="ko", z=-s * 8, leg=70) for s in (.3, .5, .66, .8, .9)]),
            "dance": (10, True, [dict(B, face="blink", sq=.1 * sin(i / 6 * 4 * pi), lean=14 * sin(i / 6 * 2 * pi), z=2 * abs(sin(i / 6 * 2 * pi)), leg=30 * sin(i / 6 * 2 * pi)) for i in range(6)]),
            "puff": (8, True, [dict(B, face="ko", sq=-.12 - k, leg=50) for k in (0, .04)])}
