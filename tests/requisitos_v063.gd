extends SceneTree
## Exercita a entrada normal e os alvos reais do jogo com as duas orientações.
const DT:=1./60.
var g
var p:Player
var pad:={"dir":Vector2.ZERO,"attack":false,"strong":false}
var checks:=0
var errors:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	print("OK " if ok else "FALHOU ",label)
	if not ok:
		errors+=1
		if errors<9:printerr("FALHOU ",label)

func stage(face:int)->Enemy:
	seed(611)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	g._begin_play()
	g.wave=1
	g.group=99
	g.locked=true
	p=g.player
	p.world_x=150.-face*56
	p.world_z=26.
	p.facing=face
	g.flor.world_x=p.world_x-face*60.
	var e:Enemy=g._add_enemy("algodao",p.world_x+face*26.,26.)
	e.facing=-face
	e.in_view=true
	return e

func dispose()->void:
	g.bot=Callable()
	g.queue_free()
	await process_frame

func simulate(count:int,key:="",dir:=Vector2.ZERO)->void:
	for n in count:
		pad={"dir":dir}
		if n==0 and key!="":pad[key]=true
		g._physics_process(DT)

func run()->void:
	var target:=stage(1)
	var a:GameAudio=g.audio
	Settings.sfx=0
	a.apply_volume()
	target.world_z=48.
	p.world_z=5.
	var full:=target.hp
	a.last_played.clear()
	simulate(13,"attack")
	check(target.hp==full and p.already_hit.is_empty() and not a.last_played.has(p.move.sound),"T04.2C T10.3B erro sem som de contato")
	simulate(44)
	target.world_x=p.world_x+23.
	target.world_z=p.world_z
	var touched:=false
	var sound:=false
	var prev:=target.hp
	for frame in 25:
		a.last_played.clear()
		simulate(1,"attack" if frame==0 else "")
		if target.hp<prev:
			touched=target.flash>0 and p.attack_active() and p.already_hit.has(target) and g.hitstop>0
			sound=a.last_played.has(p.move.sound) and a.stream(p.move.sound)!=null
			break
	check(touched and AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")),"T04.5C sinal visível mesmo no mudo")
	check(sound,"T10.3A pedido sonoro no mesmo tick de contato")
	await dispose()
	Settings.sfx=Settings.STEPS
	target=stage(1)
	simulate(7,"jump")
	simulate(1,"attack")
	check(p.anim=="airkick" and p.height>0. and p.vy>0.,"T04.2A ataque na subida")
	await dispose()
	target=stage(1)
	check(g.duo.toggle(g) and p.flor_livre,"T04.4E troca para Flor")
	full=target.hp
	simulate(13,"attack")
	check(target.hp<full and p.move.has("flor_id"),"T04.4A ataque de perto")
	simulate(58)
	var start:=p.world_x
	simulate(28,"jump",Vector2.RIGHT)
	check(p.world_x>start+12. and p.height>0.,"T04.4B salto em deslocamento")
	simulate(85)
	check(g.duo.toggle(g) and not p.flor_livre and p.sheet=="isis","T04.4E retorno de comando")
	await dispose()
	target=stage(1)
	target.world_x=260.
	target.stun(8.)
	p.give_toy("escudo")
	var uses:=p.toy_uses
	simulate(32,"toy")
	check(uses==2 and p.toy_uses==1 and p.invuln>2.,"T05.4BC um toque um uso")
	simulate(180)
	check(p.invuln<=0.,"T05.4D proteção termina")
	simulate(52,"toy")
	var old_uses:=p.toy_uses
	var old_timer:=p.invuln
	simulate(25,"toy")
	print("Bolha ",p.toy," ",p.toy_uses," ",p.bag.size()," ",p.buf," ",p.invuln," ",old_timer)
	check(old_uses==0 and p.invuln<old_timer and p.toy=="" and p.bag.size()==0 and p.buf!="toy","T05.4E nenhum uso com bolso vazio")
	await dispose()
	stage(1)
	p.hp=8
	p.meter=0
	var expected:=[]
	for n in 21:
		Colecao.collect("suco")
		if n not in [5,10,15,20]:continue
		p.invuln=0.
		var before:=p.hp
		var meter:=p.meter
		var shots:int=g.shots.size()
		Colecao.bonus(g,"suco")
		expected.append([p.invuln>0.,p.meter>meter,p.hp>before,g.shots.size()==shots+2])
	check(expected==[[true,false,false,false],[true,true,false,false],[true,true,true,false],[true,true,true,true]],"T05.3C poderes progressivos "+str(expected))
	var boss:Enemy=g._add_enemy("manivela",235.,26.)
	a=g.audio
	a.play_boss()
	a.last_played.clear()
	var hp:=p.hp
	check(g.arena.start(boss) and a.last_played.has("batida") and g.arena.state=="warning" and hp==p.hp,"T10.2C aviso antes do dano")
	g.lives=1
	p.gone=true
	g.respawn_t=.001
	g._tick_respawn(DT)
	check(g.mode==g.Mode.OVER and a.current=="" and a.music.stream==null and a.last_played.has("derrota"),"T10.2E tema encerra na derrota")
	hp=p.hp
	simulate(95)
	check(p.hp==hp,"T04.5D sem dano após desfecho")
	simulate(1,"attack")
	check(g.mode==g.Mode.PLAY and not p.dead and g.lives==3,"T04.5E nova tentativa")
	await dispose()
	stage(1)
	a=g.audio
	var theme:=a.music.stream
	g._set_mode(g.Mode.TITLE)
	g.bosque.start(g,0)
	check(a.music.stream!=theme and a.current=="bosque_ponte","T10.1B mudança na Ponte")
	g.bosque.quip_time=1.5
	g.bosque.say("Isis","Tudo certo?")
	g.bosque._chat(DT)
	check(g.bosque.quip_time==0. and g.bosque.speech>0,"T10.4C fala prioritária")
	g.bosque.enter(4)
	p.world_x=735
	g.bosque._umbrella(p,DT)
	g.lives=1
	g.respawn_t=.001
	g._tick_respawn(DT)
	g._continue_here()
	check(a.current=="chefe" and a.music.playing,"T10.2 retomada de Guarda-Chuva")
	await dispose()
	await create_timer(1.2,true,false,true).timeout
	print("MVP63 ",checks," falhas ",errors)
	quit(int(errors!=0))
