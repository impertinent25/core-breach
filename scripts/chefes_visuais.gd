extends Node2D
## Cinco mecanismos de palco desenhados atrás dos atores. Os avisos são
## projeções dos mesmos retângulos que a arena testa no plano X/Z.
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
	rig.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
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
	rig.offset=Vector2(0,-45 if b.kind=="barao" else -104)
	var lift:=0.0
	if b.kind=="reflexo":
		lift=roundf(3.0*sin(t*3.0))
	if b.kind=="barao":
		lift=roundf(2.0*sin(t*4.0))
	rig.position=Sheets.snap(b.position+Vector2(0,lift))
	var shade:=Color.WHITE
	if counter:
		shade=Color("7ecac7")
	elif guarding or b.winding:
		shade=Color(1.24,1.04,0.91)
	elif b.phase==2:
		shade=Color(1.08,0.87,1.02)
	rig.self_modulate=shade
	visible=g.mode==2 and a.chief==b and a.state in ["warning","active","counter"] and not g.cinema.visible
	if visible:
		z_index=g.player.z_index-1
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

func _danger(m:Dictionary,p:Vector2,r:Vector2,k:float)->void:
	var a=g.arena
	var hit:bool=a.state=="active"
	var bounds:=Rect2(p-r,r*2)
	draw_rect(bounds,Color(FIRE,0.48 if hit else 0.25))
	draw_rect(bounds,PLUM,false,4)
	draw_rect(bounds,FIRE,false,2)
	var stripe:=p.y+r.y-3
	var n:=maxi(1,int(bounds.size.x/13.0))
	for j in n:
		var x:=roundf(bounds.position.x+(j+0.5)*bounds.size.x/n)
		draw_line(Vector2(x-3,stripe),Vector2(x+3,stripe-5),SUN,2)
	draw_rect(Rect2(p.x-r.x*k,p.y-r.y,2*r.x*k,2),BONE)
	if not hit:
		var cp:=p+Vector2(0,-r.y-8-floorf(k*3))
		draw_colored_polygon(PackedVector2Array([cp+Vector2(-7,5),cp+Vector2(0,-7),cp+Vector2(7,5)]),FIRE)
		draw_rect(Rect2(cp.x-1,cp.y-3,2,4),PLUM)
		draw_rect(Rect2(cp.x-1,cp.y+2,2,2),PLUM)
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
			for j in range(-2,3):
				var h:=roundf((92-abs(j)*16)*sin(PI*clampf(k,.08,.93)))
				var pos:=p+Vector2(j*r.x*.35,0)
				draw_line(pos,pos-Vector2(0,h),Color("54bdeba8"),r.x*.35)
				draw_line(pos,pos-Vector2(0,h),BONE,2)
				_spark(pos-Vector2(0,h+6),3,MINT)
		"reflexo":
			for j in 8:
				var v:=Vector2.from_angle(j*TAU/8.0)
				var q:=p+v*(12.0+k*22.0)-Vector2(0,18)
				var side:=v.orthogonal()*4
				draw_colored_polygon(PackedVector2Array([q+v*10,q+side,q-v*7,q-side]),LILAC)
				draw_line(q,q+v*8,BONE,2)
		"barao":
			if k<0.68:_bolt(p,180,SUN)
			for j in 6:
				_spark(p+Vector2.from_angle(j*TAU/6.0)*(6+k*22),3,SUN)
		"coracao":
			for j in range(0,int(bounds.size.x)-12,12):
				var start:=Vector2(bounds.position.x+j,p.y)
				draw_polyline(PackedVector2Array([start,start+Vector2(6,-7),start+Vector2(12,0)]),BONE,3)

func _goal(m:Dictionary,p:Vector2,r:Vector2)->void:
	var a=g.arena
	var fake:bool=m.role=="fake"
	var color:=LILAC if fake else MINT
	if m.done:color=BONE
	var bounds:=Rect2(p-r,r*2)
	draw_rect(bounds,Color(PLUM,.74))
	draw_rect(bounds,color,false,2)
	for sign in [-1,1]:
		var wing:=Vector2(p.x+sign*(r.x-3),p.y)
		draw_polyline(PackedVector2Array([wing+Vector2(-sign*4,-4),wing,wing+Vector2(-sign*4,4)]),color,2)
	if m.done:
		draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(6,-4)]),BONE,3)
		return
	match a.kind:
		"coracao":
			# O algarismo ocupa o centro da runa, mesmo sob o aro do direcional.
			var second:bool=m.get("order",1)==2
			var glyph:=["111","001","111","100","111"] if second else ["010","110","010","010","111"]
			var start:=p-Vector2(6,10)
			draw_rect(Rect2(start-Vector2(3,3),Vector2(18,26)),PLUM)
			for j in 5:
				for i in 3:
					if glyph[j][i]=="1":
						draw_rect(Rect2(start+Vector2(i*4,j*4),Vector2(4,4)),BONE if second else SUN)
		"manivela":
			for sign in [-1,1]:draw_rect(Rect2(p.x+sign*3-1,p.y-5,3,10),MINT)
		"canudo":
			draw_arc(p,7,0,TAU,16,MINT,2)
			for j in 4:
				draw_line(p,p+Vector2.from_angle(j*PI/2)*8,BONE,2)
			draw_rect(Rect2(bounds.position.x,bounds.end.y+1,bounds.size.x*m.get("progress",0.0),4),MINT)
		"reflexo":
			var q:=p-Vector2(0,15)
			var panel:=PackedVector2Array([q+Vector2(-10,11),q+Vector2(-10,-10),q+Vector2(0,-16),q+Vector2(10,-10),q+Vector2(10,11),q+Vector2(-10,11)])
			draw_colored_polygon(panel,PLUM)
			draw_polyline(panel,color if fake else SUN,3)
			if fake:
				for sign in [-1,1]:draw_line(q-Vector2(5,sign*5),q+Vector2(5,sign*5),LILAC,2)
			else:_spark(q,7,BONE)
		"barao":
			draw_polyline(PackedVector2Array([p+Vector2(-6,-1),p-Vector2(0,9),p+Vector2(6,-1)]),MINT,3)
			draw_line(p,p-Vector2(0,8),BONE,2)
			_spark(p-Vector2(0,19),5,SUN)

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
	for danger in [true,false]:
		for m:Dictionary in a.marks:
			if (m.role=="danger")!=danger:continue
			var center:Vector2=(Vector2(m.x,g._ground_y(m.z,m.ground))*Sheets.PX).round()
			var radius:Vector2=(Vector2(m.rx,m.rz*Actor.DEPTH)*Sheets.PX).round()
			if danger:_danger(m,center,radius,k)
			else:_goal(m,center,radius)
