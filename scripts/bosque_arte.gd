extends RefCounted
## Bosque dos Sonhos. Atlas ortográficos para os recortes móveis.
## A luz respeita as bordas da peça. Efeitos físicos ficam no plano dos pés.
const ART:=preload("res://assets/bosque_v032/atlas.png")
const SPIRITS:=preload("res://assets/bosque/fantasmas_v033.png")
const SKY:=preload("res://assets/stage/noite.png")
const COBBLE:=preload("res://assets/stage/parede_v0.png")
const FLOOR:=preload("res://assets/stage/vagao.png")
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
const ENGINE:=Rect2(0,472,320,184)
const WAGON:=Rect2(320,472,320,184)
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
	return Rect2(180*(i%3),248,180,224)

func _star(c:CanvasItem,p:Vector2,col:Color=HONEY,size:=2.0)->void:
	var a:=Sheets.snap(p)
	c.draw_rect(Rect2(a-Vector2(size,0),Vector2(2*size+1,1)),col)
	c.draw_rect(Rect2(a-Vector2(0,size),Vector2(1,2*size+1)),col)
	c.draw_rect(Rect2(a-Vector2(.25,.25),Vector2(1.5,1.5)),MILK)

func _glow(c:CanvasItem,p:Vector2,r:float,hue:Color)->void:
	for n in range(4,0,-1):
		c.draw_circle(p,r*n*0.25,Color(hue,0.05+0.035*(4-n)))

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

func _ghost(c:CanvasItem,pos:Vector2,style:int,smile:bool,w:float,id:int,target:float,col:=Color.WHITE)->void:
	var row:=posmod(style,3)*2+int(smile)
	var column:=_turn(id,target) if id>=0 else 3+roundi(target)
	var origin:=Sheets.snap(pos-Vector2(w*.5,w*.85))
	c.draw_texture_rect_region(SPIRITS,Rect2(origin,Vector2(w,w)),Rect2(column*64,row*64,64,64),col)

func _lume(b)->float:
	if b.ending:
		# Acompanha a sombra antes de se despedir de frente.
		return 0.0 if b.reunited else 2.0
	if b.hug>0 or (b.speech>0 and b.speaker=="Lume"):
		return 0.0
	var hero:Player=b.g.player
	if b.chapter==4 and b.shade.is_finite() and not b.exposed and not b.risks.is_empty():
		return 3.0 if b.shade.x>b.friend.x else -3.0
	if absf(hero.vel.x)>12:
		return 2.0*signf(hero.vel.x)
	if absf(hero.vel.y)>12:
		return 0.0 if hero.vel.y>0 else 4.0
	return .6+.65*cos(t*2)

func _echo(b)->float:
	# O eco se vira conforme a trajetória gravada, não a posição atual da dupla.
	var n:=maxi(0,b.record.size()-1-roundi(b.delay*60))
	if n==0:return 0
	var dx:float=b.echo.x-b.record[maxi(0,n-4)].x
	if absf(dx)>1:return signf(dx)*1.9
	return clampf(_follow(b.echo.x),-1,1)

func _shadow(c:CanvasItem,xy:Vector2,w:float)->void:
	var center:=Sheets.snap(xy)
	c.draw_rect(Rect2(center-Vector2(w*.36,2),Vector2(w*.72,4)),Color("11092684"))
	c.draw_rect(Rect2(center-Vector2(w*.5,1),Vector2(w,2)),Color("12092484"))

func _night(c:CanvasItem,chapter:int,dark:bool)->void:

	var scroll:=cam*.91
	var hue:Color=[Color("a895d8"),Color("80b9ed"),Color("87678d"),Color("efb1c4"),Color("8974b2")][chapter]
	if dark:hue=Color("8653c3")
	# Repete o tom da primeira linha do céu quando a câmera sobe.
	c.draw_rect(Rect2(left-6,top-16,right-left+12,214-top),Color("070323")*hue)
	var anchor:=floorf((left-scroll)/640.0)*640.0+scroll
	for i in 2:
		c.draw_texture_rect_region(SKY,Rect2(Sheets.snap(Vector2(anchor+640*i,-3)),Vector2(640,180)),Rect2(0,0,960,270),hue)
		var moon_x:=anchor+640*i+313.5
		if _in(moon_x,44):
			Ar.moon(c, Vector2(moon_x,15.6),11.5,t)
	for i in 24:
		var x:=left+fposmod(73*i-cam*.08,374)
		var y:=top+fposmod(i*13.2+7,69)
		if sin(t*1.8+i)>0.5:_star(c,Vector2(x,y),Color("c192c7"),.8)
		else:c.draw_rect(Rect2(Sheets.snap(Vector2(x,y)),Vector2.ONE),Color("805b9a"))
	for i in 5:
		var x:=left+fposmod(117*i-cam*.13-t*3.7,515)-84
		_pic(c,Rect2(640+128*((i+chapter)%3),552,128,96),Vector2(x,12+i*8),61+3*i,Color("a0ade290"))

func _trees(c:CanvasItem,chapter:int)->void:
	var factor:=cam*.72
	var start:=floorf((left-factor)/320)*320+factor
	for i in 3:
		_pic(c,Rect2(512*(chapter%2),656,512,240),Vector2(start+160+i*320,121),320,Color("8581c8"),134)
	var delta:=cam*.46
	var first:=floori((left-delta)/103)
	for i in range(first-1,first+6):
		var x:=103*i+delta+14
		var light:=Color("a183b1") if chapter!=1 else Color("6f9cbe")
		var variant:=posmod(i+chapter*2,3)
		_pic(c,_tree(variant),Vector2(x,115+3*sin(i*23)),106+10*sin(i*97),light)
		if variant!=1:
			var knot:=Vector2(x+26,35+6*sin(i))
			var lamp:=knot+Vector2(roundf(2*sin(t+i)),26)
			c.draw_line(knot,lamp,INK,1.5)
			_glow(c,lamp,12,HONEY)
			_pic(c,_obj(1),lamp+Vector2(0,9),15,Color("e5c2b9"))
	for i in range(floori(left/38)-1,floori(right/38)+2):
		var x:=i*38.0+14
		for j in 4:
			var pt:=Vector2(x-15+j*9,113)
			var r:=6+3*sin(i*7.23+j)
			c.draw_circle(pt,r+1,Color("100f2d"))
			c.draw_circle(pt,r,Color("214263") if (i+j)%2 else Color("163358"))
			c.draw_rect(Rect2(pt.x-3,pt.y-r+1,4,1),Color("406488"))
		if i%3==0:_pic(c,_obj(6),Vector2(x+4,116),21,Color("d995c7"))

func _floor_span(c:CanvasItem,a:float,b:float,ch:int)->void:
	if b<=a:return
	var tint:Color=[Color("c9dcf1"),Color("67dada"),Color("d499ba"),Color("ceb8d7"),Color("b980d3")][ch]
	var timber:=ch in [2,3]
	var unit:=376 if timber else 550
	for i in range(floori(a/unit),floori(b/unit)+1):
		var x:=maxf(a,i*unit)
		var end:=minf(b,(i+1)*unit)
		if x>=end:continue
		var r:=Rect2(x,112,end-x,69)
		var area:=Rect2((x-i*unit)*1.5+(22 if timber else 0),0 if timber else 168,(end-x)*1.5,77 if timber else 102)
		c.draw_texture_rect_region(FLOOR if timber else COBBLE,r,area,tint)
	if ch==2:
		c.draw_rect(Rect2(a,127,b-a,42),Color("552044ce"))
		for y in [127,129,166,168]:c.draw_rect(Rect2(a,y,b-a,1),Color("ad6976"))
		for j in range(ceili(a/30),ceili(b/30)):
			for y in [132,163]:_star(c,Vector2(j*30,y),Color("c07177"),1.1)
	if ch==3:
		for y in [115,173]:
			c.draw_rect(Rect2(a,y,b-a,3),Color("29204a"))
			c.draw_rect(Rect2(a,y,b-a,1),Color("ffae6d"))
	if ch==1:
		for j in range(ceili(a/13),ceili(b/13)):
			var y:=118+posmod(j*31,57)
			var dx:=j*13+3*sin(t+j)
			c.draw_rect(Rect2(dx,y,3+sin(j)*2,1),Color("8adfdb64"))
	c.draw_rect(Rect2(a,112,b-a,2),Color("352049"))
	c.draw_rect(Rect2(a,114,b-a,1),Color("79618a"))

func _river(c:CanvasItem,a:float,b:float,net:bool)->void:
	var y:=112 if net else 81
	c.draw_rect(Rect2(a,y,b-a,181-y),Color("16204a"))
	for line in range(y,181,6):
		c.draw_rect(Rect2(a,line,b-a,4),Color("2d427657"))
	for i in 62:
		var px:=left+fposmod(i*43.0-t*(3+i%7),380)-6
		if px<a or px+9>b:continue
		var py:=y+fposmod(i*29,180-y)+.8*sin(t*2+i)
		c.draw_rect(Rect2(Sheets.snap(Vector2(px,py)),Vector2(4+i%6,1)),Color("6190ba98") if i%3 else Color("97f4d8b0"))
	if not net:
		for j in range(floori(a/58)-1,ceili(b/58)):
			for k in 8:
				var u:=Vector2(j*58+sin(k*3+j+t*2)*5,83+3*k)
				c.draw_rect(Rect2(Sheets.snap(u),Vector2(13+6*sin(k+j),1)),Color("ffb083aa") if j%3==0 else Color("80e6ed99"))
		return
	for j in range(21):
		var x:=a+19.4*j
		if not _in(x):continue
		var ht:=166+7*sin(j*PI/20)
		for k in [-1,1]:c.draw_line(Vector2(x,ht-6),Vector2(x+k*11,ht+6),Color("517c95"),2)
		_pic(c,_obj(7),Vector2(x,ht+11),24,Color("92b893"))

func _hall(c:CanvasItem,b)->void:
	c.draw_rect(Rect2(left-8,top-10,right-left+16,130-top),Color("271335"))
	for j in range(floori(left/10)-1,ceili(right/10)+1):
		c.draw_rect(Rect2(j*10,top-8,4,130-top),Color("361943"))
	for j in range(floori(left/120.0)-1,ceili(right/120.0)+1):
		var x:=j*120
		if posmod(j,3)==0:
			_pic(c,WINDOW,Vector2(x+60,110),93,Color("c4acf2"))
			Ar.shafts(c,Vector2(x+41,28),t,0.79,Color("f3d3ff"))
		else:
			var portrait:=Rect2(x+31,12,61,67)
			c.draw_rect(portrait.grow(3),INK)
			c.draw_rect(portrait.grow(2),Color("b9714b"))
			c.draw_rect(portrait.grow(1),Color("71333a"))
			c.draw_rect(portrait,Color("341a46"))
			_ghost(c,Vector2(x+61,65),j,int(t*.75+j)%4==0,46,RETRATO+j,_follow(x+61)*.65,Color("c893a8"))
			_star(c,Vector2(x+61,11),HONEY,3)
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
		c.draw_rect(Rect2(x-tile.w*.5,top-10,tile.w,122-top),Color("271738"))
		_pic(c,WINDOW,Vector2(x,114),tile.w,Color("ffd0cd"))
		c.draw_line(Vector2(x-tile.w*.5,108),Vector2(x+tile.w*.5,108),HONEY,2)
		for side in [-1,1]:
			c.draw_line(Vector2(x+side*tile.w*.5,top-6),Vector2(x+side*tile.w*.5,112),Color("a95360"),3)

func _train(c:CanvasItem,b)->void:
	var offset:=cam*.6+t*28
	var base:=floorf((left-offset)/156)*156+offset
	for j in 4:
		var x:=base+j*156
		c.draw_rect(Rect2(x,42,10,72),Color("171332"))
		for y in [54,106]:c.draw_rect(Rect2(x,y,157,3),Color("786499"))
		if b.other:
			_pic(c,MANOR,Vector2(x+84,102),132,Color("b27de4"))
			_ghost(c,Vector2(x+67,44+6*sin(t*2+j)),j,true,29,JANELA+posmod(roundi((x-offset)/156),4),3.8*maxf(0,sin(t*1.7+(x-offset)*.016)),Color("bafbf8b2"))
		else:
			_pic(c,_tree(j%2),Vector2(x+70,115),86,Color("8ccbcfa8"))
	var x:float=left+fposmod(425+t*37-cam*.34,916)-113
	for k in range(3,-1,-1):
		var pos:=x-k*188
		if _in(pos,125):
			_pic(c,WAGON if k else ENGINE,Vector2(pos,110),206,Color("bc82ea") if b.other else Color.WHITE,99)
			if k:
				for j in [0,2]:
					_ghost(c,Vector2(pos-35+j*35,65+sin(t*4+j)),j+k,int(t*2+k+j)%4==0,21,VAGAO+3*k+j,_follow(pos-35+j*35),Color("dda3e2") if b.other else Color("ffe2da"))
			if not k:
				for j in 6:
					var at:=Vector2(pos+44-j*12,21-j*4+3*sin(t*5+j*1.5))
					_pic(c,Rect2(640,552,128,96),at,20+j*5,Color("dcacf5cb"))
	var tone:=Color("ef76bc") if b.other else HONEY
	for j in range(floori(left/74.0)-1,ceili(right/74.0)+1):
		var px:=74*j
		c.draw_rect(Rect2(px,top-8,5,120-top),Color("191533"))
		c.draw_rect(Rect2(px,top-8,1,120-top),tone)
		_pic(c,_obj(1),Vector2(px+3,12),20)
func _prop(c:CanvasItem,o:Dictionary,chapter:int,prop_id:int)->void:
	var kind:String=o.kind
	var base:=Vector2(o.x,o.y)
	if not _in(base.x):return
	var on:bool=o.on
	var pulse:=sin(t*4+base.x)
	var w:float=clampf(o.w,26,58)
	var shake:bool=o.get("shake",false) and not on
	if kind=="photo" and on:return
	_shadow(c,base,w)
	if kind in ["lamp","photo","jar","gate"] or not on:
		var tint:=MINT if on else HONEY
		_glow(c,base-Vector2(0,w*.65),w*.9+pulse*2,tint)
	if HOME.has(kind):
		var i:int=HOME[kind]
		var pivot:=base+Vector2(roundf(sin(t*21)*1.8) if shake and pulse>.4 else 0,3)
		var h:=w*1.5
		if shake:
			var ghost_pos:=base-Vector2(0,h*(.32 if kind=="bed" else .65)+9*pulse)
			_ghost(c,ghost_pos,i,pulse<0,31,MOVEL+prop_id,_follow(base.x)*.8)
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
		if kind=="jar" and on:_ghost(c,base+Vector2(0,-w+3*pulse),0,true,24,MOVEL+prop_id,_follow(base.x))
	else:
		_pic(c,CHARM,base,w)
	if not on and (kind not in HOME or shake):
		_star(c,base-Vector2(.3*w,w+4+pulse*2),HONEY,2.0)

func _bridge(c:CanvasItem,b)->void:
	if b.chapter==0:
		# Varal alto com catenária. Base: rede e margem reais da travessia.
		for gap in b.gaps:
			if gap.x>right or gap.y<left:continue
			for i in range(15):
				var x:float=gap.x+i*388.0/15
				var y:=26+13*sin(PI*i/15)
				c.draw_line(Vector2(x,y),Vector2(x+388.0/15,26+13*sin(PI*(i+1)/15)),Color("994e69"),1)
				if i%3==1:
					_pic(c,_obj(1),Vector2(x,y+11),12)
					_glow(c,Vector2(x,y+6),10,HONEY)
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
			var foot:=Vector2(x,y+4+tilt)
			_shadow(c,Vector2(x,y+14),w*.6)
			_ghost(c,foot,j-1,false,40,PONTE+j,_follow(x))
			_star(c,foot-Vector2(-19,33),MILK,2)
			for i in range(0,int(w)-4,6):c.draw_rect(Rect2(tile.x+i,y+9,4,1),Color("afbed1"))
			continue
		_shadow(c,Vector2(x,y+19),w*.85)
		var crop:=Rect2(780,486,140,41) if carpet else Rect2(646,484,128,41)
		_pic(c,crop,Vector2(x,y+18),w,Color.WHITE,34)
		for a in [-1,1]:
			c.draw_rect(Rect2(tile.x,y+15*a,w,1),MILK)
			for i in range(0,int(w)-3,7):c.draw_rect(Rect2(tile.x+i,y+13*a,4,1),HONEY)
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
	if c.material==null:
		c.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		c.material=b.g._pixel_art
	_night(c,ch,dark)
	match ch:
		2:_hall(c,b)
		3:_train(c,b)
		_:
			_trees(c,ch)
			if ch==1:_river(c,left-5,right+5,false)
			if ch==4:_pic(c,MANOR,Vector2(cam*.8+160,116),161,Color("a481bf"))
	var lo:=left-6
	var hi:=right+6
	if ch==0:
		var start:=lo
		for gap in b.gaps:
			if gap.y<=lo or gap.x>=hi:continue
			if start<gap.x:_floor_span(c,start,gap.x,ch)
			_river(c,gap.x,gap.y,true)
			start=gap.y
		if start<hi:_floor_span(c,start,hi,ch)
	else:_floor_span(c,lo,hi,ch)
	if ch!=2:
		var moon_x:=left+fposmod(313.5+cam*0.91-left,640.0)
		if moon_x>right+125:moon_x-=640.0
		Ar.shafts(c,Vector2(moon_x-14,19),t,1.0,Color("9de5ff") if ch==1 else Color("ded7ff"))
	Ar.wind(c,left,t,1.0,ch,cam)
	_bridge(c,b)
	_boss(c,b)
	for index in b.props.size():
		var o:Dictionary=b.props[index]
		_prop(c,o,ch,index)
		if ch==4 and b.exposed and o.kind=="jar":
			_glow(c,Vector2(o.x,o.y-20),27,HONEY)
			_pic(c,CHARM,Vector2(o.x,o.y-30+2*sin(t*5)),27)
	if b.echo.is_finite():
		_glow(c,b.echo-Vector2(0,13),20,MINT)
		echo_trail.draw(c,t,Ar.CYAN,37)
		_ghost(c,b.echo,1,true,37,ECO,_echo(b),Color("bdfff5c6"))
		_shadow(c,b.echo,24)
	if b.friend.is_finite():
		lume_trail.draw(c,t,Ar.CYAN,33)
		_ghost(c,b.friend+Vector2(0,roundf(sin(t*3)*2)),0,b.hug>0 or b.reunited or int(t*2)%5==2,33,LUME,_lume(b))
	for r in b.risks:
		var center:=Vector2(r.x,r.y)
		var w:float=r.w
		var progress:=clampf(r.t,0,1)
		var col:=PINK if r.t<.75 else Color("ff554a")
		c.draw_rect(Rect2(center-Vector2(w*.5,9),Vector2(w,18)),Color("591b47ad"))
		for d in [-1,1]:
			c.draw_line(center+Vector2(-w*.5,d*9),center+Vector2(w*.5,d*9),col,1.5)
			c.draw_line(center+Vector2(-5,d*5),center+Vector2(5,-d*5),INK,4)
			c.draw_line(center+Vector2(-5,d*5),center+Vector2(5,-d*5),MILK,2)
		c.draw_rect(Rect2(center.x-w*.5,center.y+8,w*progress,2),MILK)
		if r.t>=1.0:_pic(c,_obj(8),center+Vector2(0,9),w)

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
	h.draw_texture_rect_region(SKY,Rect2(0,0,480,270),Rect2(0,0,480,270),Color("aea0df"))
	for i in 4:
		_pic(h,Rect2(512*(i%2),656,512,240),Vector2(85+153*i,237),255,Color("745297"),194)
	_pic(h,MANOR,Vector2(242,177),176,Color("e5bdcf"))
	for i in [0,1,2,3]:
		_pic(h,_tree(i),Vector2([33,116,363,462][i],207),113,Color("a889b9"))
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
