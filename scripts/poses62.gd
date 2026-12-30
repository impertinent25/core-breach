extends RefCounted
## Pose visual com a arma na própria folha do traje. A janela de dano,
## a posição do corpo físico e a sequência de comandos pertencem ao Player.
static var curves:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/curvas62.json"))

static func _pick(p:Player)->int:
	if p.sheet!="isis" or p.riding or int(p._info.get("cols",0))!=16:return -1
	var m:=p.move
	var f:=p.frame_index()
	var n:=int(p._info.anims[p.anim].n)
	var all_moves:Dictionary=curves.moves
	if p.charging:
		var key:=p.charge_kind()
		if all_moves.has(key):
			return int(all_moves[key].charge[clampi(floori(p.charge*3.4),0,2)])
		return -1
	if p.state!=Actor.State.ATTACK:return -1
	var charge:=str(m.get("charged",""))
	if all_moves.has(charge):
		var since:=f-int(m.from)
		if since<0:return int(all_moves[charge].charge[2])
		if f>=n-1 or (charge=="lapis" and f>=6):return -1
		return int(all_moves[charge].charge[mini(5,3+since)])
	if p.is_special() or m.get("onda",false):
		if p.special_card<=0:return -1
		var key:=("agua" if p.anim.begins_with("w") else "lapis") if m.get("onda",false) else p.arsenal
		if not all_moves.has(key):return -1
		var card:Array=all_moves[key].cards[p.special_card-1]
		if p.anim.ends_with("_sf"):
			if f>4:return -1
			return int(card[[0,1,2,4,6][f]])
		if p.anim=="special":
			if f>=26:return -1
			return int(card[(f/2)%8])
		if m.get("onda",false):
			if f>=n-1:return -1
			return int(card[clampi(f-int(m.fire)+3,0,7)])
		return int(card[clampi(f,0,7)])
	var i:=int(m.get("serie",0))-1
	var key:=str(m.get("arma_serie",""))
	if i<0 or i>=10 or not all_moves.has(key) or all_moves[key].series.is_empty():return -1
	var track:Array=all_moves[key].series[i]
	var at:=clampi(int(m.get("fire",m.get("from",1))),0,n-1)
	var ix:=clampi(2+f-at,0,5)
	if f>at+3 and f==n-1:return -1
	return int(track[ix])

static func apply(p:Player)->void:
	var frame:=_pick(p)
	if frame>=0:p.body.frame=frame

# Ponta de cada fase de preparo, medida no modelo base. Independe do traje.
const GRIPS:={
	"patas":[Vector2(29,-50),Vector2(20,-79),Vector2(27,-51)],
	"sombrinha":[Vector2(57,-51),Vector2(23,-83),Vector2(0,-84)],
	"foice":[Vector2(-42,-43),Vector2(-18,-91),Vector2(-3,-86)],
	"corda":[Vector2(-39,-37),Vector2(-8,-100),Vector2(28,-79)],
	"varinha":[Vector2(-12,9),Vector2(15,3),Vector2(24,-5)],
	"guitarra":[Vector2(32,-31),Vector2(27,-28),Vector2(-5,-84)],
	"martelo":[Vector2(-31,-44),Vector2(-13,-69),Vector2(9,-68)],
	"lapis":[Vector2(49,-44),Vector2(45,-57),Vector2(46,-65)],
	"agua":[Vector2(16,-18),Vector2(19,-19),Vector2(32,-39)]
}
static func grip(kind:String,progress:float)->Vector2:
	return GRIPS[kind][clampi(floori(progress*3.4),0,2)]

static func tip(p:Player)->Vector2:
	var idx:=_pick(p)
	var mark:Array=p._info.pontas[p.body.frame] if p._info.has("pontas") else curves.tips.get(str(idx if idx>=0 else p.body.frame),[32,-35])
	return Sheets.snap(p.position+Vector2(p.facing*float(mark[0]),float(mark[1]))*Sheets.ART*p.grow)
