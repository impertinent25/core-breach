extends Node2D
## Sinais pequenos no ponto de contato. Nada é desenhado no golpe em vazio.
const LUZ:={"isis":"ffbd57","flor":"7ff6ec","dupla":"f69ad5","arma":"a9caff"}
const PAPEL:=Color("fff7d5")
var jogo
var inicio:float
var lado:int
var peso:int
var cor:Color
var tipo:String
var vida:float

static func burst(g,pos:Vector2,face:int,intensidade:int,tipo:String)->void:
	if not pos.is_finite() or intensidade<1:return
	var fx=load("res://scripts/impacto72.gd").new()
	fx.jogo=g
	fx.position=Sheets.snap(pos)
	fx.lado=-1 if face<0 else 1
	fx.peso=clampi(intensidade,1,4)
	fx.cor=Color(LUZ.get(tipo,"ffbd57"))
	fx.tipo=tipo
	fx.vida=[.0,.17,.2,.27,.27][fx.peso]
	fx.inicio=g.clock
	fx.z_index=459
	fx.scale=Vector2.ONE*Sheets.ART
	g.world.add_child(fx)

func _process(_dt:float)->void:
	if not is_instance_valid(jogo) or jogo.mode!=2 or jogo.clock-inicio>=vida or jogo.clock<inicio:
		queue_free()
		return
	queue_redraw()

func _draw()->void:
	if not is_instance_valid(jogo):return
	var u:=clampf((float(jogo.clock)-inicio)/vida,0.,1.)
	var fade:=1.-smoothstep(.46,1.,u)
	var alcance:=4.+peso*2.7
	var perf:=Settings.mobile_lite
	# As três garras abrem em leque. A arma lasca em diagonais e a dupla abre dos dois lados.
	var n:=3 if tipo=="flor" else (5 if peso>=3 else 3)
	if perf:n=2 if peso<=2 else 3
	var base:=-.55 if tipo=="flor" else (-.24 if tipo=="arma" else 0.)
	var giro:=.84 if tipo=="flor" else (2.5 if tipo=="dupla" else 1.82)
	var t:=1.-pow(1.-u,2.)
	_anel(clampf(u*vida*60./(16. if peso>=3 else 10.),0.,1.))
	_leque(u,t,4 if perf else 6+peso)
	for i in n:
		var ang:=base+giro*(float(i)/(n-1)-.5)
		var d:=Vector2(cos(ang)*lado,sin(ang))
		if tipo=="dupla" and i%2==1:d.x*=-1
		var r:=2.+t*alcance*(1. if i%2==0 else .76)
		var ponta:=(d*r+Vector2.DOWN*3.*u*u).round()
		var len_cor:=maxi(1,roundi((1.-u)*(2.+.78*peso)))
		for j in len_cor:
			var p:=(ponta-d*j).round()
			var c:=PAPEL if j==0 else cor
			c.a=fade
			draw_rect(Rect2(p,Vector2.ONE*(2 if peso>=3 and j==1 else 1)),c)
	if u<.32 and peso<4:
		var size:=1+peso
		draw_rect(Rect2(-size,0,size*2+1,1),PAPEL)
		draw_rect(Rect2(0,-size,1,size*2+1),PAPEL)

## Nasce quase no tamanho final e só afina. Linhas inteiras de pixel, sem transparência.
func _anel(u:float)->void:
	if u>=1.:return
	var fora:=roundi((9.+peso*3.)*(.86+.14*u))
	var dentro:=fora-ceili((2.+peso*.5)*(1.-u))
	for y in range(-fora,fora+1):
		var a:=roundi(sqrt(fora*fora-y*y))
		var b:=roundi(sqrt(dentro*dentro-y*y)) if absi(y)<dentro else 0
		var c:=PAPEL if u<.3 else cor
		draw_rect(Rect2(b,y,maxi(1,a-b),1),c)
		draw_rect(Rect2(-a,y,maxi(1,a-b),1),c)

## Lascas em leque para o lado do golpe. Cada uma some na sua hora, sem esmaecer.
func _leque(u:float,t:float,n:int)->void:
	for i in n:
		if u>.55+.45*float(i*3%n)/n:continue
		var ang:=lerpf(-1.15,.75,float(i)/(n-1))
		var d:=Vector2(cos(ang)*lado,sin(ang))*(6.+t*(11.+peso*4.)*(1. if i%2==0 else .68))
		draw_rect(Rect2((d+Vector2.DOWN*7.*u*u).round(),Vector2.ONE*(2 if peso>=2 and i%2==0 else 1)),PAPEL if i%3==0 else cor)
