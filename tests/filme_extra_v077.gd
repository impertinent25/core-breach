extends SceneTree
## Filma a Flor, a loba e as sete armas para comparar as poses antigas com as novas.
## godot --write-movie saida.avi --fixed-fps 60 --windowed --resolution 960x540 -s tests/filme_extra_v077.gd -- [antes] [roupa=bailarina]
## Rode com APPDATA temporário. "FILME nome quadro" diz onde cada cena começa.
const X:=preload("res://scripts/golpes_extra.gd")
const Flor:=preload("res://scripts/golpes_flor.gd")
var g
var p:Player
var alvo:Enemy
var longe:=148.

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func marca(nome:String)->void:
	seed(77)
	p.world_x=110.
	p.world_z=26.
	p.height=0.
	p.vel=Vector2.ZERO
	p.facing=1
	p.set_state(Actor.State.IDLE,"idle")
	alvo.world_x=142.
	alvo.world_z=26.
	alvo.hp=900
	print("FILME ",nome," ",Engine.get_frames_drawn())

## A companheira some só do desenho: com "visible" falso o jogo desfaz a troca para a Flor.
func esconde()->void:
	RenderingServer.canvas_item_set_visible(g.flor.get_canvas_item(),false)

func espera(n:int)->void:
	for i in n:
		await physics_frame
		alvo.world_x=clampf(alvo.world_x,longe-2.,longe+14.)
		alvo.hp=900
		esconde()

## Cada golpe começa com os dois no lugar: o alvo não cobre a pose.
func arruma()->void:
	p.world_x=112.
	p.facing=1
	alvo.world_x=longe
	alvo.height=0.
	alvo.vy=0.
	alvo.facing=-1

func run()->void:
	Settings.poses_novas=not "antes" in OS.get_cmdline_user_args()
	seed(77)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g._begin_play()
	g.wave=1
	g.group=99
	g.locked=true
	g.hud.visible=false
	g.banner_t=0.
	g.bot=func():return {"dir":Vector2.ZERO,"attack":false,"strong":false}
	p=g.player
	for a in OS.get_cmdline_user_args():
		if a.begins_with("roupa="):p.wear_outfit(a.trim_prefix("roupa="))
	esconde()
	alvo=g._add_enemy("algodao",142.,26.)
	alvo.max_hp=900
	alvo.cooldown=600.
	alvo.facing=-1
	alvo.in_view=true
	for i in 60:await physics_frame
	for arma:String in X.ARMAS:
		p.equip(arma)
		marca(arma)
		await espera(6)
		p.serie.begin(p,arma)
		for i in 10:
			arruma()
			if i>0:p.serie._next(p)
			await espera(23 if i<9 else 50)
	p.become("flor")
	p.flor_livre=true
	marca("flor")
	for id:String in X.FLOR:
		arruma()
		p.height=0.
		p.vel=Vector2.ZERO
		await espera(3)
		Flor.strike(p,id,Vector2.RIGHT)
		await espera(38)
	p.become("loba")
	longe=166.
	marca("loba")
	for id in ["bite","bite","pounce"]:
		await espera(4)
		arruma()
		p.start_move(p._flor_move(id))
		await espera(60)
	print("FILME fim ",Engine.get_frames_drawn())
	quit()
