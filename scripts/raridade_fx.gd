extends Node2D
## Uma fileira por raridade, nove colunas de itens e a décima para a dupla.
const FILE := "res://assets/raridades_v011/raridades.png"
const ITEMS := ["escudo","suco","bolhas","giz","pato","ioio","vacina","lapis","agua"]
const SPANS := [0.30,0.38,0.44,0.52,0.72]
static var sheet: Texture2D
var game
var marks: Array[Dictionary] = []
var waits := {}

static func atlas() -> Texture2D:
	if sheet==null and ResourceLoader.exists(FILE):
		sheet = load(FILE)
	return sheet

static func cell(col:int,row:int,f:int) -> Rect2:
	return Rect2((col+10*(f%2))*64,(row+5*floori(f/2.0))*64,64,64)

static func badge(canvas: CanvasItem,at:Vector2,kind:String,side:int) -> void:
	var slot := ITEMS.find(kind)
	if slot<0 or atlas()==null:
		return
	var src := cell(slot,Colecao.rank(kind),3)
	var crop: int = [22,32,42,48,54][Colecao.rank(kind)]
	canvas.draw_texture_rect_region(sheet,Rect2(at,Vector2.ONE*side),Rect2(src.get_center()-Vector2.ONE*(crop/2),Vector2.ONE*crop))

func install(g,layer:Node2D) -> void:
	game = g
	name = "Selos"
	scale=Vector2.ONE*Sheets.ART
	z_index=471
	texture_filter=TEXTURE_FILTER_NEAREST
	visible=false
	layer.add_child(self)

func _place(k:String,at:Vector2,reason:String) -> void:
	if game.mode!=game.Mode.PLAY or (reason!="dupla" and k not in ITEMS):
		return
	var rank := Colecao.rank(k) if reason!="dupla" else 0
	var key := reason+k
	if waits.has(key) and reason!="subiu":
		return
	waits[key] = 0.29
	var px := at*Sheets.PX
	var face: Vector2 = game.player.position*Sheets.PX-Vector2(0,44)
	var cam: Vector2 = -game.world.position*Sheets.PX
	px.y=clampf(px.y,cam.y+72,cam.y+223)
	px.x=clampf(px.x,cam.x+30,cam.x+450)
	if absf(px.x-face.x)<42 and absf(px.y-face.y)<43:
		px.x=face.x+(48 if face.x<cam.x+240 else -48)
	if marks.size()>=6:
		marks.pop_front()
	marks.append({"kind":k,"reason":reason,"rank":rank,"age":0.0,"xy":px.round(),
		"life":0.56 if reason=="dupla" else float(SPANS[rank])*(1.32 if reason=="subiu" else 1.0)})

func contact(e:Enemy,k:String) -> void:
	if k in ["jato","onda_agua"]:
		k="agua"
	elif k=="onda_lapis":
		k="lapis"
	var d := 1 if e.world_x>=game.player.world_x else -1
	_place(k,Vector2(e.world_x+13*d,e.feet_y()-e.height-minf(60,e.body_height+10)),"acerto")

func activate(k:String) -> void:
	var p: Player = game.player
	_place(k,Vector2(p.world_x+p.facing*36,p.feet_y()-p.height-43),"uso")

func promote(k:String) -> void:
	var p: Player = game.player
	_place(k,Vector2(p.world_x-p.facing*36,p.feet_y()-p.height-52),"subiu")

func dupla(e:Enemy) -> void:
	_place("",Vector2(e.world_x,e.feet_y()-e.height-e.body_height*0.7),"dupla")

func advance(dt:float,playing:bool) -> void:
	if not playing:
		marks.clear()
		waits.clear()
		visible=false
		return
	for k in waits.keys():
		waits[k]-=dt
		if waits[k]<=0:
			waits.erase(k)
	for i in range(marks.size()-1,-1,-1):
		marks[i].age+=dt
		if marks[i].age>=marks[i].life:
			marks.remove_at(i)
	visible=not marks.is_empty()
	if visible:
		queue_redraw()

func satellite(canvas: CanvasItem,at: Vector2,rank: int,step: int,size: int,flip:=false) -> void:
	if rank==0 or atlas()==null:
		return
	var q := (at-Vector2.ONE*size*0.5).round()
	var dst := Rect2(q,Vector2(size,size))
	if flip:
		dst.size.x = -size
	canvas.draw_texture_rect_region(sheet,dst,cell(9,rank,posmod(step,8)))

func trail(canvas: CanvasItem,s: Dictionary,face:Rect2) -> void:
	if s.get("bonus",false) or s.path_fx.size()<4:
		return
	var k: String = s.style_fx
	if k in ["jato","onda_agua"]:
		k="agua"
	if k=="onda_lapis":
		k="lapis"
	if k not in ITEMS:
		return
	var tier := Colecao.rank(k)
	if tier<1 or (k=="pato" and s.landed):
		return
	var p: Vector2 = s.path_fx[0]
	if face.grow(12).has_point(p):
		return
	var v: Vector2 = s.path_fx[-1]-p
	var clock := floori(s.t*18.0)
	var delta := v.normalized().orthogonal()
	satellite(canvas,p+delta*8,tier,clock,21+tier*4,v.x<0)
	if tier==4:
		satellite(canvas,p-delta*9-v*0.35,tier,clock+3,27,v.x<0)

func _draw() -> void:
	if atlas()==null:
		return
	for m in marks:
		var f := clampi(floori(8.0*m.age/m.life),0,7)
		var slot := 9 if m.reason=="dupla" else ITEMS.find(m.kind)
		var up := f*2 if m.reason=="subiu" else f
		if m.rank==4 and f>=3:
			# Duas caudas se abrem sob a coroa e se cruzam na última estrela.
			var t := clampf((m.age/m.life-0.375)/0.625,0,1)
			for d: int in [-1,1]:
				var offset := Vector2(d*19*cos(t*PI),15-7*sin(t*PI)-up)
				satellite(self,m.xy+offset,4,f+d,26+roundi(t*8),d>0)
		draw_texture_rect_region(sheet,Rect2(m.xy-Vector2(32,32+up),Vector2(64,64)),cell(slot,m.rank,f))
