extends RefCounted
## Bosque dos Sonhos. Atlas ortográficos para os recortes móveis.
## A luz respeita as bordas da peça. Efeitos físicos ficam no plano dos pés.
const ART:=preload("res://assets/bosque_v032/atlas.png")
const GESTURES:=preload("res://assets/bosque/gestos_v043.png")
const FLIGHT:=preload("res://assets/bosque/fantasmas_v043.png")
const SPIRITS:=preload("res://assets/bosque/fantasmas_v033.png")
const CLOUDS:=preload("res://assets/bosque_v035/ceu.png")
const CUMULUS:=preload("res://assets/bosque_v038/nuvens.png")
const GARLAND:=preload("res://assets/bosque_v038/estrelas.png")
const TERRAIN:=preload("res://assets/bosque_v038/pavimentos.png")
const GROVE:=preload("res://assets/bosque_v035/arvores.png")
const ORLA:=preload("res://assets/bosque_v037/orla.png")
const CASA:=Rect2(400,160,360,240)
const VELUDO:=Rect2(768,128,240,236)
const FOLHAS:=Rect2(0,0,256,64)
const FLORES:=Rect2(0,64,256,64)
const LIRIO:=Rect2(320,0,80,48)
const COGUMELO:=Rect2(256,0,64,64)
const LIGHT:=preload("res://assets/bosque_v035/lanterna.png")
const COBBLE:=preload("res://assets/bosque_v035/piso.png")
const COPA:=preload("res://assets/bosque_v035/arvores_nra.png")
const STONE:=preload("res://assets/bosque_v035/piso_nra.png")
var sky:=preload("res://scripts/luar.gd").new()
var lamps:=PackedVector2Array()
var light_map:=ShaderMaterial.new()
var water:=ShaderMaterial.new()

func setup(back:Node2D,river:Node2D,bank_node:Node2D)->void:
	light_map.shader=preload("res://scripts/luz_bosque.gdshader")
	light_map.set_shader_parameter("copa",COPA)
	light_map.set_shader_parameter("pedras",STONE)
	back.material=light_map
	bank_node.material=light_map
	back.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	water.shader=preload("res://scripts/espelho_agua.gdshader")
	river.material=water

const INK:=Color("160f2b")
const HONEY:=Color("ffc557")
const MILK:=Color("fff4bc")
const MINT:=Color("7ce5d0")
const PINK:=Color("fd82ac")
const PALE:=Color("b897eb")
const PLUM:=Color("442258")
const DOOR:=Rect2(912,88,112,146)
const CHARM:=Rect2(920,472,104,76)
const MANOR:=Rect2(540,248,304,224)
const WINDOW:=Rect2(844,248,180,224)
const ENGINE:=Rect2(416,512,412,198)
const WAGON:=Rect2(0,512,412,198)
func _piece(c:CanvasItem,r:Rect2,base:Vector2,w:float,color:=Color.WHITE,height:=0.0)->void:
	var h:=w*r.size.y/r.size.x if height==0 else height
	c.draw_texture_rect_region(ORLA,Rect2(Sheets.snap(base-Vector2(.5*w,h)),Vector2(w,h)),r,color)

func _fair(c:CanvasItem)->void:
	# Arco de bandeirolas da festa e luzes nas torres.
	var prev:=Vector2.ZERO
	for i in range(floori(left/12.)-1,ceili(right/12.)+1):
		var x:=i*12.
		var y:=8.+10.*sin(PI*posmod(i,10)/10.)
		var point:=Sheets.snap(Vector2(x,y))
		if prev!=Vector2.ZERO:c.draw_line(prev,point,Color("fcaf73"),.8)
		var hue:Color=[PINK,HONEY,MINT,PALE][posmod(i,4)]
		c.draw_colored_polygon(PackedVector2Array([point-Vector2(4,0),point+Vector2(4,0),point+Vector2(sin(t*2.+x)*1.8,7)]),hue)
		_star(c,point,hue,.8)
		prev=point
const OBJECT:={"lamp":0,"bell":2,"lever":3,"jar":4,"photo":5}
const HOME:={"chest":0,"bed":1,"clock":2,"gate":3}
var t:=0.0
var left:=0.0
var right:=0.0
var cam:=0.0
var top:=0.0

func _in(x:float,w:=60.0)->bool:
	return x>=left-w and x<=right+w

func _pic(c:CanvasItem,r:Rect2,base:Vector2,w:float,color:=Color.WHITE,height:=0.0)->void:
	var h:=w*r.size.y/r.size.x if height==0 else height
	var at:=Sheets.snap(base-Vector2(w*0.5,h))
	c.draw_texture_rect_region(ART,Rect2(at,Vector2(w,h)),r,color)

func _obj(i:int)->Rect2:
	return Rect2(432+i*64,0,64,72)

func _tree(i:int)->Rect2:
	return Rect2(180*(i%3),0,180,224)

func _star(c:CanvasItem,p:Vector2,col:Color=HONEY,size:=2.0)->void:
	var a:=Sheets.snap(p)
	c.draw_rect(Rect2(a-Vector2(size,0),Vector2(2*size+1,1)),col)
	c.draw_rect(Rect2(a-Vector2(0,size),Vector2(1,2*size+1)),col)
	c.draw_rect(Rect2(a-Vector2(.25,.25),Vector2(1.5,1.5)),MILK)

func _glow(c:CanvasItem,p:Vector2,r:float,hue:Color)->void:
	Ar.glow(c,p,Vector2.ONE*r*1.35,Color(hue,.48))

func _lamp(c:CanvasItem,lamp:Vector2,w:float)->void:
	lamps.append(lamp)
	var flicker:=.84+.10*sin(t*3+lamp.x*.06)
	Ar.glow(c,lamp,Vector2.ONE*w*2.1,Color(1,.38,.11,.40*flicker))
	Ar.glow(c,lamp,Vector2.ONE*w,Color(1,.6,.21,.34*flicker))
	var size:=Vector2(w,w*1.25)
	c.draw_texture_rect(LIGHT,Rect2(Sheets.snap(lamp-size*.5),size),false)
	Ar.glow(c,lamp,Vector2.ONE*w*.65,Color(1,.82,.32,.28*flicker))

# Frente = 0. A cada lado vêm três quartos, perfil e costas parciais.
# Lume e o eco pertencem à cena, os outros ficam presos a objetos estáveis.
const LUME:=0
const ECO:=1
const PONTE:=10
const MOVEL:=30
const RETRATO:=100
const VAGAO:=200
const JANELA:=220
var _poses:Dictionary[int,Vector2]={}
var _hero_x:=0.0
const Ar:=preload("res://scripts/atmosfera.gd")
var lume_trail:=Ar.Rastro.new()
var echo_trail:=Ar.Rastro.new()

func sample_trails(b)->void:
	lume_trail.sample(b.friend,b.age)
	echo_trail.sample(b.echo,b.age)

func reset_poses()->void:
	_poses.clear()
	lume_trail.clear()
	echo_trail.clear()

func _follow(x:float)->float:
	return clampf((_hero_x-x)/43.0,-2,2)

func _lean(speed:float)->int:
	if absf(speed)<.42:return -1
	return 0 if speed>0 else 1

func _turn(id:int,target:float)->int:
	# Um passo de cada vez, mesmo ao inverter a corrida. O relógio de
	# simulação para nas pausas, independentemente da taxa de desenho.
	var prev:Vector2=_poses.get(id,Vector2(roundf(target),t))
	if t+.001<prev.y or t-prev.y>.4:
		prev=Vector2(roundf(target),t)
	var delta:=target-prev.x
	if absf(delta)>4:delta-=8*signf(delta)
	if absf(delta)<.6:
		prev.y=t
	elif t-prev.y>=.075:
		prev=Vector2(wrapf(prev.x+signf(delta),-4,4),t)
	_poses[id]=prev
	return posmod(int(prev.x)+3,8)

func _ghost(c:CanvasItem,pos:Vector2,style:int,smile:bool,w:float,id:int,target:float,col:=Color.WHITE,pose:=-1,gesture:=-1)->void:
	var row:=posmod(style,3)*2+int(smile)
	var column:=_turn(id,target) if id>=0 else 3+roundi(target)
	var origin:=Sheets.snap(pos-Vector2(w*.5,w*.85))
	var sheet:=SPIRITS if pose<0 else FLIGHT
	if pose==1:row+=6
	if gesture>=0:
		sheet=GESTURES
		row=gesture
	c.draw_texture_rect_region(sheet,Rect2(origin,Vector2(w,w)),Rect2(column*64,row*64,64,64),col)

func _lume(b)->float:
	if b.ending:
		# Acompanha a sombra antes de se despedir de frente.
		return 0.0 if b.reunited else 2.0
	if b.quip_time>0 or b.hug>0 or (b.speech>0 and b.speaker=="Lume"):
		return 0.0
	if b.chapter==4 and b.shade.is_finite() and not b.exposed and not b.risks.is_empty():
		return 3.0 if b.shade.x>b.friend.x else -3.0
	return b.friend_yaw

func draw_friend(c:Node2D,b)->void:
	if not b.friend.is_finite():return
	t=b.age
	var smile:bool=b.quip_time>0 or b.hug>0 or b.reunited or int(t*2)%5==2
	var pose:int=-1 if b.ending or b.hug>0 or (b.speech>0 and b.speaker=="Lume") else b.friend_pose
	# O voo não muda com a dupla. Perto de um rosto, só a transparência muda.
	var opacity:=1.0
	for actor:Actor in [b.g.player,b.g.flor]:
		if c.z_index<actor.z_index:continue
		var head:=actor.position-Vector2(0,34 if actor==b.g.player else 17)
		var distance:float=(b.friend-Vector2(0,15)).distance_to(head)
		opacity=minf(opacity,.16+.84*smoothstep(15,43,distance))
	var gesture:int=-1 if b.ending or b.hug>0 or (b.speech>0 and b.speaker=="Lume") else b.friend_gesture
	_ghost(c,b.friend,0,smile,b.friend_size,LUME,_lume(b),Color(1,1,1,opacity),pose,gesture)

func _friend_shadow(c:Node2D,b)->void:
	var foot:=Vector2(b.friend.x,Actor.FRONT_Y-b.friend_z*Actor.DEPTH)
	if b.chapter==0:
		for gap in b.gaps:
			if foot.x>gap.x and foot.x<gap.y:return
	var strength:=clampf(1.2-b.friend_altitude*.008,.2,.85)
	Ar.glow(c,Sheets.snap(foot),Vector2(b.friend_size*.52,3.5),Color(.05,.04,.15,strength))

func _echo(b)->float:
	# O eco se vira conforme a trajetória gravada, não a posição atual da dupla.
	var n:=maxi(0,b.record.size()-1-roundi(b.delay*60))
	if n==0:return 0
	var dx:float=b.echo.x-b.record[maxi(0,n-4)].x
	if absf(dx)>1:return signf(dx)*1.9
	return clampf(_follow(b.echo.x),-1,1)

func _shadow(c:CanvasItem,xy:Vector2,w:float)->void:
	Ar.glow(c,Sheets.snap(xy),Vector2(w*.76,5.5),Color("0e0628d8"))

func _night(c:CanvasItem,chapter:int,dark:bool)->void:

	var hue:Color=[Color.WHITE,Color("c6edff"),Color("87678d"),Color("ffdfed"),Color("c89fef")][chapter]
	if dark:hue=Color("8653c3")
	c.draw_rect(Rect2(left-6,top-16,right-left+12,214-top),Color("070323")*hue)
	var anchor:=floorf((left-cam*.91-6)/640.0)*640.0+cam*.91
	for i in 2:
		c.draw_texture_rect(CLOUDS,Rect2(Sheets.snap(Vector2(anchor+640*i,-60)),Vector2(640,180)),false,hue)
	for i in 24:
		var x:=left+fposmod(73*i-cam*.08,374)
		var y:=top+fposmod(i*13.2+7,69)
		if sin(t*1.8+i)>0.5:_star(c,Vector2(x,y),Color("c192c7"),.8)
		else:c.draw_rect(Rect2(Sheets.snap(Vector2(x,y)),Vector2.ONE),Color("805b9a"))
	# Dois estratos de nuvens passam atrás do disco, com a borda fria mais próxima do luar.
	if chapter!=2:
		for depth in (1 if Settings.mobile_lite else 2):
			var flow:=cam*(.976-.023*depth)+t*(.8+depth*.65)
			var stride:=136.-depth*23.
			for j in range(floori((left-flow)/stride)-1,ceili((right-flow)/stride)+1):
				var x:=j*stride+flow
				var y:=(-4. if depth==0 else 19.)+sin(j*43.+depth)*11.
				var w:=135.+sin(j*2.)*23.
				var h:=42. if depth==0 else 37.
				var glow:=maxf(0.,1.-absf(x-sky.center.x)/150.)
				var tint:=Color("a1a1d8") if depth==0 else Color("8286d1")
				tint.a=.54+glow*.39 if depth==0 else .45+glow*.22
				var uv:=Rect2(posmod(j+1,3)*256,96*(1-depth),256,96)
				c.draw_texture_rect_region(CUMULUS,Rect2(Sheets.snap(Vector2(x-w*.5,y-h*.5)),Vector2(w,h)),uv,tint*hue)
		sky.draw_moon(c,ORLA,t,chapter)

func _skyline(c:CanvasItem)->void:
	# Os trilhos do parque ao longe reaparecem nos vãos entre os troncos.
	var offset:=cam*.79
	var start:=floori((left-offset-8.)/8.)
	var last:=Vector2.ZERO
	for i in range(start,ceili((right-offset)/8.)+2):
		var y:=80.+9.*sin(i*.51)+7.*sin(i*.247)
		var point:=Sheets.snap(Vector2(i*8.+offset,y))
		if i%2==0:
			c.draw_line(point,Vector2(point.x,112),Color("21133a"),1.5)
		if i>start:
			c.draw_line(last,point,Color("2b163d"),2.)
			c.draw_line(last-Vector2.DOWN,point-Vector2.DOWN,Color("b36099"),.65)
			var bulb:=Color("ffd6b8") if i%2 else Color("ff93e3")
			bulb.a=.81+.18*sin(i*1.71+t*1.9)
			var dot_pos:=Sheets.snap(point-Vector2(0,1.8))
			if not Settings.mobile_lite and i%2==0:
				Ar.glow(c,dot_pos,Vector2.ONE*3.4,Color(bulb,.25))
			c.draw_rect(Rect2(dot_pos,Vector2.ONE*1.3),bulb)
			c.draw_rect(Rect2(Sheets.snap(last.lerp(point,.5)-Vector2(0,1.8)),Vector2.ONE),bulb)
		last=point

func _trees(c:CanvasItem,chapter:int)->void:
	var factor:=cam*.72
	var start:=floorf((left-factor)/300)*300+factor
	for i in 3:
		_piece(c,Rect2(0,864,600,150),Vector2(start+150+i*300,113),300,Color("acb2efbd"),89)
	# A segunda fileira fica entre o luar e os trilhos.
	var layer:=cam*.795
	for i in range(floori((left-layer)/68.)-1,ceili((right-layer)/68.)+1):
		var x:=layer+i*68.
		var h:=77.+9.*sin(i*4.)
		var p:=Sheets.snap(Vector2(x-37.,118.-h))
		c.draw_texture_rect_region(GROVE,Rect2(p,Vector2(74,h)),_tree(posmod(i+2,3)),Color("848ed39c") if i%2 else Color("6684cbc2"))
	# A roda distante acompanha o trilho, com a névoa à frente.
	for i in range(floori((left-cam*.79)/310.)-1,ceili((right-cam*.79)/310.)):
		var hub:=Sheets.snap(Vector2(cam*.79+310*i+119,78))
		if not _in(hub.x,35):continue
		c.draw_arc(hub,26.,0.,TAU,44,Color("422352"),2.)
		c.draw_arc(hub,24.,0.,TAU,44,Color("9d588b"),.7)
		for j in 12:
			var v:=Vector2.from_angle(t*.06+TAU*j/12.)
			c.draw_line(hub,hub+v*25.,Color("572c63"),.8)
			c.draw_rect(Rect2(Sheets.snap(hub+v*26.),Vector2(2,2)),Color("ed99bd"))
		for d in [-1.,1.]:c.draw_line(hub,hub+Vector2(12.*d,34),Color("321e4b"),2.)
	_skyline(c)
	# A névoa baixa separa o parque distante das árvores da frente.
	_mist(c)

	for i in sky.boxes.size():
		var light:=Color("f2e7ff") if chapter!=1 else Color("aed5ff")
		c.draw_texture_rect_region(GROVE,sky.boxes[i],_tree(sky.cols[i]),light)
	for i in sky.boxes.size():
		if sky.cols[i]==1:continue
		var x:=sky.positions[i]
		var knot:=Vector2(x+(22 if sky.cols[i]==0 else 29),33+4*sin(i+sky.index))
		var lamp:=knot+Vector2(roundf(1.7*sin(t+i+sky.index)),13 if chapter==1 else 21.+sin(i+sky.index)*4.)
		c.draw_line(knot-Vector2(0,3),lamp,INK,1.25)
		c.draw_line(knot+Vector2(.6,0),lamp+Vector2(.6,0),Color("ab6253"),.6)
		_lamp(c,lamp,14)
	for i in range(floori(left/96.)-1,ceili(right/96.)+1):
		var x:=i*96.
		var y:=83. if chapter==1 else 114.
		_piece(c,FOLHAS,Vector2(x+48,y),112,Color("716cad"),(13. if chapter==1 else 21.)+sin(i*3.)*4.)
		_piece(c,FOLHAS,Vector2(x+61,y+1),99,Color("998fb7"),(9. if chapter==1 else 15.)+cos(i*2.)*3.)
		if chapter!=1:
			_piece(c,COGUMELO,Vector2(x+15+9.*sin(i*4.),114),16.+sin(i)*3.)
			if posmod(i,3)==1:_piece(c,COGUMELO,Vector2(x+25,115),9.)
		if chapter==4:_piece(c,FLORES,Vector2(x+48,117),96,Color("ffc5e7"),13.)

	for lamp in lamps:
		if _in(lamp.x):
			var ground:=76. if chapter==1 else 107.
			Ar.glow(c,Vector2(lamp.x,ground),Vector2(30.,12.),Color("ff8f5051"))
			for k in 4:
				var spot:=Sheets.snap(Vector2(lamp.x+sin(k*9.+lamp.x*.05)*13.,ground+sin(k)*3.))
				c.draw_rect(Rect2(spot,Vector2(1.4,.85)),Color("ffcb6a9c"))

func _floor_span(c:CanvasItem,a:float,b:float,ch:int)->void:
	if b<=a:return
	var timber:=ch in [2,3]
	const span:=640.
	for i in range(floori(a/span),ceili(b/span)):
		var x:=maxf(a,i*span)
		var end:=minf(b,(i+1)*span)
		if x>=end:continue
		var r:=Rect2(x,112,end-x,69)
		var area:=Rect2((x-i*span)*2.,138*ch,(end-x)*2.,138)
		c.draw_texture_rect_region(TERRAIN,r,area)
	# Poças de luz pequenas seguem as luminárias, sem cobrir vãos.
	for l in lamps:
		if l.x>a+18. and l.x<b-18.:
			Ar.glow(c,Vector2(l.x,126.),Vector2(20,16),Color("f591543d"))
	if ch==2:
		for y in [127,129,166,168]:c.draw_rect(Rect2(a,y,b-a,1),Color("ad6976"))
	if ch==3:
		for y in [115,173]:
			c.draw_rect(Rect2(a,y,b-a,3),Color("29204a"))
			c.draw_rect(Rect2(a,y,b-a,1),Color("ffae6d"))
	if ch==4:
		for j in range(ceili(a/24.),floori(b/24.)):
			var x:=j*24.+12.
			c.draw_line(Vector2(x-12,174),Vector2(x,169),Color("dd907e"),1.)
			c.draw_line(Vector2(x+12,174),Vector2(x,169),Color("dd907e"),1.)
			_star(c,Vector2(x,170),PINK,1.3)
	if ch==1:
		for j in range(ceili(a/13),ceili(b/13)):
			var y:=118+posmod(j*31,57)
			var dx:=j*13+3*sin(t+j)
			c.draw_rect(Rect2(dx,y,3+sin(j)*2,1),Color("8adfdb64"))
	c.draw_rect(Rect2(a,112,b-a,2),Color("352049"))
	c.draw_rect(Rect2(a,114,b-a,1),Color("79618a"))
	if ch<2:_ground_life(c,a,b,ch)

	if not timber:
		for j in range(floori(a/24.),ceili(b/24.)):
			var x:=maxf(j*24.,a)
			var end:=minf((j+1)*24.-1.,b)
			if end<=x:continue
			var hue:=Color("8194bd") if j%2 else Color("b19fcd")
			c.draw_rect(Rect2(x,112,end-x,2.5),hue)
			c.draw_rect(Rect2(x,112,end-x,.9),Color("e9dbeb"))
			c.draw_rect(Rect2(x,115,end-x,1.4),Color("130e31b3"))

## Miudezas no chão de pedra da Ponte e do Lago: musgo, cogumelos, pétalas e poças.
## Tudo parado ou quase, sorteado pela posição, para o piso não parecer um muro liso.
func _ground_life(c:CanvasItem,a:float,b:float,ch:int)->void:
	var moss:=Color("3d8f7a") if ch==0 else Color("7fd6c4")
	var deep:=Color("1d4a55") if ch==0 else Color("2c7f8a")
	for j in range(floori(a/29.),ceili(b/29.)):
		var n:=posmod(j*7919+ch*131,97)
		var x:=j*29.+n%23
		if x<a+7. or x>b-7. or not _in(x,12):continue
		var y:=121.+posmod(n*37,52)
		var p:=Sheets.snap(Vector2(x,y))
		match n%6:
			0,1:
				c.draw_rect(Rect2(p+Vector2(-4,0),Vector2(9,2)),Color("0f0a2a8c"))
				_piece(c,COGUMELO,p+Vector2(0,1),7.+n%4)
			2:
				for k in 4:
					var h:=2.+posmod(n+k*3,3)
					c.draw_rect(Rect2(p+Vector2(k*2-4,-h),Vector2(1,h)),moss if k%2 else deep)
				c.draw_rect(Rect2(p+Vector2(-5,0),Vector2(10,1)),deep)
			3:
				for k in 3:
					c.draw_rect(Rect2(p+Vector2(k*4-5,posmod(n+k,3)),Vector2(2,1)),PINK if k!=1 else HONEY)
			4:
				c.draw_rect(Rect2(p+Vector2(-7,0),Vector2(14,3)),Color("160f2b9e"))
				c.draw_rect(Rect2(p+Vector2(-6,1),Vector2(12,1)),Color("5a6fb49e"))
				c.draw_rect(Rect2(p+Vector2(-3+2.*sin(t*.9+j),0),Vector2(4,1)),Color("c8d6ffb0"))
			5:
				c.draw_rect(Rect2(p+Vector2(-6,0),Vector2(5,2)),deep)
				c.draw_rect(Rect2(p+Vector2(-2,-1),Vector2(6,2)),moss)
				c.draw_rect(Rect2(p+Vector2(3,0),Vector2(4,2)),deep)
	# Moita escura na beira de baixo: corta a altura da pedra e fecha o quadro.
	for j in range(floori(a/88.),ceili(b/88.)):
		var x:=j*88.+44.
		if x<a+30. or x>b-30. or not _in(x,60):continue
		_piece(c,FOLHAS,Vector2(x,184),104,Color("8f86cf"),15.+3.*sin(j*2.))
		if posmod(j,2)==0:_piece(c,FLORES,Vector2(x+9,185),80,Color("e6c8f0"),11.)

func _quay(c:CanvasItem,x:float,d:float)->void:
	if not _in(x,22):return
	var a:=x if d>0 else x-2
	c.draw_rect(Rect2(a,115,2,66),Color("94ace979"))
	for j in 6:
		var y:=119+j*10
		var p:=Vector2(x-d*3,y)
		Ar.glow(c,p,Vector2(6,14),Color("0b07286b"))
		c.draw_rect(Rect2(p.x-1,y,4+sin(t*2+j),.85),Color("93ddff8c"))
	# A hera cresce sobre a quina e se afina antes da zona de combate.
	for i in 3:
		var root:=Vector2(x+d*(2+i*4),115)
		for j in (6-i*2):
			var v:=Vector2(d*(1.7 if j%2 else -1.7),j*2.4)
			var h:=Color("195068") if j%2 else Color("26667d")
			c.draw_rect(Rect2(root+v-Vector2(1,0),Vector2(3,3)),Color("100d31"))
			c.draw_rect(Rect2(root+v-Vector2(1,0),Vector2(3,2)),h)
			c.draw_rect(Rect2(root+v,Vector2(1,1)),Color("62c5b6"))
	_star(c,Vector2(x+d*2,113),HONEY,2.)

func reflection(c:Node2D,b)->void:
	if b.chapter==1:
		c.draw_rect(Rect2(left-6,81,right-left+12,100),Color.WHITE)
	elif b.chapter==0:
		for gap in b.gaps:
			if gap.x<=right+6 and gap.y>=left-6:
				c.draw_rect(Rect2(gap.x,112,gap.y-gap.x,69),Color.WHITE)

func _river(c:CanvasItem,a:float,b:float,net:bool)->void:
	var y:=112 if net else 81
	# O reflexo das lâmpadas distantes se estende em riscos dourados.
	for l in lamps:
		if l.x<a+6 or l.x>b-6:continue
		var h:=62 if net else 28
		var k:=l.x*.21
		Ar.glow(c,Vector2(l.x,y+h*.43),Vector2(6,h*.63),Color("ff924b48"))
		for n in (8 if Settings.mobile_lite else 16):
			var pulse:=sin(t*2.7+k+n*4.31)
			var w:=6.6+4.2*pulse
			var pt:=Vector2(l.x+2*sin(t*1.9+n*.78+k)-w*.5,y+3+n*h/16.0)
			c.draw_rect(Rect2(Sheets.snap(pt),Vector2(w,1.15)),Color(1,.72,.42,.76+pulse*.22))
	if not net:
		for j in range(floori(a/76.),ceili(b/76.)):
			var p:=Sheets.snap(Vector2(j*76.+19.+sin(t*.8+j)*2.,94.+sin(j*32.)*6.+cos(t+j)))
			Ar.glow(c,p,Vector2(15,3),Color("fda7ed66"))
			_piece(c,LIRIO,p,20.+6.*sin(j*2.))
			c.draw_line(p-Vector2(10,0),p+Vector2(10,0),Color("76e3f893"),.8)
		return
	c.draw_texture_rect(GARLAND,Rect2(a,159,b-a,22),false,Color("f4efd8"))

func _hall(c:CanvasItem,b)->void:
	c.draw_rect(Rect2(left-8,top-10,right-left+16,130-top),Color("271335"))
	for j in range(floori(left/10)-1,ceili(right/10)+1):
		c.draw_rect(Rect2(j*10,top-8,4,130-top),Color("361943"))
	for j in range(floori(left/120.0)-1,ceili(right/120.0)+1):
		var x:=j*120
		_piece(c,Rect2(0,128,240,256),Vector2(x+60,112),120,Color("e5bcdd"),129.)
		if posmod(j,3)==0:
			# O crescente e as estrelas já estão atrás das travessas na própria pintura.
			_pic(c,WINDOW,Vector2(x+60,110),93,Color("e0ccf6"))
			_piece(c,VELUDO,Vector2(x+60,111),120)

		else:
			var portrait:=Rect2(x+31,12,61,67)
			c.draw_rect(portrait.grow(3),INK)
			c.draw_rect(portrait.grow(2),Color("b9714b"))
			c.draw_rect(portrait.grow(1),Color("71333a"))
			c.draw_rect(portrait,Color("341a46"))
			_piece(c,Rect2(876,792,140,160),Vector2(x+61,83),70,Color("ffd6bf"),75.)
			_ghost(c,Vector2(x+61,65),j,int(t*.75+j)%4==0,46,RETRATO+j,_follow(x+61)*.65,Color("c893a8"))
			_star(c,Vector2(x+61,11),HONEY,3)
			for d in [-1,1]:
				for edge in [13,77]:_star(c,Vector2(x+61+d*29,edge),HONEY,1.4)
		for y in [3,105]:
			c.draw_rect(Rect2(x,y,120,2),Color("7c3850"))
			c.draw_rect(Rect2(x,y+2,120,1),Color("cc7958"))
		c.draw_rect(Rect2(x,top-8,8,120-top),INK)
		c.draw_rect(Rect2(x+2,top-8,4,120-top),Color("63273f"))
		_glow(c,Vector2(x+4,58),15,HONEY)
		_pic(c,_obj(1),Vector2(x+4,72),22)
	for tile in b.tiles:
		if not _in(tile.x,140):continue
		var x:float=tile.x+tile.w*.5
		_piece(c,Rect2(0,128,240,256),Vector2(x,112),tile.w,Color("ddb3d3"),122.-top)
		_pic(c,WINDOW,Vector2(x,114),tile.w,Color("ffd0cd"))
		_piece(c,VELUDO,Vector2(x,114),tile.w,Color("fdd6de"),116.)
		for y0 in [-7.,-5.]:c.draw_rect(Rect2(x-tile.w*.5,y0,tile.w,1),Color("af6957"))
		c.draw_line(Vector2(x-tile.w*.5,108),Vector2(x+tile.w*.5,108),HONEY,2)
		for side in [-1,1]:
			c.draw_line(Vector2(x+side*tile.w*.5,top-6),Vector2(x+side*tile.w*.5,112),Color("a95360"),3)

func _mist(c:CanvasItem)->void:
	for i in 6:
		var x:=left+fposmod(i*93+cam*.12+t*2,552)-95
		Ar.glow(c,Vector2(x,92+7*sin(i+t*.5)),Vector2(112,28),Color("ac8dff48"))

func _train(c:CanvasItem,b)->void:
	_mist(c)

	var offset:=cam*.6+t*28
	var base:=floorf((left-offset)/156)*156+offset
	for j in 4:
		var x:=base+j*156
		c.draw_rect(Rect2(x,42,10,72),Color("171332"))
		for y in [54,106]:c.draw_rect(Rect2(x,y,157,3),Color("786499"))
		if b.other:
			_piece(c,CASA,Vector2(x+84,102),132,Color("b27de4"))
			_ghost(c,Vector2(x+67,44+6*sin(t*2+j)),j,true,29,JANELA+posmod(roundi((x-offset)/156),4),3.8*maxf(0,sin(t*1.7+(x-offset)*.016)),Color("bafbf8b2"))
		else:
			c.draw_texture_rect_region(GROVE,Rect2(Sheets.snap(Vector2(x+27,8)),Vector2(86,107)),_tree(j%2),Color("8ccbcfa8"))
	var x:float=left+fposmod(425+t*37-cam*.34,916)-113
	for k in range(3,-1,-1):
		var pos:=x-k*188
		if _in(pos,125):
			_piece(c,WAGON if k else ENGINE,Vector2(pos,110),206,Color("bc82ea") if b.other else Color.WHITE,99)
			if k:
				for j in [0,2]:
					_ghost(c,Vector2(pos-35+j*35,65+sin(t*4+j)),j+k,int(t*2+k+j)%4==0,21,VAGAO+3*k+j,_follow(pos-35+j*35),Color("dda3e2") if b.other else Color("ffe2da"))
			if not k:
				for j in 6:
					var at:=Vector2(pos+44-j*12,30-j*4+3*sin(t*5+j*1.5))
					_piece(c,Rect2(836,520,154,118),at,24+j*5,Color("dcacf5cb"))
	var tone:=Color("ef76bc") if b.other else HONEY
	for j in range(floori(left/74.0)-1,ceili(right/74.0)+1):
		var px:=74*j
		c.draw_rect(Rect2(px,top-8,5,120-top),Color("191533"))
		c.draw_rect(Rect2(px,top-8,1,120-top),tone)
		_piece(c,Rect2(240,160,148,256),Vector2(px+37,112),74,Color("cf86bf") if b.other else Color.WHITE,132.)
		_lamp(c,Vector2(px+3,13),12.)
		_piece(c,Rect2(874,960,104,64),Vector2(px+4,102),31.)
		_piece(c,Rect2(876,720,48,64),Vector2(px+4,112),11.)

# Os seis esconderijos viajam com o tapete. Só o relógio da sala e o
# índice fixo determinam a animação local, inclusive fora da câmera.
static func _peek_phase(seconds:float,prop_id:int)->float:
	var slot:=prop_id >> 1
	return seconds*(2.06+.13*posmod(slot*5,6))+slot*2.4

func _prop(c:CanvasItem,o:Dictionary,chapter:int,prop_id:int)->void:
	var kind:String=o.kind
	var base:=Vector2(o.x,o.y)
	if not _in(base.x):return
	var on:bool=o.on
	var moving_hideout:=chapter==2 and bool(o.get("shake",false))
	var phase:=_peek_phase(t,prop_id) if moving_hideout else 0.0
	var pulse:=sin(phase) if moving_hideout else sin(t*4+base.x)
	var w:float=clampf(o.w,26,58)
	var shake:bool=o.get("shake",false) and not on
	if kind=="photo" and on:return
	_shadow(c,base,w)
	if kind in ["lamp","photo","jar","gate"] or not on:
		var tint:=MINT if on else HONEY
		_glow(c,base-Vector2(0,w*.65),w*.9+pulse*2,tint)
	if HOME.has(kind):
		var i:int=HOME[kind]
		var nudge:=roundf(sin(phase*2.)*smoothstep(-.1,.8,pulse)) if shake else 0.
		var pivot:=base+Vector2(nudge,3)
		var h:=w*1.5
		if shake:
			var peek:=phase*.69+prop_id*.33
			var ghost_pos:=base-Vector2(6*cos(peek),h*(.32 if kind=="bed" else .65)+5.5*pulse+1.5*sin(peek))
			_ghost(c,ghost_pos,i,pulse<0,31+roundf(2*sin(peek)),MOVEL+prop_id,_follow(base.x)*.8+.6*cos(peek),Color.WHITE,_lean(cos(peek)))
		_pic(c,Rect2(576+112*i,72,112,164),pivot,w+7,Color.WHITE,h)
		if kind=="gate":
			if on:
				_glow(c,base-Vector2(0,h*.36),w*.4,MINT)
				for k in 6:
					var a:=t*2+k*PI/3
					_star(c,base+Vector2(8*cos(a),-h*.36+sin(a)*15),MINT,1.5)
			else:_pic(c,CHARM,base-Vector2(0,11),21)
		elif chapter==2 and on and o.get("shake",false):
			_ghost(c,base+Vector2(0,-h*.67+pulse*2),i,true,28,MOVEL+prop_id,0.0)
	elif OBJECT.has(kind):
		var index:int=OBJECT[kind]
		if kind=="lamp" and on:index=1
		if kind=="photo":
			if on:return
			w=23
			base.y+=roundf(pulse*2)-4
		if kind=="bell":
			c.draw_line(Vector2(base.x,top-4),base-Vector2(0,w*.87),Color("759c83"),1)
		_pic(c,_obj(index),base+Vector2(0,3),w,Color.WHITE if on or kind!="jar" else Color("c594e4"))
		if kind=="bell":
			var rim:=base-Vector2(0,w*.20)
			Ar.glow(c,rim,Vector2(w*.39,4.),Color("ffcf7048"))
			c.draw_line(rim-Vector2(w*.23,0),rim+Vector2(w*.23,0),Color("f9c65d"),1.)
			_star(c,rim-Vector2(w*.12,w*.25),MILK,1.)
		if kind=="jar" and on:_ghost(c,base+Vector2(0,-w+3*pulse),0,true,24,MOVEL+prop_id,_follow(base.x))
	else:
		_pic(c,CHARM,base,w)
	if not on and (kind not in HOME or shake):
		_star(c,base-Vector2(.3*w,w+4+pulse*2),HONEY,2.0)

## Surpresa de cada capítulo, uma vez, ao resolver a terceira parada. Tudo lento e sem clarão.
func _surprise(c:CanvasItem,b,q)->void:
	# Acompanha a tela: a criança pode sair correndo e ainda assim vê a surpresa.
	var x:float=(left+right)*.5
	var u:float=1.-q.party/q.PARTY
	var fade:float=smoothstep(0.,.12,u)*(1.-smoothstep(.82,1.,u))
	match b.chapter:
		0:
			# Os vaga-lumes sobem juntos e desenham um coração no céu.
			for k in 16:
				var a:float=k*TAU/16.
				var heart:=Vector2(16*pow(sin(a),3),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)))*1.5
				var from:=Vector2(x+(k-8)*9,b.FLOOR-20)
				var at:=from.lerp(Vector2(x,b.FLOOR-78)+heart,smoothstep(0.,.45,u))+Vector2(0,2*sin(t*3+k))
				_glow(c,at,7,Color(HONEY,fade))
				c.draw_rect(Rect2(Sheets.snap(at)-Vector2(1,1),Vector2(3,3)),Color(MILK,fade))
		1:
			# Um peixe de luz salta por cima das flores.
			var k:float=clampf(u/.55,0.,1.)
			var at:=Vector2(x-80+160*k,b.FLOOR-34-sin(PI*k)*52)
			Ar.glow(c,Vector2(at.x,b.FLOOR),Vector2(14,3),Color("0e062890"))
			if k<1:
				var o:=Sheets.snap(at)
				var nose:float=1. if k<.5 else -1.
				_glow(c,at,16,MINT)
				c.draw_rect(Rect2(o-Vector2(9,4),Vector2(19,8)),INK)
				c.draw_rect(Rect2(o-Vector2(7,6),Vector2(14,12)),INK)
				c.draw_rect(Rect2(o-Vector2(8,3),Vector2(17,6)),MINT)
				c.draw_rect(Rect2(o-Vector2(6,5),Vector2(12,10)),MINT)
				c.draw_rect(Rect2(o-Vector2(6,5),Vector2(12,3)),Color("c9fff2"))
				c.draw_rect(Rect2(o+Vector2(-3,-9),Vector2(5,3)),Color("4fbfae"))
				c.draw_colored_polygon(PackedVector2Array([o+Vector2(-8,0),o+Vector2(-15,-6+nose*2),o+Vector2(-15,6+nose*2)]),Color("4fbfae"))
				c.draw_rect(Rect2(o+Vector2(4,-2),Vector2(2,2)),INK)
			for j in 6:
				var drop:=Vector2(x+(-80 if j<3 else 80)+(j%3-1)*7,b.FLOOR-4-absf(sin(PI*clampf(u*2.2-(.0 if j<3 else 1.1),0.,1.)))*(10+j%3*5))
				_star(c,drop,MILK,1.)
		2:
			# Os três fantasminhas saem dos retratos e dançam em fila.
			for i in 3:
				var at:=Vector2(x-90+i*34+u*110,b.FLOOR-26+20*smoothstep(0.,.2,u)-absf(sin(t*6+i))*7)
				_shadow(c,Vector2(at.x,b.FLOOR),18)
				_ghost(c,at,2+i,true,26,TAREFA+40+i,1.5,Color(1,1,1,fade))
				_star(c,at-Vector2(0,30),Color(HONEY,fade),1.5)
		3:
			# A fumaça do apito sobe em forma de coração.
			for k in 10:
				var a:float=k*TAU/10.
				var heart:=Vector2(16*pow(sin(a),3),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)))*1.7
				_piece(c,Rect2(836,520,154,118),Vector2(x,b.FLOOR-66-u*14)+heart*smoothstep(0.,.35,u),24,Color(1.,.80,.90,.95*fade))
				_star(c,Vector2(x,b.FLOOR-78-u*14)+heart*smoothstep(0.,.35,u),Color(PINK,fade),1.5)
		4:
			# Os amigos fazem uma roda de estrelas em volta da dupla.
			var mid:Vector2=b.g.player.position-Vector2(0,26)
			for k in 14:
				var a:float=k*TAU/14.+t*.8
				_star(c,mid+Vector2(cos(a),.4*sin(a))*(26+34*smoothstep(0.,.5,u)),Color([PINK,MINT,HONEY][k%3],fade),2.)

## Brincadeiras do caminho (scripts/bosque_tarefas.gd). Tudo o que flutua tem sombra no piso.
const TAREFA:=300
func _tasks(c:CanvasItem,b)->void:
	var q=b.tarefas
	for s in q.spots:
		if not _in(s.x,90):continue
		var live:bool=not s.done and q.index==s.n
		var pop:float=s.flash*2.
		match s.kind:
			"vagalume":
				var base:=Vector2(s.x,b.FLOOR)
				_shadow(c,base,22)
				if s.done:_glow(c,base-Vector2(0,17),24,HONEY)
				_pic(c,_obj(1 if s.done else 0),base+Vector2(0,3),30,Color.WHITE if s.done else Color("d6c8f2"))
				for i in s.need:
					if s.bits[i]:
						var a:float=t*2.4+i*TAU/s.need
						_star(c,base+Vector2(11*cos(a),-17+5*sin(a)),HONEY,1.2)
						continue
					var fly:Vector2=q.firefly(s,i,t)
					var at:=Vector2(fly.x,b.FLOOR-fly.y)
					Ar.glow(c,Vector2(fly.x,b.FLOOR),Vector2(7,2.5),Color("0e062890"))
					_glow(c,at,18+2*sin(t*5+i),HONEY if live else Color("8c84b8"))
					var o:=Sheets.snap(at)
					var flap:float=float(int(t*9+i)%2)
					for side in [-1,1]:
						c.draw_rect(Rect2(o+Vector2(side*6-2,-6-flap*2),Vector2(5,4)),INK)
						c.draw_rect(Rect2(o+Vector2(side*6-1,-5-flap*2),Vector2(3,2)),Color("d7f6ff"))
					c.draw_rect(Rect2(o-Vector2(5,3),Vector2(11,10)),INK)
					c.draw_rect(Rect2(o-Vector2(4,2),Vector2(9,3)),Color("5b3a7a"))
					c.draw_rect(Rect2(o-Vector2(4,-1),Vector2(9,5)),HONEY if live else Color("b7a9d8"))
					c.draw_rect(Rect2(o-Vector2(3,-2),Vector2(4,2)),MILK)
					c.draw_rect(Rect2(o+Vector2(-3,-1),Vector2(1,1)),MILK)
					c.draw_rect(Rect2(o+Vector2(2,-1),Vector2(1,1)),MILK)
					if live and int(t*3+i)%2==0:_star(c,at+Vector2(9,-9),MILK,1.)
			"flor":
				for i in 3:
					var base:=Vector2(q.bit_x(s,i),b.FLOOR+3)
					var open:bool=s.bits[i]
					var hot:bool=live and q.lit(s)==i
					if hot:_glow(c,base-Vector2(0,5),15+2*sin(t*5),HONEY)
					elif open:_glow(c,base-Vector2(0,5),11,MINT)
					_piece(c,LIRIO,base,32.,Color.WHITE if open or hot else Color("8f86bd"))
					if open:_star(c,base-Vector2(0,13+pop*3),PINK,2.)
					if hot:
						var y:float=base.y-25-absf(sin(t*4))*5
						c.draw_colored_polygon(PackedVector2Array([Sheets.snap(Vector2(base.x-5,y)),Sheets.snap(Vector2(base.x+5,y)),Sheets.snap(Vector2(base.x,y+6))]),HONEY)
			"retrato":
				for i in 3:
					var x:float=q.bit_x(s,i)
					var laugh:bool=s.done or (live and q.lit(s)==i)
					var bob:float=roundf(sin(t*7)*1.5) if laugh else 0.
					if q.wrong>0 and s.miss==i:x+=roundf(sin(t*40)*1.5)
					var base:=Vector2(x,b.FLOOR)
					_shadow(c,base,22)
					for side in [-1,1]:
						c.draw_line(base+Vector2(side*9,0),base+Vector2(side*3,-24),INK,3)
						c.draw_line(base+Vector2(side*9,0),base+Vector2(side*3,-24),Color("9a5a3c"),1)
					var frame:=Rect2(Sheets.snap(Vector2(x-12,b.FLOOR-52+bob)),Vector2(24,30))
					if laugh:_glow(c,frame.get_center(),17,HONEY if not s.done else MINT)
					c.draw_rect(frame.grow(2),INK)
					c.draw_rect(frame.grow(1),Color("d99a4e"))
					c.draw_rect(frame,Color("3a1d4c"))
					_ghost(c,Vector2(x,frame.end.y-1),s.n+i,laugh,25,-1,0.,Color.WHITE if laugh else Color("c7a6cf"))
					if laugh and int(t*3)%2==0:_star(c,Vector2(x+9,frame.position.y-4),HONEY,1.5)
			"apito":
				var pull:float=roundf(pop*7)
				var knob:=Vector2(s.x,b.FLOOR-47+pull)
				Ar.glow(c,Vector2(s.x,b.FLOOR),Vector2(9,3),Color("0e062890"))
				c.draw_line(Vector2(s.x,top-6),knob,INK,3)
				c.draw_line(Vector2(s.x,top-6),knob,Color("e0b25a"),1)
				if live:_glow(c,knob,10+sin(t*5),HONEY)
				c.draw_rect(Rect2(Sheets.snap(knob)-Vector2(5,0),Vector2(11,8)),INK)
				c.draw_rect(Rect2(Sheets.snap(knob)-Vector2(4,-1),Vector2(9,6)),Color("e8574f") if not s.done else MINT)
				c.draw_rect(Rect2(Sheets.snap(knob)-Vector2(3,-2),Vector2(3,2)),MILK)
				for i in 3:
					_star(c,Vector2(s.x-10+i*10,b.FLOOR-62),HONEY if i<s.got else Color("a99be0"),1.5)
					# Cada apito acorda um passageiro, que fica acenando ao lado da corda.
					if i<s.got:
						var seat:=Vector2(s.x+[-34,34,-58][i],b.FLOOR-2)
						var hop:float=absf(sin(t*4+i*1.3))*4+(pop*8 if i==s.got-1 else 0.)
						_shadow(c,seat,18)
						_ghost(c,seat-Vector2(0,hop),i+1,true,25,TAREFA+20+s.n*3+i,_follow(seat.x),[Color("ffe2da"),Color("c9f4ff"),Color("f6d0ff")][i])
						_star(c,seat-Vector2(0,30+hop),HONEY,1.5)
				if s.flash>0:
					for j in 3:
						_piece(c,Rect2(836,520,154,118),Vector2(s.x-14+j*14,top+18+j%2*6-(.5-s.flash)*14),22+j*4,Color("f3e6ffb0"))
			"amigo":
				if s.done:continue
				var base:=Vector2(s.x,b.FLOOR)
				# O amigo dá um pulinho de tempos em tempos: é o convite para pular junto.
				var beat:float=fposmod(t,1.5)
				var hop:float=sin(PI*beat/.5)*13 if live and beat<.5 else 0.
				_shadow(c,base,34)
				_ghost(c,base+Vector2(0,-12-hop-2*sin(t*3)),s.n,hop>0 or pop>0,27,TAREFA+s.n,_follow(s.x),Color("d9c8ff"))
				_piece(c,FOLHAS,base+Vector2(0,4),50.)
				if live:
					var y:float=base.y-50-hop*.5
					c.draw_colored_polygon(PackedVector2Array([Sheets.snap(Vector2(base.x-5,y+6)),Sheets.snap(Vector2(base.x+5,y+6)),Sheets.snap(Vector2(base.x,y))]),PINK)
					for i in s.need:
						_star(c,base+Vector2((i-(s.need-1)*.5)*10,-58),HONEY if i<s.got else Color("a99be0"),1.5)
	if q.party>0:_surprise(c,b,q)
	for f in q.line:
		if not _in(f.x,30):continue
		var pos:=Vector2(f.x,b.FLOOR-9-3*sin(t*3+f.i))
		_shadow(c,Vector2(f.x,b.FLOOR),18)
		_ghost(c,pos,f.style,true,25,TAREFA+10+f.i,_follow(f.x),Color("e6dcff"))

func _bridge(c:CanvasItem,b)->void:
	if b.chapter==0:
		# Varal alto com catenária. Base: rede e margem reais da travessia.
		for gap in b.gaps:
			if gap.x>right or gap.y<left:continue
			for edge in [gap.x,gap.y]:
				c.draw_line(Vector2(edge,top-1.),Vector2(edge,31),Color("89516c"),1.)
				c.draw_circle(Vector2(edge,31),1.6,Color("ffbb70"))
			for i in range(15):
				var x:float=gap.x+i*388.0/15
				var y:=31+9*sin(PI*i/15)
				c.draw_line(Vector2(x,y),Vector2(x+388.0/15,31+9*sin(PI*(i+1)/15)),Color("d7906b"),.75)
				if i%3==1:
					_lamp(c,Vector2(x,y+6),12)
	var j:=0
	for tile in b.tiles:
		j+=1
		var x:float=tile.x+tile.w*.5
		if not _in(x,tile.w):continue
		var y:float=tile.y
		var w:float=tile.w
		var on:bool=tile.on
		var carpet:bool=b.chapter==2
		var tilt:=sin(t*2+j)*2
		if not on and not carpet:
			var swing:=t*(1.7+.09*(j%3))+j*2.2
			var foot:=Vector2(x+6*cos(swing),y+4+tilt+3*sin(swing))
			_shadow(c,Vector2(x,y+14),w*.6)
			_ghost(c,foot,j-1,false,40+roundf(2*sin(swing)),PONTE+j,_follow(x)+.5*cos(swing),Color.WHITE,_lean(cos(swing)))
			_star(c,foot-Vector2(-19,33),MILK,2)
			for i in range(0,int(w)-4,6):c.draw_rect(Rect2(tile.x+i,y+9,4,1),Color("afbed1"))
			continue
		_shadow(c,Vector2(x,y+19),w*.85)
		var crop:=Rect2(400,80 if carpet else 0,256,80)
		_piece(c,crop,Vector2(x,y+20),w+5,Color.WHITE,40)
		for side in [-1.,1.]:
			var pin:=Vector2(x+side*(w*.5-2.),y-15.)
			Ar.glow(c,pin,Vector2(5,5),Color("ff8e5189"))
			_star(c,pin,MILK,1.3)
		if not carpet:
			_ghost(c,Vector2(x,y+23),j-1,true,23,PONTE+j,_follow(x)*.6)
			for p in [-1,1]:_star(c,Vector2(x+p*(w*.5-6),y-17+tilt),HONEY,1.4)

func _boss(c:CanvasItem,b)->void:
	if not b.shade.is_finite():return
	var p:Vector2=b.shade
	_shadow(c,p,75)
	var pose:=2 if b.exposed else 0
	if not b.exposed:
		for risk in b.risks:
			if risk.t>.55 and risk.t<1.13:pose=1
	var bob:=roundf(1.6*sin(t*3.3))
	_pic(c,Rect2(192*pose,72,192,168),p+Vector2(0,4+bob),114,Color.WHITE,110)
	if b.exposed:
		for j in 7:
			var a:=t*3+j*TAU/7
			_star(c,p+Vector2(cos(a)*31,-96+sin(a)*5),HONEY,2)
	else:
		_pic(c,CHARM,p-Vector2(0,37-bob),19)

func draw(c:Node2D,b)->void:
	t=b.age
	_hero_x=b.g.player.world_x
	cam=b.g.cam_x
	left=cam+b.g.view_left
	right=cam+b.g.view_right
	top=b.g.view_top-b.g.cam_y-5
	var ch:int=b.chapter
	var dark:bool=ch==3 and b.other
	lamps.clear()
	sky.prepare(GROVE,cam,left,right,ch)
	light_map.set_shader_parameter("lua",sky.center.x)
	light_map.set_shader_parameter("relogio",t)
	water.set_shader_parameter("relogio",t)
	water.set_shader_parameter("lua",sky.center.x)
	water.set_shader_parameter("margem",81.0 if ch==1 else 112.0)
	water.set_shader_parameter("leve",Settings.mobile_lite)
	_night(c,ch,dark)
	match ch:
		2:_hall(c,b)
		3:_train(c,b)
		_:
			_trees(c,ch)
			if ch==4:
				var parallax:=cam*.73
				for j in range(floori((left-parallax)/415.)-1,ceili((right-parallax)/415.)+1):
					var x:=parallax+415*j+155.
					if _in(x,150.):
						_piece(c,Rect2(660,720,208,292),Vector2(x-99,114),81.,Color("a88ac1"))
						_piece(c,CASA,Vector2(x,114),166.,Color("d4a3c9"))
						Ar.glow(c,Vector2(x,72),Vector2(38,48),Color("f9886b44"))
						_piece(c,FOLHAS,Vector2(x-63,114),85.)
						_piece(c,FOLHAS,Vector2(x+62,114),85.)
						_piece(c,Rect2(876,720,48,64),Vector2(x+84,114),12.)
						_piece(c,Rect2(874,960,104,64),Vector2(x+84,103),30.)
				_fair(c)

func bank(c:Node2D,b)->void:
	var ch:int=b.chapter
	var lo:=left-6
	if ch==1:_river(c,left-5,right+5,false)
	var hi:=right+6
	if ch==0:
		var start:=lo
		for gap in b.gaps:
			if gap.y<=lo or gap.x>=hi:continue
			if start<gap.x:_floor_span(c,start,gap.x,ch)
			_river(c,gap.x,gap.y,true)
			start=gap.y
		if start<hi:_floor_span(c,start,hi,ch)
		for gap in b.gaps:
			_quay(c,gap.x,-1.)
			_quay(c,gap.y,1.)
	else:_floor_span(c,lo,hi,ch)
	Ar.wind(c,left,t,1.0,ch,cam)
	_bridge(c,b)
	_boss(c,b)
	for index in b.props.size():
		var o:Dictionary=b.props[index]
		_prop(c,o,ch,index)
		if ch==4 and b.exposed and o.kind=="jar":
			_glow(c,Vector2(o.x,o.y-20),27,HONEY)
			_pic(c,CHARM,Vector2(o.x,o.y-30+2*sin(t*5)),27)
	_tasks(c,b)
	if b.echo.is_finite():
		_glow(c,b.echo-Vector2(0,13),20,MINT)
		echo_trail.draw(c,t,Ar.CYAN,37)
		_ghost(c,b.echo,1,true,37,ECO,_echo(b),Color("bdfff5c6"))
		_shadow(c,b.echo,24)
	if b.friend.is_finite():
		_friend_shadow(c,b)
		lume_trail.draw(c,t,Ar.CYAN,b.friend_size)
	for r in b.risks:
		var center:=Vector2(r.x,r.y)
		var w:float=r.w
		# A própria assombração surge da névoa antes de saltar.
		var k:=smoothstep(0.,1.,r.t)
		var lift:=sin(PI*clampf((r.t-1.)/.24,0.,1.))
		_shadow(c,center,w*(.7+.24*k))
		var base:=center+Vector2(0,4.+w*.09-5.*lift)
		var high:=w*(.27+.52*k+.27*lift)
		_pic(c,_obj(8),base,w,Color(1.,1.,1.,.48+.52*k),high)

func overlay(c:Node2D,b)->void:
	if not is_instance_valid(b.g.player):return
	var hero:Player=b.g.player
	var loc:=hero.position
	for i in 13:
		var xy:=Sheets.snap(Vector2(left+fposmod(i*71.5+t*5-cam*.92,363),18+fposmod(i*37+t*(3+i%3),111)))
		if absf(xy.x-loc.x)<27 and xy.y>loc.y-61:continue
		var glint:=sin(i*TAU/13+t*2.6)
		if glint>.7:_star(c,xy,MINT if i%2 else HONEY,1.25)
		elif glint>-.2:c.draw_rect(Rect2(xy,Vector2.ONE),MILK)
	if b.hug>0:
		var phase:=1.0-clampf(b.hug,0,1)
		var heart:Vector2=(loc+b.g.flor.position)*.5
		for side in [-1,1]:
			var center:=heart-Vector2(0,61+phase*13)
			var trail:=PackedVector2Array()
			for j in 17:
				var theta:=PI*j/16
				var s:=sin(theta)
				trail.append(Sheets.snap(center+Vector2(side*16*s*s*s,-13*cos(theta)+5*cos(theta*2)+2*cos(theta*3)+cos(theta*4))*(.66+.35*phase)))
			c.draw_polyline(trail,Color("551143a0"),4)
			c.draw_polyline(trail,MINT if side==1 else PINK,2)
			_star(c,trail[7],MILK,2)
		for k in 36:
			var a:=k*TAU/36.0+t*.7
			var xy:=heart+Vector2(cos(a),.32*sin(a))*(38+phase*65)
			var col:=PINK if k%2 else MINT
			if k%4==0:_star(c,xy,col,2.5)
			else:c.draw_rect(Rect2(Sheets.snap(xy),Vector2(2,2)),col)
		for i in 2:
			var pt:Vector2=(loc if i==0 else b.g.flor.position)
			for j in 7:
				var h:=fposmod(phase+float(j)/7,1)
				var px:=pt+Vector2((28-9*h)*cos(j*2.6),-10-h*54)
				_star(c,px,HONEY,1.5)
	if b.get("ending")==true:
		for j in 16:
			var xy:=Vector2(left+fposmod(j*47+t*8,366),144-fposmod(j*73+t*19,177))
			if absf(xy.x-loc.x)<27:continue
			_pic(c,_obj(1),xy,14+sin(j*17)*4)
			_glow(c,xy-Vector2(0,6),9,HONEY)

func map_background(h,selected:int,open_count:int,won:bool)->void:
	h.draw_texture_rect_region(CLOUDS,Rect2(0,0,480,270),Rect2(0,0,480,270),Color("ddd1f8"))
	for i in 4:
		_pic(h,Rect2(512*(i%2),656,512,240),Vector2(85+153*i,237),255,Color("745297"),194)
	_pic(h,MANOR,Vector2(242,177),176,Color("e5bdcf"))
	for i in [0,1,2,3]:
		h.draw_texture_rect_region(GROVE,Rect2([0,62,306,405][i],67,113,140),_tree(i),Color("a889b9"))
	h.draw_rect(Rect2(0,0,480,270),Color("120d336b"))
	for i in range(5):
		var x:=62+i*89
		var y:=126+roundf(15*sin(i*1.5))
		if i<4:
			for k in 12:
				var a:=float(k)/12
				var pt:=Vector2(roundf(x+89*a),126+roundf(15*sin((i+a)*1.5)+7*sin(PI*a)))
				h.draw_rect(Rect2(pt,Vector2(4,3)),HONEY if i<open_count-1 else Color("9186ad"))
		_glow(h,Vector2(x,y),42 if i==selected else 30,HONEY if i==selected else PALE)
		if won or i<open_count:_pic(h,_obj(1),Vector2(x,y-26),17)
	_ghost(h,Vector2(20,110),0,true,30,-1,1.0)
	_ghost(h,Vector2(459,105),1,false,28,-1,-1.0)
