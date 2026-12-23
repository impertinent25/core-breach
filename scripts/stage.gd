class_name Stage
extends RefCounted
## Dados da fase 1: Parque Lua Doce.

const WIDTH := 3200.0
const VIEW_W := 320.0

## Cada trava segura a câmera em "cam" e solta os grupos em ordem; "talk" abre uma conversa antes.
## Entrada de inimigo: [tipo, lado, z]. Lado: "D" direita, "E" esquerda, "T" cai do céu.
const WAVES := [
	{"cam": 80.0, "groups": [
		[["bocejo", "D", 14.0], ["bocejo", "D", 36.0]],
		[["bocejo", "E", 40.0], ["bocejo", "D", 10.0], ["bocejo", "D", 28.0]],
		[["bolinha", "T", 16.0], ["bocejo", "D", 24.0], ["bolinha", "T", 40.0]]]},
	{"cam": 420.0, "talk": [
		[0, "ISIS", "OLHA! COM UMA MARRETADA ELES VOLTAM AO NORMAL!"],
		[1, "MARIA FLOR", "AU AU! (ENTÃO VAMOS CURAR TODO MUNDO!)"]],
		"groups": [
		[["bolinha", "T", 12.0], ["bolinha", "T", 26.0], ["bolinha", "T", 40.0]],
		[["rodinha", "D", 20.0], ["bocejo", "E", 34.0], ["bocejo", "D", 44.0]],
		[["rodinha", "E", 14.0], ["rodinha", "D", 38.0]]]},
	{"cam": 780.0, "groups": [
		[["algodao", "D", 24.0], ["bocejo", "E", 12.0]],
		[["bocejo", "D", 10.0], ["bocejo", "D", 42.0], ["rodinha", "E", 26.0]],
		[["bolinha", "T", 14.0], ["bolinha", "T", 24.0], ["bolinha", "T", 34.0], ["bolinha", "T", 44.0]],
		[["algodao", "E", 30.0], ["rodinha", "D", 14.0], ["rodinha", "D", 44.0]]]},
	{"cam": 1130.0, "groups": [
		[["rodinha", "D", 10.0], ["rodinha", "D", 26.0], ["rodinha", "E", 42.0]],
		[["algodao", "D", 14.0], ["bolinha", "T", 30.0], ["bolinha", "T", 44.0]],
		[["bocejo", "E", 12.0], ["bocejo", "D", 28.0], ["bocejo", "D", 44.0]],
		[["rodinha", "E", 16.0], ["rodinha", "E", 36.0], ["algodao", "D", 26.0]]]},
	{"cam": 1540.0, "talk": [
		[0, "ISIS", "A CASA DOS ESPELHOS! AQUI TUDO VEM EM DOBRO."],
		[1, "MARIA FLOR", "AUUU! (DOBRO DE ZUMBI TAMBÉM?!)"]],
		"groups": [
		[["bocejo", "D", 26.0], ["bocejo", "E", 26.0], ["rodinha", "D", 10.0], ["rodinha", "E", 10.0]],
		[["bolinha", "D", 14.0], ["bolinha", "E", 14.0], ["bolinha", "D", 40.0], ["bolinha", "E", 40.0]],
		[["algodao", "D", 26.0], ["algodao", "E", 26.0]],
		[["rodinha", "D", 18.0], ["rodinha", "E", 18.0], ["bocejo", "D", 38.0], ["bocejo", "E", 38.0]]]},
	{"cam": 1930.0, "groups": [
		[["bocejo", "T", 12.0], ["bocejo", "T", 28.0], ["bocejo", "T", 44.0]],
		[["rodinha", "D", 14.0], ["rodinha", "E", 30.0], ["algodao", "D", 40.0]],
		[["bolinha", "T", 10.0], ["bolinha", "T", 22.0], ["bolinha", "T", 34.0], ["bolinha", "T", 46.0]],
		[["algodao", "E", 14.0], ["bocejo", "D", 30.0], ["rodinha", "D", 44.0]]]},
	{"cam": 2330.0, "groups": [
		[["algodao", "D", 14.0], ["algodao", "D", 40.0], ["bocejo", "E", 26.0]],
		[["rodinha", "D", 10.0], ["rodinha", "E", 20.0], ["rodinha", "D", 32.0], ["rodinha", "E", 44.0]],
		[["bocejo", "D", 14.0], ["bocejo", "E", 26.0], ["bocejo", "D", 38.0], ["bolinha", "T", 20.0], ["bolinha", "T", 34.0]]]},
]
const BOSS_CAM := 2880.0

## Caixas de brindes: [x, z, item]. "maca" cura, "osso" enche a barra da Maria Flor.
const PROPS := [[260.0, 48.0, "maca"], [555.0, 49.0, "osso"], [700.0, 48.0, "maca"], [930.0, 49.0, "maca"], [1090.0, 49.0, "osso"], [1290.0, 48.0, "maca"], [1500.0, 49.0, "osso"],
	[1700.0, 49.0, "maca"], [1850.0, 48.0, "osso"], [2090.0, 48.0, "maca"], [2280.0, 49.0, "osso"], [2480.0, 48.0, "maca"], [2700.0, 48.0, "osso"], [2800.0, 49.0, "maca"], [2905.0, 50.0, "maca"]]

## Falas: [retrato, nome, texto]. Retratos: 0 Isis, 1 Maria Flor, 2 Sorvetão, 3 alto-falante.
const INTRO := [
	[3, "ALTO-FALANTE", "ATENÇÃO, VISITANTES: SORVETE GRÁTIS PARA TODO MUNDO!"],
	[1, "MARIA FLOR", "AU! (ESSE SORVETE TÁ COM CHEIRO ESQUISITO...)"],
	[3, "ALTO-FALANTE", "CORREÇÃO: A MÁQUINA ENLOUQUECEU. QUEM PROVOU VIROU ZUMBI."],
	[0, "ISIS", "EU GANHEI ESTA MARRETA NO JOGO DE FORÇA. DEIXA COM A GENTE!"],
	[1, "MARIA FLOR", "AU AU! (EU NUNCA SAIO DO SEU LADO.)"],
]
const BOSS_TALK := [
	[2, "SORVETÃO", "QUEM QUER CASQUINHA... SABOR CÉREBRO?"],
	[0, "ISIS", "ECA! SÓ SE FOR DE MORANGO."],
	[2, "SORVETÃO", "ENTÃO VAI COM COBERTURA EXTRA!"],
]
const ENDING := [
	[2, "SORVETÃO", "UÉ... SONHEI QUE EU ERA UM SUNDAE."],
	[0, "ISIS", "MARIA FLOR, A MÁQUINA FUGIU! ELA TEM PERNAS?!"],
	[3, "ALTO-FALANTE", "MÁQUINA DE SORVETE VISTA ENTRANDO NO TREM FANTASMA."],
	[1, "MARIA FLOR", "AUUU! (BORA, ISIS!)"],
]
