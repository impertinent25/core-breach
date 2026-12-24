class_name Stage
extends RefCounted
## Dados da fase 1: quatro áreas do parque, cada uma com um capanga do Sorvetão.

const WIDTH := 5500.0
## Áreas da fase: [começo, nome, cor que tinge o fundo distante]. As paredes mudam junto (ver Game.WALLS).
const ZONES := [[0.0, "BASTIDORES DO CARROSSEL", Color(1, 1, 1)], [2200.0, "SALA DA CALDA DE MENTA", Color(0.62, 1.0, 0.82)],
	[3300.0, "ENTRADA DO TÚNEL DOS ESPELHOS", Color(0.7, 0.85, 1.25)], [4400.0, "TORRE DO PARQUE", Color(1.2, 0.8, 1.05)]]
## O capanga de cada área, na ordem das áreas.
const BOSSES := ["manivela", "canudo", "reflexo", "barao"]
const VIEW_W := 320.0

## Em que área fica um ponto da fase (pela posição da câmera).
static func zone_of(cam: float) -> int:
	var z := 0
	for i in ZONES.size():
		if cam + VIEW_W * 0.5 >= float(ZONES[i][0]):
			z = i
	return z

## Cada trava segura a câmera em "cam" e solta os grupos em ordem; "talk" abre uma conversa antes.
## Entrada de inimigo: [tipo, lado, z]. Lado: "D" direita, "E" esquerda, "T" cai do teto.
const WAVES := [
	# --- bastidores do carrossel ---
	{"cam": 40.0, "groups": [
		[["bocejo", "D", 16.0], ["bocejo", "D", 38.0], ["bolinha", "T", 28.0]],
		[["rodinha", "D", 12.0], ["bocejo", "E", 40.0], ["gelado", "D", 30.0]]]},
	{"cam": 900.0, "talk": [
		[0, "ISIS", "OLHA, MORCEGOMAS! ELES VOAM: PULA E BATE, OU ESPERA ELES DESCEREM."],
		[1, "MARIA FLOR", "AU! (A SOMBRA NO CHÃO MOSTRA ONDE ELES ESTÃO.)"]],
		"groups": [
		[["morcegoma", "T", 14.0], ["morcegoma", "T", 40.0], ["pirulito", "D", 28.0]],
		[["algodao", "D", 26.0], ["pipoca", "T", 12.0], ["pipoca", "T", 44.0]]]},
	{"cam": 1880.0, "talk": [
		[1, "MARIA FLOR", "GRRR! (CHEIRO DE GRAXA: É A DONA MANIVELA!)"],
		[0, "ISIS", "É ELA QUE MUDA AS ENGRENAGENS DE LUGAR. VAMOS CURAR!"]],
		"groups": [
		[["manivela", "D", 28.0]]]},
	# --- sala da calda de menta ---
	{"cam": 2270.0, "talk": [
		[1, "MARIA FLOR", "SNIF... AU? (A PEÇA DA MANIVELA TEM CHEIRO DE MENTA!)"],
		[0, "ISIS", "ENTÃO O PRÓXIMO ESTÁ NA SALA DA CALDA. OLHA OS GELADOS: ELES JOGAM DE LONGE!"]],
		"groups": [
		[["gelado", "D", 12.0], ["gelado", "D", 40.0], ["bocejo", "E", 26.0], ["pipoca", "T", 30.0]],
		[["morcegoma", "T", 12.0], ["morcegoma", "T", 44.0], ["chiclete", "D", 28.0]]]},
	{"cam": 2880.0, "talk": [
		[1, "MARIA FLOR", "AU AU! (O CAPITÃO CANUDO ESTÁ ENCHENDO A SALA DE CALDA!)"],
		[0, "ISIS", "SÃO TRÊS ESGUICHOS: DÁ PARA PULAR OU PASSAR NO MEIO."]],
		"groups": [
		[["canudo", "D", 28.0]]]},
	# --- entrada do túnel dos espelhos ---
	{"cam": 3370.0, "talk": [
		[1, "MARIA FLOR", "SNIF SNIF... (AGORA O CHEIRO É DE VIDRO LIMPO.)"],
		[0, "ISIS", "É A ENTRADA DO TÚNEL DOS ESPELHOS. AQUI TEM ZUMBI EM DOBRO!"]],
		"groups": [
		[["bocejo", "D", 10.0], ["bocejo", "E", 10.0], ["bocejo", "D", 42.0], ["bocejo", "E", 42.0], ["pirulito", "D", 26.0]],
		[["morcegoma", "T", 10.0], ["morcegoma", "T", 28.0], ["morcegoma", "T", 46.0], ["rodinha", "E", 26.0]]]},
	{"cam": 4000.0, "talk": [
		[0, "ISIS", "MADAME REFLEXO SOME E APARECE ATRÁS DA GENTE!"],
		[1, "MARIA FLOR", "AU! (EU AVISO DE QUE LADO ELA VEM.)"]],
		"groups": [
		[["reflexo", "D", 28.0]]]},
	# --- torre do parque ---
	{"cam": 4470.0, "talk": [
		[1, "MARIA FLOR", "SNIF... AUUU! (O ÚLTIMO CHEIRO VEM LÁ DE CIMA, DA TORRE!)"],
		[0, "ISIS", "FALTA SÓ UM CAPANGA. VAMOS SUBIR!"]],
		"groups": [
		[["morcegoma", "T", 12.0], ["morcegoma", "T", 28.0], ["morcegoma", "T", 44.0], ["pirulito", "D", 30.0]],
		[["chiclete", "D", 24.0], ["gelado", "E", 12.0], ["pipoca", "T", 40.0], ["pipoca", "T", 20.0]]]},
	{"cam": 5110.0, "talk": [
		[0, "ISIS", "BARÃO ALGODÃO! DESCE DESSA NUVEM!"],
		[1, "MARIA FLOR", "GRRR... AU! (QUANDO ELE DESCER, É A NOSSA VEZ.)"]],
		"groups": [
		[["barao", "D", 28.0]]]},
]

## Caixas de brindes: [x, z, item]. "maca" cura; os outros são brinquedos; "sorte" sorteia um brinquedo.
const PROPS := [[215.0, 49.0, "vacina"], [470.0, 48.0, "lapis"], [700.0, 49.0, "maca"], [790.0, 48.0, "pato"], [1010.0, 49.0, "agua"], [1085.0, 48.0, "maca"],
	[1300.0, 49.0, "giz"], [1420.0, 48.0, "vacina"], [1570.0, 49.0, "bolhas"], [1690.0, 48.0, "sorte"], [1840.0, 49.0, "maca"], [1960.0, 48.0, "sorte"], [2110.0, 49.0, "vacina"],
	[2400.0, 48.0, "agua"], [2540.0, 49.0, "maca"], [2760.0, 48.0, "sorte"], [2990.0, 49.0, "maca"], [3150.0, 48.0, "lapis"], [3480.0, 49.0, "maca"],
	[3600.0, 48.0, "sorte"], [3820.0, 49.0, "vacina"], [3960.0, 48.0, "maca"], [4180.0, 49.0, "sorte"], [4300.0, 48.0, "maca"],
	[4560.0, 49.0, "agua"], [4700.0, 48.0, "maca"], [4900.0, 49.0, "sorte"], [5040.0, 48.0, "maca"], [5250.0, 49.0, "vacina"], [5400.0, 48.0, "maca"]]

## Falas: [retrato, nome, texto]. Retratos: 0 Isis, 1 Maria Flor, 2 alto-falante.
const INTRO := [
	[2, "ALTO-FALANTE", "ATENÇÃO: A MÁQUINA DE SORVETE FUGIU E DEU UM SABOR MALUCO A QUATRO CAPANGAS!"],
	[0, "ISIS", "CADA UM BAGUNÇOU UM PEDAÇO DO PARQUE. A MARIA FLOR FAREJA E EU RESOLVO!"],
	[1, "MARIA FLOR", "AU AU! (O PRIMEIRO CHEIRO VEM DOS BASTIDORES DO CARROSSEL.)"],
]
const ENDING := [
	[0, "ISIS", "OS QUATRO CAPANGAS VOLTARAM AO NORMAL!"],
	[1, "MARIA FLOR", "SNIF... AUUU! (AS QUATRO PEÇAS APONTAM PARA A FÁBRICA DO SORVETÃO!)"],
	[0, "ISIS", "ENTÃO É PARA LÁ QUE A GENTE VAI. BORA, MARIA FLOR!"],
]
