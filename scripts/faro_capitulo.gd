extends RefCounted
## Cinco aventuras independentes. O mapa só oferece o atalho depois que a
## Isis encontrou a porta a pé. Nada aqui usa vida ou munição da campanha.
const STORIES := [
	["O primeiro assobio", "mordeficha", "Morde-Ficha", "Um apito sem trem? Vou seguir o som!", "O apito tinha cheiro de menta...", "Pule a investida!"],
	["Chuva de menta", "caramelo", "Caramelo", "A chuva apagou a pista do apito!", "Achei um bilhete escrito ao contrário.", "Saia das gotas!"],
	["O bilhete ao avesso", "pisca", "Pisca", "No espelho eu li: Estação da Lua.", "Uma teia cobriu o número da linha!", "Fuja das cópias!"],
	["A linha da aranha", "rodaranha", "Roda-Aranha", "O fio passa pelos lampiões do túnel.", "Linha cinco! Mas cadê o maquinista?", "Fuja da teia!"],
	["O último vagão", "suspiro", "Suspiro", "Isis! Tem alguém dormindo no vagão!", "Próxima parada: Bosque dos Sonhos!", "Pule as ondas!"],
]
const LEDGES := [
	[Vector2(124,167),Vector2(244,118),Vector2(374,163)],
	[Vector2(377,172),Vector2(265,132),Vector2(140,171)],
	[Vector2(108,174),Vector2(235,152),Vector2(366,105)],
	[Vector2(350,172),Vector2(225,122),Vector2(100,162)],
	[Vector2(113,170),Vector2(239,129),Vector2(370,151)],
]
const FLOOR := 224.0
const PRIZE := 25
const DOOR_BUTTON := Rect2(148,33,184,26)
const MAP_BUTTON := Rect2(175,224,109,33)
const HIT := Rect2(334,233,70,36)
const JUMP := Rect2(406,233,72,36)
enum Phase { SEARCH, AIM, STRIKE, REST, WON }
var chapter := -1
var phase := Phase.SEARCH
var age := 0.0
var timer := 0.0
var foot := Vector2.ZERO
var facing := 1
var floor_id := 0
var velocity := 0.0
var stride := false
var lights := 0
var health := 3
var guard_hp := 3
var guard_x := 0.0
var start_x := 0.0
var target := 0.0
var strikes := 0
var bite := 0.0
var delay := 0.0
var invincible := 0.0
var hurt := 0.0
var cooldown := 0.0
var toast := ""
var toast_time := 0.0
var jump := false
var attack := false
var fingers := {}
var art: Texture2D
var earned := false
var saved := true
var still := false
var ease := false
var card := preload("res://scripts/faro_arte.gd").new()

static func found(i:int) -> bool:
	return (int(Save.data.get("flor_doors",0)) & (1<<i)) != 0

static func complete(i:int) -> bool:
	return (int(Save.data.get("flor_badges",0)) & (1<<i)) != 0

static func count() -> int:
	var n:=0
	for i in STORIES.size():
		if complete(i):
			n+=1
	return n

func map_entry(g,id:int) -> void:
	if id<0 or id>=mini(Save.data.places,10):
		return
	var z=g.trilhas
	z.open(g,id)
	if found(id/2):
		enter(g,z)

func discover(g,id:int) -> void:
	var i:=id/2
	if not found(i):
		Save.data.flor_doors |= 1<<i
		Save.store()
		g.audio.sfx("energia")

func door_x(z) -> float:
	var x:float=z.ROUTES[z.place][0]
	return x+48 if x<240 else x-48

func door_input(g,z,e:InputEvent) -> bool:
	if z.place>=10 or z.inside or not found(z.place/2):
		return false
	var click:bool=e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)
	if click and not e.pressed:
		return false
	var at:Vector2=Vector2(door_x(z),FLOOR-25)
	if e.is_action_pressed("strong") or (click and (DOOR_BUTTON.has_point(e.position) or at.distance_to(e.position)<23)):
		enter(g,z)
		return true
	return false

func enter(g,z) -> void:
	chapter=z.place/2
	still=Settings.still_camera
	ease=Settings.relaxed
	art=Sheets.texture(STORIES[chapter][1])
	age=0
	phase=Phase.SEARCH
	lights=0
	strikes=0
	guard_hp=3
	guard_x=84 if chapter%2==0 else 396
	health=5 if ease else 3
	foot=Vector2(42 if chapter%2==0 else 438,FLOOR)
	facing=1 if chapter%2==0 else -1
	floor_id=0
	velocity=0
	stride=false
	hurt=0
	invincible=0
	bite=0
	delay=0
	cooldown=0
	earned=false
	saved=true
	z.keys.clear()
	z.jump=false
	fingers.clear()
	attack=false
	jump=false
	say(STORIES[chapter][3],3.5)
	g.audio.sfx("energia")

func leave() -> void:
	chapter=-1
	fingers.clear()
	art=null

func say(line:String,duration:float) -> void:
	toast=line
	toast_time=duration

func input(g,e:InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton:
		var finger:int=-1 if e is InputEventMouseButton else e.index
		if e is InputEventScreenDrag:
			if fingers.has(finger):
				fingers[finger]=(-1 if e.position.x<62 else 1) if e.position.x<125 else 0
			return
		fingers.erase(finger)
		if not e.pressed or (e is InputEventScreenTouch and e.canceled):
			return
		if g.trilhas.PASS.has_point(e.position):
			g.trilhas.close(g)
		elif phase==Phase.WON:
			if timer>0.4:
				g.trilhas.close(g)
		elif e.position.x<125 and e.position.y>=228:
			fingers[finger]=-1 if e.position.x<62 else 1
		elif HIT.has_point(e.position):
			attack=true
		elif JUMP.has_point(e.position):
			jump=true
	elif e.is_action_pressed("jump"):
		jump=true
	elif e.is_action_pressed("attack"):
		attack=true

func ledge(i:int) -> Vector2:
	var pos:Vector2=LEDGES[chapter][i]
	if not still:
		if chapter==1 and i==1:
			pos.y+=roundf(9*sin(age*2.1))
		elif chapter==3 and i!=1:
			pos.x+=roundf(12*sin(age*1.8))
		elif chapter==4:
			pos.y+=roundf(6*sin(age*1.6+i))
	return pos

func step(g,dt:float,pad:Dictionary) -> void:
	timer+=dt
	toast_time=maxf(0,toast_time-dt)
	if phase==Phase.WON:
		if timer>4.8 or (timer>0.4 and (attack or jump)):
			g.trilhas.close(g)
		attack=false
		jump=false
		return
	var old_support:=Vector2.ZERO if floor_id==0 or floor_id<0 else ledge(floor_id-1)
	age+=dt
	if floor_id>0:
		foot+=ledge(floor_id-1)-old_support
	bite=maxf(0,bite-dt)
	delay=maxf(0,delay-dt)
	cooldown=maxf(0,cooldown-dt)
	hurt=maxf(0,hurt-dt)
	invincible=maxf(0,invincible-dt)
	var axis:float=pad.dir.x if fingers.is_empty() else fingers.values().back()
	stride=absf(axis)>0.15
	if stride:
		facing=1 if axis>0 else -1
		foot.x=clampf(foot.x+axis*200*dt,25,455)
	if floor_id>=0 and (jump or pad.get("jump",false)):
		velocity=-345
		floor_id=-1
		g.audio.sfx("pulo")
	jump=false
	var before:=foot.y
	velocity+=790*dt
	foot.y+=velocity*dt
	floor_id=-1
	if phase==Phase.SEARCH and velocity>=0:
		for i in 3:
			var pos:=ledge(i)
			if absf(foot.x-pos.x)<=34 and before<=pos.y+1 and foot.y>=pos.y:
				foot.y=pos.y
				floor_id=i+1
				if not (lights & (1<<i)):
					lights |= 1<<i
					g.audio.sfx("estrela")
					toast_time=0
				break
	if foot.y>=FLOOR:
		foot.y=FLOOR
		floor_id=0
	if floor_id>=0:
		velocity=0
	if phase==Phase.SEARCH and lights==7:
		aim()
		g.audio.sfx("energia")
	if (attack or pad.get("attack",false)) and cooldown<=0:
		bite=0.26
		cooldown=0.36
		g.audio.sfx("mordida")
	attack=false
	if phase!=Phase.SEARCH:
		duel(g)

func aim() -> void:
	phase=Phase.AIM
	timer=0
	target=foot.x
	start_x=guard_x
	strikes+=1

func warning() -> float:
	return (1.55 if strikes==1 else 1.12)+(0.55 if ease else 0.0)

func duration() -> float:
	return [1.28,0.76,0.55,1.12,1.94][chapter]

func decoys() -> Array[float]:
	return [target,wrapf(target+165,0,480),wrapf(target-165,0,480)]

func wave(i:int) -> float:
	return start_x+(1 if start_x<240 else -1)*(timer-i*0.85)*400

func guard_y() -> float:
	if chapter==3 and phase==Phase.STRIKE:
		return FLOOR-sin(PI*timer/duration())*108
	return FLOOR

func duel(g) -> void:
	if phase==Phase.AIM:
		if timer>=warning():
			phase=Phase.STRIKE
			timer=0
			g.audio.sfx("mordida")
		return
	if phase==Phase.REST:
		if bite>0 and delay<=0 and absf(foot.x-guard_x)<55 and foot.y>FLOOR-53:
			guard_hp-=1
			bite=0
			delay=0.65
			g.audio.sfx("soco")
			if guard_hp<=0:
				finish(g)
				return
			timer=maxf(timer,rest_time()-0.5)
		if timer>=rest_time():
			aim()
		return
	var u:=clampf(timer/duration(),0,1)
	var low:=foot.y>FLOOR-28
	var hit:=false
	match chapter:
		0:
			guard_x=lerpf(start_x,400 if start_x<240 else 80,u)
			hit=low and absf(foot.x-guard_x)<32
		1:
			hit=u>=0.53 and u<0.82 and absf(foot.x-target)<54
		2:
			for x in decoys():
				if absf(foot.x-x)<30:
					hit=true
		3:
			guard_x=lerpf(start_x,clampf(target,54,426),u)
			hit=u>0.8 and low and absf(foot.x-guard_x)<45
		4:
			for i in 2:
				if timer>=0.85*i and low and absf(foot.x-wave(i))<21:
					hit=true
	if hit and invincible<=0:
		health-=1
		hurt=0.26
		invincible=1.9
		g.audio.sfx("soco")
		if health<=0:
			health=5 if ease else 3
			foot=Vector2(60 if guard_x>240 else 420,FLOOR)
			velocity=0
			floor_id=0
			say("Outra chance! As luzes ficaram acesas.",1.35)
	if u>=1.0:
		phase=Phase.REST
		timer=0
		g.audio.sfx("menu")

func rest_time() -> float:
	return 3.6 if ease else 2.6

func finish(g) -> void:
	phase=Phase.WON
	timer=0
	stride=false
	foot.y=FLOOR
	earned=not complete(chapter)
	if earned:
		Save.data.flor_badges |= 1<<chapter
		Save.earn(PRIZE)
		saved=Save.store()
	g.audio.sfx("estrela")

func draw(h,g,z) -> void:
	card.draw(h,g,z,self)
