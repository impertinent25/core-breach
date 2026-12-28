class_name Save
extends RefCounted
## Jogo salvo: três espaços, cada um num arquivo próprio em user://. Guarda moedas, armas, roupas, lugares e a partida.

const SLOTS := 3
const VERSION := 1

## Os testes desligam para nunca tocar no jogo salvo de verdade.
static var on: bool = true
static var slot: int = 0
static var open_forest:=false
static var _campaign:Dictionary={}
static var _was_dirty:=false
static var data: Dictionary = blank()
static var dirty: bool = false

static func blank() -> Dictionary:
	return {"restauros":0,"forest_run":{},"bosque":{"aberto":1,"at":0,"retratos":0,"vitorias":0},"v": VERSION, "wallet": 0, "earned": 0, "weapons": ["martelo"], "weapon": "martelo", "outfits": [""], "outfit": "",
		"found": {}, "secrets": [], "luzes": [], "jobs": [0,0,0,0,0,0], "jobs_mask": 0, "scarf": 0, "flor_look": 0, "places": 1, "run": {}, "clears": 0, "best": 0, "time": 0.0}

## Começo do nome dos arquivos; o teste usa outro.
static var base: String = "user://jogo"

static func _path(i: int) -> String:
	return "%s%d.json" % [base, i + 1]

static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not json.data.has("v"):
		return {}
	return _clean(json.data)

## Só aceita o que o jogo conhece: arquivo antigo, mexido à mão ou de versão mais nova não derruba nada.
static func _clean(d: Dictionary) -> Dictionary:
	var out := blank()
	for k in ["wallet", "earned", "clears", "best"]:
		out[k] = maxi(int(_num(d.get(k))), 0)
	out["time"] = maxf(_num(d.get("time")), 0.0)
	out["places"] = clampi(int(_num(d.get("places"))), 1, Caminho.LIST.size())
	# Em perfis antigos a parada alcançada é o único comprovante disponível.
	if d.has("restauros"):
		out.restauros=clampi(int(_num(d.restauros)),0,31)
	elif out.clears>0:
		out.restauros=31
	else:
		var milestones:=[3,5,6,10]
		for i in milestones.size():
			if out.places>=milestones[i]:out.restauros|=1<<i
	if d.get("found") is Dictionary:
		for kind in Player.TOYS:
			if d["found"].has(kind):
				out["found"][kind] = clampi(int(_num(d["found"][kind])),0,999999)
	if d.get("secrets") is Array:
		for value in d["secrets"]:
			var id := int(_num(value))
			if id >= 0 and id < 10 and not id in out["secrets"]:
				out["secrets"].append(id)
	out["flor_look"] = clampi(int(_num(d.get("flor_look"))),0,preload("res://scripts/figurino_flor.gd").limit(int(out.places)))
	out["scarf"] = clampi(int(_num(d.get("scarf"))),0,mini(3,out["places"]/2))
	for k in ["weapons", "outfits"]:
		var known: Array = Armas.ORDER if k == "weapons" else Loja.ids()
		if d.get(k) is Array:
			for id in d[k]:
				if id in known and not id in out[k]:
					out[k].append(id)
	if d.get("weapon") in out["weapons"]:
		out["weapon"] = d["weapon"]
	if d.get("outfit") in out["outfits"]:
		out["outfit"] = d["outfit"]
	if d.get("run") is Dictionary and d["run"].has("at"):
		var run: Dictionary = d["run"]
		var r := {}
		for k in ["score", "lives", "hp", "meter", "coins", "stars", "continues", "best_hits", "rescued"]:
			r[k] = maxi(int(_num(run.get(k))), 0)
		r["films"] = clampi(int(_num(run.get("films"))), 0, 15)
		r["time"] = maxf(_num(run.get("time")), 0.0)
		r["at"] = clampi(int(_num(run["at"])), 0, out["places"] - 1)
		r["lives"] = maxi(r["lives"], 1)
		r["bag"] = []
		if run.get("bag") is Array:
			for b in run["bag"]:
				if b is Dictionary and Player.TOYS.has(b.get("kind")) and _num(b.get("uses")) > 0 and r["bag"].size() < Player.BAG_MAX:
					r["bag"].append({"kind": b["kind"], "uses": int(b["uses"])})
		r["selected"] = clampi(int(_num(run.get("selected",r["bag"].size()-1))),-1,r["bag"].size()-1)
		for entry in r["bag"]:
			if not out["found"].has(entry["kind"]):
				out["found"][entry["kind"]] = 1
		out["run"] = r
	# Dados v1 só guardavam as paradas e um total, sem as posições exatas.
	if d.get("luzes") is Array:
		for value in d.luzes:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value):
				continue
			var id := int(value)
			if id >= 0 and id < 30 and id not in out.luzes:
				out.luzes.append(id)
	else:
		for place in out.secrets:
			out.luzes.append(place * 3)
		for old in [3,6,9,10]:
			if out.luzes.size()>=mini(out.run.get("stars",0),4):
				break
			if old not in out.luzes:
				out.luzes.append(old)
	for id in out.luzes:
		var place := int(id)/3
		if not place in out.secrets:
			out.secrets.append(place)
	if not out.run.is_empty():
		out.run.stars = out.luzes.size()
	# Preservar os campos antigos apenas nos perfis que já os tinham.
	for key in ["flor_doors","flor_badges"]:
		if d.has(key):
			out[key]=clampi(int(_num(d[key])),0,31)
	if d.get("jobs") is Array:
		for i in mini(6,d.jobs.size()):
			out.jobs[i]=clampi(int(_num(d.jobs[i])),0,[6,3,8,5,3,3][i])
	out.jobs_mask=clampi(int(_num(d.get("jobs_mask"))),0,7)
	if d.get("bosque") is Dictionary:
		var b:Dictionary=d.bosque
		out.bosque.aberto=clampi(int(_num(b.get("aberto"))),1,5)
		out.bosque.at=clampi(int(_num(b.get("at"))),0,out.bosque.aberto-1)
		out.bosque.vitorias=clampi(int(_num(b.get("vitorias"))),0,999999)
		out.bosque.retratos=clampi(int(_num(b.get("retratos"))),0,7)
	if d.get("forest_run") is Dictionary and d.forest_run.get("bag") is Array:
		var gear:Array=[]
		for b in d.forest_run.bag:
			if b is Dictionary and Player.TOYS.has(b.get("kind")) and _num(b.get("uses"))>0 and gear.size()<Player.BAG_MAX:
				gear.append({"kind":b.kind,"uses":int(b.uses)})
		out.forest_run={"bag":gear,"selected":clampi(int(_num(d.forest_run.get("selected",-1))),-1,gear.size()-1)}
	return out

static func _num(v: Variant) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0

## Se o arquivo principal estragou (queda de luz no meio da gravação), vale a cópia de antes.
static func peek(i: int) -> Dictionary:
	if not on:
		return data if i == slot else {}
	var d := _parse(_path(i))
	return d if not d.is_empty() else _parse(_path(i) + ".bak")

# As compras, prêmios e checkpoints de uma visita existem apenas nesta cópia.
static func visiting()->bool:
	return not _campaign.is_empty()

static func begin_visit()->void:
	if visiting():return
	_campaign=data
	_was_dirty=dirty
	data=data.duplicate(true)
	dirty=false

static func end_visit()->void:
	if not visiting():return
	data=_campaign
	_campaign={}
	dirty=_was_dirty

static func use(i: int) -> void:
	end_visit()
	slot = clampi(i, 0, SLOTS - 1)
	var d := peek(slot)
	data = d if not d.is_empty() else blank()
	dirty = false

## Grava num arquivo novo e só então troca pelo antigo, que vira a cópia de segurança.
static func store() -> bool:
	if visiting():
		dirty=false
		return true
	dirty = true
	if not on:
		dirty = false
		return true
	data = _clean(data)
	var path := _path(slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("não consegui salvar o jogo: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	if _parse(path + ".tmp").is_empty():
		return false
	if not _parse(path).is_empty() and DirAccess.rename_absolute(path,path+".bak") != OK:
		return false
	if DirAccess.rename_absolute(path+".tmp",path) != OK:
		return false
	dirty = false
	return true

static func erase(i: int) -> void:
	if on:
		for end in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(_path(i) + end):
				DirAccess.remove_absolute(_path(i) + end)
	if i == slot:
		data = blank()
		dirty = false

static func earn(n: int) -> void:
	data["wallet"] += n
	data["earned"] += n
	dirty = true

## Compra: devolve false quando faltam moedas ou já é dela.
static func buy(kind: String, id: String, price: int) -> bool:
	if id in data[kind] or data["wallet"] < price:
		return false
	data["wallet"] -= price
	data[kind].append(id)
	store()
	return true

static func fresh() -> bool:
	return data["clears"] == 0 and data["places"] == 1 and data["run"].is_empty()
