extends SceneTree

const ForestArt:=preload("res://scripts/bosque_arte.gd")
var art:=ForestArt.new()
var errors:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func _init()->void:
	check(ForestArt.SPIRITS.get_size()==Vector2(512,384),"Atlas 8 direções × 3 estilos × 2 expressões")
	for hz in [30,60,120]:
		art.reset_poses()
		art.t=0
		var last:=art._turn(0,0)
		check(last==3,"Frente")
		var columns:={3:true}
		for target in [2,4,-2,0]:
			for step in hz:
				art.t+=1.0/hz
				var frame:=art._turn(0,target)
				columns[frame]=true
				check(posmod(last-frame,8) in [0,1,7],"Não saltar vistas")
				check(art._turn(0,target)==frame,"Pausa e redesenho")
				last=frame
			check(last==posmod(3+target,8),"Destino correto")
		check(columns.size()==8,"Volta completa")
		for step in hz:
			art.t+=1.0/hz
			check(art._turn(0,0.5+0.08*sin(step))==3,"Sem tremer no limite")
		check(art._turn(1,-1)==2,"Segundo ator independente")
		art.reset_poses()
		check(art._turn(1,1)==4,"Reentrada sem pose da cena antiga")
	var echo:={"record":[Vector2(0,0),Vector2(5,1),Vector2(-5,1)],"delay":1.0/60,"echo":Vector2(5,1)}
	check(art._echo(echo)>0,"Eco acompanha gravação atrasada")
	echo.delay=0
	echo.echo=echo.record.back()
	check(art._echo(echo)<0,"Echo vira no retorno")
	print("FANTASMAS_V033 ",checks," verificações, ",errors," falhas")
	quit(1 if errors else 0)
