extends SceneTree
## godot --headless -s tests/lapis_v041.gd
## Opcional: informar a pasta assets/sprites da v040 após -- para comparar o restante.
const STEP := 1./60.
const FX := preload("res://scripts/carga_fx.gd")
var checks := 0
var failures := 0
var p:Player

func _init() -> void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr(label)

func connected(frame:Image,tip:Vector2i,chest:Vector2)->bool:
	# A silhueta da ponta à manga deve ser contínua, mesmo nas luvas.
	var bitmap:=BitMap.new()
	bitmap.create_from_image_alpha(frame,.5)
	for outline in bitmap.opaque_to_polygons(Rect2i(0,0,176,124),.5):
		if Geometry2D.is_point_in_polygon(chest,outline):
			for i in range(-4,5):
				for j in range(-4,5):
					if Geometry2D.is_point_in_polygon(Vector2(tip)+Vector2(i,j),outline):
						return true
	return false

func atlas(path:String)->void:
	var img:=Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/"+path))
	var strip:=Rect2i(0,124*13,176*8,124)
	var seq:=img.get_region(strip)
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:
		var old:=Image.load_from_file(args[0].path_join(path))
		check(old.get_region(strip).get_data()!=seq.get_data(),path+" oito poses")
		old.blit_rect(seq,Rect2i(Vector2i.ZERO,strip.size),strip.position)
		# Os 8 espaços vazios no fim da folha agora abrigam a arma de água.
		var jet:=Rect2i(1408,6200,1408,124)
		old.blit_rect(img,jet,jet.position)
		check(old.get_data()==img.get_data(),path+" preserva demais quadros")
	if path=="isis_pecas.png":return
	# A ponta do lápis precisa ficar além da silhueta do rosto em cada pose.
	var ends:=[Vector2i(121,62),Vector2i(117,49),Vector2i(118,41),Vector2i(142,70),
		Vector2i(145,97),Vector2i(135,108),Vector2i(135,98),Vector2i(126,84)]
	# O tronco avança no arremate e volta ao eixo antes da guarda.
	var shoulders:=[Vector2(68,82),Vector2(69,82),Vector2(76,81),Vector2(85,87),
		Vector2(85,87),Vector2(85,87),Vector2(78,84),Vector2(75,83)]
	for i in ends.size():
		var point:Vector2i=ends[i]+Vector2i(i*176,0)
		var opaque:=0
		for y in range(-4,5):
			for x in range(-4,5):
				if seq.get_pixelv(point+Vector2i(x,y)).a>.5:opaque+=1
		check(opaque>=4,path+" ponta "+str(i))
		check(connected(seq.get_region(Rect2i(i*176,0,176,124)),ends[i],shoulders[i]),path+" empunhadura "+str(i))
	check(FX.FOCUS.lapis.distance_to(Vector2(ends[2])-Vector2(72,106))<=1.,path+" brilho na ponta")

func gesture(side:int,n:int)->void:
	p.become("isis")
	p.equip("martelo")
	p.bag.clear()
	p.sync_bag()
	p.give_toy("lapis")
	p.facing=side
	var initial:=p.toy_uses
	for i in n:
		p.tick(STEP,{"dir":Vector2.ZERO,"strong":i==0,"strong_held":true})
		p.sync_view()
		var k:=0 if i<17 else (1 if i<35 else 2)
		check(p.charging and p.body.frame==208+k and p.body.flip_h==(side<0),"pose de carga")
		var ref:Vector2=[Vector2(49,-44),Vector2(45,-57),Vector2(46,-65)][k]
		check(preload("res://scripts/poses62.gd").grip("lapis",p.charge).distance_to(ref)<1.,"ponta na carga")
	p.tick(STEP,{"dir":Vector2.ZERO,"strong_released":true})
	check(p.anim=="p3" and p.move.has("charged")== (n>=14),"soltura")
	var seen:={}
	for i in 38:
		p.sync_view()
		if p.anim=="p3":
			seen[p.body.frame]=true
			check(p.body.flip_h==(side<0),"facing")
		p.tick(STEP,{"dir":Vector2.ZERO})
	check(seen.has(211) and seen.has(215) and seen.has(207),"golpe e recuperação")
	# Sem inimigo, o toque curto não gasta uso. A carga gasta um ao soltar.
	check(p.toy_uses==initial-int(n>=14),"desgaste do lápis")
	check(p.anim=="idle","retorno à guarda")

func run()->void:
	atlas("isis.png")
	atlas("isis_pecas.png")
	var count:=0
	for file in DirAccess.get_files_at("res://assets/sprites/roupas"):
		if file.begins_with("isis_") and file.ends_with(".png"):
			atlas("roupas/"+file)
			count+=1
	check(count>=30,"trajes")
	Save.data=Save.blank()
	p=Player.new()
	root.add_child(p)
	p.setup(110,28)
	for look in ["","heroina","unicornio","abobora"]:
		p.wear_outfit(look)
		for side in [-1,1]:
			for frames in [5,30,75]:
				gesture(side,frames)
	p.queue_free()
	await process_frame
	print("LAPIS_V041 checks=",checks," falhas=",failures)
	quit(1 if failures else 0)
