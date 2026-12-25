extends Node2D
## As posições vêm da projeção da câmera Blender em pixels nativos.
## Reaproveita as folhas da dupla, inclusive as máscaras da loja de neon.
const LOOK:=preload("res://scripts/figurino_flor.gd")
const TRACKS:="res://assets/sonhos/v023/planos.json"
var shots:Array=[]
var bodies:={}
var costume:=""
var look:=0
var scarf:=0

func prepare()->bool:
	if shots.is_empty() and FileAccess.file_exists(TRACKS):
		var data=JSON.parse_string(FileAccess.get_file_as_string(TRACKS))
		if data is Array and data.size()==4:
			shots=data
	costume=Save.data.get("outfit","")
	look=LOOK.index()
	scarf=clampi(int(Save.data.get("scarf",0)),0,3)
	return shots.size()==4

func clear()->void:
	for node in bodies.values():
		node.queue_free()
	bodies.clear()

func _material(key:String,mask:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/filme_roupa.gdshader")
	var enabled:=PackedFloat32Array([0,0,0,0,0,0])
	var edge:=PackedFloat32Array([1,1,1,1,1,1])
	for i in Outfit.PARTS[key].size():
		if Outfit.is_on(key,i):
			enabled[i+1]=1
		edge[i+1]=Outfit.EDGES[key][i]
	mat.set_shader_parameter("edge",edge)
	mat.set_shader_parameter("neon",enabled)
	mat.set_shader_parameter("parts",load(mask))
	mat.set_shader_parameter("glow",Outfit.light())
	return mat

func _body(key:String,id:String,hd:bool)->Sprite2D:
	var body:=Sprite2D.new()
	body.centered=false
	var path:="res://assets/close/" if hd else Sheets.DIR
	var unit:=2 if hd else 1
	var columns:=8
	var rows:=7
	if key=="coracao":
		body.texture=Sheets.texture("fx_heart")
		body.offset=Vector2(-10,-9)
		columns=2
		rows=1
	elif key=="isis":
		body.offset=Vector2(-72,-106)*unit
		if not costume.is_empty():
			path+="roupas/isis_"+costume
			columns=4 if hd else 16
			rows=4 if hd else 51
		else:
			path+="isis"
			body.material=_material("isis",path+"_pecas.png")
		body.texture=load(path+".png")
		if body.material==null:
			body.material=ShaderMaterial.new()
			body.material.shader=preload("res://scripts/filme_roupa.gdshader")
	else:
		body.offset=Vector2(-32,-50)*unit
		if key=="flor":
			rows=4 if hd else 8
		body.texture=load(path+key+".png") if hd else LOOK.sheet("_vida" if key=="flor_vida" else "")
		body.material=_material("flor",path+key+"_pecas.png")
		if scarf>0:
			var band:=Node2D.new()
			band.scale=Vector2.ONE*unit
			body.add_child(band)
			band.draw.connect(_scarf.bind(band,body,key))
	body.hframes=columns
	body.vframes=rows
	body.texture_filter=TEXTURE_FILTER_LINEAR if key!="coracao" else TEXTURE_FILTER_NEAREST
	add_child(body)
	bodies[id]=body
	return body

func _scarf(band:Node2D,body:Sprite2D,key:String)->void:
	var ink:Color=[Color.WHITE,Color("fb6274"),Color("76e8d4"),Color("ffcd50")][scarf]
	var y:=-14
	var x:=1
	if key=="flor_vida":
		if body.frame in range(40,48):
			y=-6
			x=-3
		elif body.frame>=48:
			y=-14
			x=-1
		elif body.frame<8:
			y-=int([0,-1,3,5,2,-1,0,0][body.frame])
	elif body.frame in range(23,27):
		y=-15
	elif body.frame in range(27,32):
		y=-18
	var rim:=Color("491f4c")
	var fold:=ink.darkened(.28)
	band.draw_set_transform(Vector2(x,y),0,Vector2.ONE*.5)
	# Lenço com bainha, dobra, nó e duas pontas.
	for part in [[-10,1,18,5,rim],[-7,2,16,5,rim],[-9,1,17,3,ink],[-6,4,13,2,fold],
		[-16,1,8,5,rim],[-20,0,6,4,rim],[-19,1,7,2,fold],[-15,2,6,3,ink],
		[-15,5,5,5,rim],[-18,8,6,4,rim],[-17,9,5,2,fold],[-14,5,3,5,ink],
		[-11,2,5,5,rim],[-10,3,3,3,ink],[-9,3,2,1,Hud.CREAM],[4,2,3,1,Hud.CREAM]]:
		band.draw_rect(Rect2(part[0],part[1],part[2],part[3]),part[4])

func display(id:int,frame:int)->void:
	for sprite in bodies.values():
		sprite.visible=false
	for track in shots[id][frame]:
		var key:String=track[0]
		var idx:=int(track[1])
		var hd:bool=(costume.is_empty() or idx<16) if key=="isis" else (key!="coracao" and look==0)
		var source:=key+("_hd" if hd else "")
		var node:Sprite2D=bodies[source] if bodies.has(source) else _body(key,source,hd)
		node.visible=true
		node.frame=idx
		if node.get_child_count()>0:
			node.get_child(0).queue_redraw()
		node.position=Vector2(track[2],track[3])
		node.scale=Vector2(track[4],track[5])*(0.5 if hd else 1.0)
		move_child(node,-1)
