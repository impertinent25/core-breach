extends SceneTree
## --script res://tests/amizade_v017.gd [-- <nova pasta em provas_v020>]
var g
var a
var p:Player
var e:Enemy
var pad:={"dir":Vector2.ZERO,"run":false,"attack":false,"strong":false,"jump":false,"jump_held":false,"special":false,"dodge":false,"toy":false,"toy_next":false,"toy_prev":false}
var out:=""
var bad:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,context:String)->void:
	if not ok:
		bad+=1
		print("FALHA ",context)

func step(prompt:=false)->void:
	pad.special=prompt
	g._physics_process(1.0/60)

func snap(tag:String)->void:
	if out=="":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(tag+".png"))==OK,tag)

func ready()->void:
	a.cancel()
	a.dry=7
	a.rest=0
	p.become("isis")
	p.meter=10
	p.hp=6
	p.world_x=116
	p.world_z=26
	p.bag.clear()
	p.sync_bag()
	p.invuln=0
	p.special_deck.assign([2,1,0])
	g.hitstop=0
	g.flor.world_x=78
	g.flor.world_z=27
	g.flor.moon=0
	g.flor.show()
	for old in g.enemies:
		old.free()
	g.enemies.clear()
	e=g._add_enemy("chiclete",244,26)
	e.hp=99
	e.max_hp=99
	e.stun(5)
	g._view_all()

func verify()->void:
	ready()
	p.meter=9
	step(true)
	check(not a.active and a.dry==7 and p.special_card==-1,"sem energia")
	ready()
	g.flor.hide()
	step(true)
	check(not a.active and p.meter==0,"sem dupla")
	ready()
	step(true)
	check(a.active and p.special_card==0 and p.meter==0 and p.special_deck==[2,1],"especial original")
	var old:float=a.age
	paused=true
	step()
	check(a.age==old,"pausa")
	paused=false
	for i in 77:
		step()
		if i in [10,22,30,40,47,55]:
			await snap("coracao%02d"%i)
	check(not a.active and a.connects==1 and p.hp==7,"golpe único e cura")
	for i in 42:
		step()
	check(p.meter==0 and p.special_card==0 and p.special_deck==[2,1],"sem custo extra")
	ready()
	a.rest=2
	step(true)
	check(not a.active and a.rest==1,"recarga")
	ready()
	p.give_toy("agua")
	p.special_deck.assign([1])
	Settings.still_camera=true
	step(true)
	check(a.active and p.special_card==1 and p.meter==0,"onda")
	for i in 30:
		step()
	await snap("reduzido")
	e.invuln=1.5
	for i in 50:
		step()
	check(not a.active and a.connects==1,"escudo")
	ready()
	p.equip("foice")
	p.special_deck.assign([2])
	step(true)
	check(a.active and p.special_card==2 and p.meter==0,"arma")
	g._set_mode(g.Mode.TALK)
	check(not a.active and not a.visible,"diálogo")
	g._set_mode(g.Mode.PLAY)
	ready()
	step(true)
	p.dead=true
	a.step(0.01)
	check(not a.active,"morte")
	p.dead=false
	ready()
	e.phase_t=2.0
	a.begin()
	check(not a.active,"fase de chefe")
	e.phase_t=0
	a.dry=0
	a.rng.seed=10
	seed(568)
	var expected:=randi()
	seed(568)
	var total:=0
	var latest:=-10
	for i in 500:
		a.begin()
		if a.active:
			check(i-latest>=3 and i-latest<=10 if total>0 else true,"limites")
			total+=1
			latest=i
			a.cancel()
	check(total>40 and total<120 and randi()==expected,"RNG independente")
	print("AMIZADE_V017 em 500=",total," falhas=",bad)

func run()->void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		var tag:=OS.get_cmdline_user_args()[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v020/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func()->Dictionary:return pad
	g._begin_play()
	g.hud.curtain=0
	g.locked=true
	g.wave=99
	g.point=8
	g.go_timer=0
	p=g.player
	a=g.amizade
	await verify()
	g.queue_free()
	await process_frame
	quit(int(bad!=0))
