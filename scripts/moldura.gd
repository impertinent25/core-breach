class_name Moldura
extends RefCounted
## Molduras, botões e desenhos usados nos menus e nos painéis da fase. As peças saem de tools/ui32.py.

const ICONS := ["jogar", "roupas", "salvos", "ajuda", "opcoes", "sair"]
const SIGNS := ["certo", "errado", "cadeado", "coracao", "vazio", "estrela", "presente", "seta"]
const NIGHT := Color("211b38")
const GOLD := Color("ffcd61")
const PAD_COLORS := {"A": Color("4fb86a"), "B": Color("e04a4a"), "X": Color("4a8ce8"), "Y": Color("e8a42c")}

static var _tex: Dictionary = {}

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = Sheets.texture(name)
	return _tex[name]

## Bilhete recortado com filete de ouro e pedras nas quatro quinas.
const PINS := preload("res://assets/ui_v021/pinos.png")

static func pin(ci:CanvasItem, id:int, at:Vector2) -> void:
	ci.draw_texture_rect_region(PINS,Rect2((at-Vector2(12,12)).round(),Vector2(24,24)),Rect2(id*24,0,24,24))

## A mesma largura de texto do jogo, com relevo de letreiro só nos títulos.
static func heading(ci:CanvasItem,y:float,text:String,center:=240.)->void:
	var pos:=Vector2(center-floori(PixelFont.width(text,2)*.5),y)
	PixelFont.draw(ci,pos+Vector2(0,2),text,Color("723543"),2)
	PixelFont.draw(ci,pos,text,Color("ffe093"),2,false)

static func frame(ci:CanvasItem,r:Rect2,t:float,fill:Color=NIGHT,bows:bool=true) -> void:
	r=Rect2(r.position.round(),r.size.round())
	_round(ci,r.grow(7),Color("160e2a"),10)
	_round(ci,r.grow(6),Color("874257"),9)
	_round(ci,r.grow(5),GOLD,8)
	_round(ci,r.grow(3),Color("5b324d"),7)
	_round(ci,r.grow(2),Color("170e2d"),6)
	_round(ci,r,fill,5)
	var a:=preload("res://scripts/atmosfera.gd")
	var shade:=minf(r.size.y*.35,48)
	for i in 10:
		ci.draw_rect(Rect2(r.position+Vector2(4,floorf(i*shade/10.)),Vector2(r.size.x-8,ceilf(shade/10.))),Color("9563be",.16-i*.016))
	for i in 2:
		var x:=r.position.x+32.+i*(r.size.x-64.)
		a.glow(ci,Vector2(x,r.position.y+17),Vector2(32,17),Color("e781a82f"))
		for j in 3:
			var at:=Vector2(x+(j-1)*7,r.end.y+4)
			ci.draw_rect(Rect2(at-Vector2(2,1),Vector2(5,2)),Color("a4515c"))
			ci.draw_rect(Rect2(at-Vector2(1,1),Vector2(3,2)),Color("fff0c2"))
	ci.draw_rect(Rect2(r.position+Vector2(6,0),Vector2(r.size.x-12,1)),Color("72558e"))
	for side in [-1,1]:
		var x := r.position.x if side<0 else r.end.x
		var mid := r.get_center().y
		for y in [r.position.y,r.end.y]:
			twinkle(ci,Vector2(x,y),Color("fff0c2"),3)
		if bows:
			pin(ci,4,Vector2(x+side*4,mid))
			for dist in [16,24]:
				for n in [-1,1]:
					if dist+8<r.size.y/2:
						var tone := Hud.CREAM if not Settings.still_camera and sin(t*2+dist+n)>.52 else GOLD
						twinkle(ci,Vector2(x+side*4,mid+dist*n),tone,2)

static func twinkle(ci:CanvasItem, at:Vector2,c:Color,r:int=3) -> void:
	var p:=at.round()
	ci.draw_rect(Rect2(p-Vector2(r,0),Vector2(2*r+1,1)),c)
	ci.draw_rect(Rect2(p-Vector2(0,r),Vector2(1,2*r+1)),c)
	if r>=3:
		ci.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),c)

## Lâmpadas em volta de um retângulo. A luz caminha devagar, sem piscar.
static func bulbs(ci: CanvasItem, r: Rect2, t: float, gap: float) -> void:
	var around := 2.0 * (r.size.x + r.size.y)
	var n := int(around / gap)
	for i in n:
		var at := along(r, (i + 0.5) * around / n)
		var lit := 0.5 + 0.5 * sin(t * 2.0 - i * TAU / 6.0)
		if lit > 0.55:
			ci.draw_rect(Rect2((at - Vector2(8, 5)).round(), Vector2(16, 10)), Color(1.0, 0.8, 0.4, (lit - 0.55) * 0.3))
			ci.draw_rect(Rect2((at - Vector2(5, 8)).round(), Vector2(10, 16)), Color(1.0, 0.8, 0.4, (lit - 0.55) * 0.3))
		ci.draw_texture_rect_region(tex("ui_lampada"), Rect2((at - Vector2(6, 6)).round(), Vector2(12, 12)), Rect2((0 if lit < 0.3 else (1 if lit < 0.75 else 2)) * 12, 0, 12, 12))

static func along(r: Rect2, k: float) -> Vector2:
	if k < r.size.x:
		return r.position + Vector2(k, 0)
	k -= r.size.x
	if k < r.size.y:
		return Vector2(r.end.x, r.position.y + k)
	k -= r.size.y
	if k < r.size.x:
		return Vector2(r.end.x - k, r.end.y)
	return Vector2(r.position.x, r.end.y - (k - r.size.x))

## Painel pequeno: cantos redondos, filete dourado com brilho em cima e sombra embaixo.
static func panel(ci:CanvasItem,r:Rect2,fill:Color,edge:Color,a:float=1.0) -> void:
	r=Rect2(r.position.round(),r.size.round())
	var cut:=mini(5,mini(floori(r.size.x/5),floori(r.size.y/5)))
	var bright := edge==GOLD or edge==Hud.GOLD
	_round(ci,r.grow(3),Color("140b27",a),cut+2)
	_round(ci,r.grow(2),Color(edge.darkened(0.5),a),cut+1)
	_round(ci,Rect2(r.position-Vector2(2,2),r.size+Vector2(4,2)),Color(edge,a),cut+1)
	if not bright:
		_round(ci,r.grow(1),Color("170f32",a),cut)
	_round(ci,r,Color(fill,fill.a*a),cut)
	if r.size.x>=36 and r.size.y>=25:
		var tone:=Color("ffeeb3",.13*a) if bright else Color("d6c9ff",.07*a)
		ci.draw_rect(Rect2(r.position+Vector2(4,1),Vector2(r.size.x-8,3)),tone)
		ci.draw_rect(Rect2(r.position+Vector2(4,r.size.y-4),Vector2(r.size.x-8,3)),Color("0e0a21",.19*a))
		if bright:
			for xx in [r.position.x+5,r.end.x-7]:
				ci.draw_rect(Rect2(xx,r.position.y+2,3,2),Color("fff0a7",.86*a))
	if r.size.x>10:
		var inner:=Vector2(r.size.x-cut*2,1)
		ci.draw_rect(Rect2(r.position+Vector2(cut,0),inner),Color(1,1,1,0.2*a))
		ci.draw_rect(Rect2(Vector2(r.position.x+cut,r.end.y-1),inner),Color(.07,.04,.17,.4*a))

static func _round(ci: CanvasItem, r: Rect2, c: Color, cut: int) -> void:
	var radius:=mini(cut,floori(minf(r.size.x,r.size.y)/2.0))
	for i in radius:
		var rise:=radius-i-0.1
		var indent:=maxi(1,roundi(radius-sqrt(maxf(0,radius*radius-rise*rise))))
		ci.draw_rect(Rect2(r.position+Vector2(indent,i),Vector2(r.size.x-2*indent,1)),c)
		ci.draw_rect(Rect2(Vector2(r.position.x+indent,r.end.y-1-i),Vector2(r.size.x-2*indent,1)),c)
	ci.draw_rect(Rect2(r.position+Vector2(0,radius),r.size-Vector2(0,2*radius)),c)

static func sign(ci: CanvasItem, name: String, center: Vector2, tint: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(tex("ui_sinais"), Rect2((center - Vector2(13, 13)).round(), Vector2(26, 26)), Rect2(SIGNS.find(name) * 26, 0, 26, 26), tint)

static func icon(ci: CanvasItem, name: String, center: Vector2, small: bool = false) -> void:
	var s := 32.0 if small else 64.0
	ci.draw_texture_rect_region(tex("ui_icones_p" if small else "ui_icones"), Rect2((center - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Rect2(ICONS.find(name) * s, 0, s, s))

## Botão de verdade do aparelho de quem joga: tecla clara no teclado, botão colorido no controle. Devolve a largura.
static func key(ci: CanvasItem, at: Vector2, text: String, pad: bool, down: bool = false) -> float:
	var w := maxf(PixelFont.width(text) + 8.0, 15.0)
	var c: Color = PAD_COLORS.get(text, Color("6a5a8c")) if pad else Color("fff3d1")
	var low := 1.0 if down else 0.0
	_round(ci, Rect2(at + Vector2(0, low), Vector2(w, 16 - low)), Hud.INK, 4 if pad else 3)
	_round(ci, Rect2(at + Vector2(1, 3), Vector2(w - 2, 12)), c.darkened(0.35), 3 if pad else 2)
	_round(ci, Rect2(at + Vector2(1, 1 + low), Vector2(w - 2, 11)), c, 3 if pad else 2)
	PixelFont.draw(ci, at + Vector2(floorf((w - PixelFont.width(text)) * 0.5), 1 + low), text, Hud.CREAM if pad else Hud.INK, 1, pad)
	return w

const HEART := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]

## Coraçãozinho de vida, pequeno, para o painel da fase.
static func heart(ci: CanvasItem, at: Vector2) -> void:
	for ring in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2.ZERO]:
		for y in HEART.size():
			for x in 7:
				if HEART[y][x] == "1":
					ci.draw_rect(Rect2(at + ring + Vector2(x, y), Vector2.ONE), Hud.INK if ring != Vector2.ZERO else (Color("ff8fb0") if y == 1 and x in [1, 2] else Hud.CORAL))

## Barra que enche de moedas até o preço.
static func fill_bar(ci: CanvasItem, r: Rect2, k: float) -> void:
	ci.draw_rect(r.grow(1), Hud.INK)
	ci.draw_rect(r, Color("4a3a66"))
	var w := roundf(r.size.x * clampf(k, 0.0, 1.0))
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), GOLD if k < 1.0 else Hud.TEAL)
	ci.draw_rect(Rect2(r.position, Vector2(w, 1)), Color(1, 1, 1, 0.5))
