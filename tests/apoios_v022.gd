extends "res://tests/trilhas_v014.gd"
## --script res://tests/apoios_v022.gd [-- <pasta nova em provas_v022>]
var frames:=0
var longest:=0.0
var solo:=0
var air:=0
var sniffed:=0
var independent:=0

func step(dx:=0.0,pressed:=false)->void:
	var old:Vector2=z.wolf
	super.step(dx,pressed)
	frames+=1
	var length:float=z.wolf.distance_to(old)
	longest=maxf(longest,length)
	check(length<9,"descontinuidade %s %s %s"%[z.place,z.age,length])
	var b:int=z.guia.base
	if b>=0:
		solo+=1
		if b==0:
			check(z.wolf.y==z.FLOOR_Y,"chão")
		else:
			var at:Vector2=z.location(b)
			check(z.solid(b) and at.y==z.wolf.y and absf(z.wolf.x-at.x)<=20.01,"patas")
		if z.guia.sniff>0:
			sniffed+=1
	else:
		air+=1
		check(z.guia.pose=="jump","andou no ar")
	if z.platform>0:
		var pos:Vector2=z.location(z.platform)
		check(z.solid(z.platform) and z.foot.y==pos.y and absf(z.foot.x+z.lean-pos.x)<=24.01,"solas")
	if b!=z.platform:
		independent+=1

func wait_for(n:int)->void:
	for i in n:
		step()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v022/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	Save.on=false
	Save.base="user://apoios22_"+str(Time.get_ticks_usec())+"_"
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func()->Dictionary:return pad
	z=g.trilhas
	Save.data.places=10
	Save.on=true
	g.hud.curtain=0
	var bank:=0
	for repeat in 2:
		Settings.still_camera=repeat==1
		for i in 10:
			z.open(g,i)
			wait_for(12)
			var row:Array=z.ROUTES[i]
			travel(row[0],false,0)
			travel(row[1].x,true,1)
			var diff:float=z.foot.x-z.location(1).x
			for j in 142:
				step()
				check(absf(z.foot.x-z.location(1).x-diff)<0.01,"arrasto da ponte")
				if not repeat and i in [0,2] and j in [1,22,42,64,85,132]:
					await snap("ponte%02d_%03d"%[i,j])
			for edge in [-1,1]:
				while (z.foot.x-z.location(1).x)*edge<27:
					step(edge)
					if z.platform!=1:
						break
				check(z.platform==1,"borda")
				wait_for(6)
				if not repeat and i==0:
					await snap("borda%d"%edge)
			travel(z.location(1).x,false,1)
			travel(row[2].x,true,3)
			wait_for(80)
			if not repeat and i in [0,1,3,9]:
				await snap("arco%02d"%i)
			travel(row[4].x,true,4)
			wait_for(88)
			check(z.dots==7,"baú")
			if not repeat and i in [0,1,3,9]:
				await snap("bau%02d"%i)
			var away:=1.0 if row[4].x<240 else -1.0
			for j in 68:
				step(away)
			wait_for(145)
			check(z.platform==0 and z.guia.base>=0 and not z.inside,"retorno %d p=%d flor=%d"%[i,z.platform,z.guia.base])
			z.close(g)
			var frozen:Vector2=z.wolf
			z.step(g,1.0,pad)
			check(frozen==z.wolf,"fechada")
		if repeat==0:
			bank=Save.data.wallet
		check(Save.data.wallet==bank and Save.data.luzes.size()==30,"30 estrelas sem duplicação")
	check(air>0 and sniffed>0 and independent>0,"autonomia")
	Save.on=false
	print("APOIOS22 frames=",frames," salto=",air," apoio=",solo," farejo=",sniffed," independente=",independent," desloc_max=",longest," luzes=",Save.data.luzes.size()," banco=",bank," erros=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
