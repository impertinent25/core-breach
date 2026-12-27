extends Node2D
## Fase intermediária dos quatro chefes. O aviso e a colisão usam a mesma mira.
const NAMES := ["PINÇA DE ENGRENAGENS","FONTES DE MENTA","CORTE DE ESPELHO","ONDA DE ALGODÃO"]
const TIPS := ["MUDE DE FAIXA","FUJA DAS MARCAS","SAIA DA DIAGONAL","PULE A ONDA"]
const ORDER := ["manivela","canudo","reflexo","barao"]
const COLORS := [Color("ff9755"),Color("60f3cf"),Color("92d9ff"),Color("ff9ddc")]
const SFX := ["marreta","esguicho","vidro","pouso"]
const DURATIONS := [0.84,0.72,0.30,1.34]
const EDGE := Color("371638")
const LIGHT := Color("fff9cc")
const COG := preload("res://assets/stage/eng_c.png")
const PUFF := preload("res://assets/sprites/fx_boom.png")
const SPARK := preload("res://assets/despertar/impacto.png")
const SLOPE := 1.35
const SPEED := 227.0
const Mira := preload("res://scripts/mira_chefe.gd")
const JETS := [-60,0,60]
var game
var chief: Enemy
var style := -1
var time := 0.0
var warning := 0.0
var origin := 0.0
var left := 0.0
var aim := Vector2.ZERO
var foot := 0.0
var spent := false

func install(g) -> void:
	game=g
	g.world.add_child(self)
	z_index=105
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

func reset() -> void:
	if is_instance_valid(chief) and chief.phase==1 and not chief.dead and chief.casting>0:
		chief.casting=0.0
		chief.special_cd=6.0
		if chief.state==Actor.State.ATTACK:
			chief.set_state(Actor.State.IDLE,"idle")
	hide()
	style=-1
	chief=null

func start(e: Enemy) -> void:
	var k := ORDER.find(e.kind)
	if k<0 or e.fake or e.phase!=1 or e.dead:
		return
	chief=e
	style=k
	spent=false
	left=game.cam_x
	aim=Vector2(game.player.world_x,game.player.world_z)
	origin=e.world_x
	foot=game.player.ground
	warning=1.20+(0.30 if Settings.relaxed else 0.0)
	time=-warning
	e.casting=warning+float(DURATIONS[k])+0.08
	e.move={}
	z_index=game.player.z_index-1
	show()
	queue_redraw()

func _jet(i:int) -> float:
	return aim.x+JETS[i]

func _gear(s:int,t:float) -> float:
	return lerpf(left+(-8.0 if s<0 else 328.0),aim.x,clampf(t/0.76,0,1))

func _inside(x:float,a:float,b:float,margin:float) -> bool:
	return x>=minf(a,b)-margin and x<=maxf(a,b)+margin

func _hitbox(p:Player,previous:float) -> bool:
	var height := p.ground+p.height-foot
	var dx := p.world_x-aim.x
	var dz := p.world_z-aim.y
	if height < -9:
		return false
	match style:
		0:
			if absf(dz)>8 or height>19:
				return false
			for side in [-1,1]:
				if _inside(p.world_x,_gear(side,previous),_gear(side,time),11):
					return true
		1:
			for j in 3:
				var u := time-(0.0 if j==1 else 0.35)
				if u>=0 and u<0.32 and absf(p.world_x-_jet(j))<12 and height<44:
					return true
		2:
			return time<0.24 and height<30 and absf(absf(dx)-absf(dz)*SLOPE)<11
		3:
			return height<12 and _inside(absf(p.world_x-origin),maxf(0,previous)*SPEED,time*SPEED,10)
	return false

func step(delta:float) -> void:
	if style<0 or get_tree().paused:
		return
	var p: Player=game.player
	if not is_instance_valid(chief) or chief.dead or chief.gone or chief.phase!=1 or chief.casting<=0 \
			or chief.state!=Actor.State.ATTACK or p.gone or p.dead or not game.locked or game.cinema.visible:
		reset()
		return
	var before := time
	z_index=p.z_index-1
	time+=delta
	if before<0 and time>=0:
		game.audio.sfx(SFX[style])
		chief.play("attack")
	if time>=0 and not spent and time<DURATIONS[style] and p.can_be_hit() and _hitbox(p,before):
		spent=true
		game._hurt_player(origin,{"dmg":2,"knock":92.0,"lift":75.0,"sound":"marreta","heavy":true})
	queue_redraw()

func _tile(tex:Texture2D,n:int,at:Vector2,size:Vector2,tint:Color,phase:int=0) -> void:
	var i := 0 if Settings.still_camera else int(maxf(0,time)*15)
	var w := float(tex.get_width())/n
	var src := Rect2(w*posmod(i+phase,n),0,w,tex.get_height())
	draw_texture_rect_region(tex,Rect2(Sheets.snap(at-size*0.5),size),src,tint)

func _draw() -> void:
	if style<0 or time>=DURATIONS[style]:
		return
	var c:Color=COLORS[style]
	var top:float=game._ground_y(Actor.Z_MAX,foot)
	var low:float=game._ground_y(Actor.Z_MIN,foot)
	var y:float=game._ground_y(aim.y,foot)
	var middle:=(top+low)*0.5
	var charge:=clampf(time/warning+1,0,1)
	# A mesma projeção X/Z da colisão, com uma cruz pequena no piso.
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*Sheets.ART)
	match style:
		0:
			Mira.corners(self,Vector2(left+160,y)*Sheets.PX,Vector2(152,8*Actor.DEPTH)*Sheets.PX,c)
			if time<0:
				for x in [left+36,left+160,left+284]:
					Mira.cross_mark(self,Vector2(x,y)*Sheets.PX,charge)
		1:
			for i in 3:
				var x:=_jet(i)
				var u:=time-(0.0 if i==1 else 0.35)
				if x<left-12 or x>left+332 or u>=0.32:
					continue
				var center:=Vector2(x,middle)*Sheets.PX
				Mira.corners(self,center,Vector2(12,(low-top)*0.5)*Sheets.PX,c)
				if u<0:
					Mira.cross_mark(self,Vector2(x,low-8)*Sheets.PX,1.0+u/(warning if i==1 else warning+0.35))
		2:
			if time<0:
				for side in [-1,1]:
					for z in [Actor.Z_MIN+4,Actor.Z_MAX-4]:
						Mira.cross_mark(self,Vector2(aim.x+(z-aim.y)*SLOPE*side,game._ground_y(z,foot))*Sheets.PX,charge)
				Mira.cross_mark(self,Vector2(aim.x,y)*Sheets.PX,charge)
		3:
			if time<0:
				for side in [-1,1]:
					var at:=Vector2(origin+side*22,low-8)*Sheets.PX
					Mira.cross_mark(self,at,charge)
					at.x+=side*(16+floorf(charge*6))
					var pts:=PackedVector2Array([at-Vector2(side*5,5),at,at-Vector2(side*5,-5)])
					draw_polyline(pts,EDGE,5)
					draw_polyline(pts,c,2)
	draw_set_transform(Vector2.ZERO)
	if time<0:
		return
	match style:
		0:
			for side in [-1,1]:
				var at := Vector2(_gear(side,time),y-9)
				_tile(COG,8,at,Vector2(25,25),Color(1.5,1.35,1.0))
		1:
			for i in 3:
				var x:=_jet(i)
				var u:=time-(0.0 if i==1 else 0.35)
				if u<0 or u>=0.32 or x<left-12 or x>left+332:
					continue
				for j in 3:
					var base:=Vector2(x,lerpf(top+4,low-4,j*0.5))
					var crest:=base-Vector2(0,(18+sin(u*PI/0.32)*20))
					draw_line(base,crest,Color(c,0.68),7)
					draw_line(base,crest,LIGHT,1.5)
					draw_circle(crest,4,c)
					draw_circle(crest-Vector2(1,1),1.5,LIGHT)
		2:
			for side in [-1,1]:
				var a:=Vector2(aim.x+(Actor.Z_MAX-aim.y)*SLOPE*side,top)
				var b:=Vector2(aim.x+(Actor.Z_MIN-aim.y)*SLOPE*side,low)
				draw_line(a,b,c,3)
				draw_line(a,b,LIGHT,1)
				for i in 4:
					_tile(SPARK,8,a.lerp(b,i/3.0)-Vector2(0,7),Vector2(13,17),c,i)
		3:
			for side in [-1,1]:
				var x:float=origin+side*time*SPEED
				if x>=left-10 and x<=left+330:
					for i in 4:
						_tile(PUFF,Sheets.meta("fx_boom").cols,Vector2(x,lerpf(top,low,i/3.0)),Vector2(21,15),c,i)
