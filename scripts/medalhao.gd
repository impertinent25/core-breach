extends RefCounted
## O medalhão ocupa no máximo 131×31 px. O placar e a bolsa completa ficam na pausa.
var h:Hud
var canvas:Hud
const DARK:=Color("180f2b")
const CREAM:=Color("fff0ce")
const GOLD:=Color("ffd059")
const MINT:=Color("76ffe1")
const RED:=Color("ff4769")
const HEART:=["..ooo...ooo..",".owwro.orhro.","owrrrhorrrhro","owrrrrrrrrrro","orrrrrrrrrrro","osrrrrrrrrrso",".osrrrrrrrso.","..osrrrrrso..","...osrrrso...","....ossso....",".....oso.....","......o......"]
const STAR:=[".....o.....","....ogo....","....ogo....","...ogwgo...","oooggwggooo","ogggwwwgggo","..oggwggo..","..ogggggo..",".oggo.oggo.",".ogo...ogo.",".oo.....oo."]
const ITEM:=["....oooo....","..oommmmoo..","oommwwmmmmoo","ommmmwmmmmmo","ommwwwwwmmmo","ommmmwmmmmmo",".ommmwmmmmo.",".obmmmmmmbo.","..obmmmmbo..","...obbbbo...","....obbo....",".....oo....."]

var wallet:=-1
var score:=-1
var lights:=-1
var lives:=-1
var item:=""
var goal:=""
var stage:=-1
var notices:={}
var energy:=-1
var active:=false
const ORDER:=["item","life","lights","special","coins","score","stage"]

func _init(hud:Hud)->void:
	h=hud
	canvas=hud

func _notice(id:String,text:String,dye:Color,seconds:=1.8)->void:
	notices[id]=[text,dye,seconds]

func objective()->String:
	var g=h.game
	if g.goal.is_empty():
		return ""
	var key:String=g.goal["set"]
	var total:int=g.tasks_total(key)
	var title:String="Alavancas" if key=="carrossel" else h._sentence(Stage.GOALS[key][0])
	return title+("  %d/%d"%[g.tasks_done(key),total] if total>0 else "")

func tick(dt:float)->void:
	var g=h.game
	if g.mode!=2:
		if g.mode==0:
			active=false
			notices.clear()
		return
	if h.get_tree().paused or g.cinema.visible:
		return
	var p:Player=g.player
	if p.height<=0 and g.banner_t<=0 and g.missoes.timer<=0:
		var current:=""
		for key in ORDER:
			if notices.has(key):
				current=key
				break
		for id in notices.keys():
			if id!="goal" and id!=current and not (current=="coins" and id=="score"):
				continue
			var a:Array=notices[id]
			a[2]-=dt
			if a[2]<=0:
				notices.erase(id)
	var coins:=int(Save.data.wallet)
	var selected:String="flor"+p.toy if p.is_flor() else p.arsenal+"-"+p.toy+("-"+str(Colecao.label(p.toy)) if not p.toy.is_empty() else "")
	var task:=objective()
	if active:
		if coins!=wallet:
			_notice("coins","%d moedas"%coins,GOLD)
		if g.score!=score:
			_notice("score","%d pontos"%g.score,CREAM,1.35)
		if g.star_count!=lights:
			_notice("lights","%d/%d estrelas"%[g.star_count,Stage.STAR_TOTAL],GOLD)
		if g.lives!=lives:
			_notice("life","Vidas  %d"%g.lives,Hud.PINK)
		if p.meter==Player.METER_MAX and energy<Player.METER_MAX and not p.riding and not p.is_flor():
			_notice("special","Especial pronto"+("" if h._mobile() else "  "+g.label("special")),GOLD)
	if g.point!=stage and g.point>=0:
		_notice("stage","Parada  %02d/10"%(g.point+1),Hud.SOFT)
	if selected!=item:
		notices.erase("special")
		if p.is_flor() and (not p.flor_livre or p.toy.is_empty() or p.armed()):
			_notice("item","Maria Flor   /   Uivo",MINT)
		elif not p.toy.is_empty():
			_notice("item",h._name(Player.TOYS[p.toy].name)+"  /  "+h._name(Colecao.label(p.toy)),Colecao.color(p.toy),2.35)
		elif p.fancy() or active:
			_notice("item",h._name(Armas.INFO[p.arsenal].name),CREAM)
	if task!=goal:
		notices.erase("goal")
		if not task.is_empty():
			_notice("goal",task,GOLD,3.5)
	goal=task
	item=selected
	score=g.score
	lives=g.lives
	stage=g.point
	wallet=coins
	lights=g.star_count
	energy=p.meter
	active=true

func rect(x,y,w,h,c)->void:
	canvas.draw_rect(Rect2(x,y,w,h),c)
func art(x,y,shape)->void:
	for j in shape.size():
		for i in shape[j].length():
			var code:String=shape[j][i]
			if code!=".":
				rect(x+i,y+j,1,1,{"o":DARK,"h":Color("ff8d99"),"w":CREAM,"r":RED,"s":Color("b82354"),"g":GOLD,"m":MINT,"b":Color("16a9a7")}[code])
func capsule(x,y,w,h,c)->void:
	rect(x+2,y,w-4,h,c)
	rect(x+1,y+1,w-2,h-2,c)
	rect(x,y+2,w,h-4,c)

func _bar(x:int,y:int,width:int,height:int,dye:Color,value:float,trail:=0.0)->void:
	capsule(x-1,y-1,width+2,height+3,DARK)
	capsule(x,y,width,height,Color("563d60"))
	var n:=clampi(ceili(width*value),0,width)
	if trail>value:
		capsule(x,y,maxi(5,ceili(width*trail)),height,CREAM)
	if n>4:
		capsule(x,y,n,height,dye)
		rect(x+2,y,n-4,1,dye.lightened(.5))
		rect(x+2,y+height-1,n-4,1,dye.darkened(.25))
	elif n>0:
		rect(x,y+1,n,height-2,dye)

func draw(p:Player)->void:
	var toy:=not p.toy.is_empty() and (not p.is_flor() or (p.flor_livre and not p.armed()))
	var weapon:=not p.is_flor() and not toy and p.fancy()
	var width:=131 if toy or weapon else 100
	capsule(7,8,width,31,DARK)
	capsule(7,7,width,30,Color("ffd58c"))
	capsule(8,8,width-2,28,Color("241c3d"))
	if not p.is_flor() and not Sheets.dressed.is_empty():
		var m:=Sheets.meta("isis")
		h.draw_texture_rect_region(Sheets.texture("isis"),Rect2(10,9,26,26),Rect2(m.ox-24,m.oy-74,48,48))
	else:
		h.draw_texture_rect_region(h.portraits,Rect2(10,9,26,26),Rect2(48 if p.is_flor() else 0,0,48,48))
	var hp:=float(p.hp)/p.max_hp
	var bar:=1.0-p.howl_rest/Player.HOWL_REST if p.is_flor() else float(p.meter)/Player.METER_MAX
	_bar(40,13,61,8,MINT if hp>.30 else Hud.CORAL,hp,h.hp_trail)
	_bar(40,25,61,5,GOLD,bar)
	for i in 3:
		rect(54+15*i,14,1,6,Color("34284880"))
	art(35,10,HEART)
	art(36,22,STAR)
	if toy:
		if p.toy=="escudo":
			art(108,15,ITEM)
		else:
			h._item_icon(p.toy,Vector2(114,21),true)
		if p.armed():
			_bar(121,20,12,4,MINT,p.durability())
		else:
			PixelFont.draw(h,Vector2(121,16),str(p.toy_uses),CREAM)
	elif weapon:
		h.draw_texture_rect_region(Moldura.tex("armas"),Rect2(108,10,23,23),Rect2(Armas.ORDER.find(p.arsenal)*64,0,64,64))

func _tag(text:String,y:int,dye:Color)->void:
	var w:=PixelFont.width(text)+14
	capsule(472-w,y,w,16,Color("18122ad9"))
	PixelFont.draw(h,Vector2(479-w,y+2),text,dye)

func info()->void:
	var g=h.game
	if g.missoes.timer>0 or g.banner_t>0 or g.amizade.active:
		return
	for id in ORDER:
		if notices.has(id):
			var a:Array=notices[id]
			var caption:String=a[0]
			if id=="coins" and notices.has("score"):
				caption+="   /   "+notices.score[0]
			_tag(caption,8,a[1])
			break
	if notices.has("goal"):
		if not h._mobile() and g.boss()==null:
			_tag(goal,246,GOLD)
		else:
			_tag(goal,28,GOLD)

func details()->void:
	var g=h.game
	var p:Player=g.player
	h._round_panel(Rect2(7,11,95,249),Hud.NIGHT,Hud.TRIM)
	h._portrait(1 if p.is_flor() else 0,Vector2(31,18))
	h.draw_texture(Hud.MEDAL,Vector2(28,15))
	var values:=["Parada  %02d/10"%clampi(g.point+1,1,10),"Vidas  %d"%g.lives,"Vida  %d/%d"%[p.hp,p.max_hp],"Frutas  %d/%d"%[p.meter,Player.METER_MAX],"%d pontos"%g.score,"%d moedas"%Save.data.wallet,"%d/%d estrelas"%[g.star_count,Stage.STAR_TOTAL],"Tempo  %d:%02d"%[int(g.play_time)/60,int(g.play_time)%60]]
	if g.bosque.active:
		values[0]="Bosque  %d/5"%(g.bosque.chapter+1)
		values[6]="%d/3 fotos"%g.bosque.photo_count()
	for i in values.size():
		var value:String=values[i]
		PixelFont.draw(h,Vector2(55-floori(PixelFont.width(value)*.5),72+i*14),value,GOLD if i in [0,5,6] else CREAM)
	var selected:String=p.toy
	if not selected.is_empty():
		var title:=h._name(Player.TOYS[selected].name)
		var level:=h._name(Colecao.label(selected))+"  x%d"%p.toy_uses
		var top:=182
		for row in h._wrap(title,84):
			PixelFont.draw(h,Vector2(55-floori(PixelFont.width(row)*.5),top),row,MINT)
			top+=10
		PixelFont.draw(h,Vector2(55-floori(PixelFont.width(level)*.5),202),level,Colecao.color(selected))
		for i in p.bag.size():
			var pt:=Vector2(20+(i%5)*17,222+18*(i/5))
			if i==p.sel:
				capsule(pt.x-8,pt.y-8,16,16,GOLD)
			capsule(pt.x-7,pt.y-7,14,14,Hud.GRAPE)
			h._item_icon(p.bag[i].kind,pt,true)
	else:
		var name_text:=h._name(Armas.INFO[p.arsenal].name)
		var top:=183
		for row in h._wrap(name_text,83):
			PixelFont.draw(h,Vector2(55-floori(PixelFont.width(row)*.5),top),row,MINT)
			top+=11
		h.draw_texture_rect_region(Moldura.tex("armas"),Rect2(34,204,40,40),Rect2(Armas.ORDER.find(p.arsenal)*64,0,64,64))
	var task:=objective()
	if not task.is_empty():
		h._round_panel(Rect2(378,197,95,61),Hud.NIGHT,Hud.TRIM)
		var line:=202
		for row in h._wrap(task,82):
			PixelFont.draw(h,Vector2(425-floori(PixelFont.width(row)*.5),line),row,GOLD)
			line+=12
