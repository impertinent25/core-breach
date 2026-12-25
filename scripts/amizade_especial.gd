extends Node2D
## Coração Cadente. Raro reforço do especial já sorteado.
## Cada dupla disponível tem uma chance em oito. Depois de dois usos
## de descanso, a oitava tentativa elegível garante o encontro.
const DUR := 1.10
const HIT := 0.78
const PINK := Color("ff7baf")
const ICE := Color("77e7ff")
const LAMP := Color("fff2ac")
const CENTER := Vector2(240,99)
var g
var rng := RandomNumberGenerator.new()
var dry := 0
var rest := 0
var count := 0
var connects := 0
var active := false
var age := 0.0
var goal: Enemy
var landed := false
var clip:Texture2D
var dest := Vector2.ZERO

func install(game,layer:CanvasLayer) -> void:
	g=game
	layer.add_child(self)
	z_index=-1
	texture_filter=TEXTURE_FILTER_NEAREST
	name="CoracaoCadente"
	hide()

func cancel() -> void:
	active=false
	goal=null
	hide()

func _available()->bool:
	var p:Player=g.player
	return g.mode==2 and not g.cinema.visible and p.visible and not p.dead and not p.gone and p.sheet=="isis" and not p.riding and not p.is_busy() and g.flor.visible and g.flor.moon==0 and not g.dupla.active and not g.achados.holds_flor() and not g.espelho.trapped and not g.trilho.active

func _valid(e:Enemy)->bool:
	return is_instance_valid(e) and e in g.enemies and not e.fake and not e.gone and e.can_be_hit() and e.phase_t<=0 and not e.info.get("still",false) and e.world_x>=g.cam_x and e.world_x<=g.cam_x+g.VIEW_W and e.feet_y()-e.height+g.cam_y>0 and e.feet_y()-e.height-e.body_height+g.cam_y<180

func _choose()->Enemy:
	# Uma estrela extra ao adversário de maior vida, sem atravessar defesas.
	var best:Enemy
	for e:Enemy in g.enemies:
		if _valid(e) and (best==null or best.hp<e.hp):
			best=e
	return best

func begin()->void:
	if active or not _available():
		return
	var target:=_choose()
	if target==null:
		return
	if rest>0:
		rest-=1
		return
	if dry<7 and rng.randi_range(0,7)!=0:
		dry+=1
		return
	if not clip:
		clip=preload("res://assets/trilhas/abraco.png")
	goal=target
	dry=0
	rest=2
	age=0
	active=true
	count+=1
	landed=false
	show()

func step(dt:float)->void:
	if not active:
		return
	if not _available():
		cancel()
		return
	age+=dt
	if not landed:
		if not _valid(goal):
			goal=_choose()
		if not goal:
			cancel()
			return
		dest=_at(goal,goal.body_height*0.52)
		if age>=HIT:
			landed=true
			var prior:=goal.hp
			var dmg:int=g.coracao.judge(goal,"especial",g.espelho.judge(goal,"especial",2))
			if dmg>0:
				goal.take_hit(g.player.world_x,dmg,0,0,"fruit")
			if goal.hp<prior:
				connects+=1
				g._count_hit(goal)
				g.itens_fx.dupla(goal)
				g.player.hp=mini(g.player.max_hp,g.player.hp+1)
	if age>=DUR:
		cancel()
	else:
		queue_redraw()

func _at(a:Actor,height:float)->Vector2:
	return (g.world.transform*Vector2(a.world_x,a.feet_y()-a.height-height)*Sheets.PX).round()

func _thread(start:Vector2,end:Vector2,arc:float,c:Color,progress:float)->void:
	if progress<=0 or progress>1.35:
		return
	for i in 22:
		var t:=progress-i*0.016
		if t<0 or t>1:
			continue
		var o:=(start.lerp(end,t)+Vector2(arc*0.4,-absf(arc))*sin(t*PI)).round()
		draw_rect(Rect2(o-Vector2(2,2),Vector2(4,4)),Color(c,1.0-i/24.0))
		if i%4==0:
			draw_rect(Rect2(o,Vector2(2,2)),LAMP)

func _draw()->void:
	var light:=clampf(minf(age,DUR-age)/0.18,0.0,1.0)
	if not Settings.still_camera:
		draw_rect(Rect2(0,0,480,270),Color(0.09,0.03,0.22,0.16*light))
		var a:=_at(g.player,14)
		var b:=_at(g.flor,9)
		_thread(a,CENTER,72,PINK,age/0.42)
		_thread(b,CENTER,-72,ICE,age/0.42)
		_thread(CENTER,dest,27,LAMP,(age-0.44)/(HIT-0.44))
	var idx:=mini(11,int(age*12.0/DUR))
	if clip:
		var dim:=Vector2(192,144)
		draw_texture_rect_region(clip,Rect2(CENTER-dim*0.5,dim),Rect2(Vector2(idx%4,idx/4)*dim,dim),Color(1,1,1,0.66 if Settings.still_camera else 1.0))
	if landed and not Settings.still_camera:
		var ratio:=(age-HIT)/(DUR-HIT)
		for i in 12:
			var at:=(dest+Vector2.from_angle(i*TAU/12.0)*(10+ratio*29)).round()
			draw_rect(Rect2(at-Vector2(2,0),Vector2(5,1)),Color(PINK if i%2 else ICE,1.0-ratio))
			draw_rect(Rect2(at-Vector2(0,2),Vector2(1,5)),Color(LAMP,1.0-ratio))
