extends Node2D
## Maria Flor é guardiã dos sonhos. As poses usam somente quadros inteiros do atlas.
var g
var f
var paused_pose := false
var danger := 0.0
var fright := 0.0
var delight := 0.0
var first := 0.0
var boss_id := 0
var coins := -1
var stars := -1
var last_hint := false
var focus := Vector2.ZERO
var sleeping := false
var start_seen := false

var time := 0.0
var target_x := 0.0

func bind(game, flor) -> void:
	g = game
	f = flor
	z_index = 1
	f.add_child(self)
	material = f.mat

func update_pose(dt: float, hint: Vector2, idle: float) -> void:
	time = g.clock
	if g.mode == 0:
		start_seen = false
		boss_id = 0
		coins = -1
		stars = -1
	if g.mode == 2 and not start_seen:
		start_seen = true
		if g.cam_x < 50:
			first = 2.1
		coins = g.coin_count
		stars = g.star_count
	var boss = g.boss()
	if boss != null and boss.get_instance_id() != boss_id:
		boss_id = boss.get_instance_id()
		fright = 1.05
		target_x = boss.world_x
	if g.mode == 2 and (g.coin_count>coins or g.star_count>stars or (hint!=Vector2.ZERO and not last_hint)):
		delight = 1.0
	coins = g.coin_count
	stars = g.star_count
	last_hint = hint != Vector2.ZERO
	focus = hint
	for e in g.enemies:
		if not e.dead and (e.winding or e.casting>0) and absf(e.world_x-g.player.world_x)<116:
			danger = 0.65
			target_x = e.world_x
			break
	danger = maxf(0,danger-dt)
	fright = maxf(0,fright-dt)
	delight = maxf(0,delight-dt)
	first = maxf(0,first-dt)
	sleeping = idle>5.5 and not last_hint and g.mode==2 and danger<=0 and delight<=0
	if f.seat>0 or f.height>0 or f.anim!="idle" or f.grow!=1.0 or not f.visible or g.mode not in [1,2] or g.player.is_flor():
		_restore()
		return
	if sleeping:
		paused_pose = true
		f.body.self_modulate.a = 0
		queue_redraw()
		return
	_restore()
	f.body.position = Vector2(-34 if f.body.flip_h else -32,-50)*Sheets.ART
	if danger>0 or fright>0:
		f.body.flip_h = target_x<f.world_x
		# O quadro 27 tem as orelhas abaixadas. O primeiro as levanta.
		f.body.frame = 27 if fright>0.68 or danger>0.5 else 0
		if not Settings.still_camera and fright>0.0:
			f.body.position.y -= roundf(7*sin(PI*fright/1.05))*Sheets.ART
	elif delight>0 or last_hint:
		# Os quatro primeiros quadros já trazem cauda para cima e para baixo.
		f.body.frame = 0 if Settings.still_camera else int(time*(20 if delight>0 else 9))%4
		if last_hint:
			f.body.flip_h = hint.x<0
			f.body.position.x += signf(hint.x)*2*Sheets.ART
	elif first>0:
		f.body.frame = 27 if first>1.6 else 0
		if not Settings.still_camera and first<1.6 and first>1.1:
			f.body.position.y -= roundf(8*sin(PI*(first-1.1)/0.5))*Sheets.ART

func _restore() -> void:
	if paused_pose:
		f.body.self_modulate.a = 1.0
		paused_pose = false
		queue_redraw()

func _draw() -> void:
	if not paused_pose:
		return
	# Recolhe as patas sob o focinho. Coordenadas inteiras em pixels da folha.
	var lift := 0 if Settings.still_camera else roundi(sin(time*2))
	draw_set_transform(Vector2.ZERO,0,Vector2(-Sheets.ART if f.facing<0 else Sheets.ART,Sheets.ART))
	var sheet: Texture2D = f.body.texture
	draw_texture_rect_region(sheet,Rect2(-20,-16,20,18),Rect2(3*66+16,34,20,18))
	draw_texture_rect_region(sheet,Rect2(-6,-21+lift,23,23),Rect2(27,15,23,23))
	for x in [2,9]:
		draw_rect(Rect2(x,-8+lift,5,6),Color("d6d6eb"))
		draw_rect(Rect2(x,-5+lift,5,1),Color("241837"))
	draw_set_transform(Vector2.ZERO)
