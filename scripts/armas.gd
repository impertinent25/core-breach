class_name Armas
extends RefCounted
## Armas da loja para o golpe médio e o forte: nome, preço, combos e os golpes de cada uma.
## Os sprites saem de tools/armas.py e tools/anims32.py; os efeitos soltos, de tools/armas32.py e scripts/magias.gd.

const ORDER := ["martelo", "patas", "sombrinha", "foice", "corda", "varinha", "guitarra"]

## combos: [botões, nome], com M para o golpe médio e F para o forte. burst: o que o especial solta no fim.
const INFO := {
	"martelo": {"name": "SOCO E MARTELO", "price": 0, "text": "O DE SEMPRE: CADA COMBO SAI DIFERENTE.", "burst": "",
		"combos": [["MMMM", "SOCOS E CHUTES SORTEADOS"], ["F", "MARTELADA"], ["MF", "MARTELO PARA CIMA"], ["FFF", "GIRO DO MARTELO"]]},
	"patas": {"name": "PATAS DE MONSTRO", "price": 60, "text": "AS MAIS RÁPIDAS! ARRANHAM SEM PARAR.", "burst": "garras",
		"combos": [["MMM", "ARRANHA, ARRANHA, BOTE"], ["F", "PATADA QUE JOGA PARA O ALTO"], ["MF", "SALTO DO MONSTRO"], ["MMF", "FURACÃO DE GARRAS"], ["FF", "ATAQUE DE CÓCEGAS"]]},
	"corda": {"name": "CORDA FANTASMA", "price": 90, "text": "ESTALA DE LONGE E PUXA OS ZUMBIS.", "burst": "fantasmas",
		"combos": [["MMM", "CHICOTE E MOLINETE"], ["F", "LAÇO QUE PUXA"], ["MF", "PULAR CORDA: O CHÃO TREME"], ["MMF", "HELICÓPTERO"], ["FF", "FANTASMA QUE SOBE"]]},
	"sombrinha": {"name": "SOMBRINHA MORCEGO", "price": 110, "text": "ESPETA, VIRA ESCUDO E SOLTA MORCEGOS.", "burst": "enxame",
		"combos": [["MMM", "ESPETADA TRIPLA"], ["F", "ABRE E SOPRA TODO MUNDO"], ["MF", "VOO RODOPIANDO"], ["MMF", "ESCUDO QUE EMPURRA"], ["FF", "POUSO DE MORCEGO"]]},
	"foice": {"name": "FOICE DE LUA", "price": 130, "text": "LARGA E FORTE. CORTA LUAS NO AR.", "burst": "luas",
		"combos": [["MMM", "VARRIDAS E PIÃO"], ["F", "LUA VOADORA"], ["MF", "COLHEITA: PUXA A FILA"], ["MMF", "RODA GIGANTE"], ["FF", "SALTO COM VARA"]]},
	"guitarra": {"name": "GUITARRA DE OSSO", "price": 150, "text": "PESADA E BARULHENTA. ROCK DE CAVEIRA!", "burst": "show",
		"combos": [["MMM", "PANCADAS DO ROCK"], ["F", "ACORDE QUE EMPURRA"], ["MF", "SOLO DE JOELHOS"], ["MMF", "MOINHO E ACORDE DUPLO"], ["FF", "FIM DO SHOW"]]},
	"varinha": {"name": "VARINHA DE ABÓBORA", "price": 170, "text": "MÁGICA DE LONGE, COM ABÓBORAS.", "burst": "chuva",
		"combos": [["MMM", "FAÍSCAS E LEQUE"], ["F", "ABÓBORA QUE EXPLODE"], ["MF", "RODA DE ABÓBORAS"], ["MMF", "CHUVA DE ABÓBORAS"], ["FF", "CARONA ASSOMBRADA"]]},
}

## Além dos campos de Player.MOVES: cast [[quadro, efeito]], then [quadro, campos que mudam dali em diante],
## rehit (de quanto em quanto tempo acerta de novo), roam (anda durante o golpe), safe (segundos sem levar dano),
## pull (puxa para perto), stun (deixa tonto) e shield (apaga tiro de inimigo).
const MOVES := {
	"patas": {
		"x1": {"anim": "pt_x1", "from": 1, "to": 3, "cancel": 3, "reach": 38.0, "top": 46.0, "tall": 40.0, "dmg": 1, "knock": 34.0, "lift": 0.0, "step": 46.0, "sound": "corte", "swing": "vento", "cast": [[1, "garra"]], "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "pt_x2", "from": 1, "to": 3, "cancel": 3, "reach": 40.0, "top": 46.0, "tall": 40.0, "dmg": 1, "knock": 34.0, "lift": 0.0, "step": 46.0, "sound": "corte", "swing": "vento", "cast": [[1, "garra"]], "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "pt_x3", "from": 2, "to": 4, "cancel": 5, "reach": 44.0, "top": 56.0, "tall": 56.0, "dmg": 3, "knock": 130.0, "lift": 110.0, "step": 60.0, "z_tol": 13.0, "sound": "corte", "swing": "vento_forte", "kill": "apart", "cast": [[2, "garra"]], "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "pt_f1", "from": 2, "to": 5, "cancel": 6, "reach": 38.0, "top": 78.0, "tall": 78.0, "dmg": 3, "knock": 26.0, "lift": 300.0, "step": 36.0, "z_tol": 13.0, "sound": "corte", "swing": "vento_forte", "heavy": true, "jump_cancel": true, "cast": [[2, "garra_alta"]], "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "pt_f2", "from": 2, "to": 7, "cancel": 8, "lunge": 2, "reach": 40.0, "top": 50.0, "tall": 50.0, "dmg": 3, "knock": 190.0, "lift": 130.0, "step": 270.0, "z_tol": 14.0, "safe": 0.25, "sound": "final", "swing": "latido", "heavy": true, "kill": "splat", "next": {"s": "f4", "m": "x1"}},
		"f3": {"anim": "pt_f3", "from": 2, "to": 13, "cancel": 14, "reach": 44.0, "around": true, "dmg": 1, "knock": 24.0, "lift": 40.0, "step": 20.0, "roam": 74.0, "z_tol": 20.0, "rehit": 0.15, "sound": "corte", "swing": "lapis_giro", "then": [11, {"dmg": 2, "knock": 210.0, "lift": 160.0, "heavy": true, "kill": "apart"}], "next": {}},
		"f4": {"anim": "pt_f4", "from": 1, "to": 11, "cancel": 12, "reach": 42.0, "top": 50.0, "tall": 50.0, "dmg": 1, "knock": 8.0, "lift": 0.0, "step": 34.0, "z_tol": 14.0, "rehit": 0.11, "sound": "batida", "swing": "vento", "cast": [[2, "garra"], [5, "garra"], [9, "garra"]], "then": [9, {"dmg": 3, "knock": 250.0, "lift": 150.0, "heavy": true, "sound": "final", "kill": "dance"}], "next": {}},
		"pd": {"anim": "pt_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 32.0, "top": 28.0, "tall": 56.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "corte", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
		"pl": {"anim": "pt_pl", "from": 0, "to": 1, "cancel": 3, "reach": 44.0, "around": true, "dmg": 2, "knock": 110.0, "lift": 170.0, "step": 0.0, "z_tol": 22.0, "sound": "final", "swing": "explosao", "heavy": true, "kill": "flat", "next": {"m": "x1"}},
	},
	"sombrinha": {
		"x1": {"anim": "sb_x1", "from": 1, "to": 3, "cancel": 4, "reach": 58.0, "top": 44.0, "tall": 30.0, "dmg": 1, "knock": 60.0, "lift": 0.0, "step": 34.0, "sound": "batida", "swing": "vento", "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "sb_x2", "from": 1, "to": 3, "cancel": 4, "reach": 48.0, "top": 74.0, "tall": 66.0, "dmg": 2, "knock": 20.0, "lift": 130.0, "step": 28.0, "sound": "batida", "swing": "vento", "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "sb_x3", "from": 1, "to": 8, "cancel": 9, "reach": 60.0, "top": 60.0, "tall": 54.0, "dmg": 1, "knock": 14.0, "lift": 0.0, "step": 30.0, "z_tol": 11.0, "rehit": 0.08, "sound": "batida", "swing": "vento_forte", "then": [6, {"dmg": 2, "knock": 180.0, "lift": 90.0, "sound": "final", "kill": "balloon"}], "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "sb_f1", "from": 2, "to": 6, "cancel": 7, "reach": 60.0, "top": 66.0, "tall": 66.0, "dmg": 3, "knock": 260.0, "lift": 60.0, "step": 24.0, "z_tol": 22.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "shield": true, "kill": "balloon", "cast": [[3, "morcegos"]], "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "sb_f2", "from": 2, "to": 11, "cancel": 12, "reach": 42.0, "around": true, "dmg": 1, "knock": 26.0, "lift": 70.0, "step": 0.0, "roam": 82.0, "z_tol": 18.0, "rehit": 0.16, "safe": 0.45, "sound": "batida", "swing": "lapis_giro", "next": {"s": "f4", "m": "x1"}},
		"f3": {"anim": "sb_f3", "from": 2, "to": 12, "cancel": 12, "lunge": 2, "reach": 44.0, "top": 60.0, "tall": 60.0, "dmg": 1, "knock": 150.0, "lift": 0.0, "step": 150.0, "z_tol": 18.0, "rehit": 0.13, "safe": 0.45, "sound": "batida", "swing": "vento_forte", "shield": true, "then": [10, {"dmg": 3, "knock": 280.0, "lift": 150.0, "heavy": true, "sound": "final", "kill": "splat"}], "next": {}},
		"f4": {"anim": "sb_f4", "from": 5, "to": 8, "cancel": 9, "lunge": 2, "reach": 56.0, "top": 76.0, "tall": 78.0, "dmg": 4, "knock": 170.0, "lift": 180.0, "step": 70.0, "z_tol": 18.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "kill": "flat", "cast": [[6, "morcegos"]], "next": {}},
		"pd": {"anim": "sb_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 26.0, "top": 24.0, "tall": 60.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "batida", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
		"pl": {"anim": "sb_pl", "from": 0, "to": 2, "cancel": 4, "reach": 46.0, "around": true, "dmg": 2, "knock": 150.0, "lift": 160.0, "step": 0.0, "z_tol": 24.0, "sound": "final", "swing": "explosao", "heavy": true, "kill": "flat", "next": {"m": "x1"}},
	},
	"foice": {
		"x1": {"anim": "fc_x1", "from": 2, "to": 4, "cancel": 5, "reach": 60.0, "top": 60.0, "tall": 56.0, "dmg": 2, "knock": 60.0, "lift": 0.0, "step": 34.0, "z_tol": 15.0, "sound": "corte", "swing": "lapis", "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "fc_x2", "from": 1, "to": 3, "cancel": 4, "reach": 56.0, "top": 74.0, "tall": 70.0, "dmg": 2, "knock": 24.0, "lift": 110.0, "step": 28.0, "z_tol": 15.0, "sound": "corte", "swing": "lapis", "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "fc_x3", "from": 1, "to": 9, "cancel": 10, "reach": 56.0, "around": true, "dmg": 2, "knock": 150.0, "lift": 120.0, "step": 24.0, "z_tol": 20.0, "rehit": 0.2, "sound": "corte", "swing": "lapis_giro", "kill": "apart", "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "fc_f1", "from": 4, "to": 7, "cancel": 8, "reach": 58.0, "top": 76.0, "tall": 78.0, "dmg": 3, "knock": 80.0, "lift": 120.0, "step": 30.0, "z_tol": 15.0, "sound": "corte", "swing": "lapis_forte", "heavy": true, "kill": "apart", "cast": [[4, "corte"], [5, "lua"]], "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "fc_f2", "from": 1, "to": 5, "cancel": 7, "reach": 74.0, "top": 50.0, "tall": 48.0, "dmg": 2, "knock": 0.0, "lift": 0.0, "step": 0.0, "z_tol": 22.0, "pull": 34.0, "stun": 0.7, "sound": "corte", "swing": "lapis_forte", "heavy": true, "next": {"m": "x1", "s": "f4"}},
		"f3": {"anim": "fc_f3", "from": 2, "to": 14, "cancel": 15, "reach": 60.0, "around": true, "dmg": 1, "knock": 10.0, "lift": 30.0, "step": 10.0, "roam": 58.0, "z_tol": 24.0, "rehit": 0.17, "sound": "corte", "swing": "lapis_giro", "then": [12, {"dmg": 3, "knock": 260.0, "lift": 160.0, "heavy": true, "sound": "final", "kill": "apart"}], "next": {}},
		"f4": {"anim": "fc_f4", "from": 2, "to": 7, "cancel": 8, "lunge": 2, "reach": 50.0, "top": 60.0, "tall": 60.0, "dmg": 4, "knock": 250.0, "lift": 170.0, "step": 120.0, "z_tol": 15.0, "safe": 0.35, "sound": "final", "swing": "vento_forte", "heavy": true, "kill": "splat", "next": {}},
		"pd": {"anim": "fc_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 40.0, "top": 30.0, "tall": 60.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "corte", "swing": "lapis_forte", "heavy": true, "kill": "apart", "next": {}},
		"pl": {"anim": "fc_pl", "from": 0, "to": 1, "cancel": 3, "reach": 54.0, "around": true, "dmg": 2, "knock": 120.0, "lift": 180.0, "step": 0.0, "z_tol": 24.0, "sound": "final", "swing": "explosao", "heavy": true, "kill": "apart", "next": {"m": "x1"}},
	},
	"corda": {
		"x1": {"anim": "cd_x1", "from": 2, "to": 4, "cancel": 5, "reach": 72.0, "top": 46.0, "tall": 32.0, "dmg": 1, "knock": 50.0, "lift": 0.0, "step": 20.0, "z_tol": 11.0, "sound": "estalo", "swing": "vento", "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "cd_x2", "from": 2, "to": 4, "cancel": 5, "reach": 70.0, "top": 76.0, "tall": 74.0, "dmg": 2, "knock": 24.0, "lift": 100.0, "step": 20.0, "z_tol": 11.0, "sound": "estalo", "swing": "vento", "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "cd_x3", "from": 1, "to": 10, "cancel": 11, "reach": 50.0, "top": 66.0, "tall": 64.0, "dmg": 1, "knock": 10.0, "lift": 0.0, "step": 30.0, "z_tol": 13.0, "rehit": 0.13, "sound": "batida", "swing": "vento_forte", "then": [9, {"reach": 74.0, "dmg": 2, "knock": 190.0, "lift": 110.0, "sound": "estalo", "kill": "dance"}], "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "cd_f1", "from": 3, "to": 6, "cancel": 9, "reach": 80.0, "top": 50.0, "tall": 44.0, "dmg": 1, "knock": 0.0, "lift": 0.0, "step": 0.0, "z_tol": 16.0, "pull": 30.0, "stun": 0.9, "sound": "estalo", "swing": "ioio", "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "cd_f2", "from": 99, "to": 18, "cancel": 19, "step": 0.0, "roam": 46.0, "swing": "ioio", "cast": [[4, "pulo"], [10, "pulo"], [16, "pulo_forte"]], "next": {"m": "x1", "s": "f4"}},
		"f3": {"anim": "cd_f3", "from": 1, "to": 14, "cancel": 15, "reach": 66.0, "around": true, "dmg": 1, "knock": 20.0, "lift": 30.0, "step": 10.0, "roam": 70.0, "z_tol": 22.0, "rehit": 0.19, "sound": "batida", "swing": "lapis_giro", "then": [12, {"dmg": 3, "knock": 240.0, "lift": 150.0, "heavy": true, "sound": "estalo", "kill": "balloon"}], "next": {}},
		"f4": {"anim": "cd_f4", "from": 2, "to": 5, "cancel": 6, "reach": 46.0, "top": 88.0, "tall": 88.0, "dmg": 3, "knock": 20.0, "lift": 310.0, "step": 24.0, "z_tol": 14.0, "sound": "estalo", "swing": "vento_forte", "heavy": true, "jump_cancel": true, "kill": "balloon", "cast": [[3, "fantasma"]], "next": {"m": "x1"}},
		"pd": {"anim": "cd_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 34.0, "top": 28.0, "tall": 60.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "estalo", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
		"pl": {"anim": "cd_pl", "from": 0, "to": 1, "cancel": 3, "reach": 60.0, "around": true, "dmg": 2, "knock": 110.0, "lift": 180.0, "step": 0.0, "z_tol": 24.0, "sound": "final", "swing": "estalo", "heavy": true, "kill": "flat", "next": {"m": "x1"}},
	},
	"varinha": {
		"x1": {"anim": "vr_x1", "from": 1, "to": 2, "cancel": 3, "reach": 32.0, "dmg": 1, "knock": 50.0, "lift": 0.0, "step": 10.0, "sound": "batida", "swing": "magia", "cast": [[1, "magia"]], "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "vr_x2", "from": 1, "to": 2, "cancel": 3, "reach": 32.0, "top": 60.0, "tall": 56.0, "dmg": 1, "knock": 30.0, "lift": 90.0, "step": 10.0, "sound": "batida", "swing": "magia", "cast": [[1, "magia_alta"]], "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "vr_x3", "from": 1, "to": 4, "cancel": 6, "reach": 34.0, "around": true, "dmg": 1, "knock": 120.0, "lift": 0.0, "step": 0.0, "sound": "batida", "swing": "magia", "cast": [[3, "leque"]], "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "vr_f1", "from": 99, "to": 4, "cancel": 7, "step": 0.0, "swing": "vento_forte", "cast": [[4, "bomba"]], "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "vr_f2", "from": 99, "to": 11, "cancel": 12, "step": 0.0, "roam": 40.0, "swing": "magia_forte", "cast": [[4, "roda"]], "next": {"s": "f4", "m": "x1"}},
		"f3": {"anim": "vr_f3", "from": 99, "to": 8, "cancel": 10, "step": 0.0, "swing": "magia_forte", "cast": [[6, "chuva"]], "next": {}},
		"f4": {"anim": "vr_f4", "from": 99, "to": 6, "cancel": 8, "step": 0.0, "safe": 0.3, "swing": "magia_forte", "cast": [[3, "cara"]], "next": {}},
		"pd": {"anim": "vr_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 30.0, "top": 26.0, "tall": 56.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
		"pl": {"anim": "vr_pl", "from": 0, "to": 1, "cancel": 3, "reach": 46.0, "around": true, "dmg": 2, "knock": 120.0, "lift": 180.0, "step": 0.0, "z_tol": 24.0, "sound": "final", "swing": "explosao", "heavy": true, "kill": "flat", "cast": [[1, "roda_curta"]], "next": {"m": "x1"}},
	},
	"guitarra": {
		"x1": {"anim": "gt_x1", "from": 2, "to": 4, "cancel": 5, "reach": 54.0, "top": 54.0, "tall": 48.0, "dmg": 2, "knock": 80.0, "lift": 0.0, "step": 36.0, "z_tol": 13.0, "sound": "nota1", "swing": "vento", "next": {"m": "x2", "s": "f2"}},
		"x2": {"anim": "gt_x2", "from": 1, "to": 3, "cancel": 4, "reach": 50.0, "top": 76.0, "tall": 70.0, "dmg": 2, "knock": 24.0, "lift": 120.0, "step": 30.0, "z_tol": 13.0, "sound": "nota2", "swing": "vento", "next": {"m": "x3", "s": "f3"}},
		"x3": {"anim": "gt_x3", "from": 3, "to": 6, "cancel": 7, "reach": 52.0, "top": 76.0, "tall": 78.0, "dmg": 4, "knock": 130.0, "lift": 140.0, "step": 36.0, "z_tol": 15.0, "sound": "nota3", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {"m": "x1", "s": "f3"}},
		"f1": {"anim": "gt_f1", "from": 3, "to": 5, "cancel": 7, "reach": 34.0, "dmg": 2, "knock": 150.0, "lift": 0.0, "step": 0.0, "z_tol": 18.0, "sound": "batida", "swing": "acorde", "heavy": true, "cast": [[3, "acorde"]], "next": {"s": "f4", "m": "x1"}},
		"f2": {"anim": "gt_f2", "from": 1, "to": 10, "cancel": 11, "lunge": 1, "reach": 36.0, "around": true, "dmg": 1, "knock": 110.0, "lift": 80.0, "step": 135.0, "z_tol": 15.0, "rehit": 0.16, "safe": 0.4, "sound": "batida", "swing": "solo", "cast": [[2, "nota"], [5, "nota"], [8, "nota"]], "next": {"s": "f4", "m": "x1"}},
		"f3": {"anim": "gt_f3", "from": 2, "to": 11, "cancel": 14, "reach": 56.0, "around": true, "dmg": 1, "knock": 20.0, "lift": 40.0, "step": 10.0, "roam": 54.0, "z_tol": 22.0, "rehit": 0.16, "sound": "batida", "swing": "lapis_giro", "cast": [[11, "acordes"]], "next": {}},
		"f4": {"anim": "gt_f4", "from": 5, "to": 8, "cancel": 11, "lunge": 2, "reach": 52.0, "top": 82.0, "tall": 84.0, "dmg": 6, "knock": 150.0, "lift": 210.0, "step": 60.0, "z_tol": 18.0, "sound": "acorde", "swing": "vento_forte", "heavy": true, "kill": "flat", "cast": [[6, "tremor"]], "next": {}},
		"pd": {"anim": "gt_pd", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 32.0, "top": 28.0, "tall": 58.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "nota1", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
		"pl": {"anim": "gt_pl", "from": 0, "to": 1, "cancel": 3, "reach": 52.0, "around": true, "dmg": 3, "knock": 120.0, "lift": 190.0, "step": 0.0, "z_tol": 24.0, "sound": "nota3", "swing": "explosao", "heavy": true, "kill": "flat", "next": {"m": "x1"}},
	},
}
const PREFIX := {"patas": "pt", "sombrinha": "sb", "foice": "fc", "corda": "cd", "varinha": "vr", "guitarra": "gt"}
## O especial é igual para todas: gira com a arma, junta as frutas e solta a explosão com o toque da arma.
const SPIN := {"special": true, "spin": 1.15, "from": 0, "to": 7, "cancel": 999, "burst": 999, "reach": 56.0, "around": true, "dmg": 2, "knock": 60.0, "lift": 160.0, "step": 0.0, "z_tol": 40.0, "sound": "marreta", "swing": "energia", "heavy": true, "kill": "fruit", "next": {}}
const SHOUT := {"special": true, "from": 99, "to": 99, "cancel": 999, "burst": 3, "reach": 0.0, "dmg": 0, "knock": 0.0, "lift": 0.0, "step": 0.0, "swing": "", "heavy": true, "next": {}}

static func get_move(kind: String, id: String) -> Dictionary:
	if id == "sp" or id == "sf":
		return (SPIN if id == "sp" else SHOUT).merged({"anim": PREFIX[kind] + "_" + id})
	return MOVES[kind][id]
