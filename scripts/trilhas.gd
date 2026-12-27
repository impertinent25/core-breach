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
var faro:=preload("res://scripts/faro.gd").new()
var chapters:=preload("res://scripts/faro_capitulo.gd").new()
var active := false
var place := -1
var age := 0.0
var flash := 0.0
var label := ""
var visited:=-1
var cue:=0.0
var foot := Vector2.ZERO
var wolf := Vector2.ZERO
var guia:=preload("res://scripts/trilha_flor.gd").new()
var land:=0.0
var lean:=0.0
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
	guia.reset(facing)
	land=0
	lean=0
	dots=0
	for i in 3:
		if 3*place+i in Save.data.luzes:
			dots |= 1<<i
	g.audio.sfx("menu")
	g.hud.queue_redraw()

func close(g) -> void:
	chapters.leave()
	faro.reset(g)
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
	label="Luz %02d/30   +%d moedas" % [n,amount]
	if not Save.data.run.is_empty():
		Save.data.run.stars=n
	if not Save.store():
		label="Salvamento pendente"
	flash=1.2
	return true

func input(g,e:InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("special"):
		close(g)
		return
	if chapters.chapter>=0:
		chapters.input(g,e)
		return
	if faro.choose(g,e) or chapters.door_input(g,self,e):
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
	if not active or faro.wait_for_input(g,delta):
		return
	if chapters.chapter>=0:
		chapters.step(g,delta,pad)
		return
	var old:=platform
	var old_x:=foot.x
	var previous:=location(1).x if place<10 else 0.0
	age+=delta
	land=maxf(0,land-delta)
	if place<10:
		var carry:=location(1).x-previous
		if platform==1:
			foot.x+=carry
		if guia.base==1:
			wolf.x+=carry
	old_x=foot.x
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
	moving=moving and absf(old_x-foot.x)>0.05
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
	var entered:=false
	land=0.18 if old<0 and platform>=0 else land
	if place==10:
		guia.step(self,delta,false)
		return
	if platform==0 and absf(foot.x-ROUTES[place][0])<=22:
		found(g,0)
		chapters.discover(g,place)
	if platform==1:
		found(g,1)
	if platform==2 and absf(foot.x-ROUTES[place][2].x)<19:
		inside=true
		foot=ROUTES[place][3]
		entered=true
		platform=3
		faro.gate(self)
		g.audio.sfx("energia")
	if platform==4:
		found(g,2)
	# Mantém a tolerância original de colisão de 33 px e apoia o pé de trás
	# na borda. O deslocamento visual desaparece ao decolar.
	if platform>0:
		var mid:=location(platform).x
		lean=clampf(foot.x,mid-24,mid+24)-foot.x
	else:
		lean=move_toward(lean,0,delta*90)
	guia.step(self,delta,entered)

func solid(k:int) -> bool:
	if inside:
		return k>=3
	return (k==1 and dots&1!=0) or (k==2 and dots&3==3)

func found(g,i:int) -> void:
	if dots&(1<<i):
		return
	dots |= 1<<i
	collect(g,place*3+i)
	if dots==7:
		faro.chest()

func button(t,r:Rect2,id:int) -> void:
	t._action(r,"","","Trilha" if id<10 else "Mirante",t.g.label("toy") if id<10 else t.g.label("run"),Color("386470"))
	t.hot.append([r,"trilha",id])

func rating(h,pos:Vector2,id:int) -> void:
	for j in 3:
		var p:Vector2=pos+Vector2((j-1)*14,0)
		var got:bool=id*3+j in Save.data.luzes
		# A estrela acesa tem brilho no alto e miolo cheio, a vazia é oca.
		for i in 9:
			var w:int=[0,1,1,5,4,3,3,3,3][i]
			h.draw_rect(Rect2(p+Vector2(-w-1,i-5),Vector2(w*2+3,3)),Hud.INK)
		for i in 9:
			var w:int=[0,1,1,5,4,3,3,3,3][i]
			var c:Color=(Hud.CREAM if i<4 else Hud.GOLD) if got else Color("9989ac")
			h.draw_rect(Rect2(p+Vector2(-w,i-4),Vector2(w*2+1,1)),c)
			if i>=7:
				h.draw_rect(Rect2(p+Vector2(7-i,i-4),Vector2((i-7)*2+1,1)),Hud.INK)
		if not got:
			h.draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)),Hud.INK)

static func _mid(h,x:int,y:int,text:String,tint:Color=Hud.CREAM)->void:
	PixelFont.draw(h,Vector2(x-floorf(PixelFont.width(text)*0.5),y),text,tint)

func album(t) -> void:
	var n:int=Save.data.luzes.size()
	var h=t.h
	Moldura.panel(h,Rect2(6,191,468,32),Color("302551"),Hud.TEAL)
	rating(h,Vector2(34,207),t.map_i)
	PixelFont.draw(h,Vector2(61,202),"%02d/30"%n,Hud.GOLD)
	var threshold:=5 if n<5 else (15 if n<15 else (20 if n<20 else 30))
	var prize:String="1 fruta" if n<5 else ("Vida 75%" if n<15 else ("2 frutas" if n<20 else "Mirante"))
	var reward:="Mirante aberto" if n==30 else "%d luzes   %s"%[threshold,prize]
	var w:=123 if n==30 else 230
	_mid(h,111+w/2,195,reward,Hud.CREAM)
	Moldura.fill_bar(h,Rect2(111,210,w,5),float(n)/threshold)
	button(t,Rect2(366,196,102,22),t.map_i)
	if n==30:
		button(t,Rect2(246,196,111,22),10)

func pause_badge(h,g) -> void:
	Moldura.panel(h,BADGE,Color("423265"),Hud.GOLD)
	_mid(h,425,50,"Faro da Flor",Hud.GOLD)
	rating(h,Vector2(425,76),g.point)
	var w:=0.0 if h.touch_hints() else Moldura.key(h,Vector2(386,91),g.label("toy"),g.using_pad)
	_mid(h,roundi(427+w/2),93,"Trilha",Hud.CREAM)

const SCENES := ["parede_p0","parede0_v002","parede_t1","parede_v0","parede_e1","achados_fundo","tunel1","andar1","topo","parede_m0"]
const COLORS := ["ffcb7e","f9929f","85e6fe","90eac2","d9a6ff","ff9db9","9ddafc","ffd877","ffb7da","80eece"]
var stage:Texture2D
var night:=preload("res://assets/stage/noite.png")
var star:=preload("res://assets/stage/estrela.png")

# Última linha de pixels opacos da sola em relação a oy no atlas.
# As roupas usam os mesmos pivôs e as mesmas passadas.
const SOLE := {
	"isis":{"idle":[2],"walk":[1,1,1,0,0,1,1,1,1,0,0,1],"land":[4,3,2,2],"jump":[2,1,0,1,2]},
	"flor":{"idle":[1,1,0,1,1,1,1,1],"walk":[1,-1,-2,-1,1,-1,-2,-1],"jump":[2,-2,-3,-2,-1],"pounce":[2],"bite":[1]}
}

func _actor(h,who:String,pose:String,at:Vector2) -> void:
	var isis:=who=="isis"
	var support:int=platform if isis else guia.base
	var face:int=facing if isis else guia.direction
	var clock:float=age if isis else guia.clock
	var sniff:=not isis and pose=="idle" and guia.sniff>0 and guia.sniff<0.68
	if sniff:
		pose="pounce" if fposmod(guia.sniff,0.34)<0.19 else "bite"
	var m:=Sheets.meta(who)
	var a:Dictionary=m.anims[pose]
	var index:=floori(clock*a.fps)%int(a.n)
	if pose=="jump":
		# O salto não repete o arranque no meio do voo.
		var phase:=clampf((vy+329.0)/658.0,0,1) if isis else guia.elapsed/guia.duration
		index=clampi(floori(phase*5),0,4)
	elif pose=="land":
		index=clampi(floori((0.18-land)*22),0,3)
	elif sniff:
		index=0
	var f:=Sheets.frame_at(a,index)
	var size:=Vector2(m.w,m.h)
	var src:=Rect2(Vector2(f%int(m.cols),f/int(m.cols))*size,size)
	var soles:Array=SOLE[who][pose]
	var y:=int(soles[index%soles.size()])
	var planted:=at.round()
	if isis:
		planted.x=roundf(at.x+lean)
	if support>=0:
		var half:=10 if isis else 11
		if support>0:
			half=mini(half,32-absi(int(planted.x-location(support).x)))
		if half>0:
			h.draw_rect(Rect2(planted.x-half,planted.y+1,half*2,2),Color("29163288"))
			h.draw_rect(Rect2(planted.x-half+3,planted.y+2,half*2-6,1),Color("30164472"))
	if sniff and not Settings.still_camera:
		for j in 2:
			var u:=fposmod(guia.sniff*3+j*0.5,1)
			var dust:=planted+Vector2(face*(28-u*10),-15-6*u)
			h.draw_rect(Rect2(dust.round(),Vector2(2,2)),Hud.TEAL)
	# A primeira linha do PNG da ponte é transparente. A sola toca a seguinte.
	var start:=planted-Vector2(m.ox if face>0 else size.x-m.ox,m.oy+y-1)
	h.draw_texture_rect_region(costumes[who],Rect2(start,size*Vector2(face,1)),src)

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

## A pista e todos os seus sinais usam a mesma origem, com os pés no chão.
## As barras de toque, textos e botões permanecem em coordenadas do HUD.
func frame_track(h,accent:Color,runner:float,shade:Color) -> void:
	var ratio:=Settings.WIDE_RATIO if Settings.wide_view else 1.0
	var origin:=Vector2(240,FLOOR_Y)*(1.0-ratio)
	var room:=480.0/ratio
	h.draw_rect(Rect2(0,0,480,270),Hud.INK)
	h.draw_texture_rect_region(night,Rect2(0,0,480,270*ratio),Rect2(place*34,0,room,270))
	var width:=stage.get_width()
	# Os painéis do elevador têm uma tela exata. São um plano mais distante.
	var k:=1.0 if width<room else ratio
	var x:=clampf((1.0-runner/480.0)*42+60,0.0,width-480/k)
	var dst:=Rect2(0,origin.y,480,stage.get_height()*k)
	h.draw_texture_rect_region(stage,dst,Rect2(roundf(x),0,480/k,stage.get_height()))
	h.draw_rect(Rect2(0,0,480,270),shade)
	h.draw_set_transform(origin,0.0,Vector2.ONE*ratio)
	for i in range(-1,8):
		h.draw_texture(bridge,Vector2(i*64,FLOOR_Y),accent)
	if Settings.wide_view:
		for edge in [0,480]:
			h.draw_rect(Rect2(edge-3,FLOOR_Y-15,6,16),Hud.INK)
			h.draw_rect(Rect2(edge-1,FLOOR_Y-14,2,14),accent)
			Moldura.twinkle(h,Vector2(edge,FLOOR_Y-17),accent,3)

func draw(h,g) -> void:
	if chapters.chapter>=0:
		chapters.draw(h,g,self)
		return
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
		PixelFont.centered(h,52,"Mirante das 30 luzes",Hud.GOLD)
		PixelFont.centered(h,66,"Que lindo, Maria Flor!",Hud.CREAM)
		tips="Celebre as 30 luzes"
		if Settings.wide_view:
			h.draw_set_transform(Vector2(240,FLOOR_Y)*(1.0-Settings.WIDE_RATIO),0.0,Vector2.ONE*Settings.WIDE_RATIO)
	else:
		frame_track(h,accent,foot.x,Color("130f3395"))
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
		tips="Siga o faro da Flor" if dots&1==0 else ("Pule na ponte" if dots&2==0 else ("Abra o baú" if inside else "Entre no arco"))
		if dots==7:
			tips="Trilha completa!"
	chapters.card.draw_door(h,g,self,chapters)
	_actor(h,"flor",guia.pose,wolf)
	_actor(h,"isis","jump" if platform<0 else ("walk" if moving else ("land" if land>0 else "idle")),foot)
	h.draw_set_transform(Vector2.ZERO)
	chapters.card.door_hint(h,g,self,chapters)
	Moldura.panel(h,Rect2(0,0,480,29),Color("32214e"),accent)
	Moldura.panel(h,PASS,Color("58446a"),Hud.CREAM)
	_mid(h,38,10,"Voltar",Hud.CREAM)
	var title:String="Mirante da Amizade" if garden else "%02d   %s"%[place+1,h._name(Caminho.LIST[place][0])]
	_mid(h,222,10,title,accent)
	Moldura.panel(h,ACTION,Color("26546a"),Hud.TEAL)
	var action_label:String="Luzes" if garden else ("Mirante" if Save.data.luzes.size()==30 else "Refazer")
	var w:=0.0 if h.touch_hints() else Moldura.key(h,Vector2(377,7),g.label("toy"),g.using_pad)
	_mid(h,roundi(424+w/2),10,action_label)
	Moldura.panel(h,Rect2(0,237,480,33),Color("32214e"),accent)
	for i in 2:
		Moldura.panel(h,Rect2(6+i*58,241,52,24),Color("48365c"),Hud.TEAL)
		var x:=32+i*58
		for j in 7:
			h.draw_rect(Rect2(x+(4-j if i==0 else -6+j),247+j,3,13-j*2),Hud.CREAM)
	if not garden:
		rating(h,Vector2(149,253),place)
	_mid(h,240 if garden else 265,248,label if flash>0 else tips,accent)
	Moldura.panel(h,Rect2(362,241,112,24),Color("48365c"),Hud.GOLD)
	w=0.0 if h.touch_hints() else Moldura.key(h,Vector2(370,246),g.label("jump"),g.using_pad)
	_mid(h,roundi(419+w/2),248,"Pular")

	faro.overlay(h,g)

func location(k:int) -> Vector2:
	return location_at(k,age)

func location_at(k:int,at_time:float) -> Vector2:
	var p:Vector2=ROUTES[place][k]
	if k==1 and place in [2,6,7] and not Settings.still_camera:
		p.x+=roundf(sin(at_time*2.0)*10.0)
	return p

func cue_tick(g,_delta:float) -> void:
	visited=g.point
	faro.refresh(g)
	cue=1.0 if faro.offer()>=0 else 0.0

func cue_draw(h,g) -> void:
	faro.prompt(h,g)
