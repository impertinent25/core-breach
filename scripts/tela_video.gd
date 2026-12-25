extends Node2D
## A resolução do mundo continua nativa. A janela também oferece 720p e 900p com filtro nearest.
const BASE:=Vector2i(480,270)
const LIMIT:=12.0
const BG:=Color("211632")
const PINK:=Color("563351")
var game
var cursor:=0
var full:=false
var width_px:=960
var previous_mode:=false
var previous_size:=Vector2i.ZERO
var previous_pos:=Vector2i.ZERO
var smooth:=true
var timer:=0.0
var mobile:=OS.has_feature("mobile")

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	hide()
	PixelFont.smooth=Settings.soft_text
	if DisplayServer.get_name()=="headless":
		return
	var win:=get_window()
	win.min_size=BASE
	win.size_changed.connect(_resize)
	if mobile:
		game.hud.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		_mobile_apply()
		return
	_resize()
	if Settings.window_width>0 and not OS.get_cmdline_args().has("--windowed") and not OS.get_cmdline_args().has("--fullscreen"):
		set_display(Settings.fullscreen,Settings.window_width)

func _resize()->void:
	var win:=get_window()
	var detailed:=not Settings.mobile_lite if mobile else PixelFont.smooth
	var target:=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if win.size.x>480 and detailed else Window.CONTENT_SCALE_MODE_VIEWPORT
	game.hud.queue_redraw()
	if win.content_scale_mode!=target:
		win.content_scale_mode=target

func is_full()->bool:
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func area()->Rect2i:
	if DisplayServer.get_name()=="headless":
		return Rect2i(0,0,1920,1080)
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

func sizes(space:Vector2i)->Array[int]:
	var choices:Array[int]=[480]
	for w in [960,1280,1440,1600,1920,2400,2880,3360,3840]:
		if w<=space.x-24 and w*9<=16*(space.y-58):
			choices.append(w)
	return choices

func fit(request:int)->int:
	var list:=sizes(area().size)
	if list.has(request):
		return request
	for i in range(list.size()-1,-1,-1):
		if list[i]%480==0:
			return list[i]
	return 480

func set_display(fs:bool,n:int)->void:
	if DisplayServer.get_name()=="headless":
		return
	var win:=get_window()
	var room:=area()
	if fs:
		win.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_INTEGER
		win.mode=Window.MODE_FULLSCREEN
	else:
		win.mode=Window.MODE_WINDOWED
		var w:=fit(n)
		win.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_INTEGER if w%480==0 else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		win.size=Vector2i(w,w*9/16)
		win.position=room.position+(room.size-win.size)/2

func remember()->void:
	Settings.fullscreen=full
	Settings.window_width=width_px
	Settings.soft_text=PixelFont.smooth
	Settings.save()

func open()->void:
	game.audio.stop_preview()
	timer=0
	cursor=0
	refresh()
	show()

func refresh()->void:
	smooth=PixelFont.smooth
	full=is_full()
	width_px=fit(Settings.window_width if full else get_window().size.x)
	queue_redraw()

func apply()->void:
	previous_mode=is_full()
	previous_size=get_window().size
	previous_pos=get_window().position
	timer=LIMIT
	cursor=0
	PixelFont.smooth=smooth
	set_display(full,width_px)
	_resize()
	queue_redraw()

func revert()->void:
	if timer>0.0:
		PixelFont.smooth=Settings.soft_text
		set_display(previous_mode,previous_size.x)
		_resize()
		if not previous_mode and DisplayServer.get_name()!="headless":
			get_window().size=previous_size
			get_window().position=previous_pos
	timer=0.0
	cursor=0
	refresh()

func _process(delta:float)->void:
	if timer>0.0:
		if timer<=delta:
			revert()
		else:
			timer-=delta
			queue_redraw()

func change(dx:int)->void:
	if mobile:
		_mobile_change()
		return
	if cursor==0:
		full=not full
	elif cursor==1:
		full=false
		var list:=sizes(area().size)
		width_px=list[posmod(list.find(width_px)+dx,list.size())]
	elif cursor==2:
		smooth=not smooth
	queue_redraw()

func choose(dx:int=1)->void:
	if mobile:
		_mobile_change()
		return
	if timer>0:
		if cursor==0:
			remember()
			timer=0
			hide()
		else:
			revert()
	elif cursor<3:
		change(dx)
	elif cursor==3:
		apply()
	else:
		hide()

func rect(i:int)->Rect2:
	return Rect2(113,(113 if timer>0 else 63)+i*28,254,23)

func _input(e:InputEvent)->void:
	if not mobile and e is InputEventKey and e.keycode==KEY_F11 and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if timer>0:
			revert()
			return
		refresh()
		full=not full
		set_display(full,width_px)
		remember()
		queue_redraw()
		return
	if not visible:
		return
	get_viewport().set_input_as_handled()
	game._input(e)
	var count:=2 if timer>0 else 5
	if e is InputEventMouse or e is InputEventScreenTouch:
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return
		if e is InputEventScreenTouch and (not e.pressed or e.canceled):
			return
		for i in count:
			if rect(i).has_point(e.position):
				cursor=i
				if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
					choose(-1 if e.position.x<240 else 1)
				break
	elif (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_KP_ENTER]) or e.is_action_pressed("attack") or e.is_action_pressed("jump"):
		choose()
	elif e.is_action_pressed("pause") or e.is_action_pressed("strong") or e.is_action_pressed("special"):
		if timer>0:
			revert()
		else:
			hide()
	elif game.hud.pressed(e,"move_up"):
		cursor=posmod(cursor-1,count)
	elif game.hud.pressed(e,"move_down"):
		cursor=(cursor+1)%count
	elif game.hud.pressed(e,"move_left"):
		if timer<=0:change(-1)
		else:cursor=1-cursor
	elif game.hud.pressed(e,"move_right"):
		if timer<=0:change(1)
		else:cursor=1-cursor
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(0,0,480,270),Color("110b22f8"))
	Moldura.frame(self,Rect2(90,22,300,226),0.0)
	PixelFont.centered(self,35,"Vídeo",Hud.GOLD,2)
	if mobile:
		_mobile_draw()
		return
	var sz:=Vector2i(width_px,width_px*9/16)
	var labels:=["Tela cheia" if full else "Janela","Resolução   %d x %d"%[sz.x,sz.y],"Texto   Suave" if smooth else "Texto   Pixel","Aplicar","Voltar"]
	if full:
		labels[1]="Janela   %d x %d"%[sz.x,sz.y]
	if timer>0:
		PixelFont.centered(self,72,"Manter estas alterações?",Hud.CREAM)
		PixelFont.centered(self,90,"Voltando em %d s"%ceili(timer),Hud.TEAL)
		labels=["Manter","Reverter"]
	for i in labels.size():
		var r:=rect(i)
		var active:=i==cursor
		Moldura.panel(self,r,PINK if active else BG,Hud.GOLD if active else Hud.TRIM)
		PixelFont.centered(self,r.position.y+5,labels[i],Hud.GOLD if active else Hud.CREAM)
		if i<3 and timer<=0:
			for side in [-1,1]:
				for j in 5:
					draw_rect(Rect2(240+side*(115-j),r.position.y+11-j,1,j*2+1),Hud.TEAL)
	var desk:=DisplayServer.screen_get_size(get_window().current_screen) if DisplayServer.get_name()!="headless" else area().size
	if full:
		PixelFont.centered(self,205,"Tela cheia   %d x %d"%[desk.x,desk.y],Hud.TEAL)
	else:
		PixelFont.centered(self,204,"Janela   %d x %d   %s"%[width_px,width_px*9/16,"Inteira" if width_px%480==0 else "Ajustada"],Hud.TEAL)
	PixelFont.centered(self,221,"F11 alterna entre janela e tela cheia",Hud.CREAM)

# O pedido vale só para a superfície do jogo. O Android continua escolhendo
# a frequência real conforme o painel, o modo de bateria e a temperatura.
func _request_rate()->void:
	if not mobile:
		return
	var fps:=120 if Settings.fast_mobile else 60
	Engine.max_fps=fps
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		return
	var android=Engine.get_singleton("AndroidRuntime")
	var activity=android.getActivity()
	if activity==null:
		return
	var job:=func():
		var api=Engine.get_singleton("JavaClassWrapper").wrap("android.os.Build$VERSION")
		if api==null or int(api.SDK_INT)<30:
			return
		var host=activity.getGodot()
		if host==null:
			return
		var renderer=host.getRenderView()
		if renderer==null:
			return
		var view=renderer.getView()
		if view==null:
			return
		var surface=view.getHolder().getSurface()
		if surface!=null and surface.isValid():
			surface.setFrameRate(float(fps),0)
			print("MFA tela solicitada ",fps," Hz")
	activity.runOnUiThread(android.createRunnableFromGodotCallable(job))

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_IN and mobile and is_node_ready():
		_request_rate.call_deferred()

func _mobile_apply()->void:
	var win:=get_window()
	var stretch:=Window.CONTENT_SCALE_STRETCH_INTEGER if Settings.mobile_integer else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if win.content_scale_stretch!=stretch:
		win.content_scale_stretch=stretch
	PixelFont.smooth=Settings.soft_text and not Settings.mobile_lite
	_resize()
	_request_rate()
	queue_redraw()

func _mobile_change()->void:
	match cursor:
		0: Settings.mobile_integer=not Settings.mobile_integer
		1: Settings.fast_mobile=not Settings.fast_mobile
		2: Settings.mobile_lite=not Settings.mobile_lite
		3:
			if Settings.mobile_lite:
				Settings.mobile_lite=false
				Settings.soft_text=true
			else:
				Settings.soft_text=not Settings.soft_text
		4:
			hide()
			return
	_mobile_apply()
	Settings.save()

func _mobile_draw()->void:
	var options:=["Escala   Inteira" if Settings.mobile_integer else "Escala   Ajustar",
		"Meta   120 Hz" if Settings.fast_mobile else "Meta   60 Hz",
		"Modo   Desempenho" if Settings.mobile_lite else "Modo   Detalhado",
		"Texto   Suave" if PixelFont.smooth else "Texto   Pixel","Voltar"]
	for i in options.size():
		var r:=rect(i)
		var active:=i==cursor
		Moldura.panel(self,r,PINK if active else BG,Hud.GOLD if active else Hud.TRIM)
		PixelFont.centered(self,r.position.y+5,options[i],Hud.GOLD if active else Hud.CREAM)
	var hz:=DisplayServer.screen_get_refresh_rate()
	if hz>0:
		PixelFont.centered(self,205,"Tela agora   %d Hz"%roundi(hz),Hud.TEAL)
	PixelFont.centered(self,221,"A taxa depende do aparelho",Hud.CREAM)
