extends SceneTree
## Filma a série completa de dez golpes da Isis, roupa clássica, um algodão, mesma semente.
## Só usa o que já existia antes da v077: serve para comparar versões.
## godot --write-movie saida.avi --fixed-fps 60 --windowed --resolution 960x540 -s tests/filme_v077.gd
## Rode com APPDATA temporário. "FILME inicio n" diz em que quadro do vídeo a luta começa.
const RITMO:=14
var g
var n:=-1

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func comando()->Dictionary:
	n+=1
	# Semente logo antes do primeiro toque: a série abre igual nas duas versões.
	if n==30:seed(77)
	return {"dir":Vector2.ZERO,"attack":n>=30 and n%RITMO==2 and n<30+RITMO*10,"strong":false}

func run()->void:
	seed(77)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g._begin_play()
	g.wave=1
	g.group=99
	g.locked=true
	g.hud.visible=false
	g.banner_t=0.
	var p:Player=g.player
	p.world_x=110.
	p.world_z=26.
	p.facing=1
	g.flor.world_x=40.
	var e:Enemy=g._add_enemy("algodao",138.,26.)
	e.hp=90
	e.max_hp=90
	e.cooldown=60.
	e.facing=-1
	e.in_view=true
	# A cortina de entrada abre antes de a luta contar.
	for i in 60:await physics_frame
	seed(77)
	print("FILME inicio ",Engine.get_frames_drawn())
	g.bot=comando
	var golpes:=[]
	p.attack_started.connect(func(a):golpes.append(a.anim))
	while n<260:await physics_frame
	print("FILME fim ",Engine.get_frames_drawn()," ",golpes," finais ",p.serie.finals)
	quit(int(golpes.size()!=10 or p.serie.finals!=1))
