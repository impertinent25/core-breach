extends "res://tests/arena_v010.gd"
## Ensaios sem ajudantes para isolar a colisão de cada chefe.
var avoid := false
var checked := 0
var shots := 0
var jumped := false

func expect(value:bool,what:String) -> void:
	checked+=1
	if not value:
		failures+=1
		print("FALHA ",row," ",what)

func pad() -> Dictionary:
	var packet := {"dir":Vector2.ZERO}
	if not avoid or g.segunda.style<0:
		return packet
	var t:float=g.segunda.time
	if t< -0.64:
		return packet
	if row==0 and p.world_z<45:
		packet.dir=Vector2(0,1)
	elif row in [1,2] and p.world_x<g.segunda.aim.x+27:
		packet.dir=Vector2.RIGHT
	elif row==3 and not jumped and t>0.15:
		packet.jump=true
		jumped=true
	packet.jump_held=jumped
	return packet

func paint() -> void:
	var tone:Color=g.segunda.COLORS[row]
	Moldura.panel(card,Rect2(12,8,456,41),Moldura.NIGHT,tone)
	PixelFont.draw(card,Vector2(23,14),"ARENA DE TESTE   /   FASE 2",tone)
	PixelFont.draw(card,Vector2(23,30),e.display_name(),Hud.CREAM)
	var move_name:String=g.segunda.NAMES[row]
	PixelFont.draw(card,Vector2(455-PixelFont.width(move_name),30),move_name,tone)
	var text:String=g.segunda.TIPS[row]
	if e.state==Actor.State.STUN:
		text="GUARDA ABERTA   /   ATAQUE!"
	Moldura.panel(card,Rect2(83,53,314,20),Moldura.NIGHT,tone)
	PixelFont.centered(card,57,text,Hud.CREAM)

func rehearse(index:int,dodge:bool,easy:bool) -> void:
	row=index
	kind="martelo"
	take=COMBOS[0]
	sequence=""
	setup()
	Settings.relaxed=easy
	Settings.still_camera=easy
	e.free()
	g.enemies.clear()
	p.world_x=130
	p.world_z=24
	p.sync_view()
	p.invuln=0
	g.flor.world_x=85
	g.flor.world_z=28
	g.flor.sync_view()
	e=g._add_enemy(Stage.BOSSES[row],245,24)
	e.facing=-1
	e.sync_view()
	avoid=dodge
	jumped=false
	var health:=p.hp
	var mid=g.segunda
	e.take_hit(p.world_x,ceili(e.max_hp/3.0),0,0)
	expect(e.phase==1 and e.phase_t>0 and mid.style==-1,"fase 2")
	for extra in g.enemies.duplicate():
		if extra!=e:
			g.enemies.erase(extra)
			extra.free()
	var announced:=false
	var released:=false
	var tired:=false
	var wait:=0
	for tick in 336:
		frame=tick
		g._physics_process(1.0/60)
		if mid.style>=0:
			if not announced:
				announced=true
				expect(mid.style==row and mid.warning>=(1.34 if easy else 1.0),"alerta")
				var saved:float=mid.time
				paused=true
				mid.step(0.3)
				paused=false
				expect(saved==mid.time,"pausa")
			if mid.time<0:
				wait+=1
				expect(p.hp==health,"dano prematuro")
			elif not released:
				print("DISPARO ",row," quadro=",shots)
				released=true
		if e.state==Actor.State.STUN:
			tired=true
		if film and tick>=68 and tick%2==0:
			card.queue_redraw()
			await process_frame
			shots+=1
		if tired and e.stun_t<1.17:
			break
	expect(wait>=60 and released and tired and not mid.visible,"ciclo")
	expect(health-p.hp==(0 if dodge else (1 if easy else 2)),"perda "+str(health-p.hp))
	if not film:
		e.set_state(Actor.State.IDLE,"idle")
		e.casting=1
		mid.start(e)
		e.phase=2
		mid.step(0.1)
		expect(mid.style==-1,"mudança de fase")
		e.phase=1
		e.casting=1
		mid.start(e)
		g._set_mode(g.Mode.TALK)
		expect(not mid.visible and e.casting==0,"troca de cena")
	print("CHEFE ",index," leve=",easy," defesa=",dodge," dano=",health-p.hp)
	g.queue_free()
	if not film:
		await process_frame

func run() -> void:
	for i in 4:
		await rehearse(i,true,false)
		if not film:
			await rehearse(i,false,false)
			await rehearse(i,true,true)
			await rehearse(i,false,true)
	print("FASE2 ",checked," erros=",failures)
	quit(failures)
