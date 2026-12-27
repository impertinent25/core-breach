extends RefCounted
## Manto de luz, brisa e cauda de Lume. Todas as coordenadas são do mundo.
## O relógio é o da fase, sem avançar quando o jogador abre a pausa.

const CYAN := Color("86fff2")
const LILAC := Color("cfadff")
const LEAVES := [Color("a9f0cf"), Color("82caca"), Color("ea97bc"), Color("ffdb98")]
const TRAIL_LIFE := 0.42
const STEP := 0.03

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
				c.draw_line(prev, pos, Color(hue, alpha*0.35), 3.0 + 6.0*(1.0-age))
				c.draw_line(prev, pos, Color(hue.lerp(Color.WHITE,0.48), alpha*0.9), 1.6)
				c.draw_line(prev_lace, lace, Color(LILAC, alpha*0.78), 1.2)
				if i%3 == 1:
					var spark := Sheets.snap(pos+Vector2(2, 8*sin(p.z*25.0)))
					c.draw_rect(Rect2(spark, Vector2(2,2)), Color(hue, alpha))
					c.draw_rect(Rect2(spark+Vector2(-1,0), Vector2(4,1)), Color.WHITE * Color(1,1,1,alpha))
			prev = pos
			prev_lace = lace

static func moon(c: CanvasItem, xy: Vector2, r: float, t: float) -> void:
	var center := Sheets.snap(xy)
	for i in range(6,0,-1):
		c.draw_circle(center, r*(1.0+i*0.38+0.05*sin(t)), Color(0.77,0.76,1.0,0.05))
	c.draw_circle(center,r,Color("ffe4bd"))
	var unit := r/11.0
	for k in range(-10,11):
		var x := int(sqrt(121-k*k))
		c.draw_rect(Rect2(center+Vector2(-x,k)*unit,Vector2(maxi(1,x*2-2),1)*unit),Color("fff5de"))
	for spot in [Vector3(-6,-3,3),Vector3(-4,-5,2),Vector3(-2,6,2),Vector3(4,3,3),Vector3(3,5,2),Vector3(6,-3,1)]:
		c.draw_rect(Rect2(center+Vector2(spot.x,spot.y)*unit,Vector2(spot.z,spot.z*0.68)*unit),Color("e5bad577"))

# Filetes de luz entre a copa e a neblina. O gradiente acaba antes dos pés.
static func shafts(c: CanvasItem, origin: Vector2, t: float, s: float, hue: Color) -> void:
	var warm := Color(hue, 0.12+0.025*sin(t*1.4))
	var end := Color(hue, 0)
	for i in 5:
		var offset := (i*9.0 + sin(i*17.0)*3.0 + sin(t+i)*1.6)*s
		var base := origin + Vector2(offset,0)
		var span := (3.5 + 2.5*cos(i*15.0))*s
		var drift := Vector2(-65+i*7+sin(t*0.7)*3, 146)*s
		var a := PackedVector2Array([base,base+Vector2(span,0),base+drift+Vector2(3*span,0),base+drift])
		c.draw_polygon(a, PackedColorArray([warm,warm,end,end]))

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
