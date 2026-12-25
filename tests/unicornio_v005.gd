extends SceneTree
## Verificação funcional de todas as posições das folhas e do provador.
## A opção parcial aceita a folha original de combate enquanto o lote roda.
var g
var p
var preview := OS.get_cmdline_user_args().has("parcial")

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check_sheet(id: String, count: int) -> void:
	p.become(id)
	p.wear_outfit("unicornio")
	p.sync_view()
	var md := Sheets.meta(id)
	var w := int(md.w)
	var h := int(md.h)
	var im: Image = p.body.texture.get_image()
	assert(im.get_size()==Vector2i(w*int(md.cols),h*int(md.rows)))
	assert(p.body.texture.resource_path==Sheets.dress_path(id,"unicornio"))
	var seen := {}
	var edges := []
	for action in md.anims:
		var a: Dictionary = md.anims[action]
		p.play(action,true)
		for i in int(a.n):
			p.hold_frame(i)
			p.sync_view()
			var k := Sheets.frame_at(a,i)
			assert(p.body.frame==k)
			assert(p.mat.get_shader_parameter("close_grid")==Vector2.ZERO)
			if seen.has(k):
				continue
			seen[k]=true
			var rect := Rect2i((k%int(md.cols))*w,floori(float(k)/float(md.cols))*h,w,h)
			var bb := im.get_region(rect).get_used_rect()
			assert(bb.has_area(),action+" "+str(i))
			if bb.position.y==0 or bb.position.x==0 or bb.end.x==w or bb.end.y==h:
				edges.append(k)
	assert(seen.size()==count)
	print("UNICORNIO_ANIMS ",id," ",md.anims.size()," poses ",seen.size()," bordas ",edges)

func run() -> void:
	Save.data = Save.blank()
	Save.data.outfits.append("unicornio")
	Save.data.outfit = "unicornio"
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	p = g.player
	g.show_stage("roupas")
	assert(Loja.row("unicornio")==11 and Loja.OUTFITS[10][2]==65)
	assert(Sheets.dressed=="unicornio")
	var im: Image = p._look_color.get_image()
	assert(im.get_size()==Vector2i(1408,992))
	assert(p._look_parts.get_size()==p._look_color.get_size())
	var seen := {}
	for i in 16:
		p.hold_frame(i)
		p.sync_view()
		assert(p.body.frame==i)
		var tile := im.get_region(Rect2i((i%4)*352,floori(i/4.0)*248,352,248))
		var box := tile.get_used_rect()
		var fit := Rect2((Vector2(box.position)*0.5-Vector2(72,106))*p.grow+p.position*1.5,Vector2(box.size)*p.grow*0.5)
		assert(fit.has_area() and fit.position.x>=1 and fit.end.x<210 and fit.position.y>30 and fit.end.y<229,str(fit))
		seen[hash(tile.get_data())]=true
	assert(seen.size()==16)
	var card := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/vitrine.png"))
	if card != null:
		assert(card.get_region(Rect2i(138,53,46,53)).get_used_rect().position.y==1)
	print("UNICORNIO_PROVADOR ",seen.size())
	g.show_stage("jogo")
	if not preview:
		check_sheet("isis",808)
	check_sheet("loba",56)
	p.become("isis")
	p.wear_outfit("")
	p.sync_view()
	assert(p.body.texture.resource_path.ends_with("/sprites/isis.png"))
	print("UNICORNIO_OK ", "parcial" if preview else "completo")
	g.queue_free()
	await process_frame
	quit()
