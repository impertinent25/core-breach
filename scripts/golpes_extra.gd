extends RefCounted
## Poses novas dos golpes com arma da Isis, da Maria Flor e da loba montada.
## As roupas da loja ficam em DIR/ROUPA/ e trazem só a cor: ficha e máscara são as da clássica.
## Cada golpe tem cinco quadros. A ordem sai de from..to do próprio golpe, com "n" e "fps" da folha
## antiga: a janela de dano não muda. O que faltar aqui fica na folha de sempre.
const DIR := "res://assets/golpes_extra_v077/"
const ARMAS := ["martelo","sombrinha","foice","corda","varinha","guitarra","patas"]
const FLOR := ["mordida","corrida","giro","estrela","lua","aurora","volta","ar","cometa","mergulho","pouso","bote"]
const LOBA := ["bite","patada","slam"]
const POSES := 5
static var fichas := {}
static var folhas := {}

static func valid(data: Variant, golpes: int) -> bool:
	if not data is Dictionary or not data.get("pontas",[]) is Array:return false
	for key in ["cols","rows","w","h","ox","oy"]:
		if not (data.get(key) is float or data.get(key) is int) or data[key]<=0:return false
	if data.cols*data.rows<golpes*POSES or (data.has("pontas") and data.pontas.size()!=golpes*POSES):return false
	for p in data.get("pontas",[]):
		if not p is Array or p.size()!=2:return false
	return true

static func ficha(nome: String) -> Dictionary:
	if not fichas.has(nome):
		fichas[nome]={}
		var n:=FLOR.size() if nome=="flor" else (LOBA.size() if nome=="loba" else 10)
		var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(DIR+nome+".json")) if FileAccess.file_exists(DIR+nome+".json") else null
		if valid(data,n) and ResourceLoader.exists(DIR+nome+".png") and ResourceLoader.exists(DIR+nome+"_pecas.png"):fichas[nome]=data
		else:push_error("Folha de golpes incompleta: "+DIR+nome+". Usando a de antes.")
	return fichas[nome]

## Folha de cor para a roupa atual; vazio quando ela não tem.
static func png(nome: String) -> String:
	var path:=DIR+("" if nome=="flor" or Sheets.dressed.is_empty() else Sheets.dressed+"/")+nome+".png"
	return path if ResourceLoader.exists(path) else ""

## Lê a folha ao trocar de arma, roupa ou personagem, para não engasgar no primeiro golpe.
## Só a da combinação atual, e nunca no provador, onde se passa por muitas roupas.
static func aquece(p: Player) -> void:
	var nome:=p.sheet if p.sheet!="isis" else p.arsenal
	if not Settings.poses_novas or p.grow!=1.0 or not (nome in ARMAS or nome in ["flor","loba"]) or ficha(nome).is_empty() or png(nome).is_empty():return
	p._kicks.guarda(png(nome))
	p._kicks.guarda(DIR+nome+"_pecas.png")

## Qual das cinco poses aparece no passo f. O contato ocupa from..to; a janela longa passa para a quarta.
static func pose(f: int, from: int, to: int) -> int:
	if f==0 and from>3:return 4                 # preparo longo: arma o corpo em dois tempos
	if f<from-1 or (f<from and from<2):return 0
	if f<from or (f==0 and to>1):return 1
	if f<=to:return 3 if to-from>=3 and f-from>(to-from)/2 else 2
	return 3 if f==to+1 and to-from<3 else 4

## Folha do golpe em curso, ou vazio.
static func folha(a: Actor, anim: String) -> Dictionary:
	var m:=a.move
	if not Settings.poses_novas or a.state!=Actor.State.ATTACK or m.get("anim","")!=anim or a.grow!=1.0:return {}
	var nome:=""
	var i:=-1
	if a.sheet=="isis" and m.get("arma_serie","") in ARMAS:
		nome=m.arma_serie
		i=int(m.get("serie",0))-1
	elif a.sheet=="flor" and not m.has("flor_item") and preload("res://scripts/figurino_flor.gd").index()==0:
		nome="flor"
		i=FLOR.find(m.get("flor_id",{"bite":"mordida","pounce":"bote"}.get(anim,"")))
	var info:=ficha(nome) if i>=0 else {}
	if info.is_empty() or i>=(FLOR.size() if nome=="flor" else 10) or png(nome).is_empty():return {}
	var from:=int(m.get("from",99))
	var to:=int(m.get("to",0))
	var chave:="%s %d %s %d %d"%[nome,i,anim,from,to]
	if not folhas.has(chave):
		var antes:Dictionary=Sheets.meta(a.sheet).anims[anim]
		var seq:=[]
		for f in int(antes.n):seq.append(i*POSES+pose(f,from,to))
		folhas[chave]=info.merged({"nome":nome,"anims":{anim:{"n":antes.n,"fps":antes.fps,"loop":antes.loop,"seq":seq,"quadros":{"borrao":i*POSES+1}}}})
	return folhas[chave]

# --- loba --------------------------------------------------------------
# Na roupa clássica a loba já aparece pela folha em dobro (Actor._sync_close); nas outras, pela folha
# comum. Durante o golpe a folha nova entra por cima, no mesmo tamanho de pixel de cada caso
# (close_crisp): corpo, relógio e contorno físico continuam os mesmos.
static var _patada := false
static var _t := 0.

static func loba(p: Player) -> bool:
	var m:=p.move
	if not Settings.poses_novas or p.state!=Actor.State.ATTACK or preload("res://scripts/figurino_flor.gd").index()!=0 or true in Settings.outfit.get("flor",[]):return false
	var i:=LOBA.find(m.get("anim",""))
	if i<0 or p.anim!=m.anim:return false
	var info:=ficha("loba")
	var folha_png:=png("loba")
	if info.is_empty() or folha_png.is_empty():return false
	# Relógio que voltou = golpe novo: mordida e patada se alternam.
	if p.anim_t<_t or not p._loba_nova:_patada=not _patada
	_t=p.anim_t
	if i==0 and not _patada:i=1
	var q:=i*POSES+pose(p.frame_index(),int(m.from),int(m.to))
	# O preparo de um passo só não tem borrão na conta de pose(): ele entra no fim desse passo, como em Chutes.borrao.
	var passo:=p.anim_t*float(p._info.anims[p.anim].fps)-float(m.from)
	if q%POSES==0 and passo>=-minf(.45,.8*p.anim_rate) and passo<0.:q+=1
	p.mat.set_shader_parameter("close_crisp",not Sheets.dressed.is_empty())
	p.mat.set_shader_parameter("close_grid",Vector2(p.body.hframes,p.body.vframes))
	p.mat.set_shader_parameter("close_color",p._kicks.guarda(folha_png))
	p.mat.set_shader_parameter("close_parts",p._kicks.guarda(DIR+"loba_pecas.png"))
	var cols:=int(info.cols)
	p.mat.set_shader_parameter("close_rect",Vector4(float(q%cols)/cols,floorf(float(q)/cols)/info.rows,1./cols,1./info.rows))
	return true
