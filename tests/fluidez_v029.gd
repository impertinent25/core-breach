extends SceneTree
## Exercita a troca de atlas sem segurar referências às texturas no teste.
## --headless --audio-driver Dummy --fixed-fps 60 -s tests/fluidez_v029.gd
var checks:=0
var errors:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		errors+=1
		print("FALHA ",note)

func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._begin_play()
	var p:Player=game.player
	for skin in ["","unicornio"]:
		p.wear_outfit(skin)
		var atlas:=p.body.texture.get_instance_id()
		var parts:int=p.mat.get_shader_parameter("parts").get_instance_id()
		var kicks:=0
		for pose in ["rasteira","voadora","tesoura","crescente"]:
			p.play(pose)
			await process_frame
			await process_frame
			if kicks==0:
				kicks=p.body.texture.get_instance_id()
			check(kicks!=atlas and kicks==p.body.texture.get_instance_id(),"folha de chutes "+pose)
			check(is_instance_id_valid(atlas) and is_instance_id_valid(parts),"textura viva "+pose)
			p.play("idle")
			await process_frame
			check(p.body.texture.get_instance_id()==atlas,"retorno sem recarga "+pose)
			check(p.mat.get_shader_parameter("parts").get_instance_id()==parts,"máscara preservada "+pose)
	p.play("rasteira")
	p.wear_outfit("")
	p.play("idle")
	check(p.body.texture==Sheets.texture("isis"),"troca de roupa durante o golpe")
	p.play("voadora")
	p.become("flor")
	p.become("isis")
	check(p.body.texture==Sheets.texture("isis"),"troca de personagem durante o golpe")
	# O centro jorra primeiro e as duas laterais, somente depois.
	var s=game.segunda
	s.style=1
	s.aim=Vector2(160,27)
	s.foot=0
	p.height=0
	p.ground=0
	for z in [Actor.Z_MIN,27.0,Actor.Z_MAX]:
		p.world_z=z
		for column in 3:
			s.time=0.12 if column==1 else 0.47
			p.world_x=s._jet(column)+11.9
			check(s._hitbox(p,s.time-0.016),"dentro da fonte")
			p.world_x+=0.2
			check(not s._hitbox(p,s.time-0.016),"fora da fonte")
			p.world_x=s._jet(column)
			s.time=0.47 if column==1 else 0.12
			check(not s._hitbox(p,s.time-0.016),"fonte fora da janela de dano")
	game.queue_free()
	await process_frame
	await process_frame
	print("FLUIDEZ_V029 testes=",checks," falhas=",errors)
	quit(int(errors>0))
