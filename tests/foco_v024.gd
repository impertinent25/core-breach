extends SceneTree
## Teste gráfico. Usa o alfa das poses que o Godot de fato selecionou.
## As duas estrelas visíveis ficam nos filmes 0 e 3. As demais luzes são pontuais.
const RADIUS:=64.0
var cache:={}
var closest:=RADIUS
var index:=-1
var overlaps:=0
var drawn:=0
var failures:=0

func distance_to_sprite(s:Sprite2D,source:Vector2)->float:
	var pt:Vector2=s.transform.affine_inverse()*source
	var r:=s.get_rect()
	var radius:=Vector2(RADIUS,RADIUS)/s.scale.abs()
	var square:=r.intersection(Rect2(pt-radius,2*radius))
	if not square.has_area():
		return RADIUS
	var file:=s.texture.resource_path
	if not cache.has(file):
		var img:=s.texture.get_image()
		if not img:
			failures+=1
			return 0
		if img.is_compressed() and img.decompress()!=OK:
			failures+=1
			return 0
		cache[file]=img
	var image:Image=cache[file]
	var corner:=s.frame_coords*Vector2i(r.size)
	var top:=Vector2i((square.position-r.position).floor())
	var end:=Vector2i((square.end-r.position).ceil())
	var best:=RADIUS*RADIUS
	for y in range(top.y,mini(end.y,int(r.size.y))):
		for x in range(top.x,mini(end.x,int(r.size.x))):
			if image.get_pixelv(corner+Vector2i(x,y)).a>0.25:
				var local:=Vector2(x+.5,y+.5)+r.position
				best=minf(best,source.distance_squared_to(s.transform*local))
	return sqrt(best)

func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	var lights=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sonhos/v024/luzes.json"))
	var cast:=preload("res://scripts/elenco.gd").new()
	root.add_child(cast)
	Save.data=Save.blank()
	Save.data.places=10
	var collection:=[""]+Loja.ids()
	var combinations:={}
	for i in collection.size():
		Save.data.outfit=collection[i]
		Save.data.flor_look=i%6
		Save.data.scarf=(i/6)%4
		combinations[Vector2i(i%6,(i/6)%4)]=true
		if not cast.prepare():
			quit(3)
			return
		cache.clear()
		for id in 4:
			for n in 180:
				cast.display(id,n)
				if id==1:
					continue
				var duo:=0
				for key in cast.bodies:
					var s:Sprite2D=cast.bodies[key]
					if not s.visible or str(key).begins_with("coracao"):
						continue
					duo+=1
					if not s.texture or s.get_rect().size.y<120:
						failures+=1
					if str(key).begins_with('flor'):
						if (s.get_child_count()>0)!=(Save.data.scarf>0):
							failures+=1
						if s.get_child_count()>0:
							var band:Sprite2D=s.get_child(0)
							if band.frame!=s.frame or band.offset!=s.offset or band.get_rect().size!=s.get_rect().size:
								failures+=1
					if id==2:
						continue
					var a:Array=lights[id][n]
					var d:=distance_to_sprite(s,Vector2(float(a[0]),float(a[1])))
					if d<closest:
						closest=d
						index=id*180+n
					if d<15.5:
						overlaps+=1
				if duo!=2:
					failures+=1
				drawn+=duo
		cast.clear()
		await process_frame
	print("FOCO trajes=",collection.size()," pares=",combinations.size()," poses=",drawn," minimo_px_ate_64=",closest," quadro=",index," toques=",overlaps," falhas=",failures)
	cast.queue_free()
	await process_frame
	quit(int(overlaps>0 or failures>0 or drawn!=31*540*2 or combinations.size()!=24))
