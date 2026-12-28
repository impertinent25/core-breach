extends SceneTree
const Preparo:=preload("res://scripts/preparo.gd")
var checks:=0
var errors:=0
func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(label)
func run()->void:
	for look:String in ["","heroina","bailarina",""]:
		Save.data=Save.blank()
		Save.data.outfit=look
		Save.open_forest=true
		if change_scene_to_file("res://scenes/main.tscn")!=OK:
			quit(2)
			return
		await scene_changed
		var g=current_scene
		var expected:=Sheets.DIR+"isis.png" if look.is_empty() else Sheets.dress_path("isis",look)
		check(Sheets.dressed==look,"traje correto")
		check(g.player.body.texture.resource_path==expected,"primeiro quadro")
		check(g.player.mat.get_shader_parameter("parts").resource_path==Sheets.DIR+"isis_pecas.png","máscara")
		var found:=false
		for c in g.get_children():
			if c is Preparo:
				found=true
				check(c.abertura.is_empty(),"fila sem pendências")
		check(found,"preparo presente")
		var img:Image=g.night.texture.get_image()
		check(img!=null and img.get_pixel(4,1).to_html()==g.night_top.color.to_html(),"cor do céu")
		g.visit_stage(4)
		for n in 10:await physics_frame
		check(g.player.body.texture.resource_path==expected,"traje ao entrar na fase")
	current_scene.queue_free()
	await process_frame
	await process_frame
	var until:=Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<until:
		OS.delay_msec(5)
		await process_frame
	print("PREPARO70 ",checks," falhas ",errors)
	quit(int(errors>0))
