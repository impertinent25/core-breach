extends Node2D
## Arte a 480×270. O progresso pertence ao slot selecionado.
var g
const Ar := preload("res://scripts/atmosfera.gd")
const PUFF = preload("res://assets/parque_v003/acucar.png")
const DARK = preload("res://assets/parque_v003/sombra.png")
const PONIES = preload("res://assets/parque_v003/cavalos.png")
const WALLS = [preload("res://assets/parque_v003/parede0.png"),preload("res://assets/parque_v003/parede1.png")]
const OLD = [preload("res://assets/stage/parede0_v002.png"),preload("res://assets/stage/parede1_v002.png")]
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
	for puff in g.torre.puffs:
		puff["node"].texture = PUFF if sugar else DARK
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
	reflection.position = Sheets.snap(Vector2(top.x,anchor+(anchor-top.y)*0.53))
	reflection.scale = body.scale*Vector2(1.0,-0.53)
	var mat: ShaderMaterial = reflection.material
	mat.set_shader_parameter("water_t",g.clock)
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
	var count := int(Save.data.get("places", 1))
	carnival = int(Save.data.get("clears", 0)) > 0
	bulbs = carnival or count >= 3
	sugar = carnival or count >= 10
	active = g.cam_x >= 930.0 and g.cam_x < 2400.0
	restored = carnival or count >= 6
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
	var party: bool = carnival
	if not g.bosque.active and g.night.visible and not hall and not tower and absf(g.cam_y)<30:
		var origin: float = g.view_left*Sheets.PX
		var moon_x: float = origin+fposmod(470.0-g.night.region_rect.position.x+72,960)-72
		var moon_y: float = g.night.position.y*Sheets.PX+28.0
		if moon_x>=origin-50 and moon_x<origin+590:
			Ar.shafts(self,Vector2(moon_x-24,moon_y+8),t,1.5,Color("e7c7ff"))
		Ar.wind(self,origin,t,1.5,-1,g.cam_x)
	# Um fio de lâmpadas acompanha a paralaxe, acima da área de ação.
	if (active and bulbs) or party:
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
					# Reflexos interrompidos pela textura metálica do piso molhado.
					for k in 4:
						px(x-3+sin(t*2.0+k)*2,185+(num%3)*12+k*3,7-k,1,Color(c,0.26-0.04*k))
	if hall or (g.cam_x >= 14850 and g.cam_x < 17020):
		for j in 9:
			var x := fposmod(j*135.0+t*6.0-x0*0.38,620.0)-92.0
			var y := 123.0+float(j%4)*8.0+sin(t+j)*2.0
			px(x,y,68,5,Color("b7cdf012"))
			px(x+13,y-3,39,3,Color("b7cdf00e"))
	if tower:
		for j in 4:
			var x := fposmod(j*164.0-x0*0.25+t*5.0,656.0)-136.0
			var y := 41.0+sin(t+j)*5.0+(j%3)*8.0
			var frame := posmod(floori(t*2.0)+j,3)
			draw_texture_rect_region(PUFF if sugar else DARK,Rect2(roundf(x),roundf(y),124,60),Rect2(frame*124,0,124,60),Color(1.0,1.0,1.0,0.76 if sugar else 0.64))
			if not sugar:
				continue
			spark(x+41,y+22,BULBS[j%4])
			if sin(t*2.1+j)>0.2:
				spark(x+76,y+20,Color("fff1bb"))
	if hall and restored:
		# As lâmpadas acompanham a parede, inclusive durante o balanço da câmera.
		for pair in CenaEspelho.GLASS:
			var x: float = (pair[0]+g.world.position.x)*Sheets.PX
			var w: float = pair[1]*Sheets.PX
			var y: float = g.world.position.y*Sheets.PX
			if x > g.view_right*Sheets.PX+5 or x+w < g.view_left*Sheets.PX-5:
				continue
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
