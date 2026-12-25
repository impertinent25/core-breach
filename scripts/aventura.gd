extends Node2D
## Dicas em uma faixa curta. Desaparecem antes do primeiro combate.
var g
var touch
var scarf: Node2D

func _init(game, controls) -> void:
	g = game
	touch = controls
	scarf = Node2D.new()
	g.flor.add_child(scarf)
	scarf.draw.connect(_scarf)

func _process(_dt: float) -> void:
	queue_redraw()
	if is_instance_valid(scarf):
		scarf.queue_redraw()

func _scarf() -> void:
	var id := int(Save.data.get("scarf",0))
	if id == 0 or g.flor.anim not in ["idle","walk","run"]:
		return
	var ink: Color = [Color.WHITE,Color("fb6274"),Color("76e8d4"),Color("ffcd50")][id]
	var life = g.flor.get_node_or_null("VidaFlor")
	var f := -1.0 if g.flor.body.flip_h else 1.0
	scarf.position = life.deslocamento if life else Vector2.ZERO
	scarf.z_index = life.z_index+1 if life else 1
	scarf.scale = Vector2(f,1)*Sheets.ART*g.flor.grow
	var y := -14.0 + roundf(sin(g.clock*8.0))
	if life and life.visible:
		if life.sleeping:
			y = -7
		elif life.gesto == life.Gesto.SUSTO:
			y -= float([0,-1,3,5,2,-1,0,0][life.frame%8])
	scarf.draw_rect(Rect2(-6,y,12,4),Color("491f4c"))
	scarf.draw_rect(Rect2(-5,y+1,10,2),ink)
	scarf.draw_rect(Rect2(-10,y+2,6,3),ink)
	scarf.draw_rect(Rect2(-12,y+4,4,2),ink)
	scarf.draw_rect(Rect2(2,y+1,2,2),Hud.CREAM)

func _draw() -> void:
	if g.mode != 2 or g.get_tree().paused or g.banner_t > 0 or g.mode_t > 8 or g.mode_t < 2.4 or g.locked:
		return
	var guide: Array = [["attack","GOLPE","ATAQUE"],["jump","PULO DUPLO","PULAR 2X"],["jump","PULAR","PULAR"],["jump","SUBIR","PULAR"],["strong","GOLPE FORTE","FORTE"],["attack","DEFENDA A CAIXA","ATAQUE"],["jump","SALTE OS VÃOS","PULAR"],["strong","MERGULHO","FORTE NO AR"],["dodge","ESQUIVA","ESQUIVAR"],["special","ESPECIAL","ESPECIAL"]][clampi(g.point,0,9)]
	if touch.enabled:
		var p: Vector2 = touch._center(guide[0])
		var r: float = touch.BUTTONS[guide[0]].z
		var top := p.y-r-10+roundf(sin(g.clock*7)*2)
		for j in 4:
			draw_rect(Rect2(p.x-5+j,top+j*2,10-2*j,2),Hud.GOLD)
		return
	var caption: String = g.label(guide[0])+"   "+guide[1]
	var w := PixelFont.width(caption)+20
	Moldura.panel(self,Rect2(240-w/2,64,w,21),Moldura.NIGHT,Hud.GOLD)
	PixelFont.centered(self,69,caption,Hud.CREAM)
