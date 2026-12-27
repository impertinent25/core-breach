extends RefCounted
## O relógio do jogo para enquanto a trilha usa um relógio próprio.
## O checkpoint já foi gravado por _tick_save. Não reabrir a fase ao sair.
const BADGE:=Rect2(166,236,148,29)
var sign_at:=Vector2.ZERO
var route:=-1
var door_route:=-1
var from_play:=false
var match_open:=false
var selected:=1
var answer:=0
var hint:=false
var delay:=0.0
var leaving:=false

func safe(g)->bool:
	if g.mode!=2 or g.point<0 or g.get_tree().paused or g.locked or g.banner_t>0 or g.cinema.visible:
		return false
	if not g.enemies.is_empty() or not g.hazards.is_empty() or not g.enemy_shots.is_empty():
		return false
	if g.trilho.active or g.poco.flying or g.espelho.busy() or g.torre.busy() or g.coracao.busy() or g.trem.active():
		return false
	var p:Player=g.player
	return not (p.dead or p.gone or p.charging or p.riding or p.dodge_t>0 or p.height>0) and p.state in [Actor.State.IDLE,Actor.State.WALK]

func offer()->int:
	return route if route>=0 else door_route

func refresh(g)->void:
	route=-1
	door_route=-1
	if not safe(g):
		return
	# Acesso ao trecho atual e às passagens anteriores sem janela segura.
	for i in range(mini(g.point,Save.data.places-1),-1,-1):
		for j in 3:
			if i*3+j not in Save.data.luzes:
				route=i
				break
		if route>=0:
			break
	if route<0:
		for i in range(mini(g.point,Save.data.places-1),-1,-1):
			if not g.trilhas.chapters.complete(i/2):
				door_route=i
				break
	if offer()<0:
		return
	var foot:Vector2=(g.get_global_transform()*Vector2(g.player.world_x-g.cam_x,g.player.feet_y()+g.cam_y)).round()
	sign_at=Vector2(clampf(foot.x+(66 if foot.x<=250 else -66),128,308),clampf(foot.y-10,139,208)) if g.hud._mobile() else Vector2(clampf(foot.x+(66 if foot.x<=330 else -66),110,362),clampf(foot.y-10,106,208))

func badge(h)->Rect2:
	return Rect2(145,236,148,29) if h._mobile() else BADGE

func field(g,e:InputEvent)->bool:
	if offer()<0 or e.device==InputEvent.DEVICE_ID_EMULATION or not e.is_pressed() or e.is_echo():
		return false
	if e is InputEventKey:
		if e.keycode!=KEY_G and e.physical_keycode!=KEY_G:
			return false
	elif e is InputEventJoypadButton:
		if e.button_index!=JOY_BUTTON_RIGHT_STICK or JOY_BUTTON_RIGHT_STICK in Settings.pad.values():
			return false
	elif (e is InputEventScreenTouch and not e.canceled) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
		if not badge(g.hud).has_point(e.position) and e.position.distance_to(sign_at)>19:
			return false
	else:
		return false
	if not safe(g):
		return false
	g.trilhas.open(g,offer())
	if not g.trilhas.active:
		return false
	g.cancel_strong()
	if g.has_meta("touch_ui"):
		g.get_meta("touch_ui")._clear()
	from_play=true
	route=-1
	door_route=-1
	g.get_tree().paused=true
	return true

func reset(g)->void:
	if from_play:
		g.get_tree().paused=false
	from_play=false
	match_open=false
	leaving=false
	delay=0

func gate(z)->void:
	if from_play and (z.dots&4)==0:
		match_open=true
		hint=false
		selected=1
		answer=posmod(z.place+2,3)
		z.keys.clear()
		z.jump=false
		z.moving=false

func wait_for_input(g,dt:float)->bool:
	if match_open:
		return true
	if delay>0:
		delay=maxf(0,delay-dt)
		if leaving and delay==0:
			g.trilhas.close(g)
		return true
	return false

func chest()->void:
	if from_play:
		leaving=true
		delay=1.4

static func card(i:int)->Rect2:
	return Rect2(145+i*66,124,58,46)

func choose(g,e:InputEvent)->bool:
	if not match_open:
		return delay>0
	if not e.is_pressed() or e.is_echo():
		return true
	if e.is_action_pressed("move_left") or e.is_action_pressed("move_right"):
		selected=posmod(selected+(-1 if e.is_action_pressed("move_left") else 1),3)
		g.audio.sfx("menu")
		return true
	if e is InputEventJoypadMotion:
		return true
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if g.trilhas.PASS.has_point(e.position):
			g.trilhas.close(g)
			return true
		var hit:=false
		for i in 3:
			if card(i).has_point(e.position):
				selected=i
				hit=true
		if not hit:
			return true
	elif not (e.is_action_pressed("attack") or e.is_action_pressed("jump")):
		return true
	if selected==answer:
		match_open=false
		delay=0.18
		g.audio.sfx("estrela")
	else:
		hint=true
		g.audio.sfx("menu")
	return true

static func paw(h,c:Vector2,ink:Color)->void:
	var a:=c.round()
	for p in [Vector2(-10,-4),Vector2(-5,-9),Vector2(1,-9),Vector2(6,-4)]:
		h.draw_rect(Rect2(a+p,Vector2(4,5)),ink)
	for p in [Rect2(-4,0,8,9),Rect2(-7,3,14,5)]:
		h.draw_rect(Rect2(a+p.position,p.size),ink)

func prompt(h,g)->void:
	if offer()<0 or not safe(g):
		return
	var c:=sign_at
	Moldura.panel(h,Rect2(c-Vector2(15,14),Vector2(30,28)),Moldura.NIGHT,Hud.TEAL)
	paw(h,c,Hud.GOLD)
	var b:=badge(h)
	Moldura.panel(h,b,Moldura.NIGHT,Hud.TEAL)
	var label:="G" if not g.using_pad else "R3"
	if h._mobile() or (g.using_pad and JOY_BUTTON_RIGHT_STICK in Settings.pad.values()):
		label="Toque"
	Moldura.key(h,b.position+Vector2(9,6),label,label=="R3")
	g.trilhas._mid(h,int(b.position.x)+92,245,"Faro da Flor  %02d"%(offer()+1),Hud.CREAM)

func overlay(h,g)->void:
	if leaving:
		Moldura.panel(h,Rect2(131,43,218,26),Moldura.NIGHT,Hud.GOLD)
		g.trilhas._mid(h,240,51,"Baú aberto! Voltando à fase...")
	if not match_open:
		return
	h.draw_rect(Rect2(0,29,480,241),Color("160b33ae"))
	Moldura.panel(h,Rect2(107,58,266,150),Moldura.NIGHT,Hud.TEAL)
	g.trilhas._mid(h,240,70,"Qual marca a Flor deixou?",Hud.CREAM)
	paw(h,Vector2(240,101),Hud.GOLD)
	for i in 3:
		var r:=card(i)
		Moldura.panel(h,r,Color("72477f") if selected==i else Color("382955"),Hud.GOLD if selected==i else Hud.TEAL)
		if i==answer:
			paw(h,r.get_center(),Hud.GOLD)
		else:
			Moldura.sign(h,"coracao" if i==(answer+1)%3 else "estrela",r.get_center())
	var tip:String="Procure os quatro dedinhos!" if hint else "Escolha com as setas e pule para confirmar"
	if not hint and h._mobile():
		tip="Toque na marca igual"
	g.trilhas._mid(h,240,183,tip,Hud.GOLD if hint else Hud.CREAM)
