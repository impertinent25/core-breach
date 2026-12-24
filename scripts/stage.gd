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

## Cada trava segura a câmera em "cam" e solta os grupos em ordem; "talk" abre uma conversa antes.
## Entrada de inimigo: [tipo, lado, z]. Lado: "D" direita, "E" esquerda, "T" cai do teto.
const WAVES := [
	{"cam": 40.0, "groups": [
		[["bocejo", "D", 16.0], ["bocejo", "D", 38.0]],
		[["bocejo", "E", 40.0], ["bocejo", "D", 12.0], ["bolinha", "T", 28.0]]]},
	{"cam": 300.0, "talk": [
		[0, "ISIS", "MINHA VACINA MALUCA! É SUCO DE FRUTA: QUEM TOMA, MELHORA."],
		[1, "MARIA FLOR", "AU! (E AINDA GANHA CURATIVO COLORIDO.)"]],
		"groups": [
		[["bocejo", "D", 14.0], ["bocejo", "D", 30.0], ["bocejo", "E", 44.0]],
		[["bolinha", "T", 14.0], ["bolinha", "T", 28.0], ["bolinha", "T", 42.0]],
		[["rodinha", "D", 22.0], ["bocejo", "E", 36.0], ["gelado", "D", 46.0]]]},
	{"cam": 560.0, "talk": [
		[2, "ALTO-FALANTE", "DICA: JUNTE AS FRUTAS QUE OS ZUMBIS SOLTAM. COM DEZ, SAI O ESPECIAL!"]],
		"groups": [
		[["rodinha", "D", 14.0], ["rodinha", "E", 38.0], ["bocejo", "D", 26.0]],
		[["algodao", "D", 26.0], ["gelado", "E", 12.0]],
		[["pipoca", "T", 12.0], ["bolinha", "T", 24.0], ["pipoca", "T", 36.0], ["bolinha", "T", 46.0]]]},
	{"cam": 840.0, "groups": [
		[["bocejo", "D", 10.0], ["bocejo", "D", 26.0], ["bocejo", "E", 42.0], ["rodinha", "E", 18.0]],
		[["algodao", "E", 30.0], ["pirulito", "D", 14.0], ["rodinha", "D", 44.0]],
		[["bocejo", "T", 16.0], ["bocejo", "T", 36.0], ["bolinha", "D", 26.0], ["bolinha", "E", 26.0]]]},
	{"cam": 1110.0, "talk": [
		[1, "MARIA FLOR", "AU AU! (OLHA A CALDA VAZANDO DO CANO!)"],
		[0, "ISIS", "ENTÃO A MÁQUINA PASSOU POR AQUI. VEM!"]],
		"groups": [
		[["pirulito", "D", 10.0], ["rodinha", "D", 28.0], ["gelado", "E", 44.0]],
		[["algodao", "D", 16.0], ["bolinha", "T", 30.0], ["bolinha", "T", 44.0], ["bocejo", "E", 24.0]],
		[["bocejo", "E", 12.0], ["bocejo", "D", 28.0], ["bocejo", "D", 44.0], ["rodinha", "E", 36.0]]]},
	{"cam": 1380.0, "talk": [
		[0, "ISIS", "OLHA, MORCEGOMAS! ELES VOAM: PULA E BATE, OU ESPERA ELES DESCEREM."],
		[1, "MARIA FLOR", "AU! (A SOMBRA NO CHÃO MOSTRA ONDE ELES ESTÃO.)"]],
		"groups": [
		[["bocejo", "D", 26.0], ["bocejo", "E", 26.0], ["rodinha", "D", 10.0], ["rodinha", "E", 44.0]],
		[["pipoca", "D", 14.0], ["pipoca", "E", 14.0], ["pipoca", "D", 40.0], ["pipoca", "E", 40.0], ["bolinha", "T", 26.0]],
		[["chiclete", "D", 20.0], ["gelado", "E", 36.0], ["gelado", "E", 10.0]],
		[["morcegoma", "T", 14.0], ["morcegoma", "T", 40.0], ["bocejo", "D", 28.0]]]},
	{"cam": 1640.0, "groups": [
		[["bocejo", "T", 12.0], ["bocejo", "T", 28.0], ["bocejo", "T", 44.0], ["rodinha", "D", 20.0]],
		[["pirulito", "D", 14.0], ["pirulito", "E", 30.0], ["algodao", "D", 40.0]],
		[["bolinha", "T", 10.0], ["bolinha", "T", 22.0], ["bolinha", "T", 34.0], ["bolinha", "T", 46.0], ["bocejo", "E", 26.0]]]},
	{"cam": 1880.0, "talk": [
		[1, "MARIA FLOR", "GRRR! (CHEIRO DE GRAXA: É A DONA MANIVELA!)"],
		[0, "ISIS", "É ELA QUE MUDA AS ENGRENAGENS DE LUGAR. VAMOS CURAR!"]],
		"groups": [
		[["algodao", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 40.0], ["rodinha", "E", 12.0]],
		[["rodinha", "D", 10.0], ["rodinha", "E", 20.0], ["rodinha", "D", 32.0], ["rodinha", "E", 44.0]],
		[["chiclete", "E", 20.0], ["algodao", "D", 38.0], ["pipoca", "T", 14.0], ["pipoca", "T", 44.0]],
		[["bocejo", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 38.0], ["bolinha", "T", 20.0], ["gelado", "T", 34.0], ["pirulito", "E", 46.0]],
		[["manivela", "D", 28.0], ["rodinha", "E", 12.0], ["rodinha", "E", 44.0]]]},
	# --- sala da calda de menta ---
	{"cam": 2270.0, "talk": [
		[1, "MARIA FLOR", "SNIF... AU? (A PEÇA DA MANIVELA TEM CHEIRO DE MENTA!)"],
		[0, "ISIS", "ENTÃO O PRÓXIMO ESTÁ NA SALA DA CALDA. OLHA OS GELADOS: ELES JOGAM DE LONGE!"]],
		"groups": [
		[["gelado", "D", 12.0], ["gelado", "D", 40.0], ["bocejo", "E", 26.0], ["pipoca", "T", 30.0]],
		[["pirulito", "D", 18.0], ["pirulito", "E", 38.0], ["gelado", "D", 46.0]],
		[["pipoca", "T", 10.0], ["pipoca", "T", 22.0], ["pipoca", "T", 34.0], ["pipoca", "T", 46.0], ["rodinha", "D", 26.0]]]},
	{"cam": 2580.0, "groups": [
		[["chiclete", "D", 24.0], ["gelado", "E", 10.0], ["gelado", "E", 44.0]],
		[["bocejo", "D", 12.0], ["bocejo", "E", 28.0], ["pirulito", "D", 44.0], ["pirulito", "E", 16.0]],
		[["algodao", "E", 30.0], ["pipoca", "D", 12.0], ["pipoca", "D", 44.0], ["pipoca", "T", 28.0]],
		[["morcegoma", "T", 12.0], ["morcegoma", "T", 28.0], ["morcegoma", "T", 44.0], ["gelado", "D", 30.0]]]},
	{"cam": 2880.0, "talk": [
		[1, "MARIA FLOR", "AU AU! (O CAPITÃO CANUDO ESTÁ ENCHENDO A SALA DE CALDA!)"],
		[0, "ISIS", "SÃO TRÊS ESGUICHOS: DÁ PARA PULAR OU PASSAR NO MEIO."]],
		"groups": [
		[["rodinha", "D", 10.0], ["rodinha", "E", 24.0], ["pirulito", "D", 38.0], ["gelado", "E", 46.0]],
		[["chiclete", "E", 18.0], ["algodao", "D", 38.0]],
		[["gelado", "D", 10.0], ["gelado", "E", 28.0], ["gelado", "D", 46.0], ["bolinha", "T", 20.0], ["bolinha", "T", 36.0]],
		[["canudo", "D", 28.0], ["gelado", "E", 12.0], ["pipoca", "T", 40.0]]]},
	# --- entrada do túnel dos espelhos ---
	{"cam": 3370.0, "talk": [
		[1, "MARIA FLOR", "SNIF SNIF... (AGORA O CHEIRO É DE VIDRO LIMPO.)"],
		[0, "ISIS", "É A ENTRADA DO TÚNEL DOS ESPELHOS. AQUI TEM ZUMBI EM DOBRO!"]],
		"groups": [
		[["bocejo", "D", 10.0], ["bocejo", "E", 10.0], ["bocejo", "D", 42.0], ["bocejo", "E", 42.0], ["pirulito", "D", 26.0]],
		[["gelado", "D", 14.0], ["gelado", "E", 38.0], ["pipoca", "T", 20.0], ["pipoca", "T", 32.0], ["rodinha", "E", 26.0]],
		[["chiclete", "D", 16.0], ["chiclete", "E", 36.0]]]},
	{"cam": 3680.0, "groups": [
		[["pirulito", "D", 10.0], ["pirulito", "E", 22.0], ["pirulito", "D", 34.0], ["pirulito", "E", 46.0]],
		[["algodao", "D", 14.0], ["gelado", "E", 30.0], ["gelado", "D", 44.0], ["bolinha", "T", 24.0]],
		[["pipoca", "D", 12.0], ["pipoca", "E", 12.0], ["pipoca", "D", 40.0], ["pipoca", "E", 40.0], ["pipoca", "T", 20.0], ["pipoca", "T", 32.0]],
		[["morcegoma", "T", 10.0], ["morcegoma", "T", 22.0], ["morcegoma", "T", 34.0], ["morcegoma", "T", 46.0]]]},
	{"cam": 4000.0, "talk": [
		[0, "ISIS", "MADAME REFLEXO SOME E APARECE ATRÁS DA GENTE!"],
		[1, "MARIA FLOR", "AU! (EU AVISO DE QUE LADO ELA VEM.)"]],
		"groups": [
		[["chiclete", "D", 14.0], ["gelado", "E", 26.0], ["gelado", "D", 40.0], ["pirulito", "E", 12.0]],
		[["rodinha", "D", 10.0], ["pirulito", "E", 20.0], ["rodinha", "D", 32.0], ["pirulito", "E", 44.0], ["pipoca", "T", 26.0]],
		[["chiclete", "E", 20.0], ["algodao", "D", 38.0], ["gelado", "T", 14.0], ["gelado", "T", 44.0]],
		[["bocejo", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 38.0], ["pipoca", "T", 20.0], ["pipoca", "T", 34.0], ["pirulito", "E", 46.0]],
		[["reflexo", "D", 28.0], ["pirulito", "E", 14.0], ["morcegoma", "T", 40.0]]]},
	# --- torre do parque ---
	{"cam": 4470.0, "talk": [
		[1, "MARIA FLOR", "SNIF... AUUU! (O ÚLTIMO CHEIRO VEM LÁ DE CIMA, DA TORRE!)"],
		[0, "ISIS", "FALTA SÓ UM CAPANGA. VAMOS SUBIR!"]],
		"groups": [
		[["morcegoma", "T", 12.0], ["morcegoma", "T", 28.0], ["morcegoma", "T", 44.0], ["pirulito", "D", 30.0]],
		[["chiclete", "D", 24.0], ["morcegoma", "T", 12.0], ["morcegoma", "T", 42.0]],
		[["pipoca", "D", 12.0], ["pipoca", "E", 12.0], ["pipoca", "D", 42.0], ["pipoca", "E", 42.0]]]},
	{"cam": 4790.0, "groups": [
		[["morcegoma", "T", 10.0], ["morcegoma", "T", 20.0], ["morcegoma", "T", 30.0], ["morcegoma", "T", 40.0], ["morcegoma", "T", 48.0]],
		[["algodao", "E", 30.0], ["gelado", "D", 14.0], ["gelado", "D", 44.0], ["morcegoma", "T", 28.0]]]},
	{"cam": 5110.0, "talk": [
		[0, "ISIS", "BARÃO ALGODÃO! DESCE DESSA NUVEM!"],
		[1, "MARIA FLOR", "GRRR... AU! (QUANDO ELE DESCER, É A NOSSA VEZ.)"]],
		"groups": [
		[["barao", "D", 28.0], ["morcegoma", "T", 12.0], ["morcegoma", "T", 44.0]],
		[["pipoca", "T", 16.0], ["pipoca", "T", 40.0], ["rodinha", "E", 28.0]]]},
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
