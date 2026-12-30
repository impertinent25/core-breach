extends Node2D
## A trilha acompanha a arma. Só o contato validado pela luta cria o arremate no mundo.
const TINT := {
	"martelo":Color("ffb443"), "patas":Color("ff70ad"), "sombrinha":Color("b193ff"),
	"foice":Color("9affca"), "corda":Color("61eaca"), "varinha":Color("ffa538"),
	"guitarra":Color("ff6bb0"), "lapis":Color("ffd153"), "agua":Color("58deff")
}
const INK := Color("281638")
const CORE := Color("fff8d5")
const RAINBOW := [Color("ff6578"),Color("ffce52"),Color("68edba"),Color("67bcff"),Color("dd85ff")]
const LIFE := 0.44
var clock
var birth := 0.0
var weapon := ""

static func burst(g, pos: Vector2, face: int, id: String) -> void:
	var fx = load("res://scripts/finais62.gd").new()
	fx.name = "Arremate62"
	fx.clock = g
	fx.birth = g.clock
	fx.weapon = id
	fx.position = Sheets.snap(pos)
	fx.scale = Vector2(face,1)*Sheets.ART
	fx.z_index = 455
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.world.add_child(fx)

func _process(_dt: float) -> void:
	if not is_instance_valid(clock) or clock.mode != 2 or clock.clock-birth >= LIFE or clock.clock<birth:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var u := clampf((clock.clock-birth)/LIFE,0,1)
	emblem(self,weapon,Vector2.ZERO,u,1.0)
	# O clarão nasce no contato e abre no primeiro quinto da animação.
	if u < 0.23:
		star(self,Vector2.ZERO,roundi(14*(1-u/0.23)),TINT[weapon])

static func star(c: CanvasItem, p: Vector2, r: int, tint: Color) -> void:
	if r<1:return
	p = p.round()
	for axis in [Vector2.UP, Vector2.RIGHT]:
		c.draw_line(p-axis*r,p+axis*r,tint,2)
		c.draw_line(p-axis*(r-1),p+axis*(r-1),CORE,1)

static func stroke(c: CanvasItem, points: PackedVector2Array, ink: Color, w: float) -> void:
	if w < 0.4:return
	for i in points.size():points[i]=points[i].round()
	if w>=2:c.draw_polyline(points,INK,w+1.8)
	c.draw_polyline(points,ink,w)
	if w>=3:c.draw_polyline(points,CORE,1)

static func emblem(c: CanvasItem, id: String, center: Vector2, u: float, amount: float) -> void:
	if not TINT.has(id) or u>=1:return
	var color: Color=TINT[id]
	var open := 1.0-pow(1.0-u,3)
	var r := (7+open*33)*amount
	var w := (1.0-smoothstep(.46,1.,u))*4.*amount
	var rise := Vector2.UP*sin(PI*u)*9*amount
	var o := center+rise
	var pts := PackedVector2Array()
	match id:
		"patas":
			for n in range(-1,2):
				pts.clear()
				for i in 11:
					var t:=i*.1
					pts.append(o+Vector2(n*.32+lerpf(-.55,.65,t),lerpf(.77,-.8,t)+.19*n-.36*sin(PI*t))*r)
				stroke(c,pts,color,w)
				star(c,pts[10],roundi(w),color)
		"sombrinha":
			for n in 3:
				pts.clear()
				for i in 16:
					var t:=i/15.
					var angle:=TAU*n/3.+u*3.+t*2.25
					pts.append(o+Vector2(cos(angle),sin(angle)*.67-.43*t)*r*(.2+.85*t))
				stroke(c,pts,color,w)
				var rain:=pts[-1]+Vector2.DOWN*12*u
				stroke(c,[rain,rain+Vector2(-2,6)],Color("72e6ff"),w*.65)
		"foice":
			for k in 2:
				pts.clear()
				for i in 19:
					var a:=PI*k+u*2.2+i*.142
					pts.append(o+Vector2.from_angle(a)*r*(.88 if k==0 else .62))
				stroke(c,pts,color,w+1.)
				star(c,pts[-1],roundi(w*1.3),color)
		"corda":
			for k in 2:
				pts.clear()
				for i in 18:
					var a := i*PI/17.+PI*k
					pts.append(o+Vector2(sin(a),sin(a*2)*.5).rotated(u*1.45-.8)*r)
				stroke(c,pts,color if k else Color("ffdb89"),w)
				star(c,pts[8],roundi(w),color)
		"varinha":
			var rr:=r*(1.-smoothstep(.56,.95,u))*.46
			if rr>=2:
				for n in range(-1,2):
					var p := (o+Vector2(n*rr*.6,0)).round()
					c.draw_circle(p,rr*.79,INK)
					c.draw_circle(p,rr*.79-1,color if n!=0 else Color("ffcd49"))
				for n in [-1,1]:
					var eye:=o+Vector2(n*.36,-.08)*rr
					c.draw_colored_polygon([eye+Vector2(-.18,.1)*rr,eye+Vector2(.18,.1)*rr,eye-Vector2(0,.23)*rr],INK)
				stroke(c,[o+Vector2.UP*rr*.8,o+Vector2(.2,-1.15)*rr],Color("62efb7"),3)
		"guitarra":
			for n in range(-1,2):
				var note := o+Vector2(n*.86,-.4+.24*sin(n+u*8))*r
				var tip:=note+Vector2(2,-11)*amount
				stroke(c,[note,tip,tip+Vector2(6,3)*amount],color,w*.78)
				c.draw_circle(note,w*1.1,INK)
				c.draw_circle(note,w*.85,CORE)
			for n in 19:
				pts.append(o+Vector2(n/9.-1.,.31+.18*sin(n*1.52-u*7))*r)
			stroke(c,pts,color,w*.72)
		"lapis":
			for n in 5:
				var a:=Vector2.from_angle(-PI*.5+n*TAU*.4+u*.54)
				var b:=a.rotated(TAU*.4)
				stroke(c,[o+a*r,o+b*r],RAINBOW[n],w)
		"agua":
			for k in [-1,1]:
				pts.clear()
				for i in 19:
					var t:=i/18.
					var a:=4.72*t
					pts.append(o+Vector2(k*(.6-cos(a)*(.66-.44*t)),.17-sin(a)*(.57-.35*t)-t*.52)*r)
				stroke(c,pts,color,w*1.25)
				for i in 3:
					var tip:=o+Vector2(k*(.44+i*.32),-.77+.32*i+.38*u*u)*r
					c.draw_circle(tip.round(),w*.78,CORE)
		"martelo":
			for n in 6:
				var way := Vector2.from_angle(TAU*n/6.+.18)
				stroke(c,[o+way*r*.2,o+way.rotated(.18)*r*.48,o+way*r*.67,o+way.rotated(.2)*r],color,w)
	for n in 7:
		var v := Vector2.from_angle(TAU*n/7.-.2)
		star(c,o+v*r*(1.02+.27*(n%2))+Vector2.DOWN*(u*u*9),roundi(w*(1.0 if n%3==0 else .53)),color)
