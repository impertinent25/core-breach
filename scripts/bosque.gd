extends RefCounted
## O bosque usa os mesmos atores, terreno e resolvedor de golpes do parque.
## O mapa tem progressão própria para nunca sobrescrever a partida do parque.
const NAMES:=["A ponte dos lençóis","O lago que imita","A mansão sonâmbula","O expresso de papel","A festa do escuro"]
const OPENING:=[
	["Isis","Cadê sua sombra, Flor? Olha as pegadas!"],
	["Lume","O lago imita cada salto. Ouça os sinos!"],
	["Isis","O quarto saiu do lugar! Quem está rindo?"],
	["Lume","Este trem viaja entre a noite e o dia."],
	["Guarda-Chuva","Guardei as sombras. Elas têm medo de mim?"]
]
const WIDTHS:=[4060.0,3520.0,3550.0,4010.0,1030.0]
const SONGS:=["area_achados","area2_calda","area3_espelhos","musica_final","area4_torre"]
const PHOTOS:=["Lume fez BU e se escondeu atrás de mim!","O eco espirrou duas vezes.","O relógio dormiu e perdeu a hora."]
const FLOOR:=150.0
const ART:=preload("res://scripts/bosque_arte.gd")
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
var next_page:=false
var reunited:=false
var back:Node2D
var front:Node2D

func start(game,id:int)->void:
	if active or game.mode!=0 or id<0 or id>=int(Save.data.bosque.aberto):
		return
	g=game
	active=true
	g.hud.telas.screen=""
	g.cinema.discard()
	g.show_stage("jogo")
	g._set_mode(g.Mode.PLAY)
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
	back.draw.connect(_background)
	front.draw.connect(_overlay)
	enter(id)

func _background()->void:
	art.draw(back,self)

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
	tiles.append({"x":x,"y":FLOOR-top,"w":84.0,"on":moving,"base":x,"ground":p})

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
			waves=[[3180,"pisca","rodaranha","caramelo"]]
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
			waves=[[290,"mordeficha","pisca"]]
	if chapter<3 and not (int(Save.data.bosque.retratos)&(1<<chapter)):
		_prop("photo",[1090,819,1090][id],95)
	_prop("gate",width-55,FLOOR,44)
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
	if chapter==2:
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
	g.refresh_framing()
	g.world.position=Vector2(-g.cam_x,0)

func update_nodes()->void:
	art.sample_trails(self)
	back.queue_redraw()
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
		hint="Liberte os visitantes!"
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
			if pair==1:
				var x:float=tile.base+sin(age*1.7)*9
				tile.ground.dx=x-tile.x
				tile.ground.x=x
				tile.x=x
		hint="Pule nos lençóis!"
	if p.world_x>=gap.y+5 and p.ground>=0:
		checkpoint=gap.y+28
		pair+=1
		say(["Lume","Isis","Lume"][pair-1],["Eu tenho medo do escuro. Fica comigo?","Claro! É a sombra da Flor lá no vidro!","Eu vi quem a levou. Rápido, para o lago!"][pair-1])
	if p.ground+p.height< -15:
		p.world_x=checkpoint
		g.cam_x=maxf(0,checkpoint-116)
		p.ground=0
		p.height=8
		p.vy=142
		p.vel=Vector2.ZERO
		p.plat=null
		p.set_state(Actor.State.JUMP,"jump")
		p.air_used=false
		g.audio.sfx("pouso")
		say("Lume","A rede fez cócegas! Tente de novo.",2)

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
	if next_risk<=0 and not g.locked:
		next_risk=3.9 if Settings.relaxed else 2.65
		_risk(p.world_x+42,64 if other else 43)
	if pair>=7:
		solved=true
		hint="Siga a sombra"
		return
	var lever:=props[pair]
	barrier=lever.x+66
	hint="Pule o X e bata na alavanca"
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

func step(dt:float)->void:
	var p:Player=g.player
	friend=Vector2(p.world_x-30,p.feet_y()-61+3*sin(age*3))
	barrier=width-20
	if p.dead or p.gone:return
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
		hint="Liberte os visitantes!"
	p.world_x=minf(p.world_x,barrier)
	for obj in props:
		if obj.kind=="photo" and not obj.on and absf(p.world_x-obj.x)<18 and p.ground+p.height>25:
			_success(obj)
			Save.data.bosque.retratos|=1<<chapter
			say("Lume",PHOTOS[chapter])
			Save.store()
	var gate:=props.back() as Dictionary
	gate.on=solved and not g.locked and wave_i==waves.size()
	if gate.on:
		hint="Entre no portal"
		if p.world_x>=gate.x-14 and p.height<=0 and not g.amizade.active and not g.dupla.active:
			_finish()

func _finish()->void:
	var progress:Dictionary=Save.data.bosque
	if progress.aberto==chapter+1 and (chapter<4 or progress.vitorias==0):
		g.earn(35)
	progress.aberto=mini(5,maxi(progress.aberto,chapter+2))
	if chapter<4:
		enter(chapter+1)
	else:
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
	friend=Vector2(819+rise*16,116-sin(age*2)*4)
	if not reunited and rise>=1:
		reunited=true
		g.audio.sfx("energia")
		g._stars(g.flor.world_x,148,500,9)
	hug=1-fposmod(age*.52,1)
	g._tick_fx(dt)
	g._view_all()
	update_nodes()
	if finish_time>1.85 and (next_page or pad.get("attack",false) or pad.get("jump",false)):
		if page==0:
			page=1
			g.audio.sfx("menu")
		else:
			g.back_to_menu()
	next_page=false

func status(h)->void:
	if ending:
		Moldura.panel(h,Rect2(62,9,356,81),Color("282049"),Hud.GOLD)
		PixelFont.centered(h,19,"A SOMBRA VOLTOU!" if page==0 else "UM BU DE LUZ",Hud.GOLD,2)
		PixelFont.centered(h,47,"A sombra pousou nas patas de Flor." if page==0 else "Lume deu um bu baixinho e brilhou.",Hud.CREAM)
		PixelFont.centered(h,65,"E abanou o rabo primeiro!" if page==0 else "O Guarda-Chuva ganhou um abraço.",Hud.CREAM)
		if finish_time>1.85:
			var prompt:String="Toque" if h.touch_hints() else g.label("attack")
			Moldura.panel(h,Rect2(136,230,208,26),Color("282049"),Hud.GOLD)
			PixelFont.centered(h,238,prompt+("  Continuar" if page==0 else "  Voltar ao menu"),Hud.GOLD)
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
