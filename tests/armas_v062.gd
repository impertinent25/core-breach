extends SceneTree
## Exercita a entrada normal e os alvos reais do jogo com as duas orientações.
const DT:=1./60.
var g
var p:Player
var pad:={"dir":Vector2.ZERO,"attack":false,"strong":false}
var checks:=0
var errors:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<9:printerr("SÉRIE ",label)

func stage(face:int)->Enemy:
	seed(611)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	g._begin_play()
	g.wave=1
	g.group=99
	g.locked=true
	p=g.player
	p.world_x=150.-face*56
	p.world_z=26.
	p.facing=face
	g.flor.world_x=p.world_x-face*60.
	var e:Enemy=g._add_enemy("algodao",p.world_x+face*26.,26.)
	e.facing=-face
	e.in_view=true
	return e

func dispose()->void:
	g.bot=Callable()
	g.queue_free()
	await process_frame

func run()->void:
	for weapon in Armas.ORDER+["lapis","agua"]:
		for face in [1,-1]:
			var e:=stage(face)
			if weapon in ["lapis","agua"]:p.give_toy(weapon)
			else:p.equip(weapon)
			var base:=p.toy_uses
			var poses:={}
			var count:=0
			var flow:=p.serie
			var peak:=0.
			var cadence:=16
			for n in 320:
				pad.strong=n==0 and weapon=="martelo"
				pad.attack=not pad.strong and n%cadence==0 and flow.index<10 and flow.finals==0
				if pad.attack or pad.strong:count+=1
				g._physics_process(DT)
				check(flow.index<=count,"um avanço por toque")
				if p.state==Actor.State.ATTACK and p.move.has("serie"):
					poses[p.move.serie]=p.anim
					check(p.move.arma_serie==weapon,"arma em uso")
				peak=maxf(peak,p.height)
			print(weapon," ",face," gestos ",poses.values()," efeito ",flow.finals," pico ",peak," custo ",base-p.toy_uses)
			check(poses.size()==10,"dez gestos")
			check(weapon=="agua" or peak>10,"subida")
			check(flow.finals==1,"um final")
			check(p.height==0 and p.state!=Actor.State.ATTACK,"retorno")
			if base>0:check(base-p.toy_uses==10,"desgaste por ataque")
			await dispose()
	for gear in ["lapis","agua"]:
		stage(1)
		p.give_toy(gear)
		var capacity:=p.toy_uses
		check(capacity>=10,"carga habitual")
		p.wear(gear,capacity-2)
		for frame in 100:
			pad.attack=frame in [0,16,63]
			g._physics_process(DT)
			if frame==56:
				check(not p.armed() and p.serie.index==0 and p.serie.finals==0,"esgotada")
			if frame==70:check(p.move.get("arma_serie","")=="soco","recomeça no soco")
		await dispose()
	stage(1)
	var heavy:={}
	for frame in 100:
		pad.strong=frame in [0,17,40]
		g._physics_process(DT)
		if p.state==Actor.State.ATTACK:heavy[p.anim]=true
	check(heavy.has("s1") and heavy.has("s2") and heavy.has("s3"),"forte triplo")
	print("fortes ",heavy.keys())
	await dispose()
	await create_timer(1.25,true,false,true).timeout
	print("ARMAS62 ",checks," falhas ",errors)
	quit(int(errors!=0))
