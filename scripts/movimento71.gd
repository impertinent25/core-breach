extends RefCounted
## Continuidade do desenho das folhas originais. Não escreve no relógio da animação,
## na posição ou na máquina de estados do ator. Tempo em segundos de simulação.
var sheet:=""
var prev:=""
var last:=0
var landing:=1.
var offset:=0
var air:=false

func tick(dt:float)->void:
	landing=minf(1.,landing+dt)

func pose(a,raw:int)->int:
	var anim:String=a.anim
	if sheet!=a.sheet or a.seat!=0. or a.grow!=1. or a.dead or a.gone:
		sheet=a.sheet
		prev=""
		landing=1.
		air=false
		offset=0
	if a.seat!=0. or a.grow!=1. or a.dead or a.gone:return raw
	var flor:bool=sheet=="flor"
	var step:bool=anim in ["walk","run"]
	var grounded:bool=step or anim in ["land","idle"]
	var frame:=raw
	if anim=="jump":
		landing=1.
		air=true
		if flor and a.has_method("is_flor"):
			# Patas reunidas ao sair. Estende, recolhe no topo e prepara o pouso.
			if a.vy>211. and a.height<9.:frame=42
			elif a.vy>75.:frame=43
			elif a.vy> -64.:frame=44
			elif a.vy> -165. or a.height>18.:frame=45
			else:frame=46
	elif grounded and a.height<=0.:
		if air or (anim=="land" and prev!="land"):
			landing=0.
			air=false
		if step and prev!=anim:
			offset=0
			# Mantém o mesmo pé de apoio na passagem entre marcha e corrida.
			if not flor and prev in ["walk","run"] and landing>=.11:
				var old_n:=12 if prev=="walk" else 8
				var old_start:=16 if prev=="walk" else 28
				var new_n:=12 if anim=="walk" else 8
				offset=roundi(float(last-old_start)*new_n/old_n)%new_n
		if step and offset>0 and not flor:
			var start:=16 if anim=="walk" else 28
			frame=start+(raw-start+offset)%(12 if anim=="walk" else 8)
		if flor and landing<.084:
			frame=46 if landing<.025 else 42
		elif not flor and landing<.11:
			frame=51 if landing<.034 else (52 if landing<.067 else 53)
	else:
		air=false
		landing=1.
		offset=0
	prev=anim
	last=frame
	return frame
