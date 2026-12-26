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

## A arte continua nearest. O texto usa antialiasing de glifos na própria
## resolução da janela, com o mesmo limite horizontal dos rótulos da Lua Doce.
static var smooth:=true
static var _font:SystemFont
static var _has_family:=-1
const EM:=40
static var _sizes:Dictionary={}

static func soft(ci:CanvasItem)->bool:
	if not smooth or ci.get_window().content_scale_mode!=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS or ci.get_window().size.x<960:
		return false
	if _has_family<0:
		var names:=OS.get_system_fonts()
		_has_family=int("Trebuchet MS" in names or "Segoe UI" in names or "DejaVu Sans" in names)
	return _has_family==1

static func _face()->SystemFont:
	if _font==null:
		_font=SystemFont.new()
		_font.font_names=PackedStringArray(["Trebuchet MS","Segoe UI","DejaVu Sans"])
		_font.font_weight=700
		_font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
		_font.hinting=TextServer.HINTING_LIGHT
		_font.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _font

static func _extent(t:String)->float:
	if not _sizes.has(t):
		if _sizes.size()>=2048:
			_sizes.clear()
		_sizes[t]=_face().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,EM).x
	return _sizes[t]

static func lettering(ci:CanvasItem,pos:Vector2,text:String,color:Color,em:float,space:float,shade:=true)->void:
	if text.is_empty() or space<=0:
		return
	var face:=_face()
	var sy:=em/EM
	var sx:=minf(sy,space/maxf(_extent(text),1))
	ci.draw_set_transform(pos,0,Vector2(sx,sy))
	if shade:
		ci.draw_string(face,Vector2(1,2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,EM,Color("160e29",color.a*0.64))
	ci.draw_string(face,Vector2.ZERO,text,HORIZONTAL_ALIGNMENT_LEFT,-1,EM,color)
	ci.draw_set_transform(Vector2.ZERO)

static func draw(ci:CanvasItem,pos:Vector2,text:String,color:Color,size:int=1,shade:bool=true,left:=false) -> void:
	if _pos.is_empty(): _load()
	var t:=clean(text)
	if t.is_empty():
		return
	if soft(ci) and (size==1 or t!=t.to_upper()):
		var w:=float(width(t,size))
		var em:=10.0*size
		var dx:=0.0 if left else maxf(0,(w-_extent(t)*(em/EM))*.5)
		lettering(ci,pos.round()+Vector2(dx,9*size),t,color,em,w,shade)
		return
	pos=pos.round()
	if shade:
		var offset:=Vector2(0,1) if size==1 else Vector2(1,2)
		_draw_run(ci,pos+offset,t,Color("170f2b",color.a),size)
	_draw_run(ci,pos,t,color,size)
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
