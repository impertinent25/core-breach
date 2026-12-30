extends RefCounted
## Cada entrada combina o gesto do atlas com a passada durante o contato.
## O projétil de água registra o toque que o criou para não validar outro golpe.
const PATHS := {
	"martelo":["s1","m5","s2","m6","s3","s2","s1","m5","s2","s3"],
	"patas":["x1","x2","x3","f1","x1","f2","x2","pd","f3","pl"],
	"sombrinha":["x1","x2","f2","x3","f1","f3","x2","f4","pd","pl"],
	"foice":["x1","f2","x2","f1","x3","f4","f3","x1","pd","pl"],
	"corda":["x1","f1","x2","x3","f3","f2","x1","pd","f4","pl"],
	"varinha":["x1","x2","f1","x3","f2","f3","x1","f4","pd","pl"],
	"guitarra":["x1","x2","x3","f1","x1","f2","f4","pd","f3","pl"],
	"lapis":["p1","p2","p4","p1","p2","p3","p2","p4","p3","p4"],
	"agua":["w1","w2","w1","w2","w1","w2","w1","w2","w1","w2"]
}
const STEPS := {
	"martelo":[14,32,-9,42,11,22,0,0,0,0],
	"patas":[39,33,40,-12,30,48,0,0,0,0],
	"sombrinha":[12,0,-38,20,11,60,0,0,0,0],
	"foice":[10,-30,24,-12,17,37,0,0,0,0],
	"corda":[-12,-16,12,0,5,30,0,0,0,0],
	"varinha":[8,-10,7,-8,25,35,0,0,0,0],
	"guitarra":[28,-16,24,-10,8,38,0,0,0,0],
	"lapis":[21,14,0,45,-7,33,0,0,0,0],
	"agua":[0,-10,20,0,-12,0,16,-9,0,-25]
}
const LIFT := {
	"martelo":[216,68,96,52,106],"patas":[185,117,60,98,140],
	"sombrinha":[252,101,94,56,147],"foice":[205,106,74,115,178],
	"corda":[196,75,107,60,170],"varinha":[226,89,128,54,208],
	"guitarra":[181,127,67,113,163],"lapis":[234,74,57,115,152]
}
const JET := [0,-28,43,-36,22,107,-10,58,-40,12]
const SPEED := [235,290,275,335,250,236,304,312,283,388]

static func strike(p:Player,kind:String,n:int)->Dictionary:
	var id:String=PATHS[kind][n-1]
	var m:Dictionary=(p._named(id) if kind in ["martelo","lapis","agua"] else Armas.get_move(kind,id)).duplicate()
	m.step=STEPS[kind][n-1]
	if kind=="agua":
		m.fire=1 if id=="w1" else 2
		m.to=m.fire
		m.jet_v=JET[n-1]
		m.jet_speed=SPEED[n-1]
		return m
	# Um contato por toque, sem o dano adicional das rotas de forte e dos feitiços.
	for extra in ["cast","roam","rehit","pound","air","safe","lunge","pull","stun","turn","then"]:
		m.erase(extra)
	m.from=clampi(m.from,1,2)
	m.to=m.from+1
	m.cancel=m.to+1
	m.top=44. if n<6 else 54.
	m.tall=54. if n<6 else 72.
	m.reach=clampf(m.get("reach",51.),40.,79.)
	m.z_tol=13. if n<10 else 19.
	m.sound=m.get("sound","soco")
	m.dmg=3 if n==10 else 1
	m.knock=185. if n==10 else (22. if kind in ["corda","varinha"] else 35.)
	m.lift=0. if n<6 else float(LIFT[kind][n-6])
	# O contato seguinte vem mais tarde (Player._ritmo): o alvo precisa esperar no ar.
	if n in [7,8,9]:m.lift+=25.
	# Mantém o tiro de longa distância no ataque simples da varinha,
	# e intercala os disparos com ataques próximos, sem acertar duas vezes.
	var spell:String={
		"varinha":{1:"magia",2:"magia_alta",4:"leque"},
		"guitarra":{4:"acorde"},"foice":{4:"lua"}
	}.get(kind,{}).get(n,"")
	if not spell.is_empty():
		m.cast=[[m.from,spell]]
		m.ranged=true
		m.reach=0.
		m.around=false
	elif kind=="patas" and n<5:
		m.cast=[[m.from,"garra_alta" if n==4 else "garra"]]
	if kind=="corda" and n in [2,5]:
		m.pull=25.
		m.stun=.36
	if kind=="sombrinha" and n==3:m.safe=.15
	if kind=="patas" and n<5:m.from=1
	if kind=="guitarra" and n in [4,9,10]:m.z_tol=24.
	if kind=="varinha" and id.begins_with("f"):m.reach=68.
	if kind=="foice" and n in [5,7,10]:m.around=true
	return m
