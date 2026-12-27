extends RefCounted
## O anel de armas usa só o que já foi comprado ou está na mochila.
## A arma física mantém a própria durabilidade e não entra em Save.weapon.
const CARD:=Rect2(378,202,94,58)
const ZOOM:=Rect2(378,9,94,26)
var pending:=""
var flash:=0.0
var showed_hint:=false
var caption:=""

func has_other(p:Player)->bool:
	if Save.data.weapons.size()>1:return true
	for slot in p.bag:
		if Player.is_weapon(slot.kind) and slot.uses>0:return true
	return false

func choices(p:Player)->Array[String]:
	var result:Array[String]=[]
	for id in Armas.ORDER:
		if id=="martelo" or id in Save.data.weapons:
			result.append(id)
	for slot in p.bag:
		if Player.is_weapon(slot.kind) and slot.uses>0 and not slot.kind in result:
			result.append(slot.kind)
	return result

func current(p:Player)->String:
	return p.toy if p.armed() else p.arsenal

func allowed(g)->bool:
	return g.mode==2 and not g.trilhas.active and not g.cinema.visible and not g.player.is_flor() and not g.player.riding and not g.player.dead and not g.player.gone

func label(h,id:String)->String:
	return h._name(Player.TOYS[id].name if Player.TOYS.has(id) and Player.is_weapon(id) else Armas.INFO[id].name)

func swap(h,step:int)->void:
	var g=h.game
	if not allowed(g):
		return
	var p:Player=g.player
	var ring:=choices(p)
	if ring.size()<2:
		caption="Procure armas nas caixas ou na loja"
		flash=1.8
		return
	var index:=ring.find(pending if pending in ring else current(p))
	pending=ring[posmod(index+step,ring.size())]
	if pending==current(p):
		pending=""
		flash=0.0
		return
	if not apply(h):
		caption="A seguir: "+label(h,pending)
		flash=1.4
	h.queue_redraw()

func apply(h)->bool:
	var p:Player=h.game.player
	if p.state not in [Actor.State.IDLE,Actor.State.WALK,Actor.State.JUMP] or p.dodge_t>0 or p.charging:
		return false
	var id:=pending
	pending=""
	if id not in choices(p):
		return false
	if Player.TOYS.has(id) and Player.is_weapon(id):
		for i in p.bag.size():
			if p.bag[i].kind==id:
				p.sel=i
				p.sync_bag()
				break
	else:
		if p.armed():
			p.sel=-1
			p.sync_bag()
		p.equip(id)
		Save.data.weapon=id
	h.game.audio.sfx("menu",0.0)
	caption=label(h,id)
	if p.armed():
		caption+="  ×%d"%p.toy_uses
	flash=1.45
	return true

func tick(h,dt:float)->void:
	flash=maxf(0,flash-dt)
	if not allowed(h.game):
		pending=""
		flash=0
		return
	if not pending.is_empty():
		apply(h)
	if not showed_hint and h.game.mode_t>1.0 and h.game.banner_t<=0 and h.game.missoes.timer<=0 and h.game.arena.state=="idle":
		if has_other(h.game.player):
			showed_hint=true
			if flash<=0:
				caption="Toque na arma para trocar" if h._mobile() else ("Trocar arma   L3" if h.game.using_pad else "Trocar arma   R / T")
				flash=2.6

func input(h,e:InputEvent)->bool:
	var g=h.game
	if g.mode!=2 or g.cinema.visible or g.trilhas.active or h.remap_i>=0 or g.video.visible or g.missoes.opened:
		return false
	var paused:bool=h.get_tree().paused
	var step:=0
	var zoom:=false
	if e is InputEventKey and e.pressed and not e.echo:
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_R:step=1
		if k==KEY_T:step=-1
		zoom=k==KEY_B
	elif e is InputEventJoypadButton and e.pressed and not e.button_index in Settings.pad.values():
		if e.button_index==JOY_BUTTON_LEFT_STICK:step=1
		if e.button_index==JOY_BUTTON_BACK:zoom=true
	elif paused and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if CARD.has_point(e.position):step=1 if e.position.x>=CARD.get_center().x else -1
		zoom=ZOOM.has_point(e.position)
	if zoom:
		Settings.wide_view=not Settings.wide_view
		Settings.save()
		g.refresh_framing()
		g.audio.sfx("menu",0.0)
		caption="Visão ampla" if Settings.wide_view else "Visão clássica"
		flash=1.5
		return true
	if step!=0 and allowed(g):
		if e is InputEventJoypadButton or e is InputEventKey:
			g.using_pad=e is InputEventJoypadButton
		swap(h,step)
		return true
	return false

func icon(canvas:CanvasItem,h,id:String,at:Vector2,w:float)->void:
	if Player.TOYS.has(id) and Player.is_weapon(id):
		h._item_icon(id,at,false,canvas)
	else:
		canvas.draw_texture_rect_region(Moldura.tex("armas"),Rect2(at-Vector2.ONE*w/2,Vector2.ONE*w),Rect2(Armas.ORDER.find(id)*64,0,64,64))

func center(h,x:int,y:int,text:String,c:Color)->void:
	PixelFont.draw(h,Vector2(x-floori(PixelFont.width(text)*0.5),y),text,c)

func pause_draw(h)->void:
	var g=h.game
	var key:="Zoom " if h._mobile() else ("BACK " if g.using_pad else "B  Zoom ")
	var view:="%d%%" % roundi(Settings.WIDE_RATIO*100) if Settings.wide_view else "100%"
	Moldura.panel(h,ZOOM,Hud.GRAPE,Hud.TEAL)
	center(h,425,16,key+view,Hud.CREAM)
	if not allowed(g):return
	Moldura.panel(h,CARD,Hud.GRAPE,Hud.GOLD)
	var id:=current(g.player) if pending.is_empty() else pending
	icon(h,h,id,Vector2(425,238),34)
	var hotkey:="" if h._mobile() else ("  L3" if g.using_pad else "  R/T")
	center(h,425,208,"Arma"+hotkey,Hud.CREAM)
	if choices(g.player).size()>1:
		center(h,394,232,"<",Hud.GOLD)
		center(h,456,232,">",Hud.GOLD)

func feedback(h)->void:
	if flash<=0 or h.game.amizade.active or h.game.player.height>18:return
	var w:=PixelFont.width(caption)+20
	h._round_panel(Rect2(240-floori(w/2.0),83,w,18),Hud.NIGHT,Hud.TEAL)
	center(h,240,86,caption,Hud.CREAM)
