extends Node2D
## Borda e juntas em pixels da arte. O quadrilátero vem da planta física,
## inclusive profundidade. Decorações de fundo não recebem esse acabamento.
var kind:String
var w:int
var d:int

static func install(p:Dictionary,parent:Sprite2D,origin:Vector2)->void:
	var node:=new()
	node.name="Piso"
	node.position=(origin*Sheets.PX).round()
	node.kind=p.kind
	node.w=roundi(float(p.w)*Sheets.PX)
	node.d=roundi(float(p.d)*Actor.DEPTH*Sheets.PX)
	parent.add_child(node)

func bar(x:int,y:int,width:int,height:int,ink:Color)->void:
	draw_rect(Rect2(x,y,width,height),ink)

# A luz marca a borda exata da chapa. O filete desliga com o apoio.
var reparada:=false

func acender(ligada:bool)->void:
	if reparada==ligada:return
	reparada=ligada
	queue_redraw()

func _passarela()->void:
	var luz:=Color("99ffe6") if reparada else Color("ffdc83")
	bar(1,d-1,w-2,1,luz)
	for x in [2,w-13]:
		bar(x,d-1,11,1,Color("fff3bf"))
		if reparada:
			bar(x,1,11,1,luz)
			bar(x+2,d+1,7,2,Color("428685"))
			bar(x+4,d+1,3,1,luz)

func _draw()->void:
	if kind=="prato":
		# Espessura do tampo dentro do retângulo jogável. O encontro de
		# dois pratos deixa a mudança de altura legível junto à junta.
		# Lamelas transversais recuam até a borda fria. A aba dourada fica
		# na frente e não passa da altura útil de contato.
		for i in 7:
			var y0:=roundi(i*d/7.)
			var y1:=roundi((i+1)*d/7.)
			bar(1,y0,w-2,y1-y0,Color(Color("261948"),.24*(1.-i/6.)))
		for i in [1,2]:
			var y:=roundi(i*d/3.)
			bar(1,y-1,w-2,1,Color("28184888"))
			bar(1,y,w-2,1,Color("ffe1c357"))
		bar(0,0,w,1,Color("4c224a"))
		bar(1,1,w-2,1,Color("ffe5a1"))
		for x in [0,w-2]:
			bar(x,1,2,d-1,Color("51264ac4"))
			bar(x,1,1,d-2,Color("ffd47fa8"))
		bar(0,d-2,w,2,Color("ffdb83"))
		bar(0,d,w,2,Color("532046"))
		return
	if kind=="nuvem":
		_passarela()
		return
	var metal:=kind in ["andaime","engrenagem","tampa"]
	var light:=Color("92d8fb") if metal else Color("ffdf8c")
	var line:=Color("15264b") if metal else Color("602d49")
	var margin:=8 if kind in ["tampa","engrenagem","pudim"] else 2
	if kind=="andaime":
		bar(0,0,w,d,Color("24397358"))
		for y in range(0,d,8):
			bar(0,y,w,1,Color("1e245777"))
			bar(0,y+1,w,1,Color("9acaff40"))
		for i in range(-2,3):
			for y in d:
				var x:=roundi(w*0.5+i*(31.0+5.0*y/d))
				bar(x,y,1,1,Color("19254990"))
				bar(x+1,y,1,1,Color("c5e3ff55"))
		for x in [1,w-3]:
			bar(x,0,2,d,Color("86b4db"))
	bar(margin,0,w-2*margin,1,Color(light,0.68))
	bar(margin,d,w-2*margin,2,line)
	bar(margin,d-1,w-2*margin,1,light)
	if metal:
		for x in [margin+1,w-margin-12]:
			bar(x,d-3,11,3,line)
			for j in 2:
				for i in 3:bar(x+j*5+3-i,d-3+i,3,1,Color("ffcf65"))
