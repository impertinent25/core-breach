extends RefCounted
## O bosque usa os mesmos atores, terreno e resolvedor de golpes do parque.
## O mapa tem progressão própria para nunca sobrescrever a partida do parque.
const NAMES:=["A ponte dos lençóis","O lago que imita","A mansão sonâmbula","O expresso de papel","A festa do escuro"]
const OPENING:=[
	["Lume","Sou Lume! Vi a sombra da Flor. Acenda a ponte!"],
	["Lume","O lago imita cada salto. Ouça os sinos!"],
	["Isis","O quarto saiu do lugar! Quem está rindo?"],
	["Lume","Este trem viaja entre a noite e o dia."],
	["Guarda-Chuva","Guardei as sombras. Elas têm medo de mim?"]
]
const WIDTHS:=[4060.0,3520.0,3550.0,4010.0,1030.0]
const SONGS:=["bosque_ponte","bosque_lago","bosque_casa","bosque_expresso","bosque_festa"]
const PHOTOS:=["Lume fez BU e se escondeu atrás de mim!","O eco espirrou duas vezes.","O relógio dormiu e perdeu a hora."]
const FLOOR:=150.0
const ART:=preload("res://scripts/bosque_arte.gd")
## Aviso de luta de cada capítulo, para a criança não ler sempre a mesma frase.
const FIGHT:=["Liberte os visitantes!","Acorde os dorminhocos!","Espante o susto deles!","Ajude os passageiros!","Chame todos para a festa!"]
var art:=ART.new()
func photo_count()->int:
	var total:=0
	for i in 3:
		if int(Save.data.bosque.retratos)&(1<<i):total+=1
	return total

var g
var active:=false
var chapter:=0
var width:=0.0
var gaps:=[Vector2(260,648),Vector2(1550,1938),Vector2(2840,3228)]
var age:=0.0
var props:Array[Dictionary]=[]
var tiles:Array[Dictionary]=[]
var risks:Array[Dictionary]=[]
var shade:=Vector2.INF
var friend:=Vector2.INF
var friend_node:Node2D
var friend_z:=26.0
var friend_altitude:=61.0
var friend_size:=33.0
var friend_yaw:=0.0
var friend_pose:=-1
var _flight_velocity:=Vector2.ZERO
var _pose_until:=0.0
var _from_x:=0.0
var _to_x:=0.0
var _leg_age:=0.0
var _leg_duration:=0.0
var _leg:=0
var _returning:=false
enum Flight { CROSS, EIGHT, DIVE, WEAVE, PEEK, SPIN, STARTLE }
var friend_move:=-1
var friend_gesture:=-1
var _moves:Array[int]=[]
var _flight_rng:=RandomNumberGenerator.new()
var quip:=""
var quip_time:=0.0
var next_quip:=6.0
var _quip_index:=[0,0,0,0,0]
const QUIPS:=[
	["Bu! Ops, era eu!","Lençol com cócegas!","Cadê meus pés?","Vento no laço!"],
	["Meu eco faz bu!","Peixe tem soluço?","Molhei meu bu!","Meu reflexo piscou!"],
	["A cama roncou!","O baú espirrou!","Bu de pijama!","O relógio bocejou!"],
	["Piuí! Ou buuí?","Cadê meu bilhete?","Janela ou nuvem?","Próxima parada... Bu!"],
	["Bu de festa!","Balão sem fio!","Meu laço dança!","Quem soprou a lua?"]
]
var echo:=Vector2.INF
var other:=false
var exposed:=false
var hug:=0.0
var hint:=""
var speaker:=""
var phrase:=""
var speech:=0.0
var ending:=false
var chosen:=0
var solved:=false
var wave_i:=0
var waves:Array=[]
var barrier:=INF
const Net := preload("res://scripts/rede.gd")
var net := Net.new()
var tarefas:=preload("res://scripts/bosque_tarefas.gd").new()
var checkpoint:=60.0
var left:=0.0
var next_risk:=0.0
var pair:=0
var record:Array[Vector2]=[]
var delay:=0.68
var trace:=0.0
var bell_time:=0.0
var pulse:=0.0
var together:=0.0
var last_light:=0.0
var strikes:=0
var exposed_for:=0.0
var finish_time:=0.0
var page:=0
var credits:=preload("res://scripts/creditos.gd").new()
var next_page:=false
var reunited:=false
var back:Node2D
var river:Node2D
var bank:Node2D
var front:Node2D

func start(game,id:int)->void:
	if active or game.mode!=0 or id<0 or id>=5 or (id>=int(Save.data.bosque.aberto) and not game.visiting):
		return
	g=game
	active=true
	g.hud.telas.screen=""
	g.cinema.discard()
	g.show_stage("jogo")
	g._set_mode(g.Mode.PLAY)
	g._restore_bag(Save.data.forest_run)
	g._recover_gear()
	g.props.clear()
	g.stars.clear()
	g.coins.clear()
	g.tasks.clear()
	g.goal.clear()
	for node in g.world.get_children():
		if node is Sprite2D or node is Polygon2D:
			node.hide()
	for node in g.get_children():
		if node!=g.world and node is Node2D:
			node.hide()
	back=Node2D.new()
	front=Node2D.new()
	back.z_index=0
	front.z_index=340
	g.world.add_child(back)
	g.world.add_child(front)
	# O espelho lê o céu e a vegetação antes de desenhar chão, atores e HUD.
	river=Node2D.new()
	bank=Node2D.new()
	back.add_child(river)
	back.add_child(bank)
	friend_node=Node2D.new()
	back.add_child(friend_node)
	friend_node.draw.connect(_draw_friend)
	art.setup(back,river,bank)
	back.draw.connect(_background)
	river.draw.connect(_reflection)
	bank.draw.connect(_bank)
	front.draw.connect(_overlay)
	enter(id)

func _background()->void:
	art.draw(back,self)

func _reflection()->void:
	art.reflection(river,self)

func _draw_friend()->void:
	art.draw_friend(friend_node,self)

func _bank()->void:
	art.bank(bank,self)

func _overlay()->void:
	art.overlay(front,self)
	if ending and not reunited:
		# A própria silhueta da Flor escapa do vidro e volta às patas dela.
		var body:Sprite2D=g.flor.body
		var size:=body.texture.get_size()/Vector2(body.hframes,body.vframes)
		var src:=Rect2(Vector2(body.frame_coords)*size,size)
		var k:=smoothstep(0,1.75,finish_time)
		var at:=Vector2(810,119).lerp(g.flor.position,k)-Vector2(0,19*sin(PI*k))
		var dst:=Rect2(at+body.position*Vector2(1,1-k*.87),size*body.scale*Vector2(1,1-k*.87))
		front.draw_texture_rect_region(body.texture,dst,src,Color("28173fcc"))

func say(who:String,line:String,seconds:=3.3)->void:
	speaker=who
	phrase=line
	speech=seconds

func _prop(kind:String,x:float,y:=FLOOR,w:=28.0)->Dictionary:
	var obj:={"kind":kind,"x":x,"y":y,"w":w,"on":false,"shake":false}
	props.append(obj)
	return obj

func _surface(x:float,w:float,top:float,on:bool)->Dictionary:
	var floor_tile:=Terrain.add("chao",x,2,top-12)
	floor_tile.w=w
	floor_tile.on=on
	return floor_tile

func _tile(x:float,top:float,moving:bool)->void:
	var p:=_surface(x,84,top,moving)
	Net.fit(p)
	tiles.append({"x":x,"y":FLOOR-top,"w":84.0,"on":moving,"base":x,"ground":p})

## Fileiras de moedas pelo caminho e por cima das peças de pular: dão o que fazer entre uma luta e outra
## e enchem o cofrinho da loja. Em chão firme ficam rentes; em arco pedem um pulo.
const TRAILS:=[
	[110,690,1010,1400,1990,2300,2700,3300,3600,3900],
	[130,450,700,1150,1500,2200,2500,3150],
	[130,700,1450,1950,2450,2950,3330],
	[130,640,1150,1850,2400,2950,3750],
	[150,430]]
const ARCS:=[[],[860,1650,2900],[],[900,2100,3250],[]]

func _coin_trails()->void:
	for d in g.coins:
		if is_instance_valid(d.node):d.node.queue_free()
	g.coins.clear()
	for x in TRAILS[chapter]:
		g.add_coins(x,26.0,6.0,5,16.0,0.0)
	for x in ARCS[chapter]:
		g.add_coins(x,26.0,20.0,6,13.0,26.0)
	if chapter==0:
		for tile in tiles:
			g.add_coins(tile.x+27.0,26.0,FLOOR-tile.y+14.0,3,15.0,5.0)

func _coin_step()->void:
	for d in g._sweep(g.coins,Vector2(8,8),10.0,14.0):
		g.earn(1)
		g.score+=30
		g.audio.sfx("moeda",0.08,g.COIN_DB)
		if g.fx.size()<g.FX_BUDGET:
			g._add_fx("fx_star",d["at"].x,d["at"].y,500,{"fps":8.0,"life":0.35,"vy":-40.0})

func clean()->void:
	g.dupla.cancel()
	g.hazards_off()
	g.items_off()
	for group in [g.shots,g.enemy_shots]:
		for shot in group:
			if is_instance_valid(shot.node):shot.node.queue_free()
			if is_instance_valid(shot.get("shadow")):shot.shadow.queue_free()
		group.clear()
	g.locked=false
	g.last_enemy=null
	for a:Actor in [g.player,g.flor]:
		a.plat=null
		a.height=0
		a.vy=0
		if a is Player:a.vel=Vector2.ZERO
		a.ground=0
		a.world_z=26
		a.set_state(Actor.State.IDLE,"idle")
	g.flor.guide=Vector2.INF
	g.flor.hunting=null
	g.flor.bite_target=null
	g.flor.moon=0
	g.flor.grow=1.0
	g.cancel_strong()
	g.percurso_flor=preload("res://scripts/percurso_flor.gd").new()
	Terrain.clear()

func enter(id:int)->void:
	clean()
	chapter=id
	age=0
	art.reset_poses()
	width=WIDTHS[id]
	solved=false
	other=false
	exposed=false
	ending=false
	exposed_for=0.0
	checkpoint=60
	net=Net.new()
	left=0
	phase_reset()
	g.mode_t=0
	g.cam_x=0
	g.cam_y=0
	g.clock=0
	g.flor.visible=true
	g.player.hp=g.player.max_hp
	g.player.world_x=60
	g.flor.world_x=25
	g.point=id
	g.wave=1+id
	g.hud.curtain=0.9
	g.banner_t=0
	g.go_timer=0
	g.audio.play_music(SONGS[id])
	g._view_all()
	props.clear()
	tiles.clear()
	risks.clear()
	record.clear()
	hint=""
	shade=Vector2.INF
	friend=Vector2.INF
	_leg=0
	_flight_rng.seed=1143+chapter*71+_quip_index[chapter]
	_moves.clear()
	friend_move=-1
	quip=""
	quip_time=0
	next_quip=6.0+.38*chapter
	echo=Vector2.INF
	wave_i=0
	pair=0
	next_risk=1.6
	match id:
		0:
			Terrain.base=-72
			var bank:=-40.0
			for j in gaps.size():
				var gap:Vector2=gaps[j]
				_surface(bank,gap.x-bank,0,true)
				_prop("lamp",gap.x-61)
				for i in 3:
					var top:float=[[13,30,12],[25,12,26],[10,27,42]][j][i]
					_tile(gap.x+32+i*126,top,false)
				bank=gap.y
			_surface(bank,width-bank+40,0,true)
			net.anchor=Terrain.under(60.,26.,0.)
			net.offset=60.-net.anchor.x
			waves=[[800,"mordeficha","bocejo"],[1130,"rodinha","pisca"],
				[2110,"rodaranha","caramelo"],[2460,"suspiro","mordeficha","bocejo"],
				[3420,"rodinha","mordeficha"],[3760,"caramelo","pirulito","pisca"]]
		1:
			for x in [240,322,965,1047,1770,1872,2710,2812]:
				_prop("bell",x)
			waves=[[570,"pisca","rodinha"],[1310,"mordeficha","caramelo","pirulito"],
				[2060,"bocejo","rodaranha"],[2360,"pisca","suspiro"],[3000,"caramelo","rodinha","mordeficha"]]
		2:
			for i in 6:
				var x:=260.0+i*504
				_tile(x-40,22+i%3*6,true)
				var item:=_prop(["chest","clock","bed","clock","bed","chest"][i],x,tiles[i].y,44)
				item.shake=true
				_prop(["bed","chest","clock","bed","clock","bed"][i],x+127,FLOOR,44).on=true
			waves=[[1150,"suspiro","mordeficha"],[2150,"bocejo","rodinha","pisca"],[3180,"pisca","rodaranha","caramelo"]]
		3:
			for x in [270,810,1310,1720,2280,2830,3400]:
				_prop("lever",x)
			waves=[[470,"mordeficha","suspiro"],[1010,"rodinha","caramelo"],[1520,"rodaranha","pisca"],
				[1980,"bocejo","pirulito"],[2530,"mordeficha","caramelo","pisca"],
				[3060,"suspiro","rodinha"],[3620,"pisca","pirulito","rodaranha"]]
		4:
			_prop("jar",810,FLOOR,40)
			_prop("lamp",751)
			_prop("lamp",948)
			waves=[[290,"mordeficha","pisca"],[560,"rodinha","caramelo"]]
	if chapter<3 and not (int(Save.data.bosque.retratos)&(1<<chapter)):
		_prop("photo",[1090,819,1090][id],95)
	_prop("gate",width-55,FLOOR,44)
	_coin_trails()
	tarefas.setup(id)
	g._store_forest_gear()
	Save.data.bosque.at=chapter
	Save.store()
	say(OPENING[id][0],OPENING[id][1])
	camera(0)
	update_nodes()

func phase_reset()->void:
	pulse=0
	together=0
	hug=0
	strikes=0
	bell_time=0
	trace=0
	delay=0.68

func on_attack()->void:
	if together>0:
		hug=1
		together=0
		pulse=0.36
		g.audio.sfx("energia")
		for e in g.enemies:
			if e.can_be_hit() and absf(e.world_x-g.player.world_x)<97:
				e.take_hit(g.player.world_x,2,120,90)
	elif g.player.move.get("charged",false) or g.player.anim=="howl":
		pulse=0.32

func before(dt:float)->void:
	age+=dt
	g.clock+=dt
	speech=maxf(0,speech-dt)
	hug=maxf(0,hug-dt)
	together=maxf(0,together-dt)
	pulse=maxf(0,pulse-dt)
	last_light=maxf(0,last_light-dt)
	# Mova o tecido antes de Terrain.carry. O desenho e os pés usam o mesmo passo.
	if chapter==0 and props[1].on:
		for i in range(3,6):
			var tile:=tiles[i]
			var x:float=tile.base+sin(age*1.7)*9
			tile.ground.dx=x-tile.x
			tile.ground.x=x
			tile.x=x
	elif chapter==2:
		for i in tiles.size():
			var tile:=tiles[i]
			var x:float=tile.base+sin(age*(1.25+i*.18)+i*2)*47
			tile.ground.dx=x-tile.x
			tile.ground.x=x
			tile.x=x
			props[i*2].x=x+42

func camera(dt:float)->void:
	var p:Player=g.player
	var target:=clampf(p.world_x-116,left,width-320)
	if g.locked:target=g.cam_x
	g.cam_x=move_toward(g.cam_x,target,dt*260)
	g.refresh_framing(width)
	var win:Window=g.get_window()
	var pixels:=win.get_stretch_transform().get_scale() if win.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS else Vector2.ONE
	g.world.transform=Transform2D(0.0,g._pixel_origin(Vector2(-g.cam_x,0),pixels))

func update_nodes()->void:
	art.sample_trails(self)
	friend_node.z_index=int(Actor.FRONT_Y-friend_z*Actor.DEPTH)
	# Na entrada a física pode avançar oito vezes antes da mesma imagem.
	# Amostrar todas as posições, mas desenhar apenas a última delas.
	if Engine.is_in_physics_frame():
		var frame:Signal=g.get_tree().process_frame
		if not frame.is_connected(_redraw):frame.connect(_redraw,CONNECT_ONE_SHOT)
	else:_redraw()

func _redraw()->void:
	if not is_instance_valid(back) or not back.is_inside_tree():return
	back.queue_redraw()
	river.queue_redraw()
	bank.queue_redraw()
	friend_node.queue_redraw()
	front.queue_redraw()

func _battle(kinds:Array)->void:
	g.locked=true
	for i in kinds.size():
		var x:float=g.cam_x+[246,284,218][i]
		var e:Enemy=g._add_enemy(kinds[i],x,[25,39,12][i])
		e.modulate=Color(0.85,0.94,1.0,0.94)
		e.invuln=0.40
		g._strip("fx_ring",x,e.feet_y(),e.z_index-1,10.0)
	g.audio.sfx("vento")

func _waves()->bool:
	if g.locked and not g.enemies.is_empty():
		hint=FIGHT[chapter]
		return true
	if g.locked:
		g.locked=false
		checkpoint=g.player.world_x
		g.player.hp=mini(g.player.max_hp,g.player.hp+3)
	if wave_i<waves.size() and g.player.world_x>=waves[wave_i][0]:
		_battle(waves[wave_i].slice(1))
		wave_i+=1
		return true
	return false

func _lit(obj:Dictionary)->bool:
	var p:Player=g.player
	var distance:=absf(p.world_x-obj.x)
	if pulse>0 and distance<115:return true
	if p.state==Actor.State.ATTACK and p.anim=="toss" and p.anim_t>0.1 and distance<56:return true
	return p.attack_active() and distance<maxf(48.0,p.move.get("reach",0)+16) and (distance<22 or (obj.x-p.world_x)*p.facing>=0)

func _success(obj:Dictionary)->void:
	obj.on=true
	g._stars(obj.x,obj.y-22,500,5)
	g.audio.sfx("estrela")
	if obj.kind!="photo":checkpoint=g.player.world_x

func _bridge(p:Player)->void:
	net.observe(g,p)
	if net.duration>0.:return
	if pair>=gaps.size():
		solved=true
		hint="Siga as pegadas"
		return
	var gap:Vector2=gaps[pair]
	var lamp:=props[pair]
	if not lamp.on:
		hint="Ataque a lanterna"
		barrier=gap.x-18
		if _lit(lamp):
			_success(lamp)
			hug=1
			checkpoint=gap.x-54
			last_light=1.8
			say("Flor",["Au! Os lençóis acordaram. Vamos pular!","Au! O varal está balançando!","Au! Um salto a mais no ar!"][pair])
	if lamp.on:
		for i in 3:
			var tile:=tiles[pair*3+i]
			tile.on=last_light<1.7-0.31*i
			tile.ground.on=tile.on
		hint="Pule nos lençóis!"
	if lamp.on and p.world_x>=gap.y+5 and p.ground==0 and p.height<=0 and p.plat!=null:
		checkpoint=gap.y+28
		pair+=1
		say(["Lume","Isis","Lume"][pair-1],["Eu tenho medo do escuro. Fica comigo?","Claro! É a sombra da Flor lá no vidro!","Eu vi quem a levou. Rápido, para o lago!"][pair-1])

func _lake(p:Player,dt:float)->void:
	record.append(Vector2(p.world_x,p.feet_y()-p.height))
	if record.size()>70:record.pop_front()
	echo=record[maxi(0,record.size()-1-roundi(delay*60))]
	if pair>=4:
		solved=true
		hint="Siga a luz"
		return
	var a:=props[pair*2]
	var b:=props[pair*2+1]
	var x:float=a.x
	barrier=b.x+41
	hint="Pule do sino até o próximo"
	if absf(echo.x-x)<31 and (echo.y<165 if pair<2 else echo.y<147 or trace>0):
		bell_time=0.85
	bell_time=maxf(0,bell_time-dt)
	a.on=bell_time>0
	if absf(p.world_x-x)<33 and p.height>4:trace=2.0
	trace=maxf(0,trace-dt)
	if absf(p.world_x-b.x)<26:
		if bell_time>0 and (trace>0 or p.height>3):
			a.on=true
			_success(b)
			pair+=1
			trace=0
			bell_time=0
			say("Lume",["Escutou? Um sino para cada um!","A sombra entrou na mansão!","Mais longe! Use o segundo pulo.","O eco voltou para casa!"][pair-1],2.6)
		elif trace==0 and p.height<=0:
			hint="Volte ao primeiro sino e pule"
			delay=0.95

func _house(p:Player)->void:
	if pair>=6:
		solved=true
		hint="Procure o trem"
		return
	var prop:=props[pair*2]
	barrier=prop.x+143
	hint="Pule no tapete e ataque!"
	if _lit(prop) and p.height+p.ground>=14 and (pair<3 or p.plat==tiles[pair].ground):
		_success(prop)
		prop.shake=false
		pair+=1
		say("Lume",["Achei! Era um casaco arrepiado.","O relógio soluçou!","Até a cama está sonhando!","Tic-tac! Eu ouvi duas vozes.","Tem duas sombras no travesseiro!","Uma sombra fugiu para o trem!"][pair-1],2.4)
		_battle([["mordeficha"],["rodinha"],["suspiro"],["rodaranha","pisca"],["bocejo","caramelo"],["pirulito","mordeficha"]][pair-1])

func _risk(x:float,w:float)->void:
	risks.append({"x":x,"w":w,"y":FLOOR,"t":0.0,"used":false})

func _danger(p:Player,dt:float)->void:
	for r in risks.duplicate():
		r.t+=dt/(1.48 if Settings.relaxed else 1.08)
		if r.t>=1.24:
			risks.erase(r)
		elif r.t>=1 and not r.used and p.can_be_hit() and p.height+p.ground<12 and absf(p.world_x-r.x)<r.w*0.5:
			r.used=true
			g._hurt_player(r.x,{"dmg":2,"knock":65.0,"lift":90.0,"sound":"batida"})

func _train(p:Player,dt:float)->void:
	next_risk-=dt
	if next_risk<=0 and not g.locked and not tarefas.busy(p):
		next_risk=3.9 if Settings.relaxed else 2.65
		_risk(p.world_x+42,64 if other else 43)
	if pair>=7:
		solved=true
		hint="Siga a sombra"
		return
	var lever:=props[pair]
	barrier=lever.x+66
	hint="Pule a sombra e bata na alavanca"
	if other:hint="Salte e bata na alavanca"
	if _lit(lever) and (not other or p.height>4 or pulse>0):
		_success(lever)
		other=not other
		pair+=1
		risks.clear()
		say("Flor","Au! O trem atravessou o espelho!" if other else "Au! Voltamos à luz!",2)

func _umbrella(p:Player,dt:float)->void:
	if solved:return
	if p.world_x<730 and not shade.is_finite():
		hint="Procure a sombra da Flor"
		return
	if not shade.is_finite():
		left=690
		shade=Vector2(855,FLOOR)
		checkpoint=732
		g.audio.play_boss()
		say("Guarda-Chuva","Fiz um cobertor de sombras pro Lume!")
	shade.y=FLOOR+sin(age*2)*3
	if exposed:
		hint="Bata no fecho!"
		exposed_for-=dt
		if _lit(props[0]):
			strikes+=1
			exposed=false
			hug=1
			risks.clear()
			g.audio.sfx("energia")
			g._stars(shade.x,shade.y-42,500,9)
			if strikes>=3:
				solved=true
				props[0].on=true
				say("Isis","Abraço de Luz! Tem lugar pra todos nós.")
				shade=Vector2.INF
				g.audio.play_music("area_achados")
			else:
				props[1].on=false
				props[2].on=false
				say("Lume","Eu só queria companhia!" if strikes==1 else "Devolve as sombras e vem brincar!",2.6)
				if strikes==2:_battle(["pisca"])
		elif exposed_for<=0:
			exposed=false
			props[1].on=false
			props[2].on=false
		return
	next_risk-=dt
	if next_risk<=0:
		next_risk=(3.8 if Settings.relaxed else 2.8)-strikes*0.32
		_risk(p.world_x,51)
		if strikes>=1:_risk(768 if p.world_x>841 else 932,42)
		if strikes>=2:_risk(850,39)
	hint="Acenda as duas lanternas"
	for lamp in [props[1],props[2]]:
		if not lamp.on and _lit(lamp):
			_success(lamp)
	if props[1].on and props[2].on:
		exposed=true
		exposed_for=8 if Settings.relaxed else 5
		risks.clear()
		pulse=0
		say("Lume","O fecho apareceu! Acerte o vidro!",1.8)

# Baralho privado para que um gesto não mude encontros ou recompensas.
func _next_move()->int:
	if _moves.is_empty():
		for i in Flight.size():
			_moves.insert(_flight_rng.randi_range(0,i),i)
		if _moves.back()==friend_move:
			_moves.push_front(_moves.pop_back())
	return _moves.pop_back()

# Duas poses com passagem pela intermediária na entrada e na saída.
func _gesture(row:int,u:float)->int:
	if u<=0 or u>=1:return -1
	return row+int(u>.26 and u<.74)

# O enquadramento só escolhe a próxima parada. Cada arco fica preso
# ao cenário, mesmo que a câmera ou a dupla invertam a marcha.
func _route(lo:float,span:float)->void:
	_from_x=friend.x
	_returning=friend.x<lo-48 or friend.x>lo+span+48
	var dest:float=[.77,.27,.63,.16,.84,.4][(_leg+2*chapter)%6]
	if absf(lo+span*dest-_from_x)<span*.22:
		dest=.82 if _from_x<lo+span*.5 else .18
	_to_x=lo+span*dest
	var distance:=absf(_to_x-_from_x)
	_leg_duration=clampf(distance/68,1.85,3.4)
	if not _returning:
		friend_move=_next_move()
		_leg_duration+=[.1,2.25,.58,.78,1.18,.42,.91][friend_move]
	_leg_age=0
	_leg+=1

func _fly(lo:float,span:float,dt:float)->void:
	if dt<=0:return
	if not friend.is_finite():
		friend=Vector2(lo+span*(.2+.045*chapter),76)
		friend_z=26
		friend_size=33
		friend_yaw=.8
		friend_pose=-1
		_pose_until=age
		_flight_velocity=Vector2.ZERO
		_route(lo,span)
	var last:=Vector2(friend.x,friend_z)
	_leg_age+=dt
	var pause:=_leg_age-_leg_duration
	var outside:=friend.x<lo-48 or friend.x>lo+span+48
	if outside and (_to_x<lo or _to_x>lo+span):
		_route(lo,span)
	elif pause>.62+.25*(_leg%3) and quip_time<=0:
		_route(lo,span)
	var u:=minf(1,_leg_age/_leg_duration)
	var phase:=age*(1.35+.08*chapter)+chapter*1.9
	var x:=lerpf(_from_x,_to_x,smoothstep(0,1,u))
	var z:=26+18*sin(phase)+4*sin(phase*2.31)
	var arc:=0.0
	var yaw:=INF
	var side:=signf(_to_x-_from_x)
	var envelope:=sin(PI*u)**2
	friend_gesture=-1
	if not _returning:
		match friend_move:
			Flight.EIGHT:
				# Duas alças que se cruzam no espaço X/Z.
				var loop:=smoothstep(.19,.81,u)*TAU
				var progress:=.5*(smoothstep(0,.21,u)+smoothstep(.79,1,u))
				x=lerpf(_from_x,_to_x,progress)+side*36*sin(loop)
				z=lerpf(z,26+19*sin(loop*2),smoothstep(0,.2,u)*smoothstep(0,.2,1-u))
				arc=5*(1-cos(loop))
			Flight.DIVE:
				arc=22*sin(TAU*(u+.24))*envelope
				z=lerpf(z,9,envelope)
			Flight.WEAVE:
				z=lerpf(z,26+21*sin(3*TAU*u),smoothstep(0,.16,u)*smoothstep(0,.16,1-u))
				arc=6*envelope*cos(3*TAU*u)
			Flight.PEEK:
				x=lerpf(_from_x,_to_x,.42*smoothstep(0,.34,u)+.58*smoothstep(.63,1,u))
				arc=-13*envelope
				friend_gesture=_gesture(0,(u-.24)/.46)
				if friend_gesture>=0:yaw=-side*.8
			Flight.SPIN:
				arc=12*envelope
				friend_gesture=_gesture(6,(u-.16)/.68)
				if friend_gesture>=0:yaw=wrapf(side*(2+8*smoothstep(.16,.84,u)),-4,4)
			Flight.STARTLE:
				var jump:=smoothstep(.32,.46,u)*smoothstep(.25,.57,1-u)
				x-=side*jump*24
				arc=jump*23
				friend_gesture=_gesture(2,(u-.25)/.45)
				if friend_gesture>=0:yaw=0
		if quip_time>0:
			friend_gesture=_gesture(4,(2.4-quip_time)/1.4)
			arc+=1.7*sin(quip_time*13)
	# Mantenha um retorno contínuo se o jogador atravessou várias telas.
	if _returning:
		x=_to_x
		if absf(x-last.x)>34:_leg_age=0
		else:
			x=lerpf(last.x,_to_x,1-exp(-dt*5.4))
			_leg_age=_leg_duration-minf(.6,absf(last.x-_to_x)/60)
			if absf(x-_to_x)<.5:_returning=false
	var next:=last.move_toward(Vector2(x,z),dt*182)
	var velocity:=(next-last)/dt
	var slowing:=_flight_velocity.length()-velocity.length()
	_flight_velocity=_flight_velocity.lerp(velocity,1-exp(-dt*14))
	if _flight_velocity.length()>5:
		friend_yaw=atan2(_flight_velocity.x,-_flight_velocity.y)*4/PI
	if is_finite(yaw):friend_yaw=yaw
	if u>.98:
		friend_yaw=0.0 if quip_time>0 else -signf(_to_x-_from_x)*1.1
	if age>=_pose_until:
		var pose:=-1
		if u<.98:
			if slowing>6 or u>.79:pose=1
			elif velocity.length()>30:pose=0
		if friend_pose!=pose:
			friend_pose=-1 if friend_pose>=0 else pose
			_pose_until=age+(.10 if friend_pose<0 else .18)
	friend_z=next.y
	var floor_y:=Actor.FRONT_Y-friend_z*Actor.DEPTH
	var lift:=72.0+arc+7*sin(phase*1.72)+6*sin(PI*u)+2*cos(age*3.6)
	var ty:=clampf(floor_y-lift,53,89 if chapter==0 else 100)
	friend=Vector2(next.x,lerpf(friend.y,ty,1-exp(-dt*10)))
	friend_altitude=floor_y-friend.y
	var size:=33+(26-friend_z)*.17
	if absf(size-friend_size)>.72:friend_size=roundf(size)

func _chat(dt:float)->void:
	quip_time=maxf(0,quip_time-dt)
	if speech>0 or hug>0 or together>0 or ending or not risks.is_empty() or g.locked or exposed:
		quip_time=0
		return
	if age<next_quip or _leg_age<_leg_duration:return
	var x:float=friend.x-g.cam_x-g.view_left
	if x<60 or x>g.view_right-g.view_left-60:return
	var i:int=_quip_index[chapter]
	quip=QUIPS[chapter][i]
	_quip_index[chapter]=(i+1)%QUIPS[chapter].size()
	quip_time=2.4
	next_quip=age+15+posmod(i*3+chapter,6)

func step(dt:float)->void:
	var p:Player=g.player
	_fly(g.cam_x+g.view_left,g.view_right-g.view_left,dt)
	_chat(dt)
	barrier=width-20
	if p.dead or p.gone:return
	_coin_step()
	if chapter==0:_bridge(p)
	_danger(p,dt)
	var fighting:=_waves()
	if not fighting:
		match chapter:
			1:_lake(p,dt)
			2:_house(p)
			3:_train(p,dt)
			4:_umbrella(p,dt)
	elif chapter==0:
		hint=FIGHT[chapter]
	if not fighting:tarefas.step(self,p,dt)
	barrier=minf(barrier,tarefas.barrier())
	p.world_x=minf(p.world_x,barrier)
	for obj in props:
		if obj.kind=="photo" and not obj.on and absf(p.world_x-obj.x)<18 and p.ground+p.height>25:
			_success(obj)
			Save.data.bosque.retratos|=1<<chapter
			say("Lume",PHOTOS[chapter])
			Save.store()
	var gate:=props.back() as Dictionary
	gate.on=solved and not g.locked and wave_i==waves.size() and tarefas.done()
	if gate.on:
		hint="Portal para " + ["o Lago","a Mansão","o Expresso","a Festa"][chapter] if chapter<4 else "Entre no portal"
		if p.world_x>=gate.x-14 and p.height<=0 and not g.amizade.active and not g.dupla.active:
			_finish()

func _finish()->void:
	g.flor.get_node("VidaFlor").comemorar(10+chapter)
	var progress:Dictionary=Save.data.bosque
	if progress.aberto==chapter+1 and (chapter<4 or progress.vitorias==0):
		g.earn(35)
	progress.aberto=mini(5,maxi(progress.aberto,chapter+2))
	if chapter<4:
		enter(chapter+1)
	else:
		Save.data.forest_run={}
		progress.vitorias+=1
		ending=true
		g.banner_t=0
		g.hud.curtain=0
		g.duo.restore(g)
		g.idle_two(0)
		g.player.play("win")
		g.player.facing=-1
		g.flor.facing=1
		g.audio.sfx("estrela")
		g.flor.play("happy")
		hug=1
		Save.store()

func goodbye(dt:float,pad:Dictionary)->void:
	finish_time+=dt
	age+=dt
	g.player.anim_t+=dt
	g.flor.anim_t+=dt
	g.player.world_x=move_toward(g.player.world_x,901,dt*86)
	g.flor.world_x=move_toward(g.flor.world_x,864,dt*86)
	for actor:Actor in [g.player,g.flor]:
		actor.world_z=move_toward(actor.world_z,26,dt*50)
		actor.height=move_toward(actor.height,0,dt*65)
	var rise:=smoothstep(0,1.75,finish_time)
	var farewell:=Vector2(819+rise*16,116-sin(age*2)*4)
	friend=friend.move_toward(farewell,dt*170) if friend.is_finite() else farewell
	friend_z=move_toward(friend_z,26,dt*40)
	friend_altitude=Actor.FRONT_Y-friend_z*Actor.DEPTH-friend.y
	friend_size=33
	friend_pose=-1
	friend_gesture=-1
	if not reunited and rise>=1:
		reunited=true
		g.audio.sfx("energia")
		g._stars(g.flor.world_x,148,500,9)
	hug=1-fposmod(age*.52,1)
	g._tick_fx(dt)
	g._view_all()
	update_nodes()
	if finish_time>1.85 and (next_page or pad.get("attack",false) or pad.get("jump",false)):
		if page<2:
			page+=1
			g.audio.sfx("menu")
	next_page=false

func _bubble(h)->void:
	if quip_time<=0 or speech>0 or not risks.is_empty() or g.locked or hug>0 or together>0:return
	var scale:float=Sheets.PX*g.view_ratio
	var screen:Vector2=(friend-Vector2(g.cam_x+g.view_left,g.view_top))*scale
	var w:=PixelFont.width(quip)+14
	var x:=roundf(screen.x)
	var head:=roundf(screen.y-friend_size*.8*scale)
	if x<70 or x>410:return
	# A borda lateral evita que o balão salte entre cima e baixo durante o voo.
	var side:=1 if x<240 else -1
	var bx:=x+side*31-(w if side<0 else 0)
	var by:=clampf(head-7,49,90)
	if bx<115:by=maxf(81,by)
	var box:=Rect2(bx,by,w,20)
	var tip:=Vector2(x+side*25,by+10)
	for actor:Actor in [g.player,g.flor]:
		var feet:Vector2=(actor.position-Vector2(g.cam_x+g.view_left,g.view_top))*scale
		if box.intersects(Rect2(feet-Vector2(33,92),Vector2(66,97))):return
	Moldura.panel(h,box,Color("251d42"),Color("94f5dd"),.95)
	var base:=tip.clamp(box.position+Vector2.ONE*2,box.end-Vector2.ONE*2)
	h.draw_line(base,tip,Color("94f5dd"),3)
	PixelFont.draw(h,box.position+Vector2(7,5),quip,Hud.CREAM)

func status(h)->void:
	if ending and page==2:
		credits.draw(h,g)
		return
	if ending:
		Moldura.panel(h,Rect2(62,9,356,81),Color("282049"),Hud.GOLD)
		PixelFont.centered(h,19,"A SOMBRA VOLTOU!" if page==0 else "UM BU DE LUZ",Hud.GOLD,2)
		PixelFont.centered(h,47,"A sombra pousou nas patas de Flor." if page==0 else "Lume deu um bu baixinho e brilhou.",Hud.CREAM)
		PixelFont.centered(h,65,"E abanou o rabo primeiro!" if page==0 else "O Guarda-Chuva ganhou um abraço.",Hud.CREAM)
		if finish_time>1.85:
			var prompt:String="Toque" if h.touch_hints() else g.label("attack")
			Moldura.panel(h,Rect2(136,230,208,26),Color("282049"),Hud.GOLD)
			PixelFont.centered(h,238,prompt+("  Continuar" if page==0 else "  Ver créditos"),Hud.GOLD)
		return
	if speech>0:
		Moldura.panel(h,Rect2(145,5,329,37),Color("251d42"),Color("ba9ee0"),0.94)
		PixelFont.draw(h,Vector2(154,10),speaker,Hud.GOLD)
		PixelFont.draw(h,Vector2(154,24),phrase,Hud.CREAM)
	elif chapter==4 and shade.is_finite():
		Moldura.panel(h,Rect2(205,7,207,24),Color("251d42"),Hud.GOLD)
		PixelFont.draw(h,Vector2(214,14),"Guarda-Chuva   %d / 3"%strikes,Hud.CREAM)
	elif age<10:
		PixelFont.draw(h,Vector2(181,15),NAMES[chapter],Hud.GOLD)
	_bubble(h)
	var caption:=hint
	if together>0:
		caption="Ataque agora!" if h.touch_hints() else "%s  Abraço de Luz"%g.label("attack")
	elif hug>0 and pulse>0:
		caption="Abraço de Luz!"
	elif g.locked and wave_i==1 and age<20:
		caption="Troque e ataque!" if h.touch_hints() else "%s + %s  Abraço de Luz"%[("R3" if g.using_pad else "G"),g.label("attack")]
	if not caption.is_empty():
		var w:=PixelFont.width(caption)+16
		Moldura.panel(h,Rect2(240-w/2,237,w,22),Color("221c40"),Color("9adfc7"),0.90)
		PixelFont.centered(h,243,caption,Hud.CREAM)
