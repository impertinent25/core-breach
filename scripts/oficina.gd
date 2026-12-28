extends Node2D
## Ornamentos estáticos locais. A câmera e os mecanismos movem o próprio suporte.
const ATLAS:=preload("res://assets/parque_v037/oficina.png")
const Ar:=preload("res://scripts/atmosfera.gd")
const OURO:=Color("fbbe66")
const BRASA:=Color("ff9566")
const GELO:=Color("93dcff")
const VIOLETA:=Color("c595ff")
const LIMA:=Color("79f6d2")
const METAL:=Color("39203c")
const ATELIE:=preload("res://scripts/relevo_parque.gdshader")
var part:String

static func piece(c:CanvasItem,id:int,p:Vector2,w:float,tint:=Color.WHITE)->void:
	var uv:=Rect2((id%4)*144,(id/4)*144,144,144)
	c.draw_texture_rect_region(ATLAS,Rect2((p-Vector2.ONE*w*.5).round(),Vector2.ONE*w),uv,tint)

static func mount(s:Sprite2D,key:String)->void:
	if not (key.begins_with("parede") or key.begins_with("andar") or key in ["prato0","prato1","vagao","poco","achados_fundo","coracao","topo","tunel0","tunel1","cesto","cesto_frente","mapa0","mapa1","trilho_chao"]):
		return
	var n=load("res://scripts/oficina.gd").new()
	n.name="Oficina"
	n.part=key
	n.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	n.material=s.material
	s.add_child(n)
	if key in ["tunel0","tunel1"]:
		s.texture_changed.connect(n.queue_redraw)
	if key in ["mapa0","mapa1","cesto","cesto_frente"]:return
	var mat:=ShaderMaterial.new()
	mat.shader=ATELIE
	var cool:=key.begins_with("parede_e")
	mat.set_shader_parameter("piso",float(s.texture.get_height()-102) if s.texture.get_height()>=270 else 900.)
	mat.set_shader_parameter("espelho",1. if cool else 0.)
	mat.set_shader_parameter("luz",GELO if cool else (LIMA if key=="poco" else OURO))
	if not Settings.mobile_lite:
		if key in RUA:
			var tiles:=ShaderMaterial.new()
			tiles.shader=preload("res://scripts/calcadas63.gdshader")
			tiles.set_shader_parameter("relevo",load("res://assets/parque_v063/calcadas_nra.png"))
			n.material=tiles
		var path:="res://assets/parque_v063/"+key+".png"
		if ResourceLoader.exists(path):
			mat.set_shader_parameter("relevo",load(path))
			mat.set_shader_parameter("detalhar",true)
	s.material=mat

func item(id:int,x:float,y:float,w:float,tint:=Color.WHITE)->void:
	piece(self,id,Vector2(x,y),w,tint)

func glow(x:float,y:float,r:float,hue:Color,a:=.35)->void:
	Ar.glow(self,Vector2(x,y),Vector2.ONE*r,Color(hue,a))

func rivet(x:int,y:int,hue:Color)->void:
	draw_rect(Rect2(x-2,y-2,5,5),METAL)
	draw_rect(Rect2(x-1,y-1,3,3),hue.darkened(.32))
	draw_rect(Rect2(x-1,y-1,2,1),hue)

func cable(a:Vector2,b:Vector2,depth:float,hue:Color,count:int)->void:
	var last:=a
	for j in range(1,count+1):
		var u:=float(j)/count
		var p:Vector2=(a.lerp(b,u)+Vector2(0,sin(PI*u)*depth)).round()
		draw_line(last,p,METAL,2)
		draw_line(last-Vector2.DOWN,p-Vector2.DOWN,Color(hue,.58),1)
		if j%2:
			Ar.glow(self,p,Vector2(8,10),Color(hue,.40))
			draw_rect(Rect2(p.x-1,p.y,3,3),hue)
			draw_rect(Rect2(p.x,p.y+1,1,2),Color("fff9d5"))
		last=p

func booth(x:int,tone:Color)->void:
	# Toldos dobrados. Abaixo do letreiro ficam peças de latão e flores.
	for side in [-1,1]:
		item(14,x+side*70,122,75,Color("e7ccec"))
		glow(x+side*70,87,26,tone)
		item(15,x+side*70,87,31)
	for i in 7:
		var p:=x-57+i*19
		draw_rect(Rect2(p-6,83,12,2),Color(tone,.83))
		draw_rect(Rect2(p-4,85,6,1),Color("fff6c5"))
	for i in [-1,1]:item(5,x+i*52,162,42,Color("e8c1ef"))
	Ar.glow(self,Vector2(x,123),Vector2(85,29),Color(tone,.25))

func gate()->void:
	for x in [70,318]:
		for y in [47,140]:
			draw_rect(Rect2(x-19,y,38,5),METAL)
			draw_rect(Rect2(x-19,y,38,2),OURO)
		item(8,x,91,56)
		item(5,x,159,74)
		glow(x,88,42,BRASA,.3)
	for i in 15:
		var x:=94+i*14
		glow(x,35+round(5*abs(i-7)/7.),9,OURO,.37)
	for x in [0,366,702,784]:
		item(5,x+24,162,63,Color("b5d7cf"))
	for x in [404,675]:
		glow(x,70,38,OURO,.4)
		item(3,x,98,80)
	booth(527,OURO)

func factory(index:int)->void:
	var pillars:=[34,322,605] if index==0 else [57,344,631]
	for x in pillars:
		item(14,x,96,116,Color("c3a5aa"))
		item(7,x,48,38)
		glow(x,63,27,BRASA,.37)
		item(3,x,75,37)
	for x in range(11,825,41):
		rivet(x,31,OURO)
		draw_rect(Rect2(x-4,171,8,2),Color("ffca83ad"))
	for x in [184,458,737]:
		item(11,x,26,31)
		glow(x,32,22,BRASA)
	if index==1:
		cable(Vector2(56,64),Vector2(343,64),14,OURO,22)
		cable(Vector2(343,64),Vector2(630,64),17,BRASA,22)

func ride()->void:
	# Bandas de madeira e abraçadeiras. Não esconder os trilhos de jogo.
	for x in range(12,825,75):
		draw_rect(Rect2(x,163,42,2),Color("ffd29a7c"))
		rivet(x+5,166,OURO)
	match part:
		"parede_t1","parede_t2","parede_t3":
			for y in [182,224,261]:
				draw_rect(Rect2(0,y,825,5),Color("291934"))
				draw_rect(Rect2(0,y,825,1),Color("ffe69e"))
				draw_rect(Rect2(0,y+2,825,1),Color("aa6957"))
				for x in range(15,825,33):
					rivet(x,y+2,OURO)
					draw_rect(Rect2(x+3,y+5,15,1),Color("ffb47263"))
			for x in [62,266,482,703]:
				item(5,x,153,48,Color("ada1c3"))
		"parede_t0":
			item(7,32,50,36)
			item(11,252,32,39)
		"parede_t4":
			item(6,693,60,44)
			item(11,784,119,42)

func mint()->void:
	for x in [183,641]:
		draw_rect(Rect2(x-9,81,18,780),Color("1c1634"))
		draw_rect(Rect2(x-6,81,12,780),Color("295051"))
		draw_rect(Rect2(x-5,81,2,780),Color("649281"))
		draw_rect(Rect2(x+4,81,2,780),Color("7d5553"))
	for i in 7:
		var y:=132+i*107
		for x in [184,640]:
			glow(x,y,42,LIMA,.3)
			item(11,x,y,39,Color("aaffca"))
			rivet(x-17,y+25,LIMA)
			rivet(x+17,y+25,LIMA)
		if i%2==0:
			var mx:=236 if i%4==0 else 585
			draw_rect(Rect2(mx-5,y-12,10,41),Color("65344b"))
			draw_rect(Rect2(mx-4,y-12,2,41),Color("eb9761"))
			item(6,mx,y+21,54,Color("eedfc3"))
	for x in range(276,610,88):
		item(7,x,84,46,Color("9987b9"))
		glow(x,96,23,LIMA)

func mirrors()->void:
	var frames:Array
	match part:
		"parede_e0":frames=[[36,105],[177,144],[357,105],[498,144],[678,105]]
		"parede_e1":frames=[[30,144],[210,105],[600,105],[735,78]]
		_:frames=[[24,225],[279,267],[576,225]]
	for f in frames:
		var x:float=f[0]+f[1]*.5
		item(8,x,23,54)
		draw_rect(Rect2(f[0],151,f[1],9),Color("182951ac"))
		draw_rect(Rect2(f[0],151,f[1],1),Color("74ddf9"))
		draw_rect(Rect2(f[0],157,f[1],2),Color("438aca"))
		for j in range(12,f[1]-10,22):
			rivet(f[0]+j,155,GELO)
		glow(x,25,36,GELO)
		for d in [-1,1]:
			var u:float=x+d*(f[1]*.5)
			var ornament:float=u-d*7.
			item(15,ornament,152,28)
			var tip:=Vector2(u,39)
			var end:=tip-Vector2(d*26,0)
			var low:=tip+Vector2(0,24)
			draw_colored_polygon(PackedVector2Array([tip,end,low]),Color("261647db"))
			draw_line(end,low,OURO,1.7)
			item(8,ornament,46,22)
			item(14,u,93,48,Color("ffdca7"))
			glow(u,156,20,VIOLETA)
			for j in 5:
				draw_rect(Rect2(u-1,50+20*j,2,3),Color("ffe79f"))
		Ar.glow(self,Vector2(x,173),Vector2(52,16),Color(GELO,.19))

func found()->void:
	cable(Vector2(0,18),Vector2(298,12),32,OURO,22)
	cable(Vector2(534,12),Vector2(825,18),32,BRASA,22)
	for x in [214,610]:
		item(13,x,46,41)
		item(3,x,83,58)
		glow(x,72,44,OURO)
	for x in [92,305,516,714]:
		Ar.glow(self,Vector2(x,91),Vector2(52,88),Color(BRASA,.13))
		item(15,x,64,25)

func train()->void:
	var key:=(get_parent() as Sprite2D).texture.resource_path.get_file()
	if key.begins_with("bosque"):
		for x in [76,338,660]:
			item(10,x,149,39,Color("caa2ef"))
			item(5,x+30,161,58,Color("9986c2"))
		return
	for x in [8,172,337,502,667,818]:
		item(8,x,48,39,Color("c391eb"))
		glow(x,72,35,VIOLETA,.45)
		item(3,x,85,48,Color("d6c0ff"))
		if x<670:cable(Vector2(x,26),Vector2(x+160,26),21,VIOLETA,13)

func tower()->void:
	var offset:=posmod(part.hash(),4)
	for i in 7:
		var x:=33+i*68
		var warm:=posmod(i+offset,3)==0
		var tint:=OURO if warm else GELO
		Ar.glow(self,Vector2(x,176),Vector2(48,37),Color(tint,.23 if warm else .12))
		if part=="topo":
			for dx in [-19,19]:rivet(x+dx,181,tint)
			if warm:item(11,x,173,32,Color("ce84b7"))

	for x in [19,461]:
		item(14,x,87,117,Color("e3b3b5"))
		glow(x,65,24,OURO)
	match part:
		"andar0":
			item(6,315,47,57)
			item(11,390,41,47)
		"andar1":
			cable(Vector2(30,50),Vector2(282,47),37,BRASA,28)
			item(13,238,204,82)
		"andar2":
			item(7,141,137,68)
			item(7,342,68,44)
			item(8,245,206,47)
		"andar3":
			for x in [89,379]:
				item(9,x,77,88)
				cable(Vector2(x,91),Vector2(x,161),0,VIOLETA,9)
		"topo":
			item(15,238,184,59)
			for x in [70,407]:item(5,x,187,81)

func machine()->void:
	for x in [59,219,384,543,710]:
		item(11,x,24,33,Color("edb5c7"))
		item(7,x,136,39,Color("dfa9bc"))
		glow(x,24,20,BRASA)
	for x in [109,423,744]:
		item(6,x,104,51,Color("dec4d9"))
		glow(x,95,54,BRASA,.21)
	for i in 21:
		rivet(12+i*40,169,OURO)
		draw_rect(Rect2(i*40,172,36,3),Color("fcb7657f"))
	for i in 10:
		item(8,37+i*82,58,27,Color("ffbf9d"))
		glow(37+i*82,58,17,BRASA)

func _wagon()->void:
	# Tábuas e braçadeiras terminam nas duas bordas físicas do vagão.
	for row in 4:
		var y:=21+row*22
		for i in range(4):
			var x:=59+132*i+42*(row%2)
			draw_rect(Rect2(x,y-17,2,18),Color("4c1d42"))
			draw_rect(Rect2(x+2,y-17,1,18),Color("d49899"))
			rivet(x-6,y-9,OURO)
			for j in 3:
				var grain:=x+9+(i*11+j*19+row*7)%63
				draw_rect(Rect2(grain,y-15+j*5,27-j*6,1),Color("ffdcab4b"))
		draw_rect(Rect2(20,y,600,2),Color("331f43"))
		draw_rect(Rect2(20,y+2,600,1),Color("f5b381"))
	for x in [24,610]:
		draw_rect(Rect2(x,0,8,95),METAL)
		draw_rect(Rect2(x+2,0,4,95),Color("a16a65"))
		for y in range(8,94,21):rivet(x+4,y,OURO)
	for x in range(20,614,61):rivet(x,105,BRASA)
	for x in [75,564]:item(7,x,127,34,Color("c99db3"))

func _tray()->void:
	for i in 8:
		var x:=7+29.5*i
		draw_rect(Rect2(x,6,28,2),Color("fff4beab"))
		draw_rect(Rect2(x,8,2,64),Color("f9c69472"))
		draw_rect(Rect2(x+26,8,2,65),Color("50224681"))
		for y in [11,69]:rivet(roundi(x+14),y,OURO)
		for j in 5:
			var pt:=Vector2(x+14,20+j*10)
			draw_line(pt-Vector2(9,3),pt+Vector2(9,-4),Color("ffeac638"),2)
	for x in [11,234]:
		item(8,x,86,26)
		glow(x,88,13,OURO,.26)

const PISO:=preload("res://assets/parque_v063/calcadas.png")
const RUA:={"parede_p0":0,"parede_p1":0,"parede_m0":0,"parede_v0":0,"parede_v1":0,
	"parede0_v002":1,"parede1_v002":1,"parede_t1":2,"parede_t2":2,"parede_t3":2,
	"parede_e0":3,"parede_e1":3}

func _pavimento()->void:
	var row:int=RUA[part]
	var width:=minf(690 if part=="parede_v1" else 825,get_parent().texture.get_width())
	var base:=Vector2(8,5+112*row)
	var alpha:float=[.79,.58,.68,.72][row]
	var offset:=posmod(part.hash(),6)*52
	var first:=minf(825-offset,width)
	draw_texture_rect_region(PISO,Rect2(0,176,first,94),Rect2(base+Vector2(offset,0),Vector2(first,102)),Color(Color.WHITE,alpha))
	if first<width:
		draw_texture_rect_region(PISO,Rect2(first,176,width-first,94),Rect2(base,Vector2(width-first,102)),Color(Color.WHITE,alpha))
	for j in 7:
		draw_rect(Rect2(0,176+j*2,width,2),Color(METAL,.52-j*.077))
	for i in 4:
		var x:=95.+i*196.+24.*sin(offset+i)
		Ar.glow(self,Vector2(x,184),Vector2(78,10),Color("160e2c80"))
		Ar.glow(self,Vector2(x,200),Vector2(49,34),Color(GELO if row==3 else BRASA,.17))

func _draw()->void:
	if part in RUA:_pavimento()
	match part:
		"parede_p0":gate()
		"parede_p1","parede_m0":
			booth(202,OURO)
			booth(400,GELO)
			for x in [34,104,554,624]:item(5,x,162,68)
		"parede0_v002","parede1_v002":factory(int(part.begins_with("parede1")))
		"poco":mint()
		"parede_v0","parede_v1":
			for x in range(34,795,69):
				if part=="parede_v1" and x>231:break
				item(5,x,163,73)
			if part=="parede_v1":
				for x in [277,689]:item(14,x,94,146)
		"achados_fundo":found()
		"tunel0","tunel1":train()
		"vagao":_wagon()
		"prato0","prato1":_tray()
		"cesto":
			for x in [46,306]:item(15,x,308,50)
			item(8,177,320,54)
		"cesto_frente":
			for x in range(16,350,36):rivet(x,68,OURO)
		"coracao":machine()
		"mapa0","mapa1":
			for x in [70,413]:item(5,x,232,95)
		_:
			if part.begins_with("parede_t"):ride()
			if part.begins_with("parede_e"):mirrors()
			if part.begins_with("andar") or part=="topo":tower()
