extends SceneTree

const Forest:=preload("res://scripts/bosque.gd")
var failures:=0
var checks:=0

func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=5:push_error(detail)

func _init()->void:
	var b:=Forest.new()

	check(b.art.FLIGHT.get_size()==Vector2(512,768),"Avanço e freada com oito direções")
	check(b.art.GESTURES.get_size()==Vector2(512,512),"Quatro gestos em oito direções")
	for hz:int in [30,60,120]:
		var dt:=1.0/hz
		for ch in 5:
			b.chapter=ch
			b.friend=Vector2.INF
			b._flight_rng.seed=1143+71*ch
			b._moves.clear()
			b.friend_move=-1
			b._leg=0
			var range_x:=Vector2(INF,-INF)
			var depths:=Vector2(52,2)
			var poses:={}
			for i in 9*hz:
				b.age=i*dt
				var prev:Vector2=b.friend
				var pose:int=b.friend_pose
				b._fly(0,320,dt)
				range_x.x=minf(range_x.x,b.friend.x)
				range_x.y=maxf(range_x.y,b.friend.x)
				poses[b.friend_pose]=true
				depths.x=minf(depths.x,b.friend_z)
				depths.y=maxf(depths.y,b.friend_z)
				check(b.friend_z>=Actor.Z_MIN and b.friend_z<=Actor.Z_MAX,"Fora da faixa")
				check(b.friend.y>=53 and (ch!=0 or b.friend.y<=89),"Altura da Lume")
				check(b.friend_size>=29 and b.friend_size<=37,"Escala excessiva")
				if prev.is_finite():
					check(prev.distance_to(b.friend)<420*dt,"Salto de posição")
					check(pose<0 or b.friend_pose<0 or pose==b.friend_pose,"Sem pose de passagem")
			check(depths.x<14 and depths.y>38,"Faltou atravessar os planos")
			check(poses.size()==3,"Faltou inclinação ou freada")
			var frozen:Vector2=b.friend
			b._fly(0,320,0)
			check(b.friend==frozen,"Voo em pausa")
			check(range_x.y-range_x.x>110,"Percurso horizontal autônomo")
			for j in 6*hz:
				b.age+=dt
				var last:Vector2=b.friend
				b._fly(500,320,dt)
				check(last.distance_to(b.friend)<300*dt,"Retorno sem teleporte")
			check(b.friend.x>500 and b.friend.x<820,"Retorno ao cenário visível")
	b._moves.clear()
	for cycle in 10:
		var seen:={}
		for i in Forest.Flight.size():
			var old:int=b.friend_move
			b.friend_move=b._next_move()
			check(old!=b.friend_move and not seen.has(b.friend_move),"Não repetir até esgotar a rodada")
			seen[b.friend_move]=true
		check(seen.size()==7,"Sete manobras")
	var frames:={}
	b.friend=Vector2.INF
	b._moves.clear()
	b._leg=0
	for j in 60*60:
		b.age=j/60.
		b.quip_time=2.4-j/60. if j<144 else 0.0
		b._fly(0,320,1./60)
		frames[b.friend_gesture]=true
	check(frames.size()==9,"Oito poses de gesto e voo neutro")
	print("FANTASMAS_V043 ",checks," verificações, ",failures," falhas")
	quit(1 if failures else 0)
