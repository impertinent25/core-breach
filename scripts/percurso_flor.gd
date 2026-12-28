extends RefCounted
## Segue o trajeto em vez de copiar a direção ou a altura da Isis.
## Tempos em segundos. A única fonte de eventos é o passo de jogo.
const INSET := 11.0
const MARGIN := 9.0
var last := Vector2.INF
var side := -1
var turn := 0.0
var stopped := 0.0
var scout := Vector2.INF
var traveled := 0.0
var wait := 0.0
var last_wave := -1
var reunion := 0.0
var air := 0.0
var duration := 0.0
var origin := Vector3.ZERO
var landing := Vector3.ZERO
var goal: Variant = null
var peak := 0.0

func _inside(q: Dictionary, at: Vector2) -> Vector2:
	return Vector2(clampf(at.x,q.x+INSET,q.x+q.w-INSET),clampf(at.y,q.z+3.0,q.z+q.d-3.0))

func _perch(q: Dictionary, p: Player, x: float) -> Vector2:
	var target := _inside(q,Vector2(x,p.world_z+7.0))
	if absf(target.x-p.world_x)<23.0:
		var other := _inside(q,Vector2(2*p.world_x-x,p.world_z+7.0))
		if absf(other.x-p.world_x)>absf(target.x-p.world_x)+4:
			target = other
	return target

func _explore(g,p: Player) -> Vector2:
	var dist := 67.0
	var sign_x := p.facing
	var near := 162.0
	for star: Dictionary in g.stars:
		if star.get("lost",false) or star.get("at",null)!=null:
			continue
		var base: Dictionary = star.plat
		if not base.get("on",true):
			continue
		var dx := float(star.x)+float(base.get("x",0))-p.world_x
		if absf(dx)<near and absf(dx)>36.0:
			near = absf(dx)
			sign_x = 1 if dx>0 else -1
			dist = clampf(near-17,43,78)
	var x := clampf(p.world_x+dist*sign_x,g.cam_x+21,g.cam_x+299)
	if absf(x-p.world_x)<36.0:
		return Vector2.INF
	var z := clampf(p.world_z+(-12 if p.world_z>34 else 12),7,47)
	# A curiosidade não é motivo para saltar sobre uma caixa, uma borda ou um obstáculo.
	for i in 12:
		var t := float(i+1)/12
		if Terrain.wall(lerpf(p.world_x,x,t),lerpf(p.world_z,z,t),p.ground)!=null:
			return Vector2.INF
	return Vector2(x,z)

func _aim(g,p: Player,f: Companion,dt: float) -> Vector2:
	var pos := Vector2(p.world_x,p.world_z)
	var step := pos-last if last.is_finite() else Vector2.ZERO
	if not last.is_finite() or step.length()>96.0:
		side = -1 if f.world_x<=p.world_x else 1
		step = Vector2.ZERO
		stopped = 0
	last = pos
	traveled = fposmod(traveled+step.length(),420.0)
	if g.wave!=last_wave:
		if last_wave>=0 and not g.locked: reunion = 2.5
		last_wave = g.wave
	reunion = maxf(0,reunion-dt)
	var fighting: bool = g.locked or not g.enemies.is_empty()
	var safe: bool = not fighting and p.plat==null and f.plat==null and p.height<=0 and p.ground==0 and Terrain.base==0 and p.anim=="idle" and not p.dead and not p.gone and not g.cinema.visible and not g.poco.climbing and g.hazards.is_empty() and reunion<=0.0
	stopped = stopped+dt if safe and step.length_squared()<0.01 else 0.0
	if stopped<1.1:
		scout = Vector2.INF
	elif stopped-dt<1.1:
		scout = _explore(g,p)
	if stopped<4.5 and scout.is_finite():
		return scout
	if absf(step.x)>0.02 and signf(step.x)==side:
		turn += dt
		if turn>=0.18:
			side = -side
			turn = 0.0
		else:
			# Observa a meia-volta antes de seguir. Não troca de lado por um toque.
			return Vector2(f.world_x,f.world_z)
	else:
		turn = 0.0
	var sep := 53.0+8.0*sin(traveled*TAU/420.0)
	if fighting or reunion>0: sep = 32.0
	elif g.poco.climbing or g.trem.active(): sep = 39.0
	elif stopped>0.25: sep = 43.0
	var x := p.world_x+side*sep
	if side<0 and p.world_x<f.bound_l+29 or side>0 and p.world_x>f.bound_r-29:
		side = -side
		x = p.world_x+side*sep
	var target := Vector2(clampf(x,f.bound_l+MARGIN,f.bound_r-MARGIN),clampf(p.world_z+9.0,6,48))
	if p.plat!=null and p.height<=0:
		target = _perch(p.plat,p,target.x)
	elif p.height>0:
		# Atravessa só depois de identificar a superfície em que a Isis pousou.
		if f.plat!=null: target = _inside(f.plat,target)
		elif absf(f.world_x-p.world_x)<82: target = Vector2(f.world_x,f.world_z)
	elif p.height<=0 and Terrain.wall(target.x,target.y,p.ground)!=null:
		# Ao descer, o lado preferido pode estar dentro da própria caixa.
		target.x = clampf(p.world_x-side*sep,f.bound_l+MARGIN,f.bound_r-MARGIN)
		if Terrain.wall(target.x,target.y,p.ground)!=null:
			target = Vector2(p.world_x,p.world_z)
	return target

func _launch(f: Companion, q: Variant, dest: Vector2, top: float) -> void:
	var rise := top-f.ground
	origin = Vector3(f.world_x,f.world_z,f.ground)
	goal = q
	landing = Vector3(dest.x,dest.y,top)
	if q!=null:
		landing -= Vector3(q.x,q.z,q.top)
	var dx := dest.x-f.world_x
	if absf(dx)>2: f.facing = 1 if dx>0 else -1
	# A soma dos tempos até o ápice e de volta dá o alcance vertical desejado.
	var extra := clampf(absf(dx)*0.21,13,28)
	duration = maxf(absf(dx)/200.0,sqrt(2*(maxf(0,rise)+extra)/Actor.GRAVITY)+sqrt(2*(maxf(0,-rise)+extra)/Actor.GRAVITY))
	peak = Actor.GRAVITY*duration*duration/8.0
	air = 0
	f.vy = 0
	f.play("jump",true)

func _arc(f: Companion, dt: float) -> void:
	if goal!=null and not goal.on:
		duration = 0
		goal = null
		return
	air = minf(duration,air+dt)
	var u := air/duration
	var to := landing
	if goal!=null:
		to += Vector3(goal.x,goal.z,goal.top)
	var xy := origin.lerp(to,smoothstep(0.0,1.0,u))
	var feet := lerpf(origin.z,to.z,u)+4.0*peak*u*(1.0-u)
	f.world_x = xy.x
	f.world_z = xy.y
	f.plat = Terrain.under(xy.x,xy.y,feet-Terrain.STEP)
	f.ground = maxf(Terrain.base,float(f.plat.top)) if f.plat!=null else Terrain.base
	f.height = maxf(0,feet-f.ground)
	f.play("jump")
	f.hold_frame(mini(4,int(u*5.0)))
	if air>=duration:
		f.plat = goal
		f.ground = to.z
		f.height = 0
		f.vy = 0
		duration = 0
		goal = null
		wait = 0.11
		f.play("idle")

func step(g,dt: float) -> void:
	var p: Player = g.player
	var f: Companion = g.flor
	if f.state==Actor.State.ATTACK and f.anim not in ["bite","howl"]:
		f.state = Actor.State.IDLE
	if duration>0 and f.anim!="jump":
		duration = 0
		goal = null
	wait = maxf(0,wait-dt)
	if duration>0:
		# O prato pode subir enquanto a líder ainda desliza depois de pousar.
		# Corrija o destino local sem mover a companheira de uma vez.
		if goal!=null and goal.kind=="prato" and goal==p.plat and p.height<=0.0:
			var local_x:float=p.world_x-goal.x
			if absf(local_x-landing.x)<24.0:
				var direction:float=1.0 if origin.x>p.world_x else -1.0
				var dest:float=local_x+direction*26.0
				if dest<INSET or dest>goal.w-INSET:dest=local_x-direction*26.0
				landing.x=move_toward(landing.x,dest,115*dt)
		_arc(f,dt)
		return
	Terrain.carry(f)
	var at := Vector2(f.world_x,f.world_z)
	var support: Variant = f.plat
	var aim := _aim(g,p,f,dt)
	# Na emenda dos pratos, use o próprio lado até haver espaço para
	# aterrissar ao lado da líder. Cruzar cedo demais esconde o focinho.
	var adjacent:bool = support!=null and p.plat!=null and support!=p.plat and support.kind=="prato" and p.plat.kind=="prato"
	var hold_side:bool=adjacent and p.height<=0 and absf(p.world_x-f.world_x)<82 and absf(p.world_x-CenaTorre.X-160.0)<40.0
	if hold_side:
		aim=_inside(support,Vector2(p.world_x+signf(f.world_x-p.world_x)*34.,p.world_z+6.))
	if f.height>0:
		# Desmontagem do carrossel ou apoio que saiu debaixo dos pés.
		f.vy -= Actor.GRAVITY*dt
		f.height = maxf(f.height+f.vy*dt,0)
		f.play("jump")
		f.hold_frame(1 if f.vy>0 else 3)
		f.world_x = move_toward(f.world_x,aim.x,130*dt)
		f.world_z = move_toward(f.world_z,aim.y,80*dt)
		Terrain.settle(f,at.x,at.y)
		if f.height<=0:
			f.vy = 0
			f.play("idle")
		return
	var other: bool = p.plat!=support and p.height<=0 and not p.gone and not p.dead
	var limit: bool = support!=null and support.on and (p.height>0 or other or Terrain.base<0 or f.ground>Terrain.base+Terrain.STEP)
	# Brincadeiras do Bosque: quando a criança demora, a Flor vai mostrar o lugar certo.
	if g.bosque.active and g.bosque.tarefas.show.is_finite():aim=g.bosque.tarefas.show
	f.guide = _inside(support,aim) if limit else aim
	f.tick(dt,p,g.enemies)
	if f.bite_target:
		g._flor_bites(f.bite_target)
	if limit:
		var inside := _inside(support,Vector2(f.world_x,f.world_z))
		f.world_x = move_toward(at.x,inside.x,dt*260)
		f.world_z = move_toward(at.y,inside.y,dt*100)
	Terrain.settle(f,at.x,at.y)
	if f.height>0 or f.state==Actor.State.ATTACK or f.moon!=0 or wait>0:
		return
	if p.height>0 and f.hunting==null:
		return
	if hold_side:return
	if f.bumped!=null:
		var wall: Dictionary = f.bumped
		var atop := _inside(wall,aim)
		_launch(f,wall,atop,wall.top)
	elif other and f.plat!=p.plat and (absf(aim.x-f.world_x)<120 or (support!=null and absf(aim.x-f.guide.x)>0 and absf(f.guide.x-f.world_x)<8)):
		if p.plat!=null:
			_launch(f,p.plat,aim,p.ground)
		elif f.plat!=null and p.ground>=0:
			if Terrain.under(aim.x,aim.y,f.ground)!=null or Terrain.wall(aim.x,aim.y,p.ground)!=null:
				aim = Vector2(p.world_x,p.world_z)
			_launch(f,null,aim,p.ground)
	if duration>0:
		_arc(f,dt)
