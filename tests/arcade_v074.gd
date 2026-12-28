extends SceneTree
## Exercita a cena com o banco local. Sem microfone, arquivos de usuário ou edição de perfil.
var g
var a:GameAudio
var p:Player
var checks:=0
var errors:=0

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FALHA ",label)

func last()->AudioStreamPlayer:
	return a.voices[posmod(a.next_voice-1,a.voices.size())]

func strike(m:Dictionary,mask:bool=false)->AudioStream:
	a.last_played.clear()
	p.start_move(m)
	var e:Enemy=g._add_enemy("barao" if mask else "algodao",p.world_x+18.,p.world_z)
	if mask:e.phase_t=.4
	var hp:=e.hp
	var before:=a.next_voice
	g._player_hits(e)
	check(a.next_voice==(before+1)%a.voices.size(),"um único som no contato")
	check((e.hp<hp)!=mask,"dano e proteção")
	check(a.last_played.has(m.sound),"intervalo da família")
	if not mask:
		var base:float=-6. if m.sound in a.CLIPS else a.SFX_DB
		check(is_equal_approx(last().volume_db,base-3.-a.speech_mix*3.),"ganho relativo no contato")
	return last().stream

func run()->void:
	Engine.max_fps=90
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.wave=1
	g.locked=true
	a=g.audio
	p=g.player
	a.folders.clear()
	var clips:Array=a.SOCOS+a.CORTES.values()
	var originais:=["soco1","soco2","chute1","mordida1","vento1","bolha1"]
	for index in clips.size():
		var clip:AudioStreamWAV=clips[index]
		check(clip.resource_path=="res://assets/audio/"+originais[index]+".wav" and clip.mix_rate==32000 and not clip.stereo,"banco original mono 32 kHz")
		check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>0.05 and clip.get_length()<.65,"efeito curto")
	check(a.voices.size()==6 and last().bus=="Efeitos","banco fixo")
	check(a.pick("pulo").resource_path.ends_with("v056/pulo.wav"),"primeiro impulso")
	check(a.pick("pulo_duplo").resource_path.ends_with("v056/pulo_duplo.wav"),"segundo impulso")
	check(a.pick("estrela").resource_path.ends_with("som_v005/estrela.wav"),"estrela")
	p.start_move(p._named("m1"))
	check(not last().stream in clips and a.proximo_soco==0,"vento sem contato")
	check(strike(p._named("m1"),true)==a.pick("soco") and a.proximo_soco==0,"proteção não gasta uma variação")
	check(strike(p._named("m1"))==a.SOCOS[0],"soco curto")
	var cursor:=a.next_voice
	a.sfx("soco",.06,0.,a.Corte.SOCO)
	check(a.next_voice==cursor and a.proximo_soco==1,"intervalo antes de alternar")
	a.speech_mix=1.
	check(strike(p._named("m6"))==a.SOCOS[1],"segundo toque sob voz")
	a.speech_mix=0.
	check(strike(p._named("m5"))==a.SOCOS[0],"retorna ao primeiro")
	for key in ["m3","crescente","voadora","queda61","airkick"]:
		check(strike(p._named(key))==a.CORTES[a.Corte.CHUTE],"chute "+key)
	for pair in [[5,"m3"],[8,"voadora"]]:
		check(a.corte_de_contato({"anim":pair[1],"serie":pair[0]})==a.Corte.PADRAO,"respiro da série")
	for pair in [[6,"crescente"],[10,"queda61"]]:
		check(a.corte_de_contato({"anim":pair[1],"serie":pair[0]})==a.Corte.CHUTE,"acento da série")
	check(a.corte_de_contato({"anim":"m1","arma_serie":"martelo"})==a.Corte.PADRAO,"martelo tem outra assinatura")
	for key in ["w1","w2"]:
		a.last_played.clear()
		p.start_move(p._named(key))
		check(last().stream==a.CORTES[a.Corte.AGUA],"água "+key)
		check(is_equal_approx(last().volume_db,a.SFX_DB-3.),"ganho da água")
	a.last_played.clear()
	p.start_move(p._named("sp_agua"))
	check(not last().stream in clips,"especial sem bolha extra")
	p.become("flor")
	for key in ["bote","giro"]:
		var move:Dictionary=p.FLOR_MOVES.pounce.duplicate()
		move.merge(preload("res://scripts/golpes_flor.gd").ROTAS[key],true)
		move.flor_id=key
		check(strike(move)==a.CORTES[a.Corte.BOTE if key=="bote" else a.Corte.GIRO],key)
	var externo:=AudioStreamWAV.new()
	externo.data=PackedByteArray([0,0,0,0])
	a.cache["soco"]=externo
	a.last_played.clear()
	a.sfx("soco",.06,0.,a.Corte.SOCO)
	check(last().stream==externo and is_equal_approx(last().volume_db,-6.),"som personalizado prevalece")
	Settings.sfx=0
	a.apply_volume()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")),"mudo")
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	print("ARCADE74 ",checks," falhas ",errors)
	quit(int(errors>0))
