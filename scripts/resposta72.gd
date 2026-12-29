extends RefCounted
## O peso afeta a leitura do impacto. Dano, deslocamento, tempo de ataque e
## resistência continuam a cargo do inimigo e da ficha de cada golpe.
const Efeito:=preload("res://scripts/impacto72.gd")

static func peso(m:Dictionary)->int:
	if m.has("rehit"):return 1
	if m.has("charged"):
		return 4 if m.power>=.94 else (3 if m.power>=.5 else 2)
	var passo:=int(m.get("serie",0))
	if passo==10:return 4
	if m.get("heavy",false) or passo==6:return 3
	if passo in [3,5,8] or (passo==9 and m.get("arma_serie","")=="soco") or m.get("dmg",1)>1:return 2
	return 1

static func duracao(m:Dictionary,especial:bool)->float:
	if m.has("charged"):return lerpf(.025,.083,m.power)
	if especial:return .03
	if m.has("rehit"):return .025
	# O contador é consumido a 60 Hz. Meio passo de margem evita que a
	# imprecisão de ponto flutuante acrescente uma parada a mais.
	return (peso(m)+.5)/60.

static func contato(g,e:Enemy,pos:Vector2,face:int,nivel:int,tipo:String,desenhar:bool=true)->void:
	# Não sobrepor o efeito próprio de um final de série nem ampliar
	# o tremor de chefes que sinalizam sua próxima ação.
	if not e.info.get("boss",false) and not e.info.get("still",false):
		e.jolt=.045+.028*nivel
		e.flash=.035+.014*nivel
	if desenhar:Efeito.burst(g,pos,face,nivel,tipo)
