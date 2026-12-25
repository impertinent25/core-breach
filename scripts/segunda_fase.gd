extends Node2D
## Fase intermediária dos quatro chefes. O aviso e a colisão usam a mesma mira.
const NAMES := ["PINÇA DE ENGRENAGENS","FONTES DE MENTA","CORTE DE ESPELHO","ONDA DE ALGODÃO"]
const TIPS := ["MUDE DE FAIXA","SAIA DAS COLUNAS","SAIA DO X","PULE A ONDA"]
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
	warning=1.05+(0.30 if Settings.relaxed else 0.0)
	time=-warning
	e.casting=warning+float(DURATIONS[k])+0.08
	e.move={}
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

func _trace(a:Vector2,b:Vector2,width:float,c:Color) -> void:
	draw_line(a,b,Color(EDGE,0.68),width+2.0)
	draw_line(a,b,Color(c,0.52 if time<0 else 0.75),width)
	draw_dashed_line(a,b,LIGHT,1.5,5.0)

func _mark(at:Vector2,c:Color) -> void:
	draw_circle(at,6.0,EDGE)
	draw_circle(at,5.0,c)
	draw_rect(Rect2(at-Vector2(1,3.5),Vector2(2,4)),EDGE)
	draw_rect(Rect2(at+Vector2(-1,1.5),Vector2(2,2)),EDGE)

func _draw() -> void:
	if style<0 or time>=DURATIONS[style]:
		return
	var c:Color=COLORS[style]
	var top:float=game._ground_y(Actor.Z_MAX,foot)
	var low:float=game._ground_y(Actor.Z_MIN,foot)
	var y:float=game._ground_y(aim.y,foot)
	var charge := clampf(time/warning+1,0,1)
	match style:
		0:
			_trace(Vector2(left,y),Vector2(left+320,y),14,c)
			for side in [-1,1]:
				var at := Vector2(_gear(side,time),y-9)
				if time<0:
					at.x=left+160+side*(144-6*charge)
					_mark(Vector2(left+160+side*98,y-7),c)
				draw_circle(at,10,Color("fea438"))
				draw_arc(at,11,0,TAU,18,LIGHT,1.6)
				_tile(COG,8,at,Vector2(26,26),Color(1.5,1.35,1.0))
				draw_circle(at,3,EDGE)
				draw_circle(at,1.5,LIGHT)
		1:
			for i in 3:
				var x := _jet(i)
				var u := time-(0.0 if i==1 else 0.35)
				if x<left-12 or x>left+332 or u>=0.32:
					continue
				_trace(Vector2(x,top),Vector2(x,low),22,c)
				if u<0:
					_mark(Vector2(x,top+5),c)
				else:
					for j in 4:
						var base := Vector2(x,top+8+j*12)
						var h := 38+sin(u*PI/0.32)*8
						draw_line(base,base-Vector2(0,h),Color(c,0.68),12)
						draw_line(base,base-Vector2(0,h),LIGHT,3)
						var crest := base-Vector2(0,h)
						draw_circle(crest,7,EDGE)
						draw_circle(crest,6,c)
						draw_circle(crest+Vector2(-2,-2),2,LIGHT)
						for side in [-1,1]:
							var k := fmod(u*2.4+j*0.21,1.0)
							var pos := crest+Vector2(side*(6+k*9),-12*sin(k*PI)+k*6)
							draw_circle(pos,2.4,c)
							draw_circle(pos-Vector2(0.3,0.8),1,LIGHT)
		2:
			for side in [-1,1]:
				var a := Vector2(aim.x+(Actor.Z_MAX-aim.y)*SLOPE*side,top)
				var b := Vector2(aim.x+(Actor.Z_MIN-aim.y)*SLOPE*side,low)
				_trace(a,b,12,c)
				if time<0:
					_mark(a,c)
					_mark(b,c)
				else:
					for i in 6:
						_tile(SPARK,8,a.lerp(b,i/5.0)-Vector2(0,10),Vector2(22,28),c,i)
		3:
			for side in [-1,1]:
				var x:float=origin+side*maxf(0,time)*SPEED
				if time<0:
					var direction := Vector2(side,0)
					for i in 6:
						var at := Vector2(x,(top+low)*0.5)+direction*(18+i*42)
						if absf(at.x-left-160)>152:
							continue
						_trace(at-Vector2(side*6,5),at,3,c)
						_trace(at-Vector2(side*6,-5),at,3,c)
					_mark(Vector2(x+side*12,(top+low)*0.5),c)
				elif x>=left-10 and x<=left+330:
					_trace(Vector2(x,top),Vector2(x,low),10,c)
					for i in 5:
						_tile(PUFF,Sheets.meta("fx_boom").cols,Vector2(x,top+i*11),Vector2(27,19),c,i)
