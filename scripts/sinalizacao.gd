extends Node2D
## Informações ancoradas no espaço da fase, sempre atrás da ação.
const ART := preload("res://assets/trilhas/sinais.png")
var g
var phase := 0
var markers := 0

func _init(game) -> void:
	g=game
	name="Sinalizacao"
	process_mode=Node.PROCESS_MODE_PAUSABLE
	scale=Vector2.ONE*Sheets.ART
	texture_filter=TEXTURE_FILTER_NEAREST
	z_index=-2

# A simulação atualiza estas camadas só a 60 Hz. Reutilize o desenho
# entre dois passos de física quando o painel apresentar mais quadros.
var _last_step:=-1
func _process(_dt:float) -> void:
	var step:=Engine.get_physics_frames()
	if step==_last_step and OS.has_feature("mobile"):
		return
	_last_step=step
	visible = g.mode==g.Mode.PLAY and not g.cinema.visible
	if not visible: return
	phase=0 if Settings.still_camera else floori(g.clock*8.0)%8
	queue_redraw()

func _mark(row:int, x:float, y:float, reverse:=false) -> void:
	if x < g.cam_x-20 or x>g.cam_x+340: return
	var at := (Vector2(x,y)*Sheets.PX).round()
	draw_set_transform(at,PI if reverse else 0.0)
	draw_texture_rect_region(ART,Rect2(-28,-20,56,40),Rect2(phase*56,row*40,56,40))
	draw_set_transform(Vector2.ZERO)
	markers+=1

func _draw() -> void:
	markers=0
	if not visible: return
	for h in g.hazards:
		# Só mostrar o progresso quando a mira da queda já está visível.
		if not h.shadow.visible: continue
		var k := clampi(floori(8.0*float(h.t)/float(h.delay)),0,7)
		var at := (Vector2(h.x,g._ground_y(h.z,h.g))*Sheets.PX).round()
		draw_texture_rect_region(ART,Rect2(at+Vector2(-14,15),Vector2(28,6)),Rect2(k*56+14,109,28,6))
		markers+=1
	if g.trem.active() and g.trem.lift<0:
		for i in g.trem.wagons.size():
			var car:Dictionary=g.trem.wagons[i]
			var next:Dictionary=g.trem.wagons[i+1] if i+1<g.trem.wagons.size() else g.trem.cabin
			if not car.on or not next.on: continue
			var x:float=car.x+car.w
			if not g.trem.gap(x+18.0): continue
			_mark(3,x-7,g._ground_y(20))
			_mark(4,next.x+7,g._ground_y(20))
			_mark(5,x-7,g._ground_y(42))
	for p in Terrain.plats:
		if not p.on or not p.has("move") or not p.has("node") or not p.node.visible: continue
		if absf(float(p.x)-g.cam_x-160)>230: continue
		var vertical:bool=p.move[0]=="y"
		var reverse := cos(g.clock*TAU/float(p.move[2]))<0
		# Ao lado do metal, longe do HUD e das moedas na área de pouso.
		var x:float=p.x-(7 if vertical else 12)
		var y:float=g._ground_y(p.z+p.d/2,p.top)
		_mark(1 if vertical else 0,x,y,reverse)
