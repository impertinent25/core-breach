extends SceneTree
## --script res://tests/trajes_v012.gd [-- <nova pasta em provas_v012> [piloto]]
const DT := 1.0/60.0
const WIDTH := 248
const HEIGHT := 132
var g
var p: Player
var trail
var out := ""
var bad := 0
var trials := 0
var pad := {"dir":Vector2.RIGHT, "run":true, "jump":false, "jump_held":false, "attack":false,
	"strong":false, "special":false, "toy":false, "dodge":false, "toy_next":false, "toy_prev":false}

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok:bool, what:String) -> void:
	if not ok:
		bad += 1
		if bad <= 15:
			print("FALHA ",what)

func step() -> void:
	g._physics_process(DT)

func reset(id:String, side:int, lamp:int) -> void:
	trail.reset()
	Settings.light = maxi(lamp,0)
	Outfit.set_all("isis",lamp>=0)
	p.become("isis")
	p.wear_outfit(id)
	p.world_x = 102 if side==1 else 218
	p.world_z = 25
	p.facing = side
	p.dodge_t = 0
	p.invuln = 0
	p.dodge_rest = 0
	p.tap_t = 0
	pad.dir = Vector2(side,0)
	pad.run = true
	pad.dodge = false
	g.flor.hide()
	g.flor.world_x = 20
	g._view_all()

func trial(id:String, side:int, lamp:int) -> void:
	reset(id,side,lamp)
	var capture := out!="" and side==1
	var index := Loja.row(id) if lamp<0 else 31+lamp
	var sheet: Image
	for rolling in [false,true]:
		var phases := {}
		var ghost := false
		var left := roundi(p.world_x * Sheets.PX)-88
		for tick in (22 if rolling else 38):
			pad.dodge = rolling and tick==0
			step()
			if rolling and tick==0:
				check(is_equal_approx(p.invuln,Player.DODGE_SAFE) and is_equal_approx(p.dodge_t,Player.DODGE_T),"janela "+id)
			if trail.active=="":
				continue
			var coords: Vector2i = trail.sprite.frame_coords
			check(trail.active==("roll" if rolling else "run") and coords.y==Loja.row(id),"ação "+id)
			check(trail.visible and trail.sprite.flip_h==(side<0) and trail.light==lamp,"lado "+id)
			ghost = ghost or trail.echo.visible
			if phases.has(coords.x):
				continue
			phases[coords.x]=true
			if capture:
				await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				check(im.get_size()==Vector2i(480,270),"tela")
				if sheet==null:
					sheet = Image.create(WIDTH*8,HEIGHT*2,false,im.get_format())
				var crop := Rect2i(left if rolling else 64,126,WIDTH,HEIGHT)
				sheet.blit_rect(im,crop,Vector2i(coords.x*WIDTH,HEIGHT if rolling else 0))
		check(phases.size()==8 and ghost==rolling,"fases/eco "+id+" "+str(phases))
	check(p.invuln<=0 and p.dodge_t<=0 and not trail.visible and not trail.echo.visible,"fim "+id)
	if capture and sheet!=null:
		check(sheet.save_png(out.path_join("%02d.png"%index))==OK,"salvar "+id)
	trials+=1

func transitions() -> void:
	reset("fada",1,-1)
	for i in 18:
		step()
	check(trail.active=="run","corrida")
	paused=true
	var frame: int = trail.sprite.frame
	for i in 5:
		step()
	check(trail.sprite.frame==frame,"pausa")
	paused=false
	p.world_x=304
	step()
	check(not trail.visible,"parede")
	pad.dir=Vector2.ZERO
	for i in 28:
		step()
	check(not trail.visible,"parada")
	reset("fada",1,-1)
	pad.dir=Vector2(1,0.5).normalized()
	pad.dodge=true
	step()
	pad.dodge=false
	for i in 7:
		step()
	check(trail.echo.visible and trail.echo.position.y > p.position.y+p.body.position.y,"diagonal")
	p.wear_outfit("medusa")
	step()
	check(trail.row==Loja.row("medusa") and not trail.echo.visible,"troca")
	p.riding=true
	step()
	check(not trail.visible,"montaria")
	p.riding=false
	Settings.still_camera=true
	reset("pirata",-1,-1)
	pad.dodge=true
	step()
	pad.dodge=false
	for i in 7:
		step()
	check(trail.visible and not trail.echo.visible and trail.sprite.modulate.a<0.6,"reduzido")
	Settings.still_camera=false
	g._set_mode(g.Mode.TALK)
	check(not trail.visible,"diálogo")
	g._set_mode(g.Mode.PLAY)
	reset("pirata",-1,-1)
	for i in 17:
		step()
	pad.jump=true
	step()
	check(not trail.visible,"pulo")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag := args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v012/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(108)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func()->Dictionary: return pad
	g._begin_play()
	g.hud.hide()
	g.hud.curtain=0
	g.locked=true
	g.wave=99
	trail=g.traje_fx
	p=g.player
	for prop in g.props:
		prop.node.queue_free()
	g.props.clear()
	for coin in g.coins:
		coin.node.queue_free()
	g.coins.clear()
	check(trail.RUN.get_size()==Vector2(512,1240) and trail.ROLL.get_size()==Vector2(896,2232),"atlas")
	for side in [1,-1]:
		for id in [""]+Loja.ids():
			if args.has("piloto") and id not in ["","pirata","fada","ceifadora"]:
				continue
			await trial(id,side,-1)
		for i in Outfit.LIGHTS.size():
			await trial("",side,i)
	transitions()
	print("TRAJES_V012 ensaios=",trials," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(0 if bad==0 else 1)
