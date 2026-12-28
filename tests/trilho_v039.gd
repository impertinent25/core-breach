extends SceneTree
## Valida a via decorativa sem as barracas, que esconderiam uma emenda aberta.
## Requer renderizador gráfico. Godot --script tests/trilho_v039.gd
const Atracoes:=preload("res://scripts/parque_vivo.gd")

func _init()->void:
	run.call_deferred()

func run()->void:
	var view:=SubViewport.new()
	view.size=Vector2i(960,540)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var layer:=Atracoes.new()
	view.add_child(layer)
	layer.set_process(false)
	layer.visible=true
	layer.g={"view_left":0.,"view_right":320.,"bosque":{"active":true}}
	var failures:=0
	var frames:=0
	for ratio:float in [Settings.WIDE_RATIO,1.0]:
		var width:=320./ratio
		for left:float in [0.,(320.-width)*.5,320.-width]:
			layer.g.view_left=left
			layer.g.view_right=left+width
			layer.scale=Vector2.ONE*2.*ratio
			layer.position.x=-left*Sheets.PX*layer.scale.x
			for area in [0,2,7]:
				layer.area=area
				layer.g.trem={"run":0.,"chasing":true}
				for cam:float in [0.,19.,532.,960.,3430.]:
					layer.cam=cam
					layer.t=frames*.35
					layer.queue_redraw()
					# Na corrida de unicórnio a via pertence ao plano distante.
					layer.via.visible=area==2
					if area==2:layer.via.queue_redraw()
					await process_frame
					await RenderingServer.frame_post_draw
					var im:=view.get_texture().get_image()
					for px in im.get_width():
						var x:float=(px-layer.position.x)/layer.scale.x
						var center:=layer._cota(x+roundf(cam*.18)) if area==2 else layer._track_y(x)
						var y:=roundi(center*layer.scale.y)
						var covered:=false
						for py in range(y-2,y+5):
							if im.get_pixel(px,py).a>.5:
								covered=true
								break
						if not covered:
							failures+=1
							printerr([ratio,left,area,cam,px])
							break
					frames+=1
	print("Trilho: ",frames," quadros, falhas ",failures)
	view.queue_free()
	await process_frame
	quit(1 if failures else 0)
