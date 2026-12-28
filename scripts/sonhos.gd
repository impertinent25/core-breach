extends Node2D
## O último nó do CanvasLayer recebe o toque antes dos controles de jogo.
## Não pausa SceneTree. O jogo mantém o modo e o callback da conversa.
const FALAS := [
	[["ISIS", "Flor, cuide do meu sonho!"],
	 ["MARIA FLOR", "Au! Guardo seus sonhos, Isis."]],
	[["ISIS", "A máquina prendeu os vizinhos!"],
	 ["MARIA FLOR", "Au! Vamos soltar os quatro!"]],
	[["ISIS", "Flor, pegue a minha estrela!"],
	 ["MARIA FLOR", "Auuu! Suba! Vamos juntas!"]],
	[["ISIS", "Mãe! O parque está livre!"],
	 ["ISIS", "Flor, sua sombra fugiu!"]]
]
var film_paused:=false
signal input_device(is_pad: bool)

const FPS := 30
const FRAMES := 6*FPS
const REPLY := FRAMES/2
const PAGE := 64
const ATLAS := "res://assets/sonhos/v024/filme_%d_%d.png"
# Câmera fixa: dois planos estáveis por fala, usando a mesma atuação.
const STILLS := [[18,69,111,155],[27,79,114,160],[16,63,108,156],[14,66,106,158]]
var seen := 0
var shot := -1
var time := 0.0
var skip := false
var cell := 0
var sheet: Texture2D
var pages: Array[Texture2D] = []
var shortcut: String = "J"
var use_pad := false
var film := Sprite2D.new()
var wings:=Node2D.new()
const AIR:=preload("res://scripts/atmosfera.gd")
const LEAVES:=preload("res://assets/bosque_v037/orla.png")
const CANOPY:=preload("res://assets/bosque_v035/arvores.png")
const NIGHT:=preload("res://assets/bosque_v038/nuvens.png")
var art_frame:=0
var cast:=preload("res://scripts/elenco.gd").new()
var iris:=Polygon2D.new()
var rim:=PackedVector2Array()

func _ready() -> void:
	film.centered=false
	film.hframes=8
	film.material=ShaderMaterial.new()
	film.material.shader=preload("res://scripts/filme_palco.gdshader")
	film.material.set_shader_parameter("sky_map",NIGHT)
	iris.show_behind_parent=true
	add_child(iris)
	iris.add_child(film)
	iris.add_child(wings)
	wings.draw.connect(_scenery)
	iris.add_child(cast)
	visible=false
	texture_filter=TEXTURE_FILTER_NEAREST
	visibility_changed.connect(_release_hidden)

func _release_hidden()->void:
	if not visible:
		cast.clear()
		film.texture=null
		sheet=null
		pages.clear()

# Pede só o filme seguinte antes do gatilho. O áudio e as marcas de
# progresso continuam sendo responsabilidade de show_once e Game._film.
var queued := -1
var waiting: Array[String] = []

func warm(id:int) -> void:
	if visible or (seen & (1 << id)) or id == queued:
		return
	discard()
	queued=id
	for i in 3:
		var path:=ATLAS%[id,i]
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			waiting.append(path)

func discard() -> void:
	for path in waiting:
		ResourceLoader.load_threaded_get(path)
	waiting.clear()
	queued=-1

func _exit_tree() -> void:
	discard()

func _prepare(id:int)->bool:
	if queued!=id:
		discard()
	# Três páginas somente da cena atual. O segundo plano antecipa as leituras.
	pages.clear()
	for i in 3:
		var path:=ATLAS%[id,i]
		if not ResourceLoader.exists(path):
			break
		var tex:Texture2D
		if path in waiting:
			waiting.erase(path)
			tex=ResourceLoader.load_threaded_get(path) as Texture2D
		else:
			tex=load(path) as Texture2D
		if not tex or tex.get_size()!=Vector2(3840,2160):
			break
		pages.append(tex)
	discard()
	if pages.size()==3 and cast.prepare() and cast.shots[id].size()==FRAMES:
		film.vframes=8
		return true
	pages.clear()
	return false

func _aperture()->void:
	rim.clear()
	var phase:=minf(time,6.0-time)
	if Settings.still_camera or phase>=0.38:
		iris.clip_children=CanvasItem.CLIP_CHILDREN_DISABLED
		iris.polygon=PackedVector2Array()
		return
	var radius:=lerpf(8,540,smoothstep(0.0,0.38,phase))
	for i in 10:
		var a:=-PI*0.5+i*TAU/10.0
		rim.append(Vector2(240,135)+Vector2.from_angle(a)*radius*(1.0 if i%2==0 else 0.54))
	iris.polygon=rim
	iris.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	rim.append(rim[0])

func _paint()->void:
	var frame:int=STILLS[shot][cell/(FRAMES/4)] if Settings.still_camera else cell
	cast.display(shot,frame)
	if not Settings.still_camera or art_frame!=frame:
		art_frame=frame
		wings.queue_redraw()
	film.material.set_shader_parameter("which",shot)
	film.material.set_shader_parameter("clock",float(frame)/FPS)
	var focus:=Vector2(240,122)
	var strength:float=[0.16,0.12,0.14,0.26][shot]
	if shot==1:
		# Acompanhar o despertar da máquina e depois abrir para os quatro.
		# A pista da máquina rege a luz, sem repetir nem suprimir quadros de filme.
		var luz:float=preload("res://scripts/gestos73.gd").PISTAS["1_Despertar"][frame]
		var wake:=smoothstep(60.0,112.0,luz)
		focus.y=lerpf(150.0,100.0,wake)
		strength+=0.17*sin(PI*wake)
	film.material.set_shader_parameter("focus",focus)
	film.material.set_shader_parameter("strength",strength)
	_aperture()
	var tile:=pages[frame/PAGE]
	if tile!=sheet:
		sheet=tile
		film.texture=sheet
	film.frame=frame%PAGE

func show_once(id: int) -> void:
	if visible or id<0 or id>=FALAS.size() or (seen & (1 << id)):
		return
	if not _prepare(id):
		return
	seen |= 1 << id
	time = 0.0
	shot = id
	wings.queue_redraw()
	skip = false
	film_paused=false
	cell = 0
	_paint()
	visible = true
	queue_redraw()

func tick(delta: float) -> void:
	if not visible:
		return
	if film_paused and not skip:return
	time += delta
	# 60 Hz / 30 fps = dois passos iguais, inclusive nas fronteiras exatas.
	var next := floori(time*FPS+0.000001)
	if skip or next>=FRAMES:
		hide()
	elif cell!=next:
		cell=next
		_paint()
		queue_redraw()
	elif not Settings.still_camera:
		cast.between(shot,cell,clampf(time*FPS-cell,0.0,1.0))
		if not rim.is_empty():
			_aperture()
			queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	var tap:bool=event is InputEventScreenTouch and event.pressed and not event.canceled
	var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if event.is_action_pressed("pause") or ((tap or click) and Rect2(424,0,56,43).has_point(event.position)):
		film_paused=not film_paused
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			skip = true
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			skip = true
	elif event.is_action_pressed("attack") or event.is_action_pressed("jump"):
		skip = true
		# Este evento é consumido aqui. A próxima dica precisa saber quem pulou.
		if event is InputEventKey or event is InputEventJoypadButton:
			input_device.emit(event is InputEventJoypadButton)
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if sheet == null:
		return
	Moldura.panel(self,Rect2(435,6,37,23),Moldura.NIGHT,Hud.GOLD)
	if film_paused:
		Moldura.sign(self,"seta",Vector2(454,17))
	else:
		for x in [449,455]:draw_rect(Rect2(x,12,3,11),Hud.CREAM)
	if not rim.is_empty():
		draw_polyline(rim,Hud.INK,8.0)
		draw_polyline(rim,Hud.PINK,6.0)
		draw_polyline(rim,Hud.GOLD,3.0)
		draw_polyline(rim,Hud.CREAM,1.0)
		if time<0.22 or time>5.78:
			return
	var line: Array = FALAS[shot][int(cell >= REPLY)]
	const BAND:=240
	draw_rect(Rect2(0,BAND,480,270-BAND),Moldura.NIGHT)
	draw_rect(Rect2(0,BAND,480,1),Hud.INK)
	draw_rect(Rect2(0,BAND,roundi(480.0*(cell+1)/FRAMES),1),Hud.GOLD)
	# Quatro quadros de respiro entre falas sem mudar o relógio de pular.
	if cell%REPLY<REPLY-4:
		var name_text:="Maria Flor" if line[0]=="MARIA FLOR" else "Isis"
		var accent:=Hud.TEAL if line[0]=="MARIA FLOR" else Hud.GOLD
		# Mesmo eixo nas oito falas. O nome não cobre a ação e a caixa
		# permanece fora da base dos planos fechados da dupla.
		var left:=floori((480-76-PixelFont.width(line[1],2))*0.5)
		PixelFont.draw(self,Vector2(left+30-floori(PixelFont.width(name_text)/2.0),250),name_text,accent)
		draw_rect(Rect2(left+64,248,1,15),accent)
		draw_rect(Rect2(left+63,254,3,3),accent)
		PixelFont.draw(self,Vector2(left+76,244),line[1],Hud.CREAM,2)
	if shortcut.is_empty():
		var skip_text:="Toque para pular"
		Moldura.panel(self,Rect2(7,6,PixelFont.width(skip_text)+25,22),Moldura.NIGHT,Hud.GOLD)
		Moldura.sign(self,"seta",Vector2(17,17))
		PixelFont.draw(self,Vector2(27,12),skip_text,Hud.CREAM)
		return
	var w:=maxi(15,PixelFont.width(shortcut)+8)
	var tip:="Pular / Toque"
	Moldura.panel(self,Rect2(7,6,w+PixelFont.width(tip)+15,22),Moldura.NIGHT,Hud.GOLD)
	Moldura.key(self,Vector2(12,10),shortcut,use_pad)
	PixelFont.draw(self,Vector2(17+w,12),tip,Hud.CREAM)

# O cenário extra fica entre o filme de fundo e o elenco, dentro da íris.
func _scenery()->void:
	var studio:=preload("res://scripts/oficina.gd")
	if shot<0:return
	var secs:=float(art_frame)/FPS
	_apoios()
	if shot==2:
		_forge(secs)
		preload("res://scripts/vinculo.gd").pintar(wings,shot,art_frame,cast.shots[shot][art_frame])
		for x in [17,465]:
			studio.piece(wings,11,Vector2(x,87),52,Color("c88799"))
			studio.piece(wings,7,Vector2(x,145),41,Color("dba588"))
		return
	var dawn:=shot==3
	_fairground(secs,dawn)
	preload("res://scripts/vinculo.gd").pintar(wings,shot,art_frame,cast.shots[shot][art_frame])
	for x in [25,455]:
		var tint:=Color("ffeadc") if dawn else Color("d7b1e3")
		var rise:=4 if shot==0 else 0
		if shot==1:continue
		studio.piece(wings,3,Vector2(x,143+rise),106,tint)
		preload("res://scripts/atmosfera.gd").glow(wings,Vector2(x,123+rise),Vector2(33,31),Color("ffad575b"))
		studio.piece(wings,5,Vector2(x,191+rise),76,tint)

func _spark(p:Vector2,col:Color,r:float)->void:
	var q:=p.round()
	AIR.glow(wings,q,Vector2.ONE*r*3.,Color(col,col.a*.50))
	wings.draw_rect(Rect2(q-Vector2(r,0),Vector2(2*r+1,1)),col)
	wings.draw_rect(Rect2(q-Vector2(0,r),Vector2(1,2*r+1)),col)

func _fairground(s:float,dawn:bool)->void:
	# A máquina e os quatro prisioneiros estão incorporados ao filme.
	# A área central e a base ficam livres para a atuação gravada.
	if shot==1:
		var alarm:=smoothstep(1.55,2.98,s)
		for side in [-1.,1.]:
			var point:=Vector2(240.+196.*side,62.)
			AIR.glow(wings,point,Vector2(91,76),Color(1.,.15,.23,alarm*(.27+.08*sin(s*5.))))
			var prev:=Vector2(240.+242.*side,14.)
			for k in 11:
				var knot:=Vector2(240.+side*(242.-k*11.),14.+sin(PI*k*.1)*16.)
				wings.draw_line(prev,knot,Color("271535"),1.5)
				if k%2==1:
					var bulb:=Color("ffe9a0").lerp(Color("ff594e"),alarm)
					_spark(knot+Vector2.DOWN*3.,bulb,2.)
				prev=knot
			for i in 12:
				var q:=fposmod(s*.16+i*.23,1.)
				var loc:=Vector2(240.+side*(113.+fposmod(i*37.,126.)),101.-q*94.)
				_spark(loc,Color(1.,.62,.35,sin(PI*q)*.68),1.)
		return
	# Planos entre céu e elenco, enquadramento com ramos e uma coroa de flores.
	var shade:=Color("da92bddd") if dawn else Color("8b7dc1f0")
	for i in 2:
		var x:=421. if i else -76.
		var tree_at:=Rect2(x,25.+i*21.,134.,158.-i*21.)
		wings.draw_texture_rect_region(CANOPY,tree_at,Rect2(180*i,0,180,224),shade)
		var p:=Vector2(455 if i else 25,125)
		AIR.glow(wings,p,Vector2(33,104),Color("ffaf6138"))
		var bx:=433. if i else -83.
		wings.draw_texture_rect_region(LEAVES,Rect2(bx,156,130,32),Rect2(0,0,256,64),shade)
		var potted:=Vector2(428 if i else 52,188)
		wings.draw_texture_rect_region(LEAVES,Rect2(potted-Vector2(22,17),Vector2(44,27)),Rect2(874,960,104,64),Color("ffd8bd") if dawn else Color("b0abc4"))
	if dawn:
		var o:=Vector2(387,18)
		for i in 4:
			var tip:=Vector2(125+i*52,218)
			var tint:=Color(1.,.87,.55,.145+.034*sin(i+s*1.2))
			wings.draw_polygon(PackedVector2Array([o,o+Vector2(7,0),tip+Vector2(31,0),tip]),PackedColorArray([tint,tint,Color(tint,0.),Color(tint,0.)]))
		AIR.glow(wings,Vector2(330,99),Vector2(150,102),Color("ffde8326"))
	else:
		wings.draw_texture_rect_region(LEAVES,Rect2(359,12,45,45),Rect2(852,400,96,96))
		AIR.glow(wings,Vector2(381,34),Vector2(66,64),Color("ffe3ab73"))
		# Filamento viajando do alto para a pata, antes do despertar.
		var u:=smoothstep(.42,3.57,s)
		var target:=Vector2(314,193)
		for key in cast.shots[shot][art_frame]:
			if str(key[0]).begins_with("flor"):target=Vector2(key[2]-28.,key[3]-18.)
		for i in 11:
			var v:=clampf(u-.013*i,0.,1.)
			var loc:=Vector2(381,34).lerp(target,v)+sin(PI*v)*Vector2(38.*sin(7.*v),-18.)
			_spark(loc,Color(1.,.84,.48,sin(PI*v)*(1.-i*.085)),2. if i<2 else 1.)
		AIR.glow(wings,target,Vector2(48,30),Color(1.,.53,.28,.63*sin(u*PI*.95)))
	for i in (12 if Settings.mobile_lite else 27):
		var f:=fposmod(s*(.067+.005*(i%7))+i*.583,1.)
		var pos:=Vector2(fposmod(i*87.+sin(i+s)*7.+(s*6. if dawn else 0.),480.),183.-f*172.)
		var glow:=sin(PI*f)*(.57+.26*sin(i+s*2.))
		if dawn:
			wings.draw_rect(Rect2(pos.round(),Vector2(2.+sin(i+s*4.),1.5)),Color(1.,.89,.63,glow))
		else:_spark(pos,Color(.97,.86,.57,glow),1.+float(i%4==1))

func _forge(s:float)->void:
	# Caldeira de latão. O anel abre com o crescimento da Flor.
	var energy:=smoothstep(1.4,4.25,s)
	var shade:=Color("f09341").lerp(Color("86fff6"),energy)
	for side in [-1.,1.]:
		var x:float=240.+208.*side
		var base:=Vector2(x,163.)
		AIR.glow(wings,base,Vector2(44.,99.),Color(shade,.24))
		var px:float=x-side*25.
		wings.draw_rect(Rect2(px-6.,77.,12.,65.),Color("260d28"))
		wings.draw_rect(Rect2(px-4.,77.,8.,65.),Color("69333c"))
		for sidewall in [-5.,4.]:wings.draw_rect(Rect2(px+sidewall,77.,1.,62.),Color("cc7643"))
		for j in 10:
			var active:=float(j)<energy*8.+1.3+.6*sin(4.*s)
			wings.draw_rect(Rect2(px-3.,134.-j*6.,6.,4.),shade if active else Color("341938"))
		for y in [73,140]:
			wings.draw_rect(Rect2(px-7.,y,14.,4.),Color("a35739"))
			wings.draw_rect(Rect2(px-7.,y,14.,1.),Color("ffce83"))
		wings.draw_circle(Vector2(px,75),8.,Color("250e2e"))
		wings.draw_circle(Vector2(px,75),7.,Color("c87945"))
		wings.draw_circle(Vector2(px,75),5.,Color("ffe5ae"))
		wings.draw_line(Vector2(px,75),Vector2(px,75)+Vector2.from_angle(3.65+energy*2.05)*5.,Color("8f2845"),1.5)
		for i in 5:
			var u:=fposmod(s*.4+i*.29,1.)
			var p:=Vector2(px+sin(i+s*2.)*7.,73.-u*50.)
			wings.draw_texture_rect_region(LEAVES,Rect2(p-Vector2.ONE*19.,Vector2.ONE*38.),Rect2(836,520,154,118),Color(shade,.47*sin(u*PI)))
	for i in 28:
		var arc:=i*TAU/28.+s*.33
		var wave:=fposmod(s*.51+i*.37,1.)
		var point:=Vector2(240.,143.)+Vector2.from_angle(arc)*Vector2(1.,.55)*(49.+wave*120.)
		_spark(point,Color(shade,(.11+.78*energy)*sin(PI*wave)),1.+float(i%6==0))
	AIR.glow(wings,Vector2(240.,164.),Vector2(125.,70.),Color(shade,.45*energy))


func _apoios()->void:
	# Sombras curtas no piso. Não duplicar a sombra de Flor que foge no amanhecer.
	var grupo:Array=cast.shots[shot][art_frame]
	if shot==1:
		_maquina()
		return
	if grupo.is_empty():return
	var base:=0.
	for p in grupo:
		if p[0]!="coracao":base=maxf(base,p[3])
	for p in grupo:
		if p[0]=="coracao" or (shot==2 and p[0]=="isis" and art_frame>=104):continue
		var folga:=maxf(0.,base-float(p[3]))
		var ponto:=Vector2(p[2],base+4.).round()
		var raio:=clampf(absf(float(p[4]))*(14. if p[0]=="isis" else 12.),16.,62.)
		var k:=1.-.62*smoothstep(1.,44.,folga)
		for j in 3:
			var r:=roundf(raio*k*(1.-.19*j))
			var dy:=6.-j*2
			wings.draw_rect(Rect2(ponto-Vector2(r,dy),Vector2(r*2.,dy*2.)),Color(.1,.04,.18,.12*k))

# O olhar acende primeiro. O brilho passa da esquerda para a direita na abertura.
func _maquina()->void:
	var n:=art_frame
	var t:float=preload("res://scripts/gestos73.gd").PISTAS["1_Despertar"][n]
	if n>=106 and n<120:
		var op:=sin(PI*float(n-106)/14.)
		var center:=Vector2(234,224-clampf(n-110.,0.,8.))
		AIR.glow(wings,center,Vector2(66,51),Color(1.,.54,.13,.5*op))
		preload("res://scripts/vinculo.gd").estrela(wings,center,op,roundi(3.+6.*op))
	if n<128 or n>154:return
	for i in 2:
		var a:=clampf((t-124.-i*6.)/18.,0.,1.)
		var k:=sin(PI*a)
		if k<.03:continue
		var eye:=Vector2((202. if i==0 else 270.)-(n-128)*.3,109)
		AIR.glow(wings,eye,Vector2(27,23),Color(1.,.33,.12,.49*k))
		preload("res://scripts/vinculo.gd").estrela(wings,eye,k,roundi(2.+4.*k))
