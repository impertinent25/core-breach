extends Node2D
## Dicas de movimento antes da luta e de defesa durante a primeira aproximação.
var g
var touch
var scarf: Node2D

func _init(game, controls) -> void:
	g = game
	touch = controls
	g.world.add_child(preload("res://scripts/sinalizacao.gd").new(g))
	scarf = Node2D.new()
	g.flor.add_child(scarf)
	scarf.draw.connect(_scarf)

var _look := -1
func _process(dt: float) -> void:
	var current := int(Save.data.get("flor_look",0))
	if _look!=current and is_instance_valid(g.flor):
		_look=current
		preload("res://scripts/figurino_flor.gd").apply(g)
	_guide(dt)
	queue_redraw()
	if is_instance_valid(scarf):
		scarf.queue_redraw()

func _scarf() -> void:
	var id := int(Save.data.get("scarf",0))
	if id<1 or id>3 or g.flor.sheet!="flor":
		return
	var band:=preload("res://scripts/lenco.gd")
	var life = g.flor.get_node_or_null("VidaFlor")
	var gesture:bool=life!=null and life.visible
	var target:Sprite2D=life if gesture else g.flor.body
	if not target.visible or target.self_modulate.a==0 or target.frame>=target.hframes*target.vframes:
		return
	var frame:int=target.frame
	var flip:=target.flip_h
	scarf.position=target.position+Vector2(66*target.scale.x if flip else 0.0,0)
	scarf.z_index=target.z_index+1
	scarf.scale=Vector2(-1 if flip else 1,1)*target.scale
	scarf.self_modulate=target.self_modulate
	scarf.draw_texture_rect_region(band.sheet(gesture),Rect2(0,0,66,60),
		Rect2(frame%8*132,floori(frame/8.0)*120,132,120),band.TONES[id])

## Na primeira aproximação de cada monstro, mostrar a saída antes do golpe.
## A faixa ocupa o espaço entre moedas e progresso, sem pausar o combate.
const COUNTERS := {
	"mordeficha": "MUDE DE FAIXA",
	"pisca": "MUDE DE FAIXA",
	"caramelo": "SAIA DA MARCA",
	"rodaranha": "PULE A ONDA",
	"suspiro": "ENTRE AS BOLHAS",
}
const STRIP := Rect2(147,53,186,18)
var shown := {}
var hint := ""
var remaining := 0.0
var readable := false

func _guide(dt: float) -> void:
	readable = false
	if g.mode != 2 or not g.locked or g.cinema.visible or not Settings.attack_tips:
		remaining = 0.0
		return
	if g.get_tree().paused or g.banner_t > 0.0 or g.hud.curtain > 0.0 or g.missoes.timer>0 or g.amizade.active or not g.goal.is_empty():
		return
	var foot: Vector2 = g.player.get_global_transform_with_canvas().origin
	if Rect2(foot - Vector2(48,109),Vector2(96,118)).intersects(_tip_area()):
		return
	if remaining <= 0.0:
		var closest := 152.0
		hint = ""
		for e: Enemy in g.enemies:
			if e.dead or not COUNTERS.has(e.kind) or shown.has(e.kind):
				continue
			var dx := absf(e.world_x - g.player.world_x)
			if dx < closest and e.world_x >= g.cam_x and e.world_x <= g.cam_x + g.VIEW_W:
				closest = dx
				hint = e.kind
		if hint.is_empty():
			return
		remaining = 2.9 if Settings.relaxed else 2.25
		shown[hint] = true
	readable = true
	remaining -= dt

func _tip_area() -> Rect2:
	var rect:=STRIP
	if touch.enabled and (not g.player.bag.is_empty() or g.player.fancy()):
		rect.position.y=86
	return rect

func _counter() -> void:
	var rect:=_tip_area()
	Moldura.panel(self,rect,Moldura.NIGHT,Hud.TEAL)
	var x:=159
	var y:=rect.position.y+9
	# Setas de mudança de faixa, de salto ou de afastamento.
	if hint == "caramelo":
		draw_arc(Vector2(x,y),4,0,TAU,12,Hud.CORAL,1.0)
		draw_line(Vector2(x-5,y+5),Vector2(x+5,y-5),Hud.CREAM,2.0)
	elif hint == "suspiro":
		for side in [-5,5]:
			draw_arc(Vector2(x+side,y),2,0,TAU,8,Hud.CREAM)
		draw_rect(Rect2(x-1,y-5,2,11),Hud.TEAL)
	else:
		draw_rect(Rect2(x-1,y-4,2,9),Hud.TEAL)
		for i in 4:
			draw_rect(Rect2(x-i,y-6+i,2*i+1,1),Hud.CREAM)
			if hint != "rodaranha":
				draw_rect(Rect2(x-i,y+6-i,2*i+1,1),Hud.CREAM)
	var title:String = {"mordeficha":"Morde-Ficha","rodaranha":"Roda-Aranha"}.get(hint,hint.capitalize())
	PixelFont.draw(self,Vector2(x+12,y-5),title,Hud.GOLD)
	PixelFont.draw(self,Vector2(x+18+PixelFont.width(title),y-5),g.hud._sentence(COUNTERS[hint]),Hud.CREAM)

func _draw() -> void:
	if g.bosque.active:return
	if readable and not g.get_tree().paused:
		_counter()
		return
	if g.mode != 2 or g.get_tree().paused or not g.goal.is_empty() or g.missoes.timer>0 or g.amizade.active or g.banner_t > 0 or g.mode_t > 8 or g.mode_t < 2.4 or g.locked:
		return
	var guide: Array = [["attack","GOLPE","ATAQUE"],["jump","PULO DUPLO","PULAR 2X"],["jump","PULAR","PULAR"],["jump","SUBIR","PULAR"],["strong","GOLPE FORTE","FORTE"],["attack","DEFENDA A CAIXA","ATAQUE"],["jump","SALTE OS VÃOS","PULAR"],["strong","MERGULHO","FORTE NO AR"],["dodge","ESQUIVA","ESQUIVAR"],["special","ESPECIAL","ESPECIAL"]][clampi(g.point,0,9)]
	var charging: bool = Settings.attack_tips and g.point in [0,4] and g.mode_t >= 4.6
	var pairing: bool = Settings.attack_tips and g.point==0 and not charging
	if charging:
		guide = ["strong","SEGURE E SOLTE NA ESTRELA","SEGURE O FORTE E SOLTE NA ESTRELA"]
	if touch.enabled:
		var p: Vector2 = touch._center(guide[0])
		var r: float = touch.BUTTONS[guide[0]].z
		var top := p.y-r-10+roundf(sin(g.clock*7)*2)
		for j in 4:
			draw_rect(Rect2(p.x-5+j,top+j*2,10-2*j,2),Hud.GOLD)
		if not charging and not pairing:
			return
	var caption: String = g.hud._sentence(guide[2]) if touch.enabled else g.label(guide[0])+"   "+g.hud._sentence(guide[1])
	if pairing:
		var attack:String="Ataque" if touch.enabled else g.label("attack")
		if g.player.flor_livre:
			var strong:String="Forte" if touch.enabled else g.label("strong")
			caption=attack+" 2x + "+strong+"   /   Isis ajuda"
		else:
			caption=attack+" 4x   /   Flor pode ajudar"
	var y:=_tip_area().position.y
	if g.hud._high():
		return
	var w:=PixelFont.width(caption)+20
	Moldura.panel(self,Rect2(240-w/2,y,w,21),Moldura.NIGHT,Hud.GOLD)
	PixelFont.centered(self,y+5,caption,Hud.CREAM)
