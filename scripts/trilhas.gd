extends RefCounted
## Trilhas dos cartões de lembrança. Independentes do relógio da campanha.
## Linha: primeira pista no chão, ponte, entrada, terraço e baú.
const ROUTES := [
	[84,Vector2(168,175),Vector2(258,130),Vector2(353,146),Vector2(424,106)],
	[401,Vector2(318,171),Vector2(233,123),Vector2(126,104),Vector2(59,148)],
	[156,Vector2(249,184),Vector2(352,142),Vector2(65,154),Vector2(145,112)],
	[281,Vector2(193,169),Vector2(112,113),Vector2(356,163),Vector2(432,109)],
	[235,Vector2(324,178),Vector2(250,124),Vector2(141,135),Vector2(59,102)],
	[64,Vector2(166,187),Vector2(83,141),Vector2(314,156),Vector2(411,108)],
	[355,Vector2(261,179),Vector2(164,148),Vector2(435,129),Vector2(348,105)],
	[309,Vector2(216,169),Vector2(289,115),Vector2(67,153),Vector2(154,105)],
	[420,Vector2(325,173),Vector2(227,124),Vector2(51,149),Vector2(132,117)],
	[119,Vector2(208,178),Vector2(118,121),Vector2(436,166),Vector2(339,112)]
]
const BADGE := Rect2(378,42,94,72)
const FLOOR_Y := 224.0
const SPEED := 186.0
const PASS := Rect2(4,4,69,23)
const ACTION := Rect2(371,4,104,24)
var active := false
var place := -1
var age := 0.0
var flash := 0.0
var label := ""
var visited:=-1
var cue:=0.0
var foot := Vector2.ZERO
var wolf := Vector2.ZERO
var vy := 0.0
var facing := 1
var moving := false
var platform := 0
var inside := false
var jump := false
var keys := {}
var dots := 0
var unlocked := false
var costumes := {}
var gallery: Texture2D
var bridge: Texture2D
var chest: Texture2D

func open(g,id:int) -> void:
	if id<0 or id>10 or (id<10 and id>=Save.data.places) or (id==10 and Save.data.luzes.size()<30):
		return
	if not bridge:
		bridge=load("res://assets/trilhas/ponte.png")
		chest=load("res://assets/trilhas/bau.png")
		gallery=load("res://assets/trilhas/secreto.png")
	costumes={"isis":Sheets.texture("isis"),"flor":preload("res://scripts/figurino_flor.gd").sheet("")}
	place=id
	age=0
	flash=0
	active=true
	inside=false
	unlocked=false
	jump=false
	keys.clear()
	if id<10:
		stage=load("res://assets/stage/"+SCENES[id]+".png")
	vy=0
	platform=0
	moving=false
	facing=-1 if id<10 and ROUTES[id][0]>240 else 1
	foot=Vector2(225 if id==10 else (35 if facing>0 else 445),FLOOR_Y)
	wolf=foot+Vector2(-facing*38,0) if id==10 else Vector2(76 if facing>0 else 404,FLOOR_Y)
	dots=0
	for i in 3:
		if 3*place+i in Save.data.luzes:
			dots |= 1<<i
	g.audio.sfx("menu")
	g.hud.queue_redraw()

func close(g) -> void:
	active=false
	costumes.clear()
	g.hud.queue_redraw()

func collect(g,id:int,campaign:=false) -> bool:
	if id<0 or id>=30 or id in Save.data.luzes:
		return false
	var region := id/3
	Save.data.luzes.append(id)
	var first:bool = region not in Save.data.secrets
	if first:
		Save.data.secrets.append(region)
	var n:int=Save.data.luzes.size()
	if n==30:
		unlocked=true
	g.star_count=n
	var amount := 10+(15 if first else 0)+(10 if id%3==2 else 0)
	if campaign:
		g.earn(amount)
	else:
		Save.earn(amount)
		g.audio.sfx("estrela",0.0)
	label="LUZ %02d/30   +%d MOEDAS" % [n,amount]
	if not Save.data.run.is_empty():
		Save.data.run.stars=n
	if not Save.store():
		label="SALVAMENTO PENDENTE"
	flash=1.2
	return true

func input(g,e:InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("special"):
		close(g)
		return
	if e.is_action_pressed("jump") or e.is_action_pressed("attack"):
		jump=true
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		var key:int=e.index if e is InputEventScreenTouch else -1
		keys.erase(key)
		if not e.pressed:
			return
		if PASS.has_point(e.position):
			close(g)
		elif ACTION.has_point(e.position):
			action(g)
		elif e.position.y>=232 and e.position.x<124:
			keys[key]=-1 if e.position.x<62 else 1
		else:
			jump=true
	elif e.is_action_pressed("toy"):
		action(g)

func action(g) -> void:
	if place==10:
		unlocked=not unlocked
		g.audio.sfx("energia")
	elif Save.data.luzes.size()==30:
		open(g,10)
	else:
		open(g,place)

func step(g,delta:float,pad:Dictionary) -> void:
	age+=delta
	flash=maxf(flash-delta,0.0)
	var axis:float=pad.dir.x if keys.is_empty() else keys.values().back()
	moving=absf(axis)>0.15
	if moving:
		facing=1 if axis>0 else -1
		foot.x=clampf(foot.x+axis*SPEED*delta,22,458)
	if (jump or pad.get("jump",false) or pad.get("attack",false)) and platform>=0 and age>0.12:
		vy=-329.0
		platform=-1
		g.audio.sfx("pulo")
	jump=false
	var before:=foot.y
	vy+=790.0*delta
	foot.y+=vy*delta
	platform=-1
	if vy>=0 and place<10:
		for i in 4:
			var k:=i+1
			if not solid(k):
				continue
			var pos:Vector2=location(k)
			if absf(foot.x-pos.x)<=33 and before<=pos.y and foot.y>=pos.y:
				platform=k
				foot.y=pos.y
				vy=0
	if foot.y>=FLOOR_Y:
		foot.y=FLOOR_Y
		platform=0
		vy=0
		if inside:
			inside=false
	var flank:float=1 if foot.x<60 else (-1 if foot.x>420 else -facing)
	wolf=wolf.move_toward(foot+Vector2(flank*39,0),delta*218)
	wolf.x=clampf(wolf.x,20,460)
	if place==10:
		return
	if platform==0 and absf(foot.x-ROUTES[place][0])<=22:
		found(g,0)
	if platform==1:
		found(g,1)
	if platform==2 and absf(foot.x-ROUTES[place][2].x)<19:
		inside=true
		foot=ROUTES[place][3]
		wolf=foot+Vector2(30 if foot.x<240 else -30,0)
		platform=3
		g.audio.sfx("energia")
	if platform==4:
		found(g,2)

func solid(k:int) -> bool:
	if inside:
		return k>=3
	return (k==1 and dots&1!=0) or (k==2 and dots&3==3)

func found(g,i:int) -> void:
	if dots&(1<<i):
		return
	dots |= 1<<i
	collect(g,place*3+i)

func button(t,r:Rect2,id:int) -> void:
	t._action(r,"","","TRILHA" if id<10 else "MIRANTE",t.g.label("toy") if id<10 else t.g.label("run"),Color("386470"))
	t.hot.append([r,"trilha",id])

func rating(h,pos:Vector2,id:int) -> void:
	for j in 3:
		var p:=pos+Vector2((j-1)*14,0)
		var got:bool=id*3+j in Save.data.luzes
		h.draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),Hud.INK)
		for i in 5:
			var w:int=[0,1,5,3,3][i]
			h.draw_rect(Rect2(p+Vector2(-w,i*2-5),Vector2(w*2+1,2)),Hud.GOLD if got else Color("695481"))

func album(t) -> void:
	var n:int=Save.data.luzes.size()
	var h=t.h
	Moldura.panel(h,Rect2(6,191,468,33),Moldura.NIGHT,Hud.TEAL)
	rating(h,Vector2(34,207),t.map_i)
	PixelFont.draw(h,Vector2(60,202),"%02d/30"%n,Hud.GOLD)
	var reward:String="5 LUZES   1 FRUTA" if n<5 else ("15 LUZES   VIDA 75%" if n<15 else ("20 LUZES   2 FRUTAS" if n<20 else ("30 LUZES   MIRANTE" if n<30 else "MIRANTE ABERTO")))
	PixelFont.draw(h,Vector2(113,202),reward,Hud.CREAM)
	button(t,Rect2(366,195,103,25),t.map_i)
	if n==30:
		button(t,Rect2(248,195,112,25),10)

func pause_badge(h,g) -> void:
	Moldura.panel(h,BADGE,Moldura.NIGHT,Hud.GOLD)
	PixelFont.draw(h,Vector2(384,50),"FARO DA FLOR",Hud.CREAM)
	rating(h,Vector2(424,78),g.point)
	PixelFont.draw(h,Vector2(385,94),g.label("toy")+" TRILHA",Hud.TEAL)

const SCENES := ["parede_p0","parede0_v002","parede_t1","parede_v0","parede_e1","achados_fundo","tunel1","andar1","topo","parede_m0"]
const COLORS := ["ffcb7e","f9929f","85e6fe","90eac2","d9a6ff","ff9db9","9ddafc","ffd877","ffb7da","80eece"]
var stage:Texture2D
var night:=preload("res://assets/stage/noite.png")
var star:=preload("res://assets/stage/estrela.png")

func _actor(h,who:String,pose:String,at:Vector2) -> void:
	var m:=Sheets.meta(who)
	var a:Dictionary=m.anims.get(pose,m.anims.idle)
	var f:=Sheets.frame_at(a,floori(age*a.fps)%int(a.n))
	var size:=Vector2(m.w,m.h)
	var src:=Rect2(Vector2(f%int(m.cols),f/int(m.cols))*size,size)
	var start:=at.round()-Vector2(m.ox if facing>0 else size.x-m.ox,m.oy)
	h.draw_texture_rect_region(costumes[who],Rect2(start,size*Vector2(facing,1)),src)

func _gate(h,at:Vector2,c:Color) -> void:
	for i in 15:
		var v:=Vector2.from_angle(PI+i*PI/14)
		var p:Vector2=(at+v*Vector2(23,51)).round()
		h.draw_rect(Rect2(p-Vector2(3,3),Vector2(7,7)),Hud.INK)
		h.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),c if i%2 else Hud.CREAM)
	Moldura.sign(h,"coracao",at-Vector2(0,27))

func _sniff(h,to:Vector2) -> void:
	for i in 7:
		var t:=fposmod((0.0 if Settings.still_camera else age*0.65)+i/7.0,1.0)
		var p:Vector2=((wolf-Vector2(0,20)).lerp(to,t)-Vector2(0,sin(t*PI)*18)).round()
		if p.distance_to(foot-Vector2(0,48))>23:
			h.draw_rect(Rect2(p,Vector2(2,2)),Hud.TEAL)
	Moldura.sign(h,"seta",to-Vector2(0,16))

func draw(h,g) -> void:
	var garden:=place==10
	var accent:=Hud.GOLD if garden else Color(COLORS[place])
	var tips:=""
	if garden:
		h.draw_texture(gallery,Vector2.ZERO)
		for i in 30:
			var a:=float(i)/30.0*TAU+(0.0 if Settings.still_camera else age*0.15)
			var at:Vector2=(Vector2(240,93)+Vector2.from_angle(a)*(Vector2(184,53) if not unlocked else Vector2(135,36))).round()
			h.draw_rect(Rect2(at-Vector2(3,0),Vector2(7,1)),Hud.GOLD)
			h.draw_rect(Rect2(at-Vector2(0,3),Vector2(1,7)),Color.WHITE)
		Moldura.panel(h,Rect2(124,47,232,34),Moldura.NIGHT,Hud.GOLD)
		PixelFont.centered(h,52,"MIRANTE DAS 30 LUZES",Hud.GOLD)
		PixelFont.centered(h,66,"QUE LINDO, MARIA FLOR!",Hud.CREAM)
		tips="CELEBRE AS 30 LUZES"
	else:
		h.draw_rect(Rect2(0,0,480,270),Hud.INK)
		h.draw_texture(night,Vector2(-place*34,0))
		var offset:=minf(stage.get_width()-480,(1.0-foot.x/480.0)*42+60)
		h.draw_texture(stage,Vector2(-roundf(offset),mini(0,270-stage.get_height())))
		h.draw_rect(Rect2(0,0,480,270),Color("130f3395"))
		for i in 8:
			h.draw_texture(bridge,Vector2(i*64,FLOOR_Y),accent)
		var row:Array=ROUTES[place]
		for k in range(1,5):
			if solid(k):
				h.draw_texture(bridge,location(k)-Vector2(32,0))
		if inside:
			h.draw_texture_rect_region(chest,Rect2(row[4]-Vector2(18,32),Vector2(36,32)),Rect2(36 if dots&4 else 0,0,36,32))
		elif dots&3==3:
			_gate(h,row[2],accent)
		var target:Vector2=row[4] if inside else (row[2] if dots&3==3 else (location(1) if dots&1 else Vector2(row[0],FLOOR_Y)))
		if dots&3!=3:
			h.draw_texture_rect_region(star,Rect2(target-Vector2(20,74),Vector2(40,36)),Rect2(int(age*7)%6*40,0,40,36))
		if dots!=7:
			_sniff(h,target-Vector2(0,58 if dots&3!=3 else 28))
		tips="SIGA O FARO DA FLOR" if dots&1==0 else ("PULE NA PONTE" if dots&2==0 else ("ABRA O BAÚ" if inside else "ENTRE NO ARCO"))
		if dots==7:
			tips="TRILHA COMPLETA!"
	_actor(h,"flor","walk" if moving else ("happy" if flash>0 else "idle"),wolf)
	_actor(h,"isis","jump" if platform<0 else ("run" if moving else ("win" if flash>0 else "idle")),foot)
	Moldura.panel(h,Rect2(0,0,480,29),Moldura.NIGHT,accent)
	Moldura.panel(h,PASS,Color("58446a"),Hud.CREAM)
	PixelFont.draw(h,Vector2(11,10),"VOLTAR",Hud.CREAM)
	var title:String="MIRANTE DA AMIZADE" if garden else "%02d   %s"%[place+1,Caminho.LIST[place][0]]
	PixelFont.centered(h,10,title,accent)
	Moldura.panel(h,ACTION,Color("35615d"),Hud.CREAM)
	var action_label:String="LUZES" if garden else ("MIRANTE" if Save.data.luzes.size()==30 else "REFAZER")
	PixelFont.draw(h,Vector2(380,10),g.label("toy")+" "+action_label,Hud.CREAM)
	Moldura.panel(h,Rect2(0,237,480,33),Moldura.NIGHT,accent)
	for i in 2:
		Moldura.panel(h,Rect2(6+i*58,240,52,26),Color("48365c"),Hud.TEAL)
		PixelFont.draw(h,Vector2(16+i*58,248),"ESQ." if i==0 else "DIR.",Hud.CREAM)
	if not garden:
		rating(h,Vector2(149,253),place)
	PixelFont.draw(h,Vector2(175,248),label if flash>0 else tips,accent)
	Moldura.panel(h,Rect2(362,240,112,26),Color("48365c"),Hud.GOLD)
	PixelFont.draw(h,Vector2(370,248),g.label("jump")+" PULA",Hud.CREAM)

func location(k:int) -> Vector2:
	var p:Vector2=ROUTES[place][k]
	if k==1 and place in [2,6,7] and not Settings.still_camera:
		p.x+=roundf(sin(age*2.0)*10.0)
	return p

func cue_tick(g,delta:float) -> void:
	if visited!=g.point:
		visited=g.point
		cue=7.0
	if g.banner_t<=0:
		cue=maxf(0,cue-delta)

func cue_draw(h,g) -> void:
	if cue<=0 or g.point<0 or g.banner_t>0 or g.get_tree().paused or g.locked or g.trilho.active or not g.enemies.is_empty():
		return
	Moldura.panel(h,Rect2(146,244,188,21),Moldura.NIGHT,Hud.TEAL)
	PixelFont.centered(h,249,"FLOR ACHOU UMA TRILHA!  PAUSA",Hud.CREAM)
