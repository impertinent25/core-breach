extends RefCounted
## Manto de luz, brisa e cauda de Lume. Todas as coordenadas são do mundo.
## O relógio é o da fase, sem avançar quando o jogador abre a pausa.

const CYAN := Color("86fff2")
const LILAC := Color("cfadff")
const LEAVES := [Color("a9f0cf"), Color("82caca"), Color("ea97bc"), Color("ffdb98")]
const TRAIL_LIFE := 0.42
const STEP := 0.03

# Uma única textura radial para penumbra, brilho das lâmpadas e poeira.
static var _halo: GradientTexture2D
static func halo() -> GradientTexture2D:
	if _halo == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.,.20,.48,.76,1.])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.80), Color(1,1,1,.36), Color(1,1,1,.09), Color(1,1,1,0)])
		_halo = GradientTexture2D.new()
		_halo.width = 96
		_halo.height = 96
		_halo.gradient = ramp
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(.5,.5)
		_halo.fill_to = Vector2(1,.5)
	return _halo

static func glow(c: CanvasItem, center: Vector2, radius: Vector2, hue: Color) -> void:
	c.draw_texture_rect(halo(), Rect2(center-radius, radius*2), false, hue)

class Rastro:
	var path: Array[Vector3] = []

	func clear() -> void:
		path.clear()

	# Use o espaço da fase para não gerar rastro apenas ao mover a câmera.
	func sample(point: Vector2, t: float) -> void:
		if not point.is_finite():
			clear()
			return
		if not path.is_empty():
			var last := path.back() as Vector3
			var elapsed := t - last.z
			var distance := point.distance_to(Vector2(last.x, last.y))
			if elapsed < -0.001 or elapsed > 0.14 or distance > 23:
				clear()
			elif elapsed < STEP:
				return
		while not path.is_empty() and t - path[0].z > TRAIL_LIFE:
			path.pop_front()
		path.append(Vector3(point.x, point.y, t))

	func draw(c: CanvasItem, t: float, hue: Color, w: float) -> void:
		if path.size() < 2:
			return
		var last := path.back() as Vector3
		var head := Vector2(last.x, last.y)
		var prev := Vector2.ZERO
		var prev_lace := Vector2.ZERO
		for i in path.size():
			var p := path[i]
			var age := clampf((t - p.z) / TRAIL_LIFE, 0, 1)
			var force := smoothstep(2.0, 14.0, Vector2(p.x, p.y).distance_to(head))
			var alpha := force * (1.0 - age)
			var pos := Vector2(p.x, p.y - w*0.26)
			pos += Vector2(sin(t*7.0+p.z*8.0)*3.0, -age*12.0+sin(age*8.0-t*5.0)*4.0) * age
			pos = Sheets.snap(pos)
			var lace := Sheets.snap(pos + Vector2(0, cos(t*6.0-age*9.0)*5.0))
			if i > 0 and alpha > 0.015:
				# Exposição curta ao longo da velocidade local, só nas fitas.
				if not Settings.mobile_lite and prev.distance_squared_to(pos)>8.0:
					for step in [0.35,0.7]:
						var offset: Vector2 = (prev-pos)*step
						c.draw_line(prev+offset,pos+offset,Color(hue,alpha*.12),6.0)
				c.draw_line(prev, pos, Color(hue, alpha*0.35), 3.0 + 6.0*(1.0-age))
				c.draw_line(prev, pos, Color(hue.lerp(Color.WHITE,0.48), alpha*0.9), 1.6)
				c.draw_line(prev_lace, lace, Color(LILAC, alpha*0.78), 1.2)
				if i%3 == 1:
					var spark := Sheets.snap(pos+Vector2(2, 8*sin(p.z*25.0)))
					c.draw_rect(Rect2(spark, Vector2(2,2)), Color(hue, alpha))
					c.draw_rect(Rect2(spark+Vector2(-1,0), Vector2(4,1)), Color.WHITE * Color(1,1,1,alpha))
			prev = pos
			prev_lace = lace

# O disco pré-renderizado é o mesmo da clareira do Bosque. Os gradientes
# pertencem ao céu, antes da passagem de nuvens, cabos, pilares e carrinhos.
const SKY_ART:=preload("res://assets/bosque_v037/orla.png")
const DISK:=Rect2(852,400,96,96)

static func moon(c:CanvasItem,center:Vector2)->void:
	# Bruma inclinada em três escalas, sem uma borda comum sob o disco.
	c.draw_set_transform(center,.34)
	glow(c,Vector2(0,35),Vector2(44,70),Color("a89feb",.115))
	glow(c,Vector2(-8,32),Vector2(13,48),Color("d4c8ff",.104))
	glow(c,Vector2(11,22),Vector2(8,40),Color("e9d8fe",.076))
	c.draw_set_transform(Vector2.ZERO)
	glow(c,center,Vector2(60,57),Color("d9b8ee",.28))
	glow(c,center,Vector2.ONE*32,Color("ffc79c",.34))
	c.draw_texture_rect_region(SKY_ART,Rect2(center-Vector2.ONE*16,Vector2.ONE*32),DISK,Color("fff5f5"))

static func wind(c: CanvasItem, x0: float, t: float, s: float, room: int, scroll: float) -> void:
	var indoor := room==2
	var breeze := 34*t + 11*sin(t*1.9)
	for i in (8 if indoor else 17):
		var depth := 0.6 if i%2==0 else 1.0
		var travel := (t*3 if indoor else breeze) * depth
		if room==3: travel=-2.8*travel
		var x := fposmod(79*i+travel-scroll*depth*0.33,414)-22
		var y := 12+fposmod(i*47+sin(t*0.5+i)*12,99)+sin(t*3+i)*4
		var pos := Sheets.snap(Vector2(x0+x*s,y*s))
		var hue: Color = LEAVES[i%4]
		if indoor or i%3==0:
			c.draw_rect(Rect2(pos, Vector2.ONE*1.4*s),Color(hue,0.45+0.33*sin(t*3.5+i)))
		else:
			var dir := Vector2(2.3,1.5*sin(t*4+i))*s
			c.draw_line(pos-dir,pos+dir,Color(hue,0.35+depth*0.4),s*(1.0+absf(sin(t*5+i))))
			c.draw_rect(Rect2(pos,Vector2.ONE*s),Color("fff8bdac"))
	if indoor:return
	for i in 2:
		var phase := fposmod(t*0.32+i*0.47,1)
		var head := phase*521-55
		if room==3:head=350-head
		var base := Vector2(x0+s*head,(36+i*44+sin(t*2)*5)*s)
		var prev:=base
		for j in range(1,10):
			var along := float(j)/9
			var pt := base+Vector2((1 if room==3 else -1)*58*along,6*sin(along*4.6+t*1.4))*s
			c.draw_line(prev,pt,Color("d4f4ff",0.34*sin(along*PI)),s)
			prev=pt
