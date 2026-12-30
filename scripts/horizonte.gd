extends Node2D
## Camada de distância independente dos trilhos e dos elementos jogáveis.
const Oficina:=preload("res://scripts/oficina.gd")
const Ar:=preload("res://scripts/atmosfera.gd")
const NUVENS:=preload("res://assets/bosque_v038/nuvens.png")
var g
var last:=-1

func _init(game)->void:
	g=game
	name="Horizonte"
	scale=Vector2.ONE*Sheets.ART
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	material=g._pixel_art
	z_index=-49

func _process(_dt:float)->void:
	visible=not g.bosque.active and (g.night.visible or g.manha.on)
	if not visible or last==Engine.get_physics_frames():return
	last=Engine.get_physics_frames()
	queue_redraw()

func _draw()->void:
	var t:float=g.clock
	var origin:float=g.view_left*Sheets.PX
	var cam:float=g.cam_x*Sheets.PX
	var day:bool=g.manha.on
	if day:
		_aurora(origin,cam,0. if Settings.still_camera else t)
		return
	var party:bool=day or int(Save.data.get("clears",0))>0
	var flight:bool=g.poco.flying
	var ride:bool=g.trilho.active
	var roof:bool=g.cam_x>=17050 and g.cam_x<17600
	var high:=flight or roof
	var y:=168. if roof else (218. if flight else 146.)
	var moon:float=origin+fposmod(470.-g.night.region_rect.position.x+72,960)-72
	# Dois bancos distantes. A distância é contínua mesmo ao subir no trem.
	for layer in (1 if Settings.mobile_lite or ride else 2):
		var u:float=cam*(.021+layer*.022)+(0. if Settings.still_camera else t*(.92+layer*.76))
		var span:=161.+layer*47.
		for n in range(floori((origin+u)/span)-1,ceili((origin+u+550.)/span)+1):
			var id_cloud:=posmod(n*5+layer*3,6)
			var cloud_w:=span*(.88+.18*sin(n*3.+layer))
			var pt:=Vector2(n*span-u,55.+layer*39.+29.*sin(n*4.+.52))
			var box:=Vector2(cloud_w,cloud_w*.375)
			draw_texture_rect_region(NUVENS,Rect2((pt-box*.5).round(),box),Rect2(id_cloud%3*256,id_cloud/3*96,256,96),Color("ffdecfb0") if day else Color("cbb0ffcc"))
	var hue:=Color("db9fcd") if day else Color("9678cf")
	var drift:=cam*.114-clampf(cam-3600.,0.,12360.)*.047
	for i in range(floori((drift+origin)/118.)-1,ceili((drift+origin+548.)/118.)+1):
		var x:=118.*i-drift
		var vista:=[0,2,1,2,1,0,7,2,1,0,12,2,0,1,12,0,8,0,10,2,0,12,0,2]
		var id:int=vista[posmod(i,vista.size())]
		var width:=98.+18.*cos(i*2.)
		var center:=Vector2(x,y-width*.36+7*sin(i*8.))
		if id in [0,1,2]:
			Oficina.piece(self,0,center+Vector2(51,11),width*.69,Color(hue.darkened(.21),.46))
		Oficina.piece(self,id,center,width,Color(hue,.68 if not high else .53))
		if id==2:
			for k in (4 if Settings.mobile_lite else 8):
				var pt:=center+Vector2.from_angle(k*TAU/8.+t*.17)*width*.355
				draw_rect(Rect2(pt.round(),Vector2.ONE*2),Color("ffcacaac"))
		Ar.glow(self,Vector2(x,y-14),Vector2(116,48),Color("fbbbf048") if day else Color("8052bc62"))
	if not high:
		for j in range(floori((cam*.27+origin)/64.),ceili((cam*.27+origin+560)/64.)+1):
			var x:=j*64.-cam*.27
			Oficina.piece(self,5,Vector2(x,y+5),77,Color("9374bd") if party else Color("644987"))
	if not ride and (high or party):
		for j in 3:
			var x:=origin-65.+fposmod(181.+j*254.-t*(7+j)-cam*.056,740.)
			var pos:=Vector2(x,43.+j*22+6*sin(t*.76+j))
			if absf(moon-x)<55 and not day:continue
			Oficina.piece(self,12,pos,35+j*7,Color("a28bbec9") if not day else Color("ffe0d5da"))

# Três silhuetas em profundidade sob a neblina, sem luzes sobre as placas.
func _aurora(left:float,cam:float,t:float)->void:
	var right:float=g.view_right*Sheets.PX
	var sun:=470.-roundf(g.manha.sky.region_rect.position.x)+floorf(left)
	var top:float=g.view_top*Sheets.PX
	Ar.glow(self,Vector2(sun,top+45),Vector2(97,80),Color("ffdd8844"))
	var layers:=2 if Settings.mobile_lite else 3
	for layer in layers:
		var drift:=roundf(cam*(.061+layer*.052))
		var poly:=PackedVector2Array()
		for i in range(floori((left+drift)/4.)-1,ceili((right+drift)/4.)+2):
			var x:=i*4.
			var y:=83.+layer*16.+12.*sin(x*.018+layer)+4.*sin(x*.047)+1.4*sin(x*.115)
			poly.append(Vector2(x-drift,roundf(y)))
		var tint:Color=[Color("c675977c"),Color("92649c99"),Color("554879b5")][layer]
		draw_polyline(poly,Color("ffcf9d9a"),2)
		poly.append(Vector2(poly[-1].x,167))
		poly.append(Vector2(poly[0].x,167))
		draw_colored_polygon(poly,tint)
		if layer==0:
			for i in range(floori((left+drift)/236.)-1,ceili((right+drift)/236.)+1):
				var x:=236.*i-drift
				Oficina.piece(self,2 if posmod(i,2)==0 else 0,Vector2(x,93),78,Color("dc9cafa9"))
		Ar.glow(self,Vector2(sun,89+layer*8),Vector2(236,36),Color("ffd0a44b"))
	for i in 3:
		var x:=left-60.+fposmod(282.+t*6.5+12*i-cam*.041,right-left+120.)
		var y:=37.+sin(t*.54+i)*2.+absf(i-1)*5.
		var h:=roundf(1.5*sin(t*3.+i))
		for d in [-1,1]:
			draw_line(Vector2(x,y).round(),Vector2(x+3*d,y+h-1).round(),Color("764865bf"))

	# Repor a fachada original à frente da névoa e manter a leitura da placa.
	var offset:=roundf(g.manha.sky.region_rect.position.x)-floorf(left)
	var nevoa:=smoothstep(18396.,18510.,float(g.cam_x))
	var cor:=Color(1,1,1,.44*(1.-nevoa))
	draw_texture_rect_region(g.manha.sky.texture,Rect2(524.-offset,roundf(top)+93,130,84),Rect2(524,93,130,84),cor)
	draw_texture_rect_region(g.manha.sky.texture,Rect2(518.-offset,roundf(top)+82,142,11),Rect2(518,82,142,11),cor)
	Ar.glow(self,Vector2(586.-offset,roundf(top)+106.),Vector2(158,46),Color("ffb68f",.08+.31*nevoa))
