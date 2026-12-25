extends SceneTree
## Direção por inputs normais. -- roteiro_novo grava no diretório de QA do jogo.
var game
var z
var step:=0
var folder:=""
var direction:=0.0
var jump:=false
var output:=0
var bad:=0
var held:=true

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

func go(x:float,up:bool,target:int)->void:
	for i in 90:
		var dx:float=x-z.foot.x
		await tick(signf(dx) if absf(dx)>1.6 else 0.0,up and i==0)
		if (target==3 and z.inside) or (absf(dx)<=1.6 and z.platform==target):
			break
	if z.platform!=target:
		bad+=1
	print("APOIO ",target," passo=",step," quadro=",output," posição=",z.foot," Flor=",z.wolf)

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
	z=game.trilhas
	z.open(game,0)
	await stay(14)
	await go(84,false,0)
	await stay(26)
	await go(168,true,1)
	await stay(42)
	print("REFERENCIA ",output-1," posição=",z.foot," Flor=",z.wolf," luzes=",z.dots)
	if z.dots!=3 or absf(z.foot.x-168)>2:bad+=1
	await go(144,false,1)
	await stay(12)
	await go(186,false,1)
	await stay(24)
	await go(258,true,3)
	await stay(34)
	await go(424,true,4)
	await stay(45)
	if z.dots!=7:bad+=1
	z.close(game)
	game.queue_free()
	await process_frame
	print("PERCURSO quadros=",output," erros=",bad)
	quit(bad)
