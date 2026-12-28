extends Node2D
## As posições vêm da projeção da câmera Blender em pixels nativos.
## Reaproveita as folhas da dupla, inclusive as máscaras da loja de neon.
const LOOK:=preload("res://scripts/figurino_flor.gd")
const TRACKS:="res://assets/sonhos/v024/planos.json"
const BAND:=preload("res://scripts/lenco.gd")
const LIGHTS:="res://assets/sonhos/v024/luzes.json"
var lights:Array=[]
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
			_atuacao()
	if lights.is_empty() and FileAccess.file_exists(LIGHTS):
		var info=JSON.parse_string(FileAccess.get_file_as_string(LIGHTS))
		if info is Array and info.size()==4:
			lights=info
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
	mat.set_shader_parameter("puppy",key=="flor")
	if enabled.has(1.0):
		mat.set_shader_parameter("dyed",true)
		mat.set_shader_parameter("parts",load(mask))
	mat.set_shader_parameter("glow",Outfit.light())
	return mat

func _body(key:String,id:String,steps:bool)->Sprite2D:
	var body:=Sprite2D.new()
	body.centered=false
	var path:="res://assets/close/"
	var columns:=8
	var rows:=7
	if key=="coracao":
		body.texture=Sheets.texture("fx_heart")
		body.offset=Vector2(-10,-9)
		columns=2
		rows=1
	elif key=="isis":
		body.offset=Vector2(-144,-212)
		if not costume.is_empty():
			if steps:
				path+="passos24/isis_"+costume
				body.offset.x=-120
				columns=5
			else:
				path+="roupas/isis_"+costume
				columns=4
			rows=4
			body.material=ShaderMaterial.new()
			body.material.shader=preload("res://scripts/filme_roupa.gdshader")
		else:
			path+="isis"
			body.material=_material("isis",path+"_pecas.png")
		body.texture=load(path+".png")
	else:
		var life:=key=="flor_vida"
		body.offset=Vector2(-64,-100)
		rows=7 if life else 4
		path+=("figurinos/"+LOOK.ITEMS[look]+("_vida" if life else "")) if look>0 else key
		body.texture=load(path+".png")
		body.material=_material("flor",path+"_pecas.png")
		if scarf>0:
			var band:=Sprite2D.new()
			band.texture=BAND.sheet(life)
			band.hframes=8
			band.vframes=7 if life else 8
			band.centered=false
			band.offset=body.offset
			band.self_modulate=BAND.TONES[scarf]
			band.material=ShaderMaterial.new()
			band.material.shader=preload("res://scripts/filme_roupa.gdshader")
			body.add_child(band)
	body.hframes=columns
	body.vframes=rows
	body.texture_filter=TEXTURE_FILTER_NEAREST
	add_child(body)
	bodies[id]=body
	return body

func _uses_step_sheet(key: String, pose: int) -> bool:
	return key == "isis" and not costume.is_empty() and pose >= 16

func _sheet_key(key: String, steps: bool) -> String:
	if steps:
		return key + "_passos"
	return key if key == "coracao" else key + "_hd"

func display(id:int,frame:int)->void:
	for sprite in bodies.values():
		sprite.visible=false
	var beam:Array=lights[id][frame] if lights.size()==4 else []
	for track in shots[id][frame]:
		var key:String=track[0]
		var idx:=int(track[1])
		var steps:=_uses_step_sheet(key,idx)
		var source:=_sheet_key(key,steps)
		var node:Sprite2D=bodies[source] if bodies.has(source) else _body(key,source,steps)
		node.visible=true
		node.frame=idx-(16 if idx<28 else 32) if steps else idx
		if node.get_child_count()>0:
			node.get_child(0).frame=idx
		node.position=Vector2(track[2],track[3])
		node.scale=Vector2(track[4],track[5])*(1.0 if key=="coracao" else .5)
		if node.material and beam.size()==6:
			# Luz em espaço de tela do Blender. Inverta a direção local
			# quando a câmera projeta a personagem espelhada.
			var ray:=Vector2(beam[0],beam[1])-node.position
			ray.y+=(30 if key=="isis" else 19)*float(track[5])
			ray.x*=signf(float(track[4]))
			node.material.set_shader_parameter("ray",ray.normalized())
			node.material.set_shader_parameter("rim",Vector3(beam[3],beam[4],beam[5])*clampf(float(beam[2]),0,1)*.18)
		move_child(node,-1)

# Poses da folha e cenário conservam 30 fps. Só a trajetória é contínua.
# Evitar atravessar cortes, viradas ou a troca de sprite na montagem.
func between(id:int,frame:int,weight:float)->void:
	if frame+1>=shots[id].size():
		return
	var following:Array=shots[id][frame+1]
	for current in shots[id][frame]:
		var key:String=current[0]
		var steps:=_uses_step_sheet(key,int(current[1]))
		var source:=_sheet_key(key,steps)
		if not bodies.has(source):
			continue
		var node:Sprite2D=bodies[source]
		for target in following:
			if target[0]!=key or current[4]*target[4]<=0:
				continue
			var a:=Vector2(current[2],current[3])
			var b:=Vector2(target[2],target[3])
			var sa:=Vector2(current[4],current[5])
			var sb:=Vector2(target[4],target[5])
			if a.distance_squared_to(b)<144.0 and sa.distance_squared_to(sb)<0.08:
				node.position=a.lerp(b,weight)
				node.scale=sa.lerp(sb,weight)*(1.0 if key=="coracao" else .5)
			break


# Compõe os deslocamentos da tomada uma única vez. A luz e a interpolação
# entre quadros passam a ler o mesmo ponto que o figurino e a estrela.
func _atuacao()->void:
	const G:=preload("res://scripts/gestos73.gd")
	for id in [0,2,3]:
		for n in shots[id].size():
			for track in shots[id][n]:
				var key:String=track[0]
				if key=="coracao":
					track[3]=maxf(36.,float(track[3]))
					continue
				var pista:Array=G.PISTAS[str(id)+("_Isis" if key=="isis" else "_Flor")][n]
				track[2]+=float(pista[0])*(.47 if id==3 else 1.)
				track[3]+=float(pista[1])
				if id==3 and key=="flor_vida":
					# O focinho toca a franja sem cobrir o olho de Isis.
					track[3]-=8.*smoothstep(66.,84.,n)*(1.-smoothstep(134.,148.,n))
				if key=="isis":
					if id==2 and n>=86 and n<93:track[1]=44 if n<89 else 45
					if id==0 and ((n>=91 and n<99) or (n>=112 and n<118)):track[1]=44
					if id==3 and n>=144 and n<150:track[1]=44
