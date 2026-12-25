extends Node2D
## Arte a 480×270. O progresso pertence ao slot selecionado.
var g
const PUFF = preload("res://assets/stage/nuvem.png")
const BULBS := [Color("ffd677"), Color("76ece2"), Color("ff93af"), Color("c1a5ff")]
var bulbs := false
var carnival := false
var sugar := false
var active := false

func iniciar(jogo):
	g = jogo
	name = "ParqueVivo"
	scale = Vector2.ONE * Sheets.ART
	z_index = -6

func _process(_delta: float) -> void:
	visible = g != null and g.mode != 0 and g.mode != 5
	if not visible:
		return
	var count := int(Save.data.get("places", 1))
	carnival = int(Save.data.get("clears", 0)) > 0
	bulbs = carnival or count >= 3
	sugar = carnival or count >= 10
	active = g.cam_x >= 930.0 and g.cam_x < 2400.0
	var pulse := sin(float(g.clock)*2.0)
	for i in g.horses.size():
		var horse: Sprite2D = g.horses[i]
		horse.self_modulate = Color.WHITE
		if active and bulbs:
			horse.self_modulate = Color(1.22,1.21,1.16).lerp(BULBS[i%4]*1.4,0.18+0.07*pulse)
			horse.self_modulate.a = 1.0
	g.clouds.color = Color("ffd9ee") if sugar else Color(1.0,0.72,0.88,0.85)
	queue_redraw()

func px(x: float,y: float,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, h),c)

func spark(x: float,y: float,c: Color) -> void:
	px(x-2,y,5,1,c)
	px(x,y-2,1,5,c)
	px(x,y,1,1,Color("fff7cf"))

func _draw() -> void:
	if g == null:
		return
	var t: float = g.clock
	var x0: float = g.cam_x * Sheets.PX
	var hall: bool = g.cam_x >= 12650.0 and g.cam_x < 14300.0
	var tower: bool = g.cam_x >= 17000.0 and g.cam_x < 17600.0
	var party: bool = carnival and (g.cam_x < 940.0 or g.cam_x >= 18100.0)
	# Um fio de lâmpadas acompanha a paralaxe, acima da área de ação.
	if (active and bulbs) or party:
		var previous := Vector2.ZERO
		for j in range(-1,27):
			var x := float(j*20)-fposmod(x0*0.75,20.0)
			var y := 44.0+9.0*absf(sin((x+x0*0.75)*PI/160.0))
			if j >= 0:
				draw_line(previous,Vector2(roundf(x),roundf(y)),Color("362040"))
			previous = Vector2(roundf(x),roundf(y))
			var num := j + floori(x0*0.75/20.0)
			var c: Color = BULBS[posmod(num,4)]
			var lit := sin(t*2.1+num*0.8)>-0.68
			px(x-1,y,3,3,Color("44223e"))
			px(x-2,y+3,5,4,c if lit else c.darkened(0.58))
			if lit:
				px(x-1,y+4,2,2,Color("fffbd1"))
				for k in 3:
					px(x-4-k*2,y+1-k,9+k*4,8+k*2,Color(c,0.06))
				if active:
					# Reflexos interrompidos pela textura metálica do piso molhado.
					for k in 4:
						px(x-3+sin(t*2.0+k)*2,185+(num%3)*12+k*3,7-k,1,Color(c,0.26-0.04*k))
	if hall or (g.cam_x >= 14850 and g.cam_x < 17020):
		for j in 9:
			var x := fposmod(j*135.0+t*6.0-x0*0.38,620.0)-92.0
			var y := 123.0+float(j%4)*8.0+sin(t+j)*2.0
			px(x,y,68,5,Color("b7cdf012"))
			px(x+13,y-3,39,3,Color("b7cdf00e"))
	if tower and sugar:
		for j in 4:
			var x := fposmod(j*164.0-x0*0.25+t*5.0,656.0)-136.0
			var y := 41.0+sin(t+j)*5.0+(j%3)*8.0
			var frame := posmod(floori(t*2.0)+j,3)
			draw_texture_rect_region(PUFF,Rect2(roundf(x),roundf(y),124,60),Rect2(frame*124,0,124,60),Color(1.10,1.38,1.15,0.8))
			spark(x+41,y+22,BULBS[j%4])
			if sin(t*2.1+j)>0.2:
				spark(x+76,y+20,Color("fff1bb"))
	if active or hall or party or tower:
		for j in (26 if party else 10):
			var x := fposmod(j*103.0-x0*(0.22+j%3*0.14)+sin(t+j)*6.0,480.0)
			var y := 52.0+fposmod(j*79.0-t*(7.0+j%4),106.0)
			if sin(t*2.8+j)>0.86:
				spark(x,y,BULBS[j%4])
			else:
				px(x,y,1,2,Color(BULBS[j%4],0.58))
