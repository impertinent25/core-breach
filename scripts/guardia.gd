extends Sprite2D
## Camada de atuação. A física e o relógio de combate continuam no Companion.
enum Gesto { ALERTA, ACHADO, SUSTO, FAREJO, PISTA, SONO, ABRACO, CARINHO, AGUA, OLHAR, FESTA }
const PECAS := preload("res://assets/sprites/flor_vida_pecas.png")
var g
var f
var danger := 0.0
var fright := 0.0
var delight := 0.0
var first := 0.0
var boss_id := 0
var coins := -1
var stars := -1
var sleeping := false
var target_x := 0.0
var wave := -1
var victory := 0.0
var clue_t := 0.0
var prior_hint := Vector2.ZERO
var gesto := -1
var deslocamento := Vector2.ZERO
var age := 0.0
var alert := false

const Figurino:=preload("res://scripts/figurino_flor.gd")
const DETALHES:=preload("res://assets/flor_v048/partes.png")
var extra:Sprite2D
var estrela:Actor
var parada:=-1
var festa:=0.
var agua:=0.
var na_agua:=false
var iniciativa:=0.
var era_lider:=false

func comemorar(id:int)->void:
	parada=id
	festa=2.2
	victory=2.5

func _agua_perto(ator:Actor)->bool:
	if g.bosque.active:return g.bosque.chapter==1
	for it in g.items:
		if it.kind=="agua" and absf(it.x-ator.world_x)<60. and absf(it.z-ator.world_z)<20.:return true
	return false

func bind(game, flor) -> void:
	g = game
	f = flor
	name = "VidaFlor"
	centered = false
	texture = preload("res://assets/sprites/flor_vida.png")
	hframes = 8
	vframes = 7
	scale = Vector2.ONE * Sheets.ART
	visible = false
	material = f.mat.duplicate()
	material.set_shader_parameter("parts", PECAS)
	f.add_child(self)
	extra=Sprite2D.new()
	extra.visible=false
	extra.centered=false
	extra.scale=scale
	extra.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	extra.material=material.duplicate()
	f.add_child(extra)

func update_pose(dt: float, hint: Vector2, idle: float) -> void:
	var playing: bool = g.mode == 2
	sleeping = false
	if not playing:
		coins = -1
		wave = -1
		victory = 0.0
		if g.mode == 0:
			festa=0.
			agua=0.
			iniciativa=0.
			na_agua=false
			parada=-1
			boss_id = 0
			danger = 0
			fright = 0
			delight = 0
			first = 0
		_restore()
		return
	if coins == -1:
		if g.cam_x < 50 and wave == -1:
			first = 2.1
	elif g.coin_count > coins or g.star_count > stars:
		delight = 1.0
	if wave >= 0 and g.wave > wave and not g.locked and g.wave not in [10,11] and g.wave < Stage.WAVES.size():
		victory = 2.5
	wave = g.wave
	coins = g.coin_count
	stars = g.star_count
	var boss = g.boss()
	if boss != null and boss.get_instance_id() != boss_id:
		boss_id = boss.get_instance_id()
		fright = 1.0
		target_x = boss.world_x
		victory = 0.0
	var threat := false
	for e in g.enemies:
		if not e.dead and (e.winding or e.casting > 0) and absf(e.world_x-g.player.world_x)<116:
			threat = true
			if fright <= 0:
				target_x = e.world_x
			break
	if threat and not alert:
		danger = 1.0
	alert = threat
	first = maxf(0,first-dt)
	danger = maxf(0,danger-dt)
	fright = maxf(0,fright-dt)
	victory = maxf(0,victory-dt)
	# Permite terminar um passo antes de comemorar.
	delight = maxf(0,delight-dt)
	if hint == Vector2.ZERO or prior_hint == Vector2.ZERO or prior_hint.dot(hint)<0:
		clue_t = 0
	else:
		clue_t += dt
	prior_hint = hint
	var lider:bool=g.player.flor_livre
	var ator:Actor=g.player if lider else f
	var amiga:Actor=f if lider else g.player
	if lider!=era_lider:
		iniciativa=1.1
		era_lider=lider
	var molhado:=_agua_perto(ator)
	if molhado and not na_agua:agua=2.
	na_agua=molhado
	agua=maxf(0.,agua-dt)
	iniciativa=maxf(0.,iniciativa-dt)
	if not g.cinema.visible and (ator.visible or g.player.riding):
		festa=maxf(0.,festa-dt)
	var quieto:=ator.anim=="idle"
	var livre:=quieto or ator.anim in ["walk","run"]
	var perto:=ator.position.distance_to(amiga.position)<54.
	var seguro:bool=g.enemies.is_empty() and not alert and danger<=0 and fright<=0 and not g.cinema.visible
	var risco:=fright>0 or danger>0 or alert
	if ator.seat>0 or ator.height>0 or ator.grow!=1.0 or not ator.visible or not ator.body.visible or g.player.riding or g.player.gone or g.player.dead or f.moon!=0 or not livre or ator.sheet!="flor" or g.bosque.ending:
		_restore()
		return
	var qual:=-1
	var vira:=amiga.world_x<ator.world_x
	if risco:
		qual=Gesto.SUSTO if fright>0 else Gesto.ALERTA
		vira=target_x<ator.world_x
	elif festa>0 and (not perto or not quieto or idle<=.05 or lider) and seguro:
		qual=Gesto.FESTA
		vira=ator.facing<0 if not quieto else vira
	elif lider and delight>0:
		qual=Gesto.ACHADO
	elif lider and hint!=Vector2.ZERO and quieto:
		qual=Gesto.FAREJO if clue_t<1 else Gesto.PISTA
		vira=hint.x<0
	elif seguro and victory<=0 and delight<=0 and hint==Vector2.ZERO:
		if idle>5.5 and lider:qual=Gesto.SONO
		elif idle<=5.5:
			if agua>0 and agua<=1.9:
				qual=Gesto.AGUA
				vira=ator.facing<0
			elif quieto and perto and idle>1.8 and idle<3.:
				qual=Gesto.CARINHO
			elif quieto and (iniciativa>0 or (idle>.45 and idle<1.65)):
				qual=Gesto.OLHAR
	if qual>=0 and (lider or qual>Gesto.ABRACO):
		_atuar(ator,amiga,qual,vira,dt)
		return
	if extra.visible:_restore()
	if f.seat>0 or f.height>0 or f.grow!=1.0 or not f.visible or not f.body.visible or g.player.is_flor() or g.player.riding or g.player.gone or g.player.dead or f.moon != 0:
		_restore()
		return
	if f.anim != "idle" and not (f.anim == "walk" and fright > 0):
		_restore()
		return
	var which := -1
	var left: bool = f.facing < 0
	if fright > 0:
		which = Gesto.SUSTO
		left = target_x < f.world_x
	elif danger > 0 or alert:
		which = Gesto.ALERTA
		left = target_x < f.world_x
	elif seguro and victory>0 and idle > 0.05 and f.position.distance_to(g.player.position)<54:
		which = Gesto.ABRACO
		left = g.player.world_x < f.world_x
	elif delight > 0:
		which = Gesto.ACHADO
	elif hint != Vector2.ZERO:
		which = Gesto.FAREJO if clue_t < 1.0 else Gesto.PISTA
		left = hint.x < 0
	elif idle>5.5:
		which = Gesto.SONO
	elif first > 1.1:
		which = Gesto.ACHADO
	if which < 0:
		_restore()
		return
	age = age+dt if gesto==which else 0.0
	gesto = which
	z_index = maxi(0, g.player.z_index-f.z_index+1) if gesto==Gesto.ABRACO else 0
	sleeping = gesto==Gesto.SONO
	visible = true
	f.body.self_modulate.a = 0
	flip_h = left
	f.body.flip_h = left
	for param in ["neon","edge","glow","pulse","flash","flash_color","light_tint"]:
		material.set_shader_parameter(param, f.mat.get_shader_parameter(param))
	var idx := int(age*(4 if sleeping else 8))
	deslocamento = Vector2.ZERO
	if gesto==Gesto.ABRACO:
		# Aproxima os desenhos sem empurrar a Isis ou deslocar colisões.
		var dest: Vector2 = g.player.position-f.position+Vector2(13 if left else -13,2)
		var u := smoothstep(0.0,0.38,age)*smoothstep(0.0,0.38,victory)
		deslocamento = Sheets.snap(dest*u)
		idx = clampi(roundi(u*minf(7.0,4.0+maxi(idx-4,0))),0,7)
		f.shadow.position = deslocamento
	if Settings.still_camera:
		idx = 4
	frame = gesto*8+(idx%8 if sleeping else mini(7,idx))
	position = Vector2(-34 if left else -32,-50)*Sheets.ART+deslocamento

# Exibe uma pose sem mudar estado, posição física, comando ou janela de golpe.
func _atuar(ator:Actor,amiga:Actor,qual:int,vira:bool,dt:float)->void:
	if not extra.visible or estrela!=ator or gesto!=qual:
		_restore()
		estrela=ator
		if extra.get_parent()!=ator:extra.reparent(ator,false)
		age=0.
		gesto=qual
		var novo:=qual>=Gesto.CARINHO
		var estilo:String=Figurino.ITEMS[Figurino.index()]
		if estilo.is_empty():estilo="original"
		extra.texture=load("res://assets/flor_v048/"+estilo+".png") if novo else Figurino.sheet("_vida")
		extra.hframes=8
		extra.vframes=4 if novo else 7
		extra.material.set_shader_parameter("parts",DETALHES if novo else PECAS)
		extra.visible=true
	age+=dt
	sleeping=qual==Gesto.SONO
	ator.body.self_modulate.a=0.
	if qual in [Gesto.CARINHO,Gesto.OLHAR] and amiga.anim=="idle":
		amiga.body.flip_h=ator.world_x<amiga.world_x
	extra.flip_h=vira
	extra.position=Vector2(-34 if vira else -32,-50)*Sheets.ART
	var i:=floori(age*(4. if sleeping else 8.))
	var linha:=qual-Gesto.CARINHO if qual>=Gesto.CARINHO else qual
	extra.frame=linha*8+(4 if Settings.still_camera else (i%8 if sleeping or qual==Gesto.FESTA else mini(i,7)))
	for param in ["neon","edge","glow","pulse","flash","flash_color","light_tint"]:
		extra.material.set_shader_parameter(param,ator.mat.get_shader_parameter(param))

func _restore() -> void:
	if extra!=null and extra.visible:
		extra.visible=false
		estrela.body.self_modulate.a=1.
		estrela=null
	if visible:
		if gesto==Gesto.ABRACO:
			f.shadow.position = Sheets.snap(Vector2(0,f.height))
		f.body.self_modulate.a = 1
		f.body.flip_h = f.flipped()
	visible = false
	gesto = -1
	deslocamento = Vector2.ZERO
