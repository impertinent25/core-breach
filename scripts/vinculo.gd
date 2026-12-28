extends RefCounted
## Motivo recorrente: Flor acolhe a estrela de Isis. Camada entre fundo e elenco.
const AR:=preload("res://scripts/atmosfera.gd")
const LUME:=preload("res://assets/bosque/fantasmas_v043.png")
const FLOR:=preload("res://assets/flor_v048/original.png")

static func estrela(w:CanvasItem,at:Vector2,a:float,r:int)->void:
	if a<.01:return
	var p:=at.round()
	AR.glow(w,p,Vector2.ONE*r*3.4,Color(1.,.61,.16,.52*a))
	for j in range(-r,r+1):
		var dx:=roundi(pow(1.-absf(float(j)/r),2.2)*r)
		w.draw_rect(Rect2(p.x-dx,p.y+j,dx*2+1,1),Color(1.,.66,.19,a))
		if dx>1:w.draw_rect(Rect2(p.x-dx+2,p.y+j,dx*2-3,1),Color(1.,.98,.78,a))

static func pintar(w:CanvasItem,shot:int,n:int,elenco:Array)->void:
	var s:=n/30.
	var menina:=Vector2(153,215)
	var loba:=Vector2(274,216)
	for key in elenco:
		if key[0]=="isis":menina=Vector2(key[2],key[3])
		elif str(key[0]).begins_with("flor"):loba=Vector2(key[2],key[3])
	match shot:
		0,2:
			var volta:=shot==0
			var u:=smoothstep(3.45,5.04,s) if volta else smoothstep(.64,2.43,s)
			if u<=0. or u>=1.:return
			var menina_mao:=menina+Vector2(26,-30)
			var pata:=loba+Vector2(-22,-20)
			var a:=pata if volta else menina_mao
			var b:=menina_mao if volta else pata
			for j in 7:
				var v:=clampf(u-.031*j,0.,1.)
				var p:=a.lerp(b,v)-Vector2(0,37*sin(v*PI))
				estrela(w,p,minf(1.,sin(v*PI)*3.)*(1.-j*.14),8 if j==0 else 2)
		1:
			var op:=smoothstep(4.18,4.59,s)
			if op<.01:return
			for j in 4:
				var right:=j>1
				var side:=1. if right else -1.
				var a:=Vector2(235.+side*64.,76.+(j%2)*6.)
				var b:=Vector2([34,130,347,428][j],[145,136,134,143][j])
				var last:=a
				for k in range(1,21):
					var u:=k*.05
					var p:Vector2=a.lerp(b,u)-Vector2(0,sin(u*PI)*(25.+absf(a.x-b.x)*.26))
					p=p.round()
					w.draw_line(last,p,Color(.12,.04,.18,op),3.)
					w.draw_line(last,p,Color(.97,.27,.36,op),1.)
					if k==posmod(int(s*21)+j*3,20)+1:estrela(w,p,op,3)
					last=p
				w.draw_rect(Rect2(a-Vector2(3,4),Vector2(6,8)),Color(.39,.11,.25,op))
				estrela(w,a,op,2)
				estrela(w,b,op,4)
		3:
			var u:=smoothstep(2.5,5.5,s)
			if u<=0:return
			var v:=smoothstep(3.04,5.5,s)
			var x:=lerpf(loba.x,480.,u)
			var wave:=absf(sin(s*7.))
			var f:=int(s*10)%8
			var p:=Vector2(x,215.-wave*6.).round()
			w.draw_texture_rect_region(FLOR,Rect2(p-Vector2(43,29),Vector2(86,38)),Rect2(f*66,180,66,60),Color(.12,.04,.21,.74*smoothstep(0.,.17,u)))
			if v<=0:return
			var at:=Vector2(418.-22.*sin(v*PI),119.+sin(s*5.)*4.-v*38.).round()
			AR.glow(w,at,Vector2(49,49),Color(.65,.87,1.,.44*v))
			var col:=1 if v<.29 else 2 if v<.48 else 3 if v<.7 else 4 if v<.83 else 5
			w.draw_texture_rect_region(LUME,Rect2(at-Vector2(25,25),Vector2(50,50)),Rect2(64*col,384 if v<.52 else 0,64,64),Color(1.,1.,1.,minf(1.,v*5.)))
			for j in 4:
				estrela(w,at+Vector2(7.-j*5.,25.+j*6.),.64*v,1+j%2)
