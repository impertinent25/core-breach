extends SceneTree
## Rodar sobre o checkout limpo destinado à exportação, antes de gerar o PCK.
const Chain:=preload("res://scripts/sequencia.gd")
const Routes:=preload("res://scripts/rotas62.gd")
const Kicks:=preload("res://scripts/chutes.gd")
var errors:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("ATLAS64 ",label)

func route_frame(info:Dictionary,name:String)->void:
	var row:Dictionary=info.anims.get(name,{})
	check(not row.is_empty(),name)
	if row.is_empty():return
	for i in int(row.n):
		var frame:=Sheets.frame_at(row,i)
		check(frame>=0 and frame<int(info.cols*info.rows),name+" "+str(frame))

func _init()->void:
	var main:=Sheets.meta("isis")
	var sheet:=Kicks.info()
	check(not sheet.is_empty(),"chutes.json")
	if sheet.is_empty():
		quit(1)
		return
	var old:=sheet.duplicate(true)
	old.anims.erase("joelho61")
	old.anims.erase("queda61")
	check(not Kicks.valid(old),"bloquear os chutes antigos")
	check(Chain.START.size()+Chain.END.size()==10,"série de Isis")
	for key in Chain.START+Chain.END:
		route_frame(sheet if Kicks.DATA.has(key) else main,key)
	var styles:=preload("res://scripts/poses62.gd").curves
	check(Routes.PATHS.size()==9,"nove armas")
	for key in Routes.PATHS:
		var route:Array=Routes.PATHS[key]
		var style:Dictionary=styles.moves[key]
		check(route.size()==10 and style.series.size()==10 and style.cards.size()==2,key)
		for id in route:
			var m:Dictionary=Player.MOVES[id] if key in ["martelo","lapis","agua"] else Armas.get_move(key,id)
			route_frame(main,m.anim)
		for seq in style.series+[style.charge]+style.cards:
			check(seq.size() in [6,8],key)
			for frame in seq:check(frame>=0 and frame<main.cols*main.rows,key+" "+str(frame))
	var count:=0
	for name in DirAccess.get_files_at("res://assets/chutes"):
		if not name.ends_with(".png") or name=="tracos.png":continue
		var tex:=load("res://assets/chutes/"+name) as Texture2D
		check(tex!=null and tex.get_size()==Vector2(sheet.cols*sheet.w,sheet.rows*sheet.h),name)
		count+=1
	check(count==32,"31 trajes + máscara")
	print("ATLAS64 ",checks," falhas ",errors," folhas ",count)
	quit(int(errors>0))
