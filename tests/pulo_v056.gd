extends SceneTree
## Regressão de som com as ligações da cena e o controlador real de salto.
var g
var failed:=0
var total:=0
var launches:=0
var boosts:=0
var landings:=0
var a:GameAudio
var p:Player

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,reason:String)->void:
	total+=1
	if not ok:
		print("FALHA ",reason)
		failed+=1

func ultimo()->AudioStreamPlayer:
	return a.voices[posmod(a.next_voice-1,a.voices.size())]

func saiu()->void:
	launches+=1
	check(ultimo().bus=="Efeitos" and ultimo().stream==a.pick("pulo"),"impulso no canal Efeitos")
	check(absf(ultimo().pitch_scale-1.)<.019,"impulso sem transposição aguda")

func repetiu()->void:
	boosts+=1
	check(ultimo().stream==a.pick("pulo_duplo"),"segundo impulso")
	check(is_equal_approx(ultimo().pitch_scale,1.),"reimpulso sem afinação aleatória")

func pousou(_who:Actor)->void:
	landings+=1
	check(ultimo().stream==a.pick("pouso"),"pouso original")

func saltar(nome:String,duplo:bool)->void:
	var limite:=Time.get_ticks_msec()+105
	while Time.get_ticks_msec()<limite:await process_frame
	var antes:=[launches,boosts,landings]
	var dt:=1./60.
	for n in 100:
		p.tick(dt,{"dir":Vector2.ZERO,"jump":n==0 or (duplo and n in [17,26]),"jump_held":true})
	check(launches==antes[0]+1,nome+" inicia uma vez")
	check(boosts==antes[1]+int(duplo),nome+" impulsos no ar")
	check(landings==antes[2]+1 and p.height==0.,nome+" pousa uma vez")
	print(nome," | sinais acumulados ",[launches,boosts,landings])

func run()->void:
	Engine.max_fps=90
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	Settings.voice=0
	Settings.music=0
	a=g.audio
	a.folders.clear()
	for i in 11:
		Settings.sfx=i
		a.apply_volume()
		var bus:=AudioServer.get_bus_index("Efeitos")
		check(AudioServer.is_bus_mute(bus)==(i==0),"mudo %d"%i)
		check(is_equal_approx(AudioServer.get_bus_volume_db(bus),Settings.db(i)+(GameAudio.SFX_BUS_DB if i else 0.)),"ganho %d"%i)
	Settings.sfx=5
	a.apply_volume()
	for sound in ["pulo","pulo_duplo","pouso","estrela"]:
		var clip:=a.pick(sound)
		var path:String=GameAudio.STUDIO+("v056/" if sound.begins_with("pulo") else "")+sound+".wav"
		check(clip!=null and clip.resource_path==path,path)
		if clip and sound.begins_with("pulo"):
			check(clip.get_length()>.12 and clip.get_length()<.22,"duração "+sound)
	check(a.pick("pulo_duplo").get_length()<a.pick("pulo").get_length(),"segundo mais curto")
	g.mode=g.Mode.PLAY
	p=g.player
	p.set_state(Actor.State.IDLE,"idle")
	p.jumped.connect(saiu)
	p.double_jumped.connect(repetiu)
	p.landed.connect(pousou)
	await saltar("Isis",false)
	await saltar("Isis duplo",true)
	p.riding=true
	await saltar("Montaria",false)
	p.riding=false
	g.duo._switch(g,true)
	check(p.is_flor(),"Flor assumiu")
	await saltar("Flor",true)
	g.duo._switch(g,false)
	g.mode=g.Mode.TITLE
	g.bosque.start(g,0)
	check(g.bosque.active,"Bosque")
	await saltar("Bosque",true)
	g.bosque._success({"x":150.,"y":130.,"kind":"lanterna","on":false})
	check(ultimo().stream==a.pick("estrela"),"lanterna do Bosque")
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	print("PULO_V056 ",total," FALHAS ",failed)
	quit(1 if failed else 0)
