extends RefCounted
const Band:=preload("res://scripts/lenco.gd")
const DANGER:=Color("ff667b")
const SKY:=Color("73f3ed")

static func door(h,base:Vector2,opened:bool,won:bool,scale:int=1) -> void:
	var color:Color=Hud.GOLD if won else (SKY if opened else Color("c9a7dc"))
	var s:=Vector2(scale,scale)
	var top:=base-Vector2(0,18)*s
	for i in 4:
		var p:=top+Vector2(-4-i,i)*s
		var size:=Vector2(8+i*2,18-i)*s
		h.draw_rect(Rect2(p-s,size+2*s),Hud.INK)
		h.draw_rect(Rect2(p,size),color)
	for i in 3:
		h.draw_rect(Rect2(top+Vector2(-3-i,i+2)*s,Vector2(6+i*2,16-i)*s),Moldura.NIGHT)
	h.draw_rect(Rect2(base+Vector2(-8,-1)*s,Vector2(16,2)*s),Hud.GOLD)
	if opened:
		for i in 3:
			h.draw_rect(Rect2(top+Vector2(-4+2*i,6-i)*s,Vector2(2,11+i)*s),Color("80547e").lightened(i*0.08))
		h.draw_rect(Rect2(top+Vector2(-1,11)*s,2*s),Hud.GOLD)
	else:
		PixelFont.draw(h,top+Vector2(-3,5)*s,"?",Hud.CREAM,scale)
	if won:
		Moldura.twinkle(h,top, Hud.GOLD,4)

func draw_door(h,g,z,c) -> void:
	if z.inside or z.place>=10:
		return
	var index:int=z.place/2
	var found:bool=c.found(index)
	var base:=Vector2(c.door_x(z),z.FLOOR_Y)
	door(h,base,found,c.complete(index),2)
	for i in 3:
		var p:=base+Vector2(-signf(240-z.ROUTES[z.place][0])*(24+i*12),-4-(i%2)*3)
		h.draw_rect(Rect2(p,Vector2(5,3)),SKY)
		h.draw_rect(Rect2(p-Vector2(1,3),Vector2(2,2)),Hud.CREAM)
		h.draw_rect(Rect2(p+Vector2(3,-3),Vector2(2,2)),Hud.CREAM)
	var r:Rect2=c.DOOR_BUTTON
	Moldura.panel(h,r,Moldura.NIGHT,SKY if found else Hud.TRIM)
	var w:=0.0
	if found and not h.touch_hints():
		w=Moldura.key(h,r.position+Vector2(6,5),g.label("strong"),g.using_pad)
	z._mid(h,240+roundi(w/2),41,"Jogar com a Flor" if found else "Pise nas pegadas da Flor",SKY if found else Hud.CREAM)

func sprite(h,sheet:String,tex:Texture2D,pose:String,feet:Vector2,dir:int,time:float,tint:Color=Color.WHITE) -> void:
	var m:=Sheets.meta(sheet)
	var a:Dictionary=m.anims[pose]
	var frame:=Sheets.frame_at(a,floori(time*a.fps)%int(a.n))
	var size:=Vector2(m.w,m.h)
	var src:=Rect2(Vector2(frame%int(m.cols),frame/int(m.cols))*size,size)
	var scale:=1.0 if sheet=="flor" else 1.35
	var origin:=Vector2(m.ox if dir>0 else size.x-m.ox,m.oy)
	var dest:=Rect2((feet-origin*scale).round(),(size*Vector2(dir,1)*scale).round())
	h.draw_texture_rect_region(tex,dest,src,tint)
	if sheet=="flor" and Save.data.scarf>0:
		h.draw_texture_rect_region(Band.sheet(false),dest,Rect2(src.position*2,src.size*2),Band.TONES[Save.data.scarf])

func marker(h,x:float,half:int,active:bool) -> void:
	var line:=Color(DANGER if active else Hud.GOLD)
	var left:=maxi(0,roundi(x)-half)
	var width:=mini(480,roundi(x)+half)-left
	h.draw_rect(Rect2(left,88,width,135),Color(line,0.30 if active else 0.10))
	h.draw_rect(Rect2(left,221,width,3),line)
	for i in range(left, left+width-4,8):
		h.draw_rect(Rect2(i,216,4,3),line)

func hazards(h,c) -> void:
	var active:bool=c.phase==c.Phase.STRIKE
	var u:float=c.timer/c.duration() if active else c.timer/c.warning()
	var ink:Color=DANGER if active else Hud.GOLD
	if not active:
		Moldura.fill_bar(h,Rect2(161,63,158,4),clampf(u,0,1))
	match c.chapter:
		0:
			var side:=1 if c.start_x<240 else -1
			for i in 9:
				var pos:=Vector2(c.start_x+side*(i+1)*31,213)
				for j in 5:
					h.draw_rect(Rect2(pos+Vector2(side*j,j-4),Vector2(3,9-j*2)),ink)
		1:
			marker(h,c.target,54,active and u>=0.53 and u<0.82)
			for i in 3:
				var y:float=73+roundf(minf(1,u/0.53)*137) if active else 75
				var p:=Vector2(c.target+(i-1)*36,y)
				h.draw_rect(Rect2(p-Vector2(6,8),Vector2(12,16)),Hud.INK)
				h.draw_rect(Rect2(p-Vector2(5,7),Vector2(10,14)),ink)
				h.draw_rect(Rect2(p-Vector2(3,5),Vector2(3,5)),Hud.CREAM)
		2:
			for x in c.decoys():
				marker(h,x,30,active)
				sprite(h,"pisca",c.art,"attack" if active else "windup",Vector2(x,c.FLOOR),-1,c.age,Color(ink,0.58))
		3:
			var landing:=clampf(c.target,54,426)
			marker(h,landing,45,active and u>0.8)
			h.draw_line(Vector2(c.guard_x,64),Vector2(c.guard_x,c.guard_y()-34),Hud.CREAM,2)
		4:
			for i in 2:
				if not active or c.timer<i*0.85:
					Moldura.twinkle(h,Vector2(c.start_x+i*14,202),ink,4)
				else:
					var p:=Vector2(c.wave(i),220)
					for k in 4:
						h.draw_rect(Rect2(p+Vector2(-19+k*4,-k*6),Vector2(38-k*8,7)),DANGER if k<2 else Hud.GOLD)

func controls(h,g,z,c) -> void:
	Moldura.panel(h,Rect2(0,232,480,38),Moldura.NIGHT,Hud.TRIM)
	for i in 2:
		var r:=Rect2(4+61*i,235,55,32)
		Moldura.panel(h,r,Color("493760"),SKY)
		for j in 7:
			h.draw_rect(Rect2(r.get_center()+Vector2((4-j) if i==0 else (j-6),j-6),Vector2(3,13-2*j)),Hud.CREAM)
	for i in 2:
		var r:Rect2=c.HIT if i==0 else c.JUMP
		Moldura.panel(h,r.grow(-2),Color("753054") if i==0 else Color("24526a"),Hud.GOLD if i==0 else SKY)
		var label:String="Morder" if i==0 else "Pular"
		if not h.touch_hints():
			var key:String=g.label("attack" if i==0 else "jump")
			label=key+" "+label if key.length()<4 else key
		z._mid(h,roundi(r.get_center().x),246,label)
	var tip:String="Acenda os três lampiões"
	match c.phase:
		c.Phase.AIM,c.Phase.STRIKE:
			tip=c.STORIES[c.chapter][5]
		c.Phase.REST:
			tip="Chegue perto e morda!" if c.delay<=0 else "Boa mordida!"
		c.Phase.WON:
			tip="Voltando ao parque..."
	z._mid(h,229,246,tip,Hud.GOLD)

func draw(h,g,z,c) -> void:
	var story:Array=c.STORIES[c.chapter]
	var accent:=Color(z.COLORS[z.place])
	h.draw_rect(Rect2(0,0,480,270),Hud.INK)
	h.draw_texture(z.night,Vector2(-z.place*34,0))
	var x:=maxf(0,minf(z.stage.get_width()-480,(1-c.foot.x/480)*46+30))
	h.draw_texture(z.stage,Vector2(-roundf(x),mini(0,270-z.stage.get_height())))
	h.draw_rect(Rect2(0,0,480,270),Color("150d37a8"))
	for i in 8:
		h.draw_texture(z.bridge,Vector2(i*64,c.FLOOR),accent)
	if c.phase==c.Phase.SEARCH:
		for i in 3:
			var pos:Vector2=c.ledge(i)
			var lit:bool=(c.lights & (1<<i))!=0
			h.draw_texture(z.bridge,pos-Vector2(32,0),SKY if lit else Color.WHITE)
			var lamp:=pos-Vector2(0,27)
			for k in 3:
				h.draw_rect(Rect2(lamp-Vector2(9+k*3,10+k*3),Vector2(18+k*6,20+k*6)),Color(Hud.GOLD,0.14 if lit else 0.04))
			Moldura.panel(h,Rect2(lamp-Vector2(7,10),Vector2(14,20)),Hud.GOLD if lit else Moldura.NIGHT,SKY if lit else Hud.GOLD)
			Moldura.twinkle(h,lamp,Hud.CREAM,4)
	else:
		if c.phase in [c.Phase.AIM,c.Phase.STRIKE]:
			hazards(h,c)
		var pose:String="windup" if c.phase==c.Phase.AIM else ("attack" if c.phase==c.Phase.STRIKE else ("dance" if c.phase==c.Phase.WON else "hurt"))
		sprite(h,story[1],c.art,pose,Vector2(c.guard_x,c.guard_y()),1 if c.foot.x>c.guard_x else -1,c.age)
		if c.phase==c.Phase.REST:
			for i in 3:
				Moldura.twinkle(h,Vector2(c.guard_x+(i-1)*13,140+sin(c.age*6+i)*4),Hud.GOLD,3)
	if c.floor_id>=0:
		h.draw_rect(Rect2(c.foot.round()-Vector2(11,-1),Vector2(22,3)),Color("1c0d399e"))
	var pose:="happy" if c.phase==c.Phase.WON else "idle"
	if c.hurt>0:pose="hurt"
	elif c.bite>0:pose="bite"
	elif c.floor_id<0:pose="jump"
	elif c.stride:pose="walk"
	if c.bite>0:
		for i in 4:
			Moldura.twinkle(h,c.foot+Vector2(c.facing*(26+i*5),-17+i*3),SKY,3)
	sprite(h,"flor",z.costumes.flor,pose,c.foot,c.facing,c.age,Color("ff909f") if c.hurt>0 else Color.WHITE)
	Moldura.panel(h,Rect2(0,0,480,30),Moldura.NIGHT,accent)
	Moldura.panel(h,z.PASS,Color("58446a"),Hud.CREAM)
	z._mid(h,38,10,"Voltar")
	z._mid(h,213,10,"%02d   %s"%[c.chapter+1,story[0]],accent)
	for i in c.health:
		Moldura.sign(h,"coracao",Vector2(462-i*20,15))
	if c.toast_time>0 or c.phase==c.Phase.WON:
		Moldura.panel(h,Rect2(61,35,358,37),Moldura.NIGHT,SKY)
		var ending:bool=c.phase==c.Phase.WON
		z._mid(h,240,40,story[4] if ending else c.toast,Hud.CREAM)
		var caption:="Maria Flor"
		if ending:
			caption="+25 moedas   •   Selo da Flor" if c.earned else "Selo já conquistado"
			if not c.saved:caption="Salvamento pendente"
		z._mid(h,240,55,caption,Hud.GOLD)
	elif c.phase!=c.Phase.SEARCH:
		Moldura.panel(h,Rect2(151,34,178,27),Moldura.NIGHT,SKY)
		z._mid(h,215,42,story[2],Hud.CREAM)
		for i in 3:
			Moldura.twinkle(h,Vector2(282+i*15,47),Hud.GOLD if i<c.guard_hp else Hud.TRIM,4)
	controls(h,g,z,c)
