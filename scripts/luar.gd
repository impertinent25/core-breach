extends RefCounted
## Disco e iluminação no mesmo plano, atrás das copas.
## A cobertura é geométrica. Pausar ou inverter a câmera não muda a luz.
const Air:=preload("res://scripts/atmosfera.gd")
const R:=12.5
const Y:=14.0
const PITCH:=115.0
const SPACING:=Vector2(180,224)
var center:=Vector2.ZERO
var coverage:=1.0
var masks:Image
var boxes:Array[Rect2]=[]
var cols:Array[int]=[]
var positions:Array[float]=[]
var index:=0

func prepare(atlas:Texture2D,cam:float,left:float,right:float,ch:int)->void:
	if masks==null:
		masks=atlas.get_image()
		if masks.is_compressed():masks.decompress()
	# O céu se desloca só 6 milésimos da velocidade da câmera.
	# A copa anda mais rápido, revelando clareiras sucessivas sem reposicionar a lua.
	center=Vector2(290.+cam*.994,Y)
	var offset:=cam*.656+2.5
	index=floori((left-offset)/PITCH)
	boxes.clear()
	cols.clear()
	positions.clear()
	coverage=1.
	if ch in [2,3]:return
	for i in range(index,ceili((right-offset)/PITCH)+1):
		var x:=PITCH*i+offset
		var size:=Vector2(99+5*sin(i*97),124+6*cos(i*17))
		var pos:=Vector2(x-size.x*.5,115+3*sin(i*23)-size.y)
		boxes.append(Rect2(Sheets.snap(pos),size))
		cols.append(posmod(i+ch*2,3))
		positions.append(x)
	coverage=0.
	# 37 amostras da transparência sobre o disco, sem ler a GPU por quadro.
	var count:=0
	for y in range(-3,4):
		for x in range(-3,4):
			if x*x+y*y>10:continue
			coverage+=transmission(center+Vector2(x,y)*R*.30)
			count+=1
	coverage/=count

func transmission(pt:Vector2)->float:
	for j in boxes.size():
		var box:=boxes[j]
		if box.has_point(pt):
			var texel:=Vector2i((pt-box.position)/box.size*SPACING)
			return 1.-masks.get_pixel(cols[j]*180+clampi(texel.x,0,179),clampi(texel.y,0,223)).a
	return 1.

## O disco recebe o mesmo contraste em todas as câmeras. Só a névoa
## reage à cobertura, sempre antes dos trilhos e das duas fileiras de copas.
func draw_moon(c:CanvasItem,texture:Texture2D,t:float,chapter:int)->void:
	var lake:=chapter==1
	var hue:=Color("91dfff") if lake else Color("b7bcf4")
	var light:=smoothstep(0.,.96,coverage)
	var at:=Sheets.snap(center)
	if light>0.:
		var drift:=Vector2(2.*sin(t*.38),cos(t*.57))
		Air.glow(c,at,Vector2(38,36),Color("e6c3f2",.32*light))
		Air.glow(c,at+Vector2(-11,19)+drift,Vector2(29,41),Color(hue,.13*light))
		if not Settings.mobile_lite:
			for i in 8:
				var h:=fposmod(t*.048+i*.73,1.)
				var pt:=center+Vector2(-4.-h*18.+sin(i*9.+h*3.)*11.,13.+h*41.)
				c.draw_rect(Rect2(Sheets.snap(pt),Vector2.ONE),Color(hue,.54*light*sin(h*PI)))
	# A curva de cor do cenário eleva os realces. Reservar margem para as crateras.
	var tint:=Color("d6d5db") if chapter==4 else Color("e2dce0")
	var disk:=Rect2(Sheets.snap(center-Vector2.ONE*R),Vector2.ONE*R*2.)
	c.draw_texture_rect_region(texture,disk,Rect2(852,400,96,96),tint)
