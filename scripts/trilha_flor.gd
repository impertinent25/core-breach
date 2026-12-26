extends RefCounted
## A Flor escolhe onde investigar. Um salto só começa num apoio válido
## e termina na posição que a ponte ocupará na chegada.
var base:=0
var direction:=1
var pose:="idle"
var clock:=0.0
var sniff:=0.0
var rest:=0.0
var pace:=0.0
var goal:=0
var start:=Vector2.ZERO
var dest:=Vector2.ZERO
var duration:=0.0
var elapsed:=0.0
var lift:=0.0
var pocket:=0
var pause:=0.0
var side:=1

func reset(face:int)->void:
	base=0
	direction=face
	side=face
	goal=0
	pose="idle"
	clock=0
	pace=0
	rest=0
	sniff=0
	pause=0.27
	pocket=0

func _pose(next:String)->void:
	if next!=pose:
		clock=0
		pose=next

func _launch(z,k:int,x:float,portal:=false)->void:
	start=z.wolf
	goal=k
	dest=Vector2(x,z.FLOOR_Y) if k==0 else z.location(k)
	var dx:=absf(start.x-dest.x)
	duration=clampf(dx/224.0,0.47,0.78) if not portal else clampf(dx/315.0,0.52,1.17)
	if k>0:
		var offset:=clampf(x-dest.x,-20,20)
		dest=z.location_at(k,z.age+duration)+Vector2(offset,0)
	lift=22+absf(start.y-dest.y)*0.34
	if portal:
		lift=minf(39, minf(start.y,dest.y)-73)
	elapsed=0
	base=-1
	pace=0
	rest=0
	sniff=0
	if absf(dest.x-start.x)>3:
		direction=1 if dest.x>start.x else -1
	_pose("jump")

func _air(z,dt:float)->void:
	elapsed+=dt
	var t:=minf(elapsed/duration,1.0)
	z.wolf=start.lerp(dest,t)-Vector2(0,4*t*(1-t)*lift)
	if t<1:
		return
	base=goal
	if base>0:
		var at:Vector2=z.location(base)
		z.wolf=Vector2(clampf(dest.x,at.x-20,at.x+20),at.y)
	pause=0.23
	_pose("idle")

func _walk(z,x:float,dt:float)->void:
	var dx:=x-float(z.wolf.x)
	if absf(dx)<2.5 or pause>0:
		pace=0
		rest+=dt
		_pose("idle")
		if rest>0.44:
			sniff=fposmod(rest-0.44,2.7)
		return
	rest=0
	sniff=0
	direction=1 if dx>0 else -1
	pace=move_toward(pace,clampf(absf(dx)*4.4,45,205),dt*720)
	z.wolf.x=move_toward(z.wolf.x,x,pace*dt)
	_pose("walk")

func step(z,dt:float,entered:bool)->void:
	clock+=dt*(clampf(pace/132,0.55,1.3) if pose=="walk" else 1.0)
	pause=maxf(0,pause-dt)
	if entered:
		# A entrada troca o cenário. Flor atravessa o arco até o terraço
		# em vez de surgir do nada ao lado da amiga.
		var to:Vector2=z.location(3)
		_launch(z,3,to.x+(-20 if z.ROUTES[z.place][4].x>to.x else 20),true)
	elif (base>0 and not z.solid(base)) or (base<0 and goal>0 and not z.solid(goal)):
		_launch(z,0,clampf(z.wolf.x+direction*34,24,456))
		lift=0
	if base<0:
		_air(z,dt)
		return
	var px:float=z.foot.x
	var wx:float=z.wolf.x
	var dx:=px-wx
	if base==0:
		if z.place!=10 and not z.inside:
			var track:float=z.ROUTES[z.place][0]
			var ramp:Vector2=z.location(1)
			var near:bool=absf(px-ramp.x)<136 or z.platform>0
			if z.solid(1) and near:
				if absf(wx-ramp.x)<=124 and pause<=0:
					_launch(z,1,ramp.x+(-19 if ramp.x>wx else 19))
					return
				_walk(z,clampf(ramp.x,24,456),dt)
				return
			if not z.solid(1) and absf(px-track)<165:
				_walk(z,track,dt)
				return
		# Zona de espera em vez de trocar de flanco a cada virada.
		if absf(dx)>24:
			side=-1 if dx>0 else 1
		if px<68:
			side=1
		elif px>412:
			side=-1
		if absf(dx)>101 or absf(dx)<38:
			pocket=side*(68+int(z.age*3)%19)
		var target:=wx
		if pocket!=0:
			target=clampf(px+pocket,24,456)
			if absf(target-wx)<4:
				pocket=0
		_walk(z,target,dt)
		return
	var center:Vector2=z.location(base)
	var k:=base
	if not z.inside:
		if z.platform==0 and absf(px-center.x)>160:
			k=0
		elif base==1 and z.platform==1 and z.solid(2):
			k=2
		elif base==2 and z.platform==0 and absf(px-center.x)>100:
			k=1
	elif base==3 and z.platform==3 and rest>0.6 and z.dots!=7:
		k=4
	elif base==4 and z.platform==4:
		k=3
	if k!=base and pause<=0:
		if k==0:
			_launch(z,0,clampf(px+(55 if dx<0 else -55),24,456))
		else:
			var next:Vector2=z.location(k)
			_launch(z,k,next.x+(-19 if next.x>wx else 19))
		return
	var aim:=wx
	if z.platform==base and absf(dx)<27:
		var edge:=center.x+(-20 if px>=center.x else 20)
		if absf(edge-px)>absf(dx)+8:
			aim=edge
	elif rest>0.4 and absf(dx)>15:
		direction=1 if dx>0 else -1
	_walk(z,clampf(aim,center.x-20,center.x+20),dt)
