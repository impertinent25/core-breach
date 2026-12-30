extends SceneTree
## Casos determinísticos. Use -- fotos para salvar os quadros ativos.
var g
var p: Player
var failures := 0
var seen := []
var target: Enemy
var snaps := {}
var air := false
var low := false
var physical_dir:=Vector2.ZERO
var k_finish := false
var t := 0
var wanted := 0
var advanced := false

func _init() -> void:
	Save.on = false
	run.call_deferred()

func pad() -> Dictionary:
	var d := {"dir":Vector2.ZERO,"jump_held":air}
	if g.hitstop>0 or t<6:
		return d
	if air and t==6:
		d.jump=true
	elif seen.is_empty():
		if not air:
			d.dir=physical_dir
		if not air or p.height>3:
			d.attack=true
	elif p.state==Actor.State.ATTACK and p.frame_index()>=2 and p.buf.is_empty() and seen.size()<wanted:
		d["strong" if k_finish and seen.size()==2 else "attack"]=true
	return d

func check(ok: bool, why: String) -> void:
	if not ok:
		print("ERRO ",why)
		failures+=1

func run() -> void:
	var photos := DisplayServer.get_name()!="headless"
	var film := OS.get_cmdline_user_args().has("filmar")
	var n := 0
	var saved := ProjectSettings.globalize_path("res://../../qa_v023/combos01/").simplify_path()
	if film: DirAccess.make_dir_recursive_absolute(saved)
	for weapon in Armas.ORDER+["lapis","agua"]:
		if OS.get_cmdline_user_args().has("armas") and weapon not in ["lapis","agua"]:continue
		if film and weapon in ["lapis","agua"]:continue
		for path in (2 if weapon in ["lapis","agua"] else 4):
			if film and not path in {"martelo":[0,2],"patas":[1],"foice":[3],"sombrinha":[1],"corda":[0],"varinha":[1],"guitarra":[0]}[weapon]:
				continue
			low=path==0
			air=path>=2
			k_finish=path==3
			wanted=4 if low and weapon=="martelo" else 3
			seed(23)
			Save.data=Save.blank()
			g=load("res://scenes/main.tscn").instantiate()
			root.add_child(g)
			g.set_physics_process(false)
			g._begin_play()
			if not air:
				var key:=InputEventKey.new()
				key.physical_keycode=KEY_DOWN if low else KEY_UP
				key.pressed=true
				Input.parse_input_event(key.duplicate())
				Input.flush_buffered_events()
				physical_dir=g._input_state().dir
				check(physical_dir.y==(-1.0 if low else 1.0),"eixo físico")
				key.pressed=false
				Input.parse_input_event(key.duplicate())
				Input.flush_buffered_events()
			g.bot=pad
			g.locked=true
			g.wave=99
			g.hud.visible=false
			g.banner_t=0
			p=g.player
			p.become("isis")
			p.equip(weapon)
			if weapon in ["lapis","agua"]:
				p.equip("foice")
				p.give_toy(weapon)
				p.cycle_toy(1)
				check(p.toy==weapon,"arma selecionada")
			if film:
				p.wear_outfit(["","unicornio","borboleta","fada","heroina","bailarina","astronauta"][Armas.ORDER.find(weapon)] if weapon!="sombrinha" else "elfa")
				if weapon=="martelo" and path==2: p.wear_outfit("unicornio")
			p.world_x=100
			p.world_z=30
			p.facing=1
			p.sync_view()
			target=g._add_enemy("chiclete",126,30)
			target.hp=80
			target.max_hp=80
			target.cooldown=30
			target.sync_view()
			seen.clear()
			p.attack_started.connect(func(a):seen.append(a.anim))
			if film:
				var card := Node2D.new()
				g.hud.get_parent().add_child(card)
				card.draw.connect(func():
					var how := ("Pulo   J  J  K" if k_finish else "Pulo   J  J  J") if air else (("Baixo  " if low else "Cima   ") + (" J  J  J  J" if wanted==4 else " J  J  J"))
					Moldura.panel(card,Rect2(112,12,256,27),Moldura.NIGHT,Hud.GOLD)
					PixelFont.draw(card,Vector2(123,20),"Básico" if weapon=="martelo" else str(weapon).capitalize(),Hud.GOLD)
					PixelFont.draw(card,Vector2(356-PixelFont.width(how),20),how,Hud.CREAM))
			for tick in 132:
				t=tick
				g._physics_process(1.0/60)
				if film and tick%2==0:
					await process_frame
					await RenderingServer.frame_post_draw
					if tick<108:
						var view := root.get_texture().get_image()
						view.resize(480,270,Image.INTERPOLATE_NEAREST)
						view.save_png(saved.path_join("%04d.png"%n))
						n+=1
				if p.attack_active() and Player.Chutes.DATA.has(p.anim):
					check(p.body.hframes==6 and p.body.vframes==6,"grade")
					if photos and not film and not snaps.has(p.anim):
						snaps[p.anim]=true
						await process_frame
						await RenderingServer.frame_post_draw
						var pic := root.get_texture().get_image()
						var dest:=ProjectSettings.globalize_path("res://../provas_v023/"+p.anim+".png").simplify_path()
						check(pic.save_png(dest)==OK,"foto")
			print("ROTA ",weapon," ",path," ",seen," dano ",80-target.hp)
			check(seen.size()>=wanted and target.hp<80,"comando")
			if weapon in ["lapis","agua"]:
				check(seen==(["rasteira" if low else "crescente","p2","p3"] if weapon=="lapis" else ["rasteira" if low else "crescente","w1","w2"]),"arma utilizada")
				check(p.toy_uses<Player.TOYS[weapon].uses,"gasto")
			check(p.height==0 and p.body.hframes!=6,"volta")
			if not film and weapon=="martelo" and path==0:
				for look in [[""]]+Loja.OUTFITS:
					p.wear_outfit(look[0])
					for id in Player.Chutes.DATA:
						p.start_move(Player.Chutes.DATA[id])
						for i in 6:
							p.hold_frame(i)
							p.sync_view()
							check(p.body.texture!=null and p.body.frame%6==i,"roupa "+look[0])
					p.set_state(Actor.State.IDLE,"idle")
				p.wear_outfit("")
			if not air and not seen.is_empty():
				check((seen[0]=="rasteira")==low,"sentido do chute")
			g.queue_free()
			await process_frame
	print("FALHAS ",failures)
	quit(failures)
