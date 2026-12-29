extends SceneTree
## Estado de combate real, eventos físicos e mochila. Sem leitura/escrita de saves da campanha.
var g
var p:Player
var checks:=0
var bad:=0
var shots:=[]
var folder:=""

func _init()->void:
	Save.on=false
	run.call_deferred()

func verify(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		bad+=1
		printerr("FALHA ",msg,p.state," ",p.move)

func step(pad:Dictionary={},frames:int=1)->void:
	var input:=pad.duplicate()
	if not input.has("dir"):input.dir=Vector2.ZERO
	for i in frames:
		g.clock+=1.0/60.0
		p.tick(1.0/60.0,input)
		p.sync_view()
		g.world.get_node("ComboFX")._process(1.0/60.0)

func photo(label:String)->void:
	if folder.is_empty():return
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"captura")

func reset()->void:
	p.become("flor")
	p.flor_livre=true
	p.world_x=128
	p.world_z=31
	p.facing=1
	p.height=0
	p.vy=0
	p.invuln=0
	p.dodge_rest=0
	p.dodge_t=0
	p.howl_rest=0
	p.sync_view()

func strike(expected:String,key:="attack",dir:=Vector2.ZERO)->void:
	step({key:true,"dir":dir})
	for i in 24:
		if p.move.get("flor_id","")==expected:break
		step()
	verify(p.move.get("flor_id","")==expected,expected)
	for i in 12:
		if p.attack_active():break
		step()
	verify(p.attack_active() and p.attack_box().has_area(),"colisão "+expected)
	verify(g.world.get_node("ComboFX").visible,"VFX "+expected)

func timings()->void:
	# Pressionar K durante J/JJ escolhe uma rota. Segurar K fora do
	# combo carrega a presa; soltar rapidamente dá o bote simples.
	for id in ["lua","aurora"]:
		for gap in [0,2,5,7]:
			reset()
			step({"attack":true})
			if id=="aurora":
				step({},5)
				strike("giro")
			step({},gap)
			step({"strong":true,"strong_held":true})
			for n in 26:
				if p.move.get("flor_id","")==id:break
				step({"strong_held":true})
			verify(p.move.get("flor_id","")==id and not p.charging,"janela "+str(gap)+" "+id)
			step({"strong_released":true})
			verify(not p.move.has("charged"),"sem disparo duplicado")
	reset()
	step({"strong":true,"strong_held":true})
	step({"strong_released":true})
	verify(p.move.get("flor_id","")=="bote" and not p.charging,"K curto")
	reset()
	p.meter=p.METER_MAX
	step({"special":true})
	verify(p.howl_rest>0 and p.meter==p.METER_MAX,"uivo separado")
	reset()
	p.bag.clear()
	for kind in ["pato","lapis","suco","agua"]:p.give_toy(kind)
	p.sel=0
	p.sync_bag()
	var original:=p.bag.duplicate(true)
	verify(p.cycle_toy(1) and p.toy=="suco","avançar sem arma")
	verify(p.cycle_toy(-1) and p.toy=="pato" and p.bag==original,"retorno sem perda")

func contact()->void:
	reset()
	var e:Enemy=g._add_enemy("pirulito",p.world_x+19,p.world_z)
	e.hp=40
	e.invuln=0
	strike("mordida")
	verify(g._touches(p,e),"primeiro contato")
	g._resolve_hits()
	verify(e.hp==38 and p.hit_confirm,"dano confirmado")
	g._resolve_hits()
	verify(e.hp==38,"sem repetir")
	g.enemies.erase(e)
	e.queue_free()

func run()->void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		folder=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.mode=2
	g.hud.curtain=0
	g.banner_t=0
	g._tick_scenery(.016)
	g._update_camera(.016)
	p=g.player
	verify(g.duo.toggle(g),"troca no chão")
	# O primeiro redesenho dos acessórios não pode substituir o atlas da Isis.
	preload("res://scripts/figurino_flor.gd").apply(g)
	verify(g.flor.sheet=="isis" and g.flor.body.texture==Sheets.texture("isis"),"atlas da Isis")
	verify(p.flor_livre and p.body.texture==preload("res://scripts/figurino_flor.gd").sheet(""),"atlas da Flor")
	strike("mordida")
	step({},3)
	strike("giro")
	step({},4)
	strike("aurora","strong")
	verify(p.move.get("duet",false) and p.move.dmg==8,"ajuda da Isis")
	g.duo.restore(g)
	verify(g.flor.sheet=="flor" and p.sheet=="isis","restauração")
	g.flor.visible=false
	p.toy_fired.connect(func(id:String):shots.append(id))
	for finish in ["estrela","lua","aurora"]:
		reset()
		strike("mordida")
		if finish!="lua":
			step({},3)
			strike("giro")
		step({},4)
		strike(finish,"attack" if finish=="estrela" else "strong")
		step({},3)
		await photo(finish)
		step({},40)
		verify(p.state==Actor.State.IDLE,"fim "+finish)
	reset()
	step({"dir":Vector2.RIGHT},10)
	strike("corrida","attack",Vector2.RIGHT)
	reset()
	step({"dodge":true,"dir":Vector2.RIGHT})
	verify(p.dodge_t>0 and p.invuln>0,"esquiva")
	step({},14)
	await photo("esquiva")
	step({},5)
	strike("volta")
	reset()
	step({"jump":true})
	step({},8)
	strike("ar")
	step({},3)
	strike("cometa")
	step({},3)
	await photo("cometa")
	step({},50)
	verify(p.height==0 and p.state==Actor.State.IDLE,"volta ao piso")
	reset()
	step({"jump":true})
	step({},14)
	strike("mergulho","strong")
	for i in 30:
		if p.move.get("flor_id","")=="pouso":break
		step()
	verify(p.move.get("flor_id","")=="pouso" and p.attack_active(),"onda no chão")
	step({},2)
	await photo("pouso")
	reset()
	step({"strong":true,"strong_held":true})
	step({"strong_held":true},80)
	step({"strong_released":true})
	verify(p.move.get("charged","")=="flor" and p.move.get("power",0.0)==1.0,"carga")
	reset()
	step({"special":true})
	verify(p.anim=="howl" and p.howl_rest>0,"uivo")
	reset()
	p.hp=16
	p.take_hit(20,3,0,0)
	verify(p.hp==13,"vida compartilhada")
	for id in Player.TOYS:
		reset()
		p.bag.clear()
		p.give_toy(id)
		p.sel=0
		p.sync_bag()
		var before:=p.toy_uses
		var fired:=shots.size()
		step({"toy":true})
		step({},35)
		verify(p.toy_uses==before-int(not p.is_weapon(id)),"mochila "+id)
		verify(shots.size()==fired+int(not p.is_weapon(id) and id!="vacina"),"evento "+id)
		verify(p.state==Actor.State.IDLE,"fim do item "+id)
	timings()
	contact()
	p.become("isis")
	verify(not p.flor_livre,"retorno para Isis")
	print("FLOR V031 verificações=",checks," falhas=",bad)
	g.queue_free()
	await process_frame
	await create_timer(0.5,true,false,true).timeout
	quit(int(bad>0))
