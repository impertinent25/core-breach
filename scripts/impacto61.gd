extends Node2D
## Marca da guardiã, ancorada no mundo. Somente no contato confirmado.
const OUT:=Color("582753")
const SUN:=Color("ffb147")
const ICE:=Color("79ffea")
const WHITE:=Color("fff4c2")
var arena
var born:float
var sign_x:int

static func burst(g, pos:Vector2, face:int, _id:="martelo")->void:
	var fx=load("res://scripts/impacto61.gd").new()
	fx.arena=g
	fx.name="PataEstelar"
	fx.position=Sheets.snap(pos)
	fx.z_index=461
	fx.scale=Vector2.ONE*Sheets.ART
	fx.born=g.clock
	fx.sign_x=face
	g.world.add_child(fx)

func _process(_dt:float)->void:
	if not is_instance_valid(arena) or arena.mode!=2 or arena.clock-born>.48 or arena.clock<born:
		queue_free()
		return
	queue_redraw()

func _dot(p:Vector2,r:int,tint:Color)->void:
	for j in range(-r,r+1):
		var dx:=roundi(sqrt(maxf(0,r*r-j*j)))
		draw_rect(Rect2(p.round()+Vector2(-dx,j),Vector2(dx*2+1,1)),tint)

func _star(at:Vector2,n:int,tint:Color)->void:
	var p:=at.round()
	draw_rect(Rect2(p-Vector2(n,0),Vector2(n*2+1,1)),tint)
	draw_rect(Rect2(p-Vector2(0,n+1),Vector2(1,n*2+3)),tint)
	if n>=2:draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),WHITE)

func _draw()->void:
	var t:=clampf((arena.clock-born)/.48,0,1)
	var lean:=Settings.mobile_lite
	var fade:=1.-smoothstep(.56,1.,t)
	var r:=8.+38.*(1.-pow(1.-t,3.))
	for i in (6 if lean else 12):
		var angle:=TAU*i/(6. if lean else 12.)+.23+sign_x*.53*t
		var rad:=r*(1. if i%2==0 else .72)
		var point:=Vector2.from_angle(angle)*rad+Vector2(0,13*t*t)
		var hue:=ICE if i%3==0 else SUN
		if not lean:
			for j in 4:
				var v:=Vector2.from_angle(angle-sign_x*j*.051)*rad
				draw_rect(Rect2((v+Vector2(0,13*t*t)).round(),Vector2(2,2)),Color(hue,fade*(.7-.14*j)))
		if fade>.15:_star(point,roundi((3 if i%2==0 else 2)*fade),Color(hue,fade))
	if t>.77:return
	var k:float=(.56+.44*smoothstep(.0,.22,t))*(1.-.68*smoothstep(.49,.77,t))
	var center:=Vector2(sign_x*(5.+11.*smoothstep(0,.7,t)),-6.-19.*t)
	for layer in [1,0]:
		for toe in [Vector2(-8,-3),Vector2(-3,-8),Vector2(3,-8),Vector2(8,-3),Vector2(-2,4),Vector2(2,4),Vector2(0,1)]:
			var pad:bool=toe.y>0
			var color:=OUT if layer==1 else (SUN if pad else WHITE)
			_dot(center+toe*k,roundi((4 if pad else 2)*k)+layer,color)
	_star(center+Vector2(0,3*k),roundi(k*1.6),WHITE)
