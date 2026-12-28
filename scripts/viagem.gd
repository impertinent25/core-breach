extends RefCounted
## Mapa de viagem, em coordenadas do HUD. O caminho segue a ordem dos checkpoints.
const Workshop:=preload("res://scripts/oficina.gd")
const Trees:=preload("res://scripts/bosque_arte.gd")
const Air:=preload("res://scripts/atmosfera.gd")
const Night:=preload("res://assets/stage/noite.png")
const Steam:=preload("res://assets/stage/locomotiva.png")
const Wagon:=preload("res://assets/stage/vagao.png")
const Glass:=preload("res://assets/stage/espelho.png")
const Heart:=preload("res://assets/stage/coracao.png")
const PARK:=[Vector2(50,164),Vector2(138,151),Vector2(229,172),Vector2(322,158),Vector2(422,164),
	Vector2(418,88),Vector2(323,94),Vector2(227,88),Vector2(139,99),Vector2(53,89)]
const FOREST:=[Vector2(53,152),Vector2(144,101),Vector2(242,150),Vector2(331,91),Vector2(423,139)]
const TASKS:=[
	"Encontre a entrada do parque","Faça o carrossel girar","Salte os obstáculos","Fuja da calda que sobe",
	"Descubra o reflexo diferente","Procure a caixa de música","Atravesse o trem fantasma","Suba até o telhado",
	"Enfrente o Barão","Desligue a máquina","Acenda as lanternas","Toque os sinos com o eco",
	"Salte e acerte os móveis","Alterne a luz e a sombra","Liberte a sombra da Flor"]
const INK:=Color("190f36")
const GOLD:=Color("ffce67")
const PEARL:=Color("fff5c7")
const MINT:=Color("76f3ce")

static func _sprite(h:Hud,tex:Texture2D,region:Rect2,p:Vector2,w:float,tint:=Color.WHITE)->void:
	var size:=Vector2(w,roundf(w*region.size.y/region.size.x))
	h.draw_texture_rect_region(tex,Rect2((p-Vector2(size.x*.5,size.y)).round(),size),region,tint)

static func _sky(h:Hud,forest:bool,t:float)->void:
	h.draw_rect(Rect2(0,0,480,270),INK)
	var sky:Texture2D=Trees.CLOUDS if forest else Night
	h.draw_texture_rect(sky,Rect2(0,26,480,95),false,Color("bcbde6"))
	for j in 28:
		var y:=90+j*5
		var tint:=Color("4558a1").lerp(Color("0d254e"),j/27.) if not forest else Color("51419b").lerp(Color("143865"),j/27.)
		h.draw_rect(Rect2(0,y,480,5),tint)
	for j in 92:
		var pos:=Vector2(posmod(j*137,480),36+posmod(71*j,167))
		var d:=.4+.5*sin(t*1.6+j)
		if pos.y<80:
			h.draw_rect(Rect2(pos,Vector2(1,1)),Color(1,.95,.72,.6+d*.4))
		else:
			h.draw_rect(Rect2(pos,Vector2(4+roundf(3*d),1)),Color(.67,.76,.99,.22+.16*d))
	if forest:
		_sprite(h,Trees.ORLA,Rect2(0,864,600,150),Vector2(130,96),276)
		_sprite(h,Trees.ORLA,Rect2(0,864,600,150),Vector2(372,96),240)
		for layer in 2:
			for k in 54:
				var rim:=roundf(6*sin(k*.54)+5*cos(k*.32+layer))
				h.draw_rect(Rect2(k*9,77+rim+layer*13,9,30-layer*13),Color("312152") if layer==0 else Color("493987"))
		for i in 13:
			var base:=Vector2(38*i,100+roundf(6*sin(i*1.17)))
			_sprite(h,Trees.GROVE,Rect2(i%3*180,0,180,224),base,44+8*cos(i*2),Color("716796ce"))
		Air.glow(h,Vector2(235,66),Vector2(47,41),Color("ffd9f866"))
		_sprite(h,Trees.ORLA,Rect2(852,400,96,96),Vector2(235,82),30)
	else:
		for x in [14,109,360,475]:
			var high:=95+roundf(7*sin(x))
			Workshop.piece(h,2,Vector2(x,high-12),42,Color("ba93cc99"))

static func _island(h:Hud,p:Vector2,i:int,forest:bool)->void:
	# Contorno em degraus, com barranco e espuma abaixo da passarela.
	var w:=49 if forest else 39
	for j in 4:
		var ring:=PackedVector2Array()
		for side in [-1,1]:
			for n in 25:
				var u:float=(n-12.0)/12*side
				var z:=sqrt(maxf(0.,1-u*u))*(15+2*cos(n*1.47+i)+sin(i*5.+n*.4)*2)
				ring.append(p+Vector2(roundf(u*(w-j)),roundf(z*side)+[10,7,3,1][j]))
		var tint:Color=[Color("8ad6fcbf"),INK,Color("673968"),Color("4c7798") if forest else Color("439785")][j]
		h.draw_colored_polygon(ring,tint)
		if j==3:h.draw_polyline(ring,Color("8ad4bf"),1)
	for x in [-1,1]:
		var edge:=p+Vector2((w-11)*x,-5)
		if (i+x)%3!=0:
			_sprite(h,Trees.GROVE,Rect2(posmod(i+x,3)*180,0,180,224),edge,19+posmod(i*7,10),Color("c4b6eb") if forest else Color("afbfd3"))
		Workshop.piece(h,5,edge+Vector2(0,5),21,Color("cfecff") if forest else Color.WHITE)
		for j in 5:
			var at:=edge+Vector2(x*(j-4)*3,7+j%2*3)
			h.draw_rect(Rect2(at,Vector2(2,2)),GOLD if j%2 else Color("ff8ac2"))

static func _bridge(h:Hud,a:Vector2,b:Vector2,lit:bool,t:float)->void:
	var d:=b-a
	var bez:=Vector2(-d.y,d.x).normalized()*10
	var points:=PackedVector2Array()
	for k in 25:points.append((a.lerp(b,k/24.)+bez*sin(k*PI/24.)).round())
	h.draw_polyline(points,INK,10)
	h.draw_polyline(points,Color("bc765b") if lit else Color("856a95"),6)
	for k in range(1,24,2):
		var q:=points[k]
		var u:=d.normalized().orthogonal()*3
		h.draw_line(q-u,q+u,Color("f8b878") if lit else Color("b89fb2"),2)
	var sparkle:=points[posmod(int(t*12),25)]
	if lit:h.draw_rect(Rect2(sparkle-Vector2.ONE,Vector2(3,3)),PEARL)

static func landmark(h:Hud,p:Vector2,i:int,t:float)->void:
	var at:=p-Vector2(0,4)
	var op:=at-Vector2(0,19)
	match i:
		0:Workshop.piece(h,0,op,51)
		1:Workshop.piece(h,1,op,50)
		2:
			Workshop.piece(h,2,op,44)
			_sprite(h,Wagon,Rect2(Vector2.ZERO,Wagon.get_size()),at,32)
		3:
			Workshop.piece(h,14,op+Vector2(0,3),32)
			Workshop.piece(h,6,op-Vector2(0,4),23)
			Workshop.piece(h,4,op+Vector2(0,9),43)
		4:
			for n in [-1,1,0]:
				_sprite(h,Glass,Rect2(0,0,Glass.get_width()/4,Glass.get_height()),at+Vector2(15*n,-abs(n)*3),22 if n==0 else 16)
		5:Workshop.piece(h,13,op,46)
		6:
			_sprite(h,Steam,Rect2(0,0,Steam.get_width()/4,Steam.get_height()),at,44)
			_sprite(h,Trees.SPIRITS,Rect2(192,0,64,64),at+Vector2(6,-20+2*cos(t*2)),21)
		7:
			Workshop.piece(h,14,op+Vector2(0,3),36)
			Workshop.piece(h,4,op+Vector2(0,-9),41)
			Workshop.piece(h,3,op+Vector2(0,-7),21)
		8:
			Workshop.piece(h,9,op+Vector2(7,1+sin(t*2)),45)
			Workshop.piece(h,8,op-Vector2(9,9+sin(t*2)),27)
		9:
			_sprite(h,Heart,Rect2(0,0,Heart.get_width()/4,Heart.get_height()),at,28)
			Workshop.piece(h,15,op,38)
		10:
			for s in [-1,1]:
				Workshop.piece(h,3,op+Vector2(s*23,2),35)
			h.draw_rect(Rect2(at-Vector2(27,8),Vector2(54,8)),Color("b184be"))
			for j in 9:h.draw_rect(Rect2(at+Vector2(j*6-26,-8),Vector2(4,3)),PEARL)
			_sprite(h,Trees.SPIRITS,Rect2(192,0,64,64),op+Vector2(0,9+3*sin(t*2)),34)
		11:
			for k in 5:
				var span:=sqrt(25.0-k*k)*7
				h.draw_rect(Rect2(at.x-span,at.y-8+k*2,span*2,2),Color("55b8e9") if k==1 else Color("265795"))
			for z in [-1,1]:
				_sprite(h,Trees.ORLA,Trees.LIRIO,at+Vector2(z*22,2+2*sin(t*1.3+z)),32)
			_sprite(h,Trees.ART,Rect2(560,0,64,72),at-Vector2(0,6),30)
		12:_sprite(h,Trees.ORLA,Trees.CASA,at,73)
		13:_sprite(h,Trees.ORLA,Trees.ENGINE,at,72)
		14:
			_sprite(h,Trees.ART,Trees.MANOR,at,61)
			for k in 8:
				var pt:=op+Vector2(-27+8*k,-17+5*sin(k*.48))
				h.draw_colored_polygon(PackedVector2Array([pt,pt+Vector2(7,0),pt+Vector2(3,7)]),[MINT,GOLD,Color("ff74be")][k%3])

static func draw(h:Hud,g:Node2D,points:Array,selected:int,first:int)->void:
	var t:=h.clock if not Settings.still_camera else 0.
	var forest:=first==10
	_sky(h,forest,t)
	# Reflexos das ilhas em pequenos traços que piscam na água.
	for n in points.size():
		var shore:Vector2=points[n]
		for j in 12:
			var x:=shore.x-30+(j*17)%53+roundf(2*sin(t*2.+j))
			var y:=shore.y+25+j%4*3
			h.draw_rect(Rect2(x,y,4+j%7,1),Color("daadef66") if j%3 else Color("82e9ff77"))
	for j in 22:
		var firefly:=Vector2(14+posmod(j*127,450),66+posmod(j*67,120)+roundf(sin(t+j)*2))
		h.draw_rect(Rect2(firefly,Vector2(2,1)),Color(1,.9,.67,.58+.41*sin(t*3+j)))
	for i in points.size():_island(h,points[i],i,forest)
	for i in range(1,points.size()):_bridge(h,points[i-1],points[i],g.stage_open(i+first),t-i*.31)
	for i in points.size():
		var p:Vector2=points[i]
		var on:=i==selected
		var done:bool=g.stage_done(i+first)
		if on:
			Air.glow(h,p-Vector2(0,16),Vector2(42,34),Color("ffd0748a"))
		landmark(h,p,first+i,t)
		var badge:=p-Vector2(12,4)
		Moldura._round(h,Rect2(badge-Vector2.ONE*2,Vector2(28,20)),INK,6)
		Moldura._round(h,Rect2(badge,Vector2(24,16)),GOLD if on else MINT if done else Color("3a255e"),5)
		var number:=str(i+first+1)
		PixelFont.draw(h,badge+Vector2(12-floorf(PixelFont.width(number)*.5),3),number,INK if on or done else PEARL)
		if done:
			var tip:=p+Vector2(16,4)
			h.draw_circle(tip,6,INK)
			h.draw_polyline(PackedVector2Array([tip+Vector2(-3,0),tip+Vector2(-1,2),tip+Vector2(3,-2)]),MINT,2)
	var loc:Vector2=points[selected]
	var side:=-1 if loc.x>410 else 1
	var pos:=loc+Vector2(32*side,-30+roundf(sin(t*3)*2))
	h.draw_circle(pos,14,INK)
	h.draw_circle(pos,12,GOLD)
	h.draw_texture_rect_region(h.portraits,Rect2(pos-Vector2.ONE*10,Vector2(20,20)),Rect2(3,3,42,42))
	h.draw_colored_polygon(PackedVector2Array([pos+Vector2(-5,11),pos+Vector2(5,11),pos+Vector2(0,17)]),GOLD)
