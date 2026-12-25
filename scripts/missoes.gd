extends RefCounted
## Missões opcionais por espaço de jogo. A última etapa e seu prêmio
## entram juntos na mesma gravação. Contadores completos ficam travados.
const BOOK := [
	["Resgate no parque","Cure 6 visitantes",6,12,"Use a vacina ou derrote monstros curáveis."],
	["Energia doce","Encha a barra 3 vezes",3,10,"Pegue frutas. Use o especial para gastar a energia."],
	["Ritmo de festa","Faça 8 acertos em série",8,15,"Não deixe a sequência terminar. Tente um giro."],
	["Mochila de surpresas","Ache 5 tipos de item",5,15,"Quebre as caixas e pegue brinquedos diferentes."],
	["Faro da Flor","Abra 3 baús diferentes",3,20,"No mapa, entre em trilha e siga o rastro."],
	["Show de luzes","Use os 3 especiais",3,20,"Faça três especiais com a barra cheia."]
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
	elif not pending.is_empty() and g.banner_t<=0 and not g.amizade.active and (not g.hud._mobile() or g.player.bag.is_empty()):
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
	return Rect2(12+i%2*232,43+i/2*56,224,48)

const VIOLET := Color("423265")
const PETAL := Color("ff96bf")
const ICE := Color("7cead8")

static func _center(h,at:Vector2,s:String,c:Color)->void:
	PixelFont.draw(h,at-Vector2(floorf(PixelFont.width(s)*0.5),0),s,c)

func _shortcuts(h,g,paused:bool)->void:
	if not paused and g.mode==0 and h.telas.screen=="" and h.telas.ask=="":
		Moldura.panel(h,TOP,Color("543371"),PETAL)
		var w:=0.0 if h.touch_hints() else Moldura.key(h,TOP.position+Vector2(7,7),g.label("run"),g.using_pad)
		_center(h,TOP.position+Vector2(59+w*0.5,9),"Missões",Hud.CREAM)
	elif paused and g.mode==2 and h.remap_i<0:
		Moldura.panel(h,SIDE,VIOLET,PETAL)
		_center(h,SIDE.position+Vector2(47,5),"Missões  %d/6"%complete(),Hud.CREAM)
		for i in 6:
			var r:=Rect2(SIDE.position+Vector2(9+i*13,21),Vector2(11,6))
			h.draw_rect(r.grow(1),Hud.INK)
			h.draw_rect(r,ICE if progress(i)==BOOK[i][2] else Color("6a5384"))
		var w:=0.0 if h.touch_hints() else Moldura.key(h,SIDE.position+Vector2(10,36),g.label("run"),g.using_pad)
		_center(h,SIDE.position+Vector2(51+w*0.5,38),"Ver",Hud.CREAM)
	elif not paused and g.mode==2 and timer>0 and current>=0 and g.banner_t<=0 and not g.amizade.active and (not h._mobile() or g.player.bag.is_empty()):
		var msg:="Missão!   %s   +%d moedas"%[BOOK[current][0],BOOK[current][3]]
		var width:=PixelFont.width(msg)
		Moldura.panel(h,Rect2(223-floorf(width/2.0),53,width+34,22),Moldura.NIGHT,ICE)
		Moldura.sign(h,"certo",Vector2(237-floorf(width/2.0),64))
		_center(h,Vector2(250,59),msg,Hud.GOLD)

func _ticket(h,i:int)->void:
	var r:=card(i)
	var data:Array=BOOK[i]
	var done:bool=progress(i)==data[2]
	var active:=i==page
	var accent:=ICE if done else Hud.GOLD
	var edge:=Hud.GOLD if active else (Color("468985") if done else Color("8063a7"))
	var fill:=Color("633d79") if active else (Color("214957") if done else Color("35295b"))
	Moldura.panel(h,r,fill,edge)
	var p:=r.position
	# Bilhete picotado com símbolo para distinguir conclusão de foco.
	for j in 7:
		h.draw_rect(Rect2(p+Vector2(35,5+j*6),Vector2(1,3)),edge)
	Moldura.sign(h,"certo" if done else ("seta" if active else "estrela"),p+Vector2(18,23))
	if active:
		h.draw_rect(Rect2(p+Vector2(2,8),Vector2(3,32)),Hud.GOLD)
	PixelFont.draw(h,p+Vector2(42,4),data[0],accent)
	PixelFont.draw(h,p+Vector2(42,18),data[1],Hud.CREAM)
	Moldura.fill_bar(h,Rect2(p+Vector2(43,35),Vector2(90,6)),float(progress(i))/data[2])
	PixelFont.draw(h,p+Vector2(139,32),"%d/%d"%[progress(i),data[2]],Hud.CREAM)
	_center(h,p+Vector2(198,32),"+%d"%data[3],accent)

func draw(h)->void:
	var g=h.game
	if not opened:
		_shortcuts(h,g,h.get_tree().paused)
		return
	h.draw_rect(Rect2(0,0,480,270),Color("201834"))
	# Céu de pontos fixos para não distrair da leitura.
	for i in 48:
		h.draw_rect(Rect2(3+(i*89)%474,3+(i*37)%264,2,2),Color("57406f"))
	Moldura.panel(h,EXIT,VIOLET,Hud.CREAM)
	_center(h,Vector2(49,15),"Voltar",Hud.CREAM)
	PixelFont.centered(h,9,"Missões",Hud.GOLD,2)
	Moldura.sign(h,"estrela",Vector2(176,19))
	Moldura.sign(h,"estrela",Vector2(304,19))
	Moldura.panel(h,Rect2(390,8,78,24),VIOLET,ICE)
	_center(h,Vector2(429,15),"%d de 6"%complete(),ICE)
	for i in BOOK.size():
		_ticket(h,i)
	Moldura.panel(h,Rect2(12,212,456,49),Color("432659"),PETAL)
	PixelFont.centered(h,219,BOOK[page][4],Hud.CREAM)
	var reward:="Prêmio recebido" if progress(page)==BOOK[page][2] else "Prêmio automático"
	PixelFont.centered(h,238,"%s   +%d moedas"%[reward,BOOK[page][3]],Hud.GOLD)
