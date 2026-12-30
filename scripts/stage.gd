class_name Stage
extends RefCounted
## Dados da fase 1: os lugares do parque, as ondas, as peças de subir, as tarefas e as falas.

const WIDTH := 19250.0
const VIEW_W := 320.0
## Lugares da fase: [começo, nome, cor que tinge o fundo distante, tema]. O tema escolhe os objetos do trilho,
## as partículas e o evento de cenário: 0 carrossel, 1 calda, 2 espelhos, 3 torre.
const ZONES := [[0.0, "PARQUE LUA DOCE", Color(1, 1, 1), 0], [940.0, "BASTIDORES DO CARROSSEL", Color(1, 1, 1), 0], [2500.0, "TRILHO DESGOVERNADO", Color(1, 1, 1), 0],
	[10900.0, "TORRE DA CALDA DE MENTA", Color(0.62, 1.0, 0.82), 1], [11640.0, "VOO DE BALÃO", Color(0.62, 1.0, 0.82), 1],
	[12650.0, "TÚNEL DOS ESPELHOS", Color(0.7, 0.85, 1.25), 2], [14300.0, "ACHADOS E PERDIDOS", Color(1.1, 0.85, 0.9), 2],
	[14850.0, "TREM FANTASMA", Color(0.9, 0.75, 1.2), 3], [17050.0, "TORRE DO PARQUE", Color(1.2, 0.8, 1.05), 3],
	[17600.0, "CORAÇÃO DA MÁQUINA", Color(1.2, 0.8, 1.05), 3], [18150.0, "PORTÃO AO AMANHECER", Color(1.2, 0.8, 1.05), 3]]
## O capanga de cada tema.
const BOSSES := ["manivela", "canudo", "reflexo", "barao"]
## Paredes da fase, da esquerda para a direita, uma a cada 550 unidades. No meio, o trilho repete três peças.
const WALLS_IN := ["parede_p0", "parede_p1", "parede0", "parede1", "parede_t0"]
const WALLS_RIDE := ["parede_t1", "parede_t3", "parede_t2"]
const WALLS_OUT := ["parede_t4", "poco", "parede_v0", "parede_v1", "parede_e0", "parede_e1", "parede_e2", "parede_a0", "", "", "", "", "", "coracao", "parede_m0", "parede_p0"]
const TILES := 35
## Trechos com cena própria: onde o cavalinho espera, onde o trilho acaba, a câmera do poço e o topo dele.
const RIDE_X := 2400.0
const RIDE_END := 10640.0
const SHAFT_CAM := 11115.0
const SHAFT_TOP := 408.0
const FLIGHT_END := 12395.0
## Câmera no elevador da torre, no coração da máquina e no portão ao amanhecer. As peças vazias da parede são do
## trem e do elevador, que desenham o próprio cenário.
const TOWER := 17060.0
const HEART := 17715.0
const DAWN := 18170.0
const DAWN_END := 18740.0
## Quanto do céu aberto aparece em cada ponto: [x, 0 a 1], ligado em linha reta de um ponto ao outro.
const OPEN_SKY := [[0.0, 1.0], [640.0, 1.0], [1080.0, 0.0], [2330.0, 0.0], [2660.0, 1.0], [10620.0, 1.0], [10900.0, 0.0], [11500.0, 0.0], [11560.0, 1.0], [12480.0, 1.0], [12720.0, 0.0], [14060.0, 0.0], [14300.0, 1.0]]

static func wall_name(i: int) -> String:
	if i < WALLS_IN.size():
		return WALLS_IN[i]
	var last := i - (TILES - WALLS_OUT.size())
	return WALLS_OUT[last] if last >= 0 else WALLS_RIDE[i % WALLS_RIDE.size()]

static func open_sky(x: float) -> float:
	for i in range(1, OPEN_SKY.size()):
		if x < OPEN_SKY[i][0]:
			return remap(maxf(x, OPEN_SKY[i - 1][0]), OPEN_SKY[i - 1][0], OPEN_SKY[i][0], OPEN_SKY[i - 1][1], OPEN_SKY[i][1])
	return OPEN_SKY[-1][1]

static func place_of(cam: float) -> int:
	var z := 0
	for i in ZONES.size():
		if cam + VIEW_W * 0.5 >= float(ZONES[i][0]):
			z = i
	return z

## Tema de um ponto da fase (pela posição da câmera).
static func zone_of(cam: float) -> int:
	return ZONES[place_of(cam)][3]

## Cada trava segura a câmera em "cam" e solta os grupos em ordem; "talk" abre uma conversa antes.
## Entrada de inimigo: [tipo, lado, z]. Lado: "D" direita, "E" esquerda, "T" cai do teto.
const WAVES := [
	# --- 1. portão e feira ---
	{"cam": 40.0, "groups": [
		[["bocejo", "D", 16.0], ["mordeficha", "D", 38.0], ["bolinha", "T", 28.0]],
		[["rodinha", "D", 12.0], ["pisca", "E", 40.0]]]},
	{"cam": 640.0, "groups": [
		[["pipoca", "T", 12.0], ["pipoca", "T", 30.0], ["pipoca", "T", 44.0], ["caramelo", "D", 26.0]],
		[["gelado", "D", 30.0], ["rodinha", "E", 14.0], ["algodao", "D", 24.0]]]},
	# --- 2. bastidores do carrossel ---
	{"cam": 1190.0, "talk": [
		[0, "ISIS", "MORCEGOMAS! SOBE NO ANDAIME E BATE!"],
		[1, "MARIA FLOR", "AU! (A SOMBRA MOSTRA ONDE ELES ESTÃO.)"]],
		"groups": [
		[["morcegoma", "T", 14.0], ["morcegoma", "T", 40.0], ["rodaranha", "D", 28.0]]]},
	{"cam": 1880.0, "talk": [
		[1, "MARIA FLOR", "GRRR! (CHEIRO DE GRAXA: É A DONA MANIVELA!)"],
		[0, "ISIS", "A ESTRELA DELA! É DO CHAVEIRO DA MAMÃE!"]],
		"groups": [
		[["manivela", "D", 28.0]]]},
	# --- 3. trilho desgovernado: ver CenaTrilho --- 4. torre da calda: ver CenaPoco
	{"cam": 11115.0, "after": "poco", "talk": [
		[1, "MARIA FLOR", "AU AU! (O CAPITÃO CANUDO MANDA NA CALDA!)"],
		[0, "ISIS", "QUANDO A CALDA SUBIR, SOBE NOS PUDINS!"]],
		"groups": [
		[["canudo", "T", 28.0]]]},
	# --- túnel dos espelhos: "hold" segura a onda até a cena terminar a parte dela ---
	{"cam": 12720.0, "hold": "disfarce", "talk": [
		[1, "MARIA FLOR", "SNIF... AU! (TEM ZUMBI FINGINDO SER ENFEITE!)"],
		[0, "ISIS", "OLHA NO ESPELHO: ELE MOSTRA A VERDADE!"]],
		"groups": [
		[["morcegoma", "T", 28.0]]]},
	{"cam": 13330.0, "after": "espelho", "talk": [
		[0, "ISIS", "FLOR! EU VIM PARAR DENTRO DO ESPELHO!"],
		[1, "MARIA FLOR", "AU AU! (CALMA! AGORA QUEM LUTA SOU EU!)"]],
		"groups": [
		[["pipoca", "D", 14.0], ["pipoca", "D", 38.0], ["bolinha", "E", 26.0]],
		[["suspiro", "D", 26.0], ["rodinha", "E", 20.0]]]},
	{"cam": 13960.0, "talk": [
		[0, "ISIS", "É A MADAME REFLEXO! ELA IMITA TUDO!"],
		[1, "MARIA FLOR", "GRRR! (ENTÃO EU MUDO DE GOLPE TODA HORA!)"]],
		"groups": [
		[["reflexo", "D", 28.0]]]},
	# --- achados e perdidos ---
	{"cam": 14420.0, "hold": "caixinha", "talk": [
		[0, "ISIS", "QUE SUSTO, NÉ? DEIXA EU PÔR UM CURATIVO."],
		[1, "MARIA FLOR", "AU! (OLHA! A CAIXINHA DE MÚSICA DA MAMÃE!)"],
		[0, "ISIS", "FALTAM TRÊS PEÇAS. VAMOS MONTAR!"]],
		"groups": []},
	# --- torre do parque: o elevador e o topo ficam no mesmo lugar (ver CenaTorre) ---
	{"cam": TOWER, "after": "trem", "hold": "elevador", "talk": [
		[1, "MARIA FLOR", "AUUU! (O ÚLTIMO CHEIRO VEM LÁ DE CIMA!)"],
		[0, "ISIS", "ESTE ELEVADOR É UMA GANGORRA!"]],
		"groups": []},
	{"cam": TOWER, "after": "elevador", "talk": [
		[0, "ISIS", "BARÃO ALGODÃO! DESCE DESSA NUVEM!"],
		[1, "MARIA FLOR", "GRRR... AU! (ENTÃO A GENTE ESTOURA ELA!)"]],
		"groups": [
		[["barao", "T", 28.0]]]},
	# --- coração da máquina: ver CenaCoracao ---
	{"cam": HEART, "after": "virada", "hold": "coracao", "talk": [
		[0, "ISIS", "O PARQUE INTEIRO ERA A MÁQUINA!"],
		[1, "MARIA FLOR", "AU! (ME DÁ AS FRUTAS. VOU CRESCER!)"]],
		"groups": []},
	# --- portão ao amanhecer: ver CenaManha ---
	{"cam": DAWN_END, "after": "coracao", "hold": "amanhecer", "groups": []},
]

## Caixas de brindes: [x, z, item]. "maca" cura; os outros são brinquedos; "sorte" sorteia um brinquedo.
const PROPS := [[250.0, 49.0, "vacina"], [490.0, 48.0, "lapis"], [860.0, 49.0, "maca"], [905.0, 48.0, "pato"], [1160.0, 49.0, "agua"], [1255.0, 48.0, "maca"],
	[1465.0, 49.0, "bolhas"], [1685.0, 48.0, "vacina"], [1850.0, 49.0, "maca"], [1980.0, 48.0, "sorte"], [2160.0, 49.0, "maca"], [2300.0, 48.0, "sorte"],
	[11214.0, 9.0, "maca"], [12660.0, 48.0, "maca"], [12740.0, 49.0, "agua"], [13060.0, 48.0, "maca"], [13290.0, 49.0, "sorte"], [13950.0, 48.0, "maca"], [14330.0, 48.0, "maca"]]

## Peças de subir: [tipo, x, z, altura do pé]. As que se mexem levam o vaivém: [eixo, tamanho, segundos por volta].
const PLATS := [
	["andaime", 1330.0, 30.0, 0.0], ["caixote", 1286.0, 32.0, 0.0], ["engrenagem", 1500.0, 26.0, 56.0, ["y", 22.0, 5.0]], ["caixote", 1620.0, 32.0, 0.0],
	["andaime", 1720.0, 30.0, 0.0], ["engrenagem", 1836.0, 28.0, 60.0, ["x", 14.0, 6.0]],
	["caixote", 14440.0, 32.0, 0.0], ["andaime", 14482.0, 30.0, 0.0], ["balcao", 14658.0, 31.0, 0.0]]

## Tarefas: [conjunto, tipo, x, z, altura, peça de PLATS que a carrega (opcional)]. A câmera não deixa para trás a que ainda falta.
const TASKS := [["carrossel", "alavanca", 1385.0, 44.0, 36.0], ["carrossel", "alavanca", 1531.0, 42.0, 0.0, 2], ["carrossel", "alavanca", 1775.0, 44.0, 36.0]]
const GOALS := {
	"carrossel": ["PUXE AS 3 ALAVANCAS", "ENGRENAGENS TRAVADAS! A DONA MANIVELA VEM AÍ!"],
	"poco": ["FECHE AS 3 VÁLVULAS", "VÁLVULAS FECHADAS! A TAMPA DO TOPO ABRIU!"],
	"disfarce": ["ACHE OS ZUMBIS PELO ESPELHO", ""], "espelho": ["QUEBRE O ESPELHO DO CONTRA", ""], "caixinha": ["JUNTE AS 3 PEÇAS", ""],
	"elevador": ["SUBA OS 4 ANDARES", ""], "corda": ["PROTEJA A CAIXINHA", ""], "engate": ["SOLTE O ENGATE", "TCHAU, HORDA!"]}
const COINS_FOR_LIFE := 50
## Fileiras de moedas: [x, z, altura, quantas, passo, arco]. O arco levanta o meio da fileira.
const COINS := [[180.0, 20.0, 0.0, 5, 18.0, 0.0], [405.0, 26.0, 0.0, 4, 20.0, 34.0], [600.0, 14.0, 0.0, 5, 18.0, 30.0], [750.0, 34.0, 0.0, 4, 20.0, 0.0],
	[1025.0, 26.0, 0.0, 5, 20.0, 30.0], [1345.0, 38.0, 36.0, 4, 22.0, 0.0], [1512.0, 36.0, 62.0, 3, 18.0, 0.0], [1660.0, 16.0, 0.0, 5, 18.0, 30.0], [1735.0, 38.0, 36.0, 4, 22.0, 0.0],
	[1850.0, 38.0, 80.0, 2, 18.0, 0.0], [2230.0, 26.0, 0.0, 6, 20.0, 0.0], [13150.0, 20.0, 0.0, 5, 20.0, 0.0], [18330.0, 22.0, 0.0, 6, 20.0, 30.0], [18560.0, 34.0, 0.0, 6, 20.0, 30.0]]
## Estrelas de luz: a trilha que a mamãe deixou. [x, z, altura]
const STARS := [[1862.0, 38.0, 100.0]]
const LANTERN := [556.0, 48.0]

## Falas: [retrato, nome, texto]. Retratos: 0 Isis, 1 Maria Flor, 2 alto-falante.
const INTRO := [
	[2, "ALTO-FALANTE", "A MÁQUINA PRENDEU O PARQUE NO SONHO!"],
	[0, "ISIS", "A MAMÃE FOI CONSERTAR E NÃO VOLTOU. VAMOS!"],
	[1, "MARIA FLOR", "AU AU! (O CHEIRO DELA ENTRA PELO PORTÃO!)"],
	[0, "ISIS", "FLOR, VOCÊ FALOU! VAMOS PELO PORTÃO!"],
]
const ALEGRIA := [
	"ISIS: O CARROSSEL ACENDEU!",
	"ISIS: A CALDA FICOU LIMPA!",
	"ISIS: OLHA! O VIDRO BRILHOU!",
	"ISIS: LUZES NO TELHADO!",
]
const ENDING := [
	[0, "ISIS", "A ESTRELA DA MAMÃE LIBERTOU O PARQUE!"],
	[1, "MARIA FLOR", "AU? (QUEM PEGOU MINHA SOMBRA?)"],
	[0, "ISIS", "PEGADAS NO BOSQUE! AGORA EU CUIDO DE VOCÊ."],
]
const LANTERN_TALK := [
	[1, "MARIA FLOR", "SNIF SNIF... AU! (ESSA LANTERNA É DA MAMÃE!)"],
	[0, "ISIS", "ELA ACENDEU PARA NÓS. VAMOS SEGUIR A LUZ!"],
]
const STAR_TALK := [
	[0, "ISIS", "UMA ESTRELA DE LUZ! A MAMÃE DESENHA ASSIM."],
	[1, "MARIA FLOR", "AU! (JUNTAS, ELAS MOSTRAM O CAMINHO.)"],
]
const FLIGHT_TALK := [
	[0, "ISIS", "OLHA O PARQUE! E AQUELA LUZ NA TORRE..."],
	[1, "MARIA FLOR", "AU! (É A LANTERNA DA MAMÃE!)"],
]
const SONG_TALK := [
	[0, "ISIS", "É A MÚSICA QUE A MAMÃE CANTA!"],
	[1, "MARIA FLOR", "AU! (E OS CANOS RESPONDERAM. ELA ESCUTOU?)"],
]
## Estrelas de luz da fase: bastidores, trilho, torre da calda e voo.
## IDs históricos das quatro estrelas físicas. Os demais só existem em perfis antigos.
const STAR_IDS := [3,6,9,10]
const STAR_TOTAL := 4

static func campaign_stars() -> int:
	var count:=0
	for id in STAR_IDS:
		if id in Save.data.luzes:
			count+=1
	return count
