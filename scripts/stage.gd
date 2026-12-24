class_name Stage
extends RefCounted
## Dados da fase 1: os bastidores do carrossel.

const WIDTH := 2200.0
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
	{"cam": 1380.0, "groups": [
		[["bocejo", "D", 26.0], ["bocejo", "E", 26.0], ["rodinha", "D", 10.0], ["rodinha", "E", 44.0]],
		[["pipoca", "D", 14.0], ["pipoca", "E", 14.0], ["pipoca", "D", 40.0], ["pipoca", "E", 40.0], ["bolinha", "T", 26.0]],
		[["chiclete", "D", 20.0], ["gelado", "E", 36.0], ["gelado", "E", 10.0]]]},
	{"cam": 1640.0, "groups": [
		[["bocejo", "T", 12.0], ["bocejo", "T", 28.0], ["bocejo", "T", 44.0], ["rodinha", "D", 20.0]],
		[["pirulito", "D", 14.0], ["pirulito", "E", 30.0], ["algodao", "D", 40.0]],
		[["bolinha", "T", 10.0], ["bolinha", "T", 22.0], ["bolinha", "T", 34.0], ["bolinha", "T", 46.0], ["bocejo", "E", 26.0]]]},
	{"cam": 1880.0, "talk": [
		[2, "ALTO-FALANTE", "ATENÇÃO: MUITOS ZUMBIS FOFINHOS NA SAÍDA DOS BASTIDORES."],
		[0, "ISIS", "É A ÚLTIMA TURMA. COM A GENTE NINGUÉM FICA DOENTE!"]],
		"groups": [
		[["algodao", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 40.0], ["rodinha", "E", 12.0]],
		[["rodinha", "D", 10.0], ["rodinha", "E", 20.0], ["rodinha", "D", 32.0], ["rodinha", "E", 44.0]],
		[["chiclete", "E", 20.0], ["algodao", "D", 38.0], ["pipoca", "T", 14.0], ["pipoca", "T", 44.0]],
		[["bocejo", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 38.0], ["bolinha", "T", 20.0], ["gelado", "T", 34.0], ["pirulito", "E", 46.0]]]},
]

## Caixas de brindes: [x, z, item]. "maca" cura; os outros são brinquedos; "sorte" sorteia um brinquedo.
const PROPS := [[215.0, 49.0, "vacina"], [470.0, 48.0, "lapis"], [700.0, 49.0, "maca"], [790.0, 48.0, "pato"], [1010.0, 49.0, "agua"], [1085.0, 48.0, "maca"],
	[1300.0, 49.0, "giz"], [1420.0, 48.0, "vacina"], [1570.0, 49.0, "bolhas"], [1690.0, 48.0, "sorte"], [1840.0, 49.0, "maca"], [1960.0, 48.0, "sorte"], [2110.0, 49.0, "vacina"]]

## Falas: [retrato, nome, texto]. Retratos: 0 Isis, 1 Maria Flor, 2 alto-falante.
const INTRO := [
	[2, "ALTO-FALANTE", "ATENÇÃO: A MÁQUINA DE SORVETE ENLOUQUECEU. QUEM PROVOU VIROU ZUMBI FOFINHO!"],
	[0, "ISIS", "ELA FUGIU PARA OS BASTIDORES DO CARROSSEL. VAMOS ATRÁS, MARIA FLOR!"],
	[1, "MARIA FLOR", "AU AU! (EU NUNCA SAIO DO SEU LADO.)"],
]
const ENDING := [
	[0, "ISIS", "UFA! TODO MUNDO VOLTOU AO NORMAL."],
	[2, "ALTO-FALANTE", "MÁQUINA DE SORVETE VISTA ENTRANDO NO TÚNEL DOS ESPELHOS."],
	[1, "MARIA FLOR", "AUUU! (BORA, ISIS!)"],
]
