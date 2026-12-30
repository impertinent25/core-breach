extends RefCounted
## Maquete ortográfica do parque e das duas ilhas.
const Oficina:=preload("res://scripts/oficina.gd")
const Air:=preload("res://scripts/atmosfera.gd")
const ATTRACTIONS:=[0,1,2,6,8,13,10,9,7,15]

static func icon(h:Hud,at:Vector2,index:int,locked:bool)->void:
	var tint:=Color("e3c8e9") if locked else Color.WHITE
	var pos:=at-Vector2(0,13)
	Air.glow(h,at,Vector2(25,6),Color("1b0d3ade"))
	if not locked:Air.glow(h,pos,Vector2(26,22),Color("ffcb6a60"))
	Oficina.piece(h,ATTRACTIONS[index],pos,43 if index in [5,6,7,9] else 36,tint)

static func draw(h: Hud, points: Array, selected: int, unlocked: int) -> void:
	var t := h.clock
	var gold := Color("ffdb82")
	var ink := Color("231a45")
	h.draw_rect(Rect2(10,37,460,180),Color("303460"))
	for i in 8:
		Air.glow(h,Vector2(31+i*61,121),Vector2(82,25),Color("296ab1a3"))
	# Canal com reflexos curtos e ilhas arborizadas.
	for i in 142:
		var x := 13 + (i*67)%446
		var y := 40 + (i*43)%172
		h.draw_rect(Rect2(x,y,3+roundi(2+sin(t+i)*2),1),Color("79cfeb55"))
	for row:int in [82,162]:
		# As ilhas compartilham o trajeto, mas têm contornos e vegetação próprios.
		for layer in 4:
			var inset:=float(layer)*2.
			var shore:=PackedVector2Array()
			for sign_y in [-1,1]:
				for n in 74:
					var i:=n if sign_y<0 else 73-n
					var cut:=minf(1.,minf(i,73-i)/3.)
					var bend:=sin(i*.43+row)*4.+cos(i*.85+row)*2.+sin(i*.17)*3.
					var depth:float=(19.+sign_y*3.+bend-inset)*(.23+cut*.77)
					shore.append(Vector2(18+6*i,row+sign_y*depth+13-layer*3).round())
			var paint:Color=[Color("13182f"),Color("553a66"),Color("34646b"),Color("429878") if row==82 else Color("367790")][layer]
			h.draw_colored_polygon(shore,paint)
			h.draw_polyline(shore,Color("69cba6") if layer==3 else Color("295175"),1.)
		for j in 17:
			var node:=Vector2(27+j*26,row+16+roundf(4*sin(j*1.8)))
			var seed_id:=posmod(j+row,5)
			var herb:=Color("8edda2") if row==82 else Color("8cc3f6")
			Oficina.piece(h,5,node,22+6*cos(j*2.),herb)
			if seed_id in [1,4]:
				Oficina.piece(h,3,node-Vector2(0,10),23)
				Air.glow(h,node-Vector2(0,15),Vector2(10,8),Color("ffb55280"))
		for m in 5:
			var at:=Vector2(96+m*85,row-5)
			Oficina.piece(h,5,at,22,Color("79baa3"))
	for x in [28,448]:
		var at:=Vector2(x,122)
		Air.glow(h,at,Vector2(16,18),Color("ffb04e65"))
		Oficina.piece(h,3,at,26)
	for i in range(1,points.size()):
		var start: Vector2 = points[i-1]
		var finish: Vector2 = points[i]
		h.draw_line(start+Vector2.DOWN*3,finish+Vector2.DOWN*3,Color("251738ac"),10)
		h.draw_line(start,finish,ink,9)
		h.draw_line(start,finish,Color("b97678") if i<unlocked else Color("655183"),6)
		for j in range(1,14):
			var p := start.lerp(finish,j/14.0).round()
			var c := gold if i<unlocked else Color("9f8cb0")
			if i<unlocked and j==int(t*8)%14:
				h.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),Color("ffc769"))
				c = Color.WHITE
			h.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),c)
	for i in points.size():
		var p: Vector2 = points[i]
		var active := selected == i
		var locked := i >= unlocked
		if active:
			var corner := p+Vector2(0,-8)
			for sx: int in [-1,1]:
				for sy: int in [-1,1]:
					var tip := corner+Vector2(sx*25,sy*22)
					h.draw_rect(Rect2(tip+Vector2(-8 if sx==1 else 0,0),Vector2(10,2)),gold)
					h.draw_rect(Rect2(tip+Vector2(0,-8 if sy==1 else 0),Vector2(2,10)),gold)
			for j in 4:
				var q := (p+Vector2(0,-8)+Vector2.from_angle(t+j*PI/2)*26).round()
				h.draw_rect(Rect2(q-Vector2(3,0),Vector2(7,1)),Color.WHITE)
				h.draw_rect(Rect2(q-Vector2(0,3),Vector2(1,7)),Color.WHITE)
		h.draw_rect(Rect2(p+Vector2(-20,-1),Vector2(40,8)),ink)
		h.draw_rect(Rect2(p+Vector2(-18,-1),Vector2(36,5)),gold if active else Color("b07088"))
		icon(h,p+Vector2(0,roundf(sin(t*3)*2)-2 if active else 0),i,locked)
		var festival := int(Save.data.get("clears",0))>0
		if festival or (i in [1,4,8] and i+1 < unlocked):
			for k in 7:
				var paint := ["ffdb82","76ece2","ff93af","c1a5ff"]
				var c := Color(paint[posmod(k+floori(t*2),4)])
				h.draw_rect(Rect2(p+Vector2(k*5-16,0),Vector2(3,3)),c)
			if i in [1,4,8] or festival:
				var star := p + Vector2(-16,-16+roundf(2*sin(t*3+i)))
				h.draw_rect(Rect2(star-Vector2(3,0),Vector2(7,1)),gold)
				h.draw_rect(Rect2(star-Vector2(0,3),Vector2(1,7)),Color.WHITE)
		if locked or i < unlocked - 1 or (i == 9 and int(Save.data.get("clears",0))>0):
			h.draw_rect(Rect2(p+Vector2(8,-4),Vector2(16,16)),ink)
			Moldura.sign(h,"cadeado" if locked else "estrela",p+Vector2(16,4))
		if active:
			var q := p+Vector2(0,15)
			for j in 5:
				h.draw_rect(Rect2(q.x-j*2,q.y+j*2,2+j*4,2),gold)
