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
	if p.kind=="nuvem":
		parent.texture_changed.connect(node.queue_redraw)

func bar(x:int,y:int,width:int,height:int,ink:Color)->void:
	draw_rect(Rect2(x,y,width,height),ink)

func _cotton()->void:
	var night:bool=get_parent().texture.resource_path.ends_with("sombra.png")
	var bright:=Color("dda5ff") if night else Color("fff5cf")
	var rim:=Color("9852bf") if night else Color("ff8aca")
	var base:=Color("572579") if night else Color("d73e9e")
	var edge:=Color("30175a") if night else Color("842568")
	# Gomos planos por cima do volume fofo. A faixa toca todas as linhas
	# onde um pé encontra apoio, mesmo no quadro comprimido da nuvem.
	for x in range(-3,w+3):
		var bump:=roundi(2.0+2.0*cos((x-8)*TAU/24))
		var corner:=clampi(4-mini(x,w-x),0,7)
		var y:=-1-bump+corner
		var bottom:=d+2+bump-corner
		bar(x,y-1,1,1,edge)
		bar(x,y,1,bottom-y,Color(base,0.94))
		bar(x,y,1,2,bright)
		bar(x,y+2,1,4,rim)
		bar(x,bottom-5,1,4,rim)
		bar(x,bottom-2,1,1,bright)
	for i in 13:
		var x:=6+i*9
		var y:=8+((i*13)%18)
		bar(x-2,y,6,2,rim)
		bar(x,y-1,3,1,rim)
		if i%4==0:
			bar(x,y-2,1,5,bright)
			bar(x-2,y,5,1,bright)

func _draw()->void:
	if kind=="nuvem":
		_cotton()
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
