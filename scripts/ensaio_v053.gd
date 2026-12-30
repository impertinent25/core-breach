extends Node
## Ensaio isolado. Cronometra submissões do motor. A apresentação no monitor
## e no compositor Android é medida à parte. Não exporta perfil ou nome.
const ROUTE := [10, 1, 4, 8]
const LABELS := ["ponte","corrida","espelhos","chefe"]
var game
var segment:=0
var tour:=0
var step_id:=0
var quick:=false
var collecting:=false
var start_us:=0
var last_us:=0
var elapsed:=0
var budget:=0
var frames:=PackedInt64Array()
var block:=PackedStringArray()
var log_file:FileAccess
var sequence:=0
var swap_done:=false
var changing:=false

static func requested()->bool:
	return OS.has_feature("ensaio_v053") or OS.get_cmdline_user_args().has("--ensaio-v053")

static func isolate()->void:
	Save.on=false
	Save.end_visit()
	Save.open_forest=false
	Save.data=Save.blank()
	Save.base="user://qa_v053_never_saved"
	Settings.extra_voice=false
	Settings.fast_mobile=false
	Settings.mobile_lite=OS.get_cmdline_user_args().has("--leve") or OS.has_feature("ensaio_leve")

static func attach(g)->void:
	var root:Window=g.get_tree().root
	var bench=root.get_node_or_null("Ensaio053")
	if bench==null:
		bench=new()
		bench.name="Ensaio053"
		root.add_child(bench)
		if (OS.has_feature("ensaio_v053") and OS.has_feature("android")) or OS.get_cmdline_user_args().has("--prova-toque"):
			var touches:=preload("res://scripts/gestos_qa.gd").new()
			g.add_child(touches)
			touches.run(g,bench)
			return
	bench.begin(g)

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	quick=OS.get_cmdline_user_args().has("--prova-curta")
	var path:="user://v053_%d_%d.log"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()]
	log_file=FileAccess.open(path,FileAccess.WRITE)
	_emit("START quick=%s size=%s hz=%s lite=%s"%[quick,get_window().size,DisplayServer.screen_get_refresh_rate(),Settings.mobile_lite])
	RenderingServer.frame_pre_draw.connect(_pre)
	RenderingServer.frame_post_draw.connect(_sample)

var before_draw:=0
var before_step:=0
var since_physics:=0
var largest_gap:=0
var focused:=true
# Picos dos barramentos do motor. Não captura, lê nem escreve amostras.
var max_db:=-200.
var peak_samples:=0
var voice_conflicts:=0
var active_voice:=0
var switches:=0

func _sample_mix()->void:
	max_db=maxf(max_db,maxf(AudioServer.get_bus_peak_volume_left_db(0,0),AudioServer.get_bus_peak_volume_right_db(0,0)))
	peak_samples+=1
	var s:Dictionary=game.audio.speakers
	var isis:bool=s.isis.playing and not s.isis.stream_paused
	var duo:bool=s.dupla.playing and not s.dupla.stream_paused
	if isis or duo:active_voice+=1
	if isis and duo:voice_conflicts+=1

func _pre()->void:
	before_draw=Time.get_ticks_usec()

func _physics_process(_dt:float)->void:
	var now:=Time.get_ticks_usec()
	if since_physics!=0:largest_gap=maxi(largest_gap,now-since_physics)
	since_physics=now

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and collecting:
		_emit("BACK at=%d step=%d"%[Time.get_ticks_usec(),step_id])
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		focused=what==NOTIFICATION_APPLICATION_FOCUS_IN
		if focused and collecting:switches+=1
		if collecting:_emit("FOCUS at=%d in=%s step=%d"%[Time.get_ticks_usec(),focused,step_id])

func _interval(now:int,dt:int)->void:
	# Relatar o intervalo completo. A ausência de desenho não para a simulação.
	if dt>=50000:
		var draw:=now-before_draw if before_draw>=last_us else -1
		_emit("GAP %s step=%d us=%d draw_us=%d physics_max_us=%d steps=%d focus=%s at=%d"%[LABELS[segment],step_id,dt,draw,largest_gap,step_id-before_step,focused,now])
	before_step=step_id
	largest_gap=0

func _emit(line:String)->void:
	var text:="MVP53 %d %s"%[sequence,line]
	sequence+=1
	if log_file:log_file.store_line(text)
	print(text)

func _flush()->void:
	if block.is_empty():return
	_emit("US %d %s %s"%[tour,LABELS[segment],",".join(block)])
	block.clear()

func begin(g)->void:
	game=g
	seed(5300+segment)
	game.cinema.seen=15
	game.bot=_pad
	game.visit_stage(ROUTE[segment])
	step_id=0
	max_db=-200.
	peak_samples=0
	voice_conflicts=0
	active_voice=0
	switches=0
	heading=1.
	meters=0.
	idle_ticks=0
	longest=0
	escape_ticks=0
	turns=0
	swap_done=false
	budget=(4 if quick else (30 if tour==0 else 150))*1000000
	elapsed=0
	changing=false
	collecting=true
	var now:=Time.get_ticks_usec()
	if start_us>0:_emit("LOAD end=%d us=%d"%[now,now-start_us])
	start_us=0
	last_us=0
	before_step=0
	largest_gap=0
	since_physics=0
	focused=g.get_window().has_focus()
	_emit("BEGIN %d %s at=%d"%[tour,LABELS[segment],now])

func _sample()->void:
	if not collecting:return
	var now:=Time.get_ticks_usec()
	if get_tree().paused:
		if last_us>0:
			_flush()
			_emit("PAUSE start=%d"%now)
			start_us=now
			last_us=0
		return
	if last_us==0:
		if start_us>0:_emit("PAUSE end=%d us=%d"%[now,now-start_us])
		start_us=0
		last_us=now
		return
	var dt:=now-last_us
	_sample_mix()
	_interval(now,dt)
	last_us=now
	frames.append(dt)
	elapsed+=dt
	block.append(str(dt))
	if block.size()>=120:_flush()
	if elapsed>=budget:
		collecting=false
		start_us=now
		_finish.call_deferred()

func _finish()->void:
	_flush()
	_emit("AUDIO %d %s peak_db=%.3f n=%d voice_frames=%d simultaneous=%d focus_returns=%d"%[tour,LABELS[segment],max_db,peak_samples,active_voice,voice_conflicts,switches])
	_emit("END %d %s at=%d elapsed=%d steps=%d swap=%s"%[tour,LABELS[segment],start_us,elapsed,step_id,swap_done])
	segment+=1
	if segment==4:
		frames.sort()
		var total:=0
		for dt in frames:total+=dt
		var n:=frames.size()
		_emit("SUMMARY tour=%d n=%d us=%d fps=%.4f p95_us=%d p99_us=%d max_us=%d"%[tour,n,total,n*1000000.0/total,frames[ceili(n*.95)-1],frames[ceili(n*.99)-1],frames[-1]])
		frames.clear()
		tour+=1
		segment=0
	if log_file:log_file.flush()
	if tour>3 or (quick and tour>0):
		_emit("DONE quick=%s"%quick)
		if log_file:log_file.close()
		game.request_exit()
		return
	_emit("LOAD start=%d"%start_us)
	game=null
	get_tree().reload_current_scene()

# Só envia comandos. A distância é amostrada durante a física, não projetada da intenção do controle.
var heading:=1.0
var last_pos:=Vector2.ZERO
var meters:=0.0
var idle_ticks:=0
var longest:=0
var escape_ticks:=0
var turns:=0

func _activity(p:Player)->void:
	var pos:=Vector2(p.world_x,p.world_z)
	var delta:=pos.distance_to(last_pos)
	if step_id>1 and delta<15.0:meters+=delta
	last_pos=pos
	idle_ticks=idle_ticks+1 if game.mode==game.Mode.PLAY and delta<.05 else 0
	longest=maxi(longest,idle_ticks)
	if step_id%300==0:
		_emit("STATE step=%d mode=%d x=%.1f z=%.1f enemies=%d wave=%d travel=%.1f stationary_max=%d turns=%d"%[step_id,game.mode,p.world_x,p.world_z,game.enemies.size(),game.wave,meters,longest,turns])
		meters=0.0
		longest=0
		turns=0

func _laps(d:Dictionary,p:Player,left:float,right:float)->Dictionary:
	left=maxf(left,game.cam_x+23.)
	right=minf(right,game.cam_x+game.VIEW_W-23.)
	var next:float=heading
	if p.world_x<=left:next=1.
	elif p.world_x>=right:next=-1.
	elif idle_ticks>45 and idle_ticks%46==0:next=-heading
	if next!=heading:turns+=1
	heading=next
	var lane:float=44. if step_id%230<110 else 13.
	d.dir=Vector2(heading,signf(lane-p.world_z) if absf(lane-p.world_z)>3 else 0.).limit_length(1.)
	d.run=true
	d.jump=p.height<=0. and (step_id%91==0 or (p.bumped!=null and step_id%8==0))
	d.dodge=step_id%324==0 and p.height<=0.
	d.attack=p.height>14. and step_id%173==0
	return d

func _lever(d:Dictionary,p:Player,t:Dictionary)->Dictionary:
	var dx:float=t.x-p.world_x
	var dz:float=t.z-p.world_z
	var up:float=t.h-p.ground
	d.dir=Vector2(signf(dx) if absf(dx)>18. else 0.,signf(dz) if absf(dz)>5. else 0.).limit_length(1.)
	if p.bumped!=null and p.height<=0. and up>5.:
		d.jump=step_id%6==0
	elif absf(dx)<=24. and absf(dz)<=12.:
		if signf(dx)!=float(p.facing) and absf(dx)>3.:d.dir.x=signf(dx)
		if absf(up)<14.:d.attack=step_id%12==0
		else:d.jump=step_id%70==0
	return d

func _mirror(d:Dictionary,p:Player,pos:Vector2)->Dictionary:
	var dx:=pos.x-p.world_x
	var dz:=pos.y-p.world_z
	var adjust:bool=absf(dx)>3. and signf(dx)!=float(p.facing)
	d.dir=Vector2(signf(dx) if absf(dx)>20. or adjust else 0.,signf(dz) if absf(dz)>5. else 0.).limit_length(1.)
	d.attack=absf(dx)<26. and absf(dz)<9. and step_id%12==0
	return d

func _pad()->Dictionary:
	step_id+=1
	var p:Player=game.player
	_activity(p)
	var d:={"dir":Vector2.RIGHT,"run":true,"jump":false,"jump_held":true,"strong":false,"attack":false,"special":false,"dodge":false,"toy":false}
	if game.mode==game.Mode.CLEAR:return d
	if game.mode!=game.Mode.PLAY:
		d.attack=step_id%24==0
		return d
	if segment==1 and not swap_done and step_id>=72 and game.duo.available(game):
		swap_done=game.duo.toggle(game)
		if swap_done:_emit("SWAP step=%d"%step_id)
	var e:Enemy=null
	for candidate:Enemy in game.enemies:
		if candidate.dead or candidate.gone:continue
		if e==null or absf(candidate.world_x-p.world_x)<absf(e.world_x-p.world_x):e=candidate
	if segment==0 and not changing and game.locked:
		changing=true
		_emit("FIGHT step=%d at=%d"%[step_id,Time.get_ticks_usec()])
	if idle_ticks>105 and not (segment==0 and game.bosque.pair<3):
		escape_ticks=90
		idle_ticks=0
		heading=-1. if p.world_x>game.cam_x+160. else 1.
	if escape_ticks>0:
		escape_ticks-=1
		return _laps(d,p,game.cam_x+32.,game.cam_x+264.)
	if e!=null:
		var dx:float=e.world_x-p.world_x
		var dz:float=e.world_z-p.world_z
		d.dir=Vector2(signf(dx) if absf(dx)>25 or dx*p.facing<0 else 0.,signf(dz) if absf(dz)>4 else 0.)
		d.run=false
		d.attack=absf(dx)<46 and step_id%8==0
		d.strong=absf(dx)<46 and step_id%31==0 and not d.attack
		d.jump=e.height>28 and p.height<=0 or (p.bumped!=null and step_id%20==0)
		d.special=p.meter>=Player.METER_MAX
	elif segment==0 and game.bosque.pair<3:
		var b=game.bosque
		var off:float=b.gaps[b.pair].x-260.0
		if not b.props[b.pair].on:
			d.dir=Vector2(signf(182+off-p.world_x) if absf(p.world_x-182-off)>4 else 0.0,signf(26-p.world_z) if absf(p.world_z-26)>4 else 0.0)
			d.attack=p.world_x>165+off and step_id%10==0
		else:
			for x in [234,351,477,603]:
				if p.world_x>=x+off and p.world_x<x+24+off and p.height<=0:d.jump=true
	elif segment==0 and game.bosque.chapter==0 and game.bosque.wave_i==game.bosque.waves.size() and not game.locked:
		return _laps(d,p,3320.,3890.)
	elif segment==1 and game.wave==3 and not game.locked:
		# O mesmo gesto do piloto de campanha aciona as alavancas no caminho.
		for task in game.tasks:
			if not task.done and task.x<1700. and absf(task.x-p.world_x)<260. and task.x<game.cam_x+330.:
				return _lever(d,p,task)
		# Não sai da cena medida. Volta antes de tocar o último mecanismo.
		if game.tasks[0].done and game.tasks[1].done:
			return _laps(d,p,1510.,1708.)
	elif segment==2 and game.wave==5 and game.locked:
		for o in game.espelho.ornaments:
			if o.kind!="":return _mirror(d,p,Vector2(o.x,o.z))
		return _laps(d,p,game.cam_x+35.,game.cam_x+260.)
	elif segment==2 and game.wave==6 and game.cam_x>CenaEspelho.HOLD_CAM-60. and not game.scene_done.has("espelho"):
		return _mirror(d,p,Vector2(CenaEspelho.STANDS[game.espelho.odd],CenaEspelho.STAND_Z-6.))
	elif segment==2 and game.wave==7 and not game.locked and game.cam_x<13820.:
		return _laps(d,p,game.cam_x+45.,minf(13964.,game.cam_x+256.))
	elif segment==3 and game.wave>10:
		return _laps(d,p,game.cam_x+35.,game.cam_x+265.)
	else:
		d.jump=p.bumped!=null and step_id%18==0
		d.attack=step_id%40==0
	return d
