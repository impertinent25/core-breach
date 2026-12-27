extends "res://tests/chefes_v027.gd"
## Verifica o limite do golpe e do tronco nas duas direções, sem depender
## do tempo de uma captura nem da frequência de apresentação do monitor.
func run()->void:
	for i in IDS.size():
		setup(i,false)
		current=IDS[i]
		var x:=e.world_x
		var z:=e.world_z
		p.facing=1
		p.world_z=z
		p.height=e.height
		p.move={"reach":32.0,"top":40.0,"tall":30.0}
		p.already_hit.clear()
		p.world_x=x-e.half_width-31
		expect(g._touches(p,e),"primeiro pixel do tronco")
		p.world_x-=2
		expect(not g._touches(p,e),"não atingir o mecanismo atrás do chefe")
		p.world_x+=3
		p.world_z=z+Actor.Z_TOL+e.deep+0.1
		expect(not g._touches(p,e),"fora da profundidade")
		p.world_z=z
		if i==4:
			e.fit_arena(x-5,x+315,x,DT)
			expect(e.world_x==x,"núcleo imóvel")
		else:
			e.world_x=2
			for j in 30:
				var previous:=e.world_x
				e.fit_arena(0,320,previous,DT)
				expect(absf(e.world_x-previous)<=2.01,"aproximação da margem")
			expect(e.world_x==46,"margem esquerda")
			e.world_x=39
			e.fit_arena(0,320,46,DT)
			expect(e.world_x==46,"não atravessar borda no avanço")
			e.world_x=x
			e.start_move(e.info.move)
			e.hold_frame(2)
			for face in [-1,1]:
				e.facing=face
				e.sync_view()
				expect(signf(e.hurt_box().get_center().x-x)==face,"peito acompanha golpe")
				if i==1:
					g._on_enemy_shot(e)
					expect(g.enemy_shots.size()==3,"leque")
					for drop in g.enemy_shots:
						expect(drop.x==x+39*face and drop.z==z,"origem no bico")
					for j in 15:
						g._tick_enemy_shots(DT)
					for drop in g.enemy_shots:
						expect(drop.z==drop.lane,"faixa de impacto")
						drop.node.queue_free()
					g.enemy_shots.clear()
				else:
					p.invuln=0
					p.world_x=x+face*(e.move.reach+p.half_width-1)
					expect(g._touches(e,p),"extremo do golpe")
					p.world_x+=face*2
					expect(not g._touches(e,p),"alcance excedido")
		g.queue_free()
		await process_frame
	await create_timer(0.35,true,false,true).timeout
	print("CORPOS_V029 verificações=",checks," falhas=",failures)
	quit(int(failures>0))
