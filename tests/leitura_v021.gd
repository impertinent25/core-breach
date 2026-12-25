extends SceneTree
## Verifica o avanço real do atlas nos limites usados pelos painéis secundários.
var bad:=0
var count:=0

func check(ok:bool,tag:String)->void:
	count+=1
	if not ok:
		bad+=1
		print("FALHA ",tag)

func fits(text:String,span:int,k:=1)->void:
	check(PixelFont.width(text,k)<=span,text)
	for c in PixelFont.clean(text):
		check(PixelFont._pos.has(c),"glifo "+c)

func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for card in g.missoes.BOOK:
		fits(card[0],174)
		fits(card[1],174)
		fits(card[4],438)
		fits("Missão!   %s   +%d moedas"%[card[0],card[3]],328)
	for stage in Caminho.LIST:
		fits("10   "+g.hud._name(stage[0]),278)
	for pair in g.cinema.FALAS:
		for line in pair:
			fits(line[1],472,2)
	for c in ["Água","Maçã","Órbita","Ação","Coração","Vovô","Baú","Missões","Túnel","Mãe","Açúcar","Você","Ímã","Às","Lápis"]:
		fits(c,160,2)
		fits(c.to_upper(),160,2)
	check(PixelFont.clean("Misso\u0303es")=="Missões","til")
	check(PixelFont.clean("Corac\u0327a\u0303o")=="Coração","cedilha")
	for s in ["I","RB","SHIFT","START","ESPAÇO","L3","BACK"]:
		check(maxi(PixelFont.width(s)+8,15)+PixelFont.width("Mirante")+12<=103,s)
	for pad in [true,false]:
		g.using_pad=pad
		for id in 4:
			g._film(id)
			check(g.cinema.use_pad==pad and g.cinema.shortcut==g.label("attack"),"tecla")
			var e:=InputEventAction.new()
			e.action="attack"
			e.pressed=true
			root.push_input(e,true)
			g.cinema.tick(0.05)
			check(not g.cinema.visible,"pular")
		check(g.cinema.seen==15,"filmes")
		g.cinema.seen=0
	print("LEITURA contagem=",count," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(bad)
