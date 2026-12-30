extends RefCounted
## Efeitos em pixels da arte, antes do zoom da câmera. O anel usa o
## alcance da caixa de ataque, e a fita nasce no corpo da parceira.
const ROSE:=Color("ff76ac")
const SKY:=Color("70ece6")
const INK:=Color("452258")
const GOLD:=Color("ffc25e")
const LIGHT:=Color("fff6c6")

static func star(c:Node2D,at:Vector2,r:int,color:Color)->void:
	var p:=at.round()
	for j in range(-r,r+1):
		var w:=maxi(0,r-2*absi(j))
		c.draw_rect(Rect2(p+Vector2(-w,j),Vector2(1+2*w,1)),color)
	c.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),LIGHT)

static func ribbon(c:Node2D,from:Vector2,phase:float)->void:
	if from.length_squared()>270*270:return
	var end:=Vector2(0,-34)
	for j in 18:
		var k:=clampf(phase-j*0.04,0.0,1.0)
		if k<=0 or k>=1:continue
		var pos:=from.lerp(end,k)-Vector2(0,sin(k*PI)*26)
		if j%7==0:
			star(c,pos,3 if j==0 else 2,ROSE if j==0 else SKY)
		else:
			c.draw_rect(Rect2(pos.round(),Vector2(2,2)),LIGHT if j<6 else SKY)

static func wave(c:Node2D,phase:float,radius:float,side:int,deep:bool)->void:
	var extent:=lerpf(0.28,1.0,1.0-pow(1.0-phase,2))
	var size:=Vector2(radius,15 if deep else 10)*extent
	var base:=Vector2(0,-5)
	for j in 2:
		var start:float=phase*2.2+PI*j
		var last:=base
		for i in 34:
			var a:=start-i*0.072
			var pt:=(base+Vector2.from_angle(a)*size*Vector2(side,1)).round()
			if i>0 and (i<25 or i%2==0):
				c.draw_line(last+Vector2.DOWN,pt+Vector2.DOWN,INK,3 if i<16 else 1)
				c.draw_line(last,pt,ROSE if j else SKY,3 if i<16 else 1)
				if i<15:c.draw_line(last,pt,LIGHT,1)
			last=pt
		star(c,base+Vector2.from_angle(start)*size*Vector2(side,1),3,GOLD)
	if deep:
		for j in 8:
			var pt:=base+Vector2.from_angle(j*TAU/8.0)*size
			pt.y-=roundf((9.0+j%3*7.0)*phase)
			star(c,pt,2 if phase<0.84 else 1,SKY if j%2 else ROSE)

static func dodge(c:Node2D,direction:Vector2,phase:float)->void:
	# O rastro fica para trás durante a cambalhota. Uma estrela rosa
	# ilumina o fim do movimento, quando já dá para emendar a Cauda de Lua.
	var axis:=Vector2(direction.x,-direction.y*0.55).normalized()
	var normal:=axis.orthogonal()
	for j in 3:
		var at:=Vector2(0,-9)-axis*(9+phase*15+j*3)+normal*((j-1)*5)
		var tip:=at-axis*((1.0-phase)*17)
		c.draw_line(at.round(),tip.round(),SKY if j!=1 else LIGHT,2 if j==1 else 1)
		if j!=1:star(c,tip,2,ROSE)
	if phase>0.57:
		star(c,Vector2(0,-27)+axis*12,4,ROSE)

static func draw(c:Node2D,id:String,m:Dictionary,t:float,side:int)->void:
	match id:
		"giro","volta","cometa","aurora","pouso":
			wave(c,t,float(m.reach)*Sheets.PX,side,id in ["aurora","pouso"])
		"corrida","estrela","mergulho","lua":
			var dive:=id=="mergulho"
			for j in 4:
				var x:=Vector2((5+j*3)*-side,-23-j*3) if dive else Vector2(-side*(14+j),-4-j*5)
				var tail:=Vector2(-side*6,-24) if dive else Vector2(-side*28,-3)
				var pos:=(x+tail*t).round()
				c.draw_line(pos,(pos+tail*(0.5-j*0.09)).round(),ROSE if j%2 else LIGHT,2 if j==1 else 1)
				if j==1:star(c,pos,2,SKY)
