extends Node2D
## Cenografia ortográfica. O horizonte passa atrás das paredes e da via.
const Atlas:=preload("res://assets/palco_v044.png")
const Luz:=preload("res://scripts/atmosfera.gd")
const COR:=[Color("ffbc74"),Color("ff9b95"),Color("87ffe7"),Color("ff9157"),Color("c4a6ff"),Color("ffc091")]
const ESTILO:=[0,3,1,2,2,4,5,4,0,3,1]
var g

func _init(jogo)->void:
	g=jogo
	name="Jardins"
	scale=Vector2.ONE*Sheets.ART
	texture_filter=TEXTURE_FILTER_NEAREST
	z_index=-11

func _process(_d:float)->void:
	visible=g.mode==2 and not g.bosque.active and not g.cinema.visible
	if visible:queue_redraw()

static func peca(c:CanvasItem,id:int,x:float,y:float,size:float,tint:Color)->void:
	var side:=roundf(size)
	var corte:=96. if id>=6 and id<12 else 128.
	c.draw_texture_rect_region(Atlas,Rect2(roundf(x-side*.5),roundf(y-side),side,roundf(side*corte/128.)),Rect2(id%6*128,floori(id/6.)*128,128,corte),tint)

func _draw()->void:
	var area:=Stage.place_of(g.cam_x)
	if area not in [0,1,2,3,4,8,10]:return
	var alto:=area in [4,8]
	var y:=173. if alto else 152.
	var l:float=g.view_left*Sheets.PX
	var r:float=g.view_right*Sheets.PX
	var cam:float=g.cam_x*Sheets.PX
	var day:bool=g.manha.on
	# A antiga cobertura interrompia o aço no vão entre as duas tesouras.
	# A viga corre atrás dos recortes originais e descarrega no pilar central.
	for id in [4,19]:
		var a:=roundf(id*825.-cam)
		if a>r or a+825<l:continue
		var p:=a+(257 if id==4 else 336)
		var end:=a+(503 if id==4 else 591)
		var foot:=a+(434 if id==4 else 367)
		var bottom:=91. if id==4 else 63.
		draw_rect(Rect2(foot-9,24,18,bottom-24),Color("171536"))
		draw_rect(Rect2(foot-7,26,12,bottom-26),Color("333064"))
		draw_rect(Rect2(foot-7,26,2,bottom-26),Color("775075"))
		for side in [-1,1]:
			var brace:=Vector2(foot+side*(53 if id==4 else 27),29)
			draw_line(brace,Vector2(foot,bottom-6),Color("12102d"),8)
			draw_line(brace,Vector2(foot,bottom-6),Color("554076"),4)
		draw_rect(Rect2(p,0,end-p,6),Color("29204c"))
		draw_rect(Rect2(p,23,end-p,11),Color("141434"))
		draw_rect(Rect2(p,25,end-p,6),Color("332f62"))
		for k in range(int(p)+3,int(end)-9,12):
			draw_line(Vector2(k,4),Vector2(k+9,25),Color("403460"),3.)
			draw_rect(Rect2(k,27,2,2),Color("af684f"))
	if area in [1,2,3,10]:return
	var color:=Color("ffccdeb2") if day else Color("ad99dabe")
	var t:float=0. if Settings.still_camera else g.clock
	for layer in (1 if Settings.mobile_lite or alto else 2):
		var d:=cam*(.19 if layer==0 else .48)
		var w:=197. if layer==0 else 121.
		for i in range(floori((l+d-80)/w),ceili((r+d+80)/w)):
			var x:=w*i-d+31*sin(i*13.8)
			if layer==0:
				var h:=99.+9*sin(i*5.)+(66 if alto else 0)
				peca(self,posmod(i,2),x,y,h,color)
				Luz.glow(self,Vector2(x,y-43),Vector2(71,46),Color("fe998625"))
			else:
				var height:=117.+14*cos(i*5.)
				peca(self,2+posmod(i,2),x,172,height,Color("f5bedb") if day else Color("b6a2db"))
				Luz.glow(self,Vector2(x,172-height*.49),Vector2(43,20),Color(COR[0],.14+.04*sin(t*2+i)))

	if area in [0,2,10]:
		# Festões acompanhando o traçado da feira ao fundo.
		for i in range(floori((l+cam)/206.)-1,ceili((r+cam)/206.)):
			var x:=roundf(i*206.-cam)
			var base:=57. if area==2 else 51.
			var prev:=Vector2(x,base)
			for k in 13:
				var pos:=Vector2(x+roundf(206.*k/12),base+roundf(18*sin(PI*k/12)))
				if k>0:draw_line(prev,pos,Color("452148aa"),1,false)
				prev=pos
				if k==12:continue
				var ink:Color=COR[posmod(i*5+k,6)]
				draw_rect(Rect2(pos+Vector2(-1,0),Vector2(3,4)),Color("6b3953"))
				draw_rect(Rect2(pos+Vector2(-1,2),Vector2(3,3)),ink)
				draw_rect(Rect2(pos+Vector2(0,2),Vector2(1,2)),Color("fff4ba"))
				if not Settings.mobile_lite:Luz.glow(self,pos+Vector2(0,3),Vector2(11,12),Color(ink,.35+.12*sin(t*2+k)))

static func adornar(c:Node2D,game,area:int,t:float)->void:
	if game.bosque.active or area in [2,10]:return
	var col:int=ESTILO[area]
	var hue:Color=COR[col]
	var left:float=game.view_left*Sheets.PX
	var right:float=game.view_right*Sheets.PX
	var top:float=game.view_top*Sheets.PX
	var cam:float=game.cam_x*Sheets.PX
	var lite:=Settings.mobile_lite
	var d:float=game.trem.run if area==7 else cam
	var w:=148. if area!=5 else 172.
	if area in [1,5,6,9]:
		var hem:=top-6. if area!=6 else top-21.
		for i in range(floori((left+d)/w)-1,ceili((right+d)/w)+1):
			var x:=roundf(i*w-d)
			var altura:=48.+7.*cos(i*2.7)
			peca(c,12+col,x+w*.5,hem+w,w,Color("b098beef"))
			if area==6:continue
			if area==9 and posmod(i,3)!=1:continue
			if area==5:
				Luz.glow(c,Vector2(x,hem+27),Vector2(42,48),Color(hue,.2))
				continue
			if posmod(i,3)==1:
				peca(c,18+col,x,hem+altura+2,altura+9,Color("beaec6"))
				Luz.glow(c,Vector2(x,hem+altura*.54),Vector2(32,29),Color(hue,.16))
			else:
				var pos:=Vector2(x,hem+altura*.5)
				peca(c,6+col,x,hem+altura,altura,Color("ffe5e9"))
				Luz.glow(c,pos,Vector2(39,43),Color(hue,.35+.045*cos(t*3+i)))
				if not lite:
					Luz.glow(c,pos+Vector2(0,56),Vector2(35,73),Color(hue,.12))
					for k in 4:
						var f:=fposmod(t*.21+k*.29+i*.468,1.)
						var p:=pos+Vector2(sin(k*5+i+f*3)*(6+16*f),f*80)
						c.draw_rect(Rect2(p.round(),Vector2.ONE*2),Color(hue,.55*sin(PI*f)))
	if area in [3,7,8]:
		# Molduras de ferro, lampiões e relógios ficam para trás durante a subida.
		var subida:float=game.cam_y*Sheets.PX
		if area==8 and (game.torre.step=="topo" or game.torre.step=="virada"):subida=0.
		var h:=164.
		for i in range(floori((left+d)/167.)-1,ceili((right+d)/167.)+1):
			var x:=roundf(i*167.-d)
			for j in range(floori((top-subida)/h),ceili((152.-subida)/h)):
				var y:=roundf(j*h+subida+31.)
				if y<top-49 or y>155:continue
				if area==8 and game.torre.step!="sobe":continue
				var pt:=Vector2(x,y)
				if area==7:
					if posmod(i,2)==1 or not game.trem.TAPE[posmod(floori(i*167./825.),8)].begins_with("tunel"):continue
					c.draw_rect(Rect2(x-1,top-2,3,y-top),Color("543355"))
					for jnt in range(0,int(y-top),7):c.draw_rect(Rect2(x-2,top+jnt,5,2),Color("aa6f68"))
					# Rosáceas de luar sobre as vigas do túnel.
					peca(c,18 if posmod(i,4)==0 else 22,x,y+31,72,Color("a290dbe0"))
					Luz.glow(c,pt,Vector2(64,48),Color("9e93ff44"))
				else:
					peca(c,23 if area==8 else 20,x,y+27,54,Color("948fb187"))
					Luz.glow(c,pt,Vector2(49,43),Color(hue,.1))
		if area==7:
			for i in range(floori((left+d)/167.)-1,ceili((right+d)/167.)):
				if not game.trem.TAPE[posmod(floori((i*167.+84.)/825.),8)].begins_with("tunel"):continue
				var x:=roundf(i*167.-d+84)
				peca(c,10,x,top+58,60,Color("dcc2ff"))
				Luz.glow(c,Vector2(x,top+33),Vector2(47,60),Color("cba4f666"))
	if area in [0,2,10]:
		for i in range(floori((left+cam-90)/94.),ceili((right+cam+90)/94.)):
			var x:=i*94.-cam
			var gold:=posmod(i,3)==0
			var ink:=Color("f2bb96") if gold else Color("a4bfee")
			if area!=2:
				peca(c,4+posmod(i,2),x,278+4*sin(i*7),111.+18*cos(i),Color("78638e"))
			Luz.glow(c,Vector2(x,183),Vector2(64,37),Color(ink,.16))
			if lite:continue
			for j in 8:
				var f:=i*2.41+j*8.23
				var y:=193.+j*8.
				var u:=x+sin(f)*27
				var sz:=5.+4.*cos(t*1.7+f)
				c.draw_rect(Rect2(roundf(u),y,sz,1),Color(ink,.10+.07*sin(t*2+f)))
			Luz.glow(c,Vector2(x,215),Vector2(29,55),Color(ink,.105))
	if area in [4,8] and (area==4 or game.torre.step!="sobe"):
		for i in 3:
			var x:=left-64+fposmod(261.*i-t*4.-cam*.21,right-left+128.)
			var y:=52+16*i+4*cos(t*.53+i)
			# Pequenas lanternas voadoras no horizonte, fora das plataformas.
			peca(c,6+posmod(i+area,6),x,y,26,Color("c49abcab"))
			Luz.glow(c,Vector2(x,y-12),Vector2(19,23),Color("ffb65c42"))
	if lite:return
	# Brisa de pétalas à margem do passeio e cinzas junto à caldeira.
	for i in 12:
		var q:=fposmod(t*(.067+.013*(i%4))+i*.487,1.)
		var u:=left+fposmod(i*93.+q*57.+18.*sin(q*7+i)-cam*.72,right-left+36)-18.
		var y:=top+q*(167-top)
		if area in [3,8,9]:y=167-q*(167-top)
		var k:=Color(hue,.62*sin(q*PI))
		c.draw_rect(Rect2(roundf(u),roundf(y),1+roundf(2*absf(sin(q*9.2+i))),2),k)
		c.draw_rect(Rect2(roundf(u)+1,roundf(y)-1,1,1),k.lightened(.19))
