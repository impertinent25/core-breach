extends RefCounted
## Missões opcionais por espaço de jogo. A última etapa e seu prêmio
## entram juntos na mesma gravação. Contadores completos ficam travados.
const BOOK := [
	["RESGATE NO PARQUE","CURE 6 VISITANTES",6,12,"USE A VACINA OU DERROTE MONSTROS CURÁVEIS."],
	["ENERGIA DOCE","ENCHA A BARRA 3 VEZES",3,10,"PEGUE FRUTAS. USE O ESPECIAL PARA GASTAR A ENERGIA."],
	["RITMO DE FESTA","FAÇA 8 ACERTOS EM SÉRIE",8,15,"NÃO DEIXE A SEQUÊNCIA TERMINAR. TENTE UM GIRO."],
	["MOCHILA DE SURPRESAS","ACHE 5 TIPOS DE ITEM",5,15,"QUEBRE AS CAIXAS E PEGUE BRINQUEDOS DIFERENTES."],
	["FARO DA FLOR","ABRA 3 BAÚS DIFERENTES",3,20,"NO MAPA, ENTRE EM TRILHA E SIGA O RASTRO."],
	["SHOW DE LUZES","USE OS 3 ESPECIAIS",3,20,"FAÇA TRÊS ESPECIAIS COM A BARRA CHEIA."]
]
const TOP := Rect2(358,61,114,28)
const SIDE := Rect2(378,130,94,61)
const EXIT := Rect2(8,8,82,24)
var opened:=false
var page:=0
var pending:Array[int]=[]
var timer:=0.0
var current:=-1
var owner:=-1

func progress(i:int)->int:
	return int(Save.data.jobs[i])

func complete()->int:
	var n:=0
	for i in BOOK.size():
		n+=int(progress(i)==BOOK[i][2])
	return n

func report(i:int,value:int)->void:
	var cap:int=BOOK[i][2]
	var n:=clampi(value,0,cap)
	if n<=progress(i):
		return
	Save.data.jobs[i]=n
	Save.dirty=true
	if n==cap:
		Save.earn(BOOK[i][3])
		Save.store()
		pending.append(i)

func special(card:int)->void:
	if card in [0,1,2]:
		Save.data.jobs_mask|=1<<card
		var mask:int=Save.data.jobs_mask
		report(5,(mask&1)+((mask>>1)&1)+((mask>>2)&1))

func audit(g,dt:float)->void:
	if owner!=Save.slot:
		timer=0
		current=-1
		pending.clear()
		owner=Save.slot
	report(0,maxi(g.rescued,int(Save.data.run.get("rescued",0))))
	report(2,maxi(g.best_hits,int(Save.data.run.get("best_hits",0))))
	if progress(3)<5:
		report(3,Save.data.found.size())
	if progress(4)<3:
		var count:=0
		for id in Save.data.luzes:
			if id%3==2:
				count+=1
		report(4,count)
	if timer>0:
		timer=maxf(0.0,timer-dt)
	elif not pending.is_empty() and g.banner_t<=0:
		current=pending.pop_front()
		timer=2.8

func input(h,e:InputEvent)->bool:
	var g=h.game
	if g.trilhas.active:
		return false
	var paused:bool=h.get_tree().paused
	var menu:bool=g.mode==0 and not paused and h.telas.screen=="" and h.telas.ask==""
	var ready:bool=menu or (paused and g.mode==2 and h.remap_i<0)
	if not ready:
		opened=false
		return false
	var click:bool=(e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed
	if not opened:
		if not (h.pressed(e,"run") or (click and (TOP if menu else SIDE).has_point(e.position))):
			return false
		audit(g,0.0)
		opened=true
		page=0
		for i in BOOK.size():
			if progress(i)<BOOK[i][2]:
				page=i
				break
		g.audio.sfx("menu")
		return true
	if h.pressed(e,"pause") or h.pressed(e,"strong") or h.pressed(e,"special") or h.pressed(e,"run") or (click and EXIT.has_point(e.position)):
		opened=false
	elif click:
		for i in BOOK.size():
			if card(i).has_point(e.position):
				page=i
	elif h.pressed(e,"move_down"):
		page=posmod(page+2,6)
	elif h.pressed(e,"move_up"):
		page=posmod(page-2,6)
	elif h.pressed(e,"move_left"):
		page=posmod(page-1,6)
	elif h.pressed(e,"move_right") or h.pressed(e,"attack") or h.pressed(e,"jump"):
		page=posmod(page+1,6)
	return true

func card(i:int)->Rect2:
	return Rect2(12+i%2*230,44+i/2*55,224,50)

func draw(h)->void:
	var g=h.game
	var paused:bool=h.get_tree().paused
	if not opened:
		if not paused and g.mode==0 and h.telas.screen=="" and h.telas.ask=="":
			Moldura.panel(h,TOP,Color("49285e"),Hud.GOLD)
			PixelFont.draw(h,TOP.position+Vector2(8,8),g.label("run")+" MISSÕES",Hud.CREAM)
		elif paused and g.mode==2 and h.remap_i<0:
			Moldura.panel(h,SIDE,Color("49285e"),Hud.TEAL)
			PixelFont.draw(h,SIDE.position+Vector2(9,6),"MISSÕES %d/6"%complete(),Hud.GOLD)
			Moldura.fill_bar(h,Rect2(SIDE.position+Vector2(10,22),Vector2(72,7)),complete()/6.0)
			PixelFont.draw(h,SIDE.position+Vector2(8,38),g.label("run")+" VER",Hud.CREAM)
		elif not paused and g.mode==2 and timer>0 and current>=0 and g.banner_t<=0 and not g.amizade.active:
			Moldura.panel(h,Rect2(68,63,344,22),Moldura.NIGHT,Hud.TEAL)
			PixelFont.centered(h,69,"MISSÃO!  %s   +%d MOEDAS"%[BOOK[current][0],BOOK[current][3]],Hud.GOLD)
		return
	h.draw_rect(Rect2(0,0,480,270),Moldura.NIGHT)
	Moldura.panel(h,EXIT,Color("553364"),Hud.GOLD)
	PixelFont.draw(h,Vector2(25,15),"VOLTAR",Hud.CREAM)
	PixelFont.centered(h,10,"MISSÕES  %d / 6"%complete(),Hud.GOLD,2)
	for i in BOOK.size():
		var r:=card(i)
		var data:Array=BOOK[i]
		var done:bool=progress(i)==data[2]
		var color:=Hud.TEAL if done else Hud.GOLD
		Moldura.panel(h,r,Color("245463") if done else Color("4b3266"),Hud.GOLD if page==i else Color("756496"))
		Moldura.sign(h,"certo" if done else ("seta" if page==i else "estrela"),r.position+Vector2(14,12))
		PixelFont.draw(h,r.position+Vector2(28,6),data[0],color)
		PixelFont.draw(h,r.position+Vector2(9,21),data[1],Hud.CREAM)
		Moldura.fill_bar(h,Rect2(r.position+Vector2(10,36),Vector2(116,6)),float(progress(i))/data[2])
		PixelFont.draw(h,r.position+Vector2(141,33),"%d/%d   +%d"%[progress(i),data[2],data[3]],color)
	Moldura.panel(h,Rect2(12,212,454,46),Color("30274f"),Hud.TEAL)
	PixelFont.centered(h,219,BOOK[page][4],Hud.CREAM)
	PixelFont.centered(h,237,("PRÊMIO RECEBIDO" if progress(page)==BOOK[page][2] else "PRÊMIO AUTOMÁTICO")+"   %d MOEDAS"%BOOK[page][3],Hud.GOLD)
