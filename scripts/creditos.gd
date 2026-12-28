extends RefCounted
## O desfecho fica no mundo, sem recarregar o menu entre páginas.
const BUTTONS:=[Rect2(67,234,168,28),Rect2(245,234,168,28)]
var choice:=0
var closing:=false

func input(g,event:InputEvent)->bool:
	if closing:return true
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if not event.pressed or event.device==InputEvent.DEVICE_ID_EMULATION:return false
		if event is InputEventScreenTouch and event.canceled:return false
		if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return false
		for i in 2:
			if BUTTONS[i].has_point(event.position):
				choice=i
				_leave(g)
				return true
		return false
	var h:Hud=g.hud
	var enter:bool=event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ENTER or event.physical_keycode==KEY_ENTER)
	if h.pressed(event,"move_left") or h.pressed(event,"move_right"):
		choice=1-choice
		g.audio.sfx("menu")
	elif enter or h.pressed(event,"attack") or h.pressed(event,"jump"):
		_leave(g)
	elif h.pressed(event,"pause") or h.pressed(event,"special") or h.pressed(event,"strong"):
		choice=1
		_leave(g)
	else:
		return false
	return true

func _leave(g)->void:
	closing=true
	if choice==0:g.get_tree().set_meta("abrir_album",true)
	g.back_to_menu()

func draw(h,g)->void:
	Moldura.panel(h,Rect2(38,7,404,118),Color("221930"),Hud.GOLD,0.97)
	PixelFont.centered(h,16,"Isis e Maria Flor",Hud.GOLD,2)
	for x in [78,402]:Moldura.sign(h,"estrela",Vector2(x,27),Hud.GOLD)
	PixelFont.centered(h,44,"Créditos    •    Maria Flor Adventures",Hud.CREAM)
	PixelFont.centered(h,60,"Arte e animação em Blender   •   Jogo em Godot",Hud.TEAL)
	PixelFont.centered(h,75,"Sons originais e amostras CC0",Hud.CREAM)
	PixelFont.centered(h,90,"Godot Engine   •   godotengine.org/license",Color("ccb9ed"))
	PixelFont.centered(h,106,"Obrigada por cuidar dos sonhos!",Hud.GOLD)
	for i in 2:
		var r:Rect2=BUTTONS[i]
		var selected:=choice==i
		Moldura.panel(h,r,Color("633457") if selected else Color("271d47"),Hud.GOLD if selected else Hud.TRIM)
		var label:String="Ver álbum" if i==0 else "Voltar ao menu"
		var x:float=r.get_center().x-PixelFont.width(label)*0.5
		if selected and not h.touch_hints():
			var key:String=g.label("attack")
			x+=12
			Moldura.key(h,Vector2(x-25,240),key,g.using_pad)
		PixelFont.draw(h,Vector2(roundf(x),242),label,Hud.CREAM)
