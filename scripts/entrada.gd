extends Node2D
## A bilheteria tem um palco próprio. A dupla e seus trajes continuam no mundo.
const Oficina:=preload("res://scripts/oficina.gd")
const Ar:=preload("res://scripts/atmosfera.gd")
const SKY:=preload("res://assets/bosque_v035/ceu.png")
const WOODS:=preload("res://assets/bosque_v035/arvores.png")
const CLOUDS:=preload("res://assets/bosque_v038/nuvens.png")
var g
var pan:=0.

func _init(game)->void:
	g=game
	name="Bilheteria"
	z_index=-6
	scale=Vector2.ONE*Sheets.ART
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func _process(dt:float)->void:
	visible=g.mode==0
	if not visible:return
	var menu=g.hud.telas
	var target:float=clampf(menu.main_i-1.,-1.,1.) if menu.screen=="" else 1.
	pan=0. if Settings.still_camera else lerpf(pan,target,1.-exp(-dt*6.))
	queue_redraw()

func _draw()->void:
	var t:float=0. if Settings.still_camera else g.clock
	var shop:bool=g.hud.telas.screen!=""
	var center:=105. if shop else 240.
	draw_rect(Rect2(-5,-5,490,280),Color("150f30"))
	draw_texture_rect_region(SKY,Rect2(0,0,480,179),Rect2(160,0,710,262),Color("8870bb"))
	for j in 4:
		var pos:=Vector2(-44+j*136+sin(t*.16+j)*8-pan*3.,35+29*sin(j*4.))
		draw_texture_rect_region(CLOUDS,Rect2(pos.round(),Vector2(154,58)),Rect2(j%3*256,j/3*96,256,96),Color("eba5f396"))
	for j in 32:
		var pos:=Vector2(4+posmod(j*43,472),5+posmod(j*31,109))
		var light:=Color("ffedb8",.62+.29*sin(t*2.+j))
		draw_rect(Rect2(pos,Vector2.ONE),light)
		if j%4==0:
			Ar.glow(self,pos,Vector2(5,5),light)
			draw_rect(Rect2(pos-Vector2.RIGHT,Vector2(3,1)),light)
			draw_rect(Rect2(pos-Vector2.DOWN,Vector2(1,3)),light)
	Ar.glow(self,Vector2(center,96),Vector2(181,97),Color("e073c195"))
	for i in 6:
		var pos:=Vector2(31+i*79-pan*5,133+9*cos(i*1.8))
		Oficina.piece(self,[2,1,0,2,0,1][i],pos,120,Color("9784cf"))
	for i in 2:
		var x:=i*454+13
		draw_texture_rect_region(WOODS,Rect2(roundf(x-92-pan*7),-34,181,222),Rect2(180*i,0,180,224),Color("a8a1e5"))
	for j in 11:
		var x:=j*50-7-roundi(pan*8)
		Oficina.piece(self,11,Vector2(x,150),62,Color("b2a2bb"))
		Oficina.piece(self,5,Vector2(x,167),76,Color("abafe4"))
	draw_texture_rect_region(Oficina.PISO,Rect2(0,174,480,96),Rect2(8,5,480,102),Color("c89cd7"))
	for j in 8:draw_rect(Rect2(0,174+j*2,480,2),Color("261439",.77-j*.09))
	for i in 2:
		var x:=20+i*(173 if shop else 440)
		Ar.glow(self,Vector2(x,173),Vector2(22,4),Color("120920df"))
		Oficina.piece(self,3,Vector2(x,125),115)
		Ar.glow(self,Vector2(x,94),Vector2.ONE*(34+sin(t*2.)),Color("ffab4fb0"))
		Oficina.piece(self,5,Vector2(x,171),56)
		Ar.glow(self,Vector2(x,189),Vector2(46,22),Color("ffb86a60"))
	if not shop:
		var moon:=Vector2(88,30)
		Ar.glow(self,moon,Vector2(35,35),Color("ffce7697"))
		draw_circle(moon,11,Color("f9cd7e"))
		draw_circle(moon-Vector2.ONE,10,Color("fff0ba"))
		for pt in [Vector2(-6,3),Vector2(-3,7),Vector2(5,-7)]:
			draw_circle(moon+pt,2,Color("ebac7560"))
		Ar.glow(self,moon,Vector2(18,18),Color("ffffe188"))
	for i in 2:
		var limit:=4 if shop else 5
		for j in limit:
			var x:=12+j*16 if i==0 else 468-j*16
			var y:=10+roundi(sin((j+1.)/6.*PI)*13)
			draw_line(Vector2(x,y),Vector2(x+(-16 if i==0 else 16),10+roundi(sin(j/6.*PI)*13)),Color("422449"),2)
			Ar.glow(self,Vector2(x,y),Vector2(8,8),Color("ffbe5b88"))
			draw_rect(Rect2(x-1,y,3,4),Color("ffe58f"))
