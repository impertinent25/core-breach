class_name Colecao
extends RefCounted
## Uma primeira descoberta e cinco repetições por nível. Nunca contar restaurações.
const LABELS := ["COMUM","INCOMUM","RARO","ÉPICO","LENDÁRIO"]
const COLORS := [Color("fff3d1"),Color("72eaa0"),Color("71caff"),Color("df9aff"),Color("ffd766")]

static func count(kind: String) -> int:
	return maxi(0,int(Save.data.get("found",{}).get(kind,0))-1)

static func rank(kind: String) -> int:
	return mini(4,count(kind)/5)

static func label(kind: String) -> String:
	return LABELS[rank(kind)]

static func color(kind: String) -> Color:
	return COLORS[rank(kind)]

static func collect(kind: String) -> bool:
	if not Player.TOYS.has(kind):
		return false
	# A primeira unidade desbloqueia. Vinte repetidas completam os quatro avanços.
	if rank(kind)==4:
		return false
	var before := rank(kind)
	var found: Dictionary = Save.data.get("found",{})
	found[kind] = int(found.get(kind,0))+1
	Save.data["found"] = found
	Save.dirty = true
	return before != rank(kind)

static func power(kind: String, phase: int) -> int:
	return rank(kind) + clampi(phase,0,9)/3

static func bonus(g, kind: String) -> void:
	var level := rank(kind)
	if level < 1:
		return
	var p: Player = g.player
	# Acumula proteção, fruta, cura e, por fim, duas bolhas laterais.
	p.invuln = maxf(p.invuln,0.24+level*0.04)
	if level >= 2:
		p.meter = mini(Player.METER_MAX,p.meter+1)
	if level >= 3:
		p.hp = mini(p.max_hp,p.hp+1)
	if level >= 4:
		for side in [-1,1]:
			g._add_shot("bolha","fx_bolhinha",p.world_x,p.world_z,20.0,{"vx":side*120.0,"life":1.1,"bonus":true})
	g._stars(p.world_x-p.facing*16,p.feet_y()-15.0,p.z_index,level+1)
