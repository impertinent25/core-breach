extends Node2D
## Os mecanismos de palco usam as mesmas coordenadas que as colisões.
const Ar:=preload("res://scripts/atmosfera.gd")
const COG:=preload("res://assets/stage/eng_c.png")
const Mira := preload("res://scripts/mira_chefe.gd")
const ART := preload("res://assets/chefes_v027/titas.png")
const ROW := {"manivela":0,"canudo":1,"reflexo":2,"barao":3,"coracao":4}
const PLUM := Color("210f32")
const BONE := Color("fff4c4")
const FIRE := Color("ff5267")
const SUN := Color("ffce58")
const MINT := Color("6bfad9")
const LILAC := Color("bc95ff")
var g
var rig := Sprite2D.new()
const RIG_SCALE := [0.84,0.83,0.86,0.87,0.82]
const RIG_PIVOT := [-89,-85,-84,-26,-78]
var _step := -1

func install(game) -> void:
	g=game
	name="SinaisDosTitas"
	scale=Vector2.ONE*Sheets.ART
	g.world.add_child(self)
	rig.name="MecanismoDoChefe"
	rig.texture=ART
	rig.hframes=8
	rig.vframes=5
	rig.scale=Vector2.ONE*Sheets.ART
	rig.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	rig.material=g._pixel_art
	rig.hide()
	g.world.add_child(rig)
	hide()

func _process(_dt:float)->void:
	var tick:=Engine.get_physics_frames()
	if tick==_step:return
	_step=tick
	var b:Enemy=g.boss()
	if not is_instance_valid(b) or not ROW.has(b.kind) or not b.visible or not b.body.visible or b.dead or b.state==Actor.State.OUTRO:
		hide()
		rig.hide()
		return
	var a=g.arena
	var guarding:bool=a.chief==b and a.state=="warning"
	var counter:bool=a.chief==b and a.state=="counter"
	var row:int=ROW[b.kind]
	var t:float=g.clock
	rig.visible=b.kind!="barao" or (g.torre.ride_hp>0 and b.grounded<=0.0)
	rig.z_index=mini(b.z_index,g.player.z_index)-2
	rig.frame=row*8+(floori(t*9.0)%8)
	# Pivô em pixels do atlas. O apoio acompanha a animação do corpo,
	# e o fundo mecânico recua junto ao limite da tela.
	var size:float=RIG_SCALE[row]
	# A carcaça contrai antes do golpe, abre no contato e recua na brecha.
	var shape:=Vector2.ONE
	if not Settings.still_camera and a.chief==b:
		if guarding:
			var wind:float=smoothstep(0.0,0.42,0.55-(a.duration-a.time))
			shape=Vector2(1.0-0.09*wind,1.0+0.055*wind)
		elif a.state=="active":
			var recoil:float=1.0-smoothstep(0.0,0.20,a.time)
			shape=Vector2(1.0+0.09*recoil,1.0-0.05*recoil)
		elif counter:
			shape=Vector2(1.06,0.92)
	rig.scale=shape*Sheets.ART*size
	var offset:float=RIG_PIVOT[row]
	rig.offset=Vector2(0,offset/size)
	# Encolhe na preparação e assenta no impacto sem flutuar fora do ator.
	var lift:=0.0
	if guarding and not Settings.still_camera:
		lift=-roundf(3.0*smoothstep(0.2,1.0,a.time/a.duration))
	elif a.chief==b and a.state=="active":
		lift=roundf(2.0*(1.0-clampf(a.time/0.16,0.0,1.0)))
	if b.kind=="reflexo":
		lift+=roundf(1.5*sin(t*3.0)) if not Settings.still_camera else 0.0
	if b.kind=="barao":
		lift+=roundf(sin(t*4.0)) if not Settings.still_camera else 0.0
	var inset:float=52.0*size
	var anchor:=clampf(b.position.x,g.cam_x+g.view_left+inset,g.cam_x+g.view_right-inset)
	# Deslocamento máximo limita a separação entre corpo e mecanismo.
	var dx:=clampf(anchor-b.position.x,-5,5)
	rig.position=Sheets.snap(b.position+Vector2(dx,lift))
	var shade:=Color("d7cce0")
	if counter:
		shade=Color("7ecac7")
	elif guarding or b.winding:
		shade=Color("fff0dc")
	elif b.phase==2:
		shade=Color(1.08,0.87,1.02)
	rig.self_modulate=shade
	visible=g.mode==2 and a.chief==b and a.state in ["warning","active","counter"] and not g.cinema.visible
	if visible:
		z_index=g.player.z_index+(1 if guarding and a.kind=="coracao" else -1)
		queue_redraw()

func _spark(p:Vector2,r:float,col:Color)->void:
	draw_rect(Rect2(p-Vector2(r,1),Vector2(2*r,2)),col)
	draw_rect(Rect2(p-Vector2(1,r),Vector2(2,2*r)),col)
	draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),BONE)

func _bolt(p:Vector2,h:float,col:Color)->void:
	var points:=PackedVector2Array()
	for j in 9:
		points.append(p+Vector2(0 if j==0 or j==8 else (-5 if j%2 else 6),-roundf(h*j/8.0)))
	draw_polyline(points,PLUM,8)
	draw_polyline(points,col,5)
	draw_polyline(points,BONE,2)

func _danger(_m:Dictionary,p:Vector2,r:Vector2,k:float)->void:
	var a=g.arena
	var hit:bool=a.state=="active"
	var bounds:=Rect2(p-r,r*2)
	if not hit:
		match a.kind:
			"manivela":
				var side:float=signf(a._from-a._left-160.)
				var pos:=Vector2(a._from*Sheets.PX+side*(21.-18.*k),p.y-15.)
				var w:=COG.get_width()/8
				draw_texture_rect_region(COG,Rect2(pos-Vector2.ONE*18,Vector2.ONE*36),Rect2(int(k*31)%8*w,0,w,COG.get_height()),Color(1.5,1.25,.7))
			"canudo":
				Mira.spray(self,p,k,MINT)
			"barao":
				# A carga desce da tempestade e só toca o chão no disparo.
				var start:=p-Vector2(0,96-44*k)
				Ar.glow(self,start,Vector2(21,32),Color(SUN,.4*k))
				_bolt(start,21+17*k,SUN)
			"reflexo":
				for i in 3:
					var at:=p+Vector2((i-1)*9,-10.-fposmod(k*39+i*11,25))
					draw_line(at,at+Vector2(2,-4),Color(LILAC,.8),2)
		return
	match a.kind:
		"manivela":
			var center:=p-Vector2(0,15)
			draw_circle(center,17,PLUM)
			draw_circle(center,14,SUN)
			draw_circle(center,9,FIRE)
			for i in 8:
				var v:=Vector2.from_angle(i*TAU/8+k*8)
				draw_line(center+v*11,center+v*20,SUN,5)
			draw_circle(center,5,PLUM)
			draw_circle(center,2,BONE)
		"canudo":
			for j in range(-1,2):
				var h:=roundf((58-abs(j)*17)*sin(PI*clampf(k,.08,.93)))
				var pos:=p+Vector2(j*r.x*.52,0)
				draw_line(pos,pos-Vector2(0,h),Color("54bdeba8"),r.x*.35)
				draw_line(pos,pos-Vector2(0,h),BONE,2)
				_spark(pos-Vector2(0,h+6),3,MINT)
		"reflexo":
			for j in 6:
				var v:=Vector2.from_angle(j*TAU/6.0)
				var q:=p+v*(12.0+k*22.0)-Vector2(0,18)
				var side:=v.orthogonal()*4
				draw_colored_polygon(PackedVector2Array([q+v*10,q+side,q-v*7,q-side]),LILAC)
				draw_line(q,q+v*8,BONE,2)
		"barao":
			if k<0.58:_bolt(p,116,SUN)
			for j in 6:
				_spark(p+Vector2.from_angle(j*TAU/6.0)*(6+k*22),3,SUN)
		"coracao":
			for j in range(0,int(bounds.size.x)-12,12):
				var start:=Vector2(bounds.position.x+j,p.y+sin(j)*8)
				_bolt(start,10+absf(sin(j))*15,SUN)

func _mirror(p:Vector2,lit:bool)->void:
	var q:=p-Vector2(0,19)
	var rim:=SUN if lit else Color("785791")
	var glass:=Color("fff3bf") if lit else Color("795fa9")
	if lit:Ar.glow(self,q,Vector2(28,34),Color(SUN,.65))
	for i in 3:
		var skin:Color=[PLUM,rim,glass][i]
		var w:=12-2*i
		draw_circle(q-Vector2(0,5),w,skin)
		draw_rect(Rect2(q.x-w,q.y-5,w*2,21-2*i),skin)
	draw_rect(Rect2(q.x-8,q.y+7,16,5),Color("c05b82" if lit else "514678"))
	draw_line(q-Vector2(6,-5),q+Vector2(5,-8),Color(Color.WHITE,.8),2)
	draw_line(q+Vector2(1,5),q+Vector2(6,-1),Color(Color.WHITE,.5),1)
	for side in [-1,1]:
		draw_rect(Rect2(p.x+8*side-3,p.y-5,6,6),PLUM)
		draw_rect(Rect2(p.x+8*side-2,p.y-5,4,4),rim)

func _goal(m:Dictionary,p:Vector2)->void:
	var a=g.arena
	if m.done and a.kind!="coracao":return
	Ar.glow(self,p,Vector2(26,7),Color(PLUM,.85))
	if a.kind=="reflexo":
		_mirror(p,m.role=="target")
		return
	# Base de ferro com pés e rebites em latão.
	draw_rect(Rect2(p.x-13,p.y-6,26,7),PLUM)
	draw_rect(Rect2(p.x-11,p.y-5,22,4),Color("66456a"))
	for side in [-1,1]:
		draw_rect(Rect2(p.x+9*side-1,p.y-4,2,2),SUN)
	match a.kind:
		"canudo":
			var center:=p-Vector2(0,15-5*m.progress)
			draw_rect(Rect2(p.x-3,p.y-16,6,10),PLUM)
			draw_rect(Rect2(p.x-1,p.y-15,2,10),SUN)
			draw_circle(center,10,PLUM)
			draw_circle(center,8,MINT)
			draw_circle(center,6,Color("2d5372"))
			for i in 3:
				draw_line(center,center+Vector2.from_angle(TAU*i/3.+m.progress*PI)*7,SUN,2)
			draw_circle(center,3,BONE)
		"barao":
			draw_rect(Rect2(p.x-3,p.y-25,6,19),PLUM)
			draw_rect(Rect2(p.x-1,p.y-25,2,19),BONE)
			for j in 3:
				draw_rect(Rect2(p.x-5,p.y-10-j*4,10,3),MINT)
			var tip:=p-Vector2(0,26)
			Ar.glow(self,tip,Vector2.ONE*16,Color(SUN,.62))
			draw_circle(tip,5,PLUM)
			draw_circle(tip,4,SUN)
			draw_circle(tip-Vector2.ONE,2,BONE)
		"manivela","coracao":
			var lit:bool=a.kind=="manivela" or m.order==a._order
			var pos:=p-Vector2(0,14 if lit else 7)
			if lit:
				var shine:=.92 if Settings.still_camera else .84+.14*sin(g.clock*5.)
				Ar.glow(self,pos,Vector2(31,22),Color(SUN,shine))
				draw_rect(Rect2(pos.x-9,pos.y,18,10),PLUM)
				draw_rect(Rect2(pos.x-6,pos.y+3,12,6),Color("c25029"))
				draw_rect(Rect2(pos.x-5,pos.y+3,3,5),SUN)
			draw_rect(Rect2(pos.x-10,pos.y,20,6),PLUM)
			draw_rect(Rect2(pos.x-8,pos.y,16,4),Color("df763b" if lit else "604976"))
			draw_rect(Rect2(pos.x-8,pos.y-2,16,3),BONE if lit else Color("887499"))
			if lit:
				Ar.glow(self,pos,Vector2(17,12),Color("fff3a4",.6))
				draw_rect(Rect2(pos.x-6,pos.y-3,12,3),Color.WHITE)
			if a.kind=="manivela":
				for j in 4:
					draw_rect(Rect2(pos.x-7+4*j,pos.y,2,3),PLUM)

func _draw()->void:
	var a=g.arena
	if not is_instance_valid(a.chief):return
	if a.state=="counter":
		var e:Enemy=a.chief
		var foot:Vector2=(e.position*Sheets.PX).round()
		for side in [-1,1]:
			_spark(foot+Vector2(side*(e.half_width*Sheets.PX+5),-20+sin(g.clock*6)*4),6,MINT)
		return
	var k:=clampf(a.time/maxf(a.duration,0.01),0.0,1.0)
	if a.state=="warning":
		var core:Vector2=(a.chief.position*Sheets.PX).round()-Vector2(0,38)
		Ar.glow(self,core,Vector2(66,55),Color(FIRE,.18+.38*k))
	for danger in [true,false]:
		for m:Dictionary in a.marks:
			if (m.role=="danger")!=danger:continue
			var center:Vector2=(Vector2(m.x,g._ground_y(m.z,m.ground))*Sheets.PX).round()
			var radius:Vector2=(Vector2(m.rx,m.rz*Actor.DEPTH)*Sheets.PX).round()
			if danger:_danger(m,center,radius,k)
			elif a.state=="warning":_goal(m,center)
