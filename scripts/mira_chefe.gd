extends Node2D
## A penumbra aperta conforme o objeto se aproxima do chão.
const Ar:=preload("res://scripts/atmosfera.gd")
var progress:=0.0

func _draw()->void:
	var k:=smoothstep(.08,1.,progress)
	Ar.glow(self,Vector2.ZERO,Vector2(30,11),Color("160e2b",.25+.42*k))
	Ar.glow(self,Vector2.ZERO,Vector2(11,5)*(.62+.38*k),Color("130a22",.56*k))

## Pequenas gotas denunciam a pressão crescente de uma fonte.
static func spray(c:CanvasItem,p:Vector2,t:float,ink:Color)->void:
	for i in 5:
		var u:=fposmod(t*2.3+i*.39,1.)
		var at:=(p+Vector2((i-2)*3.,-(3.+u*(4.+13.*t)))).round()
		c.draw_circle(at,1.8,Color(ink,1.-u*.7))
		c.draw_rect(Rect2(at-Vector2.ONE,Vector2.ONE),Color.WHITE)
