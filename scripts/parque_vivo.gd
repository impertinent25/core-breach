extends Node2D
## Atrações decorativas entre o fundo e a área de jogo. Sem colisão ou aleatoriedade.
var g

static func install(jogo, _world: Node2D) -> void:
	var node=load("res://scripts/parque_vivo.gd").new()
	node.g=jogo
	node.process_mode=Node.PROCESS_MODE_PAUSABLE
	node.name="Atracoes"
	node.scale=Vector2.ONE*Sheets.ART
	node.z_index=-5
	node.texture_filter=TEXTURE_FILTER_NEAREST
	jogo.add_child(node)
	jogo.add_child(preload("res://scripts/palco.gd").new(jogo))

const ART := ["vagao","pipoca","balao","espia","menta","malabares","caldeira","carteiro"]
const AREAS := [
	["vagao","pipoca"], ["carteiro","malabares"], ["balao","vagao"],
	["menta","caldeira"], ["balao","carteiro"], ["espia","malabares"],
	["carteiro","pipoca"], ["vagao","espia"], ["balao","malabares"],
	["menta","espia"], ["balao","pipoca"]
]
const TINT := [Color("ffc461"),Color("7bf6d6"),Color("ffa6cc")]
const INK := Color("382044")
var sheets := {}
var area := 0
var cam := 0.0
var t := 0.0
var count := 0
var via:Node2D
var _tubo_apagado:=false
var clap := -3.0
var last_hits := 0
var cheer := -5.0
var party := false
var previous := -1
var motion := true
var quiet := false
var ready_light := false

func _ready() -> void:
	via=Node2D.new()
	via.name="Trilho distante"
	via.z_index=-7
	via.draw.connect(_via_distante)
	add_child(via)
	for key in ART:
		sheets[key]=load("res://assets/parque_vivo/"+key+".png")
	visible=false

# A simulação atualiza estas camadas só a 60 Hz. Reutilize o desenho
# entre dois passos de física quando o painel apresentar mais quadros.
var _last_step:=-1
func _process(_delta: float) -> void:
	var step:=Engine.get_physics_frames()
	if step==_last_step and OS.has_feature("mobile"):
		return
	_last_step=step
	visible = g.mode==2 and not g.cinema.visible
	if not visible:return
	area=Stage.place_of(g.cam_x)
	via.visible=area==2
	if via.visible!=_tubo_apagado:
		_tubo_apagado=via.visible
		var luz:=Color("9b91bd") if via.visible else Color.WHITE
		g.pipes[0].self_modulate=luz
		for i in 3:g.lumps[i].self_modulate=luz
	if via.visible:via.queue_redraw()
	motion=not Settings.still_camera
	t=float(g.clock) if motion else 1.36
	cam=(float(g.cam_x)-float(Stage.ZONES[area][0]))*Sheets.PX
	party=g.restaurado(4) and area in [0,10]
	ready_light=party or g.restaurado(2)
	var rescue := int(g.rescued)
	if previous>=0 and rescue>previous and motion:
		cheer=t
	if motion and g.hits>=3 and g.hits>last_hits and t-clap>1.8:
		clap=t
	last_hits=int(g.hits)
	if not motion or t<clap:clap=-3
	if not motion or t<cheer:cheer=-5
	previous=rescue
	quiet=not g.enemies.is_empty() or g.banner_t>0
	queue_redraw()

func _rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func _star(x: float,y: float,c: Color) -> void:
	_rect(x-2,y,5,1,c)
	_rect(x,y-2,1,5,c)
	_rect(x,y,1,1,Color("fff8d5"))

func _art(key: String,x: float,y: float,i: int,flip: bool=false,far: bool=false) -> void:
	if x < g.view_left*Sheets.PX-40 or x>g.view_right*Sheets.PX+40:return
	var n := posmod(i,12)
	var tint := Color("aea3c5") if far else Color("d5c2ce")
	if party:tint=tint.lightened(.24)
	if quiet:tint=tint.darkened(.23)
	tint=tint.darkened(.14*smoothstep(346.,394.,x)*smoothstep(93.,113.,y))
	var width := -80 if flip else 80
	draw_texture_rect_region(sheets[key],Rect2(roundf(x)-40,roundf(y)-55,width,64),
		Rect2(n%4*80,floori(n/4.0)*64,80,64),tint)
	if x>10 and x<470:count+=1

func _line(a: Vector2,b: Vector2,c: Color,width: float=1.0) -> void:
	draw_line(a.round(),b.round(),c,width,false)

func _track_y(x: float) -> float:
	return 111+10*sin((x+cam*.22)*.019+area*.5)

# O espaço local desta camada é em pixels da arte. O recorte visível varia
# de forma assimétrica junto aos limites do cenário e durante o zoom.
const SPAN:=62.
const CART_PITCH:=416.
const AXLE:=13.

func _rail()->void:
	var left:float=g.view_left*Sheets.PX
	var right:float=g.view_right*Sheets.PX
	var shift:=cam*.22
	var a:=floori((left+shift)/SPAN)-1
	var b:=ceili((right+shift)/SPAN)+1
	for j in range(a,b+1):
		var x:=roundf(j*SPAN-shift)
		var y:=roundf(_track_y(x))
		_line(Vector2(x,y),Vector2(x,168),Color("442957"),3)
		_line(Vector2(x,y+5),Vector2(x+18,y+24),Color("8a436f"),2)
		_line(Vector2(x,y+5),Vector2(x-18,y+24),Color("8a436f"),2)
		_rect(x-2,y+4,6,3,Color("bc6080"))
		_rect(x-4,166,9,3,INK)
		_rect(x-3,166,7,1,Color("bc6080"))
		if ready_light:_rect(x,y+5,2,1,TINT[posmod(j,3)])
	# Uma única polilinha evita frestas entre os segmentos e mantém a
	# amostragem solidária aos postes durante a rolagem.
	var path:=PackedVector2Array()
	var shadow:=PackedVector2Array()
	for j in range(floori((left+shift)/6.)-2,ceili((right+shift)/6.)+3):
		var x:=roundf(j*6.-shift)
		var point:=Vector2(x,roundf(_track_y(x)))
		path.append(point)
		shadow.append(point+Vector2(0,2))
	draw_polyline(shadow,INK,4)
	draw_polyline(path,Color("cf847d"),2)
	var travel:=58.+t*(93. if area==7 else 64.)-shift
	for i in range(ceili((left-46.-travel)/CART_PITCH),floori((right+46.-travel)/CART_PITCH)+1):
		var x:=roundf(travel+i*CART_PITCH)
		var back:=_track_y(x-AXLE)
		var front:=_track_y(x+AXLE)
		# O pivô do atlas fica entre os dois pontos de contato das rodas.
		draw_set_transform(Vector2(x,roundf((back+front)*.5)),atan2(front-back,2.*AXLE))
		_art("vagao",0,0,floori(t*6),false,true)
		draw_set_transform(Vector2.ZERO)
		if x>10 and x<470:count+=1

func _air(key: String,far: bool) -> void:
	var mail := key=="carteiro"
	var rate := .17 if far else .49
	var speed := (53 if mail else -25) if far else 72
	var drift := 72 if mail else 385
	var x := fposmod(drift+t*speed-cam*rate,420)+26
	var y := (103 if mail else 99)+sin(t*1.85+area)*5+sin((x+cam*rate)*.026)*5
	if not far:y+=31
	if area==2:y-=10
	if not mail: y+=smoothstep(265.0,341.0,x)*17
	for j: int in [-1,0,1]:
		var xx := x+j*420
		_art(key,xx,y,floori(t*(8 if mail else 5)),speed<0,far)
		if not quiet and mail:
			for k in 3:
				var u := fposmod(t*.78+k*.33,1)
				var xx2 := xx-13-u*19
				if k==1:_star(xx2,y-8+u*9,TINT[k])
				else:_rect(xx2,y-6+u*7,2,2,TINT[k])

func _booth(key: String,far: bool) -> void:
	var rate := .24 if far else .63
	var shift := 336.0 if far else 134.0
	if area==1:shift=263.0
	if area==6:shift=289.0
	if area==5:shift=352.0 if far else 60.0
	if area==8:shift=184.0
	if area==9:shift=115 if far else 334
	var fixed := area in [3,5,9]
	var scroll := cam*rate
	if area==7:scroll+=float(g.trem.run)*.16
	var x := shift if fixed else fposmod(shift-scroll-26,409.0)+26
	var y := 136 if far else 149
	if area==7:y=129
	if area==5:y=151
	if area==6:y=130
	if area==9:y=121
	if area==3 and far:y=142
	if area==8 and not far:y=126
	for j: int in [-1,0,1]:
		var xx := x+j*409
		if xx<g.view_left*Sheets.PX-40 or xx>g.view_right*Sheets.PX+40 or (fixed and j!=0):continue
		var lamp := (area+1)%3
		if key!="espia" or area in [5,9]:
			for side in [-1,1]:
				_rect(xx+side*18-2,y+1,5,169-y,INK)
				_rect(xx+side*18-2,y+2,2,166-y,Color("714269"))
		_rect(xx-29,y,58,6,INK)
		_rect(xx-27,y+1,54,2,Color("ae6482"))
		for k in 6:
			var c: Color = TINT[lamp].darkened(.24) if posmod(k+int(t*3),3)==0 else Color("714061")
			_rect(xx-23+k*9,y+3,2,2,c)
		var idx := floori(t*(5.6 if key=="malabares" else 4.6)+area+3*j)
		if key=="espia" and motion and t-clap<.65:
			idx=mini(11,6+floori((t-clap)*10))
		elif key=="espia" and area==7:
			if g.trem.chasing and motion:idx=posmod(floori(t*10),5)+7
			elif g.trem.active() and motion:idx=floori(t*6.6)
		if area==9 and key=="menta" and not g.enemies.is_empty() and motion:idx=floori(t*7)
		var rise := 0.0
		if key=="malabares" and t-clap<.6:
			rise=sin(PI*(t-clap)/.6)*10
		_art(key,xx,y-rise,idx,far,far)
		if t-clap<.5 and key in ["menta","pipoca","caldeira","malabares"]:
			for s: int in [-1,1]:
				_star(xx+s*(17+16*(t-clap)),y-26-(t-clap)*24,TINT[lamp])
		if not quiet and key in ["pipoca","caldeira"] and posmod(idx,12) in [4,5]:
			_star(xx+10,y-47,TINT[0])

func _fire(x: float,y: float,amount: float,idx: int) -> void:
	if amount<0 or amount>1:return
	var r := 2+23*(1-pow(1-amount,2))
	for k in 11:
		var dir := Vector2.from_angle(k*TAU/11+.2*idx)
		var p := Vector2(x,y+amount*amount*14)+dir*r*(.85+sin(k*8.0)*.16)
		if amount<.65:_line(p-dir*3,p,Color(TINT[idx],.86))
		if amount<.8 or k%2==0:_rect(p.x,p.y,2 if amount<.78 else 1,2,TINT[(idx+k)%3])

func _draw() -> void:
	count=0
	_lower_edge()
	preload("res://scripts/palco.gd").adornar(self,g,area,t)
	if area==2 or (area==8 and g.torre.step=="sobe"):return
	var pair: Array=AREAS[area]
	for j in 2:
		var key: String=pair[j]
		if key=="vagao":_rail()
		elif key in ["balao","carteiro"]:_air(key,j==0)
		else:_booth(key,j==0)
	if not quiet and motion and area!=10:
		var f := fposmod(t+area*2.3,7.0 if party else 21.0)
		if t-cheer<2:f=t-cheer
		if party or t-cheer<2 or area in [0,2,4,8]:
			_fire(225,59,f*.92,area%3)
			_fire(278,39,(f-.52)*1.1,(area+1)%3)
		# Golden postman flies by after a rescue on restored park maps.
		if ready_light and t-cheer<2.3 and "carteiro" not in pair:
			_art("carteiro",-30+245*(t-cheer),85-14*sin(t*3),floori(t*9))

# Friso à frente do piso e atrás dos pés. Nunca atravessa o vão entre vagões.
func _lower_edge()->void:
	if area in [3,4,7,8] or g.bosque.active or absf(g.cam_y)>4:return
	var studio:=preload("res://scripts/oficina.gd")
	var edge:int=[5,7,11,0,0,8,13,0,0,11,5][area]
	var rate:=1.0 if area==2 else 1.06
	var offset:float=g.cam_x*Sheets.PX*rate
	var tint:=Color("bfa3cd") if party else Color("83719edb")
	var start:=floori((offset-56)/79.)
	for j in range(start,start+10):
		var x:=roundf(j*79.-offset)
		var y:=273. if edge==5 else 277.
		if edge==5 or posmod(j,3)==1:
			studio.piece(self,edge,Vector2(x,y),88 if edge==5 else 45,tint)

# O trilho do passeio fica entre o horizonte e as tendas da corrida.
# Os eixos acompanham as duas cotas da mesma curva amostrada pela via.
func _cota(x:float)->float:
	return 78.+5.5*sin(x*.016)+2.5*cos(x*.027)

func _via_distante()->void:
	if area!=2:return
	var shift:=roundf(cam*.18)
	var left:float=g.view_left*Sheets.PX
	var right:float=g.view_right*Sheets.PX
	var a:=floori((left+shift)/96.)-1
	var b:=ceili((right+shift)/96.)+1
	for j in range(a,b):
		var x:=j*96.-shift
		var y:=roundf(_cota(x+shift))
		via.draw_rect(Rect2(x-1,y,2,146-y),Color("49335f"))
		for dir in [-1,1]:
			via.draw_line(Vector2(x,y+12),Vector2(x+dir*13,y+1),Color("483462"))
	var line:=PackedVector2Array()
	for j in range(floori((left+shift)/5.)-1,ceili((right+shift)/5.)+2):
		line.append(Vector2(j*5.-shift,roundf(_cota(j*5.))))
	via.draw_set_transform(Vector2(0,1))
	via.draw_polyline(line,Color("26183d"),2)
	via.draw_set_transform(Vector2(0,0))
	via.draw_polyline(line,Color("896084"),1)
	via.draw_set_transform(Vector2.ZERO)
	var u:=30.+t*62.-shift
	var k:=.75
	for n in range(ceili((left-32.-u)/485.),floori((right+32.-u)/485.)+1):
		var x:=roundf(u+n*485.)
		var back:=_cota(x+shift-AXLE*k)
		var front:=_cota(x+shift+AXLE*k)
		var idx:=posmod(floori(t*6),12)
		via.draw_set_transform(Vector2(x,roundf((back+front)*.5)),atan2(front-back,2.*AXLE*k),Vector2.ONE*k)
		via.draw_texture_rect_region(sheets["vagao"],Rect2(-40,-55,80,64),Rect2(idx%4*80,floori(idx/4.)*64,80,64),Color("937eaf"))
		via.draw_set_transform(Vector2.ZERO)
