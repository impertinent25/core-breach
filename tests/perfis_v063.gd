extends SceneTree
## Sem gravações em disco. Dados fictícios incluem uma campanha já na Mansão.
var g
var ui
var t
var checks:=0
var failed:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		print("FALHA ",msg)
		failed+=1

func shot(id:String)->void:
	g.hud.queue_redraw()
	for i in 4:await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		check(pic.save_png("user://"+args[0]+"_"+id+".png")==OK,id)

func run()->void:
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	t=g.hud.telas
	ui=g.get_meta("touch_ui")
	g.hud.curtain=0
	await process_frame
	t.main_i=0
	t._main(true,Vector2i.ZERO)
	await shot("Armas")
	t._arms(false,true,Vector2i.ZERO)
	t.main_i=3
	t._main(true,Vector2i.ZERO)
	var a:=Save.blank()
	a.run={"at":5}
	a.places=6
	var b:=Save.blank()
	b.clears=1
	b.places=10
	b.bosque.at=2
	b.bosque.aberto=3
	b.forest_run={"at":2}
	b.wallet=876
	Save.slot=1
	Save.data=b
	t.slots.assign([a,b,{}])
	t.slot_i=0
	await shot("Perfis")
	check(t._slot_destination(a).begins_with("06"),"retomar no Parque")
	check(t._slot_destination(b).begins_with("13"),"retomar na Mansão")
	check(t._slot_destination(b).contains(g.bosque.NAMES[2]),"nome da fase")
	check(g.resume_stage()==12 and t.slots[2].is_empty() and Save.slot==1,"campanha e vazio distintos")
	var mouse:=InputEventMouseMotion.new()
	mouse.position=Vector2(180,120)
	t.input(mouse)
	check(t.slot_i==1,"foco com mouse")
	var joy:=InputEventJoypadButton.new()
	joy.button_index=JOY_BUTTON_DPAD_UP
	joy.pressed=true
	t.input(joy)
	check(t.slot_i==0,"controle continua do item focado")
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_DOWN
	key.keycode=KEY_DOWN
	key.pressed=true
	t.input(key)
	check(t.slot_i==1,"teclado continua do item focado")
	t.act(false,false,Vector2i.ZERO,0,true)
	check(t.ask=="apagar","confirma antes de apagar")
	await shot("Confirmar")
	t.act(false,true)
	check(t.ask=="" and Save.slot==1 and t.slot_i==1 and Save.data.wallet==876,"cancelamento mantém conteúdo e escolha")
	t.act(false,true)
	check(t.screen=="" and t.main_i==3,"voltar para o botão escolhido")
	ui.mobile=true
	ui.enabled=true
	t._open_route()
	await shot("Mapa")
	check(t.screen=="bosque" and t.campaign_focus and g.bosque.chosen==2,"foco na continuação")
	ui.pad_changed(2,true,"Gamepad",false)
	t._pick(4)
	await shot("Livre")
	check(t.screen=="mapa" and not t.campaign_focus and t.map_i==4 and g.resume_stage()==12,"fase avulsa preserva campanha")
	ui.pad_changed(2,false,"",false)
	Save.data=Save.blank()
	t.screen=""
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.banner_t=0
	g.point=0
	g.missoes.timer=0
	g.goal.clear()
	Settings.attack_tips=true
	g.player.give_toy("pato")
	g._view_all()
	var tutor
	for node in g.hud.get_parent().get_children():
		if "tutor" in node:tutor=node.tutor
	tutor.tick(g,1.5,false)
	tutor.tick(g,.1,false)
	check(tutor.exposed and tutor.focus=="toy" and g.player.toy_uses>0,"dica de uso antes do consumo")
	await shot("Brinquedo")
	var count:int=g.player.toy_uses
	g.bot=func():return {"dir":Vector2.ZERO,"toy":true}
	g._physics_process(1./60.)
	g.bot=Callable()
	tutor.tick(g,.05,false)
	check(tutor.learned.has("toy") and g.player.toy_uses==count-1,"dica desaparece só após consumo")
	g.player.give_toy("lapis")
	g._view_all()
	await shot("Lapis")
	g.player.height=85.
	g._view_all()
	check(g.hud._high(),"recuo do painel em altura")
	await shot("Alto")
	print("PERFIS63 verificações=",checks," falhas=",failed)
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
