extends Node2D
## Arte a 480×270. O progresso pertence ao slot selecionado.
var g
const Ar := preload("res://scripts/atmosfera.gd")
const PUFF = preload("res://assets/parque_v003/acucar.png")
const DARK = preload("res://assets/parque_v003/sombra.png")
const PONIES = preload("res://assets/parque_v003/cavalos.png")
const WALLS = [preload("res://assets/parque_v003/parede0.png"),preload("res://assets/parque_v003/parede1.png")]
const OLD = [preload("res://assets/stage/parede0_v002.png"),preload("res://assets/stage/parede1_v002.png")]
var tubo:Sprite2D
var walls: Array[Sprite2D] = []
var water: Array[Sprite2D] = []
var restored := false
var previous_state := -1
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
	for obj in g.world.get_children():
		if obj is Sprite2D and obj.texture and obj.texture.resource_path.ends_with("/poco.png"):
			tubo=obj
		if obj is Sprite2D and obj.texture in OLD:
			walls.append(obj)
	for i in 2:
		var reflection := Sprite2D.new()
		reflection.centered = false
		reflection.z_index = -4
		reflection.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		reflection.material = ShaderMaterial.new()
		reflection.material.shader = preload("res://scripts/flash.gdshader")
		reflection.material.set_shader_parameter("on_water",true)
		reflection.visible = false
		g.world.add_child(reflection)
		water.append(reflection)

func _restore() -> void:
	var state := int(bulbs)+2*int(sugar)
	if previous_state == state:
		return
	previous_state = state
	for wall in walls:
		var i := 0 if wall.texture in [WALLS[0],OLD[0]] else 1
		wall.texture = WALLS[i] if bulbs else OLD[i]
		wall.get_node("Cornija").texture=wall.texture
	g.torre.ride.texture = PUFF if sugar else DARK
	for cloud in g.torre.bank:
		cloud.texture = PUFF if sugar else DARK

func _bounce_light(actor: Actor, reflection: Sprite2D, wet: bool) -> void:
	var body := actor.body
	reflection.visible = wet and body.is_visible_in_tree() and actor.ground < 5 and actor.height < 46
	var pos := (actor.world_x-float(g.cam_x)*0.25)*Sheets.PX
	var lamp := roundi(pos/20.0)
	var tint: Color = BULBS[posmod(lamp,4)]
	var bright := 1.0-absf(pos-lamp*20.0)/10.0
	tint.a = (0.06+0.15*bright)*(0.8+0.2*sin(float(g.clock)*2.1+lamp*0.8)) if carnival or (bulbs and active) else 0.0
	if restored and g.espelho.here():
		tint = Color(0.35,0.85,1.0,0.10+0.045*sin(float(g.clock)*2.0))
	actor.mat.set_shader_parameter("light_tint",tint)
	if not reflection.visible:
		return
	# Partilha a folha vestida e o quadro atual. Reflexão em torno do piso, com perspectiva encurtada.
	reflection.texture = body.texture
	reflection.hframes = body.hframes
	reflection.vframes = body.vframes
	reflection.frame = body.frame
	reflection.flip_h = body.flip_h
	var anchor := actor.depth_y()
	var top := actor.position+body.position
	reflection.position = Sheets.snap(Vector2(top.x,anchor+(anchor-top.y)*0.36))
	reflection.scale = body.scale*Vector2(1.0,-0.36)
	var mat: ShaderMaterial = reflection.material
	mat.set_shader_parameter("water_line",g.world.to_global(Vector2(actor.world_x,anchor)).y)
	for key in ["parts","neon","edge","glow","pulse","light_tint"]:
		var value = actor.mat.get_shader_parameter(key)
		if value != null:
			mat.set_shader_parameter(key,value)

# A simulação atualiza estas camadas só a 60 Hz. Reutilize o desenho
# entre dois passos de física quando o painel apresentar mais quadros.
var _last_step:=-1
func _process(_delta: float) -> void:
	var step:=Engine.get_physics_frames()
	if step==_last_step and OS.has_feature("mobile"):
		return
	_last_step=step
	visible = g != null and g.mode != 0 and g.mode != 5
	if not visible:
		for r in water:
			r.visible = false
		return
	carnival = g.restaurado(4)
	bulbs = g.restaurado(0)
	sugar = g.restaurado(3)
	active = g.cam_x >= 930.0 and g.cam_x < 2400.0
	restored = g.restaurado(2)
	_restore()
	var wet: bool = active or g.espelho.here()
	_bounce_light(g.player,water[0],wet)
	_bounce_light(g.flor,water[1],wet)
	var pulse := sin(float(g.clock)*2.0)
	for i in g.horses.size():
		var horse: Sprite2D = g.horses[i]
		if horse.texture == g.passer_tex[0] or horse.texture == PONIES:
			horse.texture = PONIES if bulbs else g.passer_tex[0]
		horse.self_modulate = Color.WHITE
		if active and bulbs:
			horse.self_modulate = Color(1.04,1.03,1.0).lerp(BULBS[i%4]*1.4,0.18+0.07*pulse)
			horse.self_modulate.a = 1.0
	g.clouds.color = Color("ffd9ee") if sugar else Color(1.0,0.72,0.88,0.85)
	queue_redraw()

func px(x: float,y: float,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, h),c)

func spark(x: float,y: float,c: Color,opacity:=1.0) -> void:
	c.a*=opacity
	px(x-2,y,5,1,c)
	px(x,y-2,1,5,c)
	px(x,y,1,1,Color(Color("fff7cf"),opacity))

func _draw() -> void:
	if g == null:
		return
	var t: float = g.clock
	var x0: float = g.cam_x * Sheets.PX
	var hall: bool = g.espelho.here() and not g.bosque.active
	var tower: bool = g.cam_x >= 17000.0 and g.cam_x < 17600.0
	var party: bool = carnival and g.manha.on
	if tubo and tubo.visible and g.restaurado(1) and g.cam_x>10620 and g.cam_x<11550:
		_valvulas((tubo.position+g.world.position)*Sheets.PX,t)
	if carnival and not g.bosque.active and (g.cam_x<430 or party):
		var gate_x:float=(g.world.position.x+(18700.0 if party else 0.0))*Sheets.PX
		_portao(gate_x,g.world.position.y*Sheets.PX,t)
	if not g.bosque.active and g.night.visible and not hall and not tower and absf(g.cam_y)<30:
		var origin: float = g.view_left*Sheets.PX
		Ar.wind(self,origin,t,1.5,-1,g.cam_x)
	# Um fio de lâmpadas acompanha a paralaxe, acima da área de ação.
	if (active and bulbs) or (party and g.cam_x < 18320):
		var previous := Vector2.ZERO
		for j in range(-4,29):
			var x := float(j*20)-fposmod(x0*0.75,20.0)
			var y := (25.0 if party and not active else 44.0)+9.0*absf(sin((x+x0*0.75)*PI/160.0))
			if j > -4:
				draw_line(previous,Vector2(roundf(x),roundf(y)),Color("362040"))
			previous = Vector2(roundf(x),roundf(y))
			var num := j + floori(x0*0.75/20.0)
			var c: Color = BULBS[posmod(num,4)]
			var lit := sin(t*2.1+num*0.8)>-0.68
			if lit and not Settings.mobile_lite:
				Ar.glow(self,Vector2(x,y+4),Vector2(11,14),Color(c,.32))
			px(x-1,y,3,3,Color("44223e"))
			px(x-2,y+3,5,4,c if lit else c.darkened(0.58))
			if party and posmod(num,4)==0:
				var sway := roundi(sin(t*1.9+num)*2.0)
				px(x,y+7,1,8,Color("44223e"))
				px(x-5+sway,y+14,11,14,Color("44223e"))
				px(x-7+sway,y+16,15,10,Color("44223e"))
				px(x-4+sway,y+15,9,12,c.darkened(0.23))
				px(x-6+sway,y+17,13,8,c)
				px(x-2+sway,y+16,5,10,Color("fff1bb"))
				px(x-1+sway,y+28,3,5,c)
				if lit:
					spark(x+sway,y+21,Color.WHITE)
			if lit:
				px(x-1,y+4,2,2,Color("fffbd1"))
				for k in 3:
					px(x-4-k*2,y+1-k,9+k*4,8+k*2,Color(c,0.06))
				if active:
					if not Settings.mobile_lite:
						Ar.glow(self,Vector2(x,189+(num%3)*12),Vector2(7,17),Color(c,.14))
					# Reflexos interrompidos pela textura metálica do piso molhado.
					for k in 4:
						px(x-3+sin(t*2.0+k)*2,185+(num%3)*12+k*3,7-k,1,Color(c,0.26-0.04*k))
	if hall or (g.cam_x >= 14850 and g.cam_x < 17020):
		for j in 9:
			var x := fposmod(j*135.0+t*6.0-x0*0.38,620.0)-92.0
			var y := 123.0+float(j%4)*8.0+sin(t+j)*2.0
			if not Settings.mobile_lite:
				Ar.glow(self,Vector2(x+33,y),Vector2(77,16),Color("a6caff21"))
			px(x,y,68,5,Color("b7cdf012"))
			px(x+13,y-3,39,3,Color("b7cdf00e"))
	if hall and restored:
		# As lâmpadas acompanham a parede, inclusive durante o balanço da câmera.
		for pair in CenaEspelho.GLASS:
			var x: float = (pair[0]+g.world.position.x)*Sheets.PX
			var w: float = pair[1]*Sheets.PX
			var y: float = g.world.position.y*Sheets.PX
			if x > g.view_right*Sheets.PX+5 or x+w < g.view_left*Sheets.PX-5:
				continue
			if not Settings.mobile_lite:
				Ar.glow(self,Vector2(x+w*.5,y+24),Vector2(w*.72,12),Color("fff1b642"))
			# Cantoneiras de latão em degraus e cristal lapidado.
			for side in [-1,1]:
				var lip:float=x+2 if side==1 else x+w-3
				for k in 6:
					var span:=16-k*2
					var corner:=lip if side==1 else lip-span+1
					px(corner,y+40+k*2,span,2,Color("734464"))
					px(corner,y+40+k*2,span-1,1,Color("ffcf72"))
				px(lip+side*3-1,y+42,3,4,Color("a0f4fa"))
			# Faixas de luz cruzam o vidro, sem cobrir o reflexo dos disfarces.
			var phase := fposmod(t*22+x*0.12,w+65)-40
			for k in 30:
				var u := phase+30-k
				if u > 0 and u < w-8:
					px(x+u,y+40+k*4,8,4,Color("a4faff34"))
			for side in [x-2,x+w+2]:
				for k in 6:
					var c: Color = BULBS[posmod(k+floori(t*2.0),4)]
					px(side-2,44+y+k*22,5,5,Color("60305c"))
					px(side-1,45+y+k*22,3,3,c)
					px(side,45+y+k*22,1,1,Color.WHITE)
			spark(x+w*0.5,y+26,Color("fff2b5"))
			spark(x+w*(0.5+0.39*sin(t)),y+59+12*sin(1.8*t),Color("a2ecfb"))
	if active or hall or party or tower:
		for j in (26 if party else 10):
			var x := fposmod(j*103.0-x0*(0.22+j%3*0.14)+sin(t+j)*6.0,600.0)-60
			var y := 52.0+fposmod(j*79.0-t*(7.0+j%4),106.0)
			if sin(t*2.8+j)>0.86:
				spark(x,y,BULBS[j%4])
			else:
				px(x,y,2 if sugar or party else 1,2,Color(BULBS[j%4],0.78))

# O portão da volta usa a mesma fachada, com as duas folhas abertas.
func _portao(x:float,y:float,t:float)->void:
	for side in [-1,1]:
		var post:float=x+194.+side*99.
		for i in 4:
			var rod:float=post-side*22.*i
			px(rod-2,y+95,5,72,Color("381d45"))
			px(rod-1,y+96,3,71,Color("c57852"))
			px(rod,y+97,1,69,Color("ffe696"))
			px(rod-2,y+90,5,8,Color("ec9256"))
			px(rod-1,y+88,3,7,Color("ffdb79"))
			if i==1 or i==3:spark(rod,y+91,Color("fff4bf"),.8+.18*sin(t+i))
		for h in [95,148]:
			var a:float=post if side==-1 else post-68
			px(a,y+h,70,5,Color("773650"))
			px(a,y+h,70,2,Color("ffce73"))
		for j in 3:
			var cx:float=post-side*(11.+22*j)
			for k in 11:
				var dy:float=absf(5.-k)*2.
				px(cx-5+k,y+111+dy,1,22-2*int(dy),Color("a33968") if k%2 else Color("e65a73"))
			spark(cx,y+121,BULBS[j],.93)

func _valvulas(origem:Vector2,t:float)->void:
	for center in [183.,641.]:
		var x:float=origem.x+center
		for i in 7:
			var y:=origem.y+185.+i*107.
			if y < -50 or y>320:continue
			px(x-5,y-36,10,72,Color("0e535f"))
			px(x-4,y-36,7,72,Color("288e94"))
			px(x-3,y-36,1,72,Color("94e6c7"))
			var gleam:=roundf(fposmod(t*29.+i*11.,61.))
			px(x-2,y+29-gleam,3,3,Color("99f9ea"))
			px(x-1,y+33-gleam,2,1,Color("e6fef2"))
			for step_y in [-37,32]:
				var a:float=y+step_y
				px(x-9,a-1,18,8,Color("482235"))
				px(x-8,a,16,5,Color("bf7041"))
				px(x-8,a,16,2,Color("ffe79e"))
				for j in [-6,5]:px(x+j,a+2,2,2,Color("69364b"))
