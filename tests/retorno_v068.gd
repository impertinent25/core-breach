extends SceneTree
## Prova técnica. A observação com criança na ficha T11 permanece separada.
var erros:=0
var feitos:=0
func _init()->void:
	Save.on=false
	call_deferred("rodar")
func prova(valor:bool,titulo:String)->void:
	feitos+=1
	if not valor:
		erros+=1
		push_error(titulo)
func rodar()->void:
	Save.data=Save.blank()
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	var antigo:=Settings.attack_tips
	Settings.attack_tips=true
	for i in Stage.ZONES.size():
		var tip:String=g.hud._retry_tip(i)
		prova(not tip.is_empty() and PixelFont.width(tip)<=302,"Dica fora do painel "+str(i))
		prova(PixelFont.width(g.hud._retry_destination(i))<=308,"Lugar "+str(i))
	g.bosque.active=true
	for i in 5:
		g.bosque.chapter=i
		prova(PixelFont.width(g.hud._retry_destination(0))<=308,"Bosque "+str(i))
	g.bosque.chapter=0
	g.bosque.hint="Pule nos lençóis!"
	prova(g.hud._retry_tip(0)==g.bosque.hint,"Objetivo do Bosque")
	g.bosque.hint="A".repeat(150)
	prova(PixelFont.width(g.hud._retry_tip(0))<=302,"Dica extensa")
	Settings.attack_tips=false
	prova(g.hud._retry_tip(0)=="","Sem dicas no Bosque")
	g.bosque.active=false
	prova(g.hud._retry_tip(2)=="","Sem dicas no Parque")
	Settings.attack_tips=antigo
	for acao in ["attack","jump"]:
		g.lives=1
		g.respawn_t=.001
		g.score=315
		g._tick_respawn(.02)
		prova(g.mode==5,"Fim das vidas")
		g.bot=func():return {"attack":acao=="attack","jump":acao=="jump"}
		g._physics_process(.016)
		prova(g.mode==5,"Entrada precoce")
		g.mode_t=1.21
		g._physics_process(.016)
		prova(g.mode==2 and g.lives==3 and g.score==157 and g.player.invuln>2,"Volta por "+acao)
	g.bot=Callable()
	g.queue_free()
	for i in 10:await process_frame
	print("RETORNO ",feitos," ERROS ",erros)
	quit(int(erros>0))
