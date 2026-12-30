extends SceneTree
## Prancha nativa. Carrega as texturas da versão em execução, com mesmo quadro e enquadramento.
var canvas: Node2D
var view: SubViewport
var loaded: Array[Texture2D] = []
func _init() -> void:
	run.call_deferred()

func run() -> void:
	view = SubViewport.new()
	view.size = Vector2i(1184,772)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	canvas = Node2D.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(draw_page)
	view.add_child(canvas)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../provas_v003/"+OS.get_cmdline_user_args()[0].get_file()+".png")
	if not FileAccess.file_exists(path):
		var result := view.get_texture().get_image().save_png(path)
		print("FLOR_CLOSE ",result)
		quit(result)
	else:
		quit(1)

func label(x: int,y: int,txt: String,c: Color) -> void:
	PixelFont.draw(canvas,Vector2(x,y),txt,c,2)

func draw_page() -> void:
	var cream := Color("fff3d1")
	var gold := Color("ffd766")
	canvas.draw_rect(Rect2(0,0,1184,772),Color("24143a"))
	label(26,20,"MARIA FLOR ADVENTURES",gold)
	label(780,20,"MESMA POSE E ESCALA",cream)
	for i in 2:
		var y := 64+i*352
		canvas.draw_rect(Rect2(18,y,1148,340),Color("432960"))
		label(36,y+22,"ANTES" if i==0 else "CLOSE 2X",cream if i==0 else gold)
		for d in [["isis",0,215],["flor",0,424],["flor_vida",27,606],["flor_vida",54,778],["loba",0,1025]]:
			var sheet: String = d[0]
			var frame: int = d[1]
			var cx: int = d[2]
			var tex: Texture2D = load("res://assets/"+("sprites/" if i==0 else "close/")+sheet+".png")
			loaded.append(tex)
			var m: Dictionary = Sheets.meta("flor" if sheet=="flor_vida" else sheet)
			var cols: int = 8 if i==1 or sheet=="flor_vida" else int(m.cols)
			var size := Vector2(m.w,m.h)*(1+i)
			var src := Rect2(Vector2(frame%cols,floori(float(frame)/cols))*size,size)
			var factor := (3.0 if sheet.begins_with("flor") else 2.0)/(1+i)
			var dest := Rect2(Vector2(cx,y+304)-Vector2(m.ox,m.oy)*(1+i)*factor,size*factor)
			canvas.draw_texture_rect_region(tex,dest,src)
