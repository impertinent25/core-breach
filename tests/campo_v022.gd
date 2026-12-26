extends SceneTree
## Direção por inputs normais. -- roteiro_novo grava no diretório de QA do jogo.
var game
var step:=0
var folder:=""
var direction:=0.0
var jump:=false
var output:=0
var bad:=0
var held:=true
var high:=false
var landings:=0
var last:=0.0

func _init()->void:
	Save.on=false
	Save.base="user://ensaio_022_"
	run.call_deferred()

func read_pad()->Dictionary:
	return {"dir":Vector2(direction,0.0),"jump":jump,"jump_held":held}

func tick(dx:float=0.0,tap:bool=false)->void:
	direction=dx
	jump=tap
	game._physics_process(1.0/60)
	step+=1
	var f=game.flor
	if step>1 and absf(f.world_x-last)>7.0:
		bad+=1
	last=f.world_x
	if f.height<=0.0 and (f.ground>0.0)!=high:
		high=not high
		landings+=1
	if step%30==0:
		var p=game.player
		print("CAMPO ",step/2," ",Vector3(p.world_x,p.ground,p.height)," Flor ",Vector3(f.world_x,f.ground,f.height))
	if step%2==0 and folder!="":
		await process_frame
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		if im.save_png(folder.path_join("%04d.png"%output))!=OK:
			bad+=1
		output+=1

func stay(n:int)->void:
	for i in n:
		await tick()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		var name:=args[0]
		folder=ProjectSettings.globalize_path("res://../../qa_v022/"+name)
		if not name.is_valid_identifier() or DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
			quit(2)
			return
	seed(22)
	Save.data=Save.blank()
	Settings.still_camera=false
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.bot=read_pad
	game._begin_play()
	game.trilhas.visited=game.point
	game.go_timer=0
	game.banner_t=0
	game.hud.curtain=0
	var stage:=args.size()<2 or args[1]!="livre"
	if stage:
		game.add_platform("tablado",120,21,0)
	await stay(20)
	for t in 75:
		await tick(1.0,t==16)
	await stay(80)
	for t in 32:
		await tick(-1.0)
	await stay(32)
	for t in 82:
		await tick(1.0)
	await stay(40)
	for t in 120:
		await tick(-1.0,t==19)
	await stay(44)
	if stage and landings!=2:
		bad+=1
	print("POUSOS ",landings)
	game.queue_free()
	await process_frame
	print("CAMPO quadros=",output," erros=",bad)
	quit(bad)
