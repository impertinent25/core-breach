class_name PixelFont
extends RefCounted
## Lua Doce. Corpo em 5x7 e cartaz em 10x14, com ascendentes e acentos próprios.
const TEX := preload("res://assets/ui_v021/lua_cartaz.png")
const CELL := 12
const TALL := 11
const JOIN := ["LT","LV","LY","PA","Ta","Te","To","Tu","Va","Ve","Vo","Wa","Wo","Ya","Ye","Yo","T.","T,","F.","P.","V.","Y.","r.","r,","f."]
const BASE := "AaEeIiOoUuNnCc"
const MARKS := {"́":"ÁáÉéÍíÓóÚúNnCc","̀":"ÀàÈèÌìÒòÙùNnCc","̂":"ÂâÊêÎîÔôÛûNnCc","̃":"ÃãEeIiÕõUuÑñCc","̈":"ÄäËëÏïÖöÜüNnCc","̧":"AaEeIiOoUuNnÇç"}
static var _pos: Dictionary = {}
static var _wide: Dictionary = {}

static func _load() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui_v021/lua.json"))
	var chars: String = d["chars"]
	for i in chars.length():
		_pos[chars[i]]=i
		_wide[chars[i]]=int(d["widths"][i])

static func clean(text:String) -> String:
	for mark:String in MARKS:
		if mark in text:
			for i in BASE.length():
				text=text.replace(BASE[i]+mark,MARKS[mark][i])
	return text

static func width(text:String,size:int=1) -> int:
	if _pos.is_empty(): _load()
	var n:=0
	var prior:=""
	for c in clean(text):
		n+=(int(_wide.get(c,5))+1)*size
		if prior+c in JOIN:n-=1
		prior=c
	return maxi(n-size,0)

static func draw(ci:CanvasItem,pos:Vector2,text:String,color:Color,size:int=1,shade:bool=true) -> void:
	if _pos.is_empty(): _load()
	var clean_text:=clean(text)
	pos=pos.round()
	if shade:
		var offset:=Vector2(0,1) if size==1 else Vector2(1,2)
		_draw_run(ci,pos+offset,clean_text,Color("170f2b",color.a),size)
	_draw_run(ci,pos,clean_text,color,size)

static func centered(ci:CanvasItem,y:float,text:String,color:Color,size:int=1) -> void:
	draw(ci,Vector2(240-floori(width(text,size)/2.0),y),text,color,size)

static func _draw_run(ci:CanvasItem,pos:Vector2,text:String,color:Color,size:int) -> void:
	var x:=pos.x
	var prior:=""
	var face:=2 if size%2==0 else 1
	var y:=12 if face==2 else 0
	for c in text:
		if prior+c in JOIN:x-=1
		var w:=int(_wide.get(c,5))
		if c!=" ":
			var id:=int(_pos.get(c,_pos["?"]))
			ci.draw_texture_rect_region(TEX,Rect2(x,pos.y,w*size,TALL*size),Rect2(id*CELL,y,w*face,TALL*face),color)
		x+=(w+1)*size
		prior=c
