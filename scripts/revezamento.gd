extends RefCounted
## Alterna o controle sem trocar a posição dos pés nem criar outro inventário.
var rest:=0.0

func rect(g)->Rect2:
	return Rect2(7,42,76 if g.hud._mobile() else 88,30)

func _normal(g)->bool:
	var p:Player=g.player
	return g.mode==2 and not g.cinema.visible and not p.riding and not p.is_loba() \
		and (p.sheet=="isis" or p.flor_livre) and g.flor.visible and not g.trilho.active \
		and not g.poco.flying and not g.espelho.busy() and not g.espelho.trapped \
		and not g.achados.holds_flor() and not g.torre.busy() and g.coracao.step=="espera" \
		and not g.manha.on and not g.get_tree().paused

func available(g)->bool:
	var p:Player=g.player
	return _normal(g) and rest<=0.0 and g.hitstop<=0 and not g.amizade.active and not g.dupla.active \
		and not p.dead and not p.gone and not p.charging and p.dodge_t<=0 and p.height<=0 \
		and p.state in [Actor.State.IDLE,Actor.State.WALK] and g.flor.moon==0 and g.flor.state!=Actor.State.ATTACK

func toggle(g)->bool:
	if not available(g):
		return false
	_switch(g,not g.player.flor_livre)
	if g.bosque.active:g.bosque.together=1.6
	rest=0.46
	g.audio.sfx("menu")
	g._strip("fx_ring",g.player.world_x,g.player.feet_y()-4,g.player.z_index-1,10.0)
	return true

func restore(g)->void:
	if g.player.flor_livre:
		_switch(g,false)
	rest=0

func _switch(g,wolf:bool)->void:
	var p:Player=g.player
	var f:Companion=g.flor
	var pace:=p.vel
	g.cancel_strong()
	p.become("flor" if wolf else "isis")
	p.flor_livre=wolf
	p.vel=pace
	if p.height>0:
		p.set_state(Actor.State.JUMP,"jump")
	f.partner("isis" if wolf else "flor")
	g._view_all()
	g.hud.queue_redraw()

func tick(g,dt:float)->void:
	rest=maxf(0.0,rest-dt)
	if g.player.flor_livre and not _normal(g):
		restore(g)

func input(g,event:InputEvent)->bool:
	if not _normal(g):
		return false
	if event is InputEventKey:
		if not event.pressed or event.echo or (event.physical_keycode!=KEY_G and event.keycode!=KEY_G):
			return false
	elif event is InputEventJoypadButton:
		if not event.pressed or event.button_index!=JOY_BUTTON_RIGHT_STICK or JOY_BUTTON_RIGHT_STICK in Settings.pad.values():
			return false
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed or not rect(g).has_point(event.position):
			return false
		if event is InputEventScreenTouch and event.canceled:
			return false
		if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
			return false
	else:
		return false
	toggle(g)
	return true

func draw(h,g)->void:
	if not _normal(g):
		return
	var box:=rect(g)
	# A troca só funciona no chão. Deixe a trajetória livre quando a dupla sobe.
	if g.player.height>0:
		var foot:Vector2=g.player.get_global_transform_with_canvas().origin
		if box.intersects(Rect2(foot-Vector2(40,88),Vector2(80,92))):return
	var ready:=available(g)
	var tint:=Hud.TEAL if ready else Hud.TRIM
	Moldura.panel(h,box,Moldura.NIGHT,tint)
	var wolf:bool=g.player.flor_livre
	var start:=box.position+Vector2(5,5)
	h.draw_texture_rect_region(h.portraits,Rect2(start,Vector2(20,20)),Rect2(0 if wolf else 48,0,48,48))
	var touch:bool=h._mobile() or (g.using_pad and JOY_BUTTON_RIGHT_STICK in Settings.pad.values())
	var shortcut:="Trocar" if touch else ("R3" if g.using_pad else "G")
	var label:=shortcut if touch else shortcut+" "+("Isis" if wolf else "Flor")
	PixelFont.draw(h,start+Vector2(23,5),label,tint)
