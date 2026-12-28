extends RefCounted
## A lição observa o resultado de uma ação. Nunca injeta controles na partida.
const TEXT := {
	"toy":"Use o brinquedo", "move":"Ande para a direita", "jump":"Pule por cima", "attack":"Ataque de perto",
	"strong":"Segure e solte na estrela", "arsenal":"Troque de arma",
	"leader":"Troque com a Flor", "echo":"Pule entre os sinos com o eco"
}
var learned:={}
var focus:=""
var remaining:=0.0
var rest:=0.0
var misses:={}
var offered:={}
var demo:=0.0
var box:=Rect2()
var skip:=Rect2()
var exposed:=false
var last_slot:=-1
var previous_weapon:=""
var held_toy:=""
var previous_uses:=0
var before_release:=false
var attempt:=0.0
var was_at_bell:=false

func _key(g)->String:
	var touch:bool=g.hud.touch_hints()
	match focus:
		"move":return "Arraste" if touch else ("Direcional" if g.using_pad else "D")
		"leader":return "Trocar" if touch else ("R3" if g.using_pad else "G")
		"arsenal":return "Arma" if touch else ("L3" if g.using_pad else "R")
	return "" if touch else g.label("jump" if focus=="echo" else focus)

func _close()->void:
	focus=""
	remaining=0
	demo=0
	attempt=0
	exposed=false
	rest=1.1

func _mark(which:String)->void:
	if learned.has(which):return
	learned[which]=true
	if which==focus:_close()

func _miss(which:String)->void:
	if which!=focus or offered.has(which):return
	misses[which]=int(misses.get(which,0))+1
	if misses[which]>=2:
		demo=3.2
		offered[which]=true
		remaining=4.0

func _observe(g,dt:float)->void:
	var p:Player=g.player
	if p.state==Actor.State.WALK or (absf(p.vel.x)>1 and p.state==Actor.State.IDLE):_mark("move")
	if p.height>0 and p.state==Actor.State.JUMP:_mark("jump")
	if p.state==Actor.State.ATTACK:
		if p.move.get("power",0.0)>=0.999:_mark("strong")
		elif not p.move.has("charged"):_mark("attack")
	if before_release and not p.charging and not learned.has("strong"):_miss("strong")
	before_release=p.charging
	if p.flor_livre:_mark("leader")
	if not held_toy.is_empty() and p.toy_in_use==held_toy and (p.toy!=held_toy or p.toy_uses<previous_uses):
		_mark("toy")
	held_toy="" if p.armed() else p.toy
	previous_uses=p.toy_uses
	var weapon:String=g.hud.gear.current(p)
	if weapon!=previous_weapon and g.hud.gear.flash>0 and not previous_weapon.is_empty():_mark("arsenal")
	previous_weapon=weapon
	var b=g.bosque
	if b.active and b.chapter==1:
		if b.pair>0:_mark("echo")
		elif b.props.size()>1:
			var second:bool=absf(p.world_x-b.props[1].x)<26 and p.height<=0
			if second and not was_at_bell:_miss("echo")
			was_at_bell=second
	if focus.is_empty():return
	if attempt>0:
		attempt-=dt
		if attempt<=0:_miss(focus)
	elif focus in ["jump","attack","move"] and Input.is_action_just_pressed("move_right" if focus=="move" else focus):
		attempt=0.48
	elif focus not in ["strong","echo"] and (Input.is_action_just_pressed("strong") or (focus!="attack" and Input.is_action_just_pressed("attack"))):
		_miss(focus)

func _next(g)->String:
	var b=g.bosque
	if b.active:
		if b.chapter==1 and b.pair==0 and not g.locked and not learned.has("echo"):return "echo"
		if g.locked and not learned.has("leader") and g.duo.available(g):return "leader"
		return ""
	if not learned.has("toy") and not held_toy.is_empty() and previous_uses>0 and not g.player.is_flor() and (not g.locked or learned.has("attack")):
		return "toy"
	if g.point>1:
		if not g.locked and not learned.has("arsenal") and g.hud.gear.allowed(g) and g.hud.gear.has_other(g.player):return "arsenal"
		return ""
	if g.locked:
		if not learned.has("attack"):return "attack"
		if not learned.has("strong"):return "strong"
		return ""
	if not learned.has("move"):return "move"
	if not learned.has("jump"):return "jump"
	if not learned.has("arsenal") and g.hud.gear.allowed(g) and g.hud.gear.has_other(g.player):return "arsenal"
	if not learned.has("leader") and g.duo.available(g) and (g.point>0 or learned.has("attack")):return "leader"
	if not learned.has("strong") and learned.has("attack"):return "strong"
	return ""

func tick(g,dt:float,urgent:bool)->void:
	exposed=false
	if last_slot!=Settings.slot:
		last_slot=Settings.slot
		learned.clear()
		offered.clear()
		misses.clear()
		previous_weapon=""
		held_toy=""
		previous_uses=0
		_close()
	if g.mode!=2 or g.cinema.visible or g.get_tree().paused or g.bosque.ending:return
	_observe(g,dt)
	if not Settings.attack_tips or urgent or g.player.gone or g.player.dead or g.player.riding:return
	if g.hud.curtain>0 or g.banner_t>0 or g.missoes.timer>0 or g.amizade.active or g.hud.gear.flash>0:return
	if g.bosque.active and (g.bosque.speech>0 or g.bosque.quip_time>0 or g.bosque.together>0):return
	if not g.bosque.active and (g.arena.state!="idle" or not g.goal.is_empty()):return
	if g.bosque.active and g.bosque.chapter!=1 and not g.locked:
		if not focus.is_empty():_close()
		return
	if rest>0:
		rest-=dt
		return
	var target:=_next(g)
	if not focus.is_empty() and target!=focus:
		_close()
		return
	if focus.is_empty():
		if target.is_empty():return
		focus=target
		remaining=4.2
	if g.hud._high():return
	var keyspace:=maxf(24,PixelFont.width(_key(g))+16)
	var w:=keyspace+PixelFont.width(TEXT[focus])+62+(49 if demo>0 else 0)
	box=Rect2(roundf(240-w/2),48,w,27)
	var foot:Vector2=g.player.get_global_transform_with_canvas().origin
	if Rect2(foot-Vector2(39,86),Vector2(78,90)).intersects(box):return
	for e:Enemy in g.enemies:
		if not e.dead and Rect2(e.get_global_transform_with_canvas().origin-Vector2(34,82),Vector2(68,82)).intersects(box):return
	skip=Rect2(box.end.x-48,box.position.y,48,27)
	exposed=true
	remaining-=dt
	demo=maxf(0,demo-dt)
	if remaining<=0:
		_close()
		rest=7.0

func dismiss(event:InputEvent)->bool:
	if not exposed or demo<=0:return false
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed and skip.has_point(event.position):
		_close()
		return true
	if event.is_action_pressed("jump") or event.is_action_pressed("attack"):
		demo=0
		remaining=0.5
	return false

func _gesture(h,c:Vector2,k:float)->void:
	var mint:=Hud.TEAL
	var gold:=Hud.GOLD
	var u:=roundf(22*k)
	if focus=="strong":
		h.draw_rect(Rect2(c-Vector2(11,3),Vector2(22,6)),Color("594568"))
		h.draw_rect(Rect2(c-Vector2(11,3),Vector2(u,6)),mint)
		Moldura.sign(h,"estrela",c+Vector2(9,0),gold if k>0.78 else Hud.CREAM)
	elif focus in ["move","jump","echo"]:
		for i in 2:
			h.draw_rect(Rect2(c+Vector2(i*21-13,5),Vector2(6,2)),gold)
		var lift:=roundf(10*sin(k*PI)) if focus!="move" else 0.0
		h.draw_circle(c+Vector2(u-11,1-lift),3,mint)
		if focus=="echo":h.draw_circle(c+Vector2(maxf(u-7,0)-11,2),2,Hud.CREAM)
	elif focus=="attack":
		h.draw_rect(Rect2(c+Vector2(-12,0),Vector2(u,2)),mint)
		Moldura.sign(h,"estrela",c+Vector2(8,0),gold)
	else:
		for i in [-1,1]:
			var x:float=i*roundf(9*cos(k*PI))
			h.draw_circle(c+Vector2(x,i*3),4,mint if i<0 else gold)

func draw(h,g)->void:
	if not exposed or g.mode!=2 or g.get_tree().paused or g.cinema.visible:return
	var k:=0.65 if Settings.still_camera else minf(1.0,fposmod(3.2-demo,1.6)/1.22) if demo>0 else 0.72
	Moldura.panel(h,box,Moldura.NIGHT,Hud.TEAL if demo>0 else Hud.GOLD)
	var x:=box.position.x+7
	var y:=box.position.y
	var key:=_key(g)
	if key.is_empty():
		var action:="jump" if focus=="echo" else focus
		var art:=preload("res://scripts/toque.gd")
		var tone:Color=art.ACCENT.get(action,Hud.CREAM)
		var center:=Vector2(x+10,y+13)
		h.draw_circle(center,8,Hud.INK)
		h.draw_arc(center,8,0,TAU,20,tone,1)
		if action=="toy" and Player.TOYS.has(g.player.toy):
			g.hud._item_icon(g.player.toy,center,true,h)
		else:
			h.draw_set_transform(center,0,Vector2.ONE*0.47)
			art.icon(h,action,tone,2.8)
			h.draw_set_transform(Vector2.ZERO)
	else:
		Moldura.key(h,Vector2(x,y+6),key,g.using_pad and not g.hud.touch_hints())
	x+=maxf(24,PixelFont.width(key)+16)
	_gesture(h,Vector2(x+16,y+14),k)
	PixelFont.draw(h,Vector2(x+38,y+8),TEXT[focus],Hud.CREAM)
	if demo>0:
		Moldura._round(h,skip.grow(-4),Color("533a71"),4)
		PixelFont.draw(h,skip.position+Vector2(6,8),"Fechar",Hud.GOLD)
