extends RefCounted
## Combos da Flor quando assume a liderança. Guarda o golpe no próprio ator,
## preservando a máquina de estados de colisão, hitstop e dano já existente.
const ROTAS := {
	"mordida":{"anim":"bite","from":1,"to":3,"cancel":4,"dmg":2,"knock":38.0,"step":42.0,"fx":"bite","speed":1.15},
	"corrida":{"anim":"pounce","from":1,"to":4,"cancel":5,"dmg":3,"knock":54.0,"step":138.0,"fx":"leap","speed":1.2},
	"giro":{"anim":"roll","from":1,"to":3,"cancel":4,"around":true,"dmg":2,"knock":44.0,"step":68.0,"fx":"moon"},
	"estrela":{"anim":"pounce","dmg":5,"step":108.0,"lift":145.0,"fx":"star","finish":"PRESA DE ESTRELA"},
	"lua":{"anim":"pounce","around":true,"reach":39.0,"dmg":5,"step":122.0,"lift":190.0,"fx":"moon","finish":"BOTE DA LUA"},
	"aurora":{"anim":"howl","from":1,"to":2,"around":true,"reach":54.0,"z_tol":20.0,"dmg":6,"knock":155.0,"step":0.0,"lift":160.0,"fx":"howl","finish":"AURORA","swing":"uivo"},
	"volta":{"anim":"roll","from":1,"to":5,"cancel":6,"around":true,"reach":40.0,"step":92.0,"dmg":4,"lift":120.0,"fx":"moon","finish":"CAUDA DE LUA"},
	"ar":{"anim":"bite","air":true,"from":0,"to":2,"cancel":3,"tall":51.0,"top":22.0,"dmg":2,"knock":42.0,"step":46.0,"fx":"bite"},
	"cometa":{"anim":"roll","air":true,"from":0,"to":5,"around":true,"reach":37.0,"dmg":4,"lift":150.0,"fx":"star","finish":"GIRO CELESTE"},
	"mergulho":{"anim":"pounce","air":true,"from":0,"to":6,"tall":51.0,"top":18.0,"dmg":4,"step":0.0,"fx":"leap","finish":"QUEDA DE LUA"},
	"pouso":{"anim":"roll","from":0,"to":2,"reach":42.0,"around":true,"step":0.0,"dmg":3,"lift":125.0,"fx":"moon","finish":"ONDA LUNAR"},
	"bote":{"anim":"pounce","fx":"leap","finish":"BOTE"}
}

static func strike(p:Player,id:String,dir:Vector2)->void:
	var route:Dictionary=ROTAS[id]
	var m:Dictionary=p.FLOR_MOVES["bite" if id in ["mordida","giro","ar","corrida"] else "pounce"].duplicate()
	m.merge(route,true)
	m["flor_id"]=id
	p._face(dir)
	p.buf=""
	p.toy_in_use=""
	p.flor_chain+=1
	p.flor_finish=m.get("finish","")
	if not m.get("air",false):
		p.vel=Vector2.ZERO
	elif id=="mergulho":
		p.vy=-320.0
		p.vel.x=p.facing*90.0
	elif id=="cometa":
		p.vel.x=p.facing*120.0
	p.start_move(m)
	p.anim_rate=m.get("speed",1.0)

static func ground(p:Player,dir:Vector2)->bool:
	if p._take("attack"):
		var id:="mordida"
		if p.dodge_rest>0.1:
			id="volta"
		elif absf(p.vel.x)>88.0 and absf(dir.x)>0.5:
			id="corrida"
		strike(p,id,dir)
		return true
	if p._take("strong"):
		strike(p,"bote",dir)
		return true
	if not p._take("toy"):
		return false
	if p.toy.is_empty() or p.armed():
		return false
	# Uma pose da própria Flor dispara o mesmo evento do brinquedo da Isis.
	p._face(dir)
	p.toy_in_use=p.toy
	var item:Dictionary=p.MOVES[p.TOYS[p.toy].move].duplicate()
	item["anim"]="pounce" if item.has("vaccine") else "bite"
	item["flor_item"]=true
	p.vel=Vector2.ZERO
	p.start_move(item)
	p._spend_toy()
	return true

static func attack(p:Player,dir:Vector2,delta:float)->void:
	var m:=p.move
	var id:String=m.get("flor_id","")
	var f:=p.frame_index()
	if p.height<=0 and f<=int(m.to):
		p.world_x+=p.facing*float(m.step)*p.arranque(delta)*delta
	if m.has("fire") and not p.fired and f>=int(m.fire):
		p.fired=true
		p.toy_fired.emit(p.toy_in_use)
	if id=="mergulho" and p.height<=0:
		strike(p,"pouso",dir)
		p.pound_landed.emit()
		return
	if id=="mergulho" and f>5:
		p.hold_frame(5)
		return
	if not id.is_empty() and p.flor_finish.is_empty() and p.buf in ["attack","strong"] and (f>=int(m.cancel) or (p.hit_confirm and f>=int(m.to))):
		var strong:=p.buf=="strong"
		if id=="ar" and p.height>0:
			strike(p,"mergulho" if strong else "cometa",dir)
		elif p.height<=0:
			if id=="giro":
				strike(p,"aurora" if strong else "estrela",dir)
			else:
				strike(p,"lua" if strong else "giro",dir)
		return
	if p.anim_done() or (id=="aurora" and p.state_t>=0.49):
		if p.height>0:
			p.set_state(Actor.State.JUMP,"jump")
		else:
			p.set_state(Actor.State.IDLE,"idle")
