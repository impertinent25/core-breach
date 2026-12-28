extends SceneTree
## No tick real, a rota visual não modifica o movimento do jogador.
const MOVE:=preload("res://scripts/movimento71.gd")
var erros:=0
var total:=0
func ok(b:bool,what:String):
	total+=1
	if not b:
		push_error(what)
		erros+=1
func _init():
	Save.on=false
	call_deferred("run")
func run():
	Save.data=Save.blank()
	for hz in [30,60,120]:
		for who in ["isis","flor"]:
			var p=Player.new()
			p.sheet=who
			p._info=Sheets.meta(who)
			var m=MOVE.new()
			p.anim="jump"
			var poses:={}
			for i in hz:
				var t:float=float(i)/hz
				p.vy=236.-470.*t
				p.height=maxf(0.1,50.*sin(PI*t))
				m.tick(1./hz)
				var source:=46+int(t*5.) if who=="isis" else 44
				var a:=m.pose(p,source)
				ok(m.pose(p,source)==a,"Duas projeções no mesmo passo")
				poses[a]=1
			ok(poses.size()==5,"Cinco poses de salto")
			p.height=0.
			p.anim="walk"
			var step:=16 if who=="isis" else 8
			poses.clear()
			for i in 1+int(.18*hz):
				var a:=m.pose(p,step)
				poses[a]=1
				m.tick(1./hz)
			ok(poses.has(step),"Volta ao passo")
			ok(poses.has(51 if who=="isis" else 42),"Flexão no apoio")
			p.anim="jump"
			m.pose(p,44)
			p.anim="m1" if who=="isis" else "bite"
			ok(m.pose(p,55)==55,"Prioridade de ataque")
			p.free()
	print("POSES ",total," ERROS ",erros)
	quit(int(erros>0))
